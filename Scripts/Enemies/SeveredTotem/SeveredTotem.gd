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
## Raw attack damage needed to earn an earlier Stomp, even against a zero-HP head.
@export_range(1, 50, 1) var staggerThreshold := 12
## Time to get into whip range and topple the stack after its last stomp.
@export var wobbleDuration := 2.5
## Starts only once a shed head comes to rest.
@export var damageWindow := 5.0
## At zero HP both hunters share this time to reach the stake or use the chalice.
@export var choiceWindow := 12.0
## Gives the hunters a free moment after landing, even when the base is about to start rolling.
@export var gracePeriod := 1.2
## Keep the full grace period grounded, then rise before the next action.
@export_range(0.01, 1.0, 0.01) var standUpDuration := 0.25
@export_range(0, 3, 1) var jumpsRemovedPerHit := 1
## Boulder routes leave room around both hunters and other impacts.
@export var boulderWarningTime := 0.85
@export var singleBoulderChance := 0.2
@export var doubleBoulderChance := 0.65
@export var boulderSeparation := 72.0
@export var boulderHunterClearance := 60.0
@export var boulderRouteMinimum := 72.0
@export var boulderRouteMaximum := 150.0
@export var wavePassTime := 1.1
@export var waveTurnaroundTime := 0.75
## Faster than the roaming base so a returning head can catch it.
@export var headReturnSpeed := 300.0
@export var reattachDistance := 50.0
## Gives the joining head time to rise visibly into its new stack position.
@export var reattachDuration := 0.6

## Warning time accommodates the hunter's remaining whip animation.
@export_range(0.0, 3.0, 0.05) var fallWindupDuration := 0.65
## Accelerating motion ends with the stack impact and head release.
@export_range(0.01, 2.0, 0.01) var fallDuration := 0.25

var fallDirection := Vector2.ZERO
var fallProgress := 0.0
var fallSpacing := 0.0
var fallWarning := false
var finished := false
var heads: Array[TotemHead] = []
var stack: Array[TotemHead] = []
var impaled := 0
var killed := 0
var stagger := 0
var _staggerTime := 0.0
var waveWarning := false
var reattachmentWave := false
var _returnQueue: Array[TotemHead] = []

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

func _physics_process(delta: float) -> void:
	# Stack states own movement; the ordinary enemy separation step would shift the stack.
	_staggerTime += delta
	_tryBeginReattachment()
	if canBuildStagger():
		layoutStack()

## Loose heads already give the hunters an objective; a lone head is always whippable.
func canBuildStagger() -> bool:
	return _isAwake and not finished and stack.size() > 1 and not hasLooseHead() and stateMachine.currentState.name in [&"StateThinking", &"StateChorus", &"StateSpin"]

func takeDamage(amount: int, _source: Node2D = null) -> void:
	if amount > 0 and _isAwake and not finished and not stack.is_empty():
		stack.back().damageAttached(amount)
		if canBuildStagger():
			stagger = mini(stagger + amount, staggerThreshold)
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

func shoot(origin: Vector2, direction: Vector2, shotSpeed := 158.0) -> void:
	var fireball: Fireball = FIREBALL.instantiate()
	fireball.speed = shotSpeed
	fireball.damage = 1
	fireball.launch(direction)
	var parent := Projectile.spawnParent(get_tree())
	parent.add_child(fireball)
	fireball.global_position = origin

func dropBoulders() -> Array[TotemHazard]:
	var roll := randf()
	var count := 1 if roll < singleBoulderChance else (2 if roll < singleBoulderChance + doubleBoulderChance else 3)
	var snapshots: Array[Vector2] = []
	for player: Player in players:
		snapshots.append(player.global_position)
	var target: Vector2 = snapshots.pick_random()
	var placements: Array[Vector2] = [limitPoint(target)]
	var rocks: Array[TotemHazard] = []
	for i in count:
		var point := placements[0]
		if i > 0:
			point = _nearbyBoulderPoint(target, snapshots, placements)
			if not point.is_finite():
				continue
			placements.append(point)
		var rock := TotemHazard.new()
		rock.fight = self
		rock.fallTime = boulderWarningTime
		rock.top_level = true
		add_child(rock)
		rock.global_position = point
		rocks.append(rock)
	return rocks

func _nearbyBoulderPoint(target: Vector2, snapshots: Array[Vector2], placements: Array[Vector2]) -> Vector2:
	var angle := randf() * TAU
	for i in 32:
		var distance := lerpf(boulderRouteMinimum, boulderRouteMaximum, float(i / 8) / 3.0)
		var point := limitPoint(target + Vector2.from_angle(angle + i * TAU / 8) * distance)
		var clear := true
		for hunterPosition in snapshots:
			if point.distance_to(hunterPosition) < boulderHunterClearance:
				clear = false
		for placed in placements:
			if point.distance_to(placed) < boulderSeparation:
				clear = false
		if clear:
			return point
	return Vector2.INF

func spawnWave() -> TotemHazard:
	var wave := TotemHazard.new()
	wave.fight = self
	wave.wave = true
	wave.returns = stack.size() == 2
	wave.waveTime = wavePassTime
	wave.turnaroundTime = waveTurnaroundTime
	var halfSize := (_arenaShape.shape as RectangleShape2D).size / 2
	var radius := 0.0
	for corner in [Vector2(-halfSize.x, -halfSize.y), Vector2(halfSize.x, -halfSize.y), halfSize, Vector2(-halfSize.x, halfSize.y)]:
		radius = maxf(radius, centre.distance_to(_arenaShape.to_global(corner)))
	wave.outerRadius = radius + 48
	wave.top_level = true
	add_child(wave)
	wave.global_position = centre
	return wave

