class_name LoadBarrier extends RefCounted

var _epoch := 0
var _pending: Array[String] = []

func begin(epoch: int, members: Array[String]) -> void:
	_epoch = epoch
	_pending = members.duplicate()

func acknowledge(epoch: int, user: String) -> bool:
	if epoch != _epoch or user not in _pending:
		return false
	_pending.erase(user)
	return _pending.is_empty()
