class_name SnapshotBuffer extends RefCounted
## Keep the last complete transfer available while its successor arrives.
var _epoch := -1
var _revision := -1
var _count := 0
var _checksum := ""
var _parts := {}
var _size := 0
var complete := PackedByteArray()

func push(epoch: int, revision: int, index: int, total: int, chunk: PackedByteArray, checksum: String) -> bool:
	if epoch < _epoch or (epoch == _epoch and revision < _revision):
		return false
	if total < 1 or total > 9321 or index < 0 or index >= total or chunk.is_empty() or chunk.size() > 900:
		return false
	if epoch != _epoch or revision != _revision:
		_epoch = epoch
		_revision = revision
		_count = total
		_checksum = checksum
		_parts.clear()
		_size = 0
	if _count != total or checksum != _checksum or _parts.has(index) or _size+chunk.size() > 8388608:
		return false
	_parts[index] = chunk
	_size += chunk.size()
	if _parts.size() != total:
		return false
	var bytes := PackedByteArray()
	for i in total:
		bytes.append_array(_parts[i])
	if NetworkSession._checksum(bytes) != checksum:
		return false
	complete = bytes
	return true

func latest() -> Dictionary:
	if complete.is_empty():
		return {}
	var data = bytes_to_var(complete)
	return data if data is Dictionary else {}
