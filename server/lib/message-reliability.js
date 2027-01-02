'use strict';

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const zlib = require('node:zlib');
const { DatabaseSync } = require('node:sqlite');

const MESSAGE_PAYLOAD_CODEC = 'zstd-v1';
const MESSAGE_CORE_FIELDS = ['id', 'chatId', 'senderId', 'clientId', 'seq', 'createdAt'];
const SEARCH_KIND_ALIASES = Object.freeze({
    image: ['image', 'images'],
    video: ['video', 'livephoto'],
    audio: ['audio', 'voice'],
    voice: ['audio', 'voice'],
    file: ['file'],
    link: ['link', 'oa'],
    music: ['music', 'audio', 'voice'],
    trade: ['redpacket', 'transfer', 'gift', 'call', 'wallet'],
    miniapp: ['miniapp', 'mini', 'mall'],
    channels: ['channels', 'channel', 'feed']
});
const SEARCH_TEXT_KEYS = new Set([
    'title', 'name', 'text', 'desc', 'description', 'note', 'caption',
    'content', 'address', 'artist', 'album', 'merchant', 'product',
    'summary', 'subtitle', 'displayName', 'nickname'
]);

function normalizeSearchKinds(kind) {
    const value = String(kind || '').trim().toLowerCase();
    if (!value) return [];
    return SEARCH_KIND_ALIASES[value] || [value];
}

function collectSearchStrings(value, output, depth) {
    if (depth > 5 || value == null) return;
    if (typeof value === 'string') {
        const text = value.trim();
        if (text) output.push(text);
        return;
    }
    if (Array.isArray(value)) {
        value.forEach((item) => collectSearchStrings(item, output, depth + 1));
        return;
    }
    if (typeof value !== 'object') return;
    Object.keys(value).forEach((key) => {
        if (SEARCH_TEXT_KEYS.has(key)) {
            collectSearchStrings(value[key], output, depth + 1);
        }
    });
}

