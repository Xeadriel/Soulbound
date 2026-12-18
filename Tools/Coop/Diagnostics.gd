extends Node

func run() -> void:
	var a = FakeProvider.new()
	var b = FakeProvider.new()
	add_child(a)
	add_child(b)
	a.pairWith(b)
	var inbox := []
	b.received.connect(func(_id,data): inbox.append(data))
	for rtt in [0,50,100,150,250]:
		for loss in [0,1,3,5]:
			for jitter in [0,20]:
				inbox.clear()
				a.impair(rtt,loss,jitter,42)
				for i in 900:
					a.sendUnreliable(PackedByteArray([0]))
					if i%30 == 0:
						a.sendReliable(PackedByteArray([1,i/30]))
					a.advance(33)
				a.advance(2000)
				var events = inbox.filter(func(packet): return packet[0]==1)
				assert(events.size()==30)
				for i in 30:
					assert(events[i][1]==i)
	var client = load("res://Scripts/Network/NetworkSession.gd").new()
	add_child(client)
	var hostPeer := FakeProvider.new()
	var guestPeer := FakeProvider.new()
	NetworkSession.attach(hostPeer)
	client.attach(guestPeer)
	hostPeer.pairWith(guestPeer)
	assert(NetworkSession.host() == OK)
	assert(client.join(NetworkSession.activeLobby()) == OK)
	client._process(0.0)
	guestPeer.flush()
	hostPeer.flush()
	assert(client.lobby.members == [hostPeer.localId(),guestPeer.localId()])
	NetworkSession.submit(&"choice",{"twin":1})
	client.submit(&"choice",{"twin":0})
	guestPeer.flush()
	hostPeer.flush()
	assert(client.lobby.owners == [guestPeer.localId(),hostPeer.localId()])
	for endpoint in [NetworkSession,client]:
		endpoint.submit(&"choice",{"ready":true,"revision":client.lobby.revision})
	guestPeer.flush()
	hostPeer.flush()
	assert(client.playing and NetworkSession.playing)
	print("PASS Diagnostics")
