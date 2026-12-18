class_name EnemySpawner extends Node2D
## Timed room refills. Legacy rooms count all sacrifice-eligible minions; spirit
## encounters opt into independent ownership, shared safe points and suspendable warnings.

signal enemySpawned(enemy: Enemy)

## Scenes to spawn, one picked at random per spawn.
@export var enemyScenes : Array[PackedScene] = []
## Shared editor markers let two species use the same locations. Empty uses Marker2D children.
@export var spawnPoints: Array[Marker2D] = []
## Keeps species caps independent without changing the miniboss's room-minion rules.
@export var countOwnedEnemies := false
## Empty rooms keep existing enemies but stop producing reinforcements.
@export var pauseWhenRoomEmpty := false
## Maximum owned enemies or room minions, including pending warnings.
@export var maxAlive := 4
## Wait before the first spawn once the room wakes up, in seconds.
@export var initialDelay := 8.0
## Wait between spawns in seconds, from an empty room (min) to one below the cap (max).
## An emptied room refills sooner than a nearly full one tops up.
@export var minInterval := 8.0
@export var maxInterval := 18.0
## Random amount added to or taken from every wait, so spawns don't feel like clockwork.
@export var intervalJitter := 3.0
## Spawn points closer than this to a player are skipped.
@export var minPlayerDistance := 125.0
## Spawn points closer than this to a minion are skipped.
@export var minEnemyDistance := 50.0
## How long the warning shows at the spawn point before the enemy appears. 0 disables it.
@export var warningTime := 0.75
## Blinks at the spawn point during the warning. Without one there is only the delay.
@export var warningTexture : Texture2D

## How often a full room (or one with no usable spawn point) is checked again, in seconds.
const RECHECK_INTERVAL := 1.0
const RESERVATION_GROUP := &"enemySpawnReservations"

var _room : Room
var _points : Array[Marker2D] = []
var _timer : Timer
var _running := false
var _owned: Array[Enemy] = []
var _warnings: Dictionary[int, Dictionary] = {}
var _nextWarningId := 0
var _generation := 0
var _suspensions: Dictionary[StringName, bool] = {}
var _baseProcessMode: ProcessMode
var _footprints: Dictionary[PackedScene, Array] = {}
## False while the room is full. When a slot frees up, the spawner first waits a
## whole interval, so killing a minion does not bring a new one a second later.
var _spawnDue := false
## Spawns whose warning is still showing. They count toward the cap.
var _pendingSpawns: int:
	get:
		return _warnings.size()

func _ready() -> void:
	assert(not enemyScenes.is_empty(), "EnemySpawner needs at least one enemy scene")
	_baseProcessMode = process_mode
	_points.assign(spawnPoints)
	if _points.is_empty():
		for child in get_children():
			if child is Marker2D:
				_points.append(child)
	assert(not _points.is_empty(), "EnemySpawner needs Marker2D children as spawn points")

	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_onTimerTimeout)
	add_child(_timer)

	_room = Room.containing(self)
	assert(_room != null, "EnemySpawner has to be inside a Room")
	if countOwnedEnemies:
		for scene in enemyScenes:
			_cacheFootprints(scene)
	if pauseWhenRoomEmpty:
		_room.occupancyChanged.connect(_onOccupancyChanged)
		setSuspended(&"empty", not _room.isOccupied())
	if _room.isAwake:
		start()
	else:
		_room.awakened.connect(start, CONNECT_ONE_SHOT)
	process_mode = _baseProcessMode if _suspensions.is_empty() else Node.PROCESS_MODE_DISABLED

func start() -> void:
	if _running or not GameSessionController.isWorldAuthority():
		return
	_running = true
	_spawnDue = true
	_timer.start(maxf(initialDelay, 0.001))

## Independent reasons prevent closing dialogue from waking an empty room's timers.
func setSuspended(reason: StringName, suspended: bool) -> void:
	if suspended:
		_suspensions[reason] = true
	else:
		_suspensions.erase(reason)
	if is_node_ready():
		process_mode = _baseProcessMode if _suspensions.is_empty() else Node.PROCESS_MODE_DISABLED