func contactHit(player: Player, point: Vector2, radius: float) -> bool:
	if not player.get_collision_layer_value(PhysicsLayers.PLAYER) or point.distance_to(player.global_position) > radius:
		return false
	player.takeDamage(1)
	return true

func hasLooseHead() -> bool:
	return stack.size() + impaled + killed < heads.size()

func headLanded(head: TotemHead) -> void:
	if stateMachine.currentState == $StateMachine/StateTopple and $StateMachine/StateTopple.head == head:
		stateMachine.interrupt("StateRecovery")

## Pose survives head release; only the impact warning ends at that point.
func clearFallPose() -> void:
	fallDirection = Vector2.ZERO
	fallProgress = 0
	fallSpacing = 0
	fallWarning = false

func resumeState() -> String:
	if stack.is_empty():
		return "StateLoose"
	return "StateRoll" if stack.size() == 1 else "StateThinking"

## Expiry closes the interaction window; physical arrival starts reattachment later.
func beginHeadReturn(head: TotemHead) -> void:
	if finished or head.fight != self or head not in heads or head in stack or head.phase not in [&"Fallen", &"Downed"]:
		return
	head.remaining = 0
	head.stateMachine.interrupt("Returning")

## An empty stack reforms at the arena centre rather than teleporting to a loose head.
func headReturnTarget() -> Vector2:
	return centre if stack.is_empty() else global_position

## Arrival order determines stack order; queued arrivals wait for the preceding shockwave.
func requestReattachment(head: TotemHead) -> void:
	if finished or head.fight != self or head not in heads or head.phase != &"Returning" or head in stack:
		return
	if not _returnQueue.has(head):
		_returnQueue.append(head)
	_tryBeginReattachment()

func _tryBeginReattachment() -> void:
	if finished or stateMachine.currentState.name == &"StateReattach" or reattachmentWave:
		return
	while not _returnQueue.is_empty():
		var head: TotemHead = _returnQueue[0]
		if not is_instance_valid(head) or head.phase != &"Returning" or head in stack:
			_returnQueue.pop_front()
			continue
		if head.global_position.distance_to(headReturnTarget()) > reattachDistance + 0.01:
			return
		_returnQueue.pop_front()
		stateMachine.interrupt("StateReattach", {"head": head})
		return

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
		clearFallPose()
		_returnQueue.clear()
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
	var displayLean := lean
	if canBuildStagger():
		displayLean += sin(_staggerTime * 16) * 0.16 * float(stagger) / staggerThreshold
	var basePosition := Vector2(0, lift)
	var topPosition := basePosition
	var fallAngle := wrapf(fallDirection.angle() + PI / 2, -PI, PI) if not fallDirection.is_zero_approx() else 0.0
	for i in stack.size():
		var head := stack[i]
		var top := i == stack.size() - 1
		head.global_position = global_position
		head.animatedSprite.visible = not top
		head.animatedSprite.position = Vector2(-sin(displayLean) * i * 18, lift - i * 18)
		if not fallDirection.is_zero_approx():
			head.animatedSprite.position = Vector2(0, -i * 18).lerp(fallDirection * fallSpacing * i, fallProgress) + Vector2(0, lift)
		head.animatedSprite.rotation = displayLean + fallAngle * fallProgress
		head.z_index = i + 1
		head.veil.hide()
		if top:
			topPosition = head.animatedSprite.position
			animatedSprite.position = head.animatedSprite.position
			animatedSprite.rotation = head.animatedSprite.rotation
			animatedSprite.z_index = i + 1
			animatedSprite.modulate = head.animatedSprite.modulate
			$AnimatedSprite2D/Veil.scale.y = 2 * (1 + i * 0.6)
	var axis := topPosition - basePosition
	hurtbox.position = (basePosition + topPosition) / 2
	hurtbox.rotation = wrapf(axis.angle() + PI / 2, -PI, PI) if not axis.is_zero_approx() else 0.0
	var capsule := hurtbox.shape as CapsuleShape2D
	capsule.set_deferred("height", 48 + axis.length())
	if stack.is_empty():
		animatedSprite.position = Vector2.ZERO
		animatedSprite.rotation = 0

func _draw() -> void:
	if stack.is_empty():
		return
	if waveWarning:
		draw_arc(Vector2.ZERO, 40 + 8 * sin(_staggerTime * 25), 0, TAU, 64, Color("f5dbab"), 3, true)
	if not fallDirection.is_zero_approx() and fallProgress > 0:
		var groundedEnd := fallDirection * fallSpacing * (stack.size() - 1) * fallProgress
		draw_line(Vector2.ZERO, groundedEnd, Color("1b242688"), 36, true)
	if fallWarning:
		var tip := fallDirection * 46
		var shade := Color(0.08, 0.07, 0.09, 0.25 + fallProgress * 0.4)
		draw_line(Vector2.ZERO, tip, shade, 54, true)
		draw_circle(Vector2.ZERO, 27, shade)
		draw_circle(tip, 27, shade)
		draw_arc(tip, 27, 0, TAU, 48, Color("dcc489"), 1, true)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.48))
	draw_circle(Vector2.ZERO, 24, Color("1b2426aa"))
	if landingMarker.is_finite():
		draw_set_transform(to_local(landingMarker))
		draw_arc(Vector2.ZERO, 44, 0, TAU, 32, Color("dcc489"), 2)
