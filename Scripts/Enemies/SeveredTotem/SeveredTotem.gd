class_name SeveredTotem extends Node2D
## Coordinates the moving stack. Detached heads keep independent timers, including while the last head rolls.

signal completed(outcome: GlobalConstants.ChaliceChoice)

enum Phase { DORMANT, REST, CHORUS, SPIN, STOMP, WOBBLE, RECOIL, SHEDDING, GRACE, ROLL, LOOSE, CLEARED }

const HEAD := preload("res://Scenes/Enemies/TotemHead.tscn")
const FIREBALL := preload("res://Scenes/Enemies/Fireball.tscn")
const BOSS_ID := &"SeveredTotem"

## World-space limits for a rolling head's centre, inset from the physical arena walls.
@export var arenaBounds := Rect2(-432, -174, 864, 348)
@export var stake: WorldObject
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

var phase := Phase.DORMANT
var finished := false
var heads: Array[TotemHead] = []
var stack: Array[TotemHead] = []
var players: Array[Player] = []
var impaled := 0
var killed := 0
var jumpsLeft := 0
var nonStomps := 0
var stompLimit := 0

var _base: Vector2
var _from: Vector2
var _goal: Vector2
var _clock := 0.0
var _beat := 0
var _aim: Player
var _rollDirection := Vector2.RIGHT
var _contactCooldown: Dictionary[Player, float] = {}
var _lean := 0.0
var _lift := 0.0
var _fallDirection := Vector2.ZERO

func _ready() -> void:
	_base = global_position
	players.assign(get_tree().get_nodes_in_group(&"Players"))
	for i in 3:
		var head: TotemHead = HEAD.instantiate()
		head.fight = self
		head.tier = i
		add_child(head)
		heads.append(head)
		stack.append(head)
	_layoutStack()
	var room := Room.containing(self)
	if room != null and not room.isAwake:
		room.awakened.connect(wake, CONNECT_ONE_SHOT)
	else:
		wake()

func wake() -> void:
	stompLimit = randi_range(4, 5)
	_rest(1.2)

func hunter(index: int) -> Player:
	for p in players:
		if p.playerIndex == index:
			return p
	return null

func limitPoint(point: Vector2) -> Vector2:
	return point.clamp(arenaBounds.position, arenaBounds.end)

func isPulling(player: Player) -> bool:
	for head in heads:
		if head.puller == player:
			return true
	return false

func _physics_process(delta: float) -> void:
	if finished or phase == Phase.DORMANT:
		return
	for p in players:
		_contactCooldown[p] = maxf(0, _contactCooldown.get(p, 0.0) - delta)
		if InputBuffer.consumePress(p.inputProfile.chalice):
			useChalice(p)
	if finished:
		return
	_clock -= delta
	match phase:
		Phase.REST:
			if _clock <= 0:
				_chooseAttack()
		Phase.CHORUS, Phase.SPIN:
			if _clock <= 0:
				_fireBeat()
		Phase.STOMP:
			_jump()
		Phase.WOBBLE:
			_lean = sin(_clock * 22) * 0.27
			if _clock <= 0:
				_recoil()
		Phase.RECOIL:
			var t := clampf(1 - _clock / 0.4, 0, 1)
			_base = _from.lerp(global_position, t)
			_lift = -30 * sin(PI * t)
			if _clock <= 0:
				_spawnWave()
				_rest(1.0)
		Phase.SHEDDING:
			_lean = lerpf(_lean, 0.0, delta * 2)
		Phase.GRACE:
			if _clock <= 0:
				_resumeStack()
		Phase.ROLL:
			_roll(delta)
	_layoutStack()

func _rest(seconds: float) -> void:
	phase = Phase.REST
	_clock = seconds
	_lift = 0
	_lean = 0

func _chooseAttack() -> void:
	if stack.size() < 2:
		_resumeStack()
		return
	# Weights are 4 / 4 / 1. A single long spin still counts as just one attack.
	var roll := randi_range(0, 8)
	if nonStomps >= stompLimit or roll == 8:
		phase = Phase.STOMP
		nonStomps = 0
		stompLimit = randi_range(4, 5)
		jumpsLeft = randi_range(5, 10)
		_nextJump()
		return
	nonStomps += 1
	phase = Phase.CHORUS if roll < 4 else Phase.SPIN
	_aim = players.pick_random()
	for head in heads:
		if head.puller != null:
			_aim = head.puller
			break
	_beat = 0
	_clock = 0.6

