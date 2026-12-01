# Dodge Ballz - Development Build Bible (Markdown copy)

> Text extracted from `Dodge_Ballz_Build_Bible.pdf` (v1.1). Tables were flattened by extraction;
> the PDF remains the visual reference (concept images are only in the PDF). Changed or unresolved
> decisions are tracked in [DECISIONS.md](DECISIONS.md).

DODGE BALLZ
                 DEVELOPMENT BUILD BIBLE

Monkey Business Software | Version 1.1 | Internal engineering reference
Dodge. Duck. Destroy.

Primary character direction: stripped-down, shirtless, low-poly adult creature.
Godot 4.x · Windows PC · Single-player / online co-op / PvP · Claude Code

Contents

01-06 Vision, arcade inspiration, gameplay, rules, controls and camera

07-10 Art, roster, abilities and violence

11-16 Modes, campaign, hub, progression, dialogue and AI

17-20 Architecture, state machines, ball physics and networking

21-25 Interface, assets, audio, performance and build validation

26-31 Roadmap, QA, permanent instructions, launch prompt and commitments

Appendix: original character concept evolution.

Scope: internal game construction only. Proposed names, tuning values and technical defaults are subject
to playtesting. No implementation has been tested. The exact externally displayed reference images from
the earlier chat are unavailable as image files; original generated concepts and reconstructed technical
diagrams are included instead.

## 01 | Executive vision

Dodge Ballz is an outrageously violent, physics-enhanced arcade dodgeball game starring barely
identifiable adult creatures with questionable athletic abilities and enormous personalities. Lead the Gym
Rats from a dilapidated neighborhood gym through an increasingly ridiculous underground tournament,
recruit teammates and unlock devastating abilities. Losing should be funny rather than frustrating.

Five pillars: skill-based arcade combat; exaggerated cartoon blood, dismemberment and ragdoll impacts;
lovable idiots with memorable silhouettes; multiplayer chaos; underdog progression. No development
team size constraint.

## 02 | Classic arcade inspiration and Ballistic Drive

Super Dodge Ball (Technos, 1987) used directional double-tap sprinting, jumping throws, running jump
throws and captain Power Shots. Its NES adaptation expanded timing-sensitive Power Shots. Rapid
throw-button tapping in the original arcade version was not confirmed in the prior design discussion.
Ballistic Drive is an original adaptation, not a claim about the historical controls.

Sprint   Charge                     Jump  Timed throw                    Impact

Throw                               Input / result
Quick                               Tap throw; fast release
Charged                             Hold and release; higher velocity
Running                             Sprint and throw; momentum bonus
Jump                                Jump and throw; elevated trajectory

Throw                               Input / result
Drive                               Sprint, jump, charged release
Perfect Drive                       Ideal timing window; maximum momentum
Super                               Full meter; character-specific attack

Optional rhythmic boost: three timed taps during charge, escalating sound and animation, shrinking timing
indicator. Missing a beat does not cancel the throw. Provide equivalent sustained-input accessibility
option. Release near jump apex for bonus. Perfect Drives remain catchable.

Parameter                           Initial value
Normal / charged speed              16 / 24 m/s
Running / jump / rhythm bonus       25% / 15% / 20%
Standard cap                        42 m/s
Full charge / maximum hold          0.85 s / 3 s
Perfect release window              140 ms

var speed = lerpf(16.0, 24.0,  charge_ratio)
speed *= 1.0 + momentum_bonus
speed *= 1.0 + rhythm_bonus
if perfect_air_release:

       speed *= 1.15
speed = minf(speed, 42.0)

Supers have separately capped velocity and trajectory profiles.

## 03 | Core gameplay loop

Gym hub        Build team           Compete          Rewards     Recruit   Upgrade

Assemble three creatures, choose a tournament opponent, play, collect rewards and return to the hub.
Victories advance the ladder; defeats award modest participation rewards.

