extends Node

func run() -> void:
	assert(SteamNetworkProvider.launchLobby(["+connect_lobby","123"]) == "123")
	assert(SteamNetworkProvider.launchLobby(["+connect_lobby","-1"]) == "")
	assert(SteamNetworkProvider.initArgs(480) == [false,480,false])
	var provider = SteamNetworkProvider.new()
	assert(provider.sendReliable(PackedByteArray()) != OK)
	provider.shutdown()
	provider.free()
	print("PASS SteamAdapter")
