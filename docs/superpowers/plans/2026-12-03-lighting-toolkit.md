# Soulbound Lighting Toolkit

**Status:** Decided — implementation approved on 2026-12-07. See the [implementation plan](2026-12-07-lighting-toolkit-implementation.md) and [placement guide](../../lighting-toolkit.md).

## Summary

Build reusable lighting components for Godot 4.4 Compatibility. Outdoors receive broad daytime ambient light. An editor-only `IndoorMask` tile layer marks sheltered areas, where dimmer ambient light lets torches, fireplaces, and magic stand out.

Rooms remain readable. Both players receive lighting at their position. Existing maps and object scenes will remain for you to decorate.

## Components and behavior

- **`PropertyLight`**: a `Node2D` component containing `PointLight2D`, attachable beneath existing objects, characters, and projectiles. Expose enabled state, color, energy, texture, size, light height, and optional flicker. Provide torch, fireplace, faint character, magic, and decorative sunbeam presets.
- **`IndoorMask`**: a dedicated `TileMapLayer` with a supplied marker tile. Painted cells mean shelter; empty cells mean outdoor exposure. Markers appear in the editor and disappear during play. They have no collision or navigation behavior.
- **`LightingEnvironment`**: one component under the map root, with an explicit reference to `IndoorMask`, configurable indoor/outdoor ambient colors, and automatic shadow generation. Lighting operates independently of room activation.

## Implementation

1. **Validate regional ambient lighting first.** Use `CanvasModulate` for outdoor ambient light and cached mask textures to adjust ambient light inside painted cells. Native additive/subtractive lights apply the difference between indoor and outdoor colors. Verify this composition in Compatibility before building the remaining toolkit.
2. **Build the mask authoring workflow.** Generate masks in nonoverlapping chunks, rebuilding affected chunks after painting or erasing. Soften shelter edges slightly and sample neighboring cells to prevent chunk seams. Apply the result spatially to tiles, props, and moving characters without replacing their materials.
3. **Implement `PropertyLight`.** Use native shadowed lighting and shared generic light textures. Flicker varies smoothly around the configured energy, uses independent phases, and respects pause. Show static previews in the editor.
4. **Generate blockers from solid world collisions.** Include tile polygons, solid props, doors, and movable puzzle boxes. Exclude `Character` instances, interaction/attack areas, and camera borders. Use body type and project constants rather than excluding the PLAYER layer, since props also use it.
5. **Keep blockers synchronized.** Follow movement, transforms, shape changes, spawning, removal, and collision enablement—including the process-mode changes used by doors and puzzle blocks. Cache geometry; avoid rebuilding the map every frame. Provide `refreshBlockers()` for explicit refreshes.
6. **Package and document.** Supply component scenes, presets, marker resources, and editor placement instructions. Generated masks and occluders remain temporary. Record the approved design and plan when implementation begins on `feature/lighting-toolkit`; commit generated script `.uid` files.

## Verification

- Confirm readable indoor and outdoor areas simultaneously, including a character crossing their boundary and an unaffected HUD.
- Check torches and projectiles across shelter boundaries, overlapping lights, mask chunk corners, painting, erasing, and transformed layers.
- Check wall tiles, both door orientations, moving/toggled puzzle boxes, multiple collision shapes, and spawned/removed props.
- Confirm excluded bodies produce no blockers and pausing preserves obstacle shadows.
- Inspect actual rendering at 640×360 and integer scaling; check flicker, shadow movement, color clipping, and crowded-light behavior.
- Run headless import and the existing dungeon smoke test, checking for new `SCRIPT ERROR` output. Remove temporary behavior-test scenes afterward.

## Defaults and limits

- Start with warm-neutral daylight, cooler readable interiors, faint character lights, and restrained fire flicker; all remain adjustable.
- Daylight is simplified ambient illumination. Sunbeams are optional decoration; physical sun shadows and bounced-light simulation are outside this version.
- Keep native light/material compatibility for later normal maps. Configurable ambient colors allow future evening/night variants, without adding time or sleeping mechanics now.