## 04 | Match structure and rules

Three active players per team, three neutral balls, best of three rounds, target 60-90 seconds per round.
One clean hit eliminates. Catching a live enemy ball eliminates its active thrower and revives the
longest-waiting eliminated teammate. Round ends when one team has no active players. Floor, walls and
geometry make balls dead. Dead balls are collectible. Friendly fire off by default, optional in custom
matches.

Prototype court: 18 × 10 m. Three-second countdown; opening rush balls must be carried behind
activation line before use. No center-line crossing during normal play, including jumps.

Anti-stall: warning after five seconds holding, drop at seven. At 90 seconds enter sudden death; optional
shrinking court or extra balls. At final overtime limit, most active players wins; ties go to 1v1. Exact
overtime duration requires tuning.

## 05 | Movement and combat

Attribute                           Prototype
Walk / sprint                       5.5 / 8.5 m/s
Jump height                         1.3 m
Dodge duration / cooldown           0.35 / 1.1 s
Catch / perfect window              250 / 90 ms
Pickup radius                       1.1 m
Held balls                          1

Dodge changes actual hurtbox; no full-animation immunity. Catch uses forward-facing volume and timing.
Perfect catch triggers offline slow motion; online uses local presentation only. Timed held-ball blocking
deflects standard throws without elimination. Passing transfers possession without offensive activation.

Action                              Keyboard / mouse  Controller
Move / aim                          WASD / mouse      Left / right stick
Throw / catch                       LMB / RMB         RT / LT
Dodge / jump                        Ctrl / Space      B / A
Sprint / pickup                     Shift / E         L3 / X
Pass / rhythm                       Q / F             RB / LB
Special / super                     R / G             Y / D-pad up

Action                              Keyboard / mouse  Controller
Switch / taunt                      Tab / T           D-pad left/right / down

All controls remappable; optional double-tap sprint.

## 06 | Camera

Elevated third-person, 65-degree FOV, 35-45-degree elevation, 8-11 m distance. Smooth tracking,
limited action zoom, optional incoming projectile indicators, transparent obstructing walls. Independent
shake, blur, zoom and screen effects settings. Hub uses closer camera.

## 07 | Art direction

Secondary concept: simplified geometry, bright colors and exaggerated features.

Ultra-simple low-poly friendslop, late-1990s mascot silhouettes, muted filthy gyms and bright creatures.
Avoid realistic skin, fur and anatomy; minimal clothing, flat colors, asymmetry, big noses, eyes, jaws and
feet. Use vertex colors or 64-128 px textures. Shared humanoid-compatible rig.

Asset                               Triangle target
Playable / large rival              400-900 / 800-1,500

Asset                               Triangle target
Ball                                80-160
Gym equipment                       50-500
Background prop                     50-300
Accessory                           30-150
Court                               15,000-35,000

Facial mesh swaps, eye movements and blend shapes: idle, smug, terrified, furious, confused, ecstatic,
unconscious, pre-impact panic.

## 08 | Protagonist and roster

The Gym Rats are disgraced local athletes. Proposed roster and abilities:

Character                           Personality / special
Nubbs
                                    Orange big-nosed captain; plucky and cheeky. Nosebleed Express:
Brick                               enhanced running jump throw.

Skitz                               Gorilla-like heavy, huge arms and tiny legs. Cannon Arm: powerful
Squeeb                              slow windup.
Lunchbox
Glitch                              Nervous frog-like acrobat. Double Take: second midair dodge.

                                    Rodent-like trickster. Split Decision: second projectile.

                                    Round hippo-like defender. Iron Gut: enhanced timed blocking.

                                    Bug-eyed reptilian technician. Dirty Curve: extreme controlled
                                    curvature.

Name       Power  Speed             Catch            Agility               Charge  Control
Nubbs      7      7                 7                7                     8       7
Brick      10     4                 6                3                     8       5
Skitz      4      10                6                10                    5       6
Squeeb     5      8                 7                8                     6       9
Lunchbox   8      3                 9                4                     6       7
Glitch     6      6                 8                6                     7       10

