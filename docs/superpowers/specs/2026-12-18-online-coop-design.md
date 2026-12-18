# Soulbound — Online Co-op, Local Co-op and Networking Architecture

## 1. Overview

Support local multiplayer and introduce two-player online co-op through Steam P2P, with a provider-independent networking architecture, responsive player-authoritative combat, synchronized world simulation, automatic host migration and persistent checkpoint saves.

**Branch:** `feature/online-coop`

All implementation, documentation and tests belong on this new branch. Preserve the existing working-tree changes and commit the update incrementally. Do not push or merge.

The implementation will use Godot 4.4, GDScript and the installed GodotSteam MultiplayerPeer build. Its runtime reports GodotSteam 4.12 despite the archive being labeled 4.13.

**Status:** Decided for this update. Delivery is tracked in the [implementation plan](../plans/2026-12-18-online-coop.md).

### Core design principles

- Hosting has no gameplay advantages.
- Each player has immediate control over their own character.
- The host maintains the authoritative shared world.
- Both machines maintain enough state to assume hosting responsibilities.
- Gameplay code remains independent of Steam.
- Existing gameplay mechanics remain intact unless explicitly changed below.
- Directly running the world scene remains possible for offline development and testing.

## 2. Main menu and lobby

### Main menu

Replace the current direct startup of `World.tscn` with a main menu.

The initial interface contains:

- **Start Game** — Creates a new two-player lobby.
- **Local Game** — Opens local twin selection and new game or save selection even without Steam.
- **Join Friend** — Appears contextually when compatible friends have joinable lobbies.
- Connection status and actionable error messages when Steam is unavailable.

Support accepting invitations through the Steam overlay while the game is running and through Steam launch arguments when the game is closed.

### Lobby

```text
                 SOULBOUND

    ┌────────────────┐  ┌────────────────┐
    │    Xeadriel    │  │   Mono-Kaze    │
    │                │  │                │
    │   Melee Twin   │  │   Mage Twin    │
    │      ◀ ▶       │  │      ◀ ▶       │
    │                │  │                │
    │     READY      │  │   NOT READY    │
    └────────────────┘  └────────────────┘

            New Game  /  Load Game

    ☐ Allow friends to join without an invite

           Invite Friend     Leave
```

- The lobby creator becomes the initial host.
- Support invitations through both the in-game friends interface and Steam overlay.
- Default to invite-only access. The host can enable friends-only joining through the checkbox.
- Accepting another invitation while hosting an empty lobby leaves the current lobby and joins the destination.
- Either player can select either twin.
- Character selection is exclusive. The host serializes simultaneous selection requests.
- Each player independently confirms readiness.
- Changing character, membership or selected save invalidates readiness.
- The host selects a new game or a locally available checkpoint save.
- Automatically begin loading once both players have distinct characters and are ready.

### Local Game

Use the same lobby without network or invitation controls. Both participants select distinct twins, confirm readiness and share one machine. Preserve direct scene execution for local testing. Local and online play share gameplay operations and saves. Skip online checks and transmission locally.

### Starting the game

1. Validate game, networking protocol and content compatibility.
2. Lock the lobby against additional players.
3. Establish the player-to-character assignments.
4. Create or load the shared session on the host.
5. Transfer the initial state.
6. Load the existing persistent `World.tscn` on both machines with gameplay suspended.
7. Register synchronized objects and apply the initial state.
8. Wait for navigation, scene initialization and both players' acknowledgements.
9. Begin gameplay together.

A failed loading handshake returns both players to a usable lobby with an explanation.

## 3. Networking architecture

### Recommended approach

Three approaches were considered.

| Architecture | Advantages | Drawbacks |
|---|---|---|
| Deterministic lockstep | Low bandwidth | Difficult with Godot physics, navigation and existing state machines |
| Fully host-authoritative simulation | Straightforward consistency | Conflicts with responsive player ownership |
| **Distributed authority with snapshots and events** | Responsive controls, flexible synchronization, host migration | Requires explicit ownership and state replication |

