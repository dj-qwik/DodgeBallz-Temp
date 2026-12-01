# Decisions

| ID | Decision | Status | Reason |
|---|---|---|---|
| D-001 | Pin **Godot 4.7.2-stable**, Compatibility renderer, GodotPhysics3D backend (cosmetic ragdolls only). | Decided | Bible requires a pinned stable 4.x; 4.7.2 is current stable via winget. |
| D-002 | Input map registered in code (`InputSetup`) instead of `project.godot`. | Decided | Easier to keep remappable at runtime; one source of truth. |
| D-003 | Characters are custom kinematic `Node3D`s, not `CharacterBody3D`; balls use analytic swept spheres, not physics bodies. | Decided (revisit with obstacle arenas) | Deterministic, headless-testable, network-ready. Flat graybox court has no geometry needing collision. Arenas with obstacles (stage 02+) will need either analytic colliders or a physics query layer. |
| D-004 | Live balls use reduced gravity (6 m/s²) and an aim solver that reaches the target at throw speed. Loose/dead balls use 20 m/s². | Proposed | Keeps throws readable at 16-42 m/s. |
| D-005 | Thrown balls pass through teammates when friendly fire is off. | Proposed | Bible says friendly hurtbox does not eliminate; blocking your own throws felt bad on paper. |
| D-006 | Catch = catch window open + ball enters a forward sphere within ±75°. Perfect = pressed ≤ 90 ms (× catch stat) before contact. | Proposed | Bible: 250/90 ms windows, forward-facing volume. |
| D-007 | Ballistic Drive momentum bonus = running 25% + jump 15% (additive), then rhythm, perfect-apex ×1.15, power stat factor, cap 42. Perfect release = within ±70 ms of apex. | Proposed | Bible formula; power factor applied before cap. |
| D-008 | Stats: speed ×(0.82+0.035·s), power ×(0.85+0.03·p), catch windows ×(0.8+0.04·c), charge time ×(1.15−0.03·c), dodge cooldown ×(1.15−0.03·a), control = aim error. | Proposed | Bounded effects as the bible requires. |
| D-009 | Supers implemented for all six creatures (Phase 2 bonus). Specials (cooldown abilities) are **not** implemented yet. | Open | Specials scheduled for Phase 3. |
| D-010 | Overtime: sudden death at 90 s adds 2 balls; at +30 s most active players wins; tie → 1v1 tiebreak (no revives); 45 s tiebreak cap → round replayed as a draw; match capped at 7 rounds. | Proposed | Bible leaves overtime duration open; guarantees termination. |
| D-011 | Temporary super balls (Clusterfuck splits) vanish when dead or caught. | Proposed | Keeps ball count stable. |
| D-012 | All art, audio and arena are TEMPORARY procedural placeholders (primitives, synthesized SFX). | Decided | Bible: concept images are not usable 3D assets; production assets need Blender pipeline. |
| D-013 | AI-vs-AI rounds average ~19-27 s, below the 60-90 s target. | Open | Needs human playtesting before further AI tuning; levers listed in GAME_BALANCE.md. |
| D-014 | Double-tap sprint option not implemented yet. | Open | Phase 3/8 accessibility pass. |
| D-015 | Git remote: `github.com/MooCrewGames/Game1` branch `Ballz` (moved from an accidental dj-qwik/DodgeBallz-Temp). Git LFS tracks binary assets. | Decided | Provided by owner. |
| D-016 | Playtest simplification (2026-11-30): soft lock-on aim (enemy nearest the cursor), smooth turning (14 rad/s), auto-run, auto-pickup on contact, Shift = dodge, super fires on a full-charge throw with a full meter, rhythm boost opt-in (off by default), no forced release while charging (bible said 3 s), perfect release window 140 → 220 ms, anti-stall 5/7 s → 6/8 s, easier AI. Practice dummies lob 12 m/s throws for catch practice. | Decided | Owner found aim jerky, too many controls, combos too hard to pull off. |
| D-017 | Court enlarged from the bible's 18 x 10 m prototype to 22 x 12 m (activation line 3.5 m); spawn, revive and AI positions scale with the court. AI-vs-AI rounds now ~10-75 s. | Decided | Owner playtest: wanted a bigger arena. |
| D-018 | Kinetic feel: full-screen flash (white; red when your team is hit), freeze-frame on every hit (130-290 ms by tier) plus a slow-motion tail on big hits, strong camera punch (up to 16 deg FOV kick + directional jolt) and shake, white impact flash, comic impact words, shockwave rings, stronger ragdoll launch, balls stretch into ovals above 14 m/s (2.6x at 42 m/s) and squash on impact. | Decided | Owner playtest: wanted hits to feel more kinetic; stretch inspired by classic arcade dodgeball look (original implementation). |
