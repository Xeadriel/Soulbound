class_name GraspingShadow extends Enemy
## Fragile swarm member. Attached bodies remain enemies so ordinary attacks can rescue.

## Slow pursuit lets players evade the swarm before it surrounds them.
@export var SPEED := 40.0
## Checked again after the warning, so stepping away can defeat a grab.
@export var grabRange := 40.0
var victim: Player
var attachmentSlot := -1

func _ready() -> void:
	super._ready()
	stateMachine.process_physics_priority = process_physics_priority - 1

func _physics_process(delta: float) -> void:
	if is_instance_valid(victim):
		global_position = victim.global_position + Vector2.RIGHT.rotated(attachmentSlot * TAU / 3.0) * 56.0
		velocity = Vector2.ZERO
		return
	super._physics_process(delta)

## Full players are skipped so the swarm distributes between both sisters.
func findGrabTarget() -> Player:
	var nearest: Player
	var distance := INF
	for candidate: Player in players:
		if not is_instance_valid(candidate) or candidate.hp <= 0 or candidate.getGrabCount() >= Player.MAX_GRABS:
			continue
		var nextDistance := global_position.distance_squared_to(candidate.global_position)
		if nextDistance < distance:
			distance = nextDistance
			nearest = candidate
	return nearest

## Reserve atomically at the end of the reach, so simultaneous grabs cannot exceed three.
func tryGrab() -> bool:
	if not is_instance_valid(target) or global_position.distance_to(target.global_position) > grabRange:
		return false
	if not hasLineOfSightTo(target):
		return false
	attachmentSlot = target.registerGrab(self)
	if attachmentSlot < 0:
		return false
	victim = target
	victim.grabsReleased.connect(releaseGrab)
	victim.tree_exiting.connect(releaseGrab, CONNECT_ONE_SHOT)
	# Body exceptions leave enemy hit detection intact, but prevent self-blocking.
	victim.add_collision_exception_with(self)
	add_collision_exception_with(victim)
	velocity = Vector2.ZERO
	global_position = victim.global_position + Vector2.RIGHT.rotated(attachmentSlot * TAU / 3.0) * 56.0
	return true

## Safe for enemy death, victim removal, encounter end and interrupted attachment.
func releaseGrab() -> void:
	if is_instance_valid(victim):
		victim.unregisterGrab(self)
		victim.remove_collision_exception_with(self)
		remove_collision_exception_with(victim)
		if victim.grabsReleased.is_connected(releaseGrab):
			victim.grabsReleased.disconnect(releaseGrab)
		if victim.tree_exiting.is_connected(releaseGrab):
			victim.tree_exiting.disconnect(releaseGrab)
	victim = null
	attachmentSlot = -1

func _onHpChanged() -> void:
	if hp <= 0:
		releaseGrab()
	super._onHpChanged()

func _exit_tree() -> void:
	releaseGrab()

func onItemHit(item: GlobalConstants.ItemIndices, playerIndex: int) -> void:
	releaseGrab()
	super.onItemHit(item, playerIndex)