function searchTextForMessage(message) {
    const m = message || {};
    const kind = String(m.kind || 'text').toLowerCase();
    const content = String(m.content || '');
    if (!content) return '';
    if (kind === 'text') return content;
    if (kind === 'handwriting') {
        try {
            const parsed = JSON.parse(content);
            return parsed && parsed.mode === 'doodle'
                ? '手写 涂鸦'
                : '手写';
        } catch (_) {
            return '手写';
        }
    }
    let parsed = null;
    if (/^[\s]*[\[{]/.test(content)) {
        try { parsed = JSON.parse(content); } catch (_) { parsed = null; }
    }
    if (!parsed) return content;
    const output = [];
    collectSearchStrings(parsed, output, 0);
    if (kind === 'link' || kind === 'oa') {
        try {
            const url = new URL(String(parsed.url || parsed.link || ''));
            if (url.hostname) output.push(url.hostname);
        } catch (_) { /* non-URL link cards are still searchable by title */ }
    }
    return Array.from(new Set(output)).join('\n');
}

function searchCreatedMs(message) {
    const parsed = Date.parse(String(message && message.createdAt || ''));
    return Number.isFinite(parsed) ? parsed : 0;
}

function stableJson(value) {
    if (Array.isArray(value)) return '[' + value.map(stableJson).join(',') + ']';
    if (value && typeof value === 'object') {
        return '{' + Object.keys(value).sort().map((key) =>
            JSON.stringify(key) + ':' + stableJson(value[key])
        ).join(',') + '}';
    }
    const encoded = JSON.stringify(value);
    return encoded === undefined ? 'null' : encoded;
}

function compactMessageJson(message) {
    const payload = Object.assign({}, message || {});
    MESSAGE_CORE_FIELDS.forEach((key) => { delete payload[key]; });
    return stableJson(payload);
}

function encodeMessagePayload(message) {
    const raw = Buffer.from(compactMessageJson(message), 'utf8');
    let encoded = raw;
    try {
        const compressed = zlib.zstdCompressSync(raw, {
            params: {
                [zlib.constants.ZSTD_c_compressionLevel]: 3
            }
        });
        if (compressed.length < raw.length) encoded = compressed;
    } catch (_) { /* Node without zstd falls back to canonical JSON */ }
    return {
        codec: encoded === raw ? 'json-v2' : MESSAGE_PAYLOAD_CODEC,
        blob: encoded,
        originalBytes: raw.length
    };
}

function decodeMessagePayload(row) {
    if (!row) return null;
    let payload = {};
    if (row.payload_blob) {
        const blob = Buffer.from(row.payload_blob);
        const raw = row.payload_codec === MESSAGE_PAYLOAD_CODEC
            ? zlib.zstdDecompressSync(blob)
            : blob;
        payload = JSON.parse(raw.toString('utf8') || '{}');
    } else if (row.payload_json) {
        payload = JSON.parse(row.payload_json);
    }
    return Object.assign({}, payload, {
        id: String(row.message_id || payload.id || ''),
        chatId: String(row.chat_id || payload.chatId || ''),
        senderId: String(row.sender_id || payload.senderId || ''),
        seq: Number(row.seq) || Number(payload.seq) || 0,
        createdAt: String(row.created_at || payload.createdAt || '')
    }, row.client_id == null ? {} : { clientId: String(row.client_id) });
}

function encodeMessageSegmentEntries(entries) {
    const raw = Buffer.from(JSON.stringify(entries || []), 'utf8');
    try {
        return {
            codec: 'zstd-segment-v1',
            blob: zlib.zstdCompressSync(raw, {
                params: {
                    [zlib.constants.ZSTD_c_compressionLevel]: 6
                }
            }),
            originalBytes: raw.length
        };
    } catch (_) {
        return { codec: 'json-segment-v1', blob: raw, originalBytes: raw.length };
    }
}

function encodeMessageSegment(rows) {
    return encodeMessageSegmentEntries((rows || []).map((row) => ({
        eventSeq: Number(row.event_seq) || 0,
        message: decodeMessagePayload(row)
    })));
}

function decodeMessageSegment(blob, codec) {
    const raw = codec === 'zstd-segment-v1'
        ? zlib.zstdDecompressSync(Buffer.from(blob))
        : Buffer.from(blob);
    return JSON.parse(raw.toString('utf8') || '[]');
}

class MessageReliabilityStore {
    constructor(options) {
        const opts = options || {};
        this.file = String(opts.databaseFile || opts.file || '');
        if (!this.file) throw new Error('message reliability database file is required');
        this.now = typeof opts.now === 'function'
            ? opts.now
            : () => new Date().toISOString();
        this.uid = typeof opts.uid === 'function'
            ? opts.uid
            : (prefix) => prefix + '_' + crypto.randomUUID();
        fs.mkdirSync(path.dirname(this.file), { recursive: true });
        this.db = new DatabaseSync(this.file);
        try { fs.chmodSync(this.file, 0o600); } catch (_) { /* Windows / mounted volume */ }
        this.closed = false;
        this.execBusy('PRAGMA busy_timeout = 10000;');
        this.execBusy(`
            PRAGMA journal_mode = WAL;
            PRAGMA synchronous = FULL;
            PRAGMA foreign_keys = ON;
            PRAGMA trusted_schema = OFF;
        `);

        /*
         * client_id 必须允许 NULL。SQLite 的唯一索引会把多个空字符串视为同一个值，
         * 如果系统消息也落成 ''，每个会话最多只能存一条无 clientId 的消息。
         * 旧版开发库曾在字段上声明 NOT NULL；这里做一次原位迁移。
         */
        const existing = this.db.prepare(`
            SELECT sql FROM sqlite_master
            WHERE type = 'table' AND name = 'reliable_messages'
        `).get();
        if (existing && /client_id\s+TEXT\s+NOT\s+NULL/i.test(String(existing.sql || ''))) {
            this.transaction(() => {
                this.db.exec('ALTER TABLE reliable_messages RENAME TO reliable_messages_legacy');
                this.db.exec(`
                    CREATE TABLE reliable_messages (
                        message_id TEXT PRIMARY KEY,
                        chat_id TEXT NOT NULL,
                        sender_id TEXT NOT NULL,
                        client_id TEXT,
                        seq INTEGER NOT NULL,
                        payload_json TEXT NOT NULL,
                        event_seq INTEGER,
                        created_at TEXT NOT NULL,
                        UNIQUE(chat_id, seq),
                        UNIQUE(chat_id, sender_id, client_id)
                    )
                `);
                this.db.exec(`
                    INSERT INTO reliable_messages
                        (message_id, chat_id, sender_id, client_id, seq, payload_json, created_at)
                    SELECT message_id, chat_id, sender_id, NULLIF(client_id, ''),
                           seq, payload_json, created_at
                    FROM reliable_messages_legacy
                `);
                this.db.exec('DROP TABLE reliable_messages_legacy');
            });
        }

        this.execBusy(`
            CREATE TABLE IF NOT EXISTS chat_sequence (
                chat_id TEXT PRIMARY KEY,
                last_seq INTEGER NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS reliable_messages (
                message_id TEXT PRIMARY KEY,
                chat_id TEXT NOT NULL,
                sender_id TEXT NOT NULL,
                client_id TEXT,
                seq INTEGER NOT NULL,
                payload_json TEXT NOT NULL,
                event_seq INTEGER,
                created_at TEXT NOT NULL,
                UNIQUE(chat_id, seq),
                UNIQUE(chat_id, sender_id, client_id)
            );

            CREATE TABLE IF NOT EXISTS device_cursors (
                user_id TEXT NOT NULL,
                device_id TEXT NOT NULL,
                chat_id TEXT NOT NULL,
                delivered_seq INTEGER NOT NULL DEFAULT 0,
                read_seq INTEGER NOT NULL DEFAULT 0,
                updated_at TEXT NOT NULL,
                PRIMARY KEY(user_id, device_id, chat_id)
            );

            CREATE TABLE IF NOT EXISTS message_events (
                sequence INTEGER PRIMARY KEY AUTOINCREMENT,
                event_id TEXT NOT NULL UNIQUE,
                type TEXT NOT NULL,
                entity_id TEXT NOT NULL,
                version INTEGER NOT NULL,
                payload_json TEXT NOT NULL,
                created_at TEXT NOT NULL
            );

            CREATE INDEX IF NOT EXISTS message_events_sync
                ON message_events(sequence);

            CREATE TABLE IF NOT EXISTS reliability_metadata (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS event_clock (
                singleton INTEGER PRIMARY KEY CHECK (singleton = 1),
                value INTEGER NOT NULL
            );

            CREATE TABLE IF NOT EXISTS archived_message_segments (
                segment_id INTEGER PRIMARY KEY AUTOINCREMENT,
                chat_id TEXT NOT NULL,
                first_seq INTEGER NOT NULL,
                last_seq INTEGER NOT NULL,
                message_count INTEGER NOT NULL,
                first_event_seq INTEGER NOT NULL,
                last_event_seq INTEGER NOT NULL,
                codec TEXT NOT NULL,
                original_bytes INTEGER NOT NULL,
                blob BLOB NOT NULL,
                created_at TEXT NOT NULL,
                UNIQUE(chat_id, first_seq, last_seq)
            );

            CREATE INDEX IF NOT EXISTS archived_message_segments_chat
                ON archived_message_segments(chat_id, first_seq, last_seq);
            CREATE INDEX IF NOT EXISTS archived_message_segments_chat_last
                ON archived_message_segments(chat_id, last_seq DESC);
            CREATE INDEX IF NOT EXISTS archived_message_segments_events
                ON archived_message_segments(first_event_seq, last_event_seq);

            CREATE TABLE IF NOT EXISTS archived_message_overlays (
                chat_id TEXT NOT NULL,
                message_id TEXT NOT NULL,
                deleted INTEGER NOT NULL DEFAULT 0,
                payload_json TEXT NOT NULL DEFAULT '',
                payload_blob BLOB,
                payload_codec TEXT NOT NULL DEFAULT 'json-v1',
                payload_bytes INTEGER NOT NULL DEFAULT 0,
                updated_at TEXT NOT NULL,
                PRIMARY KEY(chat_id, message_id)
            );
        `);
        this.db.exec(`
            CREATE TABLE IF NOT EXISTS chat_search_docs (
                chat_id TEXT NOT NULL,
                message_id TEXT NOT NULL,
                seq INTEGER NOT NULL,
                kind TEXT NOT NULL,
                content TEXT NOT NULL,
                search_text TEXT NOT NULL,
                sender_id TEXT NOT NULL,
                created_ms INTEGER NOT NULL DEFAULT 0,
                recalled INTEGER NOT NULL DEFAULT 0,
                PRIMARY KEY(chat_id, message_id)
            );

            CREATE INDEX IF NOT EXISTS chat_search_docs_cursor
                ON chat_search_docs(chat_id, seq DESC, message_id);
            CREATE INDEX IF NOT EXISTS chat_search_docs_kind
                ON chat_search_docs(chat_id, kind, seq DESC);
            CREATE INDEX IF NOT EXISTS chat_search_docs_sender
                ON chat_search_docs(chat_id, sender_id, seq DESC);
            CREATE INDEX IF NOT EXISTS chat_search_docs_date
                ON chat_search_docs(chat_id, created_ms, seq DESC);

            CREATE VIRTUAL TABLE IF NOT EXISTS chat_search_fts
            USING fts5(
                search_text,
                content='chat_search_docs',
                content_rowid='rowid',
                tokenize='trigram'
            );

            CREATE TRIGGER IF NOT EXISTS chat_search_docs_ai
            AFTER INSERT ON chat_search_docs BEGIN
                INSERT INTO chat_search_fts(rowid, search_text)
                VALUES (new.rowid, new.search_text);
            END;

            CREATE TRIGGER IF NOT EXISTS chat_search_docs_ad
            AFTER DELETE ON chat_search_docs BEGIN
                INSERT INTO chat_search_fts(chat_search_fts, rowid, search_text)
                VALUES ('delete', old.rowid, old.search_text);
            END;

            CREATE TRIGGER IF NOT EXISTS chat_search_docs_au
            AFTER UPDATE ON chat_search_docs BEGIN
                INSERT INTO chat_search_fts(chat_search_fts, rowid, search_text)
                VALUES ('delete', old.rowid, old.search_text);
                INSERT INTO chat_search_fts(rowid, search_text)
                VALUES (new.rowid, new.search_text);
            END;
        `);
        this.db.exec('DROP INDEX IF EXISTS reliable_messages_sync');
        const messageColumns = new Set(
            this.db.prepare('PRAGMA table_info(reliable_messages)').all()
                .map((row) => String(row.name || ''))
        );
        const ensureColumn = (name, sql) => {
            if (messageColumns.has(name)) return;
            try {
                this.db.exec(sql);
            } catch (error) {
                if (!/duplicate column name/i.test(String(error && error.message || error))) {
                    throw error;
                }
            }
            messageColumns.add(name);
        };
        ensureColumn('payload_blob',
            'ALTER TABLE reliable_messages ADD COLUMN payload_blob BLOB');
        ensureColumn('payload_codec',
            "ALTER TABLE reliable_messages ADD COLUMN payload_codec TEXT NOT NULL DEFAULT 'json-v1'");
        ensureColumn('payload_bytes',
            'ALTER TABLE reliable_messages ADD COLUMN payload_bytes INTEGER NOT NULL DEFAULT 0');
        ensureColumn('event_seq',
            'ALTER TABLE reliable_messages ADD COLUMN event_seq INTEGER');
        this.db.exec(`
            CREATE UNIQUE INDEX IF NOT EXISTS reliable_messages_event_seq
                ON reliable_messages(event_seq);
        `);
        const eventMax = this.db.prepare(
            'SELECT COALESCE(MAX(sequence), 0) AS value FROM message_events'
        ).get();
        const messageMax = this.db.prepare(
            'SELECT COALESCE(MAX(event_seq), 0) AS value FROM reliable_messages'
        ).get();
        this.db.prepare(`
            INSERT INTO event_clock(singleton, value)
            VALUES (1, ?)
            ON CONFLICT(singleton) DO UPDATE SET
                value = MAX(event_clock.value, excluded.value)
        `).run(Math.max(Number(eventMax.value) || 0, Number(messageMax.value) || 0));
    }

    execBusy(sql, attempts) {
        const max = Math.max(1, Number(attempts) || 120);
        for (let attempt = 0; attempt < max; attempt += 1) {
            try {
                this.db.exec(String(sql || ''));
                return;
            } catch (error) {
                const code = Number(error && error.errcode);
                if ((code !== 5 && code !== 6) || attempt + 1 >= max) throw error;
                Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 100);
            }
        }
    }

    transaction(work) {
        this.execBusy('BEGIN IMMEDIATE;');
        try {
            const result = work();
            this.execBusy('COMMIT;');
            return result;
        } catch (error) {
            try { this.execBusy('ROLLBACK;'); } catch (_) { /* preserve original error */ }
            throw error;
        }
    }

    upsertSearchMessage(message) {
        const m = message || {};
        const chatId = String(m.chatId || '');
        const messageId = String(m.id || '');
        const seq = Math.max(0, Math.floor(Number(m.seq) || 0));
        if (!chatId || !messageId || !seq) return false;
        const kind = String(m.kind || 'text').toLowerCase();
        const content = String(m.content || '');
        const searchText = searchTextForMessage(m).toLowerCase();
        this.db.prepare(`
            INSERT INTO chat_search_docs
                (chat_id, message_id, seq, kind, content, search_text,
                 sender_id, created_ms, recalled)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(chat_id, message_id) DO UPDATE SET
                seq = excluded.seq,
                kind = excluded.kind,
                content = excluded.content,
                search_text = excluded.search_text,
                sender_id = excluded.sender_id,
                created_ms = excluded.created_ms,
                recalled = excluded.recalled
        `).run(
            chatId,
            messageId,
            seq,
            kind,
            content,
            searchText,
            String(m.senderId || ''),
            searchCreatedMs(m),
            m.recalled === true ? 1 : 0
        );
        return true;
    }

    deleteSearchMessages(chatId, messageIds) {
        const chat = String(chatId || '');
        const ids = (Array.isArray(messageIds) ? messageIds : [])
            .map((id) => String(id || ''))
            .filter(Boolean);
        if (!chat || !ids.length) return 0;
        const statement = this.db.prepare(
            'DELETE FROM chat_search_docs WHERE chat_id = ? AND message_id = ?'
        );
        let deleted = 0;
        this.transaction(() => {
            ids.forEach((id) => {
                deleted += Number(statement.run(chat, id).changes) || 0;
            });
        });
        return deleted;
    }

    deleteChatSearchIndex(chatId) {
        const chat = String(chatId || '');
        if (!chat) return 0;
        return this.transaction(() => {
            const deleted = Number(this.db.prepare(
                'DELETE FROM chat_search_docs WHERE chat_id = ?'
            ).run(chat).changes) || 0;
            this.db.prepare(
                'DELETE FROM reliability_metadata WHERE key = ?'
            ).run('chat-search-backfill-v1:' + chat);
            return deleted;
        });
    }

    backfillChatSearchIndex(chatId, options) {
        const chat = String(chatId || '');
        if (!chat) return { indexed: 0, complete: false };
        const marker = 'chat-search-backfill-v1:' + chat;
        if (this.metadata(marker)) {
            return { indexed: 0, complete: true, cached: true };
        }
        const maxMessages = Math.max(
            1,
            Number(options && options.maxMessages) || Number.MAX_SAFE_INTEGER
        );
        let indexed = 0;
        const hot = this.db.prepare(`
            SELECT * FROM reliable_messages
            WHERE chat_id = ?
            ORDER BY seq ASC
        `).all(chat);
        for (const row of hot) {
            if (indexed >= maxMessages) {
                return { indexed, complete: false };
            }
            if (this.upsertSearchMessage(decodeMessagePayload(row))) indexed += 1;
        }
        const segments = this.db.prepare(`
            SELECT * FROM archived_message_segments
            WHERE chat_id = ?
            ORDER BY first_seq ASC
        `).all(chat);
        for (const segment of segments) {
            let entries = [];
            try {
                entries = decodeMessageSegment(segment.blob, segment.codec);
            } catch (_) {
                continue;
            }
            for (const entry of entries) {
                if (indexed >= maxMessages) {
                    return { indexed, complete: false };
                }
                if (this.upsertSearchMessage(entry.message)) indexed += 1;
            }
        }
        const deleted = this.db.prepare(`
            SELECT message_id FROM archived_message_overlays
            WHERE chat_id = ? AND deleted = 1
        `).all(chat);
        deleted.forEach((row) => {
            this.db.prepare(`
                DELETE FROM chat_search_docs
                WHERE chat_id = ? AND message_id = ?
            `).run(chat, String(row.message_id || ''));
        });
        this.setMetadata(marker, JSON.stringify({
            indexed,
            completedAt: this.now()
        }));
        return { indexed, complete: true };
    }

    searchMessages(chatId, options) {
        const chat = String(chatId || '');
        const opts = options || {};
        const limit = Math.max(1, Math.min(200, Number(opts.limit) || 100));
        const before = Math.max(0, Number(opts.before) || 0);
        const minimumSeq = Math.max(0, Number(opts.minimumSeq) || 0);
        const fromMs = Math.max(0, Number(opts.fromMs) || 0);
        const toMs = Math.max(0, Number(opts.toMs) || 0);
        const memberId = String(opts.memberId || '');
        const kinds = normalizeSearchKinds(opts.kind);
        const query = String(opts.query || '').trim().toLowerCase();
        if (!chat) {
            return { messages: [], total: 0, hasMore: false, nextBefore: 0 };
        }

        this.backfillChatSearchIndex(chat);

        const useFts = Array.from(query).length >= 3;
        const source = useFts
            ? `chat_search_fts
               JOIN chat_search_docs d ON d.rowid = chat_search_fts.rowid`
            : 'chat_search_docs d';
        const conditions = [
            'd.chat_id = ?',
            'd.seq > ?',
            'd.recalled = 0',
            "d.kind <> 'system'"
        ];
        const params = [chat, minimumSeq];
        if (query) {
            conditions.push(useFts
                ? 'chat_search_fts MATCH ?'
                : 'instr(d.search_text, ?) > 0');
            params.push(useFts
                ? '"' + query.replace(/"/g, '""') + '"'
                : query);
        }
        if (memberId) {
            conditions.push('d.sender_id = ?');
            params.push(memberId);
        }
        if (kinds.length) {
            conditions.push(
                'd.kind IN (' + kinds.map(() => '?').join(',') + ')'
            );
            params.push(...kinds);
        }
        if (fromMs) {
            conditions.push('d.created_ms >= ?');
            params.push(fromMs);
        }
        if (toMs) {
            conditions.push('d.created_ms < ?');
            params.push(toMs);
        }
        const totalRow = this.db.prepare(`
            SELECT COUNT(*) AS count
            FROM ${source}
            WHERE ${conditions.join(' AND ')}
        `).get(...params);
        const pageConditions = conditions.slice();
        const pageParams = params.slice();
        if (before) {
            pageConditions.push('d.seq < ?');
            pageParams.push(before);
        }
        const rows = this.db.prepare(`
            SELECT d.message_id, d.seq, d.kind, d.content, d.sender_id,
                   d.created_ms
            FROM ${source}
            WHERE ${pageConditions.join(' AND ')}
            ORDER BY d.seq DESC
            LIMIT ?
        `).all(...pageParams, limit + 1);
        const hasMore = rows.length > limit;
        const messages = rows.slice(0, limit).map((row) => ({
            id: String(row.message_id),
            seq: Number(row.seq) || 0,
            kind: String(row.kind || 'text'),
            content: String(row.content || ''),
            senderId: String(row.sender_id || ''),
            createdAt: Number(row.created_ms) > 0
                ? new Date(Number(row.created_ms)).toISOString()
                : ''
        }));
        return {
            messages,
            total: Number(totalRow && totalRow.count) || 0,
            hasMore,
            nextBefore: messages.length
                ? Number(messages[messages.length - 1].seq) || 0
                : 0
        };
    }

    nextEventSequence() {
        this.db.prepare(`
            INSERT INTO event_clock(singleton, value)
            VALUES (1, 1)
            ON CONFLICT(singleton) DO UPDATE SET value = event_clock.value + 1
        `).run();
        return Number(this.db.prepare(
            'SELECT value FROM event_clock WHERE singleton = 1'
        ).get().value) || 0;
    }

    appendEvent(type, entityId, version, payload, createdAt, options) {
        const eventId = this.uid('evt');
        const at = String(createdAt || this.now());
        const referenceOnly = !!(options && options.referenceOnly);
        const sequence = this.nextEventSequence();
        this.db.prepare(`
            INSERT INTO message_events
                (sequence, event_id, type, entity_id, version, payload_json, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?)
        `).run(sequence, eventId, String(type || ''), String(entityId || ''),
            Number(version) || 0, referenceOnly ? 'null' : stableJson(payload || {}), at);
        return eventId;
    }

    recordEvent(type, entityId, version, payload, createdAt) {
        return this.transaction(() =>
            this.appendEvent(type, entityId, version, payload, createdAt)
        );
    }

    ensureChatSequence(chatId, lastSeq) {
        const chat = String(chatId || '');
        const seq = Math.max(0, Math.floor(Number(lastSeq) || 0));
        if (!chat) return 0;
        const at = this.now();
        this.db.prepare(`
            INSERT INTO chat_sequence(chat_id, last_seq, updated_at)
            VALUES (?, ?, ?)
            ON CONFLICT(chat_id) DO UPDATE SET
                last_seq = MAX(chat_sequence.last_seq, excluded.last_seq),
                updated_at = excluded.updated_at
        `).run(chat, seq, at);
        const row = this.db.prepare(
            'SELECT last_seq FROM chat_sequence WHERE chat_id = ?'
        ).get(chat);
        return row ? Number(row.last_seq) || 0 : 0;
    }

    reserveMessage(input) {
        const message = Object.assign({}, input || {});
        const chatId = String(message.chatId || '');
        const senderId = String(message.senderId || '');
        const clientId = String(message.clientId || '').slice(0, 80);
        const messageId = String(message.id || this.uid('m'));
        if (!chatId || !senderId) throw new Error('chatId and senderId are required');

        return this.transaction(() => {
            if (clientId) {
                const duplicate = this.db.prepare(`
                    SELECT * FROM reliable_messages
                    WHERE chat_id = ? AND sender_id = ? AND client_id = ?
                `).get(chatId, senderId, clientId);
                if (duplicate) {
                    return {
                        duplicate: true,
                        message: decodeMessagePayload(duplicate),
                        seq: Number(duplicate.seq),
                        eventId: ''
                    };
                }
            }

            const sameId = this.db.prepare(
                'SELECT * FROM reliable_messages WHERE message_id = ?'
            ).get(messageId);
            if (sameId) {
                return {
                    duplicate: true,
                    message: decodeMessagePayload(sameId),
                    seq: Number(sameId.seq),
                    eventId: ''
                };
            }

            const row = this.db.prepare(
                'SELECT last_seq FROM chat_sequence WHERE chat_id = ?'
            ).get(chatId);
            const seq = (row ? Number(row.last_seq) : 0) + 1;
            const createdAt = String(message.createdAt || this.now());
            const persisted = Object.assign({}, message, {
                id: messageId,
                chatId,
                senderId,
                seq,
                createdAt
            });
            if (clientId) persisted.clientId = clientId;

            this.db.prepare(`
                INSERT INTO chat_sequence(chat_id, last_seq, updated_at)
                VALUES (?, ?, ?)
                ON CONFLICT(chat_id) DO UPDATE SET
                    last_seq = excluded.last_seq,
                    updated_at = excluded.updated_at
            `).run(chatId, seq, createdAt);
            const encodedPayload = encodeMessagePayload(persisted);
            const eventSeq = this.nextEventSequence();
            this.db.prepare(`
                INSERT INTO reliable_messages
                    (message_id, chat_id, sender_id, client_id, seq, payload_json,
                     payload_blob, payload_codec, payload_bytes, event_seq, created_at)
                VALUES (?, ?, ?, ?, ?, '', ?, ?, ?, ?, ?)
            `).run(messageId, chatId, senderId, clientId || null, seq,
                encodedPayload.blob,
                encodedPayload.codec,
                encodedPayload.originalBytes,
                eventSeq,
                createdAt);
            this.upsertSearchMessage(persisted);
            const eventId = 'message-created-' + eventSeq;
            return { duplicate: false, message: persisted, seq, eventId };
        });
    }

    importMessages(chatId, messages) {
        const chat = String(chatId || '');
        if (!chat) throw new Error('chatId is required');
        const rows = (Array.isArray(messages) ? messages : [])
            .filter((message) => message && message.id && Number(message.seq) > 0);
        let imported = 0;
        let existing = 0;
        let conflicts = 0;

        this.transaction(() => {
            const byId = this.db.prepare(
                'SELECT chat_id, seq FROM reliable_messages WHERE message_id = ?'
            );
            const bySequence = this.db.prepare(
                'SELECT message_id FROM reliable_messages WHERE chat_id = ? AND seq = ?'
            );
            const byClient = this.db.prepare(`
                SELECT message_id FROM reliable_messages
                WHERE chat_id = ? AND sender_id = ? AND client_id = ?
            `);
            const insert = this.db.prepare(`
                INSERT INTO reliable_messages
                    (message_id, chat_id, sender_id, client_id, seq, payload_json,
                     payload_blob, payload_codec, payload_bytes, created_at)
                VALUES (?, ?, ?, ?, ?, '', ?, ?, ?, ?)
            `);
            rows.forEach((message) => {
                const id = String(message.id);
                const sameId = byId.get(id);
                if (sameId) {
                    if (String(sameId.chat_id) === chat) existing += 1;
                    else conflicts += 1;
                    return;
                }
                const seq = Math.floor(Number(message.seq));
                const occupied = bySequence.get(chat, seq);
                if (occupied) {
                    conflicts += 1;
                    return;
                }
                const senderId = String(message.senderId || 'unknown');
                const clientId = String(message.clientId || '').slice(0, 80) || null;
                if (clientId && byClient.get(chat, senderId, clientId)) {
                    existing += 1;
                    return;
                }
                const createdAt = String(message.createdAt || this.now());
                const persisted = Object.assign({}, message, {
                    id,
                    chatId: chat,
                    senderId,
                    seq,
                    createdAt
                });
                const encodedPayload = encodeMessagePayload(persisted);
                insert.run(id, chat, senderId, clientId, seq,
                    encodedPayload.blob, encodedPayload.codec,
                    encodedPayload.originalBytes, createdAt);
                this.upsertSearchMessage(persisted);
                imported += 1;
            });

            const row = this.db.prepare(`
                SELECT MAX(seq) AS last_seq
                FROM reliable_messages
                WHERE chat_id = ?
            `).get(chat);
            const lastSeq = row ? Number(row.last_seq) || 0 : 0;
            if (lastSeq > 0) {
                this.db.prepare(`
                    INSERT INTO chat_sequence(chat_id, last_seq, updated_at)
                    VALUES (?, ?, ?)
                    ON CONFLICT(chat_id) DO UPDATE SET
                        last_seq = MAX(chat_sequence.last_seq, excluded.last_seq),
                        updated_at = excluded.updated_at
                `).run(chat, lastSeq, this.now());
            }
        });

        return { imported, existing, conflicts, total: rows.length };
    }

    archivedOverlays(chatId) {
        const rows = this.db.prepare(`
            SELECT * FROM archived_message_overlays WHERE chat_id = ?
        `).all(String(chatId || ''));
        return new Map(rows.map((row) => [String(row.message_id), row]));
    }

    applyArchivedOverlay(message, overlays) {
        const row = overlays.get(String(message.id || ''));
        if (!row) return message;
        if (Number(row.deleted) === 1) return null;
        if (row.payload_blob) {
            return decodeMessagePayload({
                message_id: row.message_id,
                chat_id: row.chat_id,
                sender_id: message.senderId,
                client_id: message.clientId || null,
                seq: message.seq,
                payload_blob: row.payload_blob,
                payload_codec: row.payload_codec,
                created_at: message.createdAt
            });
        }
        return message;
    }

    messageById(chatId, messageId) {
        const chat = String(chatId || '');
        const id = String(messageId || '');
        if (!chat || !id) return null;
        const hot = this.db.prepare(`
            SELECT * FROM reliable_messages
            WHERE chat_id = ? AND message_id = ?
        `).get(chat, id);
        if (hot) return decodeMessagePayload(hot);
        const overlays = this.archivedOverlays(chat);
        const overlay = overlays.get(id);
        if (overlay && Number(overlay.deleted) === 1) return null;
        const segments = this.db.prepare(`
            SELECT * FROM archived_message_segments
            WHERE chat_id = ?
            ORDER BY last_seq DESC
            LIMIT 64
        `).all(chat);
        for (const segment of segments) {
            let entries;
            try {
                entries = decodeMessageSegment(segment.blob, segment.codec);
            } catch (_) {
                continue;
            }
            for (const entry of entries) {
                if (!entry || !entry.message
                    || String(entry.message.id || '') !== id) continue;
                return this.applyArchivedOverlay(entry.message, overlays);
            }
        }
        return null;
    }

    messagesFromSegments(chatId, direction, boundary, floor, cap) {
        const before = direction === 'older';
        const rows = before
            ? this.db.prepare(`
                SELECT * FROM archived_message_segments
                WHERE chat_id = ? AND first_seq < ? AND last_seq > ?
                ORDER BY last_seq DESC
                LIMIT 64
            `).all(String(chatId || ''), Number(boundary), floor)
            : this.db.prepare(`
                SELECT * FROM archived_message_segments
                WHERE chat_id = ? AND last_seq > ? AND last_seq > ?
                ORDER BY first_seq ASC
                LIMIT 64
            `).all(String(chatId || ''), Number(boundary), floor);
        const overlays = this.archivedOverlays(chatId);
        const out = [];
        for (const segment of rows) {
            let entries;
            try {
                entries = decodeMessageSegment(segment.blob, segment.codec);
            } catch (_) {
                continue;
            }
            for (const entry of entries) {
                const message = this.applyArchivedOverlay(
                    entry.message,
                    overlays
                );
                if (!message) continue;
                const seq = Number(message.seq) || 0;
                if (seq <= floor) continue;
                if (before && seq >= boundary) continue;
                if (!before && seq <= boundary) continue;
                out.push(message);
            }
        }
        out.sort((left, right) => Number(left.seq) - Number(right.seq));
        return before ? out.slice(-cap) : out.slice(0, cap);
    }

    compactHotMessages(options) {
        const opts = options || {};
        const keepPerChat = Math.max(256, Number(opts.keepPerChat) || 5000);
        const chunkSize = Math.min(2048, Math.max(64, Number(opts.chunkSize) || 512));
        const maxSegments = Math.max(1, Number(opts.maxSegments) || 8);
        const chats = this.db.prepare(
            'SELECT chat_id, last_seq FROM chat_sequence ORDER BY chat_id'
        ).all();
        let archivedSegments = 0;
        let archivedMessages = 0;
        for (const chat of chats) {
            if (archivedSegments >= maxSegments) break;
            const chatId = String(chat.chat_id || '');
            const cutoff = Number(chat.last_seq) - keepPerChat;
            if (!chatId || cutoff <= 0) continue;
            const archived = this.db.prepare(`
                SELECT COALESCE(MAX(last_seq), 0) AS last_seq
                FROM archived_message_segments WHERE chat_id = ?
            `).get(chatId);
            const after = Number(archived.last_seq) || 0;
            if (after >= cutoff) continue;
            const rows = this.db.prepare(`
                SELECT * FROM reliable_messages
                WHERE chat_id = ? AND seq > ? AND seq <= ?
                ORDER BY seq ASC
                LIMIT ?
            `).all(chatId, after, cutoff, chunkSize);
            if (rows.length < Math.min(chunkSize, cutoff - after)) break;
            const encoded = encodeMessageSegment(rows);
            const firstEvent = Math.min(...rows.map((row) => Number(row.event_seq) || 0));
            const lastEvent = Math.max(...rows.map((row) => Number(row.event_seq) || 0));
            this.transaction(() => {
                this.db.prepare(`
                    INSERT INTO archived_message_segments
                        (chat_id, first_seq, last_seq, message_count,
                         first_event_seq, last_event_seq, codec, original_bytes,
                         blob, created_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                `).run(
                    chatId,
                    Number(rows[0].seq),
                    Number(rows[rows.length - 1].seq),
                    rows.length,
                    firstEvent,
                    lastEvent,
                    encoded.codec,
                    encoded.originalBytes,
                    encoded.blob,
                    this.now()
                );
                const remove = this.db.prepare(
                    'DELETE FROM reliable_messages WHERE chat_id = ? AND seq = ?'
                );
                rows.forEach((row) => remove.run(chatId, Number(row.seq)));
            });
            archivedSegments += 1;
            archivedMessages += rows.length;
        }
        return { segments: archivedSegments, messages: archivedMessages };
    }

    messagesAfter(chatId, afterSeq, limit, minimumSeq) {
        const cap = Math.min(1001, Math.max(1, Number(limit) || 200));
        const floor = Math.max(
            Math.max(0, Number(afterSeq) || 0),
            Math.max(0, Number(minimumSeq) || 0)
        );
        const hot = this.db.prepare(`
            SELECT * FROM reliable_messages
            WHERE chat_id = ? AND seq > ?
            ORDER BY seq ASC
            LIMIT ?
        `).all(String(chatId || ''), floor, cap)
            .map(decodeMessagePayload);
        const archived = this.messagesFromSegments(
            chatId, 'newer', floor, floor, cap
        );
        const merged = new Map();
        archived.concat(hot).forEach((message) => {
            merged.set(Number(message.seq), message);
        });
        return Array.from(merged.values())
            .sort((left, right) => Number(left.seq) - Number(right.seq))
            .slice(0, cap);
    }

    messagesBefore(chatId, beforeSeq, limit, minimumSeq) {
        const cap = Math.min(1001, Math.max(1, Number(limit) || 200));
        const before = Number(beforeSeq) > 0 ? Number(beforeSeq) : Number.MAX_SAFE_INTEGER;
        const floor = Math.max(0, Number(minimumSeq) || 0);
        const hot = this.db.prepare(`
            SELECT * FROM reliable_messages
            WHERE chat_id = ? AND seq < ? AND seq > ?
            ORDER BY seq DESC
            LIMIT ?
        `).all(String(chatId || ''), before, floor, cap)
            .reverse()
            .map(decodeMessagePayload);
        const archived = this.messagesFromSegments(
            chatId, 'older', before, floor, cap
        );
        const merged = new Map();
        hot.concat(archived).forEach((message) => {
            merged.set(Number(message.seq), message);
        });
        return Array.from(merged.values())
            .sort((left, right) => Number(left.seq) - Number(right.seq))
            .slice(-cap);
    }

    /*
     * 历史页直接以可靠库为准时，撤回、红包/转账状态、阅后即焚标记也必须同步回来，
     * 否则客户端翻到旧页会看到状态更新前的副本。
     */
    syncMessages(chatId, messages) {
        const chat = String(chatId || '');
        const rows = (Array.isArray(messages) ? messages : [])
            .filter((message) => message && message.id && String(message.chatId || '') === chat);
        if (!chat || !rows.length) return 0;
        let updated = 0;
        this.transaction(() => {
            const statement = this.db.prepare(`
                UPDATE reliable_messages
                SET payload_json = '', payload_blob = ?, payload_codec = ?,
                    payload_bytes = ?, created_at = ?
                WHERE message_id = ? AND chat_id = ?
            `);
            const overlay = this.db.prepare(`
                INSERT INTO archived_message_overlays
                    (chat_id, message_id, deleted, payload_json, payload_blob,
                     payload_codec, payload_bytes, updated_at)
                VALUES (?, ?, 0, '', ?, ?, ?, ?)
                ON CONFLICT(chat_id, message_id) DO UPDATE SET
                    deleted = 0,
                    payload_json = '',
                    payload_blob = excluded.payload_blob,
                    payload_codec = excluded.payload_codec,
                    payload_bytes = excluded.payload_bytes,
                    updated_at = excluded.updated_at
            `);
            rows.forEach((message) => {
                const encodedPayload = encodeMessagePayload(message);
                const result = statement.run(
                    encodedPayload.blob,
                    encodedPayload.codec,
                    encodedPayload.originalBytes,
                    String(message.createdAt || this.now()),
                    String(message.id),
                    chat
                );
                const changes = Number(result.changes) || 0;
                updated += changes;
                if (!changes && Number(message.seq) > 0) {
                    overlay.run(
                        chat,
                        String(message.id),
                        encodedPayload.blob,
                        encodedPayload.codec,
                        encodedPayload.originalBytes,
                        this.now()
                    );
                }
                this.upsertSearchMessage(Object.assign({}, message, {
                    chatId: chat
                }));
            });
        });
        return updated;
    }

    deleteMessages(chatId, messageIds) {
        const chat = String(chatId || '');
        const ids = (Array.isArray(messageIds) ? messageIds : [])
            .map((id) => String(id || ''))
            .filter(Boolean);
        if (!chat || !ids.length) return 0;
        let deleted = 0;
        this.transaction(() => {
            const statement = this.db.prepare(
                'DELETE FROM reliable_messages WHERE chat_id = ? AND message_id = ?'
            );
            const overlay = this.db.prepare(`
                INSERT INTO archived_message_overlays
                    (chat_id, message_id, deleted, payload_json, payload_blob,
                     payload_codec, payload_bytes, updated_at)
                VALUES (?, ?, 1, '', NULL, 'json-v1', 0, ?)
                ON CONFLICT(chat_id, message_id) DO UPDATE SET
                    deleted = 1, payload_json = '', payload_blob = NULL,
                    payload_bytes = 0, updated_at = excluded.updated_at
            `);
            ids.forEach((id) => {
                const changes = Number(statement.run(chat, id).changes) || 0;
                deleted += changes;
                if (!changes) {
                    overlay.run(chat, id, this.now());
                    deleted += 1;
                }
            });
        });
        this.deleteSearchMessages(chat, ids);
        return deleted;
    }

    messageCount(chatId) {
        const hot = this.db.prepare(
            'SELECT COUNT(*) AS count FROM reliable_messages WHERE chat_id = ?'
        ).get(String(chatId || ''));
        const archived = this.db.prepare(`
            SELECT COALESCE(SUM(message_count), 0) AS count
            FROM archived_message_segments WHERE chat_id = ?
        `).get(String(chatId || ''));
        const deleted = this.db.prepare(`
            SELECT COUNT(*) AS count FROM archived_message_overlays
            WHERE chat_id = ? AND deleted = 1
        `).get(String(chatId || ''));
        return Math.max(0,
            (Number(hot.count) || 0)
            + (Number(archived.count) || 0)
            - (Number(deleted.count) || 0)
        );
    }

    firstSequence(chatId) {
        const hot = this.db.prepare(`
            SELECT seq FROM reliable_messages
            WHERE chat_id = ?
            ORDER BY seq ASC
            LIMIT 1
        `).get(String(chatId || ''));
        const archived = this.db.prepare(`
            SELECT first_seq FROM archived_message_segments
            WHERE chat_id = ? ORDER BY first_seq ASC LIMIT 1
        `).get(String(chatId || ''));
        const values = [Number(hot && hot.seq) || 0, Number(archived && archived.first_seq) || 0]
            .filter((value) => value > 0);
        return values.length ? Math.min(...values) : 0;
    }

    lastSequence(chatId) {
        const row = this.db.prepare(
            'SELECT last_seq FROM chat_sequence WHERE chat_id = ?'
        ).get(String(chatId || ''));
        return row ? Number(row.last_seq) || 0 : 0;
    }

    deleteChatMessages(chatId) {
        const chat = String(chatId || '');
        return this.transaction(() => {
            const archived = this.db.prepare(`
                SELECT COALESCE(SUM(message_count), 0) AS count
                FROM archived_message_segments WHERE chat_id = ?
            `).get(chat);
            const deletedArchived = this.db.prepare(`
                SELECT COUNT(*) AS count FROM archived_message_overlays
                WHERE chat_id = ? AND deleted = 1
            `).get(chat);
            const hot = Number(this.db.prepare(
                'DELETE FROM reliable_messages WHERE chat_id = ?'
            ).run(chat).changes) || 0;
            this.db.prepare(
                'DELETE FROM archived_message_segments WHERE chat_id = ?'
            ).run(chat);
            this.db.prepare(
                'DELETE FROM archived_message_overlays WHERE chat_id = ?'
            ).run(chat);
            this.db.prepare(
                'DELETE FROM chat_search_docs WHERE chat_id = ?'
            ).run(chat);
            this.db.prepare(
                'DELETE FROM reliability_metadata WHERE key = ?'
            ).run('chat-search-backfill-v1:' + chat);
            return Math.max(0,
                hot
                + (Number(archived && archived.count) || 0)
                - (Number(deletedArchived && deletedArchived.count) || 0)
            );
        });
    }

    metadata(key) {
        const row = this.db.prepare(
            'SELECT value FROM reliability_metadata WHERE key = ?'
        ).get(String(key || ''));
        return row ? String(row.value) : '';
    }

    setMetadata(key, value) {
        this.db.prepare(`
            INSERT INTO reliability_metadata(key, value, updated_at)
            VALUES (?, ?, ?)
            ON CONFLICT(key) DO UPDATE SET
                value = excluded.value,
                updated_at = excluded.updated_at
        `).run(String(key || ''), String(value == null ? '' : value), this.now());
    }

    ackDevice(userId, deviceId, chatId, seq) {
        const user = String(userId || '');
        const device = String(deviceId || '');
        const chat = String(chatId || '');
        const value = Math.max(0, Math.floor(Number(seq) || 0));
        if (!user || !device || !chat || !value) return false;
        const at = this.now();
        this.db.prepare(`
            INSERT INTO device_cursors
                (user_id, device_id, chat_id, delivered_seq, read_seq, updated_at)
            VALUES (?, ?, ?, ?, 0, ?)
            ON CONFLICT(user_id, device_id, chat_id) DO UPDATE SET
                delivered_seq = MAX(device_cursors.delivered_seq, excluded.delivered_seq),
                updated_at = excluded.updated_at
        `).run(user, device, chat, value, at);
        return true;
    }

    markDeviceRead(userId, deviceId, chatId, seq) {
        const user = String(userId || '');
        const device = String(deviceId || '');
        const chat = String(chatId || '');
        const value = Math.max(0, Math.floor(Number(seq) || 0));
        if (!user || !device || !chat || !value) return false;
        const at = this.now();
        this.db.prepare(`
            INSERT INTO device_cursors
                (user_id, device_id, chat_id, delivered_seq, read_seq, updated_at)
            VALUES (?, ?, ?, ?, ?, ?)
            ON CONFLICT(user_id, device_id, chat_id) DO UPDATE SET
                delivered_seq = MAX(device_cursors.delivered_seq, excluded.delivered_seq),
                read_seq = MAX(device_cursors.read_seq, excluded.read_seq),
                updated_at = excluded.updated_at
        `).run(user, device, chat, value, value, at);
        return true;
    }

    deviceCursor(userId, deviceId, chatId) {
        const row = this.db.prepare(`
            SELECT delivered_seq, read_seq, updated_at
            FROM device_cursors
            WHERE user_id = ? AND device_id = ? AND chat_id = ?
        `).get(String(userId || ''), String(deviceId || ''), String(chatId || ''));
        return row
            ? {
                deliveredSeq: Number(row.delivered_seq) || 0,
                readSeq: Number(row.read_seq) || 0,
                updatedAt: String(row.updated_at || '')
            }
            : { deliveredSeq: 0, readSeq: 0, updatedAt: '' };
    }

    eventsAfter(sequence, limit) {
        const cap = Math.min(1000, Math.max(1, Number(limit) || 200));
        const after = Math.max(0, Number(sequence) || 0);
        const eventRows = this.db.prepare(`
            SELECT sequence, event_id, type, entity_id, version, payload_json, created_at
            FROM message_events
            WHERE sequence > ?
            ORDER BY sequence ASC
            LIMIT ?
        `).all(after, cap);
        const messageRows = this.db.prepare(`
            SELECT * FROM reliable_messages
            WHERE event_seq > ?
            ORDER BY event_seq ASC
            LIMIT ?
        `).all(after, cap);
        const events = eventRows.map((row) => {
            let payload = JSON.parse(row.payload_json || 'null');
            if ((String(row.type) === 'message.created'
                || String(row.type) === 'message.imported')
                && (!payload || !payload.message)) {
                const message = this.db.prepare(
                    'SELECT * FROM reliable_messages WHERE message_id = ?'
                ).get(String(row.entity_id || ''));
                const decoded = decodeMessagePayload(message);
                payload = payload && typeof payload === 'object'
                    ? Object.assign({}, payload, { message: decoded })
                    : decoded;
            }
            return {
                sequence: Number(row.sequence),
                eventId: String(row.event_id),
                type: String(row.type),
                entityId: String(row.entity_id),
                version: Number(row.version),
                payload,
                createdAt: String(row.created_at)
            };
        });
        for (const row of messageRows) {
            events.push({
                sequence: Number(row.event_seq),
                eventId: 'message-created-' + Number(row.event_seq),
                type: 'message.created',
                entityId: String(row.message_id),
                version: Number(row.seq),
                payload: decodeMessagePayload(row),
                createdAt: String(row.created_at)
            });
        }
        const segmentRows = this.db.prepare(`
            SELECT * FROM archived_message_segments
            WHERE last_event_seq > ?
            ORDER BY first_event_seq ASC
            LIMIT 64
        `).all(after);
        for (const segment of segmentRows) {
            let entries;
            try {
                entries = decodeMessageSegment(segment.blob, segment.codec);
            } catch (_) {
                continue;
            }
            const overlays = this.archivedOverlays(segment.chat_id);
            for (const entry of entries) {
                const eventSeq = Number(entry.eventSeq) || 0;
                if (!eventSeq || eventSeq <= after) continue;
                const message = this.applyArchivedOverlay(
                    entry.message,
                    overlays
                );
                if (!message) continue;
                events.push({
                    sequence: eventSeq,
                    eventId: 'message-created-' + eventSeq,
                    type: 'message.created',
                    entityId: String(message.id),
                    version: Number(message.seq),
                    payload: message,
                    createdAt: String(message.createdAt)
                });
            }
        }
        events.sort((left, right) => left.sequence - right.sequence);
        return events.slice(0, cap);
    }

    compactLegacyMessages(limit) {
        const cap = Math.min(5000, Math.max(1, Number(limit) || 1000));
        const rows = this.db.prepare(`
            SELECT * FROM reliable_messages
            WHERE payload_blob IS NULL AND payload_json IS NOT NULL AND payload_json != ''
            LIMIT ?
        `).all(cap);
        if (!rows.length) return 0;
        let updated = 0;
        this.transaction(() => {
            const statement = this.db.prepare(`
                UPDATE reliable_messages
                SET payload_json = '', payload_blob = ?, payload_codec = ?,
                    payload_bytes = ?
                WHERE message_id = ?
            `);
            rows.forEach((row) => {
                const message = decodeMessagePayload(row);
                const encodedPayload = encodeMessagePayload(message);
                updated += Number(statement.run(
                    encodedPayload.blob,
                    encodedPayload.codec,
                    encodedPayload.originalBytes,
                    row.message_id
                ).changes) || 0;
            });
        });
        return updated;
    }

    compactMessageCreatedEvents(limit) {
        const cap = Math.min(10000, Math.max(1, Number(limit) || 2000));
        const rows = this.db.prepare(`
            SELECT sequence, entity_id
            FROM message_events
            WHERE type = 'message.created' OR type = 'message.imported'
            LIMIT ?
        `).all(cap);
        if (!rows.length) return 0;
        let updated = 0;
        this.transaction(() => {
            const move = this.db.prepare(`
                UPDATE reliable_messages
                SET event_seq = ?
                WHERE message_id = ? AND event_seq IS NULL
            `);
            const remove = this.db.prepare(
                'DELETE FROM message_events WHERE sequence = ?'
            );
            rows.forEach((row) => {
                move.run(Number(row.sequence), String(row.entity_id || ''));
                updated += Number(remove.run(Number(row.sequence)).changes) || 0;
            });
        });
        return updated;
    }

    storageStats() {
        const message = this.db.prepare(`
            SELECT
                COUNT(*) AS rows,
                COALESCE(SUM(LENGTH(payload_json)), 0) AS legacyBytes,
                COALESCE(SUM(LENGTH(payload_blob)), 0) AS compactBytes,
                COALESCE(SUM(payload_bytes), 0) AS originalBytes
            FROM reliable_messages
        `).get();
        const events = this.db.prepare(`
            SELECT COUNT(*) AS rows, COALESCE(SUM(LENGTH(payload_json)), 0) AS payloadBytes
            FROM message_events
        `).get();
        const archived = this.db.prepare(`
            SELECT
                COUNT(*) AS segments,
                COALESCE(SUM(message_count), 0) AS messages,
                COALESCE(SUM(LENGTH(blob)), 0) AS bytes,
                COALESCE(SUM(original_bytes), 0) AS originalBytes
            FROM archived_message_segments
        `).get();
        return {
            messages: Number(message.rows) || 0,
            legacyPayloadBytes: Number(message.legacyBytes) || 0,
            compactPayloadBytes: Number(message.compactBytes) || 0,
            originalPayloadBytes: Number(message.originalBytes) || 0,
            events: Number(events.rows) || 0,
            eventPayloadBytes: Number(events.payloadBytes) || 0,
            archivedSegments: Number(archived.segments) || 0,
            archivedMessages: Number(archived.messages) || 0,
            archivedBytes: Number(archived.bytes) || 0,
            archivedOriginalBytes: Number(archived.originalBytes) || 0
        };
    }

    close() {
        if (this.closed) return;
        this.closed = true;
        this.db.close();
    }
}

module.exports = {
    MessageReliabilityStore,
    encodeMessagePayload,
    decodeMessagePayload,
    encodeMessageSegmentEntries
};
