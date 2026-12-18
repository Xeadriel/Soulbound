class_name PlayerReplica extends RefCounted
## Remote poses are presentation samples. Only recovery resumes a state machine.

var revision := 0
var _samples: Array[Vector2] = []
var _times: Array[int] = []

func snap(position: Vector2, value: int) -> void:
	revision = value
	_samples = [position]
	_times = [Time.get_ticks_msec()]

func pushPose(atMs: int, position: Vector2, value: int) -> void:
	if value < revision or not position.is_finite():
		return
	if value > revision:
		_samples.clear()
		_times.clear()
		revision = value
	if _times and atMs <= _times.back():
		_samples[-1] = position
		return
	_samples.append(position)
	_times.append(atMs)
	if _times.size() > 10:
		_samples.pop_front()
		_times.pop_front()

func sample(atMs: int) -> Vector2:
	if _times.size() == 1 or atMs <= _times[0]:
		return _samples[0]
	var i := 1
	while i < _times.size()-1 and _times[i] < atMs:
		i += 1
	var t := minf(atMs,_times[i]+100)
	return _samples[i-1].lerp(_samples[i],(t-_times[i-1])/float(_times[i]-_times[i-1]))

func capture(player: Player) -> Dictionary:
	return {"pos":player.global_position,"facing":player.facing,"hp":player.hp,
		"block":player.isBlocking,"redirect":player.playerIndex == 1 and player.partner.isShielded,
		"solid":player.get_collision_layer_value(PhysicsLayers.PLAYER),
		"anim":player.animatedSprite.animation,"frame":player.animatedSprite.frame,
		"machine":player.stateMachine.captureState(),"revision":revision}

func apply(player: Player, frame: Dictionary) -> void:
	if frame.get("revision",-1) < revision or not frame.get("pos") is Vector2 or not frame.pos.is_finite():
		return
	pushPose(Time.get_ticks_msec(),frame.pos,frame.revision)
	player.facing = frame.facing
	if player.hp != frame.hp:
		var change: int = frame.hp-player.hp
		player.hp = frame.hp
		if change < 0:
			player.damaged.emit(-change)
		else:
			player.healed.emit(change)
	player.isBlocking = frame.block
	if player.playerIndex == 1:
		player.partner.isShielded = frame.redirect
	player.set_collision_layer_value(PhysicsLayers.PLAYER,frame.solid)
	if player.animatedSprite.sprite_frames.has_animation(frame.anim):
		player.animatedSprite.play(frame.anim)
		player.animatedSprite.frame = frame.frame
	player.stateMachine.restoreState(frame.machine)
