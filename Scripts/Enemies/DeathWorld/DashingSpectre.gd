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
@onready var _body: CollisionShape2D = $CollisionShape2D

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
	_warningDistance = maxf(0.0, chargeDistance * worldMotionFraction(_body.shape, _body.global_transform, chargeDirection * chargeDistance) - 0.01)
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
	var blocked := false
	if charging:
		var fraction := worldMotionFraction(_body.shape, _body.global_transform, velocity * delta)
		blocked = fraction < 1.0
		velocity *= fraction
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
	if blocked or chargeTravelled >= _warningDistance - 0.01 or get_slide_collision_count() > 0:
		stateMachine.interrupt("StateRecovery")

## Opening a door after commitment must not extend the charge past the shown endpoint.
func remainingChargeDistance() -> float:
	return maxf(0.0, _warningDistance - chargeTravelled)

func _draw() -> void:
	if warning:
		var endpoint := chargeDirection * _warningDistance
		draw_line(Vector2.ZERO, endpoint, Color(0.75, 0.62, 0.92, 0.28), 28.0)
		draw_line(Vector2.ZERO, endpoint, Color(0.9, 0.8, 1.0, 0.85), 2.0)
		draw_circle(endpoint, 5.0, Color(0.9, 0.8, 1.0, 0.85))
