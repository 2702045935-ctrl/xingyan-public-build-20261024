'use strict';

const fs = require('fs');
const path = require('path');
const { DatabaseSync } = require('node:sqlite');

function stockOf(product) {
  if (!product) return 0;
  if (product.stock !== undefined && product.stock !== null && product.stock !== '') {
    return Math.max(0, Math.floor(Number(product.stock) || 0));
  }
  if (Array.isArray(product.variants)) {
    return product.variants.reduce((sum, variant) =>
      sum + Math.max(0, Math.floor(Number(variant && variant.stock) || 0)), 0);
  }
  return 0;
}

function orderLineCount(line) {
  return Math.max(1, Math.floor(Number(line && line.count) || 1));
}

function mallError(code, message, details) {
  const error = new Error(message);
  error.code = code;
  error.details = details || null;
  return error;
}

class MallInventoryDatabase {
  constructor(options = {}) {
    this.file = String(options.file || options.databaseFile || '');
    if (!this.file) throw new Error('mall inventory database file is required');
    this.now = typeof options.now === 'function'
      ? options.now
      : () => new Date().toISOString();
    fs.mkdirSync(path.dirname(this.file), { recursive: true });
    this.db = new DatabaseSync(this.file);
    try { fs.chmodSync(this.file, 0o600); } catch (_) {}
    this.execBusy('PRAGMA busy_timeout = 10000;');
    this.execBusy(`
      PRAGMA journal_mode = WAL;
      PRAGMA synchronous = FULL;
      PRAGMA foreign_keys = ON;

      CREATE TABLE IF NOT EXISTS mall_product_stock (
        product_id TEXT PRIMARY KEY,
        title TEXT NOT NULL DEFAULT '',
        stock INTEGER NOT NULL DEFAULT 0 CHECK(stock >= 0),
        updated_at TEXT NOT NULL
      );

      CREATE INDEX IF NOT EXISTS mall_product_stock_title
        ON mall_product_stock(title);

      CREATE TABLE IF NOT EXISTS mall_orders (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        paid INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL,
        total_cents INTEGER NOT NULL DEFAULT 0,
        stock_applied INTEGER NOT NULL DEFAULT 0,
        stock_released INTEGER NOT NULL DEFAULT 0,
        order_json TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );

      CREATE INDEX IF NOT EXISTS mall_orders_user_created
        ON mall_orders(user_id, created_at DESC);

      CREATE INDEX IF NOT EXISTS mall_orders_created
        ON mall_orders(created_at DESC);

      CREATE TABLE IF NOT EXISTS mall_stock_ledger (
        sequence INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id TEXT NOT NULL,
        order_id TEXT NOT NULL DEFAULT '',
        before_stock INTEGER NOT NULL,
        after_stock INTEGER NOT NULL,
        delta INTEGER NOT NULL,
        reason TEXT NOT NULL,
        actor TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      );

      CREATE INDEX IF NOT EXISTS mall_stock_ledger_order
        ON mall_stock_ledger(order_id);
    `);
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
    this.execBusy('BEGIN IMMEDIATE');
    try {
      const value = work();
      this.execBusy('COMMIT');
      return value;
    } catch (error) {
      try { this.execBusy('ROLLBACK'); } catch (_) {}
      throw error;
    }
  }

  syncProducts(products) {
    const rows = Array.isArray(products) ? products : [];
    const insert = this.db.prepare(`
      INSERT INTO mall_product_stock(product_id, title, stock, updated_at)
      VALUES(?, ?, ?, ?)
      ON CONFLICT(product_id) DO UPDATE SET title = excluded.title
    `);
    this.transaction(() => {
      for (const product of rows) {
        const id = String(product && product.id || '').trim();
        if (!id) continue;
        insert.run(
          id,
          String(product.title || '').slice(0, 160),
          stockOf(product),
          this.now()
        );
      }
    });
  }

