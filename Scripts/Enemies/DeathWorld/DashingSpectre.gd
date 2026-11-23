class_name DashingSpectre extends Enemy
## Commits to a visible charge lane; player contacts never redirect or repeat damage.

## Approach stays slow enough for the warning to remain the main threat.
@export var SPEED := 55.0
## Charge pace and reach are prototype tuning, independent of animation playback.
@export var chargeSpeed := 300.0
## Physics caps each charge at this distance, or sooner on a solid boundary.
@export var chargeDistance := 240.0
var chargeDirection := Vector2.RIGHT
var chargeTravelled := 0.0
var charging := false
var warning := false
var _warningDistance := 240.0
var _lastTarget: Player
var _chargeHits: Array[Player] = []

func _ready() -> void:
	super._ready()
	stateMachine.process_physics_priority = process_physics_priority - 1

## Alternate after each commitment, even when one sister is easier to reach.
func chooseChargeTarget() -> Player:
	if is_instance_valid(_lastTarget):
		for candidate: Player in players:
			if is_instance_valid(candidate) and candidate.hp > 0 and candidate != _lastTarget:
				return candidate
	return getClosestPlayer()

## The target position is sampled only once, keeping the warned lane trustworthy.
func prepareCharge() -> void:
	chargeDirection = global_position.direction_to(target.global_position)
	if chargeDirection == Vector2.ZERO:
		chargeDirection = Vector2.RIGHT
	_lastTarget = target
	_warningDistance = chargeDistance
	var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + chargeDirection * chargeDistance, PhysicsLayers.bit(PhysicsLayers.OBSTACLE))
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		_warningDistance = global_position.distance_to(hit.position)
	warning = true
	queue_redraw()

## A new hit set prevents repeat damage even when a hunter blocks the first contact.
func beginCharge() -> void:
	warning = false
	charging = true
	chargeTravelled = 0.0
	_chargeHits.clear()
	queue_redraw()

func _physics_process(delta: float) -> void:
	var before := global_position
	super._physics_process(delta)
	if not charging:
		return
	chargeTravelled += before.distance_to(global_position)
	for candidate: Player in players:
		if not is_instance_valid(candidate) or candidate in _chargeHits or candidate.hp <= 0:
			continue
		if not candidate.get_collision_layer_value(PhysicsLayers.PLAYER):
			continue
		var closest := Geometry2D.get_closest_point_to_segment(candidate.global_position, before, global_position)
		if closest.distance_to(candidate.global_position) <= 36.0:
			_chargeHits.append(candidate)
			candidate.takeDamage(DAMAGE, self)
	if chargeTravelled >= chargeDistance - 0.01 or get_slide_collision_count() > 0:
		stateMachine.interrupt("StateRecovery")

func _draw() -> void:
	if warning:
		var endpoint := chargeDirection * _warningDistance
		draw_line(Vector2.ZERO, endpoint, Color(0.75, 0.62, 0.92, 0.28), 28.0)
		draw_line(Vector2.ZERO, endpoint, Color(0.9, 0.8, 1.0, 0.85), 2.0)
		draw_circle(endpoint, 5.0, Color(0.9, 0.8, 1.0, 0.85))
