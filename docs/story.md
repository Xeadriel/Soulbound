# Story and world

**Status:** Draft. These are the story notes so far; much is still brainstorming.

## The world: immortality without a death god

- Sentient beings (various races; not important for now, more can be added later) became **immortal** millennia ago by waging a war against the **god of death**. Immortal does not mean invincible.
- Side effect: people who die from **accidents, violence and other non-natural causes** become monsters, because their souls have nowhere to go. These monsters are the **Severed** (severed souls). Each one reflects the defining aspects of the person it was.
- **Severed are brainless** (Decided): nothing but hunger and anger. The person's defining aspects shape the monster's form, but nothing of their mind remains. This holds no matter how many die or who dies. The only exception is the extremely rare [human-like Severed](#human-like-severed-name-pending).
- **Entrapping a Severed** (Draft): a perpetual death and regeneration cycle is a viable way to entrap one. It keeps healing because it can't die, but it stays too weak to act. Impaling is the first example ([design/bosses.md](design/bosses.md#fight)).
- Not much of this is understood. Maybe it was once, but that knowledge is long lost.
- The world struggles with **overpopulation** and constant **monster outbreaks**. Some groups want to bring the god of death back; others look for a solution to the severings.
- Early keyword notes: immortality, the death god is dead, an apocalypse from war, monsters born from deaths by unnatural causes and stress.

## What the Severed look like

![Severed concept sketch](images/severed-concept.svg)

**Status:** Decided, apart from the details marked Draft.

All Severed share two marks, whatever else they look like:
- **Half dead, half alive.** Like the Norse goddess Hel, who is described as half living flesh and half dead and black. It shows that a Severed is **neither dead nor alive**: its soul has nowhere to go (see [the death god and the underworld](#the-blood-chalice-and-the-death-god)).
  - The living half looks like the person or creature it was.
  - The dead half is dark and corpse-like, with bone showing.
- **A semi-translucent veil.** A veil or scarf covers the body, and its **end flutters in the wind like a tail**.

These marks are the same for every Severed, ordinary or [human-like](#human-like-severed-name-pending). Everything else about its form reflects the person it was (see [soul personalities](#soul-personalities)).

**Draft:**
- The veil's color: purple-ish.
- The split runs vertically down the middle, as in common depictions of Hel.

## Human-like Severed (name pending)

**Status:** Idea

- A special kind of Severed that shows **intelligence and a personality**, and behaves like a person.
- **Extremely rare:** the elite of elites, on a very high level.
- They are **never created by ordinary deaths**, regardless of the quantity or the quality of the beings that die.
- They still carry the shared marks of all Severed: half dead and half alive, and the veil ([what the Severed look like](#what-the-severed-look-like)).

### Idea A: a faction that creates them

- A **very small organization** knows how to create human-like Severed.
- The creatures themselves are **members** of the organization.

### Idea B: numbered fragments of the death god

- Human-like Severed are **numbered**, and are actually **fragments of the death god**.
- This builds on the fragment idea of the [ending plot twist](#ending-ideas).

### Story timing

- Early in the game, it is firmly established that Severed are brainless monsters of hunger and anger.
- Human-like Severed appear at most as rare hints before that.
- The fragment reveal (Idea B) belongs in the **mid-to-late story**, once the brainless Severed are well established.

How Ideas A and B fit together is still open (see [open-questions.md](open-questions.md#story)).

## Soul personalities

**Status:** Idea

- A Severed's **features reflect the personalities** of the souls it came from. These are instincts, not intelligence: it stays brainless. They come on top of the marks every Severed shares ([what the Severed look like](#what-the-severed-look-like)).
- **Monsters** have common personalities, set **per monster type**. In the first dungeon, goblins, wizards and elite wizards all have the same three: **greedy, lust, cowardly** (see [design/enemies.md](design/enemies.md#overview-built)). Goblins are also **mean, easily impressed and prone to peer pressure**; no features use these yet.
- **NPCs** will have their own, specific personalities that shape the monster they become (later design).
- Personalities are **never shown or made obvious** to the player.
- Ideas for later personalities, not used by any monster yet:
  - **Hungry:** the Severed devours its own shed minions to heal, unless they die first.
  - **Loyal:** its minions guard it and take hits for it.

## The Hunter Order

- A loosely organized task force of independent people who clean up monsters, help with and prevent outbreaks, and clear infestations.
- They sometimes work in pairs or groups, also against other dangers: magical monsters, hostile organizations, hostile races, etc.
- The player characters are members of the order.

## The player characters

- **Twin sisters.** The second character is a **spirit**, cursed by the chalice, on a mission from the Hunter Order.
- **End goal:** getting the twin sister back to normal.
- The first dungeon's start room is the last fight without the ghost (second) character (see [design/dungeon-1.md](design/dungeon-1.md)).

## The blood chalice and the death god

- The **blood chalice** gives special abilities.
- The god (of death) is inside the chalice and wants to be revived (open idea). He manipulates the heroes into killing and feeding the chalice blood, so that monsters which otherwise can't be killed die. Giving blood makes him stronger for when he inevitably revives, but the heroes don't know this.
- He is too weak to grant death instantly. So everyone he tries to "finish off", the players included, has to fight his **minions**, which are a manifestation of his weakened power, in his **underworld**. This happens automatically and involuntarily whenever someone dies.
- Giving him someone's blood makes that underworld fight much harder.
- **Anyone who escapes the underworld is revived**, because causality has to make sure they are either dead or alive, and surviving the underworld is neither. Neither people nor the god know about this causality part; nobody is sure why, for example, a dismembered head reattaches.
- He tries to weaken the minions, since the player characters are useful to him, but the minions inevitably come with his existence.
- **The more bosses the players permanently kill, the more powerful the underworld becomes**, and so does the last boss fight if they don't side with the god at the end.
- Gameplay use: dying sends the players to the underworld, and fighting their way out revives them. The tutorial should show this by having the players die (see [design/items.md](design/items.md#chalice-of-death)).

### Death-world progression

**Status:** Decided (the surrounding death-god lore remains Draft)

The death world is the humongous, enclosed temple of the death god, relevant throughout the game and much larger than the jungle dungeon. It has a linear route to one fixed exit. Each successive death places the players deeper inside; they must fight back through all previously visited rooms. On the fifth death, the escape includes every room from the previous four deaths as well as the new deeper section. The first escape starts close to the exit with only a few rooms to traverse.

Chalice use in the real world only strengthens death-world enemies and introduces new, harder types. It does not unlock rooms or expand the temple; the former chalice-gated room/content design is superseded. Death count governs spawn depth and route length, while chalice use governs enemy power and roster.

A male NPC offers one optional quest when spoken to on each visit reached by dying; quests are completed only in the real world and always reward optional items or power-ups. Death-world monsters are soul-like shadows, darkness, ghosts or spectres, rather than physical undead such as skeletons or zombies.

See [death-world design](design/death-world.md) for the decisions, built status and remaining questions. These decisions establish depth and enemy progression but do not settle the ending structure or the remaining co-op death, failure and revival rules.

## Ending ideas

**Status:** Idea.

- See the chalice choices in [design/items.md](design/items.md#chalice-of-death): killing bosses with the chalice leads toward a "bad ending" that revives the death god; entrapping them leads toward a good ending.
- **Ending plot twist (William's idea):** the death god knew he would be defeated and split himself and his power into fragments: one in the chalice and two living, moving through the world (the player characters). The players have to choose to become **Whole** or **Hole**.
  - Related: the idea that the numbered [human-like Severed](#idea-b-numbered-fragments-of-the-death-god) are further fragments of the death god. How the two ideas fit together is open.

## First dungeon story

The miniboss of the first dungeon is a crazed elf, maybe the leader of the "Death Cult" (name pending). He **flees and survives** the fight (Decided). Fight details are in [design/bosses.md](design/bosses.md).

The dungeon ends with the Severed born from everyone the players killed in it: three goblin totem heads stacked on top of each other ([design/bosses.md](design/bosses.md#end-boss-dungeon-1)). The players impale each head or let the chalice kill it. The High Priest isn't part of it, since he didn't die.