func _fireBeat() -> void:
	if phase == Phase.CHORUS:
		var head := stack[_beat]
		var origin := head.global_position + head.graphicOffset
		var aim := origin.direction_to(_aim.global_position)
		var count := 3 - head.tier
		for i in count:
			_shot(origin, aim.rotated((i - (count - 1) * 0.5) * 0.21))
		_beat += 1
		_clock = 0.26
		if _beat >= stack.size():
			_rest(0.85)
	else:
		for head in stack:
			var angle := head.tier * TAU / 3 + _beat * (0.32 if head.tier % 2 == 0 else - 0.32)
			_shot(_base + head.graphicOffset, Vector2.from_angle(angle))
		_beat += 1
		_clock = 0.21
		if _beat == 12:
			_rest(1.0)

func _shot(origin: Vector2, direction: Vector2) -> void:
	var fireball: Fireball = FIREBALL.instantiate()
	fireball.speed = 158
	fireball.damage = 1
	fireball.launch(direction)
	var parent := Projectile.spawnParent(get_tree())
	parent.add_child(fireball)
	fireball.global_position = origin

func _nextJump() -> void:
	_from = _base
	_goal = global_position + Vector2.from_angle(randf() * TAU) * randf_range(22, 69)
	_clock = 0.52

func _jump() -> void:
	var t := clampf(1 - _clock / 0.52, 0, 1)
	_base = _from.lerp(_goal, t)
	_lift = -39 * sin(PI * t)
	if _clock > 0:
		return
	for p in players:
		contactHit(p, _base, 44)
	_dropBoulders()
	jumpsLeft -= 1
	if jumpsLeft > 0:
		_nextJump()
	elif _hasLooseHead():
		_recoil()
	else:
		phase = Phase.WOBBLE
		_clock = wobbleDuration

func shortenStomp() -> void:
	if phase == Phase.STOMP:
		jumpsLeft = maxi(1, jumpsLeft - jumpsRemovedPerHit)

func _dropBoulders() -> void:
	var roll := randf()
	var count := 1 if roll < 0.55 else (2 if roll < 0.91 else 3)
	for i in count:
		var p: Player = players.pick_random()
		var point := limitPoint(p.global_position)
		if i > 0 or randf() > 0.45:
			point = _nearbyBoulderPoint(point)
		var rock := TotemHazard.new()
		rock.fight = self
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

func _recoil() -> void:
	phase = Phase.RECOIL
	_lean = 0
	_from = _base
	_clock = 0.4

func _spawnWave() -> void:
	var wave := TotemHazard.new()
	wave.fight = self
	wave.wave = true
	wave.returns = stack.size() == 2
	wave.outerRadius = global_position.distance_to(arenaBounds.get_center()) + arenaBounds.size.length() / 2 + 48
	add_child(wave)

func contactHit(player: Player, point: Vector2, radius: float) -> bool:
	if not player.get_collision_layer_value(PhysicsLayers.PLAYER) or point.distance_to(player.global_position) > radius:
		return false
	player.takeDamage(1)
	return true

func _hasLooseHead() -> bool:
	return stack.size() + impaled + killed < heads.size()

func whipStack(head: TotemHead, player: Player) -> void:
	if stack.is_empty() or head != stack.back() or phase not in [Phase.WOBBLE, Phase.ROLL]:
		return
	var direction := _base.direction_to(player.global_position)
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	var wasStacked := stack.size() > 1
	stack.pop_back()
	if wasStacked:
		# The falling stack sweeps the space between its feet and the head's release point.
		var tip := _base + direction * 46
		for p in players:
			var nearest := Geometry2D.get_closest_point_to_segment(p.global_position, _base, tip)
			contactHit(p, nearest, 27)
		_lean = direction.x * 0.8
		_fallDirection = direction
		head.global_position = tip
	phase = Phase.SHEDDING
	head.fitHurtbox(0, 0)
	head.stateMachine.interrupt("Shed", {"direction": direction, "distance": 114 if wasStacked else 28})
	_layoutStack()

