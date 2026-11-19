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

**Status:** Draft, playable in a [standalone prototype](../../Scenes/World/Maps/SeveredTotemPrototype.tscn). Whether the fight loop becomes Decided is left for the second planning phase.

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

- **Location (Decided):** the next room south of the giant door in the Main Hallway corridor. The north/top gate is the entrance from that corridor; the south/bottom gate leads outside. Existing `ChiefRoom` names are retained until integration.
- The room wakes only when both players are inside. Then a gate closes behind them.
- The totem sits in the middle of the room.
- **Exit unlock (Decided):** the south outside gate unlocks when the boss is defeated, after all three heads have been killed or impaled. This supersedes the earlier planned exit-lever requirement; it is not implemented in the dungeon map yet.
- A stake stands at the edge of the arena (see [Fight](#fight)).

**New environment proposal (Draft):** the [Vaulted Exit Atrium](vaulted-exit-atrium.md) places the fight in the dungeon's final roofed chamber, with daylight beyond the exit, a cracked stone vault to explain falling rocks, three tall columns and one fallen column, three separate centre-facing stakes mounted one per standing column, a low Totem pedestal, and green paving with flush grass patches replacing missing tiles. It reinterprets the chief-room setting as an exit atrium; existing `ChiefRoom` nodes, the playable prototype and the current dungeon map are unchanged. The south outside gate unlocks on boss defeat (Decided); rewards and other ending details remain open.

![Approved Vaulted Exit Atrium sketch with north entrance and south outside exit](../images/vaulted-exit-atrium-concept-v5.png)

**Approved boss-room sketch:** revision 5 above preserves revision 4's selected visual layout and corrects its entrance/exit labels to the decided connection. Godot implementation remains explicitly deferred until separately requested. Detailed geometry and collision remain Draft.

### Fight

**Status:** Draft overall. The combat rules marked Decided below are agreed for the first playtest. Times and damage values are tunable.

**Position:** the totem sits in the middle of the room and doesn't move much.

**Attached heads (Decided).** Sword and magic hits deal heavily reduced damage while a head is attached. During a Stomp sequence, hits on the stack also reduce the number of jumps remaining. Playtest how much sooner the players can bring on the wobble.

**Attack selection (Decided).** Choose among Goading chorus, Sprinkler spin and Stomp sequence by weight. Stomp has a lower weight than either projectile attack. At the start of the fight and after each Stomp, pick a limit of two or three consecutive non-Stomp attacks. If the stack reaches that limit, its next attack is Stomp. Count a whole chorus or spin as one attack.

**Attack stagger (Decided).** While all unresolved heads are attached and at least two remain, sword and magic hits during Chorus, Spin and the pauses between attacks build stagger using their raw damage, even if the top head has 0 HP. At 12 stagger, the current attack finishes normally and the next selected attack is Stomp. Stagger does not decay and resets whenever Stomp starts. Hits during Stomp still shorten its jump sequence instead. Stagger does not build while a head is loose, or during wobble, toppling, recovery, shockwaves or the last head's roll. Increasing sway shows progress; the standalone prototype also displays a stagger meter. Threshold 12 and the shorter fallback are initial playtest tuning.

**Attacks:** missing heads change them. Attack names are working names.

- **Goading chorus (Decided for playtest):** two complete bottom-to-top volleys at 190 px/s, retaining each head's original 3/2/1 shots with 0.24-radian cone spacing. Warn for 0.5 s before the first shot, 0.24 s between heads, and 0.35 s between volleys. Each head commits its aim when its windup begins; the preparing head animates without a direction line. Pick the first target randomly and switch hunters for the second volley, unless a head is being dragged: then both volleys focus the puller. Missing heads contribute no shots. Recover for 0.65 s after the final shot.
- **Sprinkler spin (Decided for playtest):** after a 0.6 s windup without direction lines, each attached head fires two opposite shots per beat at 180 px/s. Fire 18 beats, 0.16 s apart, replacing the interval after beat nine with a 0.45 s firing pause. Sweep by 0.22 radians per beat, retaining identity-based starting angles and clockwise/counterclockwise direction. The sweep continues without resetting after the pause. Heads use an eight-view upright turn animation: original bottom and top turn clockwise and the original middle turns counterclockwise. Each nine-beat half completes one 360-degree turn (1.28 s at current timing); all heads face forward during the opening warning and midpoint pause. Frame progression follows firing phases rather than independent animation playback, and the existing stagger sway remains. The head sprites do not rotate sideways or upside down. Recover for 0.65 s after the last beat. Missing heads remove their streams; projectiles already fired remain dangerous during the midpoint opening.
- **Stomp sequence:**
  1. The totem alternates which hunter influences each landing. Snapshot their position at takeoff and limit the marked landing to 96 pixels from the arena centre and inside the placement region. Each jump takes 0.48 s. The marker stays fixed, and landing on a player deals damage.
  2. After each jump, drop one, two or three boulders with 20%, 65% and 15% probability. The first targets a randomly selected hunter's snapshotted position. Extra boulders fall 72–150 pixels nearby, at least 72 pixels from other impacts in that landing's group and 60 pixels from both hunters' snapshotted positions. Omit extras when no valid placement can be found. Shadows warn for 0.85 s and accurately outline the 33-pixel impact radius. Each boulder breaks on impact.
  3. The sequence starts with 5–10 jumps. Hits shorten it without cancelling the committed landing. After the last landing, allow 0.85 s for the final boulders to resolve before wobbling (or entering Recoil if a head is loose). Attacks cannot skip this settling interval. The following wobble is the brief whip window.
  4. **Not whipped in time:** it returns to the centre over 0.4 s with a visible warning pulse, then sends out a shockwave. Each pass lasts 1.1 s, fast at first and slower toward its destination. With two attached heads, the ring pauses harmlessly at the outside for 0.75 s, visibly pulsing, then returns inward. A second pulse at the boss signals the return even when the outer ring is offscreen. Each hunter can take one hit per pass; dashing through clears that pass. The thin ring reaches the entire room, leaving no gap. Three attached heads produce only the outward pass. The return rule is fixed when the wave is spawned. A returning head's arrival may interrupt an ordinary shockwave to begin reattachment; a post-reattachment shockwave finishes before another queued head attaches. The next attack is selected only after the final pass finishes and a 0.65 s recovery pause.
  5. **Whipped in time:** see "Each head" below.
  6. **While a head is off the totem:** the sequence always ends in the shockwave, with no whip window.

**Blocking:** in this fight, blocking only works against projectiles. Direct contact with the boss, boulders and the shockwave can't be blocked.

**Each head:**
1. The whip commits the totem to falling toward the whipping player's position at contact. A fixed ground shadow marks a 46-pixel segment with a 27-pixel radius. The planted stack tips for 0.65 s, then accelerates into its fall for 0.25 s before impact. Both durations are tunable in the Inspector. The top head rolls off at impact. The remaining stack keeps its impact positions and lies along the committed fall direction; detaching the top does not stretch the remaining heads. The impact warning ends at impact, while the grounded pose remains. Its collision shape follows the displayed stack through falling, grounded recovery and standing up. The stack impact and resulting head roll are separate damage instances. Each hunter can take one hit from the impact and one hit from the roll, for up to two hits if they fail to evade both. The roll cannot repeatedly damage the same hunter.
2. **Decided.** When the detached head comes to rest, it lies stunned and its roughly 5 s damage window begins. The remaining stack stays grounded throughout the detached head's 0.65 s roll and the full following 1.2 s grace period. It then rises smoothly over a separate 0.25 s (`standUpDuration`) before two attached heads resume their attacks or a lone attached head begins roaming, even while a detached head is still on the floor. An empty stack skips standing up. Only the committed shed head's landing starts this grace period.
3. **Decided.** When the damage window expires, the head releases any drag and rolls back toward the moving totem at 300 px/s. Its interaction window closes: it cannot be damaged, dragged, killed with the chalice or impaled during its return, and its return roll causes no contact damage. It paths around solid geometry where navigation is available and passes through hunters. Damage, including fractional attached-hit damage, carries across falls; returning and rejoining do not heal it.
4. Reaching 0 HP starts a fresh window of about 10–15 s. When it expires the head rolls back and reattaches at 0 HP using the same return sequence. It must be whipped loose again before the chalice or stake can resolve it; after its roll it immediately enters a fresh choice window. Until then, the players have two ways to deal with it:
   - **Kill it (Decided).** Either player can approach the 0 HP head and press the dedicated chalice button to kill it immediately. Combat continues. This works while the partner is dragging the head, too. Using the chalice ends the drag and records a kill.
   - **Impale it:** this entraps it forever and is intentionally more work.
     - One player whips the 0 HP head to pull it, moves to the stake at the edge of the room, then interacts with the stake.
     - The totem keeps attacking meanwhile. The other player can stand between the puller and the totem and block.
     - If the pulling player is hit by anything, they take damage, stop pulling and have to whip the head again to continue.
     - The impaled head keeps healing because it is a Severed, but it stays too weak to do anything, stuck in a perpetual death-regeneration cycle ([story.md](../story.md#the-world-immortality-without-a-death-god)).
5. The players repeat this with the next head. Each head gets its own choice.

**Last attached head (Decided):** after the grounded grace period and standing-up animation it rolls around the arena, and each wall collision spawns projectiles. The whip works throughout its roll, including while another detached head is still on the floor. The players predict its path, whip it, then follow the same damage and chalice or stake sequence.

**Return and reattachment (Decided).** A returning head follows the totem until it comes within 50 pixels. Only physical arrival interrupts the totem's current attack, movement, fall, grace period or shockwave. Both then stop moving while the incoming head rises and settles onto the top over 0.6 s, using the existing sprite poses and animated position/rotation. If the stack is falling, grounded or already rising, its current pose is preserved at arrival and blended upright over the first 0.25 s of that same reattachment animation, without an extra delay. A committed fall interrupted before release leaves its selected head attached; an already released head continues its independent floor sequence. The stack does not teleport back to the centre when a head joins it. Immediately after the animation, the assembled totem enters Recoil: the existing 0.4 s return-to-centre warning leads directly into its shockwave, with no ordinary attack in between. The two-head return-wave rule still applies.

**Arrival order (Decided).** Heads attach one at a time in physical arrival order. Further arrivals wait beside the stack until the preceding attachment's shockwave finishes; each attachment is followed by its own shockwave. Simultaneous arrivals use the heads' stable processing order. When the stack is empty, returning heads roll toward the arena centre; the first arrival visibly reforms the base there, performs the reattachment shockwave and then resumes the lone-head roaming roll. Later arrivals attach above it. Killed and impaled heads never return.

**Head identity (Decided).** Each head keeps its colour and original attack traits as positions change. The original bottom, middle and top heads retain their respective 3, 2 and 1 Chorus shots and their Spin patterns. Chorus fires in current bottom-to-top order. Any lone attached head rolls regardless of its original identity. Each loose head keeps its own damage and choice timers, and killed or impaled heads never rejoin.

**Rolling collisions (Decided).** The rolling head moves through physics and reflects off actual walls, closed gates and solid world objects, including interior pillars. The head normally moves at 210 px/s. Each valid solid-surface reflection refreshes a 50% movement-speed bonus: 315 px/s immediately after impact, decaying linearly to 210 over 1.5 s. Further bounces refresh without stacking, capped at one refresh per physics tick; remaining motion in that tick uses the boosted speed. Gates and solid objects trigger the same burst as walls. Leaving or re-entering the roaming roll clears the bonus; detached and returning heads receive none. Each impact emits eight projectiles at 210 px/s, capped at one burst per physics tick for corners. Successive bursts rotate by π/8 radians, reset on entering the roll. Hunters receive contact damage at most once every 0.75 s and do not redirect the head. This roaming roll remains continuously whippable; the detached roll after a successful whip is unchanged.

**Arena setup (Built).** Assign the reusable boss's `arenaArea` to a room-owned `TotemArenaArea` Area2D with a rectangular child named `CollisionShape2D`. Keep the region unscaled and axis-aligned, with monitoring, monitorability, collision layer and collision mask disabled. It defines placement limits for loose heads, dragging and boulders with 28 pixels of inset, and the shockwave reaches its farthest corner plus a margin. Physical wall and object colliders define rolling impacts. Translating the encounter moves both the region and geometry. The prototype region measures 920 × 402 pixels.

**What the choices mean:**
- **Story:** the boss counts as trapped only if all three heads were impaled. If even one head is killed, it counts as the boss being killed for later story consequences.
- **Gameplay:** a killed head just means less work for that head.

### Implementation TODOs

**Status:** Decided requested behavior. All three TODOs below are implemented in the prototype.

1. **TODO 1 — Speed burst after a wall bounce (Implemented).** Solid-surface bounces during the last head's roaming roll refresh a 50% speed bonus that decays over 1.5 s, without stacking. The state exports `bounceSpeedBonusRatio` and `bounceBoostDuration` for tuning. See Rolling collisions above.
2. **TODO 2 — Full rotation during the spiral attack (Implemented).** Eight front/side/back views replace the left/right wiggle with an upright 360-degree turn during each half of Spin. The midpoint pause holds the front view, the middle head turns in the opposite direction, and the projectile pattern is unchanged.
3. **TODO 3 — Keep the whipped stack lying on the ground during stun (Implemented).** The remaining stack now stays lying in the committed whip direction through the detached roll and the full post-whip stun. For example, a whip from the left leaves the stack lying left while the top head rolls left. After the stun, a separate 0.25 s animation restores the upright pose before the next action; returning heads can blend that rise into reattachment. See the fight and reattachment rules above.

### Ending

**Status:** Decided for the outside exit unlock; other ending details remain Open.

Once all three heads have been killed or impaled, the boss is defeated and the south gate to the outside unlocks. This applies to all-killed, all-impaled and mixed outcomes. An exit lever is not required to unlock that gate. What happens to the north entrance gate after victory, whether impaled heads stay in the arena, and rewards remain Open.

### Open questions

For the second planning phase:
- Should the fight loop be tagged Decided?

Left open for now:
- The remaining ending details: north entrance-gate behavior after victory, whether impaled heads stay in the arena, and rewards (see [Ending](#ending)). The south outside gate's boss-defeat unlock is Decided.
- Are the heads flesh or carved?
- How the boss is created or appears (see [Appearance](#appearance)).
- A scripted tutorial death at the boss (the chalice revives the players through the underworld)? Needs the death / revive loop first.
- The reward for killing it with the chalice: an ability, an extra heart, nothing yet?

### Play the prototype

Open [SeveredTotemPrototype.tscn](../../Scenes/World/Maps/SeveredTotemPrototype.tscn) in Godot and press **F6**. Move both hunters up through the entrance to close the gate and wake the totem. The stake stands at the left edge. The standalone scene starts both players with a whip and shares one healing potion.

For playtesting, both hunters survive at a minimum of 1 HP in this standalone scene. Hits still register and interrupt head dragging. Other scenes retain normal player deaths.

| Action | Sword hunter | Mage |
|---|---|---|
| Move | W A S D | I J K L |
| Whip the wobbling stack, rolling last head, or a downed head | 1 | 7 |
| Use chalice near a downed head, including during a drag | F | P |
| Impale the head being dragged at the stake | E | O |
| Drink from the shared bottle | 2 | 8 |

**Prototype tuning.** Each head starts with 12 HP, giving it a better chance to survive a fallen damage window and rejoin the stack with damage preserved. Attached hits deal 20% damage, with fractions carried forward, and each hit during Stomp cuts one remaining jump. The current jump always lands. A head worn down to 0 HP while attached still needs to be whipped free. The Chorus, Spin and Stomp weights are 4, 4 and 1, with the two-or-three attack guarantee. The wobble lasts 2.5 s by default (Wobble Duration in the Inspector). After landing, the damage window is 5 s and the remaining stack gets 1.2 s of grounded stun followed by a separate 0.25 s rise. The chalice or stake window lasts 12 s. [Fight controller](../../Scripts/Enemies/SeveredTotem/SeveredTotem.gd)

The [Severed Totem scene](../../Scenes/Enemies/SeveredTotem.tscn) owns the stack’s enemy state machine. Its attack states live in [StatesEnemy/SeveredTotem](../../Scripts/StateMachine/StatesEnemy/SeveredTotem). Each detached head runs its own fall, recovery and drag states. The Totem uses 64 × 64 pixel animation cells. Its five original clips have four frames each on a 256 × 320 pixel sheet; the dedicated eight-frame `spin` clip uses [SpinTurns.svg](../../Assets/SeveredTotem/SpinTurns.svg), a 512 × 64 pixel sheet. Sprite scale preserves the existing encounter footprint; veil artwork is scaled separately. To replace the placeholder poses, edit [SeveredTotemFrames.tres](../../Resources/SpriteFrames/SeveredTotemFrames.tres). The wobble state controls the whip window independently of the clip length.

The encounter records one result in `GameSession.chaliceChoices` after all three heads are resolved. **R** starts a fresh attempt, including after either hunter falls. The arena uses placeholder art. Dungeon integration, rewards and the story ending are open.
