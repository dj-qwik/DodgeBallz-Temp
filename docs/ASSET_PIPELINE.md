# Asset pipeline

## Temporary assets currently in the build

| Asset | Where | Replace in |
|---|---|---|
| Creatures built from primitives | `scripts/character/character_visual.gd` (look params in `data/characters/*.tres`) | Phase 3 |
| Gym arena built from primitives | `scripts/arena/arena_builder.gd` | Phase 3 |
| Ball, trail, particles, floor decals | `scripts/ball/ball.gd`, `scripts/effects/effects_manager.gd` | Phase 3 |
| All sound effects (synthesized at startup) | `autoload/audio_manager.gd` | Phase 3 |
| Announcer (subtitles only) | `data/dialogue/announcer.json` | Phase 3 (VO) |
| UI styling | `scripts/ui/ui_kit.gd` | Phase 3 |

No third-party assets are used. Nothing in the build is copied from other games.

## Production pipeline (bible section 22)

Blender: model simple geometry (playable 400-900 tris), apply transforms, verify scale (1 unit = 1 m,
feet at origin, facing -Z), assign flat materials or 64-128 px textures, bind to the shared 15-25 bone
rig, verify deformation, export GLB to `assets/characters/<id>/`, import, attach markers
(BallSocket/ThrowOrigin), validate silhouette, animation and performance, then reference the scene
from the character's `.tres`. Binary assets go through Git LFS (see `.gitattributes`).
