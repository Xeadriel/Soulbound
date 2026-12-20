extends Node

func run() -> void:
	var a = FakeProvider.new()
	var b = FakeProvider.new()
	add_child(a)
	add_child(b)
	a.pairWith(b)
	var chest = load("res://Scenes/World/WorldObjects/Chest.tscn").instantiate()
	add_child(chest)
	chest.containingItem = GlobalConstants.ItemIndices.SMALL_KEY
	chest.amount = 1
	var closed = chest.animation
	var rm := ReplicationManager
	assert(rm.registry.bindSpawn(42,chest) == OK)
	var tx := WorldTransactions.new()
	var guest := {}
	var pauseHistory := []
	a.received.connect(func(_sender,packet):
		var command = bytes_to_var(packet)
		if command.action == "open":
			tx.commit(1,42,&"interact",{})
		else:
			PauseCoordinator.requestMenu(command.action == "pause",0,command.revision)
		a.sendReliable(PackedByteArray([2]) + var_to_bytes({"world":tx.capture(),"menu":PauseCoordinator.capture()})))
	b.received.connect(func(_sender,packet):
		if packet[0] == 2:
			var update = bytes_to_var(packet.slice(1))
			guest.clear()
			guest.merge(update.world)
			pauseHistory.append(update.menu.open))
	var inbox := []
	b.received.connect(func(_id,data): inbox.append(data))
	for rtt in [0,50,100,150,250]:
		for loss in [0,1,3,5]:
			for jitter in [0,20]:
				GlobalStates.startNewGame()
				PauseCoordinator.reset()
				chest.play(closed)
				guest.clear()
				pauseHistory.clear()
				inbox.clear()
				b.impair(rtt,loss,jitter,43)
				b.sendReliable(var_to_bytes({"action":"open"}))
				assert(tx.commit(0,42,&"interact",{}))
				a.impair(rtt,loss,jitter,42)
				for i in 900:
					a.sendUnreliable(PackedByteArray([0]))
					if i%30 == 0:
						a.sendReliable(PackedByteArray([1,i/30]))
					if i in [300,600]:
						b.sendReliable(var_to_bytes({"action":"pause" if i == 300 else "resume","revision":0 if i == 300 else 1}))
					b.advance(33)
					a.advance(33)
				a.advance(2000)
				assert(pauseHistory == [false,true,false])
				assert(GlobalStates.session.getItemCount(chest.containingItem) == 1)
				assert(rm.snapshot.digest(guest) == rm.snapshot.digest(tx.capture()))
				var events = inbox.filter(func(packet): return packet[0]==1)
				assert(events.size()==30)
				for i in 30:
					assert(events[i][1]==i)
	rm.registry.retire(42)
	var client = load("res://Scripts/Network/NetworkSession.gd").new()
	add_child(client)
	var hostPeer := FakeProvider.new()
	var guestPeer := FakeProvider.new()
	hostPeer.logNetwork = true
	guestPeer.logNetwork = true
	NetworkSession.attach(hostPeer)
	client.attach(guestPeer)
	hostPeer.pairWith(guestPeer)
	assert(NetworkSession.host() == OK)
	assert(NetworkSession.lobby.selectSave(hostPeer.localId(),"selected"))
	assert(client.join(NetworkSession.activeLobby()) == OK)
	client._process(0.0)
	guestPeer.flush()
	hostPeer.flush()
	assert(NetworkSession.lobby.slot == "selected")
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
	# Drive the real host through the readiness barrier with a simulated guest.
	assert(GameSessionController.configure(hostPeer.localId(),hostPeer.localId(),NetworkSession.lobby.owners,true) == OK)
	GlobalStates.startNewGame()
	rm.begin()
	PauseCoordinator.hold(&"loading",true)
	var world = load("res://Scenes/World/Maps/World.tscn").instantiate()
	add_child(world)
	var initial := []
	client.blobReceived.connect(func(kind,payload):
		if kind == &"initial":
			initial.append(bytes_to_var(payload)))
	client.send(&"digest",{"value":rm.registry.registryDigest()})
	guestPeer.flush()
	hostPeer.flush()
	assert(initial.size() == 1 and initial[0].session == GlobalStates.session.captureShared())
	client.send(&"loaded",{"epoch":rm.epoch()})
	guestPeer.flush()
	await get_tree().create_timer(2.0,true).timeout
	assert(rm.live and not get_tree().paused)
	var poses := []
	client.message.connect(func(_sender,kind,body):
		if kind == &"frame" and body.kind == &"pose":
			poses.append(body.id))
	await get_tree().create_timer(0.35,true).timeout
	hostPeer.flush()
	assert(2 in poses and 1 not in poses)
	var logText = FileAccess.get_file_as_string(hostPeer.logPath)
	assert("Lobby handshake received" in logText)
	assert("Lobby handshake confirmed" in FileAccess.get_file_as_string(guestPeer.logPath))
	assert("loading host=true twin=1" in logText and "packets_s=" in logText)
	assert(hostPeer.localId() not in logText and guestPeer.localId() not in logText)
	print("PASS Diagnostics")