## Explicitly re-arms a preview even if Room.awakened already fired on an earlier run.
func refreshActivity() -> void:
	if pauseWhenRoomEmpty:
		_onOccupancyChanged(_room.isOccupied())

func _onOccupancyChanged(occupied: bool) -> void:
	setSuspended(&"empty", not occupied)
	if occupied:
		start()

## Owned enemies remain counted while following a hunter into a different room.
func ownedEnemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for enemy in _owned:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.hp > 0:
			result.append(enemy)
	_owned = result
	return result

## Stops warnings and production; optionally kills owned enemies or legacy room minions.
func stop(killRemaining := false) -> void:
	_running = false
	_timer.stop()
	_generation += 1
	for pending in _warnings.values():
		pending.node.queue_free()
	_warnings.clear()
	if killRemaining:
		var enemies := ownedEnemies() if countOwnedEnemies else _room.minionEnemies()
		for enemy in enemies:
			enemy.takeDamage(9999)

func _aliveCount() -> int:
	return (ownedEnemies().size() if countOwnedEnemies else _room.minionEnemies().size()) + _pendingSpawns

func _onTimerTimeout() -> void:
	if not _running or not _suspensions.is_empty():
		return
	if _aliveCount() >= maxAlive:
		_spawnDue = false
		_timer.start(RECHECK_INTERVAL)
		return
	if not _spawnDue:
		# a slot just freed up: wait an interval before filling it
		_spawnDue = true
		_timer.start(_nextInterval())
		return

	var scene: PackedScene = enemyScenes.pick_random()
	var point := _pickSpawnPoint(scene)
	if point == null:
		_timer.start(RECHECK_INTERVAL)
		return
	_spawnAt(point.global_position, scene)
	_timer.start(_nextInterval())

func _nextInterval() -> float:
	var fill := clampf(float(_aliveCount()) / maxi(maxAlive, 1), 0.0, 1.0)
	var wait := lerpf(minInterval, maxInterval, fill) + randf_range(-intervalJitter, intervalJitter)
	return maxf(wait, RECHECK_INTERVAL)

## A random spawn point away from the players and the other minions, or null if there is none.
func _pickSpawnPoint(scene: PackedScene = null) -> Marker2D:
	if scene == null:
		scene = enemyScenes[0]
	var usable : Array[Marker2D] = []
	for point in _points:
		if is_instance_valid(point) and _isUsable(point.global_position, scene):
			usable.append(point)
	return usable.pick_random() if not usable.is_empty() else null

func _isNear(pos: Vector2, nodes: Array, distance: float) -> bool:
	for node : Node2D in nodes:
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		if node is Enemy and node.hp <= 0:
			continue
		if node.global_position.distance_to(pos) < distance:
			return true
	return false

func _isUsable(pos: Vector2, scene: PackedScene, ownWarning: Node2D = null) -> bool:
	if _isNear(pos, get_tree().get_nodes_in_group("Players"), minPlayerDistance):
		return false
	var enemies: Array = get_tree().get_nodes_in_group(Enemy.GROUP) if countOwnedEnemies else _room.minionEnemies()
	if _isNear(pos, enemies, minEnemyDistance):
		return false
	if not countOwnedEnemies:
		return true
	var reservations := get_tree().get_nodes_in_group(RESERVATION_GROUP)
	reservations.erase(ownWarning)
	if _isNear(pos, reservations, minEnemyDistance):
		return false
	for footprint: Dictionary in _footprints[scene]:
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = footprint.shape
		query.transform = Transform2D(_room.global_transform.x, _room.global_transform.y, pos) * footprint.transform
		query.collision_mask = PhysicsLayers.bit(PhysicsLayers.OBSTACLE) | PhysicsLayers.bit(PhysicsLayers.PLAYER)
		if not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			return false
	return true

