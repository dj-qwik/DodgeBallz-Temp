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
| Move / aim | WASD / mouse | Left / right stick |
| Throw (tap = quick, hold = charged) | LMB | RT |
| Catch (empty hands) / block (holding) | RMB | LT |
| Dodge / jump | Ctrl / Space | B / A |
| Sprint / pick up | Shift / E (or LMB near a ball) | L3 / X |
| Pass / rhythm boost | Q / F | RB / LB |
| Super / switch creature / taunt | G / Tab / T | D-pad up / left-right / down |
| Pause / help | Esc / F1 | Start |

- **One clean hit eliminates.** Catching a live ball eliminates the thrower and revives your
  longest-benched teammate. Press catch at the last moment for a *perfect catch*.
- **Opening rush:** grab a center ball and carry it behind your yellow line before throwing.
- **Ballistic Drive:** sprint, jump, hold to full charge, release at the top of the jump.
  Release exactly at the apex for a **Perfect Drive**.
- **Rhythm boost:** tap F on the three beats while charging (+20% speed). Accessibility option: hold F instead.
- **Super meter** fills from hits, catches, Perfect Drives, near-miss dodges and blocks. Press G when full.
- Best of three rounds. Sudden death at 90 s adds extra balls.

## Develop

- `tools/build/run_tests.ps1`: headless test suite (21 tests, including full AI-vs-AI matches)
- `docs/`: build bible, architecture, roadmap, decisions, balance, network authority, test plan
- `CLAUDE.md`: standing instructions for Claude Code
