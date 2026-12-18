# Soulbound Online and Local Co-op Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let two people play and resume the same Soulbound adventure locally or through Steam, with responsive combat and recoverable sessions.

**Architecture:** GameSessionController separates physical seats from twin ownership. NetworkSession coordinates a replaceable provider, and ReplicationManager exchanges owner decisions and host world state. Short-lived replica snapshots preserve active play while versioned saves rebuild the world at authored checkpoints.

**Tech Stack:** Godot 4.4, GL Compatibility, GDScript, installed GodotSteam MultiplayerPeer (reports 4.12), Steamworks, Git.

**Spec:** [Online co-op design](../specs/2026-12-18-online-coop-design.md)

## Global Constraints

- Use `feature/online-coop`, created for this plan. Keep unrelated changes including `Assets/GoblinSpriteSheet.ase` untouched. No push, merge or PR.
- Use the selected inline executing-plans workflow. Keep one plan because local mode, replication, saves and migration share state and authority contracts. Commit each testable increment separately.
- GDScript only, tabs, camelCase, private underscore, PascalCase classes/nodes, UPPER_SNAKE constants, `##` why comments. Append enum entries only. Use PhysicsLayers, 64 × 64 sprite cells and Godot for visual scene edits. Commit generated script UIDs.
- Both online players exclusively use Player 1 input bindings. Player 2 controls are exclusive to local multiplayer. Character indices stay melee 0 and mage 1.
- Steam is the only implemented online backend. No dedicated servers, public matchmaking, Steam Cloud integration or mid-session replacement players in this update.
- Invite-only is the default lobby access setting. Reconnection reserves the original player's character. Trust owners for combat, validate identity and message shape. Never deserialize executable objects or accept remote paths.
- Each owner decides outgoing and incoming contact immediately, including melee and projectiles. Accept rare double hits on different machines. Keep AutoCamera and physical borders local.
- No manual IDs, editor-generated IDs or extra placement steps. Either twin activates automatic checkpoints. Checkpoint loads restore both players to full health. Multiple local save slots are supported.
- Preserve the persistent World scene, existing mechanics and open design questions. Read docs/README.md and docs/design/{players,ui,items,enemies,bosses,death-world,dungeon-1}.md before changing those systems.

## Review Focus

1. A swapped online mage opens inventory during a conversation. Only the local twin consumes Player 1 actions, including prompts and puzzle roles (Tasks 2, 14, 15).
2. A late invitation callback arrives after a lobby switch. It cannot displace the current party or resurrect readiness (Tasks 5–6).
3. An old movement packet arrives after projectile removal or travel. It cannot recreate a shot or move a twin back across the map (Tasks 9, 12, 14).
4. A save is truncated or an authored chest was renamed. Preserve the last good copy and never grant its reward twice (Tasks 16–17).
5. The host drops while paused during snapshot transfer. Keep the last complete replica, preserve manual pause and reject stale commands (Tasks 19–20).

---

## Execution map

For new APIs, use the method names and types in each Interfaces block in the matching file. Scripts with class names are instantiated per test unless specified as autoloads. Paths below are repository relative. File lists use brace expansion for sibling files. Each task also owns the .uid beside each new script. Add autoloads to project.godot in dependency order, after GlobalStates. Order the new autoloads GameSessionController, NetworkSession, WorldStart, ReplicationManager, PauseCoordinator. Use the specified singleton name without a duplicate class_name. Other new scripts use the file stem as class_name except tests and scene controllers.

| Boundary | Code owner | Deliverable |
|---|---|---|
| Sessions and inputs | Scripts/Session, Scripts/Input, existing character and UI consumers | Tasks 1–2, local authority and swapped profiles |
| Transport and admission | Scripts/Network, Scripts/Network/Steam, Scripts/UserInterface | Tasks 3–6, Steam handshake, lobby and menu |
| World start and frames | Scripts/Network, Scripts/World/EnemyNavigation.gd | Tasks 7–9, registry verification, loading and ordered state |
| Combat and world | Scripts/Network/Replica and existing owners | Tasks 10–14, host AI, owner contact and atomic interactions |
| Pause and saves | Scripts/Session, Scripts/UserInterface, Scripts/World | Tasks 15–18, two cursors, checkpoints and local files |
| Recovery and release | Scripts/Network, Tools/Coop, docs | Tasks 19–21, migration, fault injection and live acceptance |

**Preflight.** Verify `git branch --show-current`, `git status --short` and the installed console path. Use this PowerShell setup for every task. Run from the checkout, including in an execution worktree. Substitute an installed console binary with the same module if needed.

```powershell
$godot = 'A:/Programming/Godot/godotsteam.multiplayer.44.editor.windows.64.exe'
function Invoke-CoopCase([string]$case) {
    $out = & $godot --headless --path . res://Tools/Coop/Runner.tscn --quit-after 1800 -- $case 2>&1
    $out
    if ($LASTEXITCODE -ne 0 -or ($out -match 'SCRIPT ERROR') -or !($out -match "^PASS $case$")) { throw "Failed $case" }
}
& $godot --headless --path . --import
& $godot --headless --path . res://Scenes/World/Maps/World.tscn --quit-after 300 2>&1
```

Expected baseline is no gameplay SCRIPT ERROR. Use debug builds so assert is active. The project main scene switches to MainMenu only in Task 6. Record existing import-only progress_dialog, tasks.has or stale daggerCone noise separately. DraftJungleDungeon.tscn is absent. Never use single-script check-only for autoloads. Before each case create its runner entry and fixture, then introduce the red assertion. After adding classes or scripts repeat import before testing. For one-off map tests use a fresh temporary scene under res://_tmp_test/, wait for a completed navigation bake (allow at least two seconds), move AutoCamera with teleports, then remove only that temporary folder. Keep reusable cases under Tools/Coop.

**Case convention.** Each code excerpt is the assertion core of the named test. In the indicated file use `extends Node`, a `run() -> void` method, setup as specified and `print("PASS <case>")` only after all checks. Runner awaits run, frees the case and quits. Run each case in a fresh process. For every listed scenario add assertions before the corresponding implementation. A missing target symbol is an expected initial failure, a broken fixture is not. Cases requiring live Steam are separate from offline assertions.

**Commit convention.** Each final checkbox means stage only the listed files, their .uid companions and the test. Review `git diff --cached --check` and `git diff --cached --stat`, then use the two-message commit command. Do not stage unrelated imports. Re-run all preceding cases after each subsystem and the full suite before handoff.

---

### Task 1: Separate participants from twins

**Files:**
- Create: `Scripts/Session/GameSessionController.gd`, `Tools/Coop/{Runner.gd,Runner.tscn}`
- Modify: `project.godot`, `Scripts/GlobalStates.gd`
- Test: `Tools/Coop/Seats.gd`

**Interfaces:**
- Consumes: `PlayerInputProfile.forPlayer(playerIndex: int) -> PlayerInputProfile, GlobalStates.startNewGame() -> void, InputBuffer.discardPresses() -> void`
- Produces: `GameSessionController.configure(localId: String, hostId: String, owners: Array[String], online: bool) -> Error, isOnline() -> bool, isWorldAuthority() -> bool, isLocallyControlled(characterIndex: int) -> bool, getLocalInputProfile(characterIndex: int) -> PlayerInputProfile, getCharacterOwner(characterIndex: int) -> String, endSession() -> void`

- [ ] **Step 1: Write the failing Seats case**

First build a runner selecting a single sibling case by whitelisted basename from OS.get_cmdline_user_args(). Prove a deliberately false assertion fails the command. Use this autoload test for a guest mage.

```gdscript
var c = GameSessionController
assert(c.configure("g","h",["h","g"],true) == OK)
assert(c.getLocalInputProfile(0) == null)
assert(c.getLocalInputProfile(1) == PlayerInputProfile.forPlayer(0))
assert(not c.isWorldAuthority())
assert(c.configure("A","A",["B","A"],false) == OK)
assert(c.getLocalInputProfile(0) == PlayerInputProfile.forPlayer(1))
assert(c.isLocallyControlled(1) and c.isWorldAuthority())
```

