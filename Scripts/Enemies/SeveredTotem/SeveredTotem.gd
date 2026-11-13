class_name SeveredTotem extends Enemy
## Coordinates the moving stack. Detached heads keep independent timers, including while the last head rolls.

signal completed(outcome: GlobalConstants.ChaliceChoice)


const FIREBALL := preload("res://Scenes/Enemies/Fireball.tscn")
const BOSS_ID := &"SeveredTotem"

## Room-owned placement region. Physical colliders independently control rolling impacts.
@export var arenaArea: Area2D
@export var stake: WorldObject
@export var headScene: PackedScene
## Accumulate fractional hits so light attacks can wear down an attached head.
@export_range(0.01, 1.0, 0.01) var attachedDamageScale := 0.2
## Time to get into whip range and topple the stack after its last stomp.
@export var wobbleDuration := 2.5
## Starts only once a shed head comes to rest.
@export var damageWindow := 5.0
## At zero HP both hunters share this time to reach the stake or use the chalice.
@export var choiceWindow := 12.0
## Gives the hunters a free moment after landing, even when the base is about to start rolling.
@export var gracePeriod := 1.2
@export_range(0, 3, 1) var jumpsRemovedPerHit := 1

var finished := false
var heads: Array[TotemHead] = []
var stack: Array[TotemHead] = []
var impaled := 0
var killed := 0

var centre: Vector2
var lift := 0.0
var lean := 0.0
var landingMarker := Vector2.INF
var _arenaShape: CollisionShape2D
@onready var hurtbox: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	_arenaShape = arenaArea.get_node_or_null("CollisionShape2D") as CollisionShape2D if arenaArea != null else null
	if _arenaShape == null or not _arenaShape.shape is RectangleShape2D:
		push_error("SeveredTotem requires a room-owned arenaArea with a rectangular CollisionShape2D.")
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	if not _arenaShape.global_transform.x.is_equal_approx(Vector2.RIGHT) or not _arenaShape.global_transform.y.is_equal_approx(Vector2.DOWN):
		push_error("SeveredTotem arenaArea must be unscaled and axis-aligned.")
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	centre = global_position
	super._ready()
	for i in 3:
		var head: TotemHead = headScene.instantiate()
		head.fight = self
		head.tier = i
		head.top_level = true
		add_child(head)
		heads.append(head)
		stack.append(head)
	layoutStack()

## The mask sheet uses the same poses from every direction.
func playDirectional(base: String, _extra := "", _duration := 0.0) -> void:
	animatedSprite.play(base)
	for head in stack:
		head.animatedSprite.play(base)

func _physics_process(_delta: float) -> void:
	# Stack states own movement; the ordinary enemy separation step would shift the stack.
	pass

func takeDamage(amount: int, _source: Node2D = null) -> void:
	if _isAwake and not finished and not stack.is_empty():
		stack.back().damageAttached(amount)
		if stateMachine.currentState == $StateMachine/StateStomp:
			$StateMachine/StateStomp.shorten()

func onItemHit(item: GlobalConstants.ItemIndices, playerIndex: int) -> void:
	if finished or item != GlobalConstants.ItemIndices.WHIP or stack.is_empty():
		return
	if stateMachine.currentState.name in [&"StateWobble", &"StateRoll"]:
		stateMachine.interrupt("StateTopple", {"player": hunter(playerIndex)})

func hunter(index: int) -> Player:
	for p in players:
		if p.playerIndex == index:
			return p
	return null

func limitPoint(point: Vector2) -> Vector2:
	var halfSize := (_arenaShape.shape as RectangleShape2D).size / 2
	var inset := (halfSize - Vector2(28, 28)).max(Vector2.ZERO)
	return _arenaShape.to_global(_arenaShape.to_local(point).clamp(-inset, inset))

func isPulling(player: Player) -> bool:
	for head in heads:
		if head.puller == player:
			return true
	return false

func shoot(origin: Vector2, direction: Vector2) -> void:
	var fireball: Fireball = FIREBALL.instantiate()
	fireball.speed = 158
	fireball.damage = 1
	fireball.launch(direction)
	var parent := Projectile.spawnParent(get_tree())
	parent.add_child(fireball)
	fireball.global_position = origin

func dropBoulders() -> void:
	var roll := randf()
	var count := 1 if roll < 0.55 else (2 if roll < 0.91 else 3)
	for i in count:
		var p: Player = players.pick_random()
		var point := limitPoint(p.global_position)
		if i > 0 or randf() > 0.45:
			point = _nearbyBoulderPoint(point)
		var rock := TotemHazard.new()
		rock.fight = self
		rock.top_level = true
		add_child(rock)
		rock.global_position = point

func _nearbyBoulderPoint(centre: Vector2) -> Vector2:
	# Near a wall, projecting a random offset back into the room can put it on a hunter.
	var direction := Vector2.from_angle(randf() * TAU) * randf_range(62, 98)
	var best := centre
	var clearance := -1.0
	for i in 8:
		var point := limitPoint(centre + direction.rotated(i * TAU / 8))
		var distance := minf(point.distance_to(players[0].global_position), point.distance_to(players[1].global_position))
		if distance >= 36:
			return point
		if distance > clearance:
			best = point
			clearance = distance
	return best

