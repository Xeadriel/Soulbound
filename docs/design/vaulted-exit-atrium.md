# Vaulted Exit Atrium — arena concept

**Status:** Draft. Proposed environment and layout only; not implemented in Godot.

**Approved visual reference:** revision 5 below preserves the selected revision-4 layout and corrects the entrance/exit orientation. Keep it as documentation only for now; do not implement the room in Godot until separately requested. The room connection and exit-unlock rule below are Decided; exact geometry, collision and implementation details remain Draft.

The final roofed chamber before the hunters leave the goblin jungle dungeon. The north/top gate is the entrance from the giant door in the Main Hallway corridor. The south/bottom gate leads outside, with daylight and jungle beyond it. A substantial cracked stone vault explains the falling boulders, while grass replaces missing paving tiles across the room.

![Revision 5: approved pillar-stake arena with north entrance and south outside exit](../images/vaulted-exit-atrium-concept-v5.png)

**Revision 5 (orientation correction):** keep the approved three separate pillar stakes, fallen column, pedestal and green floor. The top gate is now correctly labelled as the entrance from the Main Hallway; the bottom gate is the outside exit, unlocked on boss defeat. [Approved visual layout, revision 4](../images/vaulted-exit-atrium-concept-v4.png) · [Revision 3](../images/vaulted-exit-atrium-concept-v3.png) · [Revision 2](../images/vaulted-exit-atrium-concept-v2.png) · [Original sketch](../images/vaulted-exit-atrium-concept.png).

