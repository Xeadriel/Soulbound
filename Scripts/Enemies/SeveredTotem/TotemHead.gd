class_name TotemHead extends Enemy
## Each head keeps its own damage, recovery window and whip tether while the stack keeps attacking.

const OUTLINE := [
	Vector2(-27, -15), Vector2(-15, -10), Vector2(-13, -20), Vector2(13, -20),
	Vector2(16, -10), Vector2(27, -16), Vector2(23, 2), Vector2(14, 8),
	Vector2(9, 17), Vector2(-9, 17), Vector2(-16, 8), Vector2(-24, 4),
]
const DEAD_HALF := [
	Vector2(0, -19), Vector2(13, -18), Vector2(16, -8), Vector2(25, -14),
	Vector2(21, 2), Vector2(12, 7), Vector2(8, 15), Vector2(0, 16),
]

var fight: SeveredTotem
var tier := 0
var puller: Player
var remaining := 0.0
var graphicOffset := Vector2.ZERO
var tilt := 0.0
var veilLength := 0
var highlighted := false
var fractionDamage := 0.0
var _hitFlash := 0.0
@onready var _collider: CollisionShape2D = $CollisionShape2D

var phase: StringName:
	get:
		return stateMachine.currentState.name

func _ready() -> void:
	hp = maxHp
	players = get_tree().get_nodes_in_group(&"Players")
	# A dragged head stops at either hunter or a wall along the tether's path.
	set_collision_mask_value(PhysicsLayers.PLAYER_PRESENCE, true)
	set_collision_mask_value(PhysicsLayers.OBSTACLE, true)

func _physics_process(delta: float) -> void:
	# The fight positions stacked heads together. Loose heads move in their states.
	_hitFlash = maxf(0, _hitFlash - delta)
	queue_redraw()

func _onHpChanged() -> void:
	# Zero HP opens the chalice window once the head has landed.
	pass

## One hurtbox covers the visible pile so a sword sweep cannot damage three heads at once.
func fitHurtbox(extraHeight: float, lift: float) -> void:
	_collider.position.y = lift - extraHeight / 2
	var capsule := _collider.shape as CapsuleShape2D
	if capsule.height != 48 + extraHeight:
		capsule.set_deferred("height", 48 + extraHeight)

func takeDamage(amount: int, _source: Node2D = null) -> void:
	if fight.phase == SeveredTotem.Phase.DORMANT or fight.finished:
		return
	if phase == &"Attached" and fight.stack.back() == self:
		_hitFlash = 0.14
		fractionDamage += amount * fight.attachedDamageScale
		var whole := floori(fractionDamage + 0.00001)
		fractionDamage -= whole
		hp = maxi(0, hp - whole)
		fight.shortenStomp()
	elif phase == &"Fallen":
		_hitFlash = 0.14
		hp = maxi(0, hp - amount)
		if hp == 0:
			stateMachine.interrupt("Downed")

func onItemHit(item: GlobalConstants.ItemIndices, playerIndex: int) -> void:
	if fight.finished or item != GlobalConstants.ItemIndices.WHIP:
		return
	var hunter := fight.hunter(playerIndex)
	if phase == &"Attached":
		fight.whipStack(self, hunter)
	elif phase == &"Downed" and puller == null and not fight.isPulling(hunter):
		puller = hunter
		puller.damaged.connect(_dropOnDamage)

func _dropOnDamage(_amount: int) -> void:
	releaseTether()

func releaseTether() -> void:
	if puller != null:
		puller.damaged.disconnect(_dropOnDamage)
		puller = null

func _draw() -> void:
	if puller != null:
		draw_line(Vector2.ZERO, to_local(puller.global_position), Color("e9c379"), 3)
	var lift := graphicOffset
	draw_set_transform(lift, tilt)
	draw_colored_polygon(OUTLINE, Color("291e30"))
	draw_set_transform(lift, tilt, Vector2(0.9, 0.88))
	var skin: Color = [Color("598b6b"), Color("84975e"), Color("9b9563")][tier]
	if _hitFlash > 0:
		skin = skin.lerp(Color.WHITE, _hitFlash / 0.14)
	draw_colored_polygon(OUTLINE, skin)
	draw_colored_polygon(DEAD_HALF, Color("53495d"))
	var eye := Color("ffee9c") if highlighted else Color("e0ad77")
	draw_line(Vector2(-12, -4), Vector2(-4, -1), eye, 3)
	draw_circle(Vector2(8, -3), 3.5, Color("211f32"))
	draw_line(Vector2(-7, 8), Vector2(8, 8), Color("322938"), 2)
	draw_line(Vector2(6, 7), Vector2(6, 12), Color("eed6ae"), 3)
	if veilLength > 0:
		var end := 17.0 + (veilLength - 1) * 20.0
		var flutter := sin(Time.get_ticks_msec() * 0.005 + tier) * 3
		draw_colored_polygon(PackedVector2Array([
			Vector2(-21, -16), Vector2(-10, -24), Vector2(13, -23), Vector2(22, -11),
			Vector2(21, end), Vector2(36, end + flutter), Vector2(43, end - 5 + flutter),
			Vector2(37, end + 7 + flutter), Vector2(17, end + 8), Vector2(12, -13),
			Vector2(-11, -17),
		]), Color("bc95dfad"))
	if phase == &"Fallen" or phase == &"Downed":
		draw_rect(Rect2(-17, 24, 34, 4), Color("201e27"))
		var ratio := float(hp) / maxHp if phase == &"Fallen" else remaining / fight.choiceWindow
		draw_rect(Rect2(-17, 24, 34 * clampf(ratio, 0, 1), 4), Color("f1c573") if hp > 0 else Color("c6a5f2"))
