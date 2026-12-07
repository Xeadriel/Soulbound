extends Node2D
## Reusable temple map. The containing world owns the hunters, camera and game session.

## The host decides how reaching the gate changes maps or revives the hunters.
signal exitReached

## Optional explicit references; empty uses the host's Players group after scene setup.
@export var players: Array[Player] = []
## Optional shared camera for deliberate preview teleports and overview.
@export var camera: AutoCamera
## The live world paints the temple in its shared TileMap; the reference scene has a child layer.
@export var tileMapLayer: TileMapLayer
## Limits the temple overview to its cells when the TileMap also contains other areas.
@export var tileBounds := Rect2i()
## Authoring shortcuts are opt-in so an instance cannot intercept the host's controls.
@export var enablePreviewControls := false
## Three rooms per preview step demonstrate nested escapes; campaign death rules remain open.
@export_range(1, 12) var previewDeath := 1
## Recorded at authoring time so the five-times scale remains reviewable.
@export var jungleFloorCells := 1375
## The saved floor count excludes solid plinth cells.
@export var templeFloorCells := 0
## Saved centers preserve the exit-to-depth ordering across editor and play previews.
@export var roomCenters := PackedVector2Array()

@onready var status: Label = $HUD/Status
@onready var exitDetector: PropertyDetectingPlayer = $"2DObjects/ReturnSanctuary/ExitDetector"
@onready var stranger: Npc = $"2DObjects/ReturnSanctuary/Bob"
@onready var encounters: DeathTempleEncounters = $Encounters
var finished := false
var overview := false
var _usesHostPlayers := false
var _rooms: Array[Room] = []
var _cameraZoom := Vector2.ONE
var _cameraProcessing := true
var _borderMode: ProcessMode

func _ready() -> void:
	if tileMapLayer == null:
		tileMapLayer = get_node_or_null("TileMap") as TileMapLayer
	_usesHostPlayers = players.is_empty()
	$HUD.hide()
	set_process_unhandled_key_input(enablePreviewControls)
	exitDetector.bothPlayersAreNowIn.connect(_onExitReached)
	exitDetector.bothPlayersAreNowOut.connect(_onExitLeft)
	for room: Room in $"2DObjects/Rooms".get_children():
		_rooms.append(room)
		room.occupancyChanged.connect(_onOccupancyChanged)
	# A sibling host may add its hunters after this instance enters the tree.
	bindHost.call_deferred()

## Rebind after spawning/replacing shared hunters; never teleports them or resets inventory.
func bindHost() -> void:
	players = players.filter(func(player: Player): return is_instance_valid(player) and not player.is_queued_for_deletion())
	if _usesHostPlayers:
		players.clear()
		for player in get_tree().get_nodes_in_group("Players"):
			if player is Player and not player.is_queued_for_deletion():
				players.append(player)
	if not is_instance_valid(camera):
		var activeCamera := get_viewport().get_camera_2d()
		if activeCamera != null:
			camera = activeCamera.get_parent() as AutoCamera
	stranger.players.assign(players)
	encounters.players.assign(players)

func _onOccupancyChanged(occupied: bool) -> void:
	if occupied:
		bindHost()

## Preview a deeper start explicitly, without unlocking rooms or changing campaign progress.
func startPreview(death: int) -> void:
	bindHost()
	if players.is_empty() or not is_instance_valid(camera):
		return
	encounters.beginReset()
	stranger.endConversation()
	if overview:
		_setOverview(false)
	previewDeath = clampi(death, 1, $SpawnPoints.get_child_count())
	finished = false
	var point: Marker2D = $SpawnPoints.get_node("Death%02d" % previewDeath)
	for player in players:
		player.releaseGrabs()
		player.hp = player.maxHp
		player.velocity = Vector2.ZERO
		player.global_position = point.global_position + Vector2(0, -32 if player.playerIndex == 0 else 32)
	camera.snapToPlayers()
	# Area overlap reports arrive on physics ticks; never carry them across a teleport.
	exitDetector.isPlayer1Inside = false
	exitDetector.isPlayer2Inside = false
	encounters.endReset()

func _onExitReached() -> void:
	if not finished:
		finished = true
		exitReached.emit()

func _onExitLeft() -> void:
	finished = false

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if not overview and not _hasPlayersInside():
		return
	match event.physical_keycode:
		KEY_PAGEDOWN:
			startPreview(previewDeath + 1)
		KEY_PAGEUP:
			startPreview(previewDeath - 1)
		KEY_R:
			startPreview(previewDeath)
		KEY_HOME:
			startPreview(1)
		KEY_END:
			startPreview($SpawnPoints.get_child_count())
		KEY_M:
			_setOverview(not overview)

func _setOverview(enabled: bool) -> void:
	if not is_instance_valid(camera) or enabled == overview:
		return
	stranger.endConversation()
	overview = enabled
	encounters.setPaused(&"overview", enabled)
	if enabled:
		_cameraZoom = camera.camera.zoom
		_cameraProcessing = camera.is_physics_processing()
		_borderMode = camera.get_node("CameraBorder").process_mode
		camera.set_physics_process(false)
		camera.get_node("CameraBorder").process_mode = Node.PROCESS_MODE_DISABLED
		var tiles := tileMapLayer
		var bounds := tileBounds if tileBounds.has_area() else tiles.get_used_rect()
		var dimensions := Vector2(bounds.size * tiles.tile_set.tile_size) * tiles.global_scale.abs() + Vector2(128, 128)
		var zoom := minf(get_viewport_rect().size.x / dimensions.x, get_viewport_rect().size.y / dimensions.y)
		camera.camera.zoom = Vector2.ONE * zoom
		camera.global_position = tiles.to_global(tiles.map_to_local(bounds.position) + Vector2((bounds.size - Vector2i.ONE) * tiles.tile_set.tile_size) / 2.0)
	else:
		_restoreCamera()
	camera.updateBorders()

func _restoreCamera() -> void:
	camera.camera.zoom = _cameraZoom
	camera.set_physics_process(_cameraProcessing)
	camera.get_node("CameraBorder").process_mode = _borderMode
	camera.snapToPlayers()
	camera.updateBorders()

func _hasPlayersInside() -> bool:
	for room in _rooms:
		if room.isOccupied():
			return true
	return false

func _process(_delta: float) -> void:
	$HUD.visible = enablePreviewControls and (overview or _hasPlayersInside())
	if not $HUD.visible or GlobalStates.session == null:
		return
	var roomName := GlobalStates.session.currentRoom.trim_prefix("Temple")
	var section := "Last Light"
	var room := $"2DObjects/Rooms".get_node_or_null(NodePath(GlobalStates.session.currentRoom))
	if room != null:
		roomName = room.get_meta("displayName", roomName)
		section = room.get_meta("section", section)
	status.text = "%s  ·  %s\nPreview death %d  ·  Start: room %d\n%s" % [section.to_upper(), roomName, previewDeath, previewDeath * 3, "Exit reached · R to repeat" if finished else "Reach the return gate together"]

func _exit_tree() -> void:
	if overview and is_instance_valid(camera):
		_restoreCamera()
