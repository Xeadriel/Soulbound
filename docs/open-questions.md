# Open questions

Undecided things from all docs, in one place. When one gets decided, update the doc it belongs to and remove it here.

## Story

- Does the god inside the chalice want to be revived, and how much do the heroes know? ([story.md](story.md#the-blood-chalice-and-the-death-god))
- Name of the death cult.
- Which ending structure: the chalice "kill vs. entrap" paths, the "helping only makes him stronger or weaker" variant, or the Whole/Hole twist? ([story.md](story.md#ending-ideas))
- Human-like Severed ([story.md](story.md#human-like-severed-name-pending)):
  - What are they called?
  - The faction (Idea A): how does it create them, what is it called, and what is its goal? Is it connected to the death cult, or to the groups that want to bring back the death god?
  - How do Ideas A and B fit together: are they alternatives, or do both hold? (Suggestion by Claude, not decided: the faction believes it creates them, but what it really calls up are fragments of the death god.)
  - Idea B: how do the numbered fragments relate to the chalice and the twins in the Whole/Hole twist? Are the twins numbered too, and how many fragments are there?
  - Where in the game does the first hint at a human-like Severed appear?
- Soul personalities ([story.md](story.md#soul-personalities)):
  - What specific personalities do NPCs get, and how do they shape the monster they become?
  - When do hungry and loyal come in, and for which monsters?

## Combat and players

- Player 2's projectiles vs. player 1: no collision, collision without damage, or collision with damage? Needs playtesting. ([players.md](design/players.md#friendly-fire))
- Blocking is held in the game, but the design says "block only via timing". Keep the held block, or add the timed / quick-time block idea? ([players.md](design/players.md#combat-mechanic-idea-timed-block))
- Player death: remaining co-op travel, revival, death-world failure and scripted tutorial death rules. Deeper spawns on successive deaths, fighting through earlier rooms to one fixed exit, chalice-driven enemy scaling, optional quests and spirit-like monsters are Decided; see [death-world design](design/death-world.md).

## Death world

- How many rooms or groups does each death add to the return route? What is the maximum supported depth, and what happens after it? The linear route, deeper spawns and required traversal of all earlier rooms are Decided; the [layout sketch](design/death-temple.md) has Draft architecture.
- Which co-op death events advance depth, including simultaneous deaths and defeats inside the death world?
- Which enemy attributes scale with chalice use, and which harder types appear at each tier? How do multiple uses within one boss encounter count?
- How do enemies and encounter states reset between campaign visits, and which individual rooms require combat completion before proceeding? The [first three preview rooms](design/death-temple.md#first-three-room-encounters) now have Decided timer, cap, pause and preview-reset rules, without combat-clear locks.
- Who is the quest NPC, and what quests and optional rewards does he offer?
- What happens on a later visit if the previous quest is unfinished, and how are quests completed and rewards claimed?
- Do death count or chalice-driven enemy tiers affect which quests are available?
- Which further monsters and encounters inhabit later stages, and how should the first combat prototype's Draft tuning change after playtesting? The shadow's stacking grab rules are Decided; see [prototype](design/death-world.md#first-visit-combat-prototype).

See [death-world design](design/death-world.md#open-questions). Chalice use affects enemies only; the earlier architectural content-skipping rule is superseded. Quests and their rewards remain optional.

## Enemies and bosses

- Goblin HP (design: 1–2 hits, built: 3) and goblin wizard HP (design: 1, built: 3).
- Should goblin wizards run away from melee players (design) or hold their position (built)?
- Miniboss: is it weird that the circling daggers appear before the sacrifice? ([bosses.md](design/bosses.md#miniboss-death-high-priest-dungeon-1))
- Miniboss: make him flee in the game instead of dying (the design says he flees and survives). ([bosses.md](design/bosses.md#miniboss-death-high-priest-dungeon-1))
- End boss, left open for now ([bosses.md](design/bosses.md#open-questions)):
  - How it is created or appears, a scripted death at the boss, and the reward for killing it with the chalice.
  - After victory: north entrance-gate behavior, whether impaled heads stay in the arena, and rewards. The south outside gate unlocks on boss defeat (Decided).
  - Are the heads flesh or carved?
- End boss, for the second planning phase ([bosses.md](design/bosses.md#open-questions)):
  - Should the fight loop be tagged Decided?

## Dungeon 1

- Where is the outside destination placed in the persistent world, and where should the hunters arrive when crossing the dungeon exit? Area travel stays in one world instead of loading another scene (Decided). The boss-room connection and boss-defeat exit unlock are also Decided.
- Contents of the four small dormitory rooms and of `HiddenChest`.

## UI

- Main menu. ([ui.md](design/ui.md#main-menu))
