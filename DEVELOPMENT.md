# Guardian Gate — local development checkpoint 0.1.0-dev
Lost in the Astral LLC. Target: World of Warcraft Forever 1.60.1, interface 16001; intended build 71346. No live client verification. This is not a release or a substitute for Blizzard account controls.

Install the GuardianGate folder in Interface/AddOns and open /ggate. First setup requires matching 4–8 digit PIN fields. Authorize, choose profile, then enable; enabling/disabling relocks settings. A PIN is a local convenience gate only, not cryptographic security. Chat filtering affects supported chat display, not delivery, other addons, or account communications. No message content is collected. Trusted sender entries are local. Breaks are advisory and current session only. The supplied LITA symbol is included. UI is a preliminary functional panel, not final art direction.

## Evidence
Run `texlua tests/core.lua`, `texlua tests/client.lua`, `texluac -p GuardianGate/Core.lua GuardianGate/Client.lua`. Lua runtime is TeX Lua, not the live WoW Lua 5.1 environment. Mock tests do not establish compatibility. References: https://warcraft.wiki.gg/wiki/API_ChatFrame_AddMessageEventFilter and https://github.com/tjagithub/forever-addons/blob/main/docs/forever-reference.md. Hook registrations are reported as attempts accepted by the API, not proof of coverage.

## Approved scope / open work
1. Parent administration: setup, unlock, cooldown, persistent mode, automatic relock implemented; PIN change/recovery, backup, sibling/shared profiles and exceptions open.
2. Age profiles: four presets, public/whisper toggles and reminder intervals; broader controls open.
3. Communication: six display hooks, trusted whispers; content classification, other surfaces, and restricted-value behavior in client open.
4. Social safety: trusted whisper list and basic help; invitation and reporting flows open.
5. Financial safety: open.
6. Gameplay/content: open.
7. Playtime: advisory break prompt only; schedules, accounting and native controls guidance open.
8. Wellbeing: basic physical break reminder; broader modules open.
9. Accessibility: open.
10. Safety center: two simple help actions; broader flows open.
11. Reporting: open; no conversation logs by default.
12. Education: basic help text only; curriculum open.
13. Parent center: basic functional panel; final visual and navigation design open.
14. Integrity: basic saved-variable initialization, authorization and hook registration guards; corruption, migration, diagnostics and performance testing open.

Next checkpoint: extend policy and persistence model, investigate exact client-supported event surfaces and safe failure signaling, improve UI and coverage. No GitHub publication until release quality gate; Charlie owns CurseForge; Scott owns live testing. No GitHub Actions. Owner of development: assistant, within active sessions only.

## Checkpoint 0.2.0-dev
Extends the previous source without replacing its parent-authorization engine. Added 15 attempted chat display hooks, configurable channel and literal phrase filters, limited URL/contact/scam heuristics, advisory invitation/trade/vendor/auction/mail/zone events, daily/weekly play minutes and permitted-hour reminders, editable break interval, locally stored aggregate counters, authorization-gated report display and UI scaling. Schedule hours use client local date/time and equal start/end means all day. Counters count filter invocations, not unique messages; minute accounting is approximate and only while protection is active. Event availability and restricted-value behavior remain unverified in live WoW. No real enforcement of activity, spending, or play limits. No outgoing filtering. No conversation text persisted.

Verification: `texlua tests/core.lua`, `texlua tests/policies.lua`, `texlua tests/client.lua`, `texluac -p GuardianGate/Core.lua GuardianGate/Policies.lua GuardianGate/Client.lua`. Mock tests cover selected flows only. The extra policies panel and event advisories have not been visually or live-client tested. Known open work: complete all 14 approved areas; PIN change/recovery, family profiles and temporary exceptions, fuller communication safety, interaction restrictions where feasible, spending thresholds, content policies, robust time accounting, wellbeing/education/safety center, accessibility, reporting retention, interface design, API availability diagnostics, security review and release packaging. No beta release or GitHub publication. Next: confirm API/event surface against public source, implement remaining policy families and safety center, then test full UI journeys and validate packaged build. Previous checkpoint remains available.
