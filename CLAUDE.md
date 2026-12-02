# Gripbar — notes for agents

WoW: **Forever** (client 1.60.1, Interface 16001, game type `camelot`) addon by the user. Extra slots for a controller's back paddles / grips around the game's native gamepad crossbar, plus the user's own actions on the top bar's X / Y / B / A. Fork of SNRN Backhand 0.9.1 (MIT). Repo: github.com/DmitryKripakov/Gripbar, CurseForge project 1803494.

**Read [docs/KNOWLEDGE.md](docs/KNOWLEDGE.md) before touching the crossbar, bindings, secure code or drawing.** Almost every bug so far was one of the pitfalls written there (taint, restricted snippets, the game's binding stack, secret values, errors inside the game's code).

## The user

- Writes in Russian; answer in Russian. Code, comments, commit messages, CHANGELOG and docs stay in English.
- Plays with a Steam Controller on a ruRU client. LT emulates Shift, LB emulates Ctrl, RT / RB emulate nothing.
- **Every Gripbar button must look and behave exactly like the game's own** (size, art, pressed look, fades, tooltips, mouse drops). "Close enough" is not done.
- Tests in the game and reports by screenshot; you cannot run the game. Ask them to `/reload` (or relog) after a test, then read the debug log yourself.
- Never delete other addons (move them to `Interface/AddOns_backup` if asked). Back up to the Desktop before risky changes.
- Releases and pushes only on their go-ahead. The CurseForge upload is manual: they need the zip on the Desktop.

## Working loop

1. Change code. A **new file** needs a full client restart; changed files need `/reload`.
2. `python tools/check.py` (needs `pip install luaparser`): every file parses, secure snippets parse and make no tables, every `L("...")` has a ruRU translation.
3. Commit and push to `main` (repo-local git identity is the GitHub noreply address; keep it, never put the user's real email anywhere). End commit messages with the co-author line the harness gives.
4. The user tests; then `python tools/readlog.py` prints the debug log (`WTF/Account/*/SavedVariables/Gripbar.lua`, written only on `/reload` or logout). Compare the log's login time with your commit time before trusting a test.

The game's UI source (for reading how the crossbar really works): `git clone --depth 1 --filter=blob:none --sparse https://github.com/Ketho/wow-ui-source-forever` then `git sparse-checkout set Interface/AddOns/Blizzard_GamepadActionBars Interface/AddOns/Blizzard_GamepadSharedUtility Interface/AddOns/Blizzard_GamepadTargeting Interface/AddOns/Blizzard_RestrictedAddOnEnvironment Interface/AddOns/Blizzard_FrameXML Interface/AddOns/Blizzard_ActionBar`. Read it instead of guessing: it settled most questions here.

## Layout (load order is Gripbar.toc)

| File | What it holds |
|---|---|
| Core.lua | Constants, layout numbers, shared state in `ns`, `ns.Guard` (wrap every handler the game may run inside its own code) |
| Locale.lua | `ns.L(text)`: English in code, ruRU table here |
| Debug.lua | `GripbarDebugLog`: problems (errors, blocked actions), timeline, sessions; `ns.Log`, `ns.Plain` (secret-safe) |
| Database.lua | SavedVariables defaults: `GripbarDB` (account), `GripbarCharDB` (character) |
| ActionStorage.lua | Reserves the game's gamepad action slots (C_GamepadUI) for paddles and the X / Y / B / A cells; flyouts are refused on our slots |
| PageNavigation.lua | Paddles that page the crossbar; crossbar pages |
| Buttons.lua | Paddle slot buttons and `BuildSlotVisual` (our drawing of the game's slot art, used by TopFace too) |
| FocusRouting.lua, Layers.lua | Which panel (BASE / LT / RT / LT+RT) a paddle fires, in and out of combat |
| Panels.lua | The four panels around the crossbar bars, expand / focus visuals |
| RawInput.lua, PaddleKeys.lua, Controller.lua | Raw input, paddle key assignment, controller profiles |
| Diagnostics.lua | `/grip diag`; focus-mismatch notes for the debug log |
| Badges.lua, PageBinds.lua | Native LT / RT badge offsets; page 2 / 3 binds |
| TopFace.lua | Own X / Y / B / A: cells (normal, enemy, LB, RB, LB+RB), secure header and snippets, the reclaim wrap on the game's face buttons, watchdog, self-test |
| GameActions.lua | The game's Interact / Inspect / Back / Jump / shortcuts as macros (`GB <name>`), live pictures |
| Settings.lua | The settings page |
| EditMode.lua | Sliders in the game's Edit Mode window of the crossbar (LibEditMode in Libs/) |
| ExtraBars.lua, Bindings.xml | Extra action bars for the gamepad UI (LibActionButton), Edit Mode setup, Key Bindings entries |
| Gripbar.lua | Entry point: events, polling, slash commands (`/grip`) |

## Releases

1. In CHANGELOG.md rename `## Unreleased` to `## X.Y.Z`; set `## Version: X.Y.Z` in Gripbar.toc.
2. Commit "Release X.Y.Z", tag `vX.Y.Z`, push `main` and the tag. The GitHub Action (BigWigs packager) builds the release zip.
3. `python tools/package.py` writes `Desktop/Gripbar-X.Y.Z.zip` for the user's manual CurseForge upload (game version 1.60.1, type Release, changelog = that version's block).

## Open threads (as of 2026-12-02, version 1.2.3)

- **Unverified:** the reclaim wrap in TopFace.lua drops a press only while the face key is down in `GetGamePadState()`. If the pad state lags the game's binding, X after a loot window in combat stays the game's until combat ends. Watch the log for "won X back" vs "key up".
- **Spell flyouts** (portals, pet calls) cannot open from our buttons; they go back onto the cursor. A Gripbar-own menu (secure button per flyout spell, from `GetFlyoutInfo` / `GetFlyoutSlotInfo`, same code for every class) was proposed and postponed by the user.
- **Top bar stays enlarged after `/reload` with LT held:** cause not found. The debug log writes `[focus] focus differs: ...` when triggers held, the game's focused bar and the enlarged bars disagree.
- **Other addons taint the crossbar:** the log shows many `ADDON_ACTION_FORBIDDEN: CatQuest ...` on the game's gamepad code (Back, Jump, targeting, top bar resize). Not Gripbar's bug, but it looks like "the buttons froze". Suggest testing with CatQuest off.
- CurseForge auto-upload is not wired (no webhook, no `CF_API_KEY`).
