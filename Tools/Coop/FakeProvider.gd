class_name FakeProvider extends NetworkProvider
## Tests own the delivery clock so paused sessions need no Steam login.

var _other: FakeProvider
func pairWith(other: FakeProvider) -> void:
	_other = other
	other._other = self

func localId() -> String:
	return str(get_instance_id())

func initialize() -> Error:
	return OK

func sendReliable(data: PackedByteArray) -> Error:
	return _schedule(data,true)

func sendUnreliable(data: PackedByteArray) -> Error:
	return _schedule(data,false)

func flush() -> void:
	advance(2000)

func leaveLobby() -> void:
	_pending.clear()
	if is_instance_valid(_other):
		_other._other = null
		_other._pending.clear()
		_other.disconnected.emit(localId())
	_other = null

var _rng := RandomNumberGenerator.new()
var _elapsed := 0
var _delay := 0
var _jitter := 0
var _loss := 0
var _ordered := 0
var _pending := []

func impair(rttMs: int, lossPercent: int, jitterMs: int, seedValue: int) -> void:
	_rng.seed = seedValue
	_delay = rttMs/2
	_jitter = jitterMs
	_loss = lossPercent
	_ordered = _elapsed

func _schedule(data: PackedByteArray, reliable: bool) -> Error:
	if not is_instance_valid(_other):
		return ERR_UNCONFIGURED
	var due := _elapsed + maxi(0,_delay+_rng.randi_range(-_jitter,_jitter))
	if _rng.randi_range(0,99) < _loss:
		if not reliable:
			return OK
		due += maxi(100,_delay*2)
	if reliable:
		due = maxi(due,_ordered)
		_ordered = due
	_pending.append([due,data.duplicate()])
	return OK

func advance(ms: int) -> void:
	_elapsed += ms
	var waiting := _pending
	_pending = []
	for packet in waiting:
		if packet[0] <= _elapsed:
			if is_instance_valid(_other):
				_other.received.emit(localId(),packet[1])
		else:
			_pending.append(packet)

func createLobby() -> Error:
	joined.emit("test",localId())
	return OK

func joinLobby(id: String) -> Error:
	if id != "test" or not _other:
		return ERR_UNCONFIGURED
	joined.emit(id,_other.localId())
	var ids: Array[String] = [_other.localId(),localId()]
	membersChanged.emit(ids)
	_other.membersChanged.emit(ids)
	return OK

func setJoinable(_value: bool) -> Error:
	return OK
