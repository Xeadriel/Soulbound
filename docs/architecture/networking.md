# Co-op architecture

## Running a session

Use Godot 4.4 with the GodotSteam MultiplayerPeer module for online testing. The inspected module reports 4.12. Configure the game's Steam App ID through Steam launch or the project setting `steam/initialization/app_id`. Local Game and direct World launches require no Steam account. For local twin selection use the participant's left/right actions and interact to confirm, or use the on-screen buttons. In online play use Player 1 actions on each computer. F3 in a debug online World shows combined traffic, measured round trip time, entity count, authority, generation and repair requests.

## Playtest logs

This playtest build enables `logNetwork` in `Scripts/Network/NetworkProvider.gd`. Each process prints the path to its own `user://network-*.log` file. On Windows look in `%APPDATA%\Godot\app_userdata\Soulbound`, one level above the engine's `logs` directory. Share both files manually with the approximate time of the issue and who hosted. UTC timestamps and elapsed milliseconds accompany connection events and one-second gameplay summaries. Traffic combines both directions. No packet bodies or Steam identities are recorded. Set the flag to false after testing. Files remain local until removed.

## Boundaries

GameSessionController maps a participant to a twin independently of the input profile. The local game owns both twins. NetworkSession runs while paused and accepts one remote participant. A NetworkProvider implementation owns discovery, invitations, connection lifecycle and packet delivery. Supply a new provider to NetworkSession.attach in the startup UI. Keep platform identifiers opaque strings and obtain the sender from the transport. SteamNetworkProvider polls Steam callbacks and MultiplayerPeer directly. Do not assign the same peer to a second poller.

The lobby owner orders selections and readiness. Members must choose distinct twins. A new choice or save invalidates readiness. WorldStart creates one GameSession before loading World. PauseCoordinator composes manual, loading, saving and disconnect holds. Navigation baking and network callbacks must continue while paused.

## Extending the world

Add a new authored type to NetworkEntities on its shared scene or base script. Existing Enemy and WorldObject descendants inherit membership. Chain inherited tree callbacks. Both registries assign IDs once in group order under the world root. The twins use 1 and 2. Compare the digest before applying state. Use registry.allocate for dynamic entities and preserve author counters and retired IDs. Extend the explicit scene allowlist in EnemyReplica or ProjectileReplica for new runtime types. Never load a remote filename.

For interactive objects, implement captureLive and applyLive without repeating rewards. Route actions through WorldTransactions and validate the sender, target and action before changing shared state. Implement captureProgress only for permanent changes. See [saving](../design/saving.md) for path migrations. Attach new shared flags to GameSession. New state machines need explicit capture and restore for non-scalar timers, references and side effects. Test promotion without replaying enter.

## Authority and traffic

The host owns AI, waves, enemy health and shared objects. Each twin resolves outgoing contact, incoming damage and defensive effects on its own machine. Distinct defenders may both observe one shot. Camera and edge collision run locally. Send reliable actions for lifecycle, damage, ownership, pause and transactions. Send disposable sequenced samples for poses, enemy motion and projectile correction at 30, 15 and 10 Hz. ReplicationManager filters stale epochs and keeps reliable ordering separate from pose streams.

The host transmits live snapshots every two seconds and compares shared digests every five seconds. SnapshotBuffer retains a complete transfer while collecting another. A guest that loses the host pauses, promotes its current replica, saves checkpoint progress locally and waits for platform ownership before rebuilding a private lobby. Only the original partner may resume that run. Events that never arrived cannot be reconstructed.

## Verification

Run the named cases and smoke commands in the [implementation plan](../superpowers/plans/2026-12-18-online-coop.md). The editor's command line may exit successfully after a script error. Require the exact PASS line and inspect script errors. The Slots case uses disposable storage and needs filesystem rename permission.

The deterministic transport case covers 40 combinations of simulated RTT (0, 50, 100, 150, 250 ms), loss (0, 1, 3, 5 percent) and jitter (0, 20 ms). It checks 30 ordered events interspersed with 900 disposable packets per combination. Both sides request the same chest while the simulated guest also requests pause and resume. Each run checks one key reward, ordered menu changes and a matching digest of the final shared state copied to the guest. Two paired sessions exercise lobby handshake, selection and readiness. A simulated guest also acknowledges World loading and checks that the host sends movement only for the selected mage. This measures the test transport only.

**Open integration checks** require two Steam accounts. Use Tools/Coop/SteamProbe.tscn and the plan's acceptance matrix to check invitations, peer delivery, real traffic, both role permutations, live combat, interruption and recovery. No real Steam bandwidth, latency or migration result is recorded yet.

On 19 December 2026 the 21 headless cases passed, and the main menu and World each completed a 300-frame smoke run with no script errors. These checks cover selected behavior within each task. They do not prove every live acceptance scenario.
