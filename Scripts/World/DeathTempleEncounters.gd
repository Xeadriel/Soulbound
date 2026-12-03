class_name DeathTempleEncounters extends Node
## Owns the temple preview's combat lifecycle without pausing unrelated maps or Bob's UI.

## Explicit room references limit encounter management to the three authored test rooms.
@export var rooms: Array[Room] = []
## Disabling this container also holds grab damage, whips and charged shots.
@export var playersRoot: Node2D
## Light shots must use this map's root so pause and reset cover every temple attack.
@export var projectilesRoot: Node2D
## The first spawn must wait for this region, even if another map already has navigation.
@export var navigation: EnemyNavigation
## Conversation signals keep pause ownership separate from the dialogue's input handling.
@export var npc: Npc

var navigationReady := false
var _spawners: Array[EnemySpawner] = []
var _pauseReasons: Dictionary[StringName, bool] = {}
var _savedModes: Dictionary[Node, int] = {}
var _resetGeneration := 0

func _ready() -> void:
	for room in rooms:
		for child in room.get_children():
			if child is EnemySpawner:
				_spawners.append(child)
				child.setSuspended(&"navigation", true)
				child.enemySpawned.connect(_onEnemySpawned)
	navigation.bake_finished.connect(_onNavigationBaked)
	npc.conversation.conversationStarted.connect(_onConversationStarted)
	npc.conversation.conversationFinished.connect(_onConversationFinished)

func _onNavigationBaked() -> void:
	if navigationReady:
		return
	# NavigationServer synchronizes regions on physics ticks after bake_finished.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree() or navigationReady:
		return
	navigationReady = true
	for spawner in _spawners:
		spawner.setSuspended(&"navigation", false)
		spawner.refreshActivity()

## Reasons are independent: leaving overview cannot resume an active conversation.
func setPaused(reason: StringName, paused: bool) -> void:
	if paused:
		_pauseReasons[reason] = true
	else:
		_pauseReasons.erase(reason)
	var suspended := not _pauseReasons.is_empty()
	for spawner in _spawners:
		spawner.setSuspended(&"combat", suspended)
	if suspended:
		_freeze(playersRoot)
		_freeze(projectilesRoot)
		for spawner in _spawners:
			for enemy in spawner.ownedEnemies():
				_freeze(enemy)
	else:
		_restoreModes()

func _freeze(node: Node) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion() or _savedModes.has(node):
		return
	_savedModes[node] = node.process_mode
	node.process_mode = Node.PROCESS_MODE_DISABLED

func _restoreModes() -> void:
	for node in _savedModes:
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			node.process_mode = _savedModes[node]
	_savedModes.clear()

func _onEnemySpawned(enemy: Enemy) -> void:
	if not _pauseReasons.is_empty():
		_freeze(enemy)

func _onConversationStarted() -> void:
	setPaused(&"dialogue", true)

func _onConversationFinished() -> void:
	setPaused(&"dialogue", false)

## Cancel old warnings and attacks before the map teleports the hunters.
func beginReset() -> void:
	_resetGeneration += 1
	setPaused(&"reset", true)
	for spawner in _spawners:
		spawner.setSuspended(&"reset", true)
		spawner.stop(true)
	for player in playersRoot.get_children():
		if player is Player:
			player.releaseGrabs()
			player.stateMachine.interrupt("StateIdle")
			player.velocity = Vector2.ZERO
			if player is Player2:
				player.heavyAttackCharges.clear()
	for root in [playersRoot, projectilesRoot]:
		for effect in root.find_children("*", "", true, false):
			if effect is Projectile or effect is WhipAttack:
				effect.queue_free()

## Refresh after overlaps settle; a reset inside the same room may emit no entry signal.
func endReset() -> void:
	setPaused(&"reset", false)
	var generation := _resetGeneration
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree() or generation != _resetGeneration:
		return
	for spawner in _spawners:
		spawner.setSuspended(&"reset", false)
		spawner.refreshActivity()

func _exit_tree() -> void:
	_restoreModes()