The illustration is a concept reference, not a tile map or collision asset. Coordinates below are authoritative; drawn linework and apparent height are approximate. The pillar stakes are proposed goblin-installed fittings, not a new story decision. Existing [boss fight rules](bosses.md#fight) and scenes are unchanged.

## Proposed layout

Coordinates use the floor centre as `(0, 0)`, with positive x right and positive y down.

| Element | Placement / size | Purpose |
|---|---|---|
| Fighting floor | 920 × 402 px; x from −460 to 460, y from −201 to 201 | Retain the prototype's tuned combat footprint and straight boundaries |
| Entrance gate | North wall, centre x = 0; approximately 160 px wide | Connect to the giant door in the Main Hallway corridor to the north |
| Outside exit gate | South wall, centre x = 0; approximately 160 px wide | Lead outside; unlock when the boss is defeated |
| Totem and low pedestal | (0, 0); octagonal top about 160 px across, height about 12 px; shallow apron about 240 px across | Give the boss a clear central base without creating an inaccessible altar or safe high ground |
| Stake 1 | Lower east face of column A, near (−256, −70); point projects toward (−220, −70) | Upper-left impaling destination approached from the arena centre |
| Stake 2 | Lower west face of column C, near (256, −70); point projects toward (220, −70) | Upper-right impaling destination approached from the arena centre |
| Stake 3 | Lower east face of column D, near (−256, 70); point projects toward (−220, 70) | Lower-left impaling destination approached from the arena centre |
| Standing column A | (−280, −70); 48 × 48 px solid footprint | Upper-left roof support and cover |
| Standing column C | (280, −70); 48 × 48 px solid footprint | Upper-right roof support and cover |
| Standing column D | (−280, 70); 48 × 48 px solid footprint | Lower-left roof support and cover |
| Fallen column B | Broken base near (280, 70); shaft lies toward (380, −40), approximately 150 px long and 40 px thick | One coherent collapsed column, providing an angled solid surface near the right edge |

The three standing columns have visible slender shafts, bases and capitals, approximately 3.5 times their width in apparent architectural height. The roof is cut away only in the overhead drawing; the section inset shows its remaining support structure. Do not add a fourth standing column in addition to the fallen one.

Each standing column has exactly one horizontal point on its lower, centre-facing side, attached with a visible iron collar, bracket or binding. Place the point roughly at hunter waist height, about 24–32 px above the floor in the concept scale. The fittings look deliberately installed by the goblins, and hunters can approach them from the central arena without squeezing behind columns. These are three separate impaling objectives, not a shared rack or passive player-damage traps. Column B has no stake. Remove every old wall-rack and freestanding floor-stake location.

**Connection and exit rule (Decided):** this is the next room south of the giant door in the Main Hallway corridor. Enter through the north/top gate and leave through the south/bottom gate to the outside. The outside gate unlocks when all three Totem heads have been killed or impaled, completing the fight, regardless of the kill/entrap mixture. No exit lever is required. Map integration remains deferred; the built map and its legacy lever are unchanged.

## Relationship to the fight

- **Chorus:** three upright supports and one fallen shaft provide deliberate projectile cover. Tall art must not hide the boss or its own mounted stake; future gameplay art may need occlusion handling.
- **Spin:** the centre and north–south approach remain open. Low, quiet grass and muted green paving keep projectiles readable.
- **Stomp and boulders:** the cracked vault and broken column visually explain falling masonry. The 96 px landing-centre range fits within the pedestal's 120 px apron radius.
- **Shockwave:** the shallow pedestal/apron is walkable floor, not a protected high platform. Neither columns, grass nor the pedestal stop the ring.
- **Roaming head:** straight walls and upright columns retain readable reflections; the fallen shaft adds an angled surface. Its future collider should follow the shaft rather than remain a square standing-column footprint.
- **Dragging:** three routes branch from the pedestal apron to the centre-facing points on A, C and D. Each is a distinct destination, letting players choose according to projectile pressure and partner position. Keep all approach endpoints on the arena side of the column footprint.
- **Grounded stun and reattachment:** the 46 px fall segment plus its 27 px damage radius fits within the pedestal top's approximate 80 px radius. A shallow bevel lets detached heads visibly roll onto the surrounding floor without a cliff. No central railings or walls obstruct returning heads.

The pedestal is a visual height treatment and proposed walkable terrain, not a new obstacle or jump requirement. There are no new hazards, pits, raised safe islands, enemy waves or arena puzzles. Grass replaces roughly one-third of the tiles at the same walking level, with no movement penalty or extra collision. Preserve clear paving around gates and the central apron.

## Space and readability checks

- Standing footprints retain 107 px to the nearest north/south wall and 156 px to the nearest side wall. Removing the shared rack restores the west-side lane.
- The left column pair leaves 92 px across the central horizontal gap. Each mounted point projects approximately 36 px toward the room, so its interaction endpoint is in front of its supporting column, not behind it. The three centre-to-point routes terminate before the supporting column footprint; actual carrying/co-op and fixture-collision tests are still required before integration.
- The fallen shaft remains outside the central 140 px Stomp envelope. With a 20 px half-width around its indicated endpoint, it leaves approximately 60 px toward the east wall; routes around its ends need collision and navigation checks, rather than assuming the previous square-column clearance.
- Keep the fallen shaft as one coherent body with a broken base, not scattered rubble that obscures collision boundaries.
- Keep column silhouettes and labels clear of the Totem and each of the three stake points. The inset communicates full height without putting opaque roof geometry over the playfield.
- Keep greens subdued enough for fireballs and boulder shadows to stand out.

These are geometric and visual concept checks, not Godot collision tests or co-op playtesting. Integration later must verify return-head navigation, reflections from the fallen column, player/carrying paths, boulder placement, pedestal transitions and camera/column occlusion.

## Undecided and unchanged

Boss formation/intro, rewards, the north entrance-gate behavior after victory and the exact outside scene/transition remain open. The room connection and the south exit gate unlocking on boss defeat are Decided. The pillar-mounted fittings remain Draft, but they must be three independently usable impaling locations rather than one shared rack interaction. Supporting multiple stake references is a future integration task; the current boss controller references one stake. Existing `ChiefRoom` nodes, the prototype and boss mechanics are unchanged.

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
<summary>Revision 5 orientation and exit-rule correction prompt (built-in ImageGen)</summary>

```text
Correct the approved Vaulted Exit Atrium concept sheet to reflect DECIDED room orientation and exit behavior. Preserve the room geometry, title/Draft label, four column locations (three standing and one fallen), three separate pillar-mounted stakes, central pedestal/Totem, grass patches, hunters, arrows, dimensions and ink/watercolor style. Do NOT mirror or rotate the room or move any pillars/stakes.
1. TOP / NORTH GATE IS THE ENTRANCE FROM THE DUNGEON: replace the top label "Daylight / exit gate" with "Entrance from Main Hallway". The room is directly SOUTH of the giant door in the Main Hallway corridor. Keep the beautiful existing upper stone arch and gate exactly where they are, but replace jungle/outdoor scenery behind that TOP arch with a dim stone dungeon corridor continuing north. It must not show the outside jungle at the entrance. Subtle interior light is fine.
2. BOTTOM / SOUTH GATE IS THE OUTSIDE EXIT: replace bottom label "Entrance gate" with "Outside exit". Keep the existing lower gate and 160 px dimension at the same position. Show a restrained hint of daylight and green outdoor vegetation just beyond the BOTTOM opening, not all over the floor. Preserve the room's roofed interior.
3. REMOVE the obsolete bottom-left note "Map connection and exit unlock remain undecided." Replace it with these readable lines:
"North entrance: Main Hallway's giant door"
"South exit: outside"
"Exit unlocks when the boss is defeated"
Do not say that these facts are undecided. Do not add a lever or switch requirement.
4. The ceiling inset can still show daylight beyond its distant arch: label its viewing direction "CEILING SECTION - LOOKING SOUTH TO OUTSIDE EXIT", while retaining the statement that the roof remains over the arena. This makes its daylight correspond to the bottom outside exit of the plan. Do not remove the vault or other ceiling/falling-rock explanations.
All other labels and visual elements stay unchanged. This is a documentation-only correction, not implemented Godot gameplay.
```

</details>

<details>
<summary>Revision 4 image-edit prompt (built-in ImageGen)</summary>

```text
Make a precise revision to this Vaulted Exit Atrium concept sheet. Preserve the illustration style and every architectural feature: the upper daylight exit arch/gate, lower entrance gate, three tall standing columns A (upper-left), C (upper-right), D (lower-left), one fallen column B at lower-right, low central Totem pedestal and three-head Totem, grass patches/missing tiles, hunters, dimensions and roofed ceiling section. Do not move columns or change their height.
CRITICAL CHANGE: remove the entire LEFT WALL RACK and all three spikes on it. Restore plain masonry/roots at its old position. There must be NO grouped wall rack, NO wall stakes, and NO freestanding floor stakes.
Instead put EXACTLY ONE clearly visible impaling stake on EACH of the THREE STANDING COLUMNS, making THREE SEPARATE destinations around the arena:
- Stake 1: low on the EAST / arena-centre-facing side of standing Pillar A (upper-left), projecting horizontally toward the arena.
- Stake 2: low on the WEST / arena-centre-facing side of standing Pillar C (upper-right), projecting horizontally toward the arena.
- Stake 3: low on the EAST / arena-centre-facing side of standing Pillar D (lower-left), projecting horizontally toward the arena.
Each is a single stout pointed metal/wood spike, same design as the former rack's points, attached with a VISIBLE small iron collar, bracket or binding around the lower shaft just above the column base, at roughly waist height relative to the hunter figures. Make them legible at this sheet's scale, not tiny decorative studs. Three stakes on three different columns, not three stakes on one column. These are impaling interaction fixtures, not generic spike traps.
The FALLEN PILLAR B has NO stake. Do not add stakes to the pedestal, walls, gate or floor.
LABELS: Give each mounted point its own clean small callout "Stake 1", "Stake 2", "Stake 3" with arrow touching the POINT on its respective column, clearly distinguish these from the pillar-name labels. Remove the old "Impaling rack - 3 stakes" callout and obsolete rack legend. Replace legend line with "3 separate stakes - one per standing column". Keep the rest of the useful legend, draft title, gate labels and ceiling explanation.
ROUTES: Remove the old blue route to the wall. Draw three very restrained thin dashed blue arrows branching from near the central pedestal's outer apron to the accessible centre-facing side of each mounted point. These must clearly show three DIFFERENT destinations. Do not cross or route behind column footprints. Leave the north-south gate corridor clear. Label the branch origin once "Choice of impaling routes", avoiding annotation clutter. Keep the existing right-side ricochet example if it remains readable.
Update the ceiling section inset only if a mounted point is visible on an existing support; do not add columns, do not remove the vaulted roof, do not make the inset look like a wall rack. The change is limited to distributing the three stakes onto the three tall standing columns and updating labels/routes. All previous environmental design remains intact.
```

</details>

<details>
<summary>Revision 3 image-edit prompt (built-in ImageGen)</summary>

```text
Edit this Vaulted Exit Atrium concept sheet while preserving its ink/watercolor style, greener mossy grass-and-missing-tile floor, rectangle footprint, upper daylight exit arch and gate, lower entrance gate, two hunter figures, roofed ceiling inset and DRAFT status. Keep the approved top and bottom gates unchanged.
Revise these environmental details:
COLUMNS: The previous columns read like short blocks. Make the THREE upright columns substantially TALLER, with visible slender shafts, bases and capitals, roughly 3.5 times their 48-unit width in apparent architectural height. They should read as roof-support columns, not squat plinths. Keep upright Pillar A upper-left, Pillar C upper-right, Pillar D lower-left at their prior floor locations. Do not move them into the central combat area.
FALLEN COLUMN: Convert Pillar B, the lower-right column, into ONE collapsed column LYING ON THE FLOOR, with a broken base stump and its long shaft, column drums and capital resting diagonally toward the upper-right. The shaft lies from floor coordinate (280,70) toward (380,-40), about 150 units long and 40 units thick. It must be clearly horizontally grounded, not another upright column. Exactly THREE standing columns plus ONE fallen column in the main plan, FOUR column locations total. Keep the fallen shaft near the right edge, away from the central boss and north-south entrance/exit lane, with a bypass around its ends. One coherent fallen column, not a rubble field.
LOGICAL STAKES: REMOVE all three existing scattered spike/stake placements, including the isolated lower-left and right-side stakes. Instead build a single DELIBERATE GOBLIN TROPHY / IMPALING RACK AGAINST THE WEST/LEFT WALL. Three identical upright pointed stakes, evenly spaced along one continuous narrow stone-and-timber wall-side mounting, as an architectural warning/trophy fixture. Their shared base and regular spacing must make their purpose and placement feel intentional. Floor-centre coordinates for the three stake tips: (-420,-52), (-420,0), (-420,52). Shared mounting flush against west wall, not a large room-blocking platform. Hunters approach it from the room-facing east side via the gap between the two left columns. Keep enough floor in front to drag heads to it. Label "Impaling rack - 3 stakes", not random spikes. Do not add skulls, impaled bodies, gore or extra floor traps.
TOTEM PEDESTAL: Add a clear low, worn octagonal stone pedestal under the central three-head Totem, replacing its plain floor ring. Top platform about 160 units across, only about 12 units high, with a broad shallow bevel/apron blending back to floor level (overall apron about 240 across). Show a visible low step/beveled lip so it reads as a real pedestal, but no towering altar, pit, walls, railings or inaccessible island. Totem stands on top at exact centre. The pedestal is broad enough for the existing jump and fall animations, and the detached heads can roll off its shallow apron. The pedestal is NOT a shockwave-safe raised platform. The surrounding main central lane remains clear.
ANNOTATIONS: Retain the upper and lower gate labels, dimensions, main Totem label and roof inset. Label the three tall upright columns A/C/D, lower-right fallen column B, the deliberate west-wall impaling rack, and "Low Totem pedestal". Replace the old drag-route arrows with ONE short blue dashed route from the central apron leftward through the gap between A and D to the room-facing side of the impaling rack; do not pass through any columns. Keep a restrained ricochet example near the right perimeter. Update the legend to "3 standing columns + 1 fallen", "3 stakes on one wall-mounted rack", "Low walkable pedestal", and keep grass, flat-floor and shockwave notes. Remove obsolete random stake labels and old 3 scattered stakes legend.
CEILING INSET: Preserve the substantial cracked vaulted roof explaining falling rocks. Make its visible supporting shafts taller/slender, include the small central pedestal on the floor, and retain grass patches. No roof removal or outdoor conversion.
All coordinates are room-centre origin x right/y down. This remains an illustrative Draft, not implemented gameplay. Do not modify the overall colour palette or add other obstacles.
```

The selected output interprets the shared rack as horizontal, room-facing impaling points rather than upright posts. The current layout above records that choice; earlier prompts describe the design history.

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

