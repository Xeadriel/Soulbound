class_name FrameWindow extends RefCounted

var _epoch := 0
var _seen := {}

func reset(epoch: int) -> void:
	_epoch = epoch
	_seen.clear()

func accept(epoch: int, source: String, stream: String, sequence: int) -> bool:
	var key := [source,stream]
	if epoch != _epoch or sequence <= _seen.get(key,0):
		return false
	_seen[key] = sequence
	return true
