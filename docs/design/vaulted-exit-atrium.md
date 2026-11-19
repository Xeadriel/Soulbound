# Vaulted Exit Atrium — arena concept

**Status:** Draft. Proposed environment and layout only; not implemented in Godot.

The final roofed chamber before the hunters leave the goblin jungle dungeon. Daylight and jungle are visible beyond the far exit arch. A substantial cracked stone vault remains over the combat floor, giving the falling boulders a visible architectural source. Roots and restrained goblin-carved masonry connect this room to the dungeon; it is an exit atrium rather than a throne or chief's hall.

![Revised Draft arena: three stakes, four pillars and a greener grass-and-tile floor](../images/vaulted-exit-atrium-concept-v2.png)

**Revision 2:** retain the top daylight exit and bottom entrance, increase the layout to three stakes and four pillars, and make the floor greener with flush grass patches replacing roughly one-third of the tiles. [Previous sketch](../images/vaulted-exit-atrium-concept.png).

The illustration is a concept reference, not a tile map or collision asset. The dimensions and coordinates below are authoritative; illustrated linework is approximate. [Boss fight rules](bosses.md#fight) remain unchanged.

## Proposed layout

Coordinates use the floor centre as `(0, 0)`, with positive x to the right and positive y down.

| Element | Placement / size | Purpose |
|---|---|---|
| Fighting floor | 920 × 402 px; x from −460 to 460, y from −201 to 201 | Retain the prototype's tuned combat footprint and straight boundaries |
| Entrance gate | South wall, centre x = 0; approximately 160 px wide | Admit both hunters; close when both enter |
| Exit gate and arch | North wall, centre x = 0; approximately 160 px wide | Show daylight and the destination beyond the closed gate |
| Severed Totem | (0, 0) | Clear central silhouette over a faint worn architectural ring |
| Stake 1 | (−380, 60) | Original left-side impaling point, accessible via the west-side lane |
| Stake 2 | (380, −60) | Right-side alternative, accessible via the east-side lane |
| Stake 3 | (−150, 150) | Lower-left alternative with a direct central approach, away from the entrance axis |
| Pillar A | (−280, −70); 48 × 48 px solid footprint | Limited projectile cover and an upper-left ricochet surface |
| Pillar B | (280, 70); 48 × 48 px solid footprint | Limited projectile cover and a lower-right ricochet surface |
| Pillar C | (280, −70); 48 × 48 px solid footprint | Matching upper-right cover and ricochet surface |
| Pillar D | (−280, 70); 48 × 48 px solid footprint | Matching lower-left cover and ricochet surface |

Entry at the bottom and exit at the top are drawing conventions. Connection to the existing dungeon map is a separate design/integration task; this does not relocate its current exit or lever.

## Relationship to the fight

- **Chorus:** four edge pillars offer projectile cover and encourage partners to reposition.
- **Spin:** a broad, quiet central floor keeps the sweeping lanes and counterattack opportunities legible.
- **Stomp and boulders:** cracked vault ribs, damaged capitals and loose overhead masonry explain the rocks. Keep floor textures subdued so landing shadows remain clear.
- **Shockwave:** the floor is continuous and flat. Pillars block projectiles, not the shockwave; there are no raised safe platforms.
- **Roaming head:** simple boundary walls keep reflections readable, while the four pillars create additional deliberate bounce and speed-burst opportunities.
- **Dragging and protection:** the primary illustrated route runs directly from the centre toward Stake 3 below-left, with room for the partner to intercept fire. Side stakes give alternative destinations through the gaps between each pillar pair and the outer lanes.
- **Grounded stun and reattachment:** no central structures obscure the lying stack, incoming heads or standing-up sequence.

There are no new hazards, enemy waves, pits, water crossings or arena puzzles. Masonry decoration, roots and loose rubble stay outside movement lanes. The floor itself is moss-green paving interspersed with irregular patches of low grass and earth where tiles are missing. Grass replaces roughly one-third of the paving and is flush with surviving tiles: no pits, raised islands, movement penalty or new collision is proposed. Keep central paving strips and gate approaches legible. Do not draw decorative rubble as if it offers solid cover.

## Space and readability checks

- Each pillar leaves **107 px** behind it to the nearest north/south wall and **156 px** to the nearest side wall.
- The pillars stand outside the central Stomp envelope: the nearest footprint edge is 256 px horizontally from the centre, beyond the 96 px landing range plus the 44 px landing-damage radius.
- The centre-to-Stake-3 line avoids all four pillar footprints. Side stakes can be approached through the gaps between pillar pairs and the outside lanes. The sketch also shows a route from Stake 3 around the south/west of Pillar D to Stake 1. The old curved route immediately below Pillar A would run through the new Pillar D and is superseded.
- Each left/right pillar pair leaves **92 px** between their solid footprints across the central horizontal lane. This is a narrower passage than the previous two-pillar draft and needs actual carrying/co-op collision tests before integration.
- The two 160 px gates and the pillar bypasses accommodate the hunters without forcing a single tight central choke point.
- Muted green stone, low grass patches, restrained olive moss and dark perimeter roots leave stronger contrast for hunters, the boss, the stake and attack effects.
- The ceiling section inset shows the roof that is cut away only in the overhead drawing. Daylight comes through the exit, not an open combat ceiling.

These are geometric concept checks, not collision tests or co-op playtesting. Implementing pillars later requires navigation obstacles and checks for rolling reflections, boulder placement, return-head paths and the actual camera framing.

## Undecided and unchanged

The boss formation/intro, exit-unlocking sequence, rewards and dungeon-map connection remain open. This sketch proposes no kill-versus-entrap reward difference. The existing `ChiefRoom` node name and prototype are unchanged. Three usable stake locations will require later gameplay integration; the current boss controller still references one stake, and this sketch changes documentation only.

## Image provenance

Created with the built-in ImageGen tool. This is project documentation under `docs/`, which Godot excludes through `.gdignore`; it is not a gameplay sprite sheet.

<details>
<summary>Generation prompt</summary>

```text
Use case: stylized-concept.
Asset type: one annotated game environment concept sheet, landscape 3:2 composition, containing a dominant top-down arena sketch and a smaller architectural ceiling-section inset. For the local co-op top-down 2D action adventure Soulbound. This is a DRAFT arena design, not an implemented game screenshot.
Main concept: THE VAULTED EXIT ATRIUM, the final roofed chamber before leaving a goblin jungle dungeon. An ancient stone vestibule with a substantial cracked vaulted roof, restrained roots entering wall joints, muted grey-green paving, olive moss at perimeter only. Bright jungle daylight visible beyond the barred far exit. No throne, no chief's hall, no open-air fighting floor.
Composition: polished hand-drawn level-design sketch on warm off-white paper, fine graphite/ink outlines, restrained watercolor material washes, crisp readable annotations and generous margins. Main plan occupies upper two-thirds. Strict overhead floor-plan geometry; tiny character sprites may use conventional top-down game readability. Main walkable rectangle EXACT aspect ratio 920:402 (2.29:1). Do not make room square. Show straight clearly defined boundaries and a flat continuous floor. Roof is cut away for the plan view only; it still exists over the arena.
Layout coordinates: origin at floor centre, x right and y down. Entrance gate centred in bottom/south wall, 160 units wide. Exit gate centred in top/north wall, 160 units wide, in a large stone arch with daylight and jungle beyond. One small Severed Totem at (0,0): three goblin mask heads stacked with a pale translucent shroud, clearly identifiable but small relative to room. Faint worn architectural ring below it, not a bright magic hazard. One distinct single impaling stake at (-380,60), left side of floor, broad unobstructed approach. EXACTLY TWO freestanding SOLID PILLARS, square collision footprints 48x48 units: Pillar A at (-280,-70), Pillar B at (280,70). Thus one upper-left and one lower-right; neither near the boss or centred on routes. The pillars are modest stone columns, not huge rock islands. Leave 107 units of floor between each pillar and its nearby top/bottom wall and 156 to the side wall. Two SMALL hunter figures for scale (sword and mage) below centre and left of centre, each roughly 40 units wide. No other enemies or freestanding obstacles.
Annotations, concise and readable: title "VAULTED EXIT ATRIUM"; subtitle "DRAFT CONCEPT - NOT IMPLEMENTED". Label "Entrance gate", "Daylight / exit gate", "Severed Totem", "Stake", "Pillar A", "Pillar B". Dimension the main floor "920 x 402 px"; label entry "160 px". A thin muted-blue dashed arrow from centre toward the stake passes BELOW the left pillar and shows the open dragging route; label "Drag route". One or two restrained muted-rust angled arrows illustrate possible ricochets near the right pillar / side wall; label "Ricochet example". These are design annotations, not glowing game attack effects. Avoid busy route spaghetti. Legend note "Pillars block projectiles, not shockwaves". A small line notes "Map connection and exit unlock remain undecided".
Ceiling inset in bottom-right, labelled "CEILING SECTION - ROOF REMAINS OVER ARENA": side cutaway with substantial stone vault, cracked ribs, damaged pillar capitals and a few loose masonry pieces overhead, flat floor below, daylight outside the far exit arch. It clearly explains the falling boulders; no collapsing entire roof, no pit, no elevated combat platform. Keep this inset distinct from the main overhead plan.
Materials and lighting: low-contrast grey-green floor, dark roots and rubble limited to OUTSIDE movement lanes, subtle goblin-carved motifs on perimeter masonry, cool soft daylight beyond north exit. Floor remains plain enough for red fireballs and boulder shadows to read. Preserve clear central stomp area and all floor corridors. No decorative floor rocks pretending to be solid cover. No extra gameplay hazards, water, spikes, braziers or treasure chests. No claim that this is existing gameplay.
```

### Layout refinement prompt

```text
Refine the just-generated Vaulted Exit Atrium concept sheet. Preserve the hand-drawn ink/watercolor style, colours, labels, single stake, three-head Totem, two hunters, exactly two pillars, daylight exit and the substantial roof ceiling-section inset. Keep it a DRAFT, not implemented.
Correct ONLY the main overhead plan's geometry and its layout on the page: currently its floor is too vertically compressed, and the lower-right pillar sits too close to the south wall. Draw the WALKABLE FLOOR as an honest overhead 920 by 402 rectangle, width-to-depth 2.29:1 (not 3:1 or wider). If needed enlarge page height and move the legend/inset down to fit. Wall elevations must not compress the floor. Keep no new objects. For a floor rectangle W=920 and H=402: Pillar A centre is 180 units from the west edge and 131 from the north edge; Pillar B centre is 740 from west and 271 from north. Both are small 48x48 square solid footprints, leaving 107 of clear FLOOR behind them to the nearby north/south wall, and 156 to the nearby west/east wall. Draw the modest column shafts upwards from these footprints without adding extra collision blocks. Keep the floor centre boss at (460,201), stake at (80,261), entrance (460,402), exit (460,0). These are floor-relative coordinates, not image pixels. Keep the left pillar OUTSIDE the central stomp circle, retain the unobstructed dragging route under it, and move lower-right pillar sufficiently inward/upward to show its 107-unit rear walking lane. Gates remain 160 wide and central. Keep all decorations at the room perimeter. Clearly dimension the plan "920 x 402 px". Keep the lower ceiling inset and explanatory legend legible and intact.
```

### Legend correction prompt

```text
Make ONLY two text corrections in the lower-left LEGEND / NOTES of this concept sheet. Use the same centre-origin coordinates as the stakeholder's approved layout and other labels:
Replace the entire Pillar A legend line with exactly: "Pillar A: 48 x 48 px at (-280, -70)"
Replace the entire Pillar B legend line with exactly: "Pillar B: 48 x 48 px at (280, 70)"
Do not use the floor-relative values (180,131) or (740,271). All other illustration, object positions, colours, labels, dimensions, ceiling inset, title and notes must remain unchanged. This is strictly a legend-text correction.
```

</details>

<details>
<summary>Revision 2 image-edit prompt (built-in ImageGen)</summary>

```text
Edit the referenced Vaulted Exit Atrium game-arena concept sheet. Preserve its hand-inked watercolor style, paper, overall composition, 920 x 402 room, upper DAYLIGHT EXIT ARCH AND GATE, lower ENTRANCE GATE, central three-headed Severed Totem, two hunters, substantial cracked vaulted roof and ceiling section. The top exit and bottom entrance are especially liked and must remain unchanged.
Make exactly these three design revisions:
1) THREE TOTAL IMPALING STAKES, not one: keep the existing stake at centre-origin (-380,60) on the left, add an equally recognizable stake at (380,-60) on the right, and a third at (-150,150), below-left of centre but well to the left of the entrance lane. All three stakes should have the same distinct pointed silhouette and modest size. Label them "Stake 1", "Stake 2", "Stake 3" with unobtrusive callouts. These are the only stakes on the main floor.
2) FOUR TOTAL FREESTANDING SOLID PILLARS, not two: keep Pillar A upper-left (-280,-70) and Pillar B lower-right (280,70), add matching Pillar C upper-right (280,-70) and Pillar D lower-left (-280,70). Small 48 x 48 collision footprints; preserve an open centre and clear central entrance/exit axis. EXACTLY four columns on the MAIN OVERHEAD PLAN. Do not confuse wall pilasters or the separate section inset with floor columns. Label A B C D accurately.
3) A visibly GREENER FLOOR: muted moss-green paving rather than predominantly grey, with approximately one-third of the tiles missing in irregular organic PATCHES OF LOW GRASS AND EARTH at the same walking level. Broad soft green grass patches interrupt the stone grid, particularly between perimeter and centre and near the sides. Keep surviving paving strips legible through the centre and from the entrance toward the exit. Missing tiles are FLUSH grass, NOT pits, craters or raised islands. Grass must remain short and low contrast so projectiles and landing shadows remain readable. No new rocks, shrubs, trees or solid floor clutter. Retain the roof: no open-air conversion. Add matching small grass patches on the FLOOR in the ceiling section inset; leave its stone vault intact.
Revise blue "Drag route" annotation to use a broad route from boss to Stake 3 below-left, avoiding all pillars and avoiding the bottom gate lane. A short secondary route can pass between the left pillar pair toward Stake 1, but do not draw it through a column. Keep one restrained ricochet example at the right wall.
Update lower-left legend succinctly to list "3 stakes / 4 pillars"; "Grass replaces missing tiles - flat, walkable"; "Pillars block projectiles, not shockwaves". Remove obsolete single-stake or two-pillar notes. Keep DRAFT status, dimension labels, ceiling explanation and note that map connection/exit unlocking are undecided. Coordinates always use room centre (0,0), x right, y down. Do not invent new mechanics; this is a revised Draft environment sketch, not implemented gameplay.
```

</details>