- [ ] **Step 2: Run** `Invoke-CoopCase Seats`. Expected: FAIL on unavailable GameSessionController.
- [ ] **Step 3:** Register the controller. Reject duplicate or missing owners and malformed seats before mutation. Local A and B are both locally controlled, A uses profile 0. Online localId uses profile 0 exclusively.
- [ ] **Step 4:** Keep existing direct-scene default A/B until Task 6 moves new-game initialization. On end clear assignments, buffered/held state and GlobalStates.session. Verify a fresh session has exactly one starting potion.
- [ ] **Step 5: Verify** `Invoke-CoopCase Seats`. Expected: `PASS Seats` with no script errors.
- [ ] **Step 6: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Decouple input seats from persistent twin identity" -m "Resolve each control profile by seat so character choice survives host changes."
```

### Task 2: Route every local action through its owner

**Files:**
- Modify: `Scripts/Players/Player.gd`, `Scripts/StateMachine/StatesPlayer/StatePlayer.gd`, `Scripts/UserInterface/{Inventory,GameUI,NpcConversation}.gd`, `Scripts/World/WorldObjects/SlippyBoxPushPuzzle/SlippyBoxPushPuzzle.gd`, `Scripts/InputBuffer.gd`
- Test: `Tools/Coop/Bindings.gd`

**Interfaces:**
- Consumes: `Task 1 configure(localId: String, hostId: String, owners: Array[String], online: bool) -> Error, getLocalInputProfile(characterIndex: int) -> PlayerInputProfile`
- Produces: `Player.bindControls() -> void, Inventory.readLocalInput() -> void, InputBuffer.resetInput() -> void`

- [ ] **Step 1: Write the failing Bindings case**

Configure guest mage as in Seats, instantiate World, bind mage to 2DObjects/Players/Player2 and melee to its sibling Player. Exercise Inventory with synthetic InputEventAction presses through InputBuffer._unhandled_input and inspect playerSelectedIndex. Use the real inventory at its initial grid cell with a selectable neighbor to the right.

```gdscript
assert(mage.inputProfile == PlayerInputProfile.forPlayer(0))
assert(melee.inputProfile == null)
assert(not melee.get_node("StateMachine").is_physics_processing())
assert(mage.playerIndex == 1)
var previous = inventory.playerSelectedIndex.duplicate()
var action := InputEventAction.new()
action.action = &"right2"
action.pressed = true
InputBuffer._unhandled_input(action)
inventory.readLocalInput()
assert(inventory.playerSelectedIndex == previous)
action.action = &"right"
InputBuffer._unhandled_input(action)
inventory.readLocalInput()
assert(inventory.playerSelectedIndex[0] == previous[0])
assert(inventory.playerSelectedIndex[1] != previous[1])
```

- [ ] **Step 2: Run** `Invoke-CoopCase Bindings`. Expected: FAIL on mage still reading profile 2.
- [ ] **Step 3:** Resolve profiles before owner.ready releases StateMachine. Set startOnReady false on remote twins, skip motion, pickup and chalice reads there, retain visible markers and presence. Remove the unconditional profile assertion for remote twins.
- [ ] **Step 4:** Resolve both UI and puzzle roles by character at input time. Skip absent profiles before any read. Show a local interact hint only to the initiator. Test right moves only mage cursor, right2 never acts online and swapped local controls move both correct cursors. Reset held and buffered input on ownership changes.
- [ ] **Step 5: Verify** `Invoke-CoopCase Bindings`. Expected: `PASS Bindings` with no script errors.
- [ ] **Step 6: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Keep online controls on profile one across gameplay and menus" -m "Keep remote actors out of input consumption while retaining character-specific roles."
```

### Task 3: Define the provider contract and test transport

**Files:**
- Create: `Scripts/Network/NetworkProvider.gd`, `Tools/Coop/FakeProvider.gd`
- Test: `Tools/Coop/Provider.gd`

**Interfaces:**
- Consumes: `Godot Node and PackedByteArray`
- Produces: `NetworkProvider extends Node. initialize(), createLobby(), joinLobby(lobby: String), invitePlayer(user: String), openInviteOverlay(), setLobbyAccess(friends: bool), sendReliable(data: PackedByteArray), sendUnreliable(data: PackedByteArray), recoverHost() all return Error. leaveLobby(), shutdown() return void. getJoinableFriends() -> Array[Dictionary], friends() -> Array[Dictionary], capabilities() -> Dictionary, localId() -> String. Signals invited(lobby: String), joined(lobby: String, host: String), membersChanged(ids: Array[String]), ownerChanged(id: String), received(sender: String, data: PackedByteArray), failed(reason: String), disconnected(id: String). FakeProvider.pairWith(other: FakeProvider) -> void, flush() -> void`

- [ ] **Step 1: Write the failing Provider case**

Create two fake endpoints a and b, capture b.received in a local Array named inbox. Repeat while SceneTree.paused.

```gdscript
a.pairWith(b)
assert(a.sendReliable(PackedByteArray([7])) == OK)
assert(inbox.is_empty())
a.flush()
assert(inbox == [[a.localId(), PackedByteArray([7])]])
```

- [ ] **Step 2: Run** `Invoke-CoopCase Provider`. Expected: FAIL on missing FakeProvider.
- [ ] **Step 3:** Define explicit unsupported defaults and capabilities discovery and overlay. Friends expose id, name and optional lobby as opaque strings. Send to the other admitted peer only, with transport-supplied identity.
- [ ] **Step 4:** Implement a paired in-memory queue under Tools only, with deterministic delivery, membership and disconnect simulation. Prove shutdown is idempotent and detached endpoints cannot send.
- [ ] **Step 5: Verify** `Invoke-CoopCase Provider`. Expected: `PASS Provider` with no script errors.
- [ ] **Step 6: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Exercise the two-seat transport without a Steam login" -m "Define provider capabilities and a deterministic offline transport for contract tests."
```

### Task 4: Connect the installed Steam transport

**Files:**
- Create: `Scripts/Network/Steam/SteamNetworkProvider.gd`, `Tools/Coop/SteamProbe.{gd,tscn}`
- Modify: `Scripts/Network/NetworkProvider.gd`, `Tools/Coop/FakeProvider.gd`
- Test: `Tools/Coop/SteamAdapter.gd`

**Interfaces:**
- Consumes: `Task 3 entire NetworkProvider interface including received(sender: String, data: PackedByteArray)`
- Produces: `SteamNetworkProvider extends NetworkProvider, static launchLobby(args: PackedStringArray) -> String, static initArgs(appId: int) -> Array, setJoinable(value: bool) -> Error on NetworkProvider and both providers`

- [ ] **Step 1: Write the failing SteamAdapter case**

Use the installed API signatures. Test absent module, missing client and failed initialization without needing two accounts.

```gdscript
assert(SteamNetworkProvider.launchLobby(["+connect_lobby","123"]) == "123")
assert(SteamNetworkProvider.launchLobby(["+connect_lobby","-1"]) == "")
assert(SteamNetworkProvider.initArgs(480) == [false,480,false])
```

- [ ] **Step 2: Run** `Invoke-CoopCase SteamAdapter`. Expected: FAIL on missing launchLobby.
- [ ] **Step 3:** Inspect the extracted Steam.xml and SteamMultiplayerPeer.xml signals and build SteamProbe with host, invite, join and ping controls using the configured project App ID. Use Engine singleton lookup and ClassDB instantiation to keep local startup functional without the module. Call steamInit(false, appId, false), inspect the returned Dictionary and pump run_callbacks once per frame even paused. Never hardcode the test ID.
- [ ] **Step 4:** Create one SteamMultiplayerPeer lobby via create_lobby(private, 2) or connect_lobby(id). Poll its packet API from one owner, obtain the sender before reading each packet and map to Steam identity. Set transfer mode for each send. Verify actual delivery, channel support, return codes, join signals, timeout and shutdown. Avoid simultaneous SceneMultiplayer polling.
- [ ] **Step 5:** Wrap getFriendCount/getFriendByIndex/getFriendGamePlayed and persona names, filter compatible joinable lobbies, inviteUserToLobby, activateGameOverlayInviteDialog, join_requested, getLaunchCommandLine and setLobbyType. Validate actual dictionary keys in the probe. Handle lobby_created(result, lobby_id) and lobby_joined(lobby, permissions, locked, response) as asynchronous outcomes, not successful admission on call return. Close admission via set_lobby_joinable. Implement recoverHost using a fresh private peer lobby after verified succession. Release callbacks and peer before reinitializing.
- [ ] **Step 6:** Run the probe on both accounts using the command in the live test section. Require bidirectional numbered packets, invites in both launch states and a successful role swap. Record unavailable accounts explicitly as an unverified gate, never as a pass.
- [ ] **Step 7: Verify** `Invoke-CoopCase SteamAdapter`. Expected: `PASS SteamAdapter` with no script errors.
- [ ] **Step 8: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Isolate Steam callbacks and peer lifecycle behind the provider" -m "Adapt the installed multiplayer peer and normalize invites and identity for the session."
```

### Task 5: Order admission and lobby decisions

**Files:**
- Create: `Scripts/Network/{NetworkSession,LobbyState}.gd`
- Modify: `project.godot`
- Test: `Tools/Coop/Lobby.gd`

**Interfaces:**
- Consumes: `Task 3 NetworkProvider.joinLobby(lobby: String) -> Error, joined(lobby: String, host: String), received(sender: String, data: PackedByteArray), Task 4 setJoinable(value: bool) -> Error`
- Produces: `NetworkSession.attach(provider: NetworkProvider) -> void, host() -> Error, join(lobby: String) -> Error, leave() -> void, submit(kind: StringName, body: Dictionary) -> void, signal message(sender: String, kind: StringName, body: Dictionary), LobbyState.reset(host: String, guest: String) -> void, choose(user: String, twin: int) -> bool, ready(user: String, value: bool) -> bool, selectSave(user: String, slot: String) -> bool, canStart() -> bool, NetworkSession.activeLobby() -> String`

