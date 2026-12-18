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
	var provider := FakeProvider.new()
	var other := FakeProvider.new()
	add_child(other)
	NetworkSession.attach(provider)
	NetworkSession.host()
	GameSessionController.configure("guest","host",["host","guest"],true)
	var rm := ReplicationManager
	rm.live = true
	rm.publish(&"action",2,{})
	provider.pairWith(other)
	var received := []
	other.received.connect(func(_sender,packet): received.append(bytes_to_var(packet)[3].seq))
	rm.publish(&"pauseRequest",2,{})
	provider.flush()
	assert(received == [1,2])
	print("PASS Frames")
