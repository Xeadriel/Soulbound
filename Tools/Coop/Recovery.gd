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
	NetworkSession.localGame()
	var rm := ReplicationManager
	rm.latest = {"waves":{8:{"pending":[[Vector2.ZERO,0,0.1]],"owned":[]}}}
	var wave := {"pending":[],"owned":[123]}
	rm._applyFrame("A",&"spawnEnemy",123,{"spawner":8,"wave":wave})
	assert(rm.latest.waves[8] == wave)
	rm.beginRejoin()
	assert(rm.latest.waves[8] == wave)
	print("PASS Recovery")
