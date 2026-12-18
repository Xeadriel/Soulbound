extends Node

func run() -> void:
	var a = FakeProvider.new()
	var b = FakeProvider.new()
	add_child(a)
	add_child(b)
	var inbox := []
	b.received.connect(func(sender,data): inbox.append([sender,data]))
	a.pairWith(b)
	assert(a.sendReliable(PackedByteArray([7])) == OK)
	assert(inbox.is_empty())
	get_tree().paused = true
	a.flush()
	assert(inbox == [[a.localId(),PackedByteArray([7])]])
	a.shutdown()
	a.shutdown()
	assert(a.sendReliable(PackedByteArray()) != OK)
	get_tree().paused = false
	print("PASS Provider")
