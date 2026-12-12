# Guardian Gate · 0.3.0-alpha

Private development source for Lost in the Astral. Target client: WoW Forever 1.60.1 (16001). Keep private throughout alpha. No GitHub Actions, packaged builds or releases during alpha.

First login starts parent PIN setup, profile selection and family rules. Saving locks parent controls and opens the child's introduction. Returning players see My Gate. Use /ggate to reopen. Settings are character-specific.

This addon filters supported incoming chat displays and offers reminders. It cannot enforce account controls or prevent play. The local PIN discourages casual settings changes. Saved files can be edited and the addon can be disabled. No conversation history is saved.

Run each of tests/core.lua, tests/policies.lua and tests/client.lua from the repository root using Lua 5.1. The client test uses simulated frames and events. Actual client compatibility, screen layout, chat coverage and timing remain unverified. See DEVELOPMENT.md for historical scope and earlier checkpoints.
