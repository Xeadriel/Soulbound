class_name FakeProvider extends NetworkProvider
## Tests own the delivery clock so paused sessions need no Steam login.

var _other: FakeProvider
var _queue: Array[PackedByteArray] = []

func pairWith(other: FakeProvider) -> void:
	_other = other
	other._other = self

func localId() -> String:
	return str(get_instance_id())

func initialize() -> Error:
	return OK

func sendReliable(data: PackedByteArray) -> Error:
	if not is_instance_valid(_other):
		return ERR_UNCONFIGURED
	_queue.append(data.duplicate())
	return OK

func sendUnreliable(data: PackedByteArray) -> Error:
	return sendReliable(data)

func flush() -> void:
	var pending := _queue
	_queue = []
	for data in pending:
		if is_instance_valid(_other):
			_other.received.emit(localId(), data)

func leaveLobby() -> void:
	_queue.clear()
	if is_instance_valid(_other):
		_other._other = null
		_other._queue.clear()
		_other.disconnected.emit(localId())
	_other = null