- [ ] **Step 1: Write the failing Lobby case**

Use LobbyState.new() as l. Inject stale joined and failed signals from the old provider after a switch from "old" to "new". Assert current lobby and readiness remain unchanged.

```gdscript
l.reset("h","g")
assert(l.choose("h",1) and not l.choose("g",1))
assert(l.choose("g",0))
assert(l.ready("h",true) and l.ready("g",true) and l.canStart())
assert(not l.selectSave("g","other"))
assert(l.selectSave("h","slot1") and not l.canStart())
assert(NetworkSession.activeLobby() == "new")
```

- [ ] **Step 2: Run** `Invoke-CoopCase Lobby`. Expected: FAIL on missing LobbyState.
- [ ] **Step 3:** Use a host-ordered lobby revision, membership limit two and distinct twin reservations. Clear ready flags on a real choice, membership or save change. Only send save display metadata. Accept a ready command once against its assignment generation.
- [ ] **Step 4:** Add an always-processing NetworkSession autoload. Validate protocol, game build, content revision and sender before admitting a second player. Use primitive dictionaries encoded by var_to_bytes and bytes_to_var without objects. Bind callbacks to connection generation and expected lobby, discard old callbacks, refuse switching occupied or active games. Roll back failed access changes. Lock on start.
- [ ] **Step 5:** Provide reliable submit to the peer and locally dispatch host requests via the same validation path. Keep transport identity separate from claimed roles. Test incompatible guest, simultaneous picks, duplicate ready, empty-host switch and disconnect invalidation.
- [ ] **Step 6: Verify** `Invoke-CoopCase Lobby`. Expected: `PASS Lobby` with no script errors.
- [ ] **Step 7: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Serialize lobby changes and reject stale callbacks" -m "Bind lobby requests to membership and invalidate choices when the party changes."
```

### Task 6: Expose online and local play from the main menu

**Files:**
- Create: `Scenes/UserInterface/Menu/{MainMenu,Lobby}.tscn`, `Scripts/UserInterface/{MainMenu,Lobby}.gd`, `Scripts/Session/WorldStart.gd`, `Scripts/World/World.gd`
- Modify: `project.godot`, `Scripts/GlobalStates.gd`, `Scenes/World/Maps/World.tscn`, `docs/design/ui.md`, `docs/open-questions.md`, `Scripts/World/{DeathWorldPrototype,TotemPrototypeArena}.gd`
- Test: `Tools/Coop/Menu.gd`

**Interfaces:**
- Consumes: `Task 1 configure(localId: String, hostId: String, owners: Array[String], online: bool) -> Error, Task 5 host() -> Error, join(lobby: String) -> Error, LobbyState.canStart() -> bool`
- Produces: `MainMenu.refresh() -> void, Lobby.render(state: LobbyState) -> void, WorldStart.begin(owners: Array[String], online: bool, initial: Dictionary) -> Error, WorldStart.ensureLocal() -> void`

- [ ] **Step 1: Write the failing Menu case**

Instantiate MainMenu as menu with unavailable provider. Test dynamic friend presence and both local seats confirming swapped twins.

```gdscript
assert(menu.get_node("%LocalGame").text == "Local Game")
assert(menu.get_node("%StartGame").disabled)
assert(not menu.get_node("%JoinFriend").visible)
assert(GlobalStates.session == null)
```

- [ ] **Step 2: Run** `Invoke-CoopCase Menu`. Expected: FAIL on missing MainMenu scene.
- [ ] **Step 3:** Build keyboard/controller accessible controls at 640 × 360. Use Start Game, Local Game, conditional Join Friend, status/retry, member names, twin selectors, ready, New Game, Invite Friend, Leave and host-only Allow friends to join without an invite. Local mode hides online controls. Use seat profiles before twin selection and route overlay and cold-start joins through NetworkSession.
- [ ] **Step 4:** Register WorldStart as an autoload. Set MainMenu as startup. Move automatic startNewGame out of GlobalStates._ready. Ensure direct World and standalone editor entry points initialize before child _ready via World.gd on the TileMap root in _enter_tree. Check existing scene root scripts before attaching and preserve prototype startup. Initialize standalone prototypes with their existing supplies before child UI reads the session. Test launching both prototype maps directly.
- [ ] **Step 5:** WorldStart owns a single fresh session per launch. Start local World when both ready, route online to a suspended loading state until Task 8 supplies the handshake. Confirm no Steam calls required locally. Move the answered main menu question into UI documentation.
- [ ] **Step 6: Verify** `Invoke-CoopCase Menu`. Expected: `PASS Menu` with no script errors.
- [ ] **Step 7: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Launch local and online sessions through a shared lobby" -m "Preserve direct world testing while allowing both play modes to choose twins."
```

### Task 7: Register authored and spawned entities automatically

**Files:**
- Create: `Scripts/Network/NetworkEntityRegistry.gd`
- Modify: `project.godot`, `Scenes/Players/PlayerBase.tscn`, `Scripts/Enemies/{Enemy,EnemySpawner}.gd`, `Scripts/World/DeathTempleEncounters.gd`, `Scripts/World/WorldObjects/{WorldObject,Room,EnemyCounter}.gd`, `Scripts/World/WorldObjects/SlippyBoxPushPuzzle/SlippyBoxPushPuzzle.gd`
- Test: `Tools/Coop/Registry.gd`

**Interfaces:**
- Consumes: `Task 1 getCharacterOwner(characterIndex: int) -> String, Node.get_path_to(node: Node) -> NodePath`
- Produces: `NetworkEntityRegistry.indexWorld(world: Node) -> Error, registryDigest() -> String, keyFor(node: Node) -> String, idFor(node: Node) -> int, resolve(id: int) -> Node, allocate(author: int, node: Node) -> int, bindSpawn(id: int, node: Node) -> Error, retire(id: int) -> void, capture() -> Dictionary, restore(data: Dictionary) -> Error, registered(id: int), removed(id: int)`

- [ ] **Step 1: Write the failing Registry case**

Build two small fixture roots with identical relative paths, both twins and two sibling chests named Bonus and Second, in that order. Attach both to the same SceneTree before indexing. Include an ungrouped node named Decoration and another grouped node outside both roots. Use fresh registries a and b. Repeat the test against the actual World scene on separate loads.

```gdscript
assert(a.indexWorld(hostWorld) == OK)
assert(b.indexWorld(guestWorld) == OK)
assert(a.registryDigest() == b.registryDigest())
assert(a.idFor(hostWorld.get_node("Decoration")) == 0)
assert(a.idFor(guestWorld.get_node("Bonus")) == 0)
var id = a.idFor(hostWorld.get_node("Bonus"))
assert(id > 2 and b.resolve(id) == guestWorld.get_node("Bonus"))
guestWorld.move_child(guestWorld.get_node("Bonus"), -1)
var changed := NetworkEntityRegistry.new()
assert(changed.indexWorld(guestWorld) == OK)
assert(changed.registryDigest() != a.registryDigest())
var secondId = a.idFor(hostWorld.get_node("Second"))
a.retire(id)
assert(a.resolve(id) == null)
assert(a.idFor(hostWorld.get_node("Second")) == secondId)
```

