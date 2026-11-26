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
- Player death: how dying, co-op travel, escape, reviving and failure within the death world work, and the scripted tutorial death. The realm's completion, optional quest loop and monster direction are Decided; see [death-world design](design/death-world.md).

## Death world

- Which temple room clusters open at each completion stage, and how does each chalice use advance it? How do multiple uses within one boss encounter count? The enclosed temple setting and small initially accessible section are Decided; the [layout sketch](design/death-temple.md) is Draft.
- How do completion stages affect encounters and difficulty?
- Who is the quest NPC, and what quests and optional rewards does he offer?
- What happens on a later visit if the previous quest is unfinished, and how are quests completed and rewards claimed?
- Does the realm's completion stage affect which quests are available?
- Which further monsters and encounters inhabit later stages, and how should the first combat prototype's Draft tuning change after playtesting? The shadow's stacking grab rules are Decided; see [prototype](design/death-world.md#first-visit-combat-prototype).

See [death-world design](design/death-world.md#open-questions). Skipping content by avoiding the chalice and the optional nature of the quests are intentional, Decided behavior.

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

- Which scene/transition loads when the players walk through the dungeon exit to the outside? The boss-room connection and boss-defeat exit unlock are Decided.
- Contents of the four small dormitory rooms and of `HiddenChest`.

## UI

- Main menu. ([ui.md](design/ui.md#main-menu))
