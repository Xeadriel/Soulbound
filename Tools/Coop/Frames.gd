extends Node

func run() -> void:
	var w = FrameWindow.new()
	w.reset(3)
	assert(w.accept(3,"g","pose/1",9))
	assert(not w.accept(3,"g","pose/1",8))
	assert(not w.accept(2,"g","pose/1",10))
	assert(w.accept(3,"g","pose/2",1))
	var clock = ReplicaClock.new()
	var count = 0
	for ms in range(1000):
		if clock.due("pose",ms):
			count += 1
	assert(count == 30)
	print("PASS Frames")