Use distributed authority with snapshots and reliable gameplay events.

### Architecture

```mermaid
flowchart TD
    A[Main Menu and Lobby] --> S[GameSessionController]
    S --> B[NetworkSession]
    S --> L[Local Session]
    C[Gameplay Systems] --> D[ReplicationManager]
    D --> B
    E[SaveManager] --> F[World State]
    D <--> F
    B --> G[NetworkProvider]
    G --> H[SteamNetworkProvider]
    G -. Future .-> I[LAN Provider]
    G -. Future .-> J[Epic Online Services Provider]
    H --> K[GodotSteam and SteamMultiplayerPeer]
```

### GameSessionController

Own play mode, character assignments, input ownership, start, end, loading and saving. Expose isOnline(), isWorldAuthority(), isLocallyControlled(characterIndex), getLocalInputProfile(characterIndex) and getCharacterOwner(characterIndex). Local play owns both twins and the world.

### NetworkProvider

Create a provider-independent GDScript base class defining the networking contract.

| Interface | Responsibility |
|---|---|
| `initialize()` | Initialize the selected networking backend |
| `createLobby()` | Create a two-player session |
| `leaveLobby()` | Release lobby and connection resources |
| `joinLobby()` | Join through an opaque lobby reference |
| `getJoinableFriends()` | Discover available friend sessions |
| `invitePlayer()` | Send an invitation |
| `openInviteOverlay()` | Open a supported native invitation interface |
| `setLobbyAccess()` | Change lobby visibility and joining permissions |
| `sendReliable()` | Deliver important gameplay events |
| `sendUnreliable()` | Deliver frequent state updates |
| `recoverHost()` | Recover the hosting connection after migration |
| `shutdown()` | Clean up the backend |

Expose normalized signals for invitations, membership changes, connection failures, received messages and ownership changes.

Use provider-neutral player and lobby references. Advertise optional capabilities such as friend discovery and native overlays so future providers can omit unsupported features.

### SteamNetworkProvider

The only implemented online provider in this update.

Encapsulate all Steam-specific functionality, including:

- Steam initialization and callback processing.
- `SteamMultiplayerPeer.create_lobby()` and `connect_lobby()`.
- Steam friend discovery and lobby metadata.
- `inviteUserToLobby()` and `activateGameOverlayInviteDialog()`.
- `join_requested` and `+connect_lobby` handling.
- Lobby access changes through `setLobbyType()`.
- Steam identity and Godot peer ID mapping.
- Transport creation, shutdown and migration recovery.

Keep Steam initialization, lobby membership and packet processing inside the provider. Avoid creating a second Steam lobby independently of the MultiplayerPeer lobby.

Verify the installed module's actual connection behavior in a two-account integration test before building gameplay replication on top of it.

### NetworkSession

An always-processing autoload responsible for:

- Current provider and connection lifecycle.
- Lobby members, readiness and character assignments.
- Local player identity and current world authority.
- Protocol validation and loading coordination.
- Disconnect detection, recovery and migration.
- Session generation numbers to reject messages from previous connections.

Use an explicit session state machine.

```mermaid
stateDiagram-v2
    [*] --> MainMenu
    MainMenu --> LocalLobby
    MainMenu --> OnlineLobby
    LocalLobby --> Loading
    OnlineLobby --> Loading
    Loading --> Synchronizing
    Synchronizing --> Playing
    Playing --> Paused
    Paused --> Playing
    Playing --> Reconnecting
    Paused --> Reconnecting
    Reconnecting --> Migrating
    Migrating --> Reconnecting
    Reconnecting --> Synchronizing
    OnlineLobby --> MainMenu
    LocalLobby --> MainMenu
    Reconnecting --> MainMenu
```

### ReplicationManager

Responsible for translating between gameplay state and network messages.

- Maintain the synchronized entity registry.
- Collect authoritative state updates.
- Apply remote state without triggering duplicate gameplay effects.
- Handle gameplay events and full snapshots.
- Track state revisions and synchronization acknowledgements.
- Interpolate remote movement.
- Detect and repair inconsistent state.

