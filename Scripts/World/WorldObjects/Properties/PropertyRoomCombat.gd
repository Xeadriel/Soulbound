class_name PropertyRoomCombat extends Node
## Gives a room independent control of its timed reinforcements during travel and dialogue.

## Wait for the map used by this room before admitting enemies.
@export var navigation: EnemyNavigation
## Share pauses only with rooms participating in the same encounter.
@export var combat: CombatSuspension

var _spawners: Array[EnemySpawner] = []
var _resetGeneration := 0

func _ready() -> void:
	for child in get_parent().get_children():
		if child is EnemySpawner:
			_spawners.append(child)
			child.setSuspended(&"navigation", true)
			child.enemySpawned.connect(combat.hold)
	combat.suspensionChanged.connect(_onSuspensionChanged)
	navigation.bake_finished.connect(_onNavigationBaked, CONNECT_ONE_SHOT)

func _onNavigationBaked() -> void:
	# NavigationServer synchronizes the baked mesh on subsequent physics ticks.
	await get_tree().physics_frame
	await get_tree().physics_frame
	for spawner in _spawners:
		spawner.setSuspended(&"navigation", false)
		spawner.refreshActivity()

func _onSuspensionChanged(suspended: bool) -> void:
	for spawner in _spawners:
		spawner.setSuspended(&"combat", suspended)
		if suspended:
			for enemy in spawner.ownedEnemies():
				combat.hold(enemy)

## Clear old warnings and enemies before travel, even on a retry in the same room.
func beginReset() -> void:
	_resetGeneration += 1
	for spawner in _spawners:
		spawner.setSuspended(&"reset", true)
		spawner.stop(true)

## Occupancy reports can lag behind a teleport, or stay unchanged across a retry.
func endReset() -> void:
	var generation := _resetGeneration
	await get_tree().physics_frame
	await get_tree().physics_frame
	if generation != _resetGeneration:
		return
	for spawner in _spawners:
		spawner.setSuspended(&"reset", false)
		spawner.refreshActivity()
