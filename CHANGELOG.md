# Changelog

## Unreleased

- Grip bars 9-12: up to 25 buttons (a 5 x 5 grid). They share 48 action slots (pages 7-10); a bar's buttons over 12 take the first slots of the next Grip bars, so a 5 x 5 fits on Grip Bars 9 and 10, Grip Bar 11 takes up to 24 and Grip Bar 12 up to 12. Grip Bars 2-8 stay at 12 (the game's bars' slots).
- Grip bars: "Slot art" shows the game's main action bar art in empty slots.
- Grip bars: a border around the whole bar, chosen in its Edit Mode settings (None, Tooltip, Dialog, Simple panel, Inset: the game's own frame art), even on every side, with its padding, its opacity and a dark background of adjustable opacity.
- Grip bars: "Keep relative position" places a bar by its share of the screen, so it stays at the same spot on another resolution or UI scale (PC and Steam Deck).
- Grip bars: "Bar visible" is a slider now; the game's dropdown menu, opened from an addon, made leaving Edit Mode error in the raid frames and blocked the gamepad's interact target.
- Grip bars: a bar no longer shows up twice (a second working copy at the default spot in the middle, whose move in Edit Mode wrote over the spot you had set). A layout with no spot saved yet (a new one, or one made active on another device) puts the bar where you last placed it, not in the middle.
- Grip bars: "Show key names" and "Show macro names" checkboxes in each bar's Edit Mode settings.
- Grip bars for the gamepad UI: up to 11 action bars of your own (settings page > Grip bars), placed and set up in Edit Mode (buttons, rows, icon size and padding, visibility, empty slots) and bound in Key Bindings > Gripbar (a category of its own). Grip Bars 2-8 share the action slots of the game's bars 2-8 (numbered like them); 9-12 use action pages 7-10; bars 9-11 take up to 16 buttons, the ones over 12 on the next bar's first slots (not offered where a class's forms use them). Needs a full client restart (new files).
- In Edit Mode the focused bar's paddles are expanded like the game's own bar (they shrank to the collapsed size while the game's bar stayed large).
- New default paddle spread: 28 / 30 for both rows (was 26 / 32).
- Layout sliders in the game's Edit Mode: select the gamepad crossbar and Gripbar's size, inactive opacity, top and bottom paddle spacing / height and the LT / RT and LT + RT badge positions show inside its settings window, with buttons to undo Gripbar's changes since Edit Mode opened, to reset its layout to the defaults, and to open the full settings page. Needs a full client restart (new files).
- The game's pet buttons (LB + LT, RB + RT) and their prompts can be moved up or down (Edit Mode and the settings page); the bottom bar stays where it is. Moving them apart is not possible: the game puts them back on every press, and changing where it puts them would block the pet commands in combat.

## 1.2.4

- A spell menu (portals, teleports, pet calls) dropped on a Gripbar slot goes back onto the cursor with a note, instead of a Lua error on every press: only the game's own crossbar slots can open these menus.

## 1.2.3

- An error in Gripbar can no longer leave the game's own gamepad code blocked (targeting, resizing the top bar in combat): every handler the game runs in the middle of its code is guarded, and the error is reported a moment later.
- Game action macros (Back, Interact, Inspect, Jump, the bumper shortcuts) on a paddle or a crossbar slot no longer get swallowed while that face button's own cell holds an action.
- A watchdog (once a second, out of combat) takes the face buttons back when the game binds its own again without a window closing, and puts the safety wrap back on the game's buttons if it was taken off.
- The game's "swap D-pad and face buttons" setting of the targeting bars: own cells stay on the face buttons.
- No false "cell changed by itself" for an item whose name loads late or a renamed macro.
- The mouse area over the bumper cells is put right after a fight that also changed bindings; a rare swallowed button release fixed.
- Debug log: a longer timeline (3000 lines), less noise.
- Debug log: notes when the triggers held, the bar the game focuses and the bars drawn enlarged (the game's and Gripbar's) disagree.
- Own X / Y / B / A is **off by default** for new installs (turn it on in the settings, Combat, or with `/grip face`); a setting already saved stays as it is.
- Fixed a Lua error from the debug log when a bumper release picked a target ("secret string value"): values the game keeps secret are no longer compared.

## 1.2.2

- Game action macros in cells (Back, Interact, Inspect, Jump) no longer get swallowed when the same face button's top cell holds an action (Back on a bumper cell sometimes did nothing).
- Safety net for own X / Y / B / A: at the start of each fight the face buttons are checked and bound again if the game took them; a warning in chat if that fails.
- A cell that changes without you (the game placing a newly learned spell, a talent reset, another addon) is reported in chat.
- A self-test after login reports in chat when a game update changed the crossbar parts Gripbar relies on.
- Debug log: each time a face button is won back from the game, presses on the bumper layers, bumper bars shown / hidden and target changes around them.

## 1.2.1

- Own X / Y / B / A in combat: a loot, group loot (Need / Greed) or bags window opening mid-fight no longer hands the face buttons back to the game for the rest of the fight (X hitting with the weapon instead of the spell). The keys are won back from secure code on the next press.
- A face button goes to a game window only while that window really binds it.

## 1.2.0

- **Russian interface:** settings, chat messages, `/grip` help, the game actions window, the setup guide and tooltips follow the client's language (ruRU translated; English otherwise).
- Own X / Y / B / A is **on by default** (a face button whose cells hold nothing stays the game's).
- An empty cell's tooltip names the game's own function there (Interact, Back, Target self, Bags...).
- Bumper bars: the mouse reaches the bumper cells and lands on the button the game shows (drops, swaps, Shift-drags).
- The mini cell is not drawn when it holds the same action as the button.
- Game action pictures: Interact (it drew black), Back on a taxi, pictures of hidden buttons while a bumper is held.
- `/grip paddle` lists the paddles again.

## 1.1.2

- Debug log: errors and blocked actions kept apart from the timeline, one record per problem with a count, so nothing pushes them out; repeated lines collapsed; the last 20 sessions (`/grip debug status`).
- The icon's round cut sits a little under the ring on every size (5 %): no gap between the ring and the icon.
- Removed the **Cells shown** setting: the enemy cell is set up on its small corner cell, the bumper cells with the bumper held (`/grip face edit` stays as a command; it no longer survives a reload).

## 1.1.1

- The mini cells' round cut, dark disc and cooldown swipe sit inside the ring in proportion to the cell size (no see-through gap between the ring and the icon).

## 1.1.0

- **Own X / Y / B / A on the top bar.** The top bar's face buttons and the bumper bars take actions of your own, drawn like the game's buttons. Five cells per face button: normal; living enemy targeted (shown small in the button's corner and swapped in when an enemy is targeted); LB held; RB held; LB + RB held. Empty cells and LT / RT + a face button stay the game's. Set them up without a target or a bumper with **Cells shown** (`/grip face edit`), empty one with `/grip face clear`.
- **Game actions** (`/grip actions`): the game's Interact, Inspect, Back, Jump and the bumper bars' shortcuts as macros for any slot, drawn with the game's live picture; targeting, combat and pet commands; windows (bags, map, quest log, character, spellbook) opened through the game's own buttons.
- **Debug log** (`/grip debug`): Lua errors, blocked actions and Gripbar messages kept in SavedVariables, for bug reports.
- All round icon cuts clip cleanly (no strips past the ring).
- Removed: swap melee and wand (put Shoot or any spell on X's enemy cell instead).

## 1.0.0

First release of Gripbar, a fork of SNRN Backhand 0.9.1.

- Slots placed around each crossbar bar (two by the d-pad, two by the face buttons) instead of a 2 x 2 grid; separate horizontal / vertical spread for the top and bottom rows.
- The focused bar's slots grow from the bar centre like the native ones; the HUD scale resizes each slot in place; stack and charge numbers scale with the slot.
- Slots fade together with the native bars (for example while a bumper is held).
- Paddle slots follow the native crossbar page: 16 actions per page, switched in combat.
- Controller profiles with engraved glyphs in the native style: Steam Controller / Steam Deck, Xbox Elite / Scuf, DualSense Edge, Razer, Generic.
- Swap melee and wand: X shoots the wand, RB + X swings, on every client language.
- Page binds: keys that fire page 2 / 3 slots without switching pages.
- Offsets for the native LT, RT and LT + RT badges.
- Settings reorganized in two columns; Edit Mode dragging removed (positions come from the spread settings).
