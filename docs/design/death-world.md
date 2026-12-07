# Death world (underworld)

The realm the players visit when they die. The existing death-god and escape-to-revive lore is in [story.md](../story.md#the-blood-chalice-and-the-death-god); that broader lore remains Draft. The decisions below establish the realm's progression, optional quests and monster direction.

## Spawn depth and enemy progression

**Status:** Decided

- The death world is the **humongous, enclosed temple of the death god**. Players spawn inside it. This supersedes the earlier open-wasteland setting: initial emptiness now means sparse, quiet temple interiors.
- The temple is **linear, with one fixed exit**. It is relevant throughout the whole game and much larger than the jungle dungeon, mixing large enclosed halls and small rooms with space for obstacles.
- **Each successive death places the players deeper inside the temple.** The first death starts near the exit with only a few rooms to traverse. Players must fight their way back through the earlier rooms to reach the same exit.
- On the **fifth death**, the escape route includes all rooms visited on the previous four deaths, plus the newly encountered deeper section. Repeating earlier rooms is intentional; shortcuts must not bypass those required rooms.
- **Chalice use affects enemies only:** each use of the chalice option in the real world makes death-world enemies more powerful and introduces new, harder types as progression advances. It does not unlock rooms, expand the temple or alter its architecture. Exact scaling and enemy-tier thresholds remain Open.
- Death count determines spawn depth and route length; chalice use determines enemy power and roster. Avoiding the chalice does not skip temple rooms. The older chalice-gated room/content rule is superseded.
- The [linear temple sketch](death-temple.md) illustrates this sequence and proposes architecture and obstacles. The art's room counts and architectural details remain Draft; the built preview and subsequent decisions are recorded there separately.

## Quest NPC and optional progression

**Status:** Decided

- There is a male NPC in the death world whom the players can talk to.
- On a visit reached by dying, talking to him gives the players one quest. The cadence is one quest per death-world visit when they talk to him, rather than additional quests from repeatedly talking during the same visit.
- His quests can only be completed in the real world.
- Rewards are always optional items or power-ups. Neither the quests nor their rewards are required to progress through or finish the game.
- Players can ignore the NPC and this progression if they want to.

The NPC's identity, quest objectives, individual rewards, and completion/turn-in rules remain Open. Whether quest availability depends on death count or chalice-driven enemy progression is also Open.

**Built first pass:** [DeathTemple.tscn](../../Scenes/World/Maps/DeathTemple.tscn) has one stationary, collidable NPC beside its fixed exit, using a goblin frame only as temporary artwork. Either hunter can start a short placeholder conversation through Dialogue Manager 3.10.4. Both hunters wait and the initiating hunter controls the dialogue. The NPC node is named **Bob**; his displayed speaker name and lines are editable placeholders. This does not implement quests or decide his identity. See [NPC placement and controls](death-temple.md#npc-placement).

## Monsters

**Status:** Decided

Death-world monsters have soul-like, incorporeal forms: shadows, darkness, ghosts, spectres and similar beings. Physical undead such as skeletons and zombies are outside this direction. This describes their nature and visual design; it does not decide collision rules or immunity to the players' attacks.

The first prototype's two types are described below. Further types and later encounters remain Open.

## First-visit combat prototype

**Status:** Draft for playtest, except the shadow rules marked Decided below.

Open [DeathWorldPrototype.tscn](../../Scenes/World/Maps/DeathWorldPrototype.tscn) in Godot and press **F6**. This is a standalone, temporary scene retained for enemy iteration. It does not replace the main scene or implement dungeon death travel, revival, the NPC, quests, death-count spawn depth or chalice-driven enemy scaling. Its fixed clearing and always-open return light are earlier prototype behavior, not the full linear temple escape design.

### Layout and objective

**Status:** Draft for playtest

- A 720 × 400 clearing of dark, barren ground and sparse cracks, with darkness beyond its solid boundary. A fixed camera at 0.8 zoom shows the whole space.
- Both sisters start at the west edge, at full 6 HP, with basic combat and no items or healing supplies. Six shadows and one spectre wait across the middle/east; they wake when either sister leaves the starting area. No reinforcements spawn.
- A pale return light at the east edge is always available. Both sisters must enter its 64-unit-radius area together to escape; enemies need not be killed.
- Success displays **Escaped**. Either sister reaching 0 HP displays **Hunter down**. Both outcomes freeze the encounter; **R** restarts it. This is prototype behavior, not a decision about death-world failure or revival in the full game.
- HUD: HP, grab count and movement percentage for each sister, plus controls and escape hints.

### Grasping Shadow

**Core behavior — Decided:** slow-moving shadows appear in numbers and attach to players. One grab slows, two slow severely, and three immobilize and deal **1 HP every 2 seconds**. Damage uses one timer per victim, starting after two continuous seconds at three grabs and clearing immediately below three. Attacks, aiming and blocking stay available; either sister can kill attached shadows to free herself or her partner. Grabs also slow dash; dash does not shed them. New grabs cannot attach during an active dash. Surrounding-shadow damage cannot be directionally blocked.

**Initial tuning — Draft for playtest:** `GraspingShadow` has 1 HP and pursues at 40 units/s. Movement multipliers for zero/one/two/three grabs are 100%/70%/40%/0%, applied to walking, block movement and dash. Its reach warns for 0.4 s within 40 units and checks range and line of sight again before attaching, including closed doors. A miss leaves 0.8 s recovery. Attached shadows occupy three hittable positions about 56 units from the victim. A full victim is skipped in favor of the other sister; if both are full, unattached shadows wait nearby. No passive contact damage.

### Dashing Spectre

**Status:** Draft for playtest

`DashingSpectre` is a taller, pale-faced spirit that pressures a line through the swarm. It has 3 HP and approaches at 55 units/s. Within 220 units and with clear line of sight, it snapshots its target's position and warns along a fixed lane for 1 s. It then charges at 300 units/s for at most 240 units, stopping at solid boundaries, followed by 1.5 s stationary recovery. Warning and movement use full-body shape checks against walls and world objects, including closed doors and Bob. A door opening cannot extend an already warned charge; a door closing can shorten it.

A charge deals 1 HP at most once to each player, including consuming that player's contact when blocked. It uses normal directional blocking, has no passive contact damage, and alternates targets between cycles. Normal hits do not cancel its committed attack. Shadow attachment restrictions make the charge more threatening, while its fixed aim and recovery preserve opportunities to evade, block or rescue.

Both enemies use reusable `Enemy` scenes/state machines and SVG placeholder sheets with 64 × 64 cells. They use navigation agents in the temple, retaining direct movement in the standalone prototype without a navmesh. The barren-clearing layout above records the earlier combat prototype; the light remains that prototype's escape marker.

## Timed temple encounters

**Status:** Decided preview scope and starting tuning.

The first three rooms of the authored temple repeatedly spawn grabbers every 4 seconds and chargers every 12 seconds, with separate caps of 8 and 3 alive per originating room. First warnings wait 3 and 6 seconds respectively; each warning lasts 0.75 seconds. Either hunter activates a room. Empty rooms pause production and warnings while existing monsters persist. Bob's dialogue and the overview pause temple combat, including grab damage. Preview reset removes encounters and re-arms the initial waits. These rules do not decide campaign visit persistence, chalice scaling or combat-clear requirements. See [settings and editable spawn positions](death-temple.md#first-three-room-encounters).

## Built status

**Built:** Separate standalone combat and architectural previews; the campaign loop is not implemented. Supporting code is noted below.

- [Player.gd](../../Scripts/Players/Player.gd) implements shadow attachment slots, movement scaling and periodic grab damage. It emits `EventBus.playerDied`, but there is no listener implementing dungeon-to-death-world travel or revival.
- [GameSession.gd](../../Scripts/Session/GameSession.gd) records completed boss kill/entrap outcomes in `chaliceChoices`. It does not yet track individual chalice uses, death-count spawn depth, enemy tiers or NPC quests.
- The standalone first-visit environment, escape objective and both prototype enemies are implemented in [DeathWorldPrototype.tscn](../../Scenes/World/Maps/DeathWorldPrototype.tscn). It remains an earlier enemy test, separate from the temple map.
- The [authored 36-room temple map](death-temple.md#built-temple-map) is painted in the same existing `TileMap` node as the jungle in [DraftJungleDungeon.tscn](../../Scenes/World/Maps/DraftJungleDungeon.tscn), with supporting nodes for functional doors, one exit, explicit spawn-depth previews and timed encounters in rooms 1–3. The temple and jungle occupy one persistent world and share navigation, two players, one camera and the existing session; area travel uses in-world repositioning instead of scene replacement. It exceeds the requested five-times jungle floor-area scale; the repeated 90-room layout has been replaced. Later-room encounters, campaign death progression, NPC quests, chalice enemy tiers and automatic death/return travel remain unimplemented.
- The sanctuary NPC uses [Npc.gd](../../Scripts/World/WorldObjects/Npc.gd), `PropertyInteractable` and `PropertyCollidable`. [NpcConversation.gd](../../Scripts/UserInterface/NpcConversation.gd) presents the separate dialogue file, and `StateConversation` holds the two explicitly assigned hunters. The current panel handles linear conversations; response-choice UI remains future work. Quest state still belongs to the game session when implemented.

## Open questions

**Status:** Open

- How many rooms or room groups does each death add before the earlier escape route? What is the maximum supported depth, and what happens after reaching it?
- Which co-op death events advance the shared depth counter? Do defeats inside the death world count, and how are simultaneous player deaths handled?
- How do enemies and encounter states reset between campaign visits, and which individual rooms require combat completion before proceeding? The first three preview rooms' timer, cap, pause and reset rules are Decided above; they add no combat-clear locks.
- Which enemy attributes scale with chalice use, and which harder types appear at each tier? How do multiple chalice uses within one boss encounter count?
- Who is the NPC, and what quests and optional rewards does he offer?
- What happens on a later visit if the previous quest is unfinished, and how are quests completed and rewards claimed?
- Do death count or chalice-driven enemy tiers affect which quests are available?
- Which further monsters and encounters inhabit later stages, and how should the first prototype's Draft tuning change after playtesting?
- What are the remaining co-op travel, revival and death-world failure rules? Deeper spawns, fighting back through all earlier rooms and one fixed exit are Decided. The scripted tutorial death also remains Open.