Keep save serialization and network serialization separate, while sharing reusable state extraction logic.

## 4. Authority model

| System | Authority |
|---|---|
| Player movement and facing | Owning player |
| Player state machine | Owning player |
| Attacks, charging and abilities | Owning player |
| Player health and damage reception | Owning player |
| Blocking, dodging and invulnerability | Owning player |
| Player melee hit detection | Attacking player |
| Player projectile simulation and hits | Firing player |
| Enemy AI and navigation | Host |
| Enemy movement and targeting | Host |
| Enemy health and death | Host |
| Enemy melee attack initiation | Host |
| Enemy melee damage reception | Affected player |
| Enemy projectile creation and trajectory | Host |
| Enemy projectile damage reception | Affected player |
| Grabs and damaging hazards | Affected player resolves personal effects |
| World objects and progression | Host |
| Shared inventory and consumables | Host |
| Quick-slot assignments | Respective player |
| Pause menu operation | Both players |
| Inventory cursor | Respective player |
| Camera and physical boundaries | Local simulation on each machine |
| Persistent saves | Both players independently |

The host orders conflicting shared-state changes. It never recalculates whether a player successfully dodged, blocked or landed an attack.

## 5. Entity identification and synchronization

### Automatic runtime identity

No manual IDs, editor-generated IDs or extra placement steps. Integrate automatic registration into shared base classes and components. The NetworkEntityRegistry owns lookup, registration and removal notifications, duplicate detection, snapshot restore and diagnostic reporting.

The `NetworkEntities` Godot group defines which placed nodes need network IDs. Set membership once in base scenes or scripts. After scene entry and before applying saves or spawning runtime actors, each machine independently iterates group members beneath the current world in scene-tree order. Reserve 1 and 2 for the twins by character index. Assign the remaining members consecutive IDs starting at 3. Never reindex live nodes after removals.

Compare SHA-256 digests of the initial ordered IDs, relative paths and types before starting or rejoining. Exchange the digest instead of the full ID mapping. Reject mismatches with a diagnostic and return to the lobby. Keep the original digest for reconnects.

Runtime spawns use the spawning authority and a monotonic counter preserved through migration. The host assigns enemies and owners assign projectiles. Melee uses per-swing collision tracking and reliable event sequencing.

For disk saves derive persistence keys automatically from the world and scene-relative node path. Exclude network IDs. Renames and moves can change keys, so support versioned mappings when restructuring released content.

### Message delivery

| Data | Delivery | Initial frequency |
|---|---|---|
| Player movement | Unreliable, sequenced | 30 Hz |
| Enemy movement | Unreliable, sequenced | 15 Hz |
| Projectile corrections | Unreliable, sequenced | 10 Hz when needed |
| Attack and ability transitions | Reliable | On change |
| Damage, healing and death | Reliable | On occurrence |
| Spawn and despawn | Reliable | On occurrence |
| Object interactions | Reliable | On change |
| Inventory and progression | Reliable | On change |
| Pause and lobby commands | Reliable | On change |
| Cursor movement | Reliable | On selection change |
| Recovery snapshots | Reliable, chunked | Every 2 seconds and at synchronization |
| State consistency checks | Reliable | Every 5 seconds |

These frequencies are initial tuning values. Profile bandwidth and latency before finalizing them.

Use explicit sequence numbers for disposable movement updates and revision numbers for persistent changes. Keep large snapshots separate from latency-sensitive gameplay traffic where the installed transport supports independent channels.

## 6. Player networking

### Local player

Refactor player control to distinguish character identity, network ownership and local input configuration.

- Both online players exclusively use Player 1 input bindings. A remote character consumes no local input.
- Player 2 controls are exclusive to local multiplayer. Profiles follow local participants even when they swap twins.
- Character indices retain their meaning for abilities, HUD, cursor colors, quick slots, puzzle roles and saves.
- Resolve profiles centrally without modifying shared resources. Cover lobby, pause, inventory, conversations, control hints, SlippyBoxPushPuzzle, whip, chalice and buffered input.
- Only the local player's state machine consumes gameplay input.
- Existing movement, attacks, abilities and collision behavior execute immediately.
- Broadcast resulting movement, facing, animation and gameplay state.
- Keep character-specific mechanics attached to the twin regardless of hosting role.

