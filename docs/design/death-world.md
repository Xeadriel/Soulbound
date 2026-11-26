# Death world (underworld)

The realm the players visit when they die. The existing death-god and escape-to-revive lore is in [story.md](../story.md#the-blood-chalice-and-the-death-god); that broader lore remains Draft. The decisions below establish the realm's progression, optional quests and monster direction.

## Starting state and completion

**Status:** Decided

- The death world is the **humongous, enclosed temple of the death god**. Players spawn inside it. This supersedes the earlier open-wasteland setting: initial emptiness now means sparse, quiet temple interiors.
- Only a couple of rooms are open at first. The temple is relevant throughout the whole game and must be much larger than the jungle dungeon, mixing large enclosed halls and small rooms with space for future obstacles.
- Every time the players use the chalice option in the real world, more temple rooms unlock, step by step. This refers to choosing to use the chalice, not merely visiting the death world by dying. Exact unlock groups and thresholds remain Open.
- The [temple sketch](death-temple.md) proposes architecture, a three-room starting area and wing/obstacle ideas. Those details remain Draft; this design update does not modify a Godot scene.
- If the players avoid the chalice whenever they have the option, they skip this gradual completion and the content it would reveal. This loss of content is intentional game design; players are allowed to miss it.
- This builds on the existing Draft that feeding the chalice strengthens the death god and the underworld. The exact completion stages and their relationship to combat difficulty remain Open.

## Quest NPC and optional progression

**Status:** Decided

- There is a male NPC in the death world whom the players can talk to.
- On a visit reached by dying, talking to him gives the players one quest. The cadence is one quest per death-world visit when they talk to him, rather than additional quests from repeatedly talking during the same visit.
- His quests can only be completed in the real world.
- Rewards are always optional items or power-ups. Neither the quests nor their rewards are required to progress through or finish the game.
- Players can ignore the NPC and this progression if they want to.

The NPC's identity, quest objectives, individual rewards, and completion/turn-in rules remain Open. Whether quest availability depends on the realm's completion stage is also Open.

## Monsters

**Status:** Decided

Death-world monsters have soul-like, incorporeal forms: shadows, darkness, ghosts, spectres and similar beings. Physical undead such as skeletons and zombies are outside this direction. This describes their nature and visual design; it does not decide collision rules or immunity to the players' attacks.

The first prototype's two types are described below. Further types and later encounters remain Open.

## First-visit combat prototype

**Status:** Draft for playtest, except the shadow rules marked Decided below.

Open [DeathWorldPrototype.tscn](../../Scenes/World/Maps/DeathWorldPrototype.tscn) in Godot and press **F6**. This is a standalone, temporary scene retained for iteration. It does not replace the main scene or implement dungeon death travel, revival, the NPC, quests or chalice-driven expansion. Repeated deaths/restarts do not enlarge the realm; its documented completion trigger remains real-world chalice use.

### Layout and objective

**Status:** Draft for playtest

- A 720 × 400 clearing of dark, barren ground and sparse cracks, with darkness beyond its solid boundary. A fixed camera at 0.8 zoom shows the whole space.
- Both sisters start at the west edge, at full 6 HP, with basic combat and no items or healing supplies. Six shadows and one spectre wait across the middle/east; they wake when either sister leaves the starting area. No reinforcements spawn.
- A pale return light at the east edge is always available. Both sisters must enter its 64-unit-radius area together to escape; enemies need not be killed.
- Success displays **Escaped**. Either sister reaching 0 HP displays **Hunter down**. Both outcomes freeze the encounter; **R** restarts it. This is prototype behavior, not a decision about death-world failure or revival in the full game.
- HUD: HP, grab count and movement percentage for each sister, plus controls and escape hints.

### Grasping Shadow

**Core behavior — Decided:** slow-moving shadows appear in numbers and attach to players. One grab slows, two slow severely, and three immobilize and deal **1 HP every 2 seconds**. Damage uses one timer per victim, starting after two continuous seconds at three grabs and clearing immediately below three. Attacks, aiming and blocking stay available; either sister can kill attached shadows to free herself or her partner. Grabs also slow dash; dash does not shed them. New grabs cannot attach during an active dash. Surrounding-shadow damage cannot be directionally blocked.

**Initial tuning — Draft for playtest:** `GraspingShadow` has 1 HP and pursues at 40 units/s. Movement multipliers for zero/one/two/three grabs are 100%/70%/40%/0%, applied to walking, block movement and dash. Its reach warns for 0.4 s within 40 units and checks range again before attaching. A miss leaves 0.8 s recovery. Attached shadows occupy three hittable positions about 56 units from the victim. A full victim is skipped in favor of the other sister; if both are full, unattached shadows wait nearby. No passive contact damage.

### Dashing Spectre

**Status:** Draft for playtest

`DashingSpectre` is a taller, pale-faced spirit that pressures a line through the swarm. It has 3 HP and approaches at 55 units/s. Within 220 units and with clear line of sight, it snapshots its target's position and warns along a fixed lane for 1 s. It then charges at 300 units/s for at most 240 units, stopping at solid boundaries, followed by 1.5 s stationary recovery. Warning lines end at boundaries.

A charge deals 1 HP at most once to each player, including consuming that player's contact when blocked. It uses normal directional blocking, has no passive contact damage, and alternates targets between cycles. Normal hits do not cancel its committed attack. Shadow attachment restrictions make the charge more threatening, while its fixed aim and recovery preserve opportunities to evade, block or rescue.

Both enemies use reusable `Enemy` scenes/state machines and SVG placeholder sheets with 64 × 64 cells. The barren-clearing layout above records the earlier combat prototype, not the new temple setting. The temple concept is documentation/artwork only; the light remains the prototype escape marker.

## Built status

**Built:** Standalone combat prototype only; the current supporting code is noted below.

- [Player.gd](../../Scripts/Players/Player.gd) implements shadow attachment slots, movement scaling and periodic grab damage. It emits `EventBus.playerDied`, but there is no listener implementing dungeon-to-death-world travel or revival.
- [GameSession.gd](../../Scripts/Session/GameSession.gd) records completed boss kill/entrap outcomes in `chaliceChoices`. It does not yet track individual chalice uses, death-world completion stages or NPC quests.
- The standalone first-visit environment, escape objective and both prototype enemies are implemented in [DeathWorldPrototype.tscn](../../Scenes/World/Maps/DeathWorldPrototype.tscn). The NPC, quests, completion stages and full death/revival loop are not implemented.

## Open questions

**Status:** Open

- What appears at each completion stage, and how does each chalice use advance it? How do multiple chalice uses within one boss encounter count?
- How do completion stages affect encounters and difficulty?
- Who is the NPC, and what quests and optional rewards does he offer?
- What happens on a later visit if the previous quest is unfinished, and how are quests completed and rewards claimed?
- Does the realm's completion stage affect which quests are available?
- Which further monsters and encounters inhabit later stages, and how should the first prototype's Draft tuning change after playtesting?
- How do death, co-op travel, escape, revival and failure within the death world work? The scripted tutorial death also remains Open.
