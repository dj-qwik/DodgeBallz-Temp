# Network protocol and authority boundaries

**Status: not implemented (Phase 4).** This document fixes the boundaries the current code already respects.

## Authority

The server (listen-server host for private matches) owns everything in `MatchController`:
character state, possession, ball trajectories, catch timing, hits, revivals, scoring, super meter,
cooldowns and phase transitions. Clients send `CharacterCommand`s only and never declare outcomes.

## Why the current code is network-ready

- `MatchController` is deterministic for a given seed and command stream, and reads no devices,
  autoloads or rendering state.
- Human, AI and (future) remote input share `CharacterCommand`.
- Cosmetic results (ragdolls, blood, decals, announcer, slow motion) are produced locally from signals
  carrying the impact direction, so clients can generate them from authoritative events plus a seed.

## Planned messages (Phase 4)

| Direction | Channel | Content |
|---|---|---|
| Client → server | Unreliable sequenced, 60 Hz | Command tick number, move, aim, button edges |
| Server → client | Unreliable sequenced, 20-30 Hz | Snapshot: characters, balls, phase, timers |
| Server → client | Reliable | Events: throw, catch, hit, revive, round/match end, rewards |

## Validation rules

Reject commands that are out of order, too far in the future, from a peer that does not own the
character, or that move faster than the character's speed. Catch rewind is capped at 100 ms initially.
Perfect-catch slow motion is local presentation only online.