  stocks(ids) {
    const out = {};
    const wanted = Array.from(new Set((ids || []).map(String).filter(Boolean)));
    const get = this.db.prepare(
      'SELECT stock FROM mall_product_stock WHERE product_id = ?'
    );
    for (const id of wanted) {
      const row = get.get(id);
      if (row) out[id] = Number(row.stock) || 0;
    }
    return out;
  }

  stock(productId) {
    const row = this.db.prepare(
      'SELECT stock FROM mall_product_stock WHERE product_id = ?'
    ).get(String(productId || ''));
    return row ? Number(row.stock) || 0 : null;
  }

  setStock(productId, stock, reason = '后台调整', actor = '') {
    const id = String(productId || '').trim();
    if (!id) throw mallError('PRODUCT_NOT_FOUND', '商品不存在');
    const next = Math.max(0, Math.floor(Number(stock) || 0));
    return this.transaction(() => {
      const row = this.db.prepare(`
        SELECT stock FROM mall_product_stock WHERE product_id = ?
      `).get(id);
      if (!row) throw mallError('PRODUCT_NOT_FOUND', '商品不存在', { productId: id });
      const before = Number(row.stock) || 0;
      this.db.prepare(`
        UPDATE mall_product_stock
        SET stock = ?, updated_at = ?
        WHERE product_id = ?
      `).run(next, this.now(), id);
      this.recordStockLocked(
        id, '', before, next, String(reason || '后台调整'), String(actor || '')
      );
      return { before, after: next };
    });
  }

  recordStockLocked(productId, orderId, before, after, reason, actor) {
    this.db.prepare(`
      INSERT INTO mall_stock_ledger(
        product_id, order_id, before_stock, after_stock, delta,
        reason, actor, created_at
      ) VALUES(?, ?, ?, ?, ?, ?, ?, ?)
    `).run(
      String(productId || ''),
      String(orderId || ''),
      Number(before) || 0,
      Number(after) || 0,
      (Number(after) || 0) - (Number(before) || 0),
      String(reason || ''),
      String(actor || ''),
      this.now()
    );
  }

  findStockLineLocked(line) {
    const pid = String(line && line.pid || '').trim();
    if (pid) {
      return this.db.prepare(`
        SELECT product_id, title, stock
        FROM mall_product_stock
        WHERE product_id = ?
      `).get(pid);
    }
    const title = String(line && line.title || '').trim();
    if (!title) return null;
    return this.db.prepare(`
      SELECT product_id, title, stock
      FROM mall_product_stock
      WHERE title = ?
      ORDER BY product_id
      LIMIT 1
    `).get(title);
  }

  applyStockLocked(order) {
    if (!order || order.stockApplied) return;
    for (const line of Array.isArray(order.lines) ? order.lines : []) {
      const count = orderLineCount(line);
      const row = this.findStockLineLocked(line);
      if (!row) {
        throw mallError('PRODUCT_NOT_FOUND', '商品不存在', {
          productId: String(line && line.pid || ''),
          title: String(line && line.title || '')
        });
      }
      const before = Number(row.stock) || 0;
      if (before < count) {
        throw mallError('OUT_OF_STOCK', '商品库存不足', {
          productId: String(row.product_id || ''),
          title: String(row.title || ''),
          stock: before,
          requested: count
        });
      }
      const after = before - count;
      this.db.prepare(`
        UPDATE mall_product_stock
        SET stock = ?, updated_at = ?
        WHERE product_id = ?
      `).run(after, this.now(), String(row.product_id));
      this.recordStockLocked(
        String(row.product_id),
        String(order.id || ''),
        before,
        after,
        '订单出库',
        'system'
      );
    }
    order.stockApplied = true;
  }

  restoreStockLocked(order) {
    if (!order || !order.stockApplied || order.stockReleased) return;
    for (const line of Array.isArray(order.lines) ? order.lines : []) {
      const count = orderLineCount(line);
      const row = this.findStockLineLocked(line);
      if (!row) continue;
      const before = Number(row.stock) || 0;
      const after = before + count;
      this.db.prepare(`
        UPDATE mall_product_stock
        SET stock = ?, updated_at = ?
        WHERE product_id = ?
      `).run(after, this.now(), String(row.product_id));
      this.recordStockLocked(
        String(row.product_id),
        String(order.id || ''),
        before,
        after,
        '订单回库',
        'system'
      );
    }
    order.stockReleased = true;
  }