All characters have one-hit elimination. Power affects velocity, catch affects bounded timing tolerance,
control affects aim and trajectory.

## 09 | Abilities and super meter

Action                              Meter gain
Enemy hit                           25%
Catch / perfect catch               20% / 30%
Perfect Drive                       10%
Near-miss dodge                     8%
Interception or block               5%

Each character has a cooldown-based special and meter-based super. Meter carries across rounds but
resets per match. Prevent farming through harmless passes. Proposed supers: Nosebleed Express
(speed), Freight Train (heavy impact), Skyball (steep descent), Clusterfuck (split paths), Return to Sender
(counterthrow), Wrong Turn (curving projectile). Distinct audiovisual telegraphs; defenders can respond.
Special and super naming overlap for Nubbs is provisional.

## 10 | Violence, gore and physical comedy

Tier                                Presentation
1 Quick                             Comic knockback and blood
2 Charged                           Heavy impact, increased blood, ragdoll tumble
3 Running jump                      Violent launch, deformation and splatter
4 Perfect Drive                     Dramatic flight, optional detachable cartoon parts
5 Super                             Character-specific spectacular knockout

Use stylized blood particles, low-resolution splatter and exaggerated decals. Detachable parts are simple
cartoon geometry. Active movement remains controlled; on elimination disable gameplay controller and
activate physical skeleton. Support airborne launches, cartwheels, wall collisions, sliding, floppy limbs and
prop collisions. Cosmetic ragdolls never obstruct active play.

Persistent round carnage: pool effects; start with 128 decals and 12 simulated ragdoll/part objects per
client. Fade or freeze oldest. Optional janitor cleanup. Full adult presentation by default; reduced blood, no
dismemberment, reduced effects and streamer-friendly settings change presentation only.

## 11 | Game modes

Mode                                Description
Career                              Solo with switching and AI teammates
Online co-op                        2-3 friends vs AI, empty slots filled by AI
Online PvP                          Up to six players, 3v3, private/public lobbies, optional AI backfill
Custom chaos                        Private matches with modifiers
Practice                            Throwing, catching, movement and AI drills

Modifiers: Ballstorm (6+ balls), Tiny Idiots, Big Ballz, Sudden Death (no revivals), Zero Gravity, Friendly
Fire, Unlimited Supers, Last Creature Standing (six-player FFA), The Floor Is Probably Lava. Keep
modifiers separate from standard competitive play.

## 12 | Campaign and tournament

The National Ballz Championship offers enough prize money to save the crumbling gym. Nubbs
assembles a team to compete against corporate freaks, washed-up athletes and questionable rivals.

Stage / rival                       Arena / mechanic
01 Weekend Warriors                 Rec center; basic abilities
02 Trailer Trash Titans             Trailer park; obstacles
03 Meatheads                        Underground weight room; heavy throws
04 Alley Bastards                   Back alley; special-rule rebounds
05 Toxic Ballz                      Industrial plant; hazardous floor
06 Holy Rollers                     Bowling alley; sliding sections
07 Corporate Kill Squad             Luxury training complex; coordinated attacks
08 Ball Busters                     Championship arena; advanced combinations

Each arena has a hazard-free competitive layout. Early opponents introduce mechanics; later opponents
coordinate attacks, bait catches and pass strategically. No impossible reaction times or hidden input
access.

## 13 | Gym hub

Location                            Function
Main court                          Practice and tutorials
Locker room                         Team selection and cosmetics
Weight room                         Training
Office                              Tournament selection
Lounge                              Recruitment and conversations
Workshop                            Gear and upgrades
Parking lot                         Social multiplayer
Vending machine                     Jokes and collectibles

