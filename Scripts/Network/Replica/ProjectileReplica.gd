class_name ProjectileReplica extends RefCounted
## Only the originator creates a shot. Enemy contact is local to each defender.

const TYPES := {"MagicShot":"Players","Fireball":"Enemies","DaggerCone":"Enemies","DaggerCircling":"Enemies"}
var _last := {}

func capture(shot: Projectile) -> Dictionary:
	var data := {"type":shot.scene_file_path.get_file().get_basename(),"pos":shot.global_position,
		"rotation":shot.rotation,"direction":shot.direction,"speed":shot.speed,
		"frozen":shot.process_mode == Node.PROCESS_MODE_DISABLED}
	if shot is DaggerCircling:
		data.orbit = [ReplicationManager.registry.idFor(shot.center),shot.angle,shot.isOrbiting,shot.isLaunching,shot.angularSpeed]
	return data

func apply(shot: Projectile, data: Dictionary) -> void:
	shot.direction = data.direction
	shot.speed = data.speed
	shot.global_position = data.pos
	shot.rotation = data.rotation
	shot.process_mode = Node.PROCESS_MODE_DISABLED if data.frozen else Node.PROCESS_MODE_INHERIT
	if shot is DaggerCircling:
		shot.center = ReplicationManager.registry.resolve(data.orbit[0])
		shot.angle = data.orbit[1]
		shot.isOrbiting = data.orbit[2]
		shot.isLaunching = data.orbit[3]
		shot.angularSpeed = data.orbit[4]
		if shot.is_node_ready() and shot.isLaunching:
			shot.activateCollision()

func tick(world: Node, due: bool) -> void:
	var registry := ReplicationManager.registry
	var active := {}
	for shot: Projectile in world.get_tree().get_nodes_in_group(&"NetworkShots"):
		if not world.is_ancestor_of(shot) or shot.is_queued_for_deletion():
			continue
		var author := 1 if shot is MagicShot else 2
		if not (GameSessionController.isLocallyControlled(1) if author == 1 else GameSessionController.isWorldAuthority()):
			continue
		var id := registry.idFor(shot)
		if not id:
			id = registry.allocate(author,shot)
		var stage := [shot.process_mode,shot.isLaunching if shot is DaggerCircling else false]
		active[id] = stage
		var changed: bool = _last.get(id) != stage
		if changed or due:
			ReplicationManager.publish(&"shot",id,capture(shot),changed)
	for id in _last:
		if not active.has(id):
			ReplicationManager.publish(&"retire",id,{})
	_last = active

func receive(sender: String, kind: StringName, id: int, data: Dictionary) -> void:
	var registry := ReplicationManager.registry
	var shot := registry.resolve(id) as Projectile
	var mage := (id >> 48) == 2
	if kind == &"impact":
		if shot is EnemyProjectile and GameSessionController.isWorldAuthority():
			shot.queue_free()
		return
	var owner: String = GameSessionController.getCharacterOwner(1) if mage else NetworkSession.lobby.members[0]
	if sender != owner:
		return
	if kind == &"retire":
		registry.retire(id)
		if shot:
			shot.queue_free()
		return
	if data.get("type") not in TYPES or mage != (data.type == "MagicShot"):
		return
	if not shot:
		shot = load("res://Scenes/%s/%s.tscn" % [TYPES[data.type],data.type]).instantiate()
		if registry.bindSpawn(id,shot) != OK:
			shot.free()
			return
		apply(shot,data)
		if shot is MagicShot:
			shot.player = registry.resolve(2)
		if shot is DaggerCircling and not shot.center:
			shot.free()
			return
		Projectile.spawnParent(ReplicationManager.world.get_tree()).add_child(shot)
	apply(shot,data)
