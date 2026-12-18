class_name LiveSnapshot extends RefCounted
## A live snapshot retains state suppressed by the checkpoint loader.

func capture(_world: Node) -> Dictionary:
	var rm := ReplicationManager
	var table := rm.registry
	var data := {"registry":table.capture(),"objects":rm.transactions.capture(),"players":{},
		"actors":{},"waves":{},"rooms":{},"shots":{},"pause":PauseCoordinator.capture(),
		"revision":rm.transactions.revision,"versions":rm.transactions.versions(),
		"epoch":rm.epoch(),"sequence":rm.sequence(),"travel":rm.interactions.revision}
	for id in table.ids():
		var node := table.resolve(id)
		if node is Player:
			data.players[id] = rm.twins[id-1].capture(node)
		elif node is Enemy:
			var actor := rm.enemies.capture(node)
			actor.type = node.scene_file_path.get_file().get_basename()
			actor.parent = table.idFor(node.get_parent())
			data.actors[id] = actor
		elif node is EnemySpawner:
			data.waves[id] = node.captureWave()
		elif node is Room:
			data.rooms[id] = [node.isAwake,node._bothPlayersWereIn]
		elif node is Projectile:
			data.shots[id] = rm.shots.capture(node)
	return data

func digest(data: Dictionary) -> String:
	return JSON.stringify(data,"",true).sha256_text()

func restore(_world: Node, data: Dictionary) -> Error:
	var rm := ReplicationManager
	var table := rm.registry
	for key in ["registry","actors","rooms","players","shots","waves","objects","pause","versions"]:
		if not data.get(key) is Dictionary:
			return ERR_INVALID_DATA
	if data.get("epoch") != rm.epoch() or data.registry.get("digest") != table.registryDigest():
		return ERR_INVALID_DATA
	var rejoining := not rm.live
	var localMage := GameSessionController.isLocallyControlled(1)
	for id in table.ids():
		var node := table.resolve(id)
		if node is Enemy and not data.actors.has(id):
			table.retire(id)
			node.queue_free()
		if node is Projectile and not data.shots.has(id) and (rejoining or not (localMage and node is MagicShot)):
			table.retire(id)
			node.queue_free()
	if rejoining and table.restore(data.registry) != OK:
		return ERR_INVALID_DATA
	for id in data.rooms:
		var room := table.resolve(id) as Room
		if room:
			room.isAwake = data.rooms[id][0]
			room._bothPlayersWereIn = data.rooms[id][1]
	for id in data.actors:
		if not table.resolve(id):
			rm.enemies.receive(&"spawnEnemy",id,data.actors[id])
	for id in data.actors:
		var enemy := table.resolve(id) as Enemy
		if enemy:
			rm.enemies.apply(enemy,data.actors[id])
			enemy.global_position = data.actors[id].pos
	for id in data.shots:
		var magic: bool = (id >> 48) == 2
		if rejoining or not (magic and localMage):
			var owner := GameSessionController.getCharacterOwner(1) if magic else NetworkSession.lobby.members[0]
			rm.shots.receive(owner,&"shot",id,data.shots[id])
	for id in data.players:
		if rejoining or not GameSessionController.isLocallyControlled(id-1):
			rm.twins[id-1].apply(table.resolve(id),data.players[id])
			table.resolve(id).global_position = data.players[id].pos
	rm.transactions.restoreRevision(data.revision,data.versions,data.objects)
	rm.interactions.revision = data.travel
	if rejoining:
		_world.get_node("2DObjects/AutoCamera").snapToPlayers()
	PauseCoordinator.apply(data.pause)
	rm.acceptBaseline(data.sequence)
	return OK
