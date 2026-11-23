# Death world (underworld)

The realm the players visit when they die. The existing death-god and escape-to-revive lore is in [story.md](../story.md#the-blood-chalice-and-the-death-god); that broader lore remains Draft. The decisions below establish the realm's progression, optional quests and monster direction.

## Starting state and completion

**Status:** Decided

- The death world starts as a barren, empty wasteland, with nothing in it. This is its initial environmental state; the quest NPC is specified separately below.
- Every time the players use the chalice option in the real world, the death world becomes more complete, step by step. This refers to choosing to use the chalice, not merely visiting the death world by dying.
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

Specific monster types, attacks and encounters remain Open.

## Built status

**Built:** Not implemented; the current supporting code is noted below.

- [Player.gd](../../Scripts/Players/Player.gd) emits `EventBus.playerDied`, but there is no listener implementing death-world travel or revival.
- [GameSession.gd](../../Scripts/Session/GameSession.gd) records completed boss kill/entrap outcomes in `chaliceChoices`. It does not yet track individual chalice uses, death-world completion stages or NPC quests.
- The death world's environment, NPC, quests and monsters are not implemented.

## Open questions

**Status:** Open

- What appears at each completion stage, and how does each chalice use advance it? How do multiple chalice uses within one boss encounter count?
- How do completion stages affect encounters and difficulty?
- Who is the NPC, and what quests and optional rewards does he offer?
- What happens on a later visit if the previous quest is unfinished, and how are quests completed and rewards claimed?
- Does the realm's completion stage affect which quests are available?
- What specific monsters and encounters inhabit the realm?
- How do death, co-op travel, escape, revival and failure within the death world work? The scripted tutorial death also remains Open.
