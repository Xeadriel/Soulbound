extends Node

func run() -> void:
	var buffer = SnapshotBuffer.new()
	var a = var_to_bytes({"revision":10})
	var b = var_to_bytes({"revision":11})
	assert(buffer.push(2,10,0,1,a,NetworkSession._checksum(a)))
	var hash = NetworkSession._checksum(b)
	assert(not buffer.push(2,11,1,2,b.slice(8),hash))
	assert(buffer.latest().revision == 10)
	assert(not buffer.push(2,11,1,2,b.slice(8),hash))
	assert(buffer.push(2,11,0,2,b.slice(0,8),hash))
	assert(buffer.latest().revision == 11)
	assert(not buffer.push(2,12,0,1,a,"bad"))
	assert(buffer.latest().revision == 11)
	print("PASS Recovery")