Small interconnected hub evolves with campaign. Teammates argue, fall off equipment, sleep in lockers
and throw balls. Interactive props: vending machines, trophies, toilets, gym equipment, cones, folding
chairs, arcade machines. Optional shared physics; quick menu provides all major functions.

## 14 | Progression and customization

Experience, prize money, recruits, gear, cosmetics and gym decorations. Rewards from victories, drills,
milestones and optional objectives. Upgrade power, catch tolerance, acceleration, dodge recovery and
special efficiency. Unlock ball skins, celebrations, taunts and voices. Keep upgrades modest; normalize
gear and attributes in standard PvP.

Individual profiles; co-op host controls campaign stage, eligible guests receive milestone rewards without
duplicates. Versioned saves, migration, automatic backups and atomic writes.

## 15 | Dialogue and humor

Adult, crude and absurd; characters treat ridiculous situations as normal. Short dialogue scenes using
existing models, simple framing, expressions and subtitles; no animated cinematics.

Nubbs: "We need a sponsor." Brick: "What's a sponsor?" Nubbs: "Someone who pays us." Brick: "For
throwing shit at people?" Nubbs: "Basically." Brick: "I've been doing that for free for years."

Announcer: "That's going to leave a legally significant mark." "Apparently, that was regulation."
"Somebody get a mop." "He had a family. Probably." "What a spectacular waste of athletic potential!" "The
medical staff have quit again." "That catch was disgusting. I loved it." Use cooldowns and repetition
prevention.

## 16 | Artificial intelligence

Evaluate             Threat?        Possession?  Choose action                  Execute

Utility-based decisions plus action state machines. Seek accessible balls, predict threats, choose
catch/dodge, select target and throw, pass, spread out, coordinate abilities and recover from stuck states.
Difficulty changes reaction delay and judgment, not hidden information. Switching returns old character to
AI and preserves velocity, cooldowns, possession and meter; cannot cancel recovery.

## 17 | Technical architecture

Component                           Technology
Engine / language                   Pinned stable Godot 4.x / typed GDScript
Renderer / physics                  Compatibility initially / Godot 3D physics
Modeling / exchange                 Blender / GLB
Network prototype                   ENet
Version control                     Git / Git LFS
Configuration                       Resources / ConfigFile
Testing                             Headless Godot and integration scenarios

Pin exact engine and physics backend at initialization. Separate input, AI, rules, ball simulation, rendering,
networking and rewards using typed interfaces and signals.

Input / AI           Commands       Match rules  Ball simulation                Effects

dodge-ballz/
   CLAUDE.md README.md project.godot export_presets.cfg
   docs/
       BUILD_BIBLE.md ARCHITECTURE.md ROADMAP.md
       GAME_BALANCE.md NETWORK_PROTOCOL.md ASSET_PIPELINE.md
       TEST_PLAN.md DECISIONS.md
   addons/
   autoload/
       game_manager.gd scene_router.gd save_manager.gd
       network_manager.gd audio_manager.gd settings_manager.gd
   assets/{characters,animations,arenas,props,balls,materials,
                  textures,audio,fonts}/
   data/{characters,abilities,arenas,match_rules,dialogue,progression}/
   scenes/{menus,hub,characters,arenas,gameplay,effects,ui}/
   scripts/{character,combat,ball,ai,rules,networking,progression,utilities}/
   shaders/
   tests/{unit,integration,multiplayer,performance}/

   tools/{build,asset_validation}/

Character scene

DodgeballCharacter (CharacterBody3D)
   CollisionShape3D
   VisualRoot (MeshInstance3D, Skeleton3D, AnimationTree)
   Hurtbox (Area3D)
   CatchVolume (Area3D)
   BallSocket / ThrowOrigin (Marker3D)
   GroundRay (RayCast3D)
   NavigationAgent3D
   InputController / MovementController / CombatController
   AbilityController / RagdollController / AudioController

Human, AI and remote inputs use the same command structure. Add characters through data resources
rather than core code changes.

