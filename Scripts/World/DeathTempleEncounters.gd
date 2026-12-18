class_name DeathTempleEncounters extends Node
## Owns temple combat without pausing the host world or Bob's UI.

## Explicit room references limit encounter management to the three authored test rooms.
@export var rooms: Array[Room] = []
## Shared hunters are bound by the temple without disabling their containing world.
var players: Array[Player] = []
## Holds map-local attacks; shared hunters' effects are tracked separately in the host.
@export var projectilesRoot: Node2D
## The first spawn must wait for this region, even if another map already has navigation.
@export var navigation: EnemyNavigation
## Conversation signals keep pause ownership separate from the dialogue's input handling.
@export var npc: Npc

var navigationReady := false
var _spawners: Array[EnemySpawner] = []
var _pauseReasons: Dictionary[StringName, bool] = {}
# A reset can free enemies while the screen fades. Keep IDs valid for iteration.
var _savedModes: Dictionary[int, int] = {}
var _resetGeneration := 0

func _ready() -> void:
	for room in rooms:
		for child in room.get_children():
			if child is EnemySpawner:
				_spawners.append(child)
				child.setSuspended(&"navigation", true)
				child.enemySpawned.connect(_onEnemySpawned)
	navigation.bake_finished.connect(_onNavigationBaked)
	if is_instance_valid(npc):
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
		for player in players:
			_freeze(player)
		_freeze(projectilesRoot)
		for effect in _playerEffects():
			_freeze(effect)
		for spawner in _spawners:
			for enemy in spawner.ownedEnemies():
				_freeze(enemy)
	else:
		_restoreModes()

func _freeze(node: Node) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion() or _savedModes.has(node.get_instance_id()):
		return
	_savedModes[node.get_instance_id()] = node.process_mode
	node.process_mode = Node.PROCESS_MODE_DISABLED

func _restoreModes() -> void:
	for id in _savedModes:
		var node := instance_from_id(id) as Node
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			node.process_mode = _savedModes[id]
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
	if is_instance_valid(npc):
		npc.endConversation()
	_resetGeneration += 1
	setPaused(&"reset", true)
	for spawner in _spawners:
		spawner.setSuspended(&"reset", true)
		spawner.stop(true)
	for player in players:
		if is_instance_valid(player):
			player.releaseGrabs()
			player.stateMachine.interrupt("StateIdle")
			player.velocity = Vector2.ZERO
			if player is Player2:
				player.heavyAttackCharges.clear()
	for effect in _playerEffects():
		effect.queue_free()
	# The live world shares its projectile container with unrelated encounters.
	if not is_instance_valid(projectilesRoot):
		return
	for effect in projectilesRoot.find_children("*", "", true, false):
		if effect is Projectile or effect is WhipAttack:
			effect.queue_free()

func _playerEffects() -> Array[Node]:
	var effects: Array[Node] = []
	# Released shots may live beside the host hunters or under its projectile root.
	for node in get_tree().root.find_children("*", "", true, false):
		if node is MagicShot and players.has(node.player):
			effects.append(node)
		elif node is WhipAttack:
			for player in players:
				if is_instance_valid(player) and node.playerIndex == player.playerIndex:
					effects.append(node)
					break
	return effects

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
