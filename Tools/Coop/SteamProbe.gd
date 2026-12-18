extends VBoxContainer

var peer := SteamNetworkProvider.new()
var count := 0

func _ready() -> void:
	add_child(peer)
	peer.invited.connect(peer.joinLobby)
	peer.joined.connect(func(id,host): print("Lobby ",id," host ",host))
	peer.received.connect(func(id,data): print("Received ",id," ",data.get_string_from_utf8()))
	peer.membersChanged.connect(func(ids): print("Members ",ids))
	peer.failed.connect(func(reason): print(reason))
	print("Steam init ",peer.initialize())
	for action in ["createLobby","openInviteOverlay","sendReliable","sendUnreliable","leaveLobby"]:
		var button := Button.new()
		button.text = action
		button.pressed.connect(_invoke.bind(action))
		add_child(button)

func _invoke(action: String) -> void:
	if action.begins_with("send"):
		count += 1
		print(peer.call(action,str(count).to_utf8_buffer()))
	else:
		print(peer.call(action))
