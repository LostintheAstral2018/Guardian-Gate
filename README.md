# Guardian Gate · 0.4.0-beta.1

Source-visible first client-test source for Lost in the Astral. Target WoW Forever 1.60.1, interface 16001. No live WoW test results, published release, or downloadable build are available. See [LICENSE](LICENSE) for rights and permissions.

First login starts parent PIN setup, preset selection and family rules. Saving locks the parent controls and opens the child guide. Returning players see My Gate. Use /ggate to reopen.

## What to expect

- Four player slots per character. The PIN and master switch are shared across those slots. New slots start with Little Adventurer. Switch slots under Parents → Family tools.
- Optional eight-digit recovery code. Store it separately. A successful reset consumes it. The PIN and recovery code discourage casual edits only. Anyone with file access can change the data or disable the addon.
- One local rules backup per player. Restoring it replaces rules, trusted names and phrases. It cannot recover a lost file.
- Incoming display filters for supported chat frames. The game still receives messages. Unreadable message text can escape content checks. Other addons can display messages. There is no outgoing filter.
- Time, spending, social and PvP prompts are advisory. The gold threshold is shown to the player, with no transaction tracking. Time is approximate while enabled. Break timing starts again on reload or slot switch. The daily exception postpones daily warnings for 15 minutes of this session only.
- Aggregate filter counts can include duplicate callbacks. No chat history. Report clearing preserves day and week minutes. Retention resets the aggregate period on use, including when a dormant slot returns.
- The panel uses the supplied emblem, original illustrated textures and native game controls. Exact appearance depends on the game client.

## Verification

Run python3 tests/verify.py from the repository root with Lupa installed. It checks textures, load order and four isolated Lua 5.1 suites. Simulated events cannot verify UI rendering, protected values or client API compatibility. See DEVELOPMENT.md for the first client pass.