- [ ] **Step 2: Run** `Invoke-CoopCase Registry`. Expected: FAIL on missing NetworkEntityRegistry.
- [ ] **Step 3:** Declare `NetworkEntities` in Global Groups. Add membership once in PlayerBase and in the listed base scripts via _enter_tree, preserving inherited hooks. New types opt in through their base scene or script. No per-instance setup. After the world enters the tree and before saves, spawns or removals, iterate `world.get_tree().get_nodes_in_group(&"NetworkEntities")` once. Filter with `world.is_ancestor_of(node)` and preserve scene-tree order. No class discovery list. Verify actual World membership including doors, chests and counters.
- [ ] **Step 4:** Reserve 0 invalid and 1–2 for twins by playerIndex. Independently number the remaining authored members from 3 in filtered order. Reject missing or duplicate twins. Freeze bindings for this world load. Hash an ordered JSON array of [id, world-relative path, native class, script resource path] records in ID order using SHA-256. Cache this initial digest even after nodes leave. Never renumber survivors. Disk keys still use world resource path plus relative node path.
- [ ] **Step 5:** For dynamic IDs use ((author + 1) << 48) + serial, author 0/1 twin or 2 world. Restore counters, retired IDs and live bindings on migration. Connect tree_exiting to idempotent retirement. Test same-counter simultaneous shots and restored counters.
- [ ] **Step 6: Verify** `Invoke-CoopCase Registry`. Expected: `PASS Registry` with no script errors.
- [ ] **Step 7: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Identify placed objects without editor bookkeeping" -m "Index the NetworkEntities group once per world and preserve spawn counters through role changes."
```

### Task 8: Gate world startup on both loaded replicas

**Files:**
- Create: `Scripts/Network/{LoadBarrier,ReplicationManager}.gd`
- Modify: `Scripts/Session/{GameSession,WorldStart}.gd`, `Scripts/World/EnemyNavigation.gd`, `Scripts/Network/NetworkSession.gd`, `project.godot`
- Test: `Tools/Coop/Loading.gd`

**Interfaces:**
- Consumes: `Task 5 submit(kind: StringName, body: Dictionary) -> void, Task 6 begin(owners: Array[String], online: bool, initial: Dictionary) -> Error, Task 7 indexWorld(world: Node) -> Error, registryDigest() -> String`
- Produces: `LoadBarrier.begin(epoch: int, members: Array[String]) -> void, acknowledge(epoch: int, user: String) -> bool, GameSession.captureShared() -> Dictionary, applyShared(data: Dictionary) -> Error, ReplicationManager.registry: NetworkEntityRegistry, bindWorld(world: Node) -> Error, verifyRegistry(remoteDigest: String) -> Error, EnemyNavigation.navigationReady(), NetworkSession.sendBlob(kind: StringName, bytes: PackedByteArray) -> Error, signal blobReceived(kind: StringName, bytes: PackedByteArray)`

- [ ] **Step 1: Write the failing Loading case**

Use LoadBarrier.new() as gate. Also run World suspended with the real navigation timer and observe navigationReady, no movement and one starting bottle before release.

```gdscript
gate.begin(8,["h","g"])
assert(not gate.acknowledge(8,"g"))
assert(not gate.acknowledge(8,"g"))
assert(not gate.acknowledge(7,"h"))
assert(gate.acknowledge(8,"h"))
```

- [ ] **Step 2: Run** `Invoke-CoopCase Loading`. Expected: FAIL on missing LoadBarrier.
- [ ] **Step 3:** Register ReplicationManager as an autoload. Exchange validated primitive copies of inventory, bottle contents, slots, seen/current rooms, dungeon and chalice choices. Rebuild typed arrays and enum keys, notify views once, never add rewards during apply.
- [ ] **Step 4:** Load with gameplay paused before adding World. Configure twin ownership and create the initial GameSession before changing scenes, then bind the world locally. Online peers exchange only the initial registry digest for identity verification, including on rejoin. Require both digests to match before applying initial or recovery state. No ID table is transmitted. Local play skips the exchange. Split large reliable payloads with NetworkSession.sendBlob described below. Keep the loader and navigation rebake timer processing while paused. Await final bake after applying obstacles, with no pending rebake. Ignore stale acknowledgements.
- [ ] **Step 5:** Only the host emits start once both users acknowledge the same load. Release the loading reason on that message. Abort after 30 seconds or a registry mismatch (report both digests), tear down partially loaded state and restore a usable lobby. Test late join acknowledgement and timeout. Assert verifyRegistry returns ERR_INVALID_DATA for missing, reordered or retyped entities and neither client enters play.
- [ ] **Step 6:** Use reliable blob frames with generation, transfer ID, kind, chunk index/count, length and SHA-256. Start with 900 bytes of data per chunk, lower if the probe requires it. Bound assembly to 8 MiB per transfer and one pending transfer per kind. Reject stale, incomplete and oversized input. Test round trip at 901 bytes and failure at 8 MiB + 1.
- [ ] **Step 7: Verify** `Invoke-CoopCase Loading`. Expected: `PASS Loading` with no script errors.
- [ ] **Step 8: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Hold gameplay until both worlds are ready" -m "Wait for the registry, initial session and navigation before enabling gameplay."
```

### Task 9: Filter and schedule replication traffic

**Files:**
- Create: `Scripts/Network/{FrameWindow,ReplicaClock}.gd`
- Modify: `Scripts/Network/{NetworkSession,ReplicationManager}.gd`
- Test: `Tools/Coop/Frames.gd`

**Interfaces:**
- Consumes: `Task 3 sendUnreliable(data: PackedByteArray) -> Error, Task 5 message(sender: String, kind: StringName, body: Dictionary), Task 8 registry: NetworkEntityRegistry`
- Produces: `FrameWindow.reset(epoch: int) -> void, accept(epoch: int, source: String, stream: String, sequence: int) -> bool, ReplicaClock.due(stream: String, elapsedMs: int) -> bool, ReplicationManager.publish(kind: StringName, id: int, data: Dictionary, reliable: bool = true) -> void, signal accepted(sender: String, kind: StringName, id: int, data: Dictionary), requestRepair() -> void`

- [ ] **Step 1: Write the failing Frames case**

Use FrameWindow.new() as w and a controllable clock. Replay frames across two IDs and both owners.

```gdscript
w.reset(3)
assert(w.accept(3,"g","pose/1",9))
assert(not w.accept(3,"g","pose/1",8))
assert(not w.accept(2,"g","pose/1",10))
assert(w.accept(3,"g","pose/2",1))
```

- [ ] **Step 2: Run** `Invoke-CoopCase Frames`. Expected: FAIL on missing FrameWindow.
- [ ] **Step 3:** Validate epoch, source, allowed kind, entity ownership, finite bounded fields and payload length before advancing a sequence. Use per-sender reliable event order, independent unreliable streams by entity/kind and monotonic world revisions. Never apply future deltas across a reliable gap. Request repair on gaps and ignore duplicates.
- [ ] **Step 4:** Schedule player poses at 30 Hz, enemies at 15 Hz, necessary shot corrections at 10 Hz, recovery at 2000 ms and checks at 5000 ms. Count actual sends over a simulated second. Keep individual reliable gameplay events distinct from disposable poses. Apply remote values under a guard that prevents echo. Exercise bad packets and stale generations.
- [ ] **Step 5: Verify** `Invoke-CoopCase Frames`. Expected: `PASS Frames` with no script errors.
- [ ] **Step 6: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Separate transient motion from ordered world changes" -m "Reject stale updates and schedule snapshots independently of rendering."
```

### Task 10: Render remote twins without replaying local abilities

**Files:**
- Create: `Scripts/Network/Replica/PlayerReplica.gd`
- Modify: `Scripts/Players/{Player,Player1,Player2}.gd`, `Scripts/StateMachine/{State,StateMachine}.gd`, `Scripts/StateMachine/StatesPlayer/{StateAttack,StateHeavyAttack,StateWhipAttack,StateDash,StateBlock,StateBlockRedirect,StateChargeUpAttack}.gd`, `Scripts/Network/ReplicationManager.gd`
- Test: `Tools/Coop/Twins.gd`

**Interfaces:**
- Consumes: `Task 2 bindControls() -> void, Task 9 publish(kind: StringName, id: int, data: Dictionary, reliable: bool = true) -> void`
- Produces: `PlayerReplica.capture(player: Player) -> Dictionary, apply(player: Player, frame: Dictionary) -> void, sample(atMs: int) -> Vector2, snap(position: Vector2, revision: int) -> void, StateMachine.captureState() -> Dictionary, restoreState(data: Dictionary) -> Error, State.captureState() -> Dictionary, restoreState(data: Dictionary) -> Error, PlayerReplica.pushPose(atMs: int, position: Vector2, revision: int) -> void`

- [ ] **Step 1: Write the failing Twins case**

Use a real remote mage and a PlayerReplica instance r. Feed frames at 0 and 100 ms with positions (0,0) and (100,0). Record the ProjectileNode child count before applying charge state twice.

```gdscript
r.pushPose(0,Vector2.ZERO,3)
r.pushPose(100,Vector2(100,0),3)
assert(r.sample(50).is_equal_approx(Vector2(50,0)))
r.snap(Vector2(8,9),4)
assert(r.sample(55) == Vector2(8,9))
assert(shots.get_child_count() == before)
```

- [ ] **Step 2: Run** `Invoke-CoopCase Twins`. Expected: FAIL on missing PlayerReplica.
- [ ] **Step 3:** Use a per-twin time buffer with 80 ms presentation delay, at most 100 ms extrapolation then hold. Flush on teleport and reject prior travel revisions. Exclude AutoCamera from packets. Keep remote presence collidable without running movement physics.
- [ ] **Step 4:** Send reliable state transitions, HP, facing-lock, charge levels, shield target and action effects alongside pose packets. Apply cosmetics without attack enter callbacks. Mirror redirected mage facing for melee defense. Restore state name, active flags, timers and action progress without re-entering effects. Assert dash, invulnerability where present, combo, stun, grab and two-way shield transfer in both ownership configurations.
- [ ] **Step 5: Verify** `Invoke-CoopCase Twins`. Expected: `PASS Twins` with no script errors.
- [ ] **Step 6: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Render the partner while keeping character decisions local" -m "Interpolate twin poses and preserve active states without firing abilities twice."
```

### Task 11: Replicate host enemies and encounters

