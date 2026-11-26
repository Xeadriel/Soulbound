# Temple of the death god — layout concept

**Status:** Draft architecture and gameplay proposals, except the setting decisions below.

![Death-god temple concept: three starting rooms within an immense sealed temple](../images/death-temple-concept.png)

## Setting decisions

**Status:** Decided

- The death world is an enormous enclosed temple of the death god, relevant throughout the campaign and much larger than the jungle dungeon. Players spawn inside it.
- Only a couple of rooms are accessible at the start. Using the chalice when offered the option in the real world unlocks additional temple rooms step by step. Dying alone does not advance this progression.
- This replaces the former open-wasteland concept. Sparse, empty temple interiors preserve the initial barrenness.
- Avoiding the chalice intentionally misses the gated content. Optional NPC quests and rewards remain as described in [death-world.md](death-world.md).
- This deliverable is a sketch and documentation; no Godot scene changes are part of it.

## Scale and structure

**Status:** Draft

The current jungle map has **18 room nodes directly under `2DObjects/Rooms`**. Use **90–120 temple rooms across a main level, upper galleries and deep sanctums** as a provisional scope target, roughly five to seven times that room count. Several truly vast enclosed halls would make the floor-area difference greater. This is a sketch target, not a finalized room budget or a requirement for that many unique encounters.

Organize the temple around one monumental central nave and six branching wings. Mix a few enormous clear floor plates with medium halls, small chapels, galleries and connecting rooms. Closed monumental gates, upper openings and a consistent architectural language convey a single immense building. All halls are roofed; the sketch removes roofs only to show the interior.

The image is schematic, not a tile plan. Stairs and smaller level insets communicate future depth, not finalized connections. Do not derive room counts, collision sizes, exact doorway geometry or unlock thresholds from individual drawn symbols.

## First visit

**Status:** Draft

Only the three gold rooms in the sketch are traversable:

1. **Awakening:** a small, sparse chamber where both sisters appear inside the temple.
2. **Threshold Hall:** a modest, open encounter space with clear routes for two players. A huge sealed arch reveals the scale of the central nave beyond it.
3. **Quiet Sanctuary:** a small protected chamber proposed for the existing male quest NPC and a return aperture. Talking and accepting an optional real-world quest are separate from escaping.

Keep this initial route short and legible. The huge nave is a future destination, not the first playable arena. Initial rooms need only restrained sacred stonework, perimeter supports and a few empty fixtures; detailed furnishing can wait.

Keep a short return route near the arrival section as the temple grows. New wings offer optional exploration rather than forcing players through the entire unlocked temple after every death. This is a new recommendation, not a settled death/escape rule.

## Wing ideas

**Status:** Idea (new proposals)

| Wing | Spatial identity | Obstacle and encounter opportunities |
|---|---|---|
| Hall of Veils | One vast vaulted hall and its side galleries | Perimeter columns and optional low plinth groups create broad loops. Shadows spread around cover; keep fabrics decorative so they do not hide attack warnings. |
| Gallery of Echoes | Small linked chambers, niches and gallery loops | Offset fixtures create alternating flank routes and short pauses between pressure areas. Several doorways keep co-op movement fluid. |
| Hall of Still Waters | Broad enclosed ceremonial hall with indoor basins | Clearly bounded basins and dry paving divide optional routes. Keep wide crossings; whether water has any gameplay effect is undecided. |
| Processional Halls | Long enclosed naves connected by transverse passages | Spectre charge lanes with visible preparation and generous side refuges. Offset columns break sight lines without creating unavoidable grab-and-charge traps. |
| Chapels of Names | Many intimate shrine rooms branching from looped galleries | Small optional encounters and exploration spaces. Low plinths create compact flanking paths; no settled quest objectives or rewards yet. |
| Inner Sanctum | An immense distant sacred chamber with layered vestibules | A major late reveal and a contrasting open arena floor. Its contents, narrative role and any boss association remain undecided. |

