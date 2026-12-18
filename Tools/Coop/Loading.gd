extends Node

func run() -> void:
	var gate = LoadBarrier.new()
	gate.begin(8,["h","g"])
	assert(not gate.acknowledge(8,"g"))
	assert(not gate.acknowledge(8,"g"))
	assert(not gate.acknowledge(7,"h"))
	assert(gate.acknowledge(8,"h"))
	GlobalStates.startNewGame()
	var data = GlobalStates.session.captureShared()
	var other = GameSession.new()
	assert(other.applyShared(data) == OK)
	assert(other.captureShared() == data)
	assert(other.bottles.size() == 1)
	var bytes := PackedByteArray()
	bytes.resize(901)
	var received := []
	NetworkSession.blobReceived.connect(func(_kind,payload): received.append(payload))
	for offset in [0,900]:
		NetworkSession._chunk({"kind":&"initial","id":1,"size":901,"offset":offset,"bytes":bytes.slice(offset,offset+900),"digest":NetworkSession._checksum(bytes)})
	assert(received == [bytes])
	bytes.resize(8388609)
	assert(NetworkSession.sendBlob(&"initial",bytes) == ERR_INVALID_DATA)
	print("PASS Loading")
