extends Node

func run() -> void:
	var a = FakeProvider.new()
	var b = FakeProvider.new()
	add_child(a)
	add_child(b)
	a.logNetwork = false
	a.invited.emit("private-lobby")
	assert(a.logPath.is_empty())
	a.logNetwork = true
	a.invited.emit("private-lobby")
	a.failed.emit("private-error")
	a.membersChanged.emit(["private-member"])
	var logged = FileAccess.get_file_as_string(a.logPath)
	assert("invited" in logged and "failed" in logged and "members=1" in logged)
	assert("private" not in logged)
	a.logNetwork = false
	a.disconnected.emit("private-member")
	assert(FileAccess.get_file_as_string(a.logPath) == logged)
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
