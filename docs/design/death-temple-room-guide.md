# Death temple — room design guide

**Status:** Built layout; architecture and furnishing remain Draft for playtesting. This is the individually authored replacement for the rejected repeated-row map.

The route is linear, but the building is not a stack of repeated rows. Six architectural sections use compression, turns, long axes and larger reveals. Each room has an explicit footprint, position, fixture layout and purpose in [DeathTemplePlan.json](../../Resources/World/DeathTemplePlan.json). Local routes around a pier or basin rejoin inside the same room.

![Built temple overview](../images/death-temple-redesign-overview.png)

## Room sequence

Numbers run from the fixed exit toward the deepest spawn. Players escape in descending order. Dimensions are bounding boxes in 64-pixel tiles; shaped corners and fixtures reduce the actual floor area.

| # | Room | Section | Footprint | Purpose |
|---|---|---|---|---|
| 1 | Return Sanctuary | Last Light | 9 × 9; octagon | Frame the sole return gate across a compact, clear sanctuary. |
| 2 | Threshold Of Ash | Last Light | 12 × 7; rect | Compress the route before the final sanctuary reveal. |
| 3 | Awakening Chapel | Last Light | 7 × 7; apse | Keep the first spawn intimate, safe and easy to read. |
| 4 | Veiled Elbow | Last Light | 13 × 13; elbowNW | Turn the sightline before revealing a long nave. |
| 5 | Procession Of The Lost | Last Light | 9 × 25; apse | Frame a sustained axis with three pairs of supports. |
| 6 | First Crossing | Last Light | 20 × 20; octagon | Expand into the first major octagonal landmark. |
| 7 | Witness Apse | Veil Procession | 12 × 11; apse | Use a shallow apse and low altar for a quiet transition. |
| 8 | Curtain Vestibule | Veil Procession | 7 × 7; octagon | Compress between large architectural volumes. |
| 9 | Western Colonnade | Veil Procession | 23 × 11; rect | Provide a wide center aisle through two colonnades. |
| 10 | Divided Choir | Veil Procession | 17 × 19; apse | Split around a central screen into two substantial aisles. |
| 11 | Mourner Chapel | Veil Procession | 10 × 13; apse | Offset a low shrine to retain room for partner rescue. |
| 12 | Turned Gallery | Veil Procession | 15 × 7; rect | Use an offset screen to turn the view. |
| 13 | Hall Of Veils | Hall of Veils | 25 × 21; octagon | Create a generous central clearing between separate support islands. |
| 14 | Bent Ambulatory | Hall of Veils | 11 × 17; elbowNW | Make a turn using an asymmetric ambulatory. |
| 15 | Kneeling Sanctum | Hall of Veils | 11 × 11; octagon | Balance monumental halls with an intimate octagonal chapel. |
| 16 | Blind Procession | Hall of Veils | 7 × 27; rect | Stretch the view toward a distant doorway in a slender hall. |
| 17 | Transept Of Silence | Hall of Veils | 27 × 27; cross | Establish a true cruciform landmark with open central axes. |
| 18 | Ritual Vestibule | Hall of Veils | 9 × 9; octagon | Release pressure and change direction above the transept. |
| 19 | Quiet Bridge | Still Waters | 13 × 7; rect | Frame the basin chamber through a broad transverse threshold. |
| 20 | Hall Of Still Waters | Still Waters | 25 × 25; octagon | Keep an inaccessible ritual basin inside a wide, continuous dry route. |
| 21 | Tapered Witness Hall | Still Waters | 17 × 15; taper | Focus the approach with tapered walls. |
| 22 | Prism Chapel | Still Waters | 11 × 9; octagon | Use a small clipped chapel as a pause. |
| 23 | Broken Column Hall | Still Waters | 21 × 17; apse | Mix upright piers and a fallen shaft for an asymmetric arrangement. |
| 24 | Pilgrim Rise | Still Waters | 9 × 21; rect | Lead upward through staggered edge fixtures. |
| 25 | Reception Of Echoes | Echoes and Judgment | 17 × 13; apse | Interrupt the first rotunda sightline with an off-axis support. |
| 26 | Echo Rotunda | Echoes and Judgment | 25 × 25; octagon | Organize a large octagon around a ceremonial empty center. |
| 27 | Reliquary Pause | Echoes and Judgment | 9 × 7; apse | Provide a short, quiet reliquary after the rotunda. |
| 28 | Bent Choir Gallery | Echoes and Judgment | 21 × 9; elbowNW | Hide the southern doorway until the gallery turns. |
| 29 | Four Wardens | Echoes and Judgment | 17 × 17; octagon | Make four corner supports unequal without cluttering the center. |
| 30 | Long Blind Nave | Echoes and Judgment | 13 × 31; apse | Use a long nave with paired architectural bays. |
| 31 | Folded Threshold | Deep Sanctums | 9 × 9; elbowSE | Reveal the deep cross-hall laterally through an offset threshold. |
| 32 | Chalice Cross Hall | Deep Sanctums | 31 × 25; cross | Use a monumental cross-shaped hall rather than another rectangular arena. |
| 33 | Choir Descent | Deep Sanctums | 9 × 19; apse | Compress again into a choir aisle. |
| 34 | Last Oculus | Deep Sanctums | 19 × 19; octagon | Mark the final direction change with an open oculus chamber. |
| 35 | Drowned Threshold | Deep Sanctums | 13 × 9; elbowNW | Approach the innermost sanctuary obliquely. |
| 36 | Inner Temple | Deep Sanctums | 31 × 31; octagon | End the authored depth route with the largest quiet sacred volume. |

## Representative spaces

![Cruciform transept](../images/death-temple-redesign-transept.png)

The transept preserves its central crossing and puts supports in its upper and lower arms. It is a recognizable landmark rather than another rectangular arena.

![Ritual basin chamber](../images/death-temple-redesign-basin.png)

The basin is an inaccessible stone fixture, not a water mechanic. A continuous, generous dry route surrounds it. The Divided Choir instead uses a central screen and twin aisles; the nave has paired edge supports; smaller chapels stay sparse.

## Materials and navigation

- Original wall_sheetx2.png, door.png and stoneDoor.png remain the artwork sources. No Copy sheet or replacement artwork is introduced.
- Muted tints distinguish the six sections. Paving inlays frame processional axes, ceremonial rings, split aisles and the basin rim. These are cosmetic TileSet alternatives, not new movement rules.
- Stone fixtures have solid tops and a front edge rather than stacks of repeated wall-face sprites. The basin has a dark inset and a distinct rim.
- Every required room connection remains in one chain. Angled approaches use explicitly authored orthogonal connector paths.
- Twelve preview starts demonstrate three-room increments; these remain authoring aids, not campaign death rules.

The map remains an environment/depth-preview pass. Enemies, NPC quests, chalice-driven enemy tiers and campaign transitions remain outside this implementation.