func _cacheFootprints(scene: PackedScene) -> void:
	var sample: Node2D = scene.instantiate()
	var shapes: Array = []
	for child in sample.get_children():
		if child is CollisionShape2D and not child.disabled and child.shape != null:
			var basis := Transform2D(sample.rotation, sample.scale, sample.skew, Vector2.ZERO)
			shapes.append({"shape": child.shape, "transform": basis * child.transform})
	assert(not shapes.is_empty(), "Safe spawns need a body CollisionShape2D")
	_footprints[scene] = shapes
	sample.free()

func _spawnAt(pos: Vector2, scene: PackedScene) -> void:
	if warningTime <= 0:
		_materialize(pos, scene)
		return
	var warning := Node2D.new()
	add_child(warning)
	warning.global_position = pos
	if countOwnedEnemies:
		warning.add_to_group(RESERVATION_GROUP)
	if warningTexture != null:
		var sprite := Sprite2D.new()
		sprite.texture = warningTexture
		warning.add_child(sprite)
		var tween := sprite.create_tween().set_loops()
		tween.tween_property(sprite, "modulate:a", 0.2, 0.15)
		tween.tween_property(sprite, "modulate:a", 1.0, 0.15)
	var timer := Timer.new()
	timer.one_shot = true
	warning.add_child(timer)
	var id := _nextWarningId
	_nextWarningId += 1
	_warnings[id] = {"node": warning, "scene": scene, "generation": _generation}
	timer.timeout.connect(_onWarningFinished.bind(id))
	timer.start(warningTime)

func _onWarningFinished(id: int) -> void:
	if not _warnings.has(id):
		return
	var pending: Dictionary = _warnings[id]
	_warnings.erase(id)
	var warning: Node2D = pending.node
	if _running and pending.generation == _generation and _suspensions.is_empty():
		if not countOwnedEnemies or (_aliveCount() < maxAlive and _isUsable(warning.global_position, pending.scene, warning)):
			_materialize(warning.global_position, pending.scene)
	warning.queue_free()

func _materialize(pos: Vector2, scene: PackedScene) -> void:
	var enemy: Enemy = scene.instantiate()
	# set before adding, so the enemy is in place when its _ready runs
	enemy.position = _room.to_local(pos)
	enemy.set_meta(&"spawnSource",self)
	# added to the room so it wakes right away and the miniboss can sacrifice it
	if countOwnedEnemies:
		_owned.append(enemy)
	_room.add_child(enemy)
	enemySpawned.emit(enemy)

func _enter_tree() -> void:
	add_to_group(&"NetworkEntities")

func captureWave() -> Dictionary:
	var pending := []
	for entry in _warnings.values():
		var timer: Timer = entry.node.get_child(-1)
		pending.append([entry.node.global_position,enemyScenes.find(entry.scene),timer.time_left])
	var ids := []
	for enemy in ownedEnemies():
		ids.append(ReplicationManager.registry.idFor(enemy))
	return {"running":_running,"remaining":_timer.time_left,"pending":pending,
		"owned":ids,"due":_spawnDue,"holds":_suspensions.keys()}

func restoreWave(data: Dictionary) -> Error:
	stop()
	_owned.clear()
	for id in data.owned:
		var enemy := ReplicationManager.registry.resolve(id) as Enemy
		if enemy:
			_owned.append(enemy)
	_running = data.running
	_spawnDue = data.due
	_suspensions.clear()
	for reason in data.holds:
		_suspensions[reason] = true
	process_mode = _baseProcessMode if _suspensions.is_empty() else Node.PROCESS_MODE_DISABLED
	if _running and data.remaining > 0:
		_timer.start(data.remaining)
	for warning in data.pending:
		if warning[1] < 0 or warning[1] >= enemyScenes.size():
			return ERR_INVALID_DATA
		_spawnAt(warning[0],enemyScenes[warning[1]])
		_warnings[_nextWarningId-1].node.get_child(-1).start(maxf(warning[2],0.001))
	return OK
