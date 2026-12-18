class_name EnemyReplica extends RefCounted
## Guest enemies play state without starting AI or re-entering an attack.

const SPAWNS := ["Goblin","Wizard","EliteWizard","GraspingShadow","DashingSpectre"]
var previous := {}
var _motions := {}

func capture(enemy: Enemy) -> Dictionary:
	var sprite := enemy.animatedSprite
	var registry := ReplicationManager.registry
	var frame := {"pos":enemy.global_position,"velocity":enemy.velocity,"facing":enemy.facing,
		"hp":enemy.hp,"machine":enemy.stateMachine.captureState(),"awake":enemy._isAwake,
		"anim":sprite.animation,"frame":sprite.frame,"speed":sprite.speed_scale,
		"target":registry.idFor(enemy.target) if is_instance_valid(enemy.target) else 0,
		"attack":enemy.meleeHitboxes != null and enemy.meleeHitboxes._forFacing(enemy.facing).visible}
	if enemy is MiniBossDeathHighPriest:
		frame.shield = enemy.currentShield
		frame.sacrifice = registry.idFor(enemy.markedSacrifice) if is_instance_valid(enemy.markedSacrifice) else 0
	if enemy is DashingSpectre:
		frame.charge = [enemy.charging,enemy.warning,enemy.chargeDirection,enemy.chargeTravelled,enemy._warningDistance]
	if enemy is GraspingShadow:
		frame.victim = registry.idFor(enemy.victim) if is_instance_valid(enemy.victim) else 0
	return frame

func apply(enemy: Enemy, data: Dictionary) -> void:
	if not data.get("pos") is Vector2 or not data.pos.is_finite():
		return
	var registry := ReplicationManager.registry
	var id := registry.idFor(enemy)
	if not _motions.has(id):
		_motions[id] = PlayerReplica.new()
	_motions[id].pushPose(Time.get_ticks_msec(),data.pos,0)
	enemy._isAwake = data.awake
	enemy.velocity = data.velocity
	enemy.target = registry.resolve(data.target) as Player
	enemy.facing = data.facing
	if data.hp > 0:
		enemy.hp = data.hp
	enemy.stateMachine.restoreState(data.machine)
	var sprite := enemy.animatedSprite
	if sprite.sprite_frames.has_animation(data.anim):
		sprite.play(data.anim)
		sprite.frame = data.frame
		sprite.speed_scale = data.speed
	if enemy.meleeHitboxes:
		if not data.attack:
			enemy.meleeHitboxes.disableAll()
		elif not enemy.meleeHitboxes._forFacing(enemy.facing).visible:
			enemy.meleeHitboxes.disableAll()
			enemy.meleeHitboxes.enable(enemy.facing)
	if enemy is MiniBossDeathHighPriest:
		enemy.currentShield = data.shield
		enemy.markedSacrifice = registry.resolve(data.sacrifice)
	if enemy is GraspingShadow:
		var victim := registry.resolve(data.victim) as Player
		if enemy.victim != victim:
			enemy.releaseGrab()
			if victim:
				enemy.target = victim
				enemy.tryGrab()
	if enemy is DashingSpectre:
		if data.charge[0] and not enemy.charging:
			enemy.beginCharge()
		enemy.charging = data.charge[0]
		enemy.warning = data.charge[1]
		enemy.chargeDirection = data.charge[2]
		enemy.chargeTravelled = data.charge[3]
		enemy._warningDistance = data.charge[4]
		enemy.queue_redraw()

func promote(enemy: Enemy) -> void:
	enemy.set_physics_process(true)
	if enemy._isAwake:
		enemy.stateMachine.resumeReplica()

func receive(kind: StringName, id: int, data: Dictionary) -> void:
	var registry := ReplicationManager.registry
	var actor := registry.resolve(id) as Enemy
	if kind == &"spawnEnemy" and not actor and data.get("type") in SPAWNS:
		var room := registry.resolve(data.parent) as Room
		if room:
			actor = load("res://Scenes/Enemies/%s.tscn" % data.type).instantiate()
			if registry.bindSpawn(id,actor) != OK:
				actor.free()
				return
			room.add_child(actor)
			actor.global_position = data.pos
	if actor:
		if data.get("dead",false):
			registry.retire(id)
			_motions.erase(id)
			actor.queue_free()
		else:
			apply(actor,data)

func tick(world: Node, due: bool) -> void:
	var registry := ReplicationManager.registry
	var now := Time.get_ticks_msec()
	if not GameSessionController.isWorldAuthority():
		for id in _motions:
			var actor := registry.resolve(id) as Enemy
			if actor:
				actor.global_position = _motions[id].sample(now-80)
		return
	var alive := {}
	for enemy: Enemy in world.get_tree().get_nodes_in_group(Enemy.GROUP):
		if not world.is_ancestor_of(enemy):
			continue
		var id := registry.idFor(enemy)
		if not id:
			id = registry.allocate(2,enemy)
			var spawn := capture(enemy)
			spawn.type = enemy.scene_file_path.get_file().get_basename()
			spawn.parent = registry.idFor(enemy.get_parent())
			var source := enemy.get_meta(&"spawnSource",null) as EnemySpawner
			if is_instance_valid(source):
				spawn.spawner = registry.idFor(source)
				spawn.wave = source.captureWave()
			ReplicationManager.publish(&"spawnEnemy",id,spawn)
		var signature := [enemy.hp,enemy.stateMachine.currentState.name,enemy._isAwake,enemy.animatedSprite.animation]
		alive[id] = signature
		var changed: bool = previous.get(id) != signature
		if changed or (due and enemy._isAwake):
			ReplicationManager.publish(&"enemy",id,capture(enemy),changed)
	for id in previous:
		if not alive.has(id):
			ReplicationManager.publish(&"enemy",id,{"dead":true})
	previous = alive
