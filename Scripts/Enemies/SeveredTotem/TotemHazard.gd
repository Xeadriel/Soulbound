class_name TotemHazard extends Node2D
## Warnings match damage geometry. The returning wave pauses harmlessly for dash recovery.

signal completed

var fight: SeveredTotem
var wave := false
var returns := false
var radius := 0.0
var outerRadius := 0.0
var age := 0.0
var inward := false
var turning := false
var struck: Array[Player] = []
@export var fallTime := 0.85
@export var impactRadius := 33.0
@export var waveTime := 1.1
@export var turnaroundTime := 0.75
var boulder: Sprite2D
var _complete := false

func _ready() -> void:
	if not wave:
		boulder = Sprite2D.new()
		boulder.texture = preload("res://Assets/SeveredTotem/Boulder.svg")
		boulder.position.y = -90
		add_child(boulder)

func _physics_process(delta: float) -> void:
	if _complete or is_queued_for_deletion():
		return
	if fight.finished:
		queue_free()
		return
	age += delta
	if boulder != null:
		boulder.position.y = -90 * (1 - clampf(age / fallTime, 0, 1))
	if wave:
		if turning:
			if age >= turnaroundTime:
				turning = false
				inward = true
				age = 0
				struck.clear()
			queue_redraw()
			return
		var progress := minf(age / waveTime, 1)
		var eased := 1 - pow(1 - progress, 1.65)
		var oldRadius := radius
		radius = outerRadius * (1 - eased if inward else eased)
		for player: Player in fight.players:
			var distance := global_position.distance_to(player.global_position)
			if distance >= minf(radius, oldRadius) - 15 and distance <= maxf(radius, oldRadius) + 15 and not struck.has(player):
				# A dash clears this pass even if it ends inside the ring's rim.
				struck.append(player)
				if player.get_collision_layer_value(PhysicsLayers.PLAYER):
					player.takeDamage(1)
		if progress >= 1:
			if returns and not inward:
				turning = true
				age = 0
			else:
				_complete = true
				completed.emit()
				queue_free()
	elif age >= fallTime:
		for player: Player in fight.players:
			fight.contactHit(player, global_position, impactRadius)
		_complete = true
		queue_free()
	queue_redraw()

func _draw() -> void:
	if wave:
		if radius > 1:
			var tint := Color("f5dbab")
			if turning:
				tint.a = 0.35 + 0.35 * (0.5 + 0.5 * sin(age * 24))
			draw_arc(Vector2.ZERO, radius, 0, TAU, 128, tint, 4, true)
	else:
		var t := clampf(age / fallTime, 0, 1)
		draw_circle(Vector2.ZERO, lerpf(12, impactRadius, t), Color("171621a0"))
		draw_arc(Vector2.ZERO, impactRadius, 0, TAU, 32, Color("c1a578"), 1)
