extends Node

class TestPeer:
	var lobby := 41
	var state := 3
	func poll(): pass
	func get_state(): return state
	func get_lobby_id(): return lobby
	func get_available_packet_count(): return 0
	func close(): pass

class TestSteam:
	func run_callbacks(): pass
	func getLobbyOwner(_id): return 12
	func getSteamID(): return 13
	func leaveLobby(_id): pass

func run() -> void:
	assert(SteamNetworkProvider.launchLobby(["+connect_lobby","123"]) == "123")
	assert(SteamNetworkProvider.launchLobby(["+connect_lobby","-1"]) == "")
	assert(SteamNetworkProvider.initArgs(480) == [false,480,false])
	var provider = SteamNetworkProvider.new()
	provider.logNetwork = true
	assert(provider.sendReliable(PackedByteArray()) != OK)
	var joins := []
	var failures := []
	provider.joined.connect(func(id,owner): joins.append([id,owner]))
	provider.failed.connect(func(reason): failures.append(reason))
	provider._steam = TestSteam.new()
	provider._peer = TestPeer.new()
	provider._expected = 42
	provider._deadline = Time.get_ticks_msec()+15000
	provider._refresh = provider._deadline
	provider._process(0)
	assert(joins.is_empty())
	provider._peer.state = 4
	provider._process(0)
	assert(joins.is_empty())
	provider._peer.lobby = 42
	provider._process(0)
	provider._process(0)
	assert(joins == [["42","12"]] and provider._deadline == 0)
	provider.leaveLobby()
	provider._peer = TestPeer.new()
	provider._expected = 43
	provider._deadline = Time.get_ticks_msec()+15000
	provider._steamJoined(42,0,false,2)
	provider._process(0)
	assert(failures.is_empty())
	provider._steamJoined(43,0,false,4)
	provider._process(0)
	assert(failures.size() == 1 and "full" in failures[0])
	assert(not provider.logPath.is_empty())
	var trace = FileAccess.get_file_as_string(provider.logPath)
	assert("Peer confirmed requested lobby" in trace and "Steam join response=4" in trace)
	provider._steam = null
	provider.shutdown()
	provider.free()
	print("PASS SteamAdapter")
