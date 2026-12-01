# Game balance

All values live in `data/match_rules/standard.tres` (`MatchRules` defaults) and
`data/characters/*.tres`. AI constants are at the top of `scripts/ai/ai_brain.gd`.

## Current AI-vs-AI measurements

`godot --headless --path . -s res://tools/debug/balance.gd -- 8` (8 matches per difficulty, seeds 100-107):

| Difficulty | Avg round | Median | Hit % of throws | Catches / hits |
|---|---|---|---|---|
| Easy | 26.7 s | 24.2 s | 20% | 29 / 65 |
| Normal | 19.3 s | 19.4 s | 20% | 40 / 48 |
| Hard | 19.0 s | 16.0 s | 21% | 34 / 50 |

Target is 60-90 s per round (bible section 04). Not yet reached; see D-013.

## Tuning levers for round length

1. AI `hold_patience` (wait for an opening before throwing): currently 1.5-3.8 s.
2. AI throwing distance (`_plan_attack` move spot): currently 3.8-6.5 m from the center line.
3. AI aim error (`ai_err` in `MatchController._apply_control_error`): 6 / 4.5 / 3 degrees.
4. `CATCH_BASE` / `DODGE_BASE` per difficulty. Catches are a two-player swing (out + revive).
5. `DRIVE_CHANCE` and `RELEASE_ERR`: Perfect Drives at 42 m/s are near-unavoidable.
6. Court-level options: longer rush, revive invulnerability, ball count.

## Roster (bible section 08)

| Name | POW | SPD | CAT | AGI | CHG | CTL | Super |
|---|---|---|---|---|---|---|---|
| Nubbs | 7 | 7 | 7 | 7 | 8 | 7 | Nosebleed Express: 55 m/s super-cap throw |
| Brick | 10 | 4 | 6 | 3 | 8 | 5 | Freight Train: giant ball, plows through 2, needs a perfect catch |
| Skitz | 4 | 10 | 6 | 10 | 5 | 6 | Skyball: high lob, steep descent onto the target spot |
| Squeeb | 5 | 8 | 7 | 8 | 6 | 9 | Clusterfuck: splits into three (±14°) |
| Lunchbox | 8 | 3 | 9 | 4 | 6 | 7 | Return to Sender: 3 s stance, auto-catches from any side and fires back |
| Glitch | 6 | 6 | 8 | 6 | 7 | 10 | Wrong Turn: launched 42° off-line, curves visibly onto the aimed spot |
