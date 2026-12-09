# First-frame delay audit

## Rule

A user-visible route must render from data already in memory, local storage,
or the image cache before waiting for the network. Network work may refresh the
current frame, but must not own navigation, touch feedback, or the first image.

## Audited paths

| Path | Delay source | Resolution |
| --- | --- | --- |
| Avatar -> contact card | Serial user, friend metadata, and moments requests | User and card paint first; three reads run concurrently |
| Contact card -> moments | Closing one full-screen cover before presenting another | Direct native push from the card; back returns to the card |
| Target-user moments | Empty feed until the server responds | Seed from `app.moments` and the target user's local cache, then refresh |
| Published moment image | New remote path cleared the current image before cache lookup | Cache-first paint and prime the uploaded path before replacing the optimistic card |
| Published moment cover | Optimistic local cover replaced by an uncached remote cover | Prime the uploaded cover path with the local pixels |
| Contact moments preview | Thumbnail row appeared only after three serial requests | Seed from known moments or the profile cover, prefetch cover, then update |
| Profile avatar save | Generic upload retried all endpoints with long timeouts, then generic profile confirmation | Dedicated avatar compression, bounded upload candidates, dedicated confirmation |
| Multi-select checkmark | Cell waited for parent state and diffable reload | Parent selection immediately updates the current visible native cell |
| Quote inspection | Bubble tap competed with quote tap; only truncated summary was passed | Quote gesture wins; full source message is resolved into the inspection page |
| Long paragraph links | Detecting every link as a card prevented inline interaction | URL tokens stay inline and clickable; only short standalone share copy becomes a card |
| Read-aloud | Default system voice and low pitch | Premium, then enhanced, then standard Chinese voice; natural pitch |
| Moments likes | No avatar stack and no local insertion after tapping like | Three overlapping avatars; current user appears immediately and remains when the server omits self from the array |
| Sidebar social counts | Followed only the first read and never subscribed to updates | Immediate refresh on open plus debounced realtime refresh for follows, moments, status likes and profile events |
| Personal profile | Avatar had a state machine, while fields independently changed busy/error state | One page reducer now owns form snapshot, baseline, save generation, phase and avatar mutation |
| Group information | Live chat was read, but page-owned fields were only initialized once | One reducer now owns group settings, member count, sync generation and pending operation tokens |
| Group create | Waited for a full conversation-list reload after the server created the group | Writes the returned group into the local list, enters it immediately, and refreshes the list in the background |
| Group announcement | Only reachable from menus | Persistent announcement bar below the group header, opening the full announcement page |

## Deliberately unchanged

- Chat scroll/prefetch kernel and history windowing.
- Conversation-list virtualization.
- Timeline pagination and ownership semantics.
- Existing visual palette and page backgrounds.