### Remote player

Remote characters remain present as normal world participants.

- Interpolate received movement snapshots.
- Play synchronized animations and effects.
- Maintain replicated health, equipped items, blocking and interaction states.
- Participate in collision detection, enemy targeting and cooperative mechanics.
- Disable local input and independent decision-making.
- Prevent replicated animations from generating duplicate attacks or item effects.

Start with approximately 80 milliseconds of interpolation buffering, adjustable during testing. Use bounded extrapolation during brief packet loss and snap deliberately during teleports.

### Shared camera

Preserve the existing `AutoCamera` implementation and physical boundaries.

Each machine independently follows its two locally represented characters. Camera position is never replicated.

Ensure remote character corrections do not become new authoritative movement through camera-wall collisions.

### Existing mechanics requiring explicit integration

- Melee light and heavy combos.
- Mage attacks and charged multi-projectile attacks.
- Directional blocking.
- Mage shield redirection onto the melee twin.
- Dashing and invulnerability.
- Whip interactions.
- Bottle consumption and healing.
- Grabs, stuns and forced movement.
- Chalice interactions.
- Joint travel and teleportation.

## 7. Combat, enemies and projectiles

### Player attacks

```mermaid
sequenceDiagram
    participant Guest
    participant Host
    Guest->>Guest: Execute attack immediately
    Guest->>Host: Replicate attack state
    Guest->>Guest: Detect enemy hit locally
    Guest->>Host: Report hit and target ID
    Host->>Host: Apply damage and determine outcome
    Host->>Guest: Synchronize enemy health or death
```

The attacker's machine determines contact. The host applies the enemy's existing defensive rules, damage response, phase changes and death logic.

The host accepts valid reports from the owning player without repeating collision detection. Ignore duplicate reports and reports against already removed entities.

### Enemy simulation

Only the host runs authoritative:

- Navigation and pathfinding.
- Target selection.
- Attack selection and timers.
- Random behavior.
- Enemy state transitions.
- Spawning and encounter progression.
- Boss phases, sacrifices and summons.

Guests maintain an interpolated representation of enemies and simulate their visible attacks, telegraphs and hitboxes locally.

Replicate attack timing, facing, ability-specific parameters and state-machine progress so guests can resolve incoming attacks against their own character.

### Enemy damage against players

Both melee and projectile attacks follow defender authority.

1. The host initiates and broadcasts an attack.
2. Each machine simulates the attack against its locally owned character.
3. The affected player determines collision, blocking, dodging and damage.
4. Health changes and relevant combat outcomes are replicated immediately.

No round trip is required before receiving damage.

### Projectile synchronization

Replicate projectile creation with identity, owner, type, origin, direction, speed and simulation timing.

Both machines simulate predictable projectile movement locally.

- Player projectiles are controlled by their firing player.
- Enemy projectiles are created and maintained by the host.
- Each machine independently checks enemy projectile collisions against its local character.
- Report collisions and removal reliably.
- Ignore repeated removal messages.
- Keep remote player collisions from prematurely destroying incoming projectiles before their owner can evaluate contact.

**Accepted tradeoff:** In rare latency races, both twins may receive damage from the same normally single-hit projectile. Immediate local responsiveness takes priority.

## 8. World objects, inventory and progression

### World interactions

Extend existing `WorldObject` and property-based behavior with reusable synchronization support.

```mermaid
sequenceDiagram
    participant Player
    participant Host
    participant Other
    Player->>Host: Request interaction with object ID
    Host->>Host: Check current state and requirements
    Host->>Host: Execute interaction once
    Host->>Player: Publish resulting state
    Host->>Other: Publish resulting state
```

Synchronize state changes instead of blindly replaying interaction callbacks.