func spawnWave() -> void:
	var wave := TotemHazard.new()
	wave.fight = self
	wave.wave = true
	wave.returns = stack.size() == 2
	var halfSize := (_arenaShape.shape as RectangleShape2D).size / 2
	var radius := 0.0
	for corner in [Vector2(-halfSize.x, -halfSize.y), Vector2(halfSize.x, -halfSize.y), halfSize, Vector2(-halfSize.x, halfSize.y)]:
		radius = maxf(radius, centre.distance_to(_arenaShape.to_global(corner)))
	wave.outerRadius = radius + 48
	wave.top_level = true
	add_child(wave)
	wave.global_position = centre

func contactHit(player: Player, point: Vector2, radius: float) -> bool:
	if not player.get_collision_layer_value(PhysicsLayers.PLAYER) or point.distance_to(player.global_position) > radius:
		return false
	player.takeDamage(1)
	return true

func hasLooseHead() -> bool:
	return stack.size() + impaled + killed < heads.size()

func headLanded() -> void:
	if stateMachine.currentState.name == &"StateTopple":
		stateMachine.interrupt("StateRecovery")

func resumeState() -> String:
	if stack.is_empty():
		return "StateLoose"
	return "StateRoll" if stack.size() == 1 else "StateThinking"

func regenerate(head: TotemHead) -> void:
	if finished or head.fight != self or head not in heads or head in stack or head.phase not in [&"Fallen", &"Downed"]:
		return
	head.hp = head.maxHp
	head.fractionDamage = 0
	head.stateMachine.interrupt("Attached")
	head.set_deferred("collision_layer", 0)
	if stack.is_empty():
		global_position = head.global_position
	stack.append(head)
	lift = 0
	lean = 0
	if stack.size() > 1:
		global_position = centre
	# A head still shedding owns the landing callback and the following grace period.
	if stateMachine.currentState.name != &"StateTopple":
		stateMachine.interrupt(resumeState(), {"pause": 0.6})
	layoutStack()

func useChalice(head: TotemHead, player: Player) -> void:
	if _isAwake and not finished and head.fight == self and head.phase == &"Downed" and head.chaliceTarget.canUse(player):
		_resolve(head, false)

func useStake(playerIndex: int) -> void:
	if finished:
		return
	for head in heads:
		if head.puller == hunter(playerIndex) and head.phase == &"Downed" and head.global_position.distance_to(stake.global_position) <= 96:
			_resolve(head, true)
			return

func _resolve(head: TotemHead, entrap: bool) -> void:
	head.stateMachine.interrupt("Resolved")
	head.animatedSprite.play("downed")
	head.set_deferred("collision_layer", 0)
	if entrap:
		head.global_position = stake.global_position + Vector2(0, -impaled * 16)
		impaled += 1
	else:
		head.hide()
		killed += 1
	if killed + impaled == heads.size():
		finished = true
		stateMachine.interrupt("StateCleared")
		var outcome := GlobalConstants.ChaliceChoice.ENTRAP if killed == 0 else GlobalConstants.ChaliceChoice.KILL
		GlobalStates.session.chaliceChoices[BOSS_ID] = outcome
		completed.emit(outcome)

## The root sprite represents the top attached head and owns the stack hurtbox.
func spriteForStackPosition(index: int) -> AnimatedSprite2D:
	return animatedSprite if index == stack.size() - 1 else stack[index].animatedSprite

func layoutStack() -> void:
	queue_redraw()
	animatedSprite.visible = not stack.is_empty()
	hurtbox.set_deferred("disabled", stack.is_empty())
	for i in stack.size():
		var head := stack[i]
		var top := i == stack.size() - 1
		head.global_position = global_position
		head.animatedSprite.visible = not top
		head.animatedSprite.position = Vector2(-sin(lean) * i * 18, lift - i * 18)
		head.animatedSprite.rotation = lean
		head.z_index = i + 1
		head.veil.hide()
		if top:
			animatedSprite.position = head.animatedSprite.position
			animatedSprite.rotation = lean
			animatedSprite.z_index = i + 1
			animatedSprite.modulate = head.animatedSprite.modulate
			$AnimatedSprite2D/Veil.scale.y = 2 * (1 + i * 0.6)
			hurtbox.position.y = lift - i * 9
			var capsule := hurtbox.shape as CapsuleShape2D
			capsule.set_deferred("height", 48 + i * 18)

func _draw() -> void:
	if stack.is_empty():
		return
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.48))
	draw_circle(Vector2.ZERO, 24, Color("1b2426aa"))
	if landingMarker.is_finite():
		draw_set_transform(to_local(landingMarker), 0, Vector2(1, 0.55))
		draw_arc(Vector2.ZERO, 34, 0, TAU, 32, Color("dcc489"), 2)
