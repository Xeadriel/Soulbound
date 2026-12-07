# Lighting Toolkit Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Build reusable indoor/outdoor ambient lighting, attachable lights, and automatic collision-based shadows.

**Architecture:** A map-level LightingEnvironment owns outdoor CanvasModulate, chunked regional correction lights, and generated occluders. IndoorMask supplies shelter cells; independent PropertyLight instances supply shadowed local illumination. Generated nodes and textures remain temporary.

**Tech Stack:** Godot 4.4, GL Compatibility, GDScript, native 2D lighting.

**Spec:** [Approved lighting design](2026-12-03-lighting-toolkit.md). Implementation approved in chat on 2026-12-07; native execution.

## Global Constraints

- Build reusable lighting components for Godot 4.4 Compatibility.
- Lighting operates independently of room activation.
- Apply the result spatially to tiles, props, and moving characters without replacing their materials.
- Generated masks and occluders remain temporary.
- Existing maps and object scenes will remain for you to decorate.
- Sunbeams are optional decoration; physical sun shadows and bounced-light simulation are outside this version.
- Work on feature/lighting-toolkit; commit explicit toolkit files and script .uid files, preserving existing user changes. No push, merge, or PR.

## Review Focus

1. Mixed-sign RGB ambient correction, flat normals, transparency, HUD isolation and local-light addition (Task 1).
2. Erasure at negative coordinates and four-chunk corners; unchanged cache entries and transformed layers (Task 2).
3. Independent flicker, preserved base energy, and pause (Task 3).
4. Mirrored/transposed tile collision and transformed multi-shape bodies; Character versus CharacterBody2D (Task 4).
5. Disabled ancestors versus pause, shape edits, movement, reparenting and removal without stale geometry (Task 5).

## Files and interfaces

- Scripts/World/Lighting/LightingEnvironment.gd: map orchestration; exports outdoorAmbient, indoorAmbient, indoorMask; refreshLighting() and refreshBlockers().
- Scripts/World/Lighting/IndoorMask.gd: @tool TileMapLayer; shelterChanged(changedCells: Array[Vector2i]).
- Scripts/World/Lighting/LightingMaskCache.gd: RefCounted; rebuild(mask), updateCells(mask, cells) -> Array[Vector2i], imageForChunk(chunk) -> Image.
- Scripts/World/Lighting/LightingBlockerGeometry.gd: RefCounted; static shapePolygons(shape: Shape2D) -> Array[PackedVector2Array].
- Scripts/World/Lighting/LightingBlockers.gd: discovery, cached geometry, transforms, enablement; refreshBlockers().
- Scripts/World/WorldObjects/Properties/PropertyLight.gd: @tool Node2D with native PointLight2D child; enabled, color, energy, texture, size, lightHeight, flickerEnabled, flickerAmount, flickerSpeed.
- Component scenes in Scenes/World/Lighting and Scenes/World/WorldObjects/Properties; five light presets in Scenes/World/Lighting/Presets.
- Shared procedural light textures and marker TileSet in Resources/Lighting; editor marker in Assets/Lighting/IndoorMarker.svg.
- docs/lighting-toolkit.md: placement, controls, limitations and verification; link from docs/README.md.

## Shared verification

Use A:\Programming\Godot\Godot_v4.4-stable_win64.exe. Import with --headless --path . --import. Run each temporary scene under res://_tmp_test/lighting; tests must print PASS and exit nonzero on failure. Rendering checks require --rendering-method gl_compatibility without --headless. Remove temporary scenes and their .uid files before committing. Check output for new SCRIPT ERROR, not only exit status.

### Task 1: Prove regional ambient composition

- [x] Create and run a failing rendered swatch test at 640x360. Check white, tinted and translucent sprites, flat normals, moving receivers and separate CanvasLayer HUD. Use palettes (0.90,0.88,0.82)/(0.30,0.34,0.42) and (0.70,0.60,0.50)/(0.30,0.40,0.70).
- [x] Implement outdoor CanvasModulate and opaque masked additive/subtractive PointLight2D contributions from signed per-channel indoor-outdoor differences. Energy 1, no ambient shadows, full world z-range; do not replace receiver materials.
- [x] Render again: world swatches within 3/255 per RGB channel of target, unchanged HUD, correct local-light addition. Repeat at 3x integer scaling and record crowded-light limits. Stop and revise design if native composition cannot meet this gate.
- [x] Import .uid files, remove fixture, commit: Add regional ambient lighting foundation.

### Task 2: Implement shelter painting and cached chunks

- [x] Write and run failing mask/cache tests: empty mask; erase last cell; negative floor division; neighboring seams <=1/255; unchanged texture identity; four-chunk corners; islands; paint bursts; transformed parent; hidden runtime markers.
- [x] Implement 64x64 square marker tiles with no physics/navigation. Coalesce TileMapLayer.changed and diff occupied-cell snapshots.
- [x] Cache 16x16-cell chunks at one pixel per local pixel. Use a two-pixel halo and separable radius-two box blur; crop to nonoverlapping interiors. Only expanded changed-cell chunks rebuild. Remove empty chunks. Linear filtering, opaque grayscale, no repeat.
- [x] Transform correction nodes with the mask without rerasterization. Missing mask gives outdoor-only light and editor warning; unsupported non-square/nonorthogonal layouts disable correction with warning.
- [x] Run headless and rendered seam tests; verify editor previews and no serialized generated children. Remove fixture; commit: Add paintable indoor lighting masks.

### Task 3: Build attachable lights and presets

