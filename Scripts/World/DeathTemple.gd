extends Node2D
## Standalone architectural preview. Depth selection does not change campaign progress.

## Three rooms per preview step demonstrate nested escapes; campaign death rules remain open.
@export_range(1, 12) var previewDeath := 1
## Recorded at authoring time so the five-times scale remains reviewable.
@export var jungleFloorCells := 1375
## The saved floor count excludes solid plinth cells.
@export var templeFloorCells := 0
## Saved centers preserve the exit-to-depth ordering across editor and play previews.
@export var roomCenters := PackedVector2Array()

@onready var first: Player = $"2DObjects/Players/Sword"
@onready var second: Player = $"2DObjects/Players/Mage"
@onready var camera: AutoCamera = $"2DObjects/AutoCamera"
@onready var status: Label = $HUD/Status
@onready var exitDetector: PropertyDetectingPlayer = $"2DObjects/ReturnSanctuary/ExitDetector"
@onready var stranger: Npc = $"2DObjects/ReturnSanctuary/Bob"
@onready var encounters: DeathTempleEncounters = $Encounters
var finished := false
var overview := false

func _enter_tree() -> void:
	# This F6 map is an isolated layout preview, not a dungeon-to-underworld transition.
	GlobalStates.session = GameSession.new()
	GlobalStates.session.currentDungeon = "DeathTemple"

func _ready() -> void:
	exitDetector.bothPlayersAreNowIn.connect(_onExitReached)
	startPreview(previewDeath)

## Preview a deeper start without unlocking or changing any room or enemy tier.
func startPreview(death: int) -> void:
	encounters.beginReset()
	stranger.endConversation()
	if overview:
		_setOverview(false)
	previewDeath = clampi(death, 1, $SpawnPoints.get_child_count())
	finished = false
	var point: Marker2D = $SpawnPoints.get_node("Death%02d" % previewDeath)
	for player: Player in [first, second]:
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
	finished = true

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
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
	stranger.endConversation()
	overview = enabled
	encounters.setPaused(&"overview", enabled)
	camera.set_physics_process(not enabled)
	camera.get_node("CameraBorder").process_mode = Node.PROCESS_MODE_DISABLED if enabled else Node.PROCESS_MODE_INHERIT
	if enabled:
		var tiles: TileMapLayer = $TileMap
		var bounds := tiles.get_used_rect()
		var dimensions := Vector2(bounds.size * 64) + Vector2(128, 128)
		var zoom := minf(get_viewport_rect().size.x / dimensions.x, get_viewport_rect().size.y / dimensions.y)
		camera.camera.zoom = Vector2.ONE * zoom
		camera.global_position = Vector2(bounds.position * 64) + Vector2(bounds.size * 64) / 2.0
	else:
		camera.camera.zoom = Vector2.ONE
		camera.snapToPlayers()
	camera.updateBorders()

func _process(_delta: float) -> void:
	var roomName := GlobalStates.session.currentRoom.trim_prefix("Temple")
	var section := "Last Light"
	if not GlobalStates.session.currentRoom.is_empty():
		var room := $"2DObjects/Rooms".get_node_or_null(NodePath(GlobalStates.session.currentRoom))
		if room != null:
			roomName = room.get_meta("displayName", roomName)
			section = room.get_meta("section", section)
	status.text = "%s  ·  %s\nPreview death %d  ·  Start: room %d\n%s" % [section.to_upper(), roomName, previewDeath, previewDeath * 3, "Exit reached · R to repeat" if finished else "Reach the return gate together"]