**Files:**
- Create: `Scripts/Network/Replica/EnemyReplica.gd`
- Modify: `Scripts/Enemies/{Enemy,EnemySpawner,Goblin,Wizard,EliteWizard,MiniBossDeathHighPriest}.gd`, `Scripts/Enemies/DeathWorld/{DashingSpectre,GraspingShadow}.gd`, `Scripts/Enemies/SeveredTotem/{SeveredTotem,TotemHead,TotemStake,TotemHazard}.gd`, `Scripts/World/WorldObjects/{Room,EnemyCounter}.gd`, `Scripts/World/DeathTempleEncounters.gd`, `Scripts/StateMachine/StatesEnemy/StateEnemyAnimated.gd`, `Scripts/Network/ReplicationManager.gd`, `Scripts/StateMachine/StatesEnemy/{StateEnemy,StateIdle,StateStunned,StateTaunt,Goblin/StateRunCircleGoblinMelee,Wizard/StateRunGoblinWizard,EliteWizard/StateRunEliteWizard}.gd`, `Scripts/StateMachine/StatesEnemy/MiniBossDeathHighPriest/{StateIdle,StateStrafe,StateThinking,StateTelegraphCirclingDaggers}.gd`, `Scripts/StateMachine/StatesEnemy/SeveredTotem/{StateChorus,StateHeadReturning,StateHeadShed,StateHeadWindow,StateReattach,StateRecoil,StateRecovery,StateRoll,StateSpin,StateStomp,StateThinking,StateTopple,StateWobble}.gd`, `Scripts/Characters/Character.gd`
- Test: `Tools/Coop/Enemies.gd`

**Interfaces:**
- Consumes: `Task 1 isWorldAuthority() -> bool, Task 7 allocate(author: int, node: Node) -> int, Task 10 captureState() -> Dictionary, restoreState(data: Dictionary) -> Error`
- Produces: `EnemyReplica.capture(enemy: Enemy) -> Dictionary, apply(enemy: Enemy, data: Dictionary) -> void, promote(enemy: Enemy) -> void, EnemySpawner.captureWave() -> Dictionary, restoreWave(data: Dictionary) -> Error`

- [ ] **Step 1: Write the failing Enemies case**

Load a guest World, use the first Enemy in Enemies as enemy. Apply a host telegraph twice. Repeat with a sleeping room and capture live spawner data before and after restoring.

```gdscript
enemy.wake()
assert(not enemy.stateMachine.is_physics_processing())
var wave = spawner.captureWave()
assert(spawner.restoreWave(wave) == OK)
assert(spawner.captureWave() == wave)
```

- [ ] **Step 2: Run** `Invoke-CoopCase Enemies`. Expected: FAIL on guest wake starting AI.
- [ ] **Step 3:** Gate initial start, wake, selection, movement, damage mutation, timers, spawn warnings and wave callbacks at their sources. Visual telegraphs and defensive hitboxes remain available. Send reliable spawn/type, target, attack start time, phase, stun, HP, death and removal. Whitelist concrete PackedScene types, resolve target IDs after creation.
- [ ] **Step 4:** Record boss summons, sacrifices, shield, totem components, hazards, shadow attachment, spectre charge, room occupancy, wave timers, pending spawns and RNG progress. Use explicit state overrides in the owning StatesEnemy scripts where timers live. Replace non-resumable delayed decisions with captured remaining times. Rebuild navigation targets on promotion. Test a mid-wave and mid-sacrifice handover with no extra spawns.
- [ ] **Step 5:** Guard HP writes carefully. Character.hp invokes _onHpChanged and Enemy queues removal and emits died. Apply replicated HP through a silent presentation path so counters and drops advance once. Assert a repeated zero-HP update produces no second death signal.
- [ ] **Step 6: Verify** `Invoke-CoopCase Enemies`. Expected: `PASS Enemies` with no script errors.
- [ ] **Step 7: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Keep enemy decisions and encounter progression on the host" -m "Transmit decisions and recover wave state so guest simulation can take over."
```

### Task 12: Resolve combat and projectile contact on the owning machine

**Files:**
- Create: `Scripts/Network/Replica/{CombatEvents,ProjectileReplica}.gd`
- Modify: `Scripts/Players/{Player,Player1,Player2,MagicShot,WhipAttack}.gd`, `Scripts/Projectiles/{Projectile,EnemyProjectile}.gd`, `Scripts/Enemies/{Enemy,Fireball,DaggerCircling,DaggerCone,DirectionalHitboxes}.gd`, `Scripts/Enemies/DeathWorld/{DashingSpectre,GraspingShadow}.gd`, `Scripts/Enemies/SeveredTotem/{TotemHazard,SeveredTotem}.gd`, `Scripts/Network/ReplicationManager.gd`
- Test: `Tools/Coop/Combat.gd`

**Interfaces:**
- Consumes: `Task 7 retire(id: int) -> void, Task 9 publish(kind: StringName, id: int, data: Dictionary, reliable: bool = true) -> void, Task 11 apply(enemy: Enemy, data: Dictionary) -> void`
- Produces: `CombatEvents.beginSwing(twin: int) -> void, recordContact(twin: int, targetId: int) -> bool, reportHit(twin: int, targetId: int, attack: StringName) -> void, ProjectileReplica.capture(shot: Projectile) -> Dictionary, apply(shot: Projectile, data: Dictionary) -> void`

- [ ] **Step 1: Write the failing Combat case**

Use CombatEvents.new() as hits. Simulate local and remote overlap on each machine with owner HP recorded before contact. Use registry from ReplicationManager. Retire a shot as retiredShotId, then deliver a late correction for that ID.

```gdscript
hits.beginSwing(1)
assert(hits.recordContact(1,42))
assert(not hits.recordContact(1,42))
assert(hits.recordContact(1,43))
hits.beginSwing(1)
assert(hits.recordContact(1,42))
assert(registry.resolve(retiredShotId) == null)
```

- [ ] **Step 2: Run** `Invoke-CoopCase Combat`. Expected: FAIL on missing per-swing contact tracking.
- [ ] **Step 3:** Clear contacts at each combo damage window. Owners report target and attack once. Host validates owner and live target, applies existing damage, shield, whip stun and death rules without rechecking geometry. Use ordered event deduplication, no melee entity IDs.
- [ ] **Step 4:** Gate incoming melee, grab ticks, hazards, dashes and projectile contact to the affected owner. Preserve immediate block, dodge, redirected shield and HP results. Assert guest damage is visible before a network flush and remote proxies never damage or absorb hits.
- [ ] **Step 5:** Spawn with owner, ID, type, origin, direction, speed and simulation time. Include charge/frozen state, orbit center, angle and release for specialized shots. Player shots use firing-owner contact. Enemy shots ignore remote bodies in removal callbacks. Despawn reliably and idempotently. Test charged triple release, wall hit, late packets, simultaneous different defenders and duplicate same-defender contact.
- [ ] **Step 6: Verify** `Invoke-CoopCase Combat`. Expected: `PASS Combat` with no script errors.
- [ ] **Step 7: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Preserve owner contact decisions and retire replicated projectiles once" -m "Apply immediate defender feedback and prevent duplicate hits in one swing."
```

### Task 13: Commit object rewards and shared consumables once

**Files:**
- Create: `Scripts/Network/Replica/WorldTransactions.gd`
- Modify: `Scripts/World/WorldObjects/{WorldObject,Chest,DoorBase,Door,DoorTrigger,Lever,FloorButton,HealingSpring}.gd`, `Scripts/StateMachine/StatesPlayer/{StatePlayer,StateInteracting,StateUseBottle}.gd`, `Scripts/Session/GameSession.gd`, `Scripts/GlobalStates.gd`, `Scripts/Network/ReplicationManager.gd`
- Test: `Tools/Coop/Transactions.gd`

**Interfaces:**
- Consumes: `Task 7 idFor(node: Node) -> int, Task 8 captureShared() -> Dictionary, Task 9 publish(kind: StringName, id: int, data: Dictionary, reliable: bool = true) -> void`
- Produces: `WorldTransactions.request(twin: int, id: int, action: StringName, args: Dictionary) -> void, commit(twin: int, id: int, action: StringName, args: Dictionary) -> bool, WorldObject.captureLive() -> Dictionary, applyLive(data: Dictionary) -> void, captureProgress() -> Dictionary`

- [ ] **Step 1: Write the failing Transactions case**

Create host transaction service tx with a registered closed chest containing one empty bottle, an empty GameSession and both injured twins in range. After the two chest assertions call session.fillEmptyBottles(GlobalConstants.BottleContent.POTION) before testing drink contention. Chest pickup normally grants an empty bottle.

```gdscript
assert(tx.commit(0,chestId,&"interact",{}))
assert(not tx.commit(1,chestId,&"interact",{}))
assert(session.bottles.size() == 1)
session.fillEmptyBottles(GlobalConstants.BottleContent.POTION)
assert(tx.commit(0,0,&"drink",{}))
assert(not tx.commit(1,0,&"drink",{}))
```