Wing names describe functions and atmosphere, not new settled lore. Keep monsters soul-like: darkness, shadows, ghosts and spectres.

## Obstacles without losing openness

**Status:** Draft

Treat the dashed marks in the sketch as **possible obstacle placements**, not objects already placed or promises of movable-object mechanics. Each room should support a clear floor version before optional fixtures are added.

- **Large halls:** put larger groups near edges or in separated islands, leaving a broad central path and at least two generous bypasses.
- **Medium rooms:** use two or three offset supports or low plinth groups to produce a loop and a diagonal route.
- **Small chapels:** use one offset fixture or a small edge cluster; maintain room to pass the partner and turn toward attached shadows.
- **Charge encounters:** telegraphs must remain readable across the whole dangerous lane. Give players a reachable refuge or a way to block; do not combine a tight forced doorway with unavoidable immobilization.
- **Shadow encounters:** keep rescue access around both players. Avoid pockets that let three attached shadows occupy inaccessible sides of a victim.
- Fixed columns, low ritual plinths, short partitions and broken stone fixtures are potential obstacle families. Collision, destructibility and movement rules are not decided by the sketch.

## Chalice progression

**Status:** Draft grouping; the chalice trigger itself is Decided

One chalice advancement can open a **cluster of rooms** behind a major seal. It need not open just one individual door. This allows a campaign-sized temple without requiring 90–120 separate chalice opportunities.

The diagram shows conceptual early, intermediate and late access, not an agreed unlock order. Work out the thresholds after the campaign's chalice opportunities are known. Later cross-passages and stairs should reconnect wings to familiar routes and reduce repeated walking.

New proposal: as access expands, the god's power can also complete decorative reliefs, awaken muted lights and restore previously inert ceremonial fixtures. The temple becomes more complete as well as more accessible. The exact changes and difficulty scaling remain Open.

## Production notes

**Status:** Draft

Reuse architectural families across wings: wall bays, doors, supports, floor patterns and shrine fixtures, with changes in room proportions and landmark motifs. Plan the whole temple now, then detail room clusters as the campaign needs them. A room-count target does not require every room to become a combat arena.

The existing standalone combat prototype is an earlier experiment, not an implementation of this temple plan. The first-visit room count, wing names, levels, obstacles, lighting changes, shortcut design and dimensions in this sheet are all proposals.

## Generation record

Generated with the built-in ImageGen tool. Artwork: [death-temple-concept.png](../images/death-temple-concept.png). The image is a design sketch, not game sprites; the project-wide 64 × 64 rule still applies to any future sprite assets.

<details>
<summary>Full generation prompt</summary>