| Object | Replicated state |
|---|---|
| Door | Open, closed, locked, unlocked |
| Triggered door | Activation and collision state |
| Chest | Opened and reward claimed |
| Lever | Activation state |
| Pressure plate | Occupancy and resulting activation |
| Breakable object | Remaining health and destruction |
| NPC | Interaction and progression flags |
| Puzzle | Relevant inputs and completion |
| Room | Discovery and encounter state |
| Spawner | Wave progress and living entities |
| Boss encounter | Phase, summons and completion |
| Checkpoint | Most recently activated checkpoint |

An interaction that changes multiple systems, such as opening a chest and granting an item, commits as a single authoritative transaction.

### Shared inventory

Extend the existing `GameSession` resource.

- Preserve the shared inventory, bottles, map exploration and chalice choices.
- Synchronize additions, removals and consumable contents.
- Keep independent quick-slot assignments.
- Route contested shared resources through the host.
- Prevent two players from consuming the same remaining potion or receiving duplicate chest rewards.
- Apply received changes through dedicated state-update methods that avoid generating new outgoing events.

Use a confirmed consumption transaction before applying a contested consumable's final healing effect.

## 9. Synchronized pause menu

Preserve the existing shared menu experience.

- Either player can pause or resume.
- Both machines open and close the menu together.
- Both display the same page.
- Either player can switch pages.
- Both cursors remain independently controlled and visible.
- Both players can assign their own quick slots.
- Inventory and map changes remain synchronized.

Route pause and page requests through the host with an ordered menu revision. Use explicit desired states to avoid simultaneous pause presses immediately cancelling each other.

Networking, callbacks, connection monitoring and menu input continue processing while gameplay is paused.

Separate pause reasons for manual pause, loading, synchronization and disconnection. Closing the inventory must never accidentally resume gameplay during reconnection.

Clear stale buffered gameplay inputs before resuming.

## 10. Saving and checkpoints

### Two state formats

| Property | Live network state | Persistent checkpoint save |
|---|---|---|
| Player position | Current | Checkpoint markers |
| Player health | Current | Restored on load |
| Regular enemies | Current | Respawn |
| Defeated bosses | Preserved | Preserved |
| Active boss battle | Current | Restart encounter |
| Active projectiles | Preserved | Cleared |
| Temporary effects | Preserved | Cleared |
| Inventory and bottles | Preserved | Preserved |
| Quick slots | Preserved | Preserved |
| Opened chests | Preserved | Preserved |
| Key items | Preserved | Preserved |
| Permanent puzzle progress | Preserved | Preserved |
| Temporary puzzle state | Preserved | Reset |
| NPC and quest flags | Preserved | Preserved |
| Map exploration | Preserved | Preserved |
| Chalice choices | Preserved | Preserved |

### Automatic checkpoints

Create a reusable `Checkpoint` scene.

```text
Checkpoint
├── ActivationArea
│   └── CollisionShape2D
├── MeleeSpawn
└── MageSpawn
```

- Invisible during gameplay.
- Manually placed by level designers.
- Activated when either twin enters.
- Host records and synchronizes the active checkpoint ID.
- Include a safe starting checkpoint and appropriately placed checkpoints around existing major encounter entrances and travel destinations.
- Loading moves both players to their respective markers and snaps the local camera.

Checkpoint activation determines the next loading position. It does not restrict when saving is allowed.

### Multiple local save slots

Both players can save locally through pause and subsequently host with their copy. Support creating, naming, loading, renaming, overwriting and deleting independent slots. Confirm overwrite and deletion. Display area or checkpoint, playtime and timestamp. Use separate recovery autosave and backups. Slot browsing is local, with gameplay paused until active writes finish. A local save never overwrites the other machine's files. Select saves in the lobby and allow either twin regardless of original ownership.

### SaveManager

Introduce versioned local save files under `user://`.

- Either player can save through the pause menu.
- Either player can later host and load their local copy.
- Both receive identical committed progression data.
- Support multiple named save slots and a separate migration autosave.
- Store progress independently of Steam identity and current hosting role.
- Use temporary files and backup replacement to protect existing saves.
- Use versioned, validated JSON dictionaries in `user://saves/slot_<id>.json`, recovery.json and backups/. Validate content version, save version and persistence keys before applying state.
- Display understandable errors for incompatible or corrupted saves.