- [ ] **Step 2: Run** `Invoke-CoopCase Transactions`. Expected: FAIL on missing WorldTransactions.
- [ ] **Step 3:** Route local and remote interaction commands through one host operation. Validate sender, current object revision, requirements and allowed action. Carry object, linked doors, inventory and flags in one revision. Bypass reward callbacks on replica apply. Rebuild visuals, colliders and navigation obstacles using setOpen and current property behavior.
- [ ] **Step 4:** Reserve ID 0 for shared actions. Grant a drink only once, then let the owner finish StateUseBottle after its existing 0.8 seconds and heal. Preserve full-health rejection. Test a single key unlock, competing chest requests, overlapping pressure plate users, spring refill, lever toggles and repeated state apply.
- [ ] **Step 5:** Define breakable state as remaining HP and destroyed in the WorldObject contract. Exercise it with a test-only WorldObject subclass, without introducing new game content. Apply linked state before releasing the transaction revision.
- [ ] **Step 6: Verify** `Invoke-CoopCase Transactions`. Expected: `PASS Transactions` with no script errors.
- [ ] **Step 7: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Commit shared world changes and rewards in one revision" -m "Serialize interactions and consumption to prevent duplicate rewards."
```

### Task 14: Synchronize puzzles, dialogue and travel

**Files:**
- Create: `Scripts/Network/Replica/InteractionReplica.gd`
- Modify: `Scripts/World/WorldObjects/{Npc,Room}.gd`, `Scripts/World/WorldObjects/Properties/{PropertyChaliceTarget,PropertyItemReactive,PropertyWhippable}.gd`, `Scripts/World/WorldObjects/SlippyBoxPushPuzzle/{PuzzleTerminal,SlippyBoxPushPuzzle}.gd`, `Scripts/UserInterface/NpcConversation.gd`, `Scripts/World/{DeathTemple,DeathTempleEncounters}.gd`, `Scripts/Players/{Player,WhipAttack}.gd`, `Scripts/Network/Replica/WorldTransactions.gd`
- Test: `Tools/Coop/Interactions.gd`

**Interfaces:**
- Consumes: `Task 10 snap(position: Vector2, revision: int) -> void, Task 13 request(twin: int, id: int, action: StringName, args: Dictionary) -> void`
- Produces: `InteractionReplica.capture() -> Dictionary, apply(data: Dictionary) -> Error, travel(positions: Array[Vector2], revision: int) -> void, SlippyBoxPushPuzzle.captureLive() -> Dictionary, applyLive(data: Dictionary) -> void, NpcConversation.currentLineKey() -> String`

- [ ] **Step 1: Write the failing Interactions case**

Use replicas r and guest with both players bound. Start a guest mage conversation then inject an InputEventAction named ignoredAction for interact2 and wait a processed frame and assert the current line stays fixed. Capture a sliding box before a toggle and replay onto a second puzzle.

```gdscript
var lineBefore = dialogue.currentLineKey()
InputBuffer._unhandled_input(ignoredAction)
await get_tree().process_frame
assert(dialogue.currentLineKey() == lineBefore)
var state = puzzle.captureLive()
other.applyLive(state)
assert(other.captureLive() == state)
r.travel([Vector2(12,8),Vector2(24,8)],5)
r.travel([Vector2.ZERO,Vector2.ZERO],4)
assert(mage.global_position == Vector2(24,8))
```

- [ ] **Step 2: Run** `Invoke-CoopCase Interactions`. Expected: FAIL on missing puzzle captureLive.
- [ ] **Step 3:** Relay pusher and toggler intents by twin. Host advances box and commits cells, direction, progress, visibility, colors and solution. Record dialogue initiator, active line and flags. Only initiator advances, host publishes the resulting line and encounter suspension, avoid running dialogue mutations twice. Test guest Player 1 interact advances exactly one line.
- [ ] **Step 4:** Route whip targets, chalice results, room discovery and both-entered triggers through the host. Retain owner-resolved attack contact. Apply joint travel as a new revision with both positions, flush stale poses and call AutoCamera.snapToPlayers locally. Confirm current room and visible map match and previous-room packets cannot undo travel.
- [ ] **Step 5: Verify** `Invoke-CoopCase Interactions`. Expected: `PASS Interactions` with no script errors.
- [ ] **Step 6: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Replicate cooperative interactions without replaying side effects" -m "Publish puzzle, dialogue and travel state to keep both twins in the same encounter."
```

### Task 15: Order shared pause while keeping independent cursors

**Files:**
- Create: `Scripts/Session/PauseCoordinator.gd`
- Modify: `project.godot`, `Scripts/UserInterface/{GameUI,Inventory}.gd`, `Scripts/Network/{NetworkSession,ReplicationManager}.gd`, `Scripts/Session/WorldStart.gd`, `Scenes/UserInterface/Menu/GameUI.tscn`
- Test: `Tools/Coop/Pause.gd`

**Interfaces:**
- Consumes: `Task 2 readLocalInput() -> void, resetInput() -> void, Task 8 applyShared(data: Dictionary) -> Error, Task 9 publish(kind: StringName, id: int, data: Dictionary, reliable: bool = true) -> void`
- Produces: `PauseCoordinator.hold(reason: StringName, enabled: bool) -> void, requestMenu(open: bool, page: int, revision: int) -> bool, capture() -> Dictionary, apply(data: Dictionary) -> void, isPaused() -> bool`

- [ ] **Step 1: Write the failing Pause case**

Use fresh host-side PauseCoordinator as p. Run simultaneous open requests and a reconnect while the menu closes. Test the same actions initiated by the guest.

```gdscript
assert(p.requestMenu(true,0,0))
assert(not p.requestMenu(true,0,0))
p.hold(&"disconnect",true)
assert(p.requestMenu(false,0,1))
assert(p.isPaused())
p.hold(&"disconnect",false)
assert(not p.isPaused())
```

- [ ] **Step 2: Run** `Invoke-CoopCase Pause`. Expected: FAIL on missing PauseCoordinator.
- [ ] **Step 3:** Register the coordinator as an always-processing autoload. Make it the sole writer of SceneTree.paused. Combine loading, synchronization, manual, save and disconnect holds. Keep UI, network and callback pumping always active. Validate desired page 0–2 against host menu revision. Preserve map discovery, current room and page tween; discard buffered input on transitions.
- [ ] **Step 4:** Replicate cursor index and four quick slots per twin on changes. Validate sender, inventory membership, slot and equippable item. Preserve slot swap semantics and colors. Test both cursors moving simultaneously, guest mage Player 1 quick equip, stale page command, pause2 local use, and no buffered attack after closing.
- [ ] **Step 5: Verify** `Invoke-CoopCase Pause`. Expected: `PASS Pause` with no script errors.
- [ ] **Step 6: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Order shared menu changes without stealing partner input" -m "Combine pause reasons and retain independent cursor and equipment ownership."
```

### Task 16: Project committed progress onto checkpoint loads

**Files:**
- Create: `Scripts/World/Checkpoint.gd`, `Scenes/World/WorldObjects/Checkpoint.tscn`, `Scripts/Session/CheckpointState.gd`
- Modify: `Scenes/World/Maps/World.tscn`, `Scripts/Session/{GameSession,WorldStart}.gd`, `Scripts/Network/Replica/WorldTransactions.gd`, `Scripts/Enemies/MiniBossDeathHighPriest.gd`, `Scripts/Enemies/SeveredTotem/SeveredTotem.gd`, `Scripts/World/WorldObjects/{Chest,Door,DoorTrigger,Npc}.gd`, `Scripts/World/WorldObjects/SlippyBoxPushPuzzle/SlippyBoxPushPuzzle.gd`
- Test: `Tools/Coop/Checkpoints.gd`

**Interfaces:**
- Consumes: `Task 7 keyFor(node: Node) -> String, Task 13 captureProgress() -> Dictionary, Task 14 travel(positions: Array[Vector2], revision: int) -> void`
- Produces: `Checkpoint.activate(twin: int) -> void, spawnPoints() -> Array[Vector2], CheckpointState.capture(world: Node, session: GameSession) -> Dictionary, restore(world: Node, data: Dictionary) -> Error, migrate(data: Dictionary) -> Dictionary, GameSession.checkpointKey: String`

- [ ] **Step 1: Write the failing Checkpoints case**

Use two Worlds in sequence. Activate via mage, open a chest, remove a goblin, defeat the miniboss and save. Load a fresh World, resolve freshMage, freshChest and the respawned goblin by path, then restore. Rename the chest in a separate fixture with no migration entry. Repeat before boss defeat.

```gdscript
var data = codec.capture(world,session)
assert(data.checkpoint == session.checkpointKey)
assert(not data.has("projectiles") and not data.has("networkIds"))
assert(codec.restore(fresh,data) == OK)
assert(freshChest.animation == &"open")
assert(freshMage.hp == freshMage.maxHp)
assert(codec.restore(renamedWorld,data) != OK)
```

- [ ] **Step 2: Run** `Invoke-CoopCase Checkpoints`. Expected: FAIL on missing CheckpointState.
- [ ] **Step 3:** Create invisible Checkpoint with ActivationArea, collision shape and MeleeSpawn/MageSpawn markers. Add only its scene root to NetworkEntities. Place at safe start, before MiniBossRoom and at the temple travel destination. Verify unobstructed twin positions and avoid retrigger loops. Only the host commits activation by either twin. Do not autosave on entry.
- [ ] **Step 4:** Capture typed session progression, completed encounters, permanent unlocks, puzzle results, chest claims, NPC/quest flags, chalice choices, seen rooms and elapsed playtime. Derive keys at runtime. Store schema and content revisions. Apply explicit old-to-new path mappings before validation. Fail safely on unmapped required keys.
- [ ] **Step 5:** Apply after indexing a fresh scene but before release. Reset regular enemies, temporary gates, effects and unfinished encounters; suppress defeated bosses and their locks. Restore inventory, bottles, slots and progress, set full HP, recompute current room, snap camera and wait for rebake. Verify both twins activate, fresh mobs return and renamed keys cannot reissue loot.
- [ ] **Step 6: Verify** `Invoke-CoopCase Checkpoints`. Expected: `PASS Checkpoints` with no script errors.
- [ ] **Step 7: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Restore lasting progress at safe two-player checkpoints" -m "Separate durable progression from encounters that restart on disk load."
```

