extends CanvasLayer

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	$Panel/Actions/Invite.pressed.connect(_invite)
	$Panel/Actions/Exit.pressed.connect(_exit)
	$Panel/Actions/Retry.pressed.connect(NetworkSession.recovery.save)
	$Panel/Actions/Invite.grab_focus()

func _invite() -> void:
	if NetworkSession.provider.invitePlayer(NetworkSession.recovery.missing) != OK:
		NetworkSession.provider.openInviteOverlay()

func _process(_delta: float) -> void:
	var recovery := NetworkSession.recovery
	if not recovery.active:
		queue_free()
		return
	$Panel/Actions/Retry.visible = recovery.saveFailed
	$Panel/Actions/Invite.disabled = not recovery.confirmed or not NetworkSession.activeLobby()

func _exit() -> void:
	NetworkSession.leave()
	GameSessionController.endSession()
	PauseCoordinator.reset()
	ReplicationManager.live = false
	get_tree().change_scene_to_file("res://Scenes/UserInterface/Menu/MainMenu.tscn")