Persistent saves contain progression data and checkpoint identity. They exclude serialized scene trees and transient physics objects.

Provide progression fields and extension points for future quests and NPC flags without introducing new quest gameplay in this update.

## 11. Reconnection and automatic host migration

### Guest disconnects

1. Host pauses immediately after detecting the disconnect.
2. Preserve the current live world state.
3. Reserve the missing character for the disconnected player.
4. Display a reconnection interface with reinvite and exit options.
5. Allow the original guest to reconnect.
6. Transfer a complete live-state snapshot.
7. Resume once both machines acknowledge synchronization.

### Host disconnects

1. Guest pauses immediately after detecting the disconnect.
2. Preserve the latest complete synchronized state and subsequent received changes.
3. Promote the guest to world authority.
4. Create a local migration autosave using checkpoint save rules.
5. Recover lobby ownership and rebuild the hosting transport as necessary.
6. Display an invitation interface for the original host.
7. The original host rejoins as the guest, retaining their twin.
8. Transfer the live world state and resume.

### Migration architecture

Steam lobby ownership transfer alone does not guarantee that the Godot multiplayer transport can continue operating with its previous peer assignments.

Treat lobby ownership, transport hosting and world authority as separate responsibilities.

The Steam provider must support recovering an existing lobby or establishing a replacement lobby when necessary. Rebuild peer mappings and advance the session generation during recovery.

Prevent both disconnected machines from independently resuming the same session. Require ownership confirmation or an explicit successful replacement-lobby handshake before resuming multiplayer gameplay.

### Recoverable simulation state

The guest maintains a continuously updated world replica containing:

- Player state and character assignments.
- Enemy AI state, targets, timers and relevant random state.
- Active attacks and projectiles.
- Boss phases and encounter controllers.
- World object states.
- Shared inventory and progression.
- Checkpoint and pause state.
- Runtime entity allocation counters.

Periodic recovery snapshots supplement normal replication. Apply subsequent ordered changes when restoring authority.

Retain the latest complete recovery snapshot until its replacement has been fully received and validated.

**Known limitation:** Events that never reached the surviving machine before disconnection cannot be recovered. The architecture minimizes this window without delaying normal combat.

## 12. Implementation sequence

Each milestone should remain independently testable and receive its own meaningful commits.

| Phase | Deliverable |
|---|---|
| 1 | Create feature/online-coop, document decisions and audit existing gameplay authority |
| 2 | Session controller, input ownership and local multiplayer |
| 3 | Networking interfaces, Steam initialization, transport and two-account tests |
| 4 | Main menu, local game, lobby, invitations and twin selection |
| 5 | Runtime registration and synchronized loading |
| 6 | Remote player movement, animation, abilities and input isolation |
| 7 | Enemy simulation, combat, projectiles and bosses |
| 8 | Objects, puzzles, NPCs, inventory and progression |
| 9 | Synchronized pause, map, cursors and quick slots |
| 10 | Automatic checkpoints and multiple save slots |
| 11 | Live recovery, reconnection and automatic host migration |
| 12 | Latency tests, diagnostics and regression testing |
| 13 | Architecture documentation and cleanup |

Build recovery-state extraction alongside each gameplay subsystem. Phase 11 connects those existing capabilities into the migration workflow.

## 13. Testing and acceptance criteria

### Automated and headless tests

Use temporary Godot test scenes and an in-process test double for the provider contract. The test double is exclusively for testing and does not introduce another playable networking backend.

Test:

- Group-only discovery, matching IDs across identical worlds, rejection of divergent group order or membership, and stable IDs after removals.
- State serialization and restoration.
- Snapshot ordering, duplication and missing messages.
- Authority enforcement.
- Simultaneous interactions and inventory contention.
- Pause state and cursor isolation.
- Checkpoint persistence and enemy resets.
- Migration recovery and stale session rejection.

