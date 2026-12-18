extends Node2D
## Standalone playtest room. R resets the encounter so both chalice outcomes can be tried.

@onready var fight: SeveredTotem = $ChiefRoom/SeveredTotem
@onready var first: Player = $Hunters/Sword
@onready var second: Player = $Hunters/Mage
@onready var status: Label = $HUD/Status
@onready var prompt: Label = $HUD/Prompt

var _gate: StaticBody2D
var _closed := false
var _ending := ""

const HINTS := {
	&"Dormant": "Move both hunters up through the gate",
	&"StateChorus": "Chorus  ·  two volleys, move between shots",
	&"StateSpin": "Spin  ·  follow the lanes, punish the pause",
	&"StateStomp": "Stomp  ·  dodge the marks, strike between jumps",
	&"StateWobble": "Wobbling  ·  whip now!",
	&"StateRecoil": "Shockwave  ·  dash through, watch for the return",
	&"StateTopple": "Toppling  ·  dodge the marked fall, then the head",
	&"StateRecovery": "Heads stunned",
	&"StateReattach": "Reattaching  ·  prepare for the shockwave",
	&"StateRoll": "Rolling  ·  dodge ricochets, intercept with the whip",
}

func _enter_tree() -> void:
	GlobalStates.startNewGame()
	GlobalStates.session.setItemCount(GlobalConstants.ItemIndices.WHIP, 1)

func _ready() -> void:
	for p in [first, second]:
		p.canDie = false
		GlobalStates.session.assignQuickSlot(p.playerIndex, GlobalConstants.QuickSlotIndices.BOTTOM, GlobalConstants.ItemIndices.WHIP)
		p.died.connect(_onDefeat)
	# Physical walls control rolling impacts; TotemArenaArea supplies placement limits.
	_wall(Vector2(0, -213), Vector2(936, 24))
	_wall(Vector2(-472, 0), Vector2(24, 450))
	_wall(Vector2(472, 0), Vector2(24, 450))
	for signX in [-1, 1]:
		_wall(Vector2(signX * 286, 213), Vector2(348, 24))
		_wall(Vector2(signX * 124, 235), Vector2(24, 56))
	_wall(Vector2(0, 265), Vector2(272, 16))
	_gate = _wall(Vector2(0, 213), Vector2(224, 24))
	_gate.collision_layer = 0
	$ChiefRoom.bothPlayersEntered.connect(_closeGate)
	fight.completed.connect(_onVictory)
	$Stake.impaleRequested.connect(fight.useStake)

func _wall(at: Vector2, size: Vector2) -> StaticBody2D:
	var wall := StaticBody2D.new()
	wall.collision_layer = PhysicsLayers.bit(PhysicsLayers.OBSTACLE)
	wall.position = at
	var collider := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	collider.shape = rect
	wall.add_child(collider)
	add_child(wall)
	return wall

func _closeGate() -> void:
	_closed = true
	_gate.set_deferred("collision_layer", PhysicsLayers.bit(PhysicsLayers.OBSTACLE))
	queue_redraw()

func _onDefeat() -> void:
	if _ending.is_empty():
		_end("Hunter down")

func _onVictory(outcome: GlobalConstants.ChaliceChoice) -> void:
	_end("Totem trapped" if outcome == GlobalConstants.ChaliceChoice.ENTRAP else "Totem killed")

func _end(message: String) -> void:
	_ending = message
	fight.finished = true
	$ChiefRoom.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	$Hunters.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	$Projectiles.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == KEY_R and event.pressed and not event.echo:
		get_tree().reload_current_scene.call_deferred()

func _process(_delta: float) -> void:
	status.text = "Sword  %d/%d     Mage  %d/%d       •       Impaled  %d     Killed  %d" % [first.hp, first.maxHp, second.hp, second.maxHp, fight.impaled, fight.killed]
	if not _ending.is_empty():
		prompt.text = _ending + "     ·     R to play again"
		return
	var hints := PackedStringArray()
	if fight.canBuildStagger():
		var filled := roundi(10.0 * fight.stagger / fight.staggerThreshold)
		hints.append("Stagger [%s%s] %d/%d  ·  %s" % ["|".repeat(filled), ".".repeat(10 - filled), fight.stagger, fight.staggerThreshold, "Stomp next!" if fight.stagger >= fight.staggerThreshold else "Attack the stack to earn Stomp"])
	var attackHint: String = HINTS.get(fight.stateMachine.currentState.name if _closed else &"Dormant", "")
	if not attackHint.is_empty():
		hints.append(attackHint)
	var loose := PackedStringArray()
	for head in fight.heads:
		var instruction := ""
		if head.phase == &"Downed":
			instruction = "Whip to drag" if head.puller == null else "E/O at stake"
			instruction += " or F/P chalice"
		elif head.phase == &"Fallen":
			instruction = "Strike"
		elif head.phase == &"Returning":
			instruction = "Rolling back"
		elif head.phase == &"Rejoining":
			instruction = "Reattaching"
		if not instruction.is_empty():
			var headName: String = ["Green head", "Pale green head", "Gold head"][head.tier]
			var timer := "  %.1fs" % head.remaining if head.phase in [&"Fallen", &"Downed"] else ""
			loose.append("%s: %s%s" % [headName, instruction, timer])
	if not loose.is_empty():
		hints.append("      |      ".join(loose))
	prompt.text = "\n".join(hints)

func _draw() -> void:
	var floorRect := Rect2(-460, -201, 920, 402)
	draw_rect(Rect2(-508, -300, 1016, 600), Color("192723"))
	draw_rect(floorRect.grow(10), Color("526056"))
	draw_rect(floorRect, Color("31463c"))
	# Staggered slabs and two worn rings mark the centre without obscuring hazards.
	for row in 10:
		for col in 17:
			var slab := Rect2(-490 + col * 60 + (row % 2) * 30, -207 + row * 44, 58, 42).intersection(floorRect)
			if slab.has_area():
				var light := ((row * 7 + col * 3) % 5) * 0.012
				draw_rect(slab, Color("374b41").lightened(light))
	for r in [82, 90]:
		draw_arc(Vector2.ZERO, r, 0, TAU, 64, Color("64705b"), 2, true)
	for side in [-1, 1]:
		for i in 7:
			draw_rect(Rect2(side * 449 - 3, -170 + i * 54, 6, 20), Color("879076"))
	draw_rect(Rect2(-112, 200, 224, 58), Color("485548"))
	if _closed:
		draw_rect(Rect2(-112, 201, 224, 18), Color("313331"))
		for i in 12:
			draw_rect(Rect2(-108 + i * 19, 201, 9, 18), Color("9a9278"))
	else:
		for i in 3:
			draw_line(Vector2(-100, 207 + i * 13), Vector2(100, 207 + i * 13), Color("75816b"), 3)
