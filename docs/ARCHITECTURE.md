# Architecture

```
 Input (HumanInput) ─┐
 AI (AIBrain) ───────┼─> CharacterCommand ─> MatchController.step(dt) ─> signals ─> HUD / Effects / Audio / Camera
 (Phase 4: network) ─┘         (intent)        (authoritative sim)        (presentation only)
```

## Layers

| Layer | Files | Rule |
|---|---|---|
| Data | `data/characters/*.tres` (CharacterDefinition), `data/match_rules/*.tres` (MatchRules), `data/dialogue/announcer.json` | All tuning lives here. Add creatures by adding `.tres` files. |
| Commands | `scripts/character/character_command.gd` | One tick of intent. Human, AI and future remote peers produce the same structure. |
| Input | `scripts/character/human_input.gd` | Only place that reads devices. Camera-relative move, mouse/stick aim. |
| AI | `scripts/ai/ai_brain.gd`, `threat_predictor.gd` | Utility goals (seek ball, carry back, attack, position) + threat reaction (catch/block/dodge/flee). Difficulty changes reaction delay and judgment only. |
| Simulation | `scripts/rules/match_controller.gd`, `scripts/character/dodgeball_character.gd`, `scripts/ball/ball.gd`, `scripts/combat/throw_math.gd` | Deterministic, seeded, fixed-step. Never reads devices, autoloads or rendering. Runs headless in tests. |
| Presentation | `scripts/character/character_visual.gd`, `scripts/effects/effects_manager.gd`, `scripts/ui/*`, `scripts/camera/*`, `scripts/arena/*`, `autoload/audio_manager.gd` | Reads state and reacts to signals; never writes simulation state. |
| Services (autoload) | `SettingsManager`, `SaveManager`, `AudioManager`, `GameManager`, `SceneRouter` | Settings (atomic ConfigFile), versioned profile (atomic JSON + backup), SFX pool, roster/match config, scene switching. |

## Simulation details

- **Fixed step.** `MatchController._physics_process(delta)` calls `step(delta)` at 60 Hz. Slow motion
  scales `delta` (Engine.time_scale); tests call `step(DT)` directly.
- **Kinematic characters.** Characters are `Node3D`s with custom kinematics, not `CharacterBody3D`
  (see DECISIONS D-003). The graybox court has no interior geometry; clamping enforces walls and the
  center line (including jumps).
- **Swept balls.** Live/passing balls substep at <= radius/2 per substep, testing catch volumes,
  block volumes, capsule hurtboxes, floor and walls in that order. The earliest contact wins. Tested at
  42 and 80 m/s.
- **Batched resolution.** Each tick's contacts are resolved in ball-id order; eliminations are applied
  after all contacts so simultaneous hits are deterministic.
- **States.** Match: IDLE, COUNTDOWN, RUSH, ACTIVE, ROUND_END, RESULTS. Ball: NEUTRAL, LOOSE, HELD,
  PASSING, LIVE, DEAD (+ `rush_restricted` flag). Caught, dead or held balls cannot eliminate.
- **Switching.** All state (velocity, cooldowns, possession, meter) lives on the character, so handing a
  character between HumanInput and its AIBrain preserves it.

## Cosmetic effects

Ragdolls are `RigidBody3D`s on physics layer 2 colliding only with arena layer 1; the simulation never
sees them. Pools: 128 floor decals, 12 ragdoll/part bodies, 16 particle emitters. Carnage persists for a
round and is cleared on the next round. Reduced violence swaps blood for dust and disables detachable parts.