Run the existing world directly for offline regression testing. Use `World.tscn` as the current main gameplay scene, since the older `DraftJungleDungeon.tscn` referenced in project instructions is absent from the current checkout.

### Real Steam integration tests

Use two Steam accounts and two independently running game instances.

| Scenario | Expected result |
|---|---|
| Steam unavailable | Local Game works |
| Swap twins locally | Profiles follow participants |
| Either online player selects mage | Player 1 controls operate the mage and its cursor |
| Online Player 2 bindings pressed | No gameplay or menu reaction |
| Place a chest | Automatically registered and synchronized |
| Load an online save locally | Both local players continue |
| Load a different slot | Other slots remain unchanged |
| Host selects mage | Guest controls melee normally |
| Host selects melee | Guest controls mage normally |
| Invitation accepted from main menu | Correct lobby opens |
| Invitation accepted while hosting | Empty lobby is replaced cleanly |
| Friend access disabled | Uninvited friend cannot join |
| Friend access enabled | Friend can join directly |
| Both select the same twin | Only one receives the selection |
| Guest dodges an enemy attack | Guest's local result is respected |
| Both attack the same enemy | Damage and death resolve consistently |
| Both open the same chest | Reward granted once |
| Both consume the final potion | Only one consumption succeeds |
| Both manipulate pause menu | Shared page and independent cursors remain consistent |
| Guest disconnects mid-boss | Game pauses and restores the encounter on reconnect |
| Host disconnects mid-boss | Guest migrates, saves and can reinvite |
| Former guest loads a save as host | Progress is restored correctly |
| Lobby or connection fails | Recoverable UI with no stranded session |

### Network conditions

Exercise gameplay at:

- 0, 50, 100, 150 and 250 ms round-trip latency.
- 1%, 3% and 5% packet loss.
- Variable jitter and temporary packet reordering.
- Network interruption and Steam client shutdown.
- Disconnects during loading, combat, pause, inventory changes and travel.

Include a development-only diagnostics overlay showing latency, bandwidth, packet rates, replication counts, active authority and detected state inconsistencies.

## 14. Documentation and references

Create and maintain:

- `docs/superpowers/specs/2026-12-18-online-coop-design.md`
- `docs/architecture/networking.md`
- `docs/design/saving.md`

Update the existing player, UI, world and open-question documentation to reflect approved decisions. Document how future enemies, objects, projectiles and networking providers integrate with the architecture.

Use the following references during implementation:

- [Godot 4.4 — High-level multiplayer](https://docs.godotengine.org/en/4.4/tutorials/networking/high_level_multiplayer.html)
- [Steamworks — Multiplayer matchmaking and lobbies](https://partner.steamgames.com/doc/features/multiplayer/matchmaking)
- [Steamworks — ISteamMatchmaking](https://partner.steamgames.com/doc/api/ISteamMatchmaking)
- [Steamworks — ISteamFriends](https://partner.steamgames.com/doc/api/ISteamFriends)
- [GodotSteam — Main API](https://godotsteam.com/classes/main/)
- Extract Steam.xml and SteamMultiplayerPeer.xml with the installed editor using `--headless --doctool . --no-docbase` from an empty scratch directory outside the project.

The installed editor's extracted signatures take precedence when newer GodotSteam documentation differs. The official GodotSteam website could not be independently retrieved during planning.

## 15. Assumptions and boundaries

The following are proposed implementation defaults:

- Invite-only is the default lobby access setting.
- Either twin activates automatic checkpoints.
- Checkpoint loads restore both players to full health.
- Multiple local save slots are supported.
- Reconnection reserves the original player's character.
- Existing local co-op remains accessible through direct scene execution.
- Online play assumes trusted cooperative partners. Competitive anti-cheat is outside scope.
- Steam is the only implemented online backend.
- No dedicated servers, public matchmaking, Steam Cloud integration or mid-session replacement players in this update.

This is a substantial architectural update. Prioritize a working two-player vertical slice through the existing world before expanding synchronization coverage across every encounter.