class_name CharacterDefinition
extends Resource
@export var character_id: StringName
@export var display_name: String
@export var character_scene: PackedScene
@export var portrait: Texture2D
@export_range(1, 10) var power: int = 5
@export_range(1, 10) var speed: int = 5
@export_range(1, 10) var catch_skill: int = 5
@export_range(1, 10) var agility: int = 5
@export_range(1, 10) var charge_skill: int = 5
@export_range(1, 10) var control: int = 5
@export var special_id: StringName
@export var super_id: StringName
@export var recruitment_stage: int = 0

## 18 | State machines

Load / spawn  Countdown             Rush  Active round  Results

If match unresolved, spawn next round; otherwise award rewards and return. Character states: spawning,
idle, moving, sprinting, jumping, dodging, picking up, holding ball, charging, throwing, catching, blocking,
using ability, staggered, eliminated, reviving. Separate locomotion, combat and lifecycle layers with
explicit restrictions.

Ball states: neutral, loose, held, rush restricted, passing, live projectile, dead projectile, resetting. Every
live ball has unique ID, owning team, thrower ID, attack profile and authoritative timestamp.
Caught/dead/held balls cannot eliminate until legally thrown again.

## 19 | Ball physics and hit detection

Use authoritative swept-sphere collision queries for live balls to prevent tunneling. Each tick: retrieve
position/velocity, calculate intended segment, sweep volume, identify earliest valid contact, resolve event,
publish result, apply remaining movement as appropriate. Loose balls use ordinary physics.

Contact                               Resolution
Valid enemy catch                     Eliminate active thrower; revive queued teammate
Timed block                           Deflect and make dead
Enemy hurtbox                         Eliminate target
Friendly hurtbox                      No elimination in standard rules
Floor / wall                          Dead
Another ball                          Ruleset deflection
Pickup                                Transfer possession
Hazard                                Applicable rulesets only

Batch simultaneous hits deterministically before checking elimination. Aim assist uses limited cone, angle,
distance, visibility and modest velocity prediction. No automatic tracking after ordinary throw; special
curves have explicit visible rules.

## 20 | Multiplayer architecture

Client input       Server validation  Simulation              Snapshots                 Client effects

Server authoritative for character state, possession, trajectory, catch timing, hits, revivals, scoring, meter
and cooldowns. Clients send commands, never declare outcomes.

Parameter                             Initial target
Players                               6
Simulation / snapshots                60 Hz / 20-30 Hz
Client rendering                      60+ FPS
Preferred / tested latency            <100 ms / up to 200 ms
Reconnect grace                       30 seconds
Catch rewind cap                      100 ms initially

Local prediction, remote interpolation, reconciliation. Reliable confirmed events and transitions; unreliable
sequenced snapshots. Cosmetic ragdolls and blood generated locally from authoritative impact direction
and seed. ENet direct connections first, then friend invitations through game-native lobby codes or direct
connection, lobby discovery and appropriate transport. Listen servers for private matches; evaluate
dedicated servers for public competitive play. Hosting costs and infrastructure undecided. Host disconnect
initially returns to lobby; migration later.

## 21 | Interface and menus

Screen                              Features
Main                                Career, multiplayer, practice, settings, exit
Team                                Roster, stats, abilities, cosmetics
Ladder                              Opponents, progress, rewards
Lobby                               Slots, ready status, invitations
Match HUD                           Timer, score, active players, charge, super
Spectator                           Follow teammates
Results                             Statistics, rewards, rematch
Settings                            Graphics, audio, input, accessibility, violence
Credits                             Contributors and asset attribution

Beat-up arcade sports broadcast, bold readable type, quick motion. Charge, incoming ball indicators and
catch feedback remain visible through effects.

## 22 | Animation and asset pipeline