  createOrder(input) {
    const order = JSON.parse(JSON.stringify(input || {}));
    return this.transaction(() => {
      const existing = this.findOrderLocked(order.id);
      if (existing) {
        if (String(existing.userId) !== String(order.userId)) {
          throw mallError('ORDER_CONFLICT', '订单号已被占用');
        }
        return { created: false, order: existing };
      }
      if (order.paid) this.applyStockLocked(order);
      order.updatedAt = this.now();
      this.insertOrderLocked(order);
      return { created: true, order };
    });
  }

  syncOrders(orders) {
    const rows = Array.isArray(orders) ? orders : [];
    const insert = this.db.prepare(`
      INSERT INTO mall_orders(
        id, user_id, paid, status, total_cents,
        stock_applied, stock_released, order_json, created_at, updated_at
      ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO NOTHING
    `);
    this.transaction(() => {
      for (const order of rows) {
        if (!order || !order.id) continue;
        insert.run(
          String(order.id),
          String(order.userId || ''),
          order.paid ? 1 : 0,
          String(order.status || 'wait'),
          Math.round((Number(order.total) || 0) * 100),
          order.stockApplied ? 1 : 0,
          order.stockReleased ? 1 : 0,
          JSON.stringify(order),
          String(order.createdAt || order.at || this.now()),
          String(order.updatedAt || this.now())
        );
      }
    });
  }

  markPaid(orderId, userId) {
    return this.transaction(() => {
      const order = this.findOrderLocked(orderId, userId);
      if (!order) throw mallError('ORDER_NOT_FOUND', '订单不存在');
      if (!order.paid) {
        this.applyStockLocked(order);
        order.paid = true;
        order.status = 'wait';
        order.paidAt = this.now();
      }
      order.updatedAt = this.now();
      this.saveOrderLocked(order);
      return order;
    });
  }

  cancelOrder(orderId, userId, actor = 'buyer') {
    return this.transaction(() => {
      const order = this.findOrderLocked(orderId, userId);
      if (!order) throw mallError('ORDER_NOT_FOUND', '订单不存在');
      if (!['paying', 'grouping', 'wait'].includes(order.status)) {
        throw mallError('ORDER_STATE', '当前订单不能取消');
      }
      this.restoreStockLocked(order);
      order.status = 'cancel';
      order.cancelAt = this.now();
      order.updatedAt = this.now();
      order.logistics = Array.isArray(order.logistics) ? order.logistics : [];
      order.logistics.push({
        time: this.now(),
        text: actor === 'buyer' ? '买家取消订单' : '管理员取消订单',
        src: actor
      });
      this.saveOrderLocked(order);
      return order;
    });
  }

  confirmOrder(orderId, userId) {
    return this.transaction(() => {
      const order = this.findOrderLocked(orderId, userId);
      if (!order) throw mallError('ORDER_NOT_FOUND', '订单不存在');
      if (order.status !== 'shipped') {
        throw mallError('ORDER_STATE', '当前订单不能确认收货');
      }
      order.status = 'done';
      order.doneAt = this.now();
      order.updatedAt = this.now();
      order.logistics = Array.isArray(order.logistics) ? order.logistics : [];
      order.logistics.push({ time: this.now(), text: '买家确认收货', src: 'buyer' });
      this.saveOrderLocked(order);
      return order;
    });
  }

  saveOrder(order) {
    return this.transaction(() => {
      const next = JSON.parse(JSON.stringify(order || {}));
      next.updatedAt = next.updatedAt || this.now();
      this.saveOrderLocked(next);
      return next;
    });
  }

  findOrderLocked(id, userId) {
    const row = this.db.prepare(
      'SELECT order_json FROM mall_orders WHERE id = ?'
    ).get(String(id || ''));
    if (!row) return null;
    let order = {};
    try { order = JSON.parse(String(row.order_json || '{}')); } catch (_) {}
    if (userId && String(order.userId) !== String(userId)) return null;
    return order;
  }

