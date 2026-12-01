# Dodge Ballz

*Dodge. Duck. Destroy.* An outrageously violent, physics-enhanced arcade dodgeball game starring
barely identifiable adult creatures. Godot 4.7.2, Windows PC.

**Status: Phase 2 (complete 3v3) graybox build.** Art and sound are temporary placeholders.

## Run it

1. Install Godot 4.7.2: `winget install GodotEngine.GodotEngine`
2. Open this folder in Godot and press F5, or run `tools/build/run_game.ps1`.

## Play

| Action | Keyboard / mouse | Controller |
|---|---|---|
| Move (auto-run; walk over a ball to grab it) | WASD | Left stick |
| Target (soft lock-on, red ring) | Point the mouse at an enemy | Right stick |
| Throw: hold to charge, let go to throw | LMB | RT |
| Catch (empty hands) / block (holding a ball) | RMB | LT |
| Jump / dodge | Space / Shift | A / B |
| Pause / help | Esc / F1 | Start |
| Menus | Mouse | Stick / D-pad to move, A to press, B to go back |
| Extras: switch creature, pass, taunt | Tab, Q, T | D-pad |

- **One clean hit eliminates.** Catching a live ball eliminates the thrower and revives your
  longest-benched teammate. A **CATCH!** prompt appears when a ball is about to hit you.
- **First balls:** carry a center ball behind your yellow line before throwing.
- **Big throw (Ballistic Drive):** run, hold to full charge, jump, let go at the top of the jump
  (a **RELEASE!** prompt shows the moment) for a **Perfect Drive**. Charge can be held as long as you like.
- **Super:** when the meter is full, your next full-charge throw is your creature's super
  (Lunchbox: right-click with a full meter).
- **Practice:** dummies lob soft throws at you so you can practise catching.
- Optional advanced mechanic: **rhythm boost** (tap F on three beats while charging) in the menu.

## Develop

- `tools/build/run_tests.ps1`: headless test suite (26 tests, including full AI-vs-AI matches)
- `docs/`: build bible, architecture, roadmap, decisions, balance, network authority, test plan
- `CLAUDE.md`: standing instructions for Claude Code