```text
Use case: stylized-concept
Asset type: illustrated game level-design sketch sheet, landscape, high-resolution, readable architectural planning artwork.
Primary request: DEATH WORLD is a humongous ENCLOSED TEMPLE OF THE DEATH GOD for a local two-player top-down Zelda-like adventure. This temple matters for the whole campaign. Players spawn INSIDE it. Only THREE modest connected rooms are available at first; using the chalice option in the LIVING WORLD progressively opens sealed wings and room clusters. Dying alone never unlocks rooms. This is concept art only, not an implemented scene.

Composition: beautiful professional hand-inked architectural game-design sheet on pale gray parchment, clear overhead cutaway floor plan dominates 70 percent of sheet, one interior perspective vignette at upper right, three small obstacle-layout studies at lower right. Calm legible lettering, fine architectural linework, charcoal/violet wash, warm pale gold only for the tiny initial playable cluster, muted violet/red for seals. Roof removed ONLY in overhead diagram so interiors are visible; all rooms are physically enclosed and vaulted. No outdoors, landscape, forest, open field, exposed courtyard, generic world map, floating islands, skeletons or zombies.
Main overhead plan: one colossal contiguous sacred temple with a strong central nave, six huge branching wings with distinctive footprints and interconnecting interior galleries, room clusters, small shrines, enclosed cloisters, corridor loops, sealed cross-passages. Draw many dozens of rooms and layered interiors, approximately 60 spaces on the schematic main level plus a pair of smaller stacked-level diagrams indicating upper galleries and deep sanctums (about 90-120 rooms total is a DRAFT scale target, not a finalized room count). A mixture of several truly enormous indoor halls with HUGE CLEAR FLOOR AREAS and numerous small quiet chapels. Avoid uniform boxes or dense furnished maze. Heavy exterior walls, roof-support pillars near perimeter, thick doorways, visible stairs connect the three levels. Human/two-sister silhouettes tiny to convey immense architecture.

At bottom center INSIDE the main perimeter highlight EXACTLY THREE directly connected small starting rooms in pale gold: "1 AWAKENING" (small empty spawn chamber, two tiny sisters), "2 THRESHOLD HALL" (medium open encounter room), "3 QUIET SANCTUARY" (small NPC alcove + subtle return aperture). These three form a simple accessible loop or short route. ALL other rooms are sealed and gray/violet. The giant central nave is NOT accessible on the first visit. A large closed gate between initial cluster and nave shows how tiny the available area is. No outside temple entrance is used as a spawn.
Six wing callouts, not labeling every room: "HALL OF VEILS" (broad halls with perimeter pillars, shadows), "GALLERY OF ECHOES" (small linked chambers with relief niches), "HALL OF STILL WATERS" (indoor ceremonial basins and wide walkable floor, no outdoor water), "PROCESSIONAL HALLS" (long charge lanes with side refuges), "CHAPELS OF NAMES" (many small shrine rooms and looped side galleries), "INNER SANCTUM" (enormous sealed distant sacred chamber; no claim this is the final boss location). Arrange readable callouts without crossing each other. Red-violet chalice seals at a handful of major gateways indicate GROUPED wing unlocks; secondary cross-passages show possible shortcuts. Completion stages schematic, no exact number of chalice uses or forced unlock order. Keep all accessible first-room floors sparse and empty. Most later halls also mostly empty with only LIGHT DASHED OUTLINES of optional future obstacle sockets. Obstacle concepts never masquerade as decided furniture.

Right upper perspective vignette: title "FIRST VISIT — INSIDE THE TEMPLE". Tiny twin silhouettes in a modest bare stone chamber before a monumental shut arch; vaulted ceiling, layered silent columns visible through high sealed openings, dim shrouds, sense of immense unseen interior beyond. Sacred and eerie rather than gore/horror. No outdoor daylight. NPC may be a small indistinct robed silhouette in sanctuary; no identity or lore reveal.

Right lower three obstacle studies with simple little top-down room layouts, each retaining a continuous co-op route: "OPEN HALL" — broad empty space with movable obstacle sockets near edges, "PILLAR ROUTES" — broken columns create two spacious loops, "SMALL CHAPEL" — offset low plinths create a compact flank route. Use dashed marks for optional obstacles. Show small arrows for possible spectre charge lane and shadow flanking, not mandatory spawn positions. No narrow single-person chokepoints or obstacle spam. Most of each room remains walkable.

Exact main title: "TEMPLE OF THE DEATH GOD"
Subtitle: "DEATH WORLD • CAMPAIGN-SCALE CONCEPT • DRAFT"
Small legend with readable phrases: "Gold: first three rooms", "Violet seals: chalice unlocks", "Dashed: optional obstacles", "Dying does not expand the temple".
Scale note: "Jungle dungeon: 18 rooms | Temple target: 90–120 rooms across levels (draft)"
Design should feel like a single immense sacred building with big enclosed rooms, not a collection of outdoor areas. Maintain clarity and impressive visual hierarchy. Favor spatial design over excessive text. All wing names, obstacles, room counts and architecture details are new proposals, not settled lore.
```

</details>
