class_name TotemHazard extends Node2D
## The shadow and ring use the same geometry for warning and damage. A dash clears either.

var fight: SeveredTotem
var wave := false
var returns := false
var radius := 0.0
var outerRadius := 0.0
var age := 0.0
var inward := false
var struck: Array[Player] = []
const FALL_TIME := 0.85
const WAVE_TIME := 1.4

func _physics_process(delta: float) -> void:
	age += delta
	if fight.finished:
		queue_free()
		return
	if wave:
		var progress := minf(age / WAVE_TIME, 1)
		var eased := 1 - pow(1 - progress, 1.65)
		var oldRadius := radius
		radius = outerRadius * (1 - eased if inward else eased)
		for p: Player in fight.players:
			var distance := global_position.distance_to(p.global_position)
			if distance >= minf(radius, oldRadius) - 15 and distance <= maxf(radius, oldRadius) + 15 and not struck.has(p):
				# Crossing the ring during a dash clears this pass even if the dash ends inside its rim.
				struck.append(p)
				if p.get_collision_layer_value(PhysicsLayers.PLAYER):
					p.takeDamage(1)
		if progress >= 1:
			if returns and not inward:
				inward = true
				age = 0
				struck.clear()
			else:
				queue_free()
	elif age >= FALL_TIME:
		for p: Player in fight.players:
			fight.contactHit(p, global_position, 33)
		queue_free()
	queue_redraw()

func _draw() -> void:
	if wave:
		if radius > 1:
			draw_arc(Vector2.ZERO, radius, 0, TAU, 128, Color("f5dbab"), 4, true)
	else:
		var t := clampf(age / FALL_TIME, 0, 1)
		draw_circle(Vector2.ZERO, 12 + 17 * t, Color("171621a0"))
		draw_arc(Vector2.ZERO, 29, 0, TAU, 32, Color("c1a578"), 1)
		var rock := Vector2(0, -90 * (1 - t))
		draw_colored_polygon(PackedVector2Array([rock + Vector2(-13, -4), rock + Vector2(-6, -14), rock + Vector2(9, -11), rock + Vector2(15, 4), rock + Vector2(3, 11), rock + Vector2(-11, 8)]), Color("807771"))
