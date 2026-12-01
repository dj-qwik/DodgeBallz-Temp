# Test plan

Run: `tools/build/run_tests.ps1` (or `godot --headless --path . -s res://tests/run_tests.gd`).
Exit code 1 on failure.

## Automated (tests/run_tests.gd)

| Area | Test |
|---|---|
| Throwing | Ballistic Drive speed formula and cap; launch solver hits target |
| Collision | 42 m/s and 80 m/s balls cannot tunnel through a character |
| Catching | Frontal catch eliminates thrower + revives longest-benched teammate; catch from behind fails; perfect vs normal window; timed block deflects with no elimination |
| Rules | Dead balls cannot eliminate; dodge shrinks hurtbox; center line holds (with jumps); rush restriction; anti-stall warning at 5 s and drop at 7 s; simultaneous hits both resolve; pass is non-offensive and transfers possession |
| Ballistic Drive | Sprint + jump + full charge + apex release = tier 4 Perfect Drive; three rhythm taps register |
| Switching | Switching preserves meter, possession, cooldowns, velocity |
| Saves | Atomic write, backup file, reload |
| Matches | Four complete AI-vs-AI best-of-three matches (all difficulties) with no manual reset |

## Manual (per phase)

- Keyboard/mouse and controller play-through of a full match and practice mode.
- Perfect catch slow motion; Perfect Drive feedback; supers for each creature.
- Reduced-violence setting removes blood and flying parts.
- Pause/resume/restart/main menu; results screen; profile record updates.

## Not covered yet

Multiplayer (Phase 4), performance profiling on target hardware, Windows export (templates missing).