Shared master rig, approximately 15-25 bones. Animation library: idle, walk, run, sprint, stop, turn, jump,
airborne, landing, pickup, hold, charge, throw, jump throw, pass, catch, perfect catch, dodge, block, flinch,
stumble, panic, knockout, laugh, taunt, point, cheer, insult, sit, interact, exercise, talk, special and super.
Use restrained procedural squash/stretch and head tracking.

Blender workflow: model simple geometry, apply transforms, verify scale, assign flat materials, bind rig,
verify deformation, export GLB, import, attach hitboxes and markers, validate
silhouette/animation/performance, register data. Concept images are not usable 3D assets; production
meshes and animations require creation and inspection.

## 23 | Audio and music

Situation                           Direction
Menu                                Funky breaks and sports broadcast motif
Hub                                 Lo-fi hip-hop, dirty funk, cheap radio
Rush                                Fast percussion and rising tension
Match                               Breakbeat arcade energy
Sudden death                        Aggressive DnB or heavy breaks
Championship                        Peak-hour electronic anthem
Victory / defeat                    Obnoxious brass / pathetic fanfare

Adaptive stems when practical. Throw sound conveys velocity, catch sound conveys timing, impact
combines rubber percussion, splatter and reactions. Buses: Master, Music, Gameplay SFX, Character
Voices, Announcer, Ambience, Crowd, UI, optional Voice Chat. Compression and voice limits prevent
clutter.

## 24 | Performance and accessibility

Target 60 FPS at 1080p on modest gaming PCs, 120 FPS on suitable hardware; six network players;
60-90 second rounds. Profile actual hardware before setting minimum specifications. Pool effects, simple
shaders, baked geometry, limited dynamic shadows, voice limits and sleeping physics. Remapping,
controller support, aim assistance, hold alternative to tapping, colorblind indicators, subtitles, reduced
shake and effects. Equivalent competitive opportunities.

## 25 | Internal build validation

Maintain repeatable Windows development exports, versioned test builds, asset attribution and
local/network playtesting. No external platform dependencies are required. Proposed internal milestones:
First Blood (first elimination), Catch These Ballz (perfect catch), Roadkill (Perfect Drive), The Janitor
Hates You (knockout effects), Against All Odds (1v3 comeback), Gym Class Hero (campaign),
Professional Idiot (roster), Friendly Fire Department (custom teammate hit), Unemployment Line
(corporate rivals), Ballz of Steel (championship).

## 26 | Phased development roadmap

### Phase 0 Foundation

Pin engine, Git/LFS, directories, conventions, input, routing, settings, tests, graybox court and authority
boundaries.

Acceptance: Project opens, runs, exports Windows development executable and passes initial tests.

### Phase 1 Core prototype

Placeholder character and AI target; pickup, aim, throws, charge, sprint, jump, catch, dodge, Ballistic
Drive and rhythm.

Acceptance: All throw combinations work; timing is readable; high-speed balls cannot tunnel. Gameplay
feels fun.

### Phase 2 Complete 3v3

AI teammates/opponents, switching, rush, score, eliminations, revival, timeout and transitions.

Acceptance: Repeated complete best-of-three matches without manual resets.

### Phase 3 Vertical slice

Nubbs, two allies, three opponents, gym, animations, ragdolls, gore, music, announcer, HUD and results.

Acceptance: Representative polished match for playtesting.

### Phase 4 Multiplayer foundation

ENet, authority, commands, snapshots, prediction, interpolation, sequencing, catch lag compensation.
Acceptance: Six clients agree on outcomes under latency, jitter, loss, disconnects and simultaneous hits.

### Phase 5 Hub and progression

Gym, parking lot, recruitment, team, upgrades, dialogue, training, cosmetics, ladder, saves.
Acceptance: Complete hub-to-match-to-recruit loop persists after restart.

### Phase 6 Campaign

Eight stages, remaining roster, abilities, rivals, arenas, dialogue and championship.
Acceptance: Entire campaign playable without intervention.