### Task 17: Protect multiple independent local save files

**Files:**
- Create: `Scripts/Session/SaveManager.gd`
- Test: `Tools/Coop/Slots.gd`

**Interfaces:**
- Consumes: `Task 16 capture(world: Node, session: GameSession) -> Dictionary, migrate(data: Dictionary) -> Dictionary`
- Produces: `SaveManager.new(root: String = "user://saves"), listSlots() -> Array[Dictionary], createSlot(label: String, data: Dictionary) -> String, writeSlot(id: String, data: Dictionary, confirmed: bool) -> Error, readSlot(id: String) -> Dictionary, renameSlot(id: String, label: String) -> Error, deleteSlot(id: String, confirmed: bool) -> Error, writeRecovery(data: Dictionary) -> Error, lastError: String`

- [ ] **Step 1: Write the failing Slots case**

Use a unique disposable user:// test directory root and valid checkpoint data d with two bottle contents. Reopen through a fresh manager. Corrupt only the disposable primary after a successful overwrite.

```gdscript
var a = saves.createSlot("Run",d)
var b = saves.createSlot("Run",d)
assert(a != b and saves.listSlots().size() == 2)
assert(saves.deleteSlot(b,false) != OK)
assert(saves.writeSlot(a,d,false) != OK)
assert(saves.writeRecovery(d) == OK)
assert(saves.readSlot(b).checkpoint == d.checkpoint)
assert(saves.readSlot("../other").is_empty())
assert(saves.writeSlot(a,d,true) == OK)
var broken := FileAccess.open(root.path_join("slot_" + a + ".json"),FileAccess.WRITE)
broken.store_string("{")
broken.close()
assert(saves.readSlot(a).checkpoint == d.checkpoint)
```

- [ ] **Step 2: Run** `Invoke-CoopCase Slots`. Expected: FAIL on missing SaveManager.
- [ ] **Step 3:** Generate opaque slot IDs independently of labels. Use slot_<id>.json, recovery.json and backups/ under the selected root. Round-trip enum-keyed maps via explicit records and typed conversion. Validate bounds, integer counts, enum ranges, two sets of four slots, schema and content before any live mutation. No Node or Resource deserialization.
- [ ] **Step 4:** Write and close a sibling temporary file, re-read and validate, preserve last good backup then replace primary. On failure retain valid bytes and expose recovery visibly. Require confirmation on overwrite/delete. Test interrupted writes, invalid JSON/version, backup fallback, renaming without changing ID, recovery isolation and deletion of one slot only.
- [ ] **Step 5: Verify** `Invoke-CoopCase Slots`. Expected: `PASS Slots` with no script errors.
- [ ] **Step 6: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Keep checkpoint slots independent and recover interrupted writes" -m "Validate versioned records and preserve backups for each local slot."
```

### Task 18: Integrate slot selection and local pause saves

**Files:**
- Create: `Scripts/UserInterface/SaveSlots.gd`, `Scenes/UserInterface/Menu/SaveSlots.tscn`, `docs/design/saving.md`
- Modify: `Scripts/UserInterface/{Lobby,GameUI}.gd`, `Scenes/UserInterface/Menu/{Lobby,UI3}.tscn`, `Scripts/Session/{WorldStart,PauseCoordinator}.gd`, `Scripts/Network/{NetworkSession,LoadBarrier}.gd`
- Test: `Tools/Coop/SaveUI.gd`

**Interfaces:**
- Consumes: `Task 5 selectSave(user: String, slot: String) -> bool, Task 15 hold(reason: StringName, enabled: bool) -> void, Task 16 restore(world: Node, data: Dictionary) -> Error, Task 17 listSlots() -> Array[Dictionary], readSlot(id: String) -> Dictionary`
- Produces: `SaveSlots.openForLobby(canSelect: bool) -> void, openForPause() -> void, signal selected(id: String), WorldStart.loadSlot(id: String) -> Error`

- [ ] **Step 1: Write the failing SaveUI case**

Inject a disposable slot directory and guest identity. Exercise both contexts. Verify a failed write leaves manual pause intact and either machine can later host with its own file.

```gdscript
panel.openForLobby(false)
assert(panel.get_node("%Load").disabled)
panel.openForPause()
assert(not panel.get_node("%NewSave").disabled)
assert(not panel.get_node("%Load").visible)
```

- [ ] **Step 2: Run** `Invoke-CoopCase SaveUI`. Expected: FAIL on missing SaveSlots scene.
- [ ] **Step 3:** Add shared reusable controls for labels, location, elapsed playtime, timestamp, New Save, rename, confirmation, overwrite, delete and recovery entry. Show load and New Game only in the lobby. Keep browsing and filenames private. Revoke readiness on selection changes. Restore host-selected data using the loading barrier, send progress without file identifiers.
- [ ] **Step 4:** Use the pause menu third page. Either client requests a save hold at a committed world revision. Wait for that revision, capture locally, release hold on success or error. Queue resume until writes end, clear orphan holds on disconnect. Verify online-to-local loading, former guest hosting and changed twin assignments. Document checkpoint versus live restore and path migrations.
- [ ] **Step 5: Verify** `Invoke-CoopCase SaveUI`. Expected: `PASS SaveUI` with no script errors.
- [ ] **Step 6: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Let either player save locally and host a saved adventure" -m "Share checkpoint progress while keeping slot management on each computer."
```

### Task 19: Assemble recoverable snapshots and repair divergent replicas

**Files:**
- Create: `Scripts/Network/{LiveSnapshot,SnapshotBuffer}.gd`
- Modify: `Scripts/Network/{ReplicationManager,NetworkSession,LoadBarrier}.gd`, `Scripts/Session/WorldStart.gd`, `Scripts/Network/Replica/{PlayerReplica,EnemyReplica,ProjectileReplica,InteractionReplica}.gd`
- Test: `Tools/Coop/Recovery.gd`

**Interfaces:**
- Consumes: `Task 8 sendBlob(kind: StringName, bytes: PackedByteArray) -> Error, Task 7 capture() -> Dictionary, restore(data: Dictionary) -> Error, Task 9 requestRepair() -> void, Tasks 10–15 capture/apply pairs for players, enemies, projectiles, interactions, objects and pause`
- Produces: `LiveSnapshot.capture(world: Node) -> Dictionary, restore(world: Node, data: Dictionary) -> Error, digest(data: Dictionary) -> String, SnapshotBuffer.push(epoch: int, revision: int, index: int, total: int, chunk: PackedByteArray, checksum: String) -> bool, latest() -> Dictionary`

- [ ] **Step 1: Write the failing Recovery case**

Split a valid serialized capture with revision 11 into two parts a and b and compute its full checksum hash. Start from complete revision 10 in buffer. Drop a chunk, repeat an index and submit invalid checksum before the valid transfer.

```gdscript
assert(not buffer.push(2,11,1,2,b,hash))
assert(buffer.latest().revision == 10)
assert(not buffer.push(2,11,1,2,b,hash))
assert(buffer.push(2,11,0,2,a,hash))
assert(buffer.latest().revision == 11)
assert(not buffer.push(2,12,0,1,a,"bad"))
assert(buffer.latest().revision == 11)
```

