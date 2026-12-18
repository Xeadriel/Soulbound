extends Node2D
## Isolated first-visit combat experiment. Escape is available without clearing enemies.

const RETURN_POSITION := Vector2(280, 0)
const RETURN_RADIUS := 64.0
const START_BOUNDARY := -200.0

@onready var hunters: Array[Player] = [$Hunters/Sword, $Hunters/Mage]
@onready var spirits: Room = $Spirits
@onready var status: Label = $HUD/Status
@onready var hint: Label = $HUD/Hint
var ending := ""

func _enter_tree() -> void:
	# Skip normal/debug starting supplies; this encounter needs only basic combat.
	GlobalStates.session = GameSession.new()

func _ready() -> void:
	for hunter in hunters:
		hunter.canDie = false
		hunter.died.connect(_finish.bind("Hunter down"))
	_wall(Vector2(0, -212), Vector2(768, 24))
	_wall(Vector2(0, 212), Vector2(768, 24))
	_wall(Vector2(-372, 0), Vector2(24, 400))
	_wall(Vector2(372, 0), Vector2(24, 400))

func _wall(at: Vector2, size: Vector2) -> void:
	var wall := StaticBody2D.new()
	wall.position = at
	wall.collision_layer = PhysicsLayers.bit(PhysicsLayers.OBSTACLE)
	wall.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collider.shape = shape
	wall.add_child(collider)
	add_child(wall)

func _physics_process(_delta: float) -> void:
	if not ending.is_empty():
		return
	if not spirits.isAwake and (hunters[0].position.x > START_BOUNDARY or hunters[1].position.x > START_BOUNDARY):
		spirits.isAwake = true
		spirits.awakened.emit()
	var bothAtExit := true
	for hunter in hunters:
		bothAtExit = bothAtExit and hunter.global_position.distance_to(RETURN_POSITION) <= RETURN_RADIUS
	if bothAtExit:
		_finish("Escaped")

func _finish(message: String) -> void:
	if not ending.is_empty():
		return
	ending = message
	for hunter in hunters:
		hunter.releaseGrabs()
		hunter.velocity = Vector2.ZERO
	$Hunters.process_mode = Node.PROCESS_MODE_DISABLED
	spirits.process_mode = Node.PROCESS_MODE_DISABLED
	$Projectiles.process_mode = Node.PROCESS_MODE_DISABLED

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == KEY_R and event.pressed and not event.echo:
		get_tree().reload_current_scene.call_deferred()

func _process(_delta: float) -> void:
	status.text = "Sword  %d/6 HP  |  %d grabs  %d%% speed\nMage   %d/6 HP  |  %d grabs  %d%% speed" % [hunters[0].hp, hunters[0].getGrabCount(), roundi(hunters[0].grabMovementMultiplier * 100), hunters[1].hp, hunters[1].getGrabCount(), roundi(hunters[1].grabMovementMultiplier * 100)]
	hint.text = ending + "  ·  R to restart" if not ending.is_empty() else "Reach the light together · Fighting is optional\n1 / 2 / 3 grabs: slowed / very slow / rooted + damage"

func _draw() -> void:
	draw_rect(Rect2(-400, -225, 800, 450), Color("0c0c13"))
	draw_rect(Rect2(-364, -204, 728, 408), Color("35313e"))
	draw_rect(Rect2(-360, -200, 720, 400), Color("22212b"))
	# Sparse cracks suggest empty ground without furnishing the barren first visit.
	for i in 14:
		var origin := Vector2(-330 + (i * 137) % 640, -170 + (i * 83) % 340)
		var points := PackedVector2Array([origin, origin + Vector2(11, 5), origin + Vector2(18, 2), origin + Vector2(28, 10)])
		draw_polyline(points, Color("3a3543"), 1.0)
	for radius in [64.0, 48.0, 32.0]:
		draw_circle(RETURN_POSITION, radius, Color(0.74, 0.79, 0.85, 0.04))
	draw_arc(RETURN_POSITION, RETURN_RADIUS, 0, TAU, 64, Color("89939c"), 1.5, true)
	draw_circle(RETURN_POSITION, 12, Color("d5dbe0"))
	draw_line(RETURN_POSITION + Vector2(0, -28), RETURN_POSITION + Vector2(0, 28), Color("e2e5e9"), 2)