### Phase 7 Expanded multiplayer

Game-native lobbies, invitations, co-op, PvP, custom modifiers; evaluate dedicated servers.
Acceptance: Friends can connect, finish matches and receive correct rewards.

### Phase 8 Polish and validation

External playtests, balancing, optimization, accessibility, compatibility and build testing.
Acceptance: No known critical crashes, save corruption, authority exploits or multiplayer desync.

## 27 | Quality assurance

Core

All throws; high-speed collision; catch/revive; rush exploits; simultaneous elimination; rounds terminate.

Multiplayer

Six clients; latency/loss; unauthorized commands rejected; reconnect; score agreement; duplicate
events/rewards prevented.

Presentation

Cosmetic ragdolls; particle limits; animation imports; blood settings; HUD readability.

Progression

Save persistence; recruitment; backups/migration; PvP normalization.

Build

Keyboard/controller; standalone Windows build; profiling; network validation; asset licenses.

## 28 | Permanent Claude Code instructions

Place the following instructions in CLAUDE.md.
You are the lead engineering agent for Dodge Ballz, an original adult low-poly friendslop arcade dodgeball
game. Read docs/BUILD_BIBLE.md (or this PDF until a Markdown copy is prepared). Record changed or
unresolved decisions in docs/DECISIONS.md. Use pinned Godot 4.x, typed GDScript, modular scenes,

solo, three-player online co-op, six-player PvP, 3v3 rules, controlled movement and cosmetic ragdolls,
original adult creatures, Ballistic Drive, keyboard/mouse/controller and server authority. Do not use
extracted franchise assets or copyrighted characters, dialogue or branding.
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
and polish. Do not build everything in one pass. Clearly label temporary assets. Avoid fake functionality.
Each phase report must list implemented features, changed files, tests and actual results, bugs/blockers,
launch instructions, outstanding decisions and recommended next phase.

## 29 | Initial Claude Code launch prompt

Begin development of DODGE BALLZ. Read CLAUDE.md and the build bible in full. We are beginning

### Phase 0 only. Inspect installed Godot, tools and repository.

1. Pin technology versions.
2. Initialize repository and directories.
3. Configure Godot and input mappings.
4. Implement foundational application services.
5. Create initial graybox court.
6. Establish automated tests and validation.
7. Document architecture and multiplayer authority boundaries.
8. Verify project launches.

9. Produce Windows development export if templates installed.

10. Report tests, limitations, missing dependencies and decisions.

Do not begin final modeling, campaign, multiplayer implementation, final artwork or later phases. Do not
polish menus or environments before core gameplay works. Stop for approval after Phase 0.

## 30 | Design commitments

Approved: Dodge Ballz, Godot 4, Windows PC, solo/co-op/PvP, elevated third-person, switching and AI,
vaguely animal-like adult creatures, ultra-simple low-poly friendslop, controlled movement and ragdolls,
traditional and hazardous arenas, adult profanity and gore, progression, both input methods, Claude Code
from scratch. Proposed: Ballistic Drive details, roster names, eight rivals, story, hazards and numeric
tuning. Open: exact engine version, hosting architecture, balance, overtime duration and production
assets.

## 31 | Golden rule

Make throwing a dodgeball ridiculously satisfying. Before the tournament, hub and blood-covered
championship arena, picking up a ball, taking a running jump and launching it at another goofy creature
must be fun. Catching at the last possible moment must feel even better. Build the game around moments
friends will laugh about for hours.

## Appendix | Character concept evolution

Earlier N64-inspired friendslop concept; more detailed than target.

## Appendix | Character concept evolution

Proboscis monkey exploration; inspiration for nose and silhouette.

## Appendix | Character concept evolution

Adult character exploration; not final style.

## Appendix | Character concept evolution

Early mascot-era concept, paper removed; historical reference only.

## Appendix | Character concept evolution

Original mascot concept; historical reference only.