  findOrder(id, userId) {
    return this.findOrderLocked(id, userId);
  }

  listOrders(options = {}) {
    const userId = String(options.userId || '');
    const limit = Math.max(1, Math.min(5000, Number(options.limit) || 200));
    const rows = userId
      ? this.db.prepare(`
          SELECT order_json FROM mall_orders
          WHERE user_id = ?
          ORDER BY created_at DESC
          LIMIT ?
        `).all(userId, limit)
      : this.db.prepare(`
          SELECT order_json FROM mall_orders
          ORDER BY created_at DESC
          LIMIT ?
        `).all(limit);
    return rows.map((row) => {
      try { return JSON.parse(String(row.order_json || '{}')); } catch (_) { return {}; }
    });
  }

  stats() {
    const row = this.db.prepare(`
      SELECT
        COUNT(*) AS orders,
        SUM(CASE WHEN paid = 1 AND status != 'cancel' THEN 1 ELSE 0 END) AS paid_orders,
        SUM(CASE WHEN paid = 1 AND status != 'cancel' THEN total_cents ELSE 0 END) AS gmv_cents,
        SUM(CASE WHEN status IN ('wait', 'grouping') THEN 1 ELSE 0 END) AS waiting_ship,
        SUM(CASE WHEN status = 'shipped' THEN 1 ELSE 0 END) AS shipping
      FROM mall_orders
    `).get() || {};
    return {
      orders: Number(row.orders) || 0,
      paidOrders: Number(row.paid_orders) || 0,
      gmv: (Number(row.gmv_cents) || 0) / 100,
      waitingShip: Number(row.waiting_ship) || 0,
      shipping: Number(row.shipping) || 0
    };
  }

  inventoryLogs(limit = 1000) {
    return this.db.prepare(`
      SELECT
        sequence AS id,
        product_id AS productId,
        order_id AS orderId,
        before_stock AS before,
        after_stock AS after,
        delta,
        reason,
        actor AS by,
        created_at AS at
      FROM mall_stock_ledger
      ORDER BY sequence DESC
      LIMIT ?
    `).all(Math.max(1, Math.min(5000, Number(limit) || 1000)));
  }

  insertOrderLocked(order) {
    this.db.prepare(`
      INSERT INTO mall_orders(
        id, user_id, paid, status, total_cents,
        stock_applied, stock_released, order_json, created_at, updated_at
      ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `).run(
      String(order.id || ''),
      String(order.userId || ''),
      order.paid ? 1 : 0,
      String(order.status || 'paying'),
      Math.round((Number(order.total) || 0) * 100),
      order.stockApplied ? 1 : 0,
      order.stockReleased ? 1 : 0,
      JSON.stringify(order),
      String(order.createdAt || order.at || this.now()),
      String(order.updatedAt || this.now())
    );
  }

  saveOrderLocked(order) {
    const existing = this.db.prepare(
      'SELECT id FROM mall_orders WHERE id = ?'
    ).get(String(order.id || ''));
    if (!existing) {
      this.insertOrderLocked(order);
      return;
    }
    this.db.prepare(`
      UPDATE mall_orders SET
        user_id = ?,
        paid = ?,
        status = ?,
        total_cents = ?,
        stock_applied = ?,
        stock_released = ?,
        order_json = ?,
        updated_at = ?
      WHERE id = ?
    `).run(
      String(order.userId || ''),
      order.paid ? 1 : 0,
      String(order.status || 'paying'),
      Math.round((Number(order.total) || 0) * 100),
      order.stockApplied ? 1 : 0,
      order.stockReleased ? 1 : 0,
      JSON.stringify(order),
      String(order.updatedAt || this.now()),
      String(order.id || '')
    );
  }

  close() {
    try { this.db.close(); } catch (_) {}
  }
}

module.exports = { MallInventoryDatabase, stockOf };
