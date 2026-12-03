# Device stress matrix

These fixtures are local-only and are enabled exclusively through launch
environment variables. They never write synthetic data to the backend or the
normal chat cache.

## Profiles

| Profile | Generated data |
|---|---|
| `chats-4000` | 4,000 mixed direct/group conversation rows |
| `chats-10000` | 10,000 mixed conversation rows |
| `chats-100000` | 100,000 mixed conversation rows |
| `messages-1000` | 1,000 messages across 20 groups, first group auto-opens |
| `messages-10000` | 10,000 messages across 20 groups |
| `messages-100000` | 100,000 messages; first group owns 75%, 19 groups share the rest |
| `messages-300000` | 300,000 messages in one default group for the extended history stress run |
| `messages-turbulence` | 10,000-message group plus a live 1,440-row storm with out-of-order replay, duplicate client ids, every message card, mention/unread/flag red badges and missed-call/system states |
| `group-300000-members-10000` | One group with 10,000 members and 300,000 messages |
| `group-2000000-members-10000` | One group with 10,000 members and 2,000,000 messages |
| `contacts-100000` | 100,000 local contacts with unique avatar cache keys |
| `moments-10000` | 10,000 Moments cards |
| `moments-100000` | 100,000 Moments cards |
| `full-100000` | 100k conversations, 100k messages and 100k Moments |

## Optional controls

| Variable | Meaning |
|---|---|
| `XINGYAN_CHAT_STRESS` | Alias for a conversation-list count |
| `XINGYAN_MESSAGE_STRESS` | Alias for a total message count |
| `XINGYAN_MOMENT_STRESS` | Alias for a Moments count |
| `XINGYAN_MOMENT_STRESS_PRELOAD` | Load a fixed number of synthetic Moments before the first frame |
| `XINGYAN_CONTACT_STRESS` | Load an independent local contact count; can be combined with message stress |
| `XINGYAN_GAME_STRESS` | Virtual game-center catalog count |
| `XINGYAN_MUSIC_STRESS` | Virtual music-library track count |
| `XINGYAN_STRESS_GROUPS` | Message stress group count, default 1, maximum 20,000 |
| `XINGYAN_STRESS_MEMBERS` | Members in each synthetic group, default 8, maximum 10,000 |
| `XINGYAN_STRESS_AUTO_OPEN` | `1` opens the first message-stress group automatically |
| `XINGYAN_MESSAGE_TURBULENCE` | `1` enables the local message storm without changing the selected stress profile |

Every message-stress group uses the same message mix: text, long text, mentions,
quotes, recalled messages, files and transfers. The group-info API is also
served locally so ChatInfo and the full-member list can be tested without
network data.

The synthetic stress cap is 2,000,000. The chat UI keeps a bounded active window
and still consumes exactly one prefetched page at a time.
