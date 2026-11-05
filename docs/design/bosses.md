# Bosses

## Miniboss: Death High Priest (dungeon 1)

**Status:** Decided

**Who:** an elf, a hermit member of the death cult and its former leader (the former leader of the religion of death). A crazed elf, maybe the leader of the "Death Cult" (name pending). See [story.md](../story.md).

**The fight:** goblin waves coming out of holes in the wall.
- **Phase 1:** he has goblins that give him a shield and don't respawn. He throws daggers while he has the shield.
- **Phase 2:** when all goblins are gone, the shield is gone and new goblins start coming. While recharging, he occasionally kills goblins to cast attacks, until he has accumulated enough for his shield again.
- The sacrifice attacks are purple/red death-magic daggers. They only look different and otherwise work the same.
- **He flees and survives** (Decided): the players beat him, but he gets away. That's why the end boss has none of his skills; it only carries the souls of those who died.

### Attacks

- Single swipe melee attack.
- Dagger cone.
- Needs a goblin sacrifice: 12 blood daggers in all directions, at the goblin's location.
- Needs a goblin sacrifice: 3 blood daggers circle a random player.
- Needs a goblin sacrifice: gain a shield.

### Movement

- Moves slowly, strafing the nearest player and trying to hold distance (weak priority to hold distance).
- Occasionally (or at certain HP damage) sacrifices a goblin to teleport.

### Behavior

```mermaid
stateDiagram-v2
    KeepDistance: 1 keep minimum distance
    Strafe: 2 strafe closest player
    Telegraph: 3 telegraph
    Attack: 4 attack
    KeepDistance --> Telegraph: random time, choose weighted action
    KeepDistance --> Telegraph: random time, if blood dagger circle exists
    Strafe --> KeepDistance: too close
    Strafe --> Telegraph: random time, if blood dagger circle exists
    Strafe --> Telegraph: random time, choose action by probability
    Telegraph --> Attack
    Telegraph --> KeepDistance: circling dagger chosen
    Attack --> KeepDistance
```

### Weighted action choice

Point system: assign points to each action, then divide each action's points by the total to get its probability.

| Action | Rules |
|---|---|
| Melee swipe | has shield +5, too close +5, too far: set to 0 |
| Teleport | too close +5, no shield +5, far enough −5, no goblin: set to 0 |
| Dagger cone | too close and has shield +5, far enough +10, no goblin +5 |
| Dagger explosion | too close −10, has shield +5, far enough +10, no goblin: set to 0 |
| 3 circling daggers | too close −10, has shield +5, far enough +10, no goblin: set to 0 |
| Shield | too close −5, far enough +10, no shield +10, has shield: set to 0 |

**Open:** is it weird that the circling daggers appear before the sacrifice (during the channeling/telegraph)?

**Built:**
- [MiniBossDeathHighPriest.gd](../../Scripts/Enemies/MiniBossDeathHighPriest.gd) has 9 HP.
- The decision brain is [StateThinking.gd](../../Scripts/StateMachine/StatesEnemy/MiniBossDeathHighPriest/StateThinking.gd). It uses base weights plus distance and shield modifiers, close to the table above.
- Sacrifice attacks mark a minion when their telegraph starts and kill it when the ability goes off (`StateTelegraphSacrifice`).
- He teleports every time his HP drops to a multiple of 3.
- The whip does nothing to him, since it is found after this fight.
- In the map's MiniBossRoom:
  - The doors close once both players are inside.
  - An `EnemySpawner` brings goblins from 4 points.
  - When everything is dead, the whip chest appears and the door opens.
