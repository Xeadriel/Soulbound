# Lighting toolkit

## Status

**Decided:** reusable Godot 4.4 Compatibility components. Existing maps, players, props and projectiles are not decorated automatically. See the [design](superpowers/plans/2026-12-03-lighting-toolkit.md) and [implementation plan](superpowers/plans/2026-12-07-lighting-toolkit-implementation.md).

## Add lighting to a map

1. Instance `Scenes/World/Lighting/IndoorMask.tscn` under the map root, alongside its normal tile layers. Use editable children if needed to paint the instanced layer. Its supplied 64×64 marker tile marks shelter; leave exposed areas empty. Markers are visible in the editor and hidden during play, with no collision or navigation geometry.
2. Instance `Scenes/World/Lighting/LightingEnvironment.tscn` directly under that same map root. Assign the IndoorMask node to its `indoorMask` Inspector field. Keep one environment per world canvas: CanvasModulate affects the whole canvas, not just descendants.
3. Tune `outdoorAmbient` and `indoorAmbient`. Defaults are warm-neutral daylight `(0.90, 0.88, 0.82)` and cooler readable shelter `(0.30, 0.34, 0.42)`. RGB differences can brighten some channels while dimming others. Ambient alpha is ignored.
4. Instance a light preset beneath a prop, character or projectile and move the light's origin to the emitter. To give both players faint personal light, attach the Character preset beneath each player yourself.

The environment previews ambient lighting and generated blockers in the editor. PropertyLight previews its configured energy without animated flicker. Generated children have no scene owner and do not become saved map content. Painting/erasing refreshes affected mask chunks. Moving, rotating, mirroring or scaling the layer moves the correction without rebuilding images. Palette edits reuse existing textures. Removing/readding a map resumes synchronization; removing its assigned mask or moving that mask to another map restores outdoor-only lighting.

Shelter masks require a square, orthogonal stacked TileSet; the supplied marker uses this layout. A missing or unsupported mask produces an Inspector warning and outdoor-only ambient. World tile layers can use their existing collision layout independently of the shelter marker grid.

Keep HUD and menus on their separate CanvasLayer. The existing dungeon HUD already does this. Custom unshaded materials intentionally bypass native lighting. The toolkit does not replace existing materials or assign light masks to receivers.

## Light presets and controls

Presets live in `Scenes/World/Lighting/Presets/` and inherit the generic `Scenes/World/WorldObjects/Properties/PropertyLight.tscn` component.

| Preset | Color | Energy | Size | Height | Flicker |
|---|---|---:|---:|---:|---|
| Torch | `#FFC080` | 0.8 | 1 | 32 | ±5%, speed 2 |
| Fireplace | `#FFAD66` | 1 | 1.5 | 32 | ±8%, speed 1.5 |
| Character | `#D6E4FF` | 0.15 | 0.5 | 24 | Off |
| Magic | `#80BFFF` | 0.7 | 0.75 | 24 | Off |
| Sunbeam | `#FFF0CC` | 0.25 | 1 | 64 | Off; shadows disabled |

- `enabled`, `color`, `energy`: native light settings. Negative energy clamps to zero.
- `texture`: optional custom light texture; null uses the shared procedural radial gradient.
- `size`: native texture scale. The default radial texture is 256×256 at size 1; sunbeams use a 128×384 elongated gradient. Scale the component if a differently shaped footprint is needed.
- `lightHeight`: height in pixels for native normal-map lighting; it does not simulate physical world height.
- `flickerEnabled`, `flickerAmount`, `flickerSpeed`: smooth independent variation around base energy. Amount clamps to 0–1, speed to zero or above. Pause freezes flicker even beneath an always-processing parent.

Textures are shared resources; change component values for per-instance tuning. Enable editable children to customize native shadow filtering or cull masks on the `PointLight2D` child. The Sunbeam preset is decorative, not physical directional sunlight.

## Automatic shadows

The environment scans its map subtree, including a map root that is itself a TileMapLayer. It includes tile collision polygons and StaticBody2D, RigidBody2D, and CharacterBody2D bodies on PLAYER or OBSTACLE. CAMERA_BORDER and PUZZLE take precedence over those layers. Gameplay `Character` subtrees, Area2D geometry and other CanvasLayers are excluded.

The whole `SlippyBoxPushPuzzle` subtree is excluded from shadow generation even when active. Its board, goal, borders and boxes use `Resources/Lighting/PuzzleUnshaded.tres` so ambient light, local lights and world shadows leave the board colors unchanged. Use the same material for new board sprites. Block toggles still tint the sprites. The separate physical puzzle terminal remains lit and casts a shadow.

Rectangle and convex polygon shapes are used directly; circles and capsules use 32-segment contours. Segment/concave segment shapes become open occluders. Infinite boundaries and unsupported shapes are skipped with an actionable warning. Multiple shape owners, local shape offsets, tile flips/transposition, parent transforms and mirrored geometry are supported. Existing TileSet occlusion polygons are independent: avoid authoring duplicate native occluders for the same collision walls when using automatic blockers.