- [ ] **Step 2: Run** `Invoke-CoopCase Recovery`. Expected: FAIL on missing SnapshotBuffer.
- [ ] **Step 3:** Use Task 8 sendBlob and extract its assembly into SnapshotBuffer. Reuse one bounded chunk protocol for loading, periodic recovery, resync and rejoin. Capture a consistent host tick every 2 seconds including last received twin state, state timers, effects, grabs, shots, RNG, encounter state, objects, slots, progress, pause, entity counters and per-source sequence baselines. Limit individual chunks to measured safe transport size. Reject invalid indices, excess total bytes, unknown types and bad checksums before swapping the last complete generation.
- [ ] **Step 4:** Retain accepted changes after baseline, including latest local owner state. Replay in revision order without reward or attack callbacks. Materialize whitelisted missing entities before resolving references. Resume state timers and all active effects, including charging, orbiting and sliding. Do not call checkpoint restore. Protect locally owned newer state on ordinary repairs.
- [ ] **Step 5:** Every 5 seconds compare canonical committed fields at equal revisions, excluding interpolated poses and local UI. Request repair on mismatch. Exercise out-of-order transfer, duplicate deltas, mid-boss replay, paused gameplay, corrupted payload and a forced divergent chest repaired without item emission.
- [ ] **Step 6: Verify** `Invoke-CoopCase Recovery`. Expected: `PASS Recovery` with no script errors.
- [ ] **Step 7: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Recover live encounters from complete snapshots and later events" -m "Restore active simulation without applying checkpoint reset rules."
```

### Task 20: Pause, migrate authority and restore the original players

**Files:**
- Create: `Scripts/Network/HostRecovery.gd`, `Scripts/UserInterface/Reconnect.gd`, `Scenes/UserInterface/Menu/Reconnect.tscn`
- Modify: `Scripts/Network/{NetworkSession,ReplicationManager,LoadBarrier}.gd`, `Scripts/Network/Steam/SteamNetworkProvider.gd`, `Scripts/Session/{GameSessionController,WorldStart}.gd`, `Scripts/UserInterface/MainMenu.gd`
- Test: `Tools/Coop/Migration.gd`

**Interfaces:**
- Consumes: `Task 4 recoverHost() -> Error, Task 8 acknowledge(epoch: int, user: String) -> bool, Task 11 promote(enemy: Enemy) -> void, Task 15 hold(reason: StringName, enabled: bool) -> void, Task 17 writeRecovery(data: Dictionary) -> Error, Task 19 latest() -> Dictionary`
- Produces: `HostRecovery.lost(user: String) -> void, confirmSuccessor(user: String, epoch: int) -> bool, admit(user: String, epoch: int) -> bool, resume(epoch: int) -> bool`

- [ ] **Step 1: Write the failing Migration case**

Using fake h/g, pause on map during a partial transfer. Disconnect h. Set the test epoch to 6 before loss. Prove the recovery file exists and the guest still owns the same twin. Use the disposable SaveManager saves and await the file write before checking slots.

```gdscript
recovery.lost("h")
assert(PauseCoordinator.isPaused())
assert(not recovery.admit("stranger",7))
await get_tree().process_frame
assert(saves.listSlots().any(func(slot): return slot.id == "recovery"))
assert(not recovery.resume(6))
assert(recovery.confirmSuccessor("g",7))
assert(recovery.admit("h",7))
assert(not recovery.resume(7))
assert(PauseCoordinator.isPaused())
```

- [ ] **Step 2: Run** `Invoke-CoopCase Migration`. Expected: FAIL on missing HostRecovery.
- [ ] **Step 3:** On guest loss freeze and reserve the missing seat. On host loss immediately freeze, preserve latest complete replica plus subsequent accepted events, promote surviving guest locally, write separate checkpoint autosave and recover transport. If storage fails expose retry without destroying the live run. Offer Reinvite and Exit. Retain the original pairing across a cold restart through a private, versioned rejoin invitation validated against authenticated membership.
- [ ] **Step 4:** Separate Steam ownership from world authority. Do not proceed on heartbeat loss alone. Require verified successor or replacement lobby acknowledged by the original pair. For a partition keep both sides paused, prefer the existing confirmed lobby owner if still present, otherwise designate the prior guest as replacement host. Rotate epoch once, reject delayed commands and rebuild mappings without changing twin ownership.
- [ ] **Step 5:** Transfer full live state, wait for both acknowledgements, then remove only recovery holds. Assert previous manual pause persists. Test either side lost, repeated losses, loading abort, third user, delayed original host packets, transport recreation and rejoin during a boss attack. Verify AI runs on exactly one side after promotion.
- [ ] **Step 6:** For a drop before the first periodic capture, keep the initial loading snapshot as revision zero. Verify rejoin with a fresh process and no local save, reject a forged member, then run one restored attack to completion. Re-enabling simulation must resume current state without replaying enter().
- [ ] **Step 7: Verify** `Invoke-CoopCase Migration`. Expected: `PASS Migration` with no script errors.
- [ ] **Step 8: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Resume the same run after either participant disconnects" -m "Preserve twin identity and validate successor and epoch before handing off authority."
```

### Task 21: Exercise failures and document the integration contract

**Files:**
- Create: `Scripts/UserInterface/NetworkDiagnostics.gd`, `Scenes/UserInterface/Menu/NetworkDiagnostics.tscn`, `docs/architecture/networking.md`
- Modify: `Tools/Coop/FakeProvider.gd`, `Scripts/Network/{NetworkSession,ReplicationManager}.gd`, `Scenes/World/Maps/World.tscn`, `docs/README.md`, `docs/design/{players,ui,saving}.md`, `docs/open-questions.md`
- Test: `Tools/Coop/Diagnostics.gd`

**Interfaces:**
- Consumes: `Task 3 flush() -> void, Task 9 accept(epoch: int, source: String, stream: String, sequence: int) -> bool, Task 19 digest(data: Dictionary) -> String, Task 20 resume(epoch: int) -> bool`
- Produces: `FakeProvider.impair(rttMs: int, lossPercent: int, jitterMs: int, seedValue: int) -> void, advance(ms: int) -> void, NetworkSession.metrics() -> Dictionary`

- [ ] **Step 1: Write the failing Diagnostics case**

Use paired endpoints a/b, inbox as in Provider. Run the entire matrix below. Check counters against known sizes and deadlines.

```gdscript
a.impair(250,5,20,42)
a.sendReliable(PackedByteArray([1]))
a.advance(50)
assert(inbox.is_empty())
a.advance(2000)
assert(inbox.size() == 1)
```

- [ ] **Step 2: Run** `Invoke-CoopCase Diagnostics`. Expected: FAIL on missing impair.
- [ ] **Step 3:** Schedule deterministic jitter, loss and reordering for disposable frames and ordered delay/retransmission for reliable packets. Add a debug-build-only overlay with measured RTT, bytes/s, packets/s, entity counts, world authority, generation and divergence count. Do not expose backend identifiers in release UI.
- [ ] **Step 4:** Run the full offline and live checks below. Record measured results in docs/architecture/networking.md separately from unrun gates. Fix regressions with failing cases before declaring release readiness. Document provider extension, authority rules, reliable operations, adding synchronized actors and objects, persistence and recovery. Update current World references and agreed UI/controls, leaving unrelated open questions intact.
- [ ] **Step 5: Verify** `Invoke-CoopCase Diagnostics`. Expected: `PASS Diagnostics` with no script errors.
- [ ] **Step 6: Commit** after staging the listed changes and checking the diff.

```powershell
git commit -m "Verify degraded connections and document multiplayer ownership" -m "Exercise packet faults and explain extension points for future gameplay changes."
```

## Release checks for Task 21

Run the offline suite from the repository root with the preflight function. Use the existing editor and isolated user data for tests. Never overwrite real slot directories. Each runner case must print its exact PASS line with no script errors. Launch the main scene and direct World separately for 300 frames each and check the same error conditions.

```powershell
& $godot --headless --path . --import
'Seats','Bindings','Provider','SteamAdapter','Lobby','Menu','Registry','Loading','Frames','Twins','Enemies','Combat','Transactions','Interactions','Pause','Checkpoints','Slots','SaveUI','Recovery','Migration','Diagnostics' | ForEach-Object { Invoke-CoopCase $_ }
& $godot --headless --path . --quit-after 300 2>&1
& $godot --headless --path . res://Scenes/World/Maps/World.tscn --quit-after 300 2>&1
git diff --check
git status --short
```

**Steam probe for Task 4 and release.** On two authorized machines with distinct Steam accounts and identical builds, start the interactive probe below. Host creates a private two-seat lobby. Joiner accepts an invite via overlay. Each sends numbered reliable and disposable messages in both directions. Display actual peer IDs locally, lobby callbacks, received counts and ordering. Repeat with the game closed on the joiner, then exchange roles. Verify privacy changes and lobby owner transfer independently of packet delivery. Do not send unsolicited invites. If the required accounts or App ID are unavailable, record the missing evidence and continue offline checks. Never mark Steam integration verified from a fake provider.

```powershell
& $godot --path . res://Tools/Coop/SteamProbe.tscn
```

**End-to-end acceptance.** Launch both clients normally with `& $godot --path .`. Run every row in the spec's real Steam integration table with each host/twin permutation. Confirm the local lobby works with Steam closed. Exercise switching empty lobbies, pending requests, invalid content, simultaneous cursor movement, remote redirected block and both directions of reconnect. Check physical edge collisions at 640 × 360 and scaled windows. Record two-client state digests after settling, no duplicate rewards or remaining remote input, and one AI owner.

**Fault matrix.** In Diagnostics run a deterministic pair at every combination of RTT 0, 50, 100, 150, 250 ms and loss 0, 1, 3, 5 percent. Run once with zero jitter and again with ±20 ms jitter and packet reordering. At each setting exchange motion, simultaneous chest requests and pause/resume for 30 simulated seconds, drain reliable traffic and assert matching world digests and exactly one reward. Exercise interruption in loading, combat, pause, inventory, travel and recovery separately. Repeat with real Steam client shutdown and network interruption on authorized test machines. Record peak bandwidth, timing, recovery and failures in the test report. Tune only with measurements.