func headLanded() -> void:
	if phase == Phase.SHEDDING:
		phase = Phase.GRACE
		_lean = 0
		_clock = gracePeriod

func _resumeStack() -> void:
	if stack.size() == 1:
		phase = Phase.ROLL
		_rollDirection = Vector2.from_angle(randf_range(0.4, 0.95)).rotated(randi_range(0, 3) * PI / 2)
	elif stack.size() > 1:
		_rest(0.6)
	else:
		phase = Phase.LOOSE

func _roll(delta: float) -> void:
	var proposed := _base + _rollDirection * 154 * delta
	_base = limitPoint(proposed)
	if proposed != _base:
		if proposed.x != _base.x:
			_rollDirection.x *= -1
		if proposed.y != _base.y:
			_rollDirection.y *= -1
		for i in 6:
			_shot(_base, Vector2.from_angle(i * TAU / 6))
	_lean = wrapf(_lean + delta * 5, -PI, PI)
	for p in players:
		if _contactCooldown[p] <= 0 and contactHit(p, _base, 37):
			_contactCooldown[p] = 0.75

func regenerate(head: TotemHead) -> void:
	head.hp = head.maxHp
	head.fractionDamage = 0
	head.stateMachine.interrupt("Attached")
	if stack.is_empty():
		_base = head.global_position
	stack.append(head)
	stack.sort_custom(func(a: TotemHead, b: TotemHead): return a.tier < b.tier)
	_lift = 0
	_lean = 0
	if stack.size() > 1:
		_base = global_position
	_resumeStack()
	_layoutStack()

func useChalice(player: Player) -> void:
	var nearest: TotemHead
	var distance := 62.0
	for head in heads:
		var d := player.global_position.distance_to(head.global_position)
		if head.phase == &"Downed" and d <= distance:
			distance = d
			nearest = head
	if nearest != null:
		_resolve(nearest, false)

func useStake(playerIndex: int) -> void:
	if finished:
		return
	for head in heads:
		if head.puller == hunter(playerIndex) and head.phase == &"Downed" and head.global_position.distance_to(stake.global_position) <= 96:
			_resolve(head, true)
			return

func _resolve(head: TotemHead, entrap: bool) -> void:
	head.stateMachine.interrupt("Resolved")
	head.set_deferred("collision_layer", 0)
	if entrap:
		head.global_position = stake.global_position + Vector2(0, -impaled * 16)
		impaled += 1
	else:
		head.hide()
		killed += 1
	if killed + impaled == heads.size():
		finished = true
		phase = Phase.CLEARED
		var outcome := GlobalConstants.ChaliceChoice.ENTRAP if killed == 0 else GlobalConstants.ChaliceChoice.KILL
		GlobalStates.session.chaliceChoices[BOSS_ID] = outcome
		completed.emit(outcome)

func _layoutStack() -> void:
	queue_redraw()
	for i in stack.size():
		var head := stack[i]
		head.global_position = _base
		head.graphicOffset = Vector2(-sin(_lean) * i * 18, _lift - i * 18)
		head.tilt = _lean
		if phase == Phase.SPIN:
			head.tilt = sin((_beat - _clock / 0.21) * 0.9 + i * PI / 2) * 0.45
		elif phase == Phase.SHEDDING:
			head.graphicOffset += _fallDirection * (i + 1) * 10.0
		head.z_index = i + 1
		head.highlighted = phase == Phase.WOBBLE or (phase == Phase.CHORUS and i == _beat)
		head.veilLength = stack.size() if i == stack.size() - 1 else 0
		if head.veilLength > 0:
			head.fitHurtbox(i * 18.0, _lift)
		var layer := PhysicsLayers.bit(PhysicsLayers.ENEMY) if i == stack.size() - 1 else 0
		if head.collision_layer != layer:
			head.set_deferred("collision_layer", layer)

func _draw() -> void:
	if stack.is_empty():
		return
	var centre := to_local(_base)
	draw_set_transform(centre, 0, Vector2(1, 0.48))
	draw_circle(Vector2.ZERO, 24, Color("1b2426aa"))
	if phase == Phase.STOMP:
		draw_set_transform(to_local(_goal), 0, Vector2(1, 0.55))
		draw_arc(Vector2.ZERO, 34, 0, TAU, 32, Color("dcc489"), 2)