Body movement updates occluder transforms without rebuilding polygons. Shape-resource edits, replacement, owner transforms, layer changes, spawning and removal update only the affected source. A blocker follows the visibility of its nearest `WorldObject` ancestor, or the body or tile layer itself for standalone sources. Hiding a prop or its parent removes its shadow without changing collisions. Revealing it restores the shadow if the collision is active. Closed doors still cast shadows when their collision helpers are hidden. Opening a door removes its shadow. Tree pause preserves obstacle shadows.

Godot 4.4's `set_cell`/`erase_cell` do not emit TileMapLayer.changed. IndoorMask receives dirty-cell callbacks. For ordinary world tile layers, the blocker manager compares native packed cell data every 0.1 seconds and rebuilds a layer's geometry only when needed. Thus body changes settle within one physics update; ordinary tile cell edits can take 0.1 seconds plus that update. TileSet/shape resource changes are signal-driven. This check also runs during pause.

For immediate updates after custom collision changes, call:

```gdscript
$LightingEnvironment.refreshBlockers()
```

For a complete ambient/cache refresh, for example after replacing a shelter layout, call:

```gdscript
$LightingEnvironment.refreshLighting()
```

Do not call either refresh every frame. Normal component edits and movement are automatic.

## Rendering and performance limits

Masks use 16×16-cell chunks, one texture pixel per mask-local pixel and a radius-two box blur. A two-pixel sampling halo avoids shelter-edge discontinuities; a one-pixel black texture gutter makes adjacent native light filtering sum correctly at transformed chunk boundaries. Chunk interiors do not overlap. Cached images/textures remain temporary. Empty shelter produces no correction lights.

Each chunk enables one subtractive light for dimming channels and, only when needed, one additive light for brighter channels; zero-contribution lights remain disabled. Enabled lights count against Compatibility's native lights-per-item limit. A large sprite or tile rendering quadrant can intersect several chunks even if each pixel is influenced by only one interior. Crowded lights can be omitted by the renderer; there is no toolkit light-priority scheduler. Keep footprints/local-light overlap restrained, keep receivers reasonably sized, and check the actual map in Compatibility.

Rendered checks on Godot `4.4.stable.official.4c311cbee`, NVIDIA RTX 3090 / driver 617.42 showed contribution saturation between 13 and 14 local lights on a receiver with two ambient correction lights. Treat this as a measured limit of that fixture, not a portable supported light count. The renderer's culling/order affects which lights contribute. Four 1024×1024 mask chunks took about 1.2 seconds to rasterize initially in the debug executable; unchanged frames reuse their images. Painting at chunk corners can rebuild several chunks and briefly stall the editor. Large maps should be checked on target hardware.

Native materials and local-light normal mapping are preserved. Ambient correction uses a distant virtual light height so flat normal-map receivers match unnormal-mapped receivers. Non-flat normals can change that correction; exact regional ambient on future normal-mapped art requires renewed visual validation. Bright overlapping local lights can clip in Compatibility. Daylight is simplified ambient illumination; physical sun shadows, bounce lighting and time-of-day mechanics are outside this version.

## Verification

Temporary fixtures under `res://_tmp_test/lighting/` verified native default/mixed-sign ambient palettes, tinted/translucent surfaces, flat normals, unchanged HUD, local-light addition, negative cells, erasure, four-chunk corners, transformed layers, independent flicker, pause, real door orientations, puzzle boxes, shape changes, spawning/removal and TileSet/cell edits. Fixtures are removed after verification; repeat the scenarios below when changing the toolkit.

At 640×360 and 3× integer scaling, inspect an indoor/outdoor boundary, two players crossing it, a torch and projectile on both sides, overlapping lights, mask corners, fire flicker and moving shadows. Rotate/nonuniformly scale the mask and check for seams. Open/close both door orientations and toggle/move puzzle boxes, then pause and resume. Check spawned/removed props and live tile edits. Use viewport pixel comparisons for palette targets away from softened boundaries (tolerance 3/255 per RGB channel); headless checks cannot prove rendering.

The real dungeon integration also tracked 137 source holders and ran 60 frames in approximately 1,000 ms at an explicit 60 FPS cap. This proves it sustained that fixture's cap, not an uncapped benchmark. The editor-context fixture verified live paint/erase, static torch preview and packed-scene exclusion of generated children. Its editor shutdown RID warnings also occurred in an empty editor-context fixture with identical allocation counts.

Run the import and dungeon smoke commands from [AGENTS.md](../AGENTS.md), inspecting logs for new SCRIPT ERROR output. Generated script .uid files belong in commits. Known headless editor progress-dialog/task errors are separate from script failures.
