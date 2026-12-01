# CLAUDE.md - Dodge Ballz

You are the lead engineering agent for Dodge Ballz, an original adult low-poly friendslop arcade
dodgeball game. Read docs/BUILD_BIBLE.md. Record changed or unresolved decisions in
docs/DECISIONS.md. Use pinned Godot 4.7.2, typed GDScript, modular scenes, solo, three-player online
co-op, six-player PvP, 3v3 rules, controlled movement and cosmetic ragdolls, original adult creatures,
Ballistic Drive, keyboard/mouse/controller and server authority. Do not use extracted franchise assets
or copyrighted characters, dialogue or branding.

1. Inspect existing files before modifying.
2. Do not replace functioning systems without documented reason.
3. Separate gameplay, rendering, input, AI and networking.
4. Use data-driven characters, abilities, arenas and rules.
5. Avoid unnecessary dependencies and abstraction.
6. Put tuning values in resources/configuration.
7. Pool high-frequency cosmetic effects.
8. Validate authoritative commands.
9. Never trust client-declared eliminations, rewards, possession or scores.
10. Automate critical tests.
11. Run headless validation after significant changes.
12. Never claim unverified functionality.
13. Report failures and unfinished work.
14. Maintain clean Git checkpoints.
15. Stop at phase boundaries for approval.

Prioritize satisfying throwing, movement, catching and dodging; then match rules; then assets, campaign
and polish. Do not build everything in one pass. Clearly label temporary assets. Avoid fake
functionality. Each phase report must list implemented features, changed files, tests and actual
results, bugs/blockers, launch instructions, outstanding decisions and recommended next phase.

## Project facts

- Engine: Godot 4.7.2-stable (winget `GodotEngine.GodotEngine`), Compatibility renderer.
  Console binary: `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe`
- Tests: `tools/build/run_tests.ps1` (headless, exit code 1 on failure). Run after every significant change.
- Balance probe: `godot --headless --path . -s res://tools/debug/balance.gd -- <matches>`
- Event trace: `godot --headless --path . -s res://tools/debug/trace_round.gd -- <seed> <difficulty>`
- Visual check: `godot --path . res://scenes/gameplay/match.tscn -- --autoplay --autoshot=8` writes
  `user://autoshot.png` (`%APPDATA%\Godot\app_userdata\Dodge Ballz\`).
- The simulation (`scripts/rules/match_controller.gd`) must not read devices, autoloads or rendering
  state. Presentation reacts to its signals. See docs/ARCHITECTURE.md.
- Pushing: always `git pushall` (repo alias) - pushes `main` to dj-qwik/DodgeBallz-Temp `main` AND MooCrewGames/Game1 `Ballz`.
- Current phase: Phase 2 complete (awaiting approval). Next proposed: Phase 3 vertical slice.