- Known bug: the dagger circling breaks when he is interrupted by damage (TODO in the script).
- **Differs from the design:** in the game he still dies at 0 HP (the room's `EnemyCounter` counts his death to make the whip chest appear). Making him flee instead is a to-do.

## End boss: dungeon 1

**Status:** Draft, not built. Whether the fight loop becomes Decided is left for the second planning phase.

**Concept:** a Severed born from the goblins the players killed in this dungeon: three goblin totem heads stacked on top of each other. This is the chalice idea that "enemies come back as one big dungeon monster at the end of each dungeon run" ([items.md](items.md#chalice-of-death)). Working name: **Severed Totem**.

**Lore:** nobody dies a natural death anymore since the death god is gone. Beings killed by violence or accidents become Severed, monsters that reflect their defining aspects. The end boss is the Severed born from this dungeon's dead. Being born from many deaths doesn't make it one of the rare [human-like Severed](../story.md#human-like-severed-name-pending): it is an ordinary, brainless one.

**Look:** like every Severed, it is half dead and half alive and covered by a translucent veil whose end flutters like a tail ([what the Severed look like](../story.md#what-the-severed-look-like)).
- One veil covers the whole totem.
- A detached head gets a small veil of its own.
- The totem's veil gets smaller with each detachment.

**No Death High Priest skills.** He fled and survived, so his soul isn't part of it.

**Nowhere to go.** A Severed's soul has nowhere to go, and only the chalice can end a monster that otherwise can't be killed ([story.md](../story.md#the-blood-chalice-and-the-death-god)). A head at 0 HP doesn't die.

### Appearance

**Status:** Open. How the boss is created or appears is not decided yet.
- Rejected: the dead bodies crawling together and fusing into one.
- Placeholder for a first prototype: it simply waits dormant in the arena until the room wakes.

### Arena

**Status:** Draft

- **"ChiefRoom"**: the area behind MainHallway's 2nd locked door (the chief room from the concept sketch: "chief room, bossfight?"). The exit lever is already there.
- The room wakes only when both players are inside. Then a gate closes behind them.
- The totem sits in the middle of the room.
- The exit lever stays hidden until the boss is dealt with.
- A stake stands at the edge of the arena (see [Fight](#fight)).

### Fight

**Status:** Draft. The times are starting values, to be tweaked after implementation.

**Position:** the totem sits in the middle of the room and doesn't move much.

**Attacks:** missing heads change them. Attack names are working names.

- **Goading chorus:** aimed at one player. If a player is pulling a head, it focuses that player. Otherwise the target is random. The bottom head fires 3 fireballs in a cone like a shotgun, right after it the middle head fires 2 shots, and then the top head fires 1 shot at the target. Each head goads the next, which the animations should show. A missing head's shots drop out.
- **Sprinkler spin:** the heads spin and shoot independently. The shots form a pattern that can be weaved through but is still challenging. Patterns aren't random, though there may be several different ones so it isn't always the same. It gets easier with each missing head.
- **Stomp sequence:**
  1. The totem jumps around in a small circular area around the middle of the room. Landing on a player deals damage.
  2. After each jump, 1–3 boulders fall from the ceiling in the vicinity of the players, at most 1 directly on a player. Each is marked by a shadow that grows bigger, and each breaks on impact. It should feel oppressive, but 3 boulders at once many times in a row should be rather rare.
  3. After about 5–10 jumps, the totem looks unbalanced and about to topple. This is the whip window, and it is somewhat tight. Only now does the whip affect it. It recovers without toppling unless whipped.
  4. **Not whipped in time:** it jumps back to its origin and sends out a shockwave, fast at first and slower toward the outside. With 2 heads, the shockwave then returns, fast at first and slower toward the inside. The shockwave is a thin ring that touches the entire room and leaves no gap, so it has to be dodged.
  5. **Whipped in time:** see "Each head" below.
  6. **While a head is off the totem:** the sequence always ends in the shockwave, with no whip window.

**Blocking:** in this fight, blocking only works against projectiles. Direct contact with the boss, boulders and the shockwave can't be blocked.

**Each head:**
1. The whip pulls the totem, which topples toward the whipping player, and the top head rolls off. A player who doesn't dodge the totem, or who is hit by the rolling head, takes damage.
2. The top head lies stunned for a while. The totem stands up first.
3. The players bring the head to 0 HP. They have about 5 s. If they don't make it, the head returns to the totem, fully regenerated.
4. Once the head is down, the rest of the totem continues its attacks as normal. At 0 HP, a time frame of about 10–15 s starts, after which the head also regenerates and returns. Within that time the players choose:
   - **Kill it:** the chalice offers to kill the head immediately. This is the low-effort option.
   - **Impale it:** this entraps it forever and is intentionally more work.
     - One player whips the 0 HP head to pull it, moves to the stake at the edge of the room, then interacts with the stake.
     - The totem keeps attacking meanwhile. The other player can stand between the puller and the totem and block.
     - If the pulling player is hit by anything, they take damage, stop pulling and have to whip the head again to continue.
     - The impaled head keeps healing because it is a Severed, but it stays too weak to do anything, stuck in a perpetual death-regeneration cycle ([story.md](../story.md#the-world-immortality-without-a-death-god)).
5. The players repeat this with the next head. Each head gets its own choice.

**Last head:** it has no vulnerable state, so the whip works on it the entire time. Its attack pattern changes: it rolls around the arena, and each wall collision spawns projectiles. The players have to predict its path and whip it. The rest goes like the other two heads, except that if its time runs out, it regenerates on the spot and resumes rolling, since there's no totem left to return to.

**What the choices mean:**
- **Story:** the boss counts as trapped only if all three heads were impaled. If even one head is killed, it counts as the boss being killed for later story consequences.
- **Gameplay:** a killed head just means less work for that head.

### Ending

**Status:** Open. What happens once all three heads are dealt with: the gate, the exit lever, whether impaled heads stay in the arena, and rewards.

### Personality features

**Status:** Idea. These come from the previous draft and aren't fitted to the totem yet. They come from the [soul personalities](../story.md#soul-personalities) of the killed souls. They are instincts, not intelligence; the boss stays brainless.

A feature is active when enough of the killed souls had that personality (a threshold of 1 for now, so the system also works later with NPC souls). Every monster type in this dungeon has all three, so in dungeon 1 all three are always active.

- **Greedy: steals potions.**
  - A telegraphed grab. On a hit it does damage and takes the potion out of a full bottle (the bottle becomes empty). With no full bottle, the grab only does damage.
  - It hoards the stolen potions and gives one back each time a head detaches.
- **Lust: preys on the weakened hunter.**
  - When a hunter drops to 2 HP (1 heart) or less, it fixates on her: she becomes its target, even if the other player is closer.
  - It also becomes more aggressive: shorter pauses between attacks, faster telegraphs, faster movement.
  - It lets go once her HP rises again, so drinking a potion breaks the fixation.
- **Cowardly: flees when crowded.** If a player stays within about 150 px of it for 1.5 s, it blinks to the teleport point farthest from both players.

### Open questions

For the second planning phase:
- Do the heads map to goblin, wizard and elite wizard?
- How much HP does each head have?
- Do attached heads take damage? Current thought: no, or at most very reduced damage. Suggestion by Claude, not decided: hits on the totem do no damage but shorten the stomp sequence's jump count, so swords and magic have something to do.
- What are the order or weighting of the three attacks?
- Should the fight loop be tagged Decided?

Left open for now:
- The ending: what happens once all three heads are dealt with (see [Ending](#ending)).
- Are the heads flesh or carved?
- How the boss is created or appears (see [Appearance](#appearance)).
- A scripted tutorial death at the boss (the chalice revives the players through the underworld)? Needs the death / revive loop first.
- The reward for killing it with the chalice: an ability, an extra heart, nothing yet?

### Implementation notes (for later)

Nothing is built yet. When it is, these can be reused:
- the miniboss's weighted [StateThinking.gd](../../Scripts/StateMachine/StatesEnemy/MiniBossDeathHighPriest/StateThinking.gd) as the template for the boss's brain
- `StateEnemyAnimated` for telegraphs and attacks, `DirectionalHitboxes` (the goblin's melee hitboxes, scaled up) for the close-quarter attacks, `Fireball.tscn` for the projectiles
- `Enemy.onItemHit` as the place to check the whip window
- the arena wiring of MiniBossRoom: `Room.wakeWhenBothPlayersInside`, a `DoorTrigger` gate on `bothPlayersEntered`, and an `EnemyCounter` whose `enemiesCleared` signal calls `Lever.appear()` and opens the gate

Things to watch:
- **Pulling isn't built.** [items.md](items.md#whip-dungeon-1-item) lists it, but the whip's code only stuns enemies and triggers whippable objects. The topple needs the whip to pull the totem, too.
- **New pieces needed:** growing-shadow boulders, a ring-shaped shockwave that can travel out and back, and head-count-dependent patterns.
- **Fireball speed.** Fireballs move at 50 px/s, slower than the 125 px/s running speed, so the attacks need their own speeds.
- **Unblockable attacks.** `Player._blocksHitFrom()` blocks any hit from the facing direction, so unblockable attacks need to be implemented.
- **Whip reach.** The whip reaches about 186 px and its tip takes 0.5 s, which matters for hitting the rolling head.
- **`EnemyCounter` only counts `died`.** An impaled head needs a way to count as dealt with.
- **The choice happens mid-fight**, so the pause pattern of `GameUI` may not fit.

Planned data:
- enums `SoulTrait` (greedy, lust, cowardly; later ones appended) and `ChaliceChoice` (kill, entrap) in `GlobalConstants`
- `Enemy.soulTraits`, set per enemy type
- in `GameSession`: `killedSoulTraits` (counted when an enemy dies) and `chaliceChoices` (keyed by boss: entrap only if all three heads were impaled, otherwise kill)