- [x] Write and run failing PropertyLight tests: values set before/after ready; energy 0.8 with amount 0.05 stays within [0.76,0.84]; base energy unchanged; disabled light off; pause freezes; duplicates differ; null texture fallback; static editor preview.
- [x] Implement native shadowed child, shared 256x256 radial gradient, elongated sunbeam gradient, and smooth independent noise flicker driven only by unpaused time. Clamp negative energy/speed and amount to [0,1].
- [x] Supply presets: Torch #FFC080/0.8/size1/height32/flicker0.05,speed2; Fireplace #FFAD66/1/size1.5/height32/flicker0.08,speed1.5; Character #D6E4FF/0.15/size0.5/height24; Magic #80BFFF/0.7/size0.75/height24; Sunbeam #FFF0CC/0.25/size1/height64. Last three do not flicker; Sunbeam does not cast shadows.
- [x] Run tests and inspect temporary player/prop/projectile attachments across shelter boundaries, overlap and pause. Remove fixture; commit: Add reusable light components and presets.

### Task 4: Generate blockers from collision geometry

- [x] Write and run failing geometry tests: rectangle bounds (-8,-4,16,8), multiple enabled shapes, PLAYER-layer props, blue CharacterBody2D puzzle box, excluded gameplay Character/areas/camera borders; real horizontal/vertical doors; transformed and mirrored tile/body geometry.
- [x] Discover StaticBody2D/RigidBody2D/non-Character CharacterBody2D on PLAYER, OBSTACLE or PUZZLE. Exclude Character subtrees, Area2D geometry and CAMERA_BORDER. Use shape owners and PhysicsLayers constants.
- [x] Convert rectangles/convex polygons directly, circles/capsules with 32-segment contours, segment/concave segments as open two-point occluders. Skip infinite boundaries with actionable source warning.
- [x] Read all eligible TileSet physics layers and collision polygons, respecting flip/transpose and transforms, independent of visual texture offsets. Generated occluders are two-sided, outside disabled source subtrees, unowned and reconciled by refreshBlockers().
- [x] Run tests and visually inspect walls, props, doors and box shadows independently of room activation. Remove fixture; commit: Generate light blockers from world collisions.

### Task 5: Synchronize blockers without rebuilding the map

- [x] Write and run failing tests for movement/parent transforms, in-place shape edits/replacement, disabled shape owners, layer changes, tile edits, spawn/remove/reparent, door open/close, toggles, pause and explicit disabled ancestors. Assert cached polygon identity for movement/idle; repeated refresh creates no duplicates.
- [x] Discover initially and on tree additions/removals. Coalesce refresh, observe shape/TileSet resources, disconnect stale subscriptions. Poll registered-source transforms/collision state each physics tick; no full-tree or tile scan each frame.
- [x] Separate geometry invalidation from transforms. Evaluate effective process_mode inheritance and body disable_mode; pause alone preserves blockers. Keep manager active during pause for external changes.
- [x] Verify updates within one synchronization tick after deferred collision changes settle and repeated load/unload. Remove fixture; commit: Keep lighting blockers synchronized with collisions.

### Task 6: Document placement and verify the assembled toolkit

- [x] Assemble temporary integration scene with both players, HUD, tile walls, props, both doors, boxes and projectile lights. Test empty/full/disconnected masks, corners, transformed layers, missing references and teardown.
- [x] Run headless import, integration scene and res://Scenes/World/Maps/DraftJungleDungeon.tscn --quit-after 300. Wait approximately two seconds for navmesh baking in behavior tests; move AutoCamera when teleporting players. Only documented existing cache/editor errors count as known noise.
- [x] Inspect rendered integration at 640x360 and 3x integer scaling; record observed light limits and performance with source counts and machine details.
- [x] Write placement/tuning/refresh instructions, geometry/layout support, native light budget, HUD isolation and pause behavior. Both-player lights are optional presets; do not decorate existing scenes. Exact regional correction on future non-flat normal maps requires renewed visual validation.
- [x] Remove all temporary fixtures, import new .uid files, validate scene references, run git diff --check and compare working-tree baseline. Commit: Document and verify the lighting toolkit.

## Implementation Notes

- All six tasks completed on `feature/lighting-toolkit`. Native execution included a fresh whole-branch review and a fix pass for lifecycle, palette-cache and tiny-grid findings.
- Godot 4.4 cell edits do not emit TileMapLayer.changed. IndoorMask uses `_update_cells`; ordinary layers compare native packed cell data every 0.1 seconds. Geometry is extracted only for changed sources. Explicit refresh remains immediate.
- A one-pixel black sampling gutter surrounds disjoint chunk interiors to prevent native light-atlas seams after rotation/scaling. Ambient correction height is 1,000,000 pixels for flat normal-map receivers.
- Palette edits reuse textures; zero-contribution native lights stay disabled. Generated blockers reconnect on tree reentry, and detached/cross-map shelter references restore outdoor-only lighting.
- Verification passed: rendered ambient composition, mask chunks, PropertyLight, blocker geometry, blocker synchronization, lifecycle, editor-context preview/packing, rendered integration at 640×360 and 3× scaling, headless/rendered real-dungeon integration, import, and the 300-frame dungeon smoke test. See the [placement guide](../../lighting-toolkit.md) for measured native renderer/performance limits.
- Temporary behavior fixtures were retained for the final review/regression run, then removed together. Existing user asset, projectile and map changes were preserved.

## Assumptions

All numerical defaults are approved starting values, not hard artistic limits. This ships a toolkit without decorating existing gameplay scenes. Square orthogonal shelter layers suffice. No time-of-day mechanics, physical sunlight, bounced light, dependency or receiver-material replacement is included.
