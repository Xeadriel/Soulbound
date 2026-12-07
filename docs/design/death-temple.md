# Temple of the death god — linear ascent concept

**Status:** Decided progression rules; Draft architecture, room counts and encounter placement.

![Linear death temple: deeper spawns return through all earlier rooms to one fixed exit](../images/death-temple-linear-concept.png)

## Current design decisions

**Status:** Decided

- The death world is an enormous enclosed temple of the death god, relevant throughout the campaign and much larger than the jungle dungeon. Players spawn inside it.
- The temple has a **linear route to one fixed exit**. Its sequence may bend, ascend stairs and alternate huge halls with small chambers, but it must preserve the same ordered return route.
- **Each successive death places the players deeper inside the temple.** The first death starts near the exit with only a few rooms to traverse. Subsequent visits add earlier, deeper sections to the escape journey.
- The fifth death starts deep enough that the players must fight through **all rooms visited on the previous four deaths**, as well as the newly encountered deeper section.
- **Chalice use changes enemies only:** using the chalice in the real world makes death-world enemies more powerful and introduces new, harder enemy types. It does not unlock rooms, expand the temple or change its architecture.
- Death count increases spawn depth and return-route length; it does not independently increase enemy power. Chalice progression changes enemy strength and roster, not spawn depth.
- This replaces both the open-wasteland concept and the later chalice-gated branching temple. No shortcut may bypass earlier rooms required by the deeper escape journey.
- The existing optional NPC quests and rewards remain as described in [death-world.md](death-world.md). The full quest system and exact death/return rules remain unimplemented.
- The sketch establishes the route design. The [built temple map](#built-temple-map) now implements a walkable architectural preview; campaign death integration and encounters remain separate work.

## Repeated escape route

**Status:** Decided sequence; letters are illustrative room groups, not individual rooms.

| Death | Route to the fixed exit |
|---|---|
| First | A → exit |
| Second | B → A → exit |
| Third | C → B → A → exit |
| Fourth | D → C → B → A → exit |
| Fifth | E → D → C → B → A → exit |

Each earlier group remains part of every deeper return route. A includes every room crossed on the first escape; B is the extra section preceding A on the second, and so on. Traversing the previous rooms again is an intended part of the design.

The fifth death is an example, not the maximum depth. The full temple extends beyond the excerpt shown in the sketch. The room increment per death, maximum supported depth and handling of deaths inside the death world remain Open.

## Scale and architectural rhythm

**Status:** Draft

The jungle map has **18 room nodes directly under `2DObjects/Rooms`**. The rejected implementation interpreted scale as a 90-room quota and repeated its rows. The replacement has **36 individually authored rooms** and **9,042 painted non-colliding floor cells**, exceeding the requested five-times floor-area scale (1,375 cells in the jungle). The extra area belongs to substantial architectural spaces rather than a room-count quota. Room count and preview increments do not settle campaign death rules.

Use one long procession of connected indoor spaces, folded across terraces or levels to keep the building compact enough to understand. A staircase changes elevation without changing the linear sequence. Every inter-room connection must preserve that sequence. Do not reinterpret the folded drawing as optional wings, parallel paths, a hub or multiple exits.

Alternate expansive enclosed halls with smaller transition rooms. Architectural themes can appear one after another along the procession:

| Theme | Room and obstacle idea |
|---|---|
| Threshold chambers | Small sparse spawn/transition spaces with clear onward doors. |
| Hall of Veils | A huge hall with perimeter supports and separated optional low-plinth groups; shadows can approach around cover. |
| Processional halls | Long spectre charge lanes with lateral refuge space inside the same room. |
| Chapels of Names | Compact chambers with one offset fixture and enough room to pass the partner. |
| Hall of Still Waters | A broad enclosed ceremonial hall with bounded basins and generous dry walking space. |
| Deep sanctums | Monumental later/deeper rooms contrasting with intimate vestibules; no boss or ending role is decided. |

These are new spatial proposals, not independent branches. Halls should look humongous without being uniformly filled with clutter. The first few rooms can remain sparse even though the complete building already exists.

## Obstacles and combat

**Status:** Draft

Dashed marks show possible obstacle placements, not objects already committed or promises of movable-object mechanics.

- Large halls: columns or plinth groups form separated islands, leaving a wide overall path and local room to flank.
- Small rooms: use one offset fixture or edge cluster instead of creating single-player-width bottlenecks.
- Local routes around an obstacle rejoin within the same room; they never bypass another room or a required temple section.
- Keep both sisters and attached shadows accessible for rescue attacks.
- Spectre warnings must remain readable, with reachable lateral refuge or space to block. Avoid inevitable charge hits on immobilized players.
- Fixed columns, low ritual plinths, short partitions and broken stone are obstacle ideas. Their collision, destructibility and movement rules are not decided.

The players must fight their way out through the earlier rooms. Whether each individual combat room locks its exit until cleared, which rooms are safe transitions and exactly how enemies reset between visits remain Open. Do not infer those rules from the earlier combat prototype's always-open return light.

## Chalice-driven enemies

**Status:** Decided direction; tuning and roster are Open.

For a fixed death count, using the chalice changes the enemies encountered along the same route: existing enemies become stronger and new harder types appear. A player who avoids the chalice still follows the death-count-based temple progression. The old rule that avoiding the chalice misses architectural content is superseded.

The existing shadow and dashing spectre provide starting enemy concepts. The illustrated larger spirit is only an **Idea** for a later enemy, with no abilities decided. No specific enemy is assigned a chalice threshold yet; the image is not a balance chart. Preserve soul-like enemies rather than physical skeletons or zombies.

Open: which attributes scale, how many chalice uses advance an enemy tier, how multiple uses during one boss count, which new types appear and whether encounter compositions change with each tier.

## NPC placement

**Status:** Decided placement; built stationary conversation placeholder.

One male NPC stands beside the fixed exit in the Return Sanctuary, leaving the gate and its arrival detector clear. This makes the earlier placement idea concrete without adding a side branch. He uses a single goblin idle frame as temporary artwork, padded to a 64 × 64 frame, but is a `WorldObject` with interaction and collision properties, not an enemy. He has no movement, attacks, HP or goblin logic.

Either hunter can approach and press their interact button (E / O) to talk. Both hunters wait during the shared conversation; only the initiating hunter can reveal or advance the current line with E / O. Temple combat pauses during dialogue, including grab damage, enemies, attacks and spawn warnings. Normal conversation completion, preview reset, overview and scene removal release the hunters. The NPC node is named **Bob**; his displayed speaker name and lines are editable placeholders, not settled lore or identity.

The optional real-world quest per death-world visit remains the decided future direction in [death-world.md](death-world.md). Quest assignment, rewards, availability with unfinished quests and turn-in behavior are not implemented by this first conversation.

## Built temple map

**Status:** Built architectural preview; architectural composition and furnishing remain Draft for playtesting. The requested minimum five-times scale is retained by floor area.

Open [DraftJungleDungeon.tscn](../../Scenes/World/Maps/DraftJungleDungeon.tscn) and select its existing root **`TileMap`** node to edit either area. The jungle's 4,315 cells and the temple's 12,236 cells are painted in this single TileMapLayer, for 16,551 saved cells. There is no `DeathTemple/TileMap` node and no linked `DeathTemple.tscn` instance. Temple cells are offset by `(172, -61)` grid cells, corresponding to an origin of `(11008, -3904)` pixels. The original placement was shifted `(32, 17)` pixels to align with the shared 64 × 64 grid; supporting objects and the hunters placed inside the temple moved by the same amount.

The `DeathTemple` branch now groups only supporting nodes: 36 named rooms and polygon detectors, doors, Bob, spawn markers, encounters and preview UI. Its `tileMapLayer` export points to the shared root `TileMap`; its encounter controller uses the world's existing `EnemyNavigation`. The `tileBounds` export keeps the optional overview focused on the temple portion of the shared grid. Geometry is not generated when the scene plays.

[DeathTemple.tscn](../../Scenes/World/Maps/DeathTemple.tscn) remains an authoring/reference scene. The combined world does not load it, and editing that source does not update the live tiles. Paint live geometry in the root `TileMap`; edit supporting objects under `DeathTemple`. Relocating the temple requires moving its selected cells in the shared grid and moving its supporting objects by the same grid-aligned offset. Moving only the `DeathTemple` branch does not move the tiles. F6 on the separate source alone is safe but provides no playable actors.

**World integration (Decided):** all game areas belong to one persistent world, with travel moving the existing hunters and camera rather than switching world scenes. The jungle and temple share two hunters in the `Players` group and one `AutoCamera`. After scene setup, the temple binds these hunters to Bob and the encounter controller; entering a temple room refreshes automatic binding for hunters added later. Optional `players` and `camera` exports allow explicit references. A world replacing actors can also call `bindHost()`. Loading the world does not make the temple replace `GlobalStates.session`, change inventory or dungeon progress, heal or teleport hunters, or take ownership of the shared projectile group. Dialogue holds the shared hunters and their attacks while keeping the rest of the world and camera active. Removing the temple branch releases its participants and restores any preview camera settings.

The host chooses when and where to enter the temple. The existing `SpawnPoints/Death01` through `Death12` markers provide instance-relative destinations; `startPreview(depth)` explicitly resets temple encounters, heals and teleports the shared hunters, and snaps the shared camera. `exitReached` emits once per joint arrival at the fixed return gate and re-arms when both hunters leave its detector. The host can connect that signal to its return flow. Campaign death counting, revival and travel are still separate, unimplemented work.

| Measure | Jungle dungeon | Death temple |
|---|---|---|
| Room nodes | 18 | 36 individually authored rooms |
| Painted cells without TileSet collision | 1,375 | 9,042 (6.576×) |
| Floor cell size | 64 × 64 | 64 × 64 |

The floor comparison excludes solid fixtures and wall tiles. The ten-row / 90-room layout is rejected and replaced. The [room design guide](death-temple-room-guide.md) records every room's shape, dimensions and purpose, with rendered examples. The [authored plan](../../Resources/World/DeathTemplePlan.json) stores explicit origins, polygons, fixtures and connector paths; there is no repeated-row layout loop.

Six spatial sections form one chain: Last Light, Veil Procession, Hall of Veils, Still Waters, Echoes and Judgment, and Deep Sanctums. These are architectural areas along the route, not branches. Landmarks include paired-column naves, a divided choir, a cruciform transept, an octagonal rotunda, a basin chamber and the inner temple. Offset thresholds and small chapels separate the larger reveals.

**Assets:** original `Assets/TileSet/wall_sheetx2.png`, existing `Door.tscn` / `door.png` and `DoorTrigger.tscn` / `stoneDoor.png`. No `Copy` sheet is referenced. The shared TileSet contains named `Jungle` (source 2) and `DeathTemple` (source 0) atlas sources using that same PNG. Separate atlas definitions preserve each area's existing collision polygons, tint alternatives and wall sorting while both paint the same TileMap node. [DeathTemple.tres](../../Resources/TileSets/DeathTemple.tres) remains the reference scene's TileSet; the live world does not depend on it. Original artwork and existing door scenes retain their behavior.

**Controls:** the host hunters retain their movement, combat and interaction controls. E / O interacts with wooden doors or Bob; during dialogue only the initiating hunter reveals or advances lines. `enablePreviewControls` defaults to **false**, hiding the authoring HUD and leaving host keyboard input alone. If enabled, shortcuts respond only while hunters occupy the temple or overview is open: PageDown / PageUp select deeper / shallower starts; Home / End select first / deepest; R resets the selected start and encounters; M toggles overview. Manual map edits replaced many preview passages with wooden doors; the authoring utility retains its original door plan.

There are **12 authoring previews**. The builder places them using three rooms per increment: first in room 3, fifth in room 15 and deepest in room 36. Manual edits to the saved scene moved `Death01` near the sanctuary NPC for dialogue testing and also repositioned `Death12`. Each preview follows the route toward room 1's fixed gate. These markers are layout-review aids, not a campaign death counter, decided room increment or campaign cap. Previewing preserves the host's existing session and inventory.

The scene now contains **map geometry, spawn-depth previews, one stationary conversation NPC and timed encounters in the first three rooms**. Later-room populations, chalice tiers, NPC quests and real-world death/revival transitions remain unimplemented. Doors are not chalice locks or encounter-clear gates.

## First three room encounters

**Status:** Decided preview scope and starting tuning; campaign visit persistence remains Open.

Rooms 1–3 each have two `EnemySpawner` nodes, sharing three editable `Marker2D` children under `EnemySpawnPoints`. They produce the existing `GraspingShadow` grabber and `DashingSpectre` charger, one monster per attempt. The escape route passes these rooms in order 3 → 2 → 1 → fixed exit. Rooms 4–36 have no spawners in this pass.

| Setting | Grabbers | Chargers |
|---|---|---|
| Maximum alive per originating room | 8 | 3 |
| Initial wait before warning | 3 s | 6 s |
| Repeat interval | 4 s | 12 s |
| Warning duration | 0.75 s | 0.75 s |
| Interval jitter | 0 | 0 |

Pending warnings count toward the cap. A monster continues occupying its originating spawner's slot when it pursues into another room. After a full cap loses a monster, the spawner waits a whole repeat interval before refilling. These independent caps do not change the jungle miniboss's Goblin/Wizard sacrifice rules.

| Room | Shared marker positions, relative to the room |
|---|---|
| `Temple01ReturnSanctuary` | (168, 352), (488, 416), (296, 480) |
| `Temple02ThresholdOfAsh` | (160, 160), (352, 288), (608, 160) |
| `Temple03AwakeningChapel` | (96, 160), (224, 288), (352, 160) |

Either hunter entering starts that room's timers after the temple navigation mesh is ready. Empty rooms pause their timers and pending warnings, preserving the remaining wait; returning resumes them. Existing monsters remain alive and may pursue beyond their room. A spawn must be at least 125 units from either hunter and 50 from another enemy or pending warning. Selection and materialization both check safety, including the enemy's body shape against walls, closed doors and Bob. If no point is safe, spawning waits and retries.

Talking to Bob or opening the overview pauses all temple players, enemies, projectiles, spawners and warnings. Dialogue text and controls remain active. Pause reasons are independent of each other and of the global pause menu. Reset or depth selection cancels warnings, removes owned monsters and attacks, releases grabs, heals and teleports the hunters, then re-arms occupied-room initial waits. It does not change doors, geometry or campaign progress.

Both spirits use the temple's baked navigation mesh. The charger checks its full body width against world objects while warning and moving, and never exceeds its warned endpoint if a door opens. The grabber rechecks line of sight before attaching, preventing grabs through a closed door. Their standalone combat prototype retains direct movement when no navigation mesh exists.

## Authoring and verification

The authoring utility [BuildDeathTemple.gd](../../Tools/BuildDeathTemple.gd) stamps the explicit room plan, navigation, shared spawn markers and six spawners, then saves them using Godot's editor scene packing. To deliberately rebuild the reference scene, run `<godot> --headless --editor --path . --script res://Tools/BuildDeathTemple.gd`. Rebuilding replaces manual edits to that reference scene and its TileSet; it does not refresh the live shared TileMap or supporting temple nodes. Ordinary play and editor inspection do not run it.

The utility also places Bob and [DeathTempleStranger.dialogue](../../Resources/Dialogue/DeathTempleStranger.dialogue), leaving shared actor binding to runtime. It does not generate players or a camera. Dialogue Manager 3.10.4 is enabled and pinned in `addons/dialogue_manager`. The lowercase addon directory matches the plugin's resource paths. Game dialogue code lives outside the vendor files. One local vendor fix shallow-copies line data before attaching the runtime resource reference, preventing a resource from retaining itself after a conversation. Preserve or reassess that patch on upgrades.

Validation uses throwaway scenes: connected floors; actual room graph exactly linear; player-sized physics routes through non-rectangular rooms, fixtures, turns and opened passages; safe placement at every depth preview; normal-view restoration and the shared exit. The jungle scene is also smoke-tested for regressions.

The NPC pass additionally checked collision from both sides, range checks, both initiating players, partner input isolation, movement/action suppression, normal completion, cancellation, buffered-input cleanup, reset, overview and removal. The same interaction checks passed on a separately generated temporary temple, preserving the manual map edits. The conversation panel was rendered and inspected at the 640 × 360 game viewport. The architectural, jungle and combat-prototype scenes passed headless smoke runs.

The timed-encounter pass checked both the saved temple and a separately generated temporary copy: real initial/repeat timing, all three rooms' 8/3 caps and refills, ownership beyond room bounds, shared warning reservations, last-moment player exclusion, and empty-room warning pause/resume. Three attached grabbers and a live projectile verified dialogue/overview pauses, independent pause reasons and same-room reset cleanup. Door tests covered full-body warning clipping, closing during a charge, opening after commitment, initial overlap, player pass-through damage/blocking and grabs blocked by doors. Jungle integration verified local projectile ownership and pause scope, all spawn positions' collision/navigation clearance, actual spirit path generation and unchanged legacy minion counting. Temple, jungle and standalone combat-prototype headless smoke runs passed. Throwaway test scenes were removed after verification; the builder did not overwrite the manually edited temple.

The reusable-scene pass verified the authored temple and a temporary builder-generated copy nested directly under the jungle at a nonzero offset. Checks covered two shared hunters and one camera, safe actor-free F6 loading, inventory/session preservation, automatic actor binding, real room activation and spawning, spirit navigation paths, dialogue initiated by either hunter, host-owned projectile pause/reset, preview teleport and camera restoration, repeated return-gate arrivals, and removal during dialogue or overview. The jungle and actor-free temple passed 300-frame headless smoke runs without script errors. Temporary test scenes and generated copies were removed; authored geometry was preserved.

The single-world pass made the placed temple local using Godot's editor scene packing, preserving the existing temple and player-container positions. Before/after comparison covered all 2,086 saved nodes, stored properties, tile data, node references and persistent signals. The combined scene has no `DeathTemple.tscn` dependency. A throwaway scene verified all 54 room nodes, shared hunters/camera/session, navigation and spawning, doors, Bob's dialogue and host-owned projectile pauses, overview restoration, repeated gate arrivals, and teleport travel back to the jungle without replacing actors or the world. The combined map passed its 300-frame headless smoke run without script errors. Temporary conversion and test files were removed.

The shared-TileMap correction superseded the separate local temple layer. Godot copied all 12,236 temple cells into the existing jungle TileMap without overwriting any of its 4,315 cells; every source selection, atlas coordinate, alternative and stored tile property was compared after packing. The extra temple TileMap and navigation region were removed. Runtime checks verified actual temple wall collisions, navigation paths in both areas, temple spawns and room activation, Bob's conversation and shared projectile pause, temple-only overview bounds and restoration, and repeated exit detection. The main world passed its 300-frame headless smoke run without script errors. Temporary conversion and behavior scenes were removed.

## Earlier concept and implementation

The [earlier branching sketch](../images/death-temple-concept.png) is preserved as **superseded reference only**. Its sealed wings, chalice-controlled room access and short bypass recommendation are no longer the design.

The standalone combat prototype remains an earlier enemy test. Its independently edited files are separate from the new architectural preview. Neither preview implements campaign death-count progression or chalice-driven enemy tiers.

## Generation record

Generated using built-in ImageGen. Final artwork: [death-temple-linear-concept.png](../images/death-temple-linear-concept.png). Architecture is a schematic sketch, not a tile/collision plan. The project-wide 64 × 64 sprite-cell standard still applies to future game assets.

<details>
<summary>Generation prompt</summary>

```text
Use case: stylized-concept
Create a beautiful landscape game-level-design SKETCH SHEET titled "TEMPLE OF THE DEATH GOD" with subtitle "LINEAR ASCENT • REVISED CONCEPT • DRAFT". Fine architectural ink, restrained gray/lavender watercolor on parchment, readable short labels, professional Zelda-like level-design concept art, grand enclosed sacred stone interiors. This is concept artwork only.

CRITICAL DESIGN: ONE LINEAR SEQUENCE of enclosed rooms, no branching temple wings, no hub-and-spoke layout, NO shortcuts, no alternative exits. More deaths place the players DEEPER along the SAME continuous temple route. They must fight toward ONE FIXED EXIT, revisiting ALL earlier rooms. Chalice use in the living world ONLY strengthens enemies and introduces harder enemy types. It DOES NOT unlock, expand, furnish or change the architecture. Clearly distinguish death-count spawn depth from chalice-driven enemy strength.

Main left 70%: enormous temple interior overhead cutaway architectural plan, roofs removed only for visibility, all rooms enclosed. A long ascending linear procession, arranged in FIVE visually readable depth bands stacked vertically, exit at TOP, fifth-death spawn near BOTTOM. Several connected rooms per band, alternate huge roofed halls and small chapels / vestibules. Connect every room through exactly one forward doorway/stair and one backward doorway, forming a single unambiguous chain. It may bend horizontally within a band then stairs ascend to the next band, but NO crossing routes, NO side loops, NO bypasses. Five clear numbered SPAWN MARKERS along the same chain, corresponding to successively deeper positions: "DEATH 1" nearest exit, then "DEATH 2", "DEATH 3", "DEATH 4", "DEATH 5" farthest from exit. All arrows point toward the fixed top exit. Room symbols and each band are schematic, not exact campaign counts. Small room transitions contrast with broad rectangular and round vaulted halls with wide walkable floors. Draft optional obstacle sockets shown as subtle dashed rectangles around floor edges, some perimeter pillars and low plinths; leave generous co-op combat lanes and refuge space. No outdoor ground or courtyard, no sky, no villages. Tiny two-sister silhouettes at death-5 spawn emphasize immense architecture. Below death-5 section add a broken-line continuation explicitly labeled "DEEPER CAMPAIGN SECTIONS" to communicate the temple is vastly bigger than just this first-five-deaths excerpt, NOT a new exit. The physical temple is fixed; exploration proceeds by arriving deeper, not by world creation.

Highlight the FULL continuous death-5 route in warm pale gold all the way through bands 4,3,2,1 to the top exit. Earlier band numbers remain visible. Include a robed NPC alcove INSIDE the last small room BEFORE the sole exit (same mandatory route, not a side branch), label "NPC / RETURN SANCTUARY". Mark only ONE exit labeled "FIXED EXIT TO LIFE". Do not confuse any spawn chamber or downward continuation with an exit.

Right top panel: diagram titled "DEATH CHANGES THE START" with FIVE simple route rows, arrows LEFT toward the SAME exit:
"1: EXIT ← A"
"2: EXIT ← A ← B"
"3: EXIT ← A ← B ← C"
"4: EXIT ← A ← B ← C ← D"
"5: EXIT ← A ← B ← C ← D ← E"
A–E stand for room groups, not one room each. Caption "Death 5 revisits every earlier room". Paths include ALL preceding groups, no skips, no separate terminal at E.

Right middle panel: "CHALICE CHANGES THE ENEMIES" show three small enemy-design groups, weak smoky shadows then stronger shadows plus pale dashing spectre then an ominous new taller incorporeal spirit silhouette with question mark. Third spirit is a design IDEA, not an implemented enemy. Caption "Stronger enemies + harder new types" and "Same rooms. Same route." No skeletons, zombies, fleshy monsters, gore or weapons made of bones.

Right lower interior vignette: small twin silhouettes within a huge high-vaulted enclosed hall, monumental pillars along edges, sparse plinths, long route toward a smaller doorway in far wall, ghosts as indistinct shapes. Title "VAST HALLS / SMALL CHAMBERS". All light is interior spectral glow, no outdoor openings. Temple should feel humongous, far larger than a starter jungle dungeon, relevant through entire campaign.

Footer short notes: "Death count = deeper spawn" and "Chalice use = enemy power / roster" and "Architecture fixed • No chalice-locked rooms". Add "First five deaths shown; full temple continues much deeper." Do not add unlock stages, sealed branches, door key icons, chalice gate banners, optional bypasses or an easy revival shortcut. Temple architecture/obstacles are Draft proposals; the death and chalice progression rules are the user's decided design.
```

</details>

<details>
<summary>Route-topology correction prompt</summary>

```text
Revise the most recent TEMPLE OF THE DEATH GOD sketch. Preserve the parchment ink/lavender architectural style, title, right-hand explanatory route rows, enemy-scaling panel and interior vignette, and footer. CRITICAL: REDRAW THE ENTIRE LEFT ARCHITECTURAL PLAN AS A CLEAR ORTHOGRAPHIC OVERHEAD MAP, NOT PERSPECTIVE. Its stair topology is wrong: every deeper start MUST traverse all shallower rooms in order. A single serpentine sequence with precisely these connections and no others:

TOP ROW / BAND 1: DEATH 1 spawn at far LEFT before every room. Proceed RIGHT through three rooms in series, then NPC sanctuary, then sole EXIT at far RIGHT. Direction all RIGHT.
ROW 2 / BAND 2: DEATH 2 spawn at far RIGHT before every room. Proceed LEFT through three rooms in series. At FAR LEFT, ONE staircase joins UP to the LEFT START of row 1 BEFORE the Death-1 marker. Thus Death2 walks whole row2 then whole row1.
ROW 3 / BAND 3: DEATH 3 spawn at far LEFT before every room. Proceed RIGHT through three rooms in series. At FAR RIGHT ONE staircase joins UP to the RIGHT START of row2 BEFORE the Death2 marker.
ROW 4 / BAND 4: DEATH 4 spawn at far RIGHT before every room. Proceed LEFT through three rooms in series. At FAR LEFT ONE staircase joins UP to the LEFT START of row3 BEFORE the Death3 marker.
BOTTOM ROW / BAND 5: DEATH 5 spawn at far LEFT before every room. Proceed RIGHT through three rooms in series. At FAR RIGHT ONE staircase joins UP to the RIGHT START of row4 BEFORE the Death4 marker.
There must be EXACTLY FOUR inter-row stair connections, alternating LEFT, RIGHT, LEFT, RIGHT as you descend from row1/row2 to row4/row5. The EXIT must ONLY connect to row1's final room and NO stairs. No paths between row1 right and row2 right. No paths between row2 left and row3 left. No paths between row3 right and row4 right. No paths between row4 left and row5 left. No extra connecting paths at all. No dead-end rooms or optional side chambers.
Each spawn marker MUST be at the START of its band, never in the middle. The full gold route starts bottom-left death5, runs right, up, left, up, right, up, left, up, right to exit, visibly passing EVERY earlier spawn marker. Draw many clear small arrowheads showing this exact exitward direction. Vary rooms along the chain: huge halls, small chapels, vestibules, low plinths and dashed optional obstacle sockets, roofed enclosure understood. Keep ample co-op floor space. Separations between rows are solid walls or neutral parchment with no passage.
A dotted continuation BELOW death5's starting side is labeled DEEPER CAMPAIGN SECTIONS, a future continuation backward from that start, not a second exit. Footer first-five-deaths disclaimer stays.
This is a topology correction, prioritize the perfectly readable unbranching serpentine sequence over decorative perspective. All existing right-side text and concepts remain.
```

</details>
