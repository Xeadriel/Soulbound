extends Control

var _available := false
var _refreshAt := 0
var _lobby
var _friends: Array[Dictionary] = []

func _ready() -> void:
	NetworkSession.changed.connect(refresh)
	NetworkSession.error.connect(_error)
	NetworkSession.startRequested.connect(_start)
	if not NetworkSession.provider:
		NetworkSession.attach(SteamNetworkProvider.new())
	%LocalGame.pressed.connect(NetworkSession.localGame)
	%StartGame.pressed.connect(_host)
	%Retry.pressed.connect(_initialize)
	%JoinFriend.item_selected.connect(_join)
	_initialize()

func _initialize() -> void:
	_available = NetworkSession.provider.initialize() == OK
	%Status.text = "Steam connected" if _available else "Steam unavailable. Check your client and App ID."
	%Retry.visible = not _available
	%StartGame.disabled = not _available
	refresh()
	if _available:
		%StartGame.grab_focus()
	else:
		%LocalGame.grab_focus()

func _host() -> void:
	if NetworkSession.host() != OK:
		_error("Could not host. Check Steam and retry.")

func _error(reason: String) -> void:
	%Status.text = reason

func _join(index: int) -> void:
	if index > 0:
		NetworkSession.join(_friends[index-1].lobby)

func _process(_delta: float) -> void:
	if _available and %Home.visible and Time.get_ticks_msec() >= _refreshAt:
		_refreshAt = Time.get_ticks_msec()+3000
		if not %JoinFriend.get_popup().visible:
			_friends = NetworkSession.provider.getJoinableFriends()
			%JoinFriend.clear()
			%JoinFriend.add_item("Join Friend")
			for row in _friends:
				%JoinFriend.add_item(row.name)
			%JoinFriend.visible = not _friends.is_empty()

func refresh() -> void:
	%Home.visible = NetworkSession.activeLobby().is_empty()
	if %Home.visible:
		if _lobby:
			_lobby.queue_free()
			_lobby = null
		return
	if not _lobby:
		_lobby = load("res://Scenes/UserInterface/Menu/Lobby.tscn").instantiate()
		$Center.add_child(_lobby)
	_lobby.render(NetworkSession.lobby)

func _start() -> void:
	if WorldStart.begin(NetworkSession.lobby.owners,not NetworkSession.local,{}) != OK:
		PauseCoordinator.hold(&"loading",false)
		NetworkSession.leave()
		_error("World could not be loaded.")
