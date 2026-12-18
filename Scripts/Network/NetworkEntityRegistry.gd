class_name NetworkEntityRegistry extends RefCounted
## IDs are session-scoped. The frozen digest describes the authored world only.

signal registered(id: int)
signal removed(id: int)
const GROUP := &"NetworkEntities"
var _world: Node
var _nodes := {}
var _ids := {}
var _retired := {}
var _counters := [0,0,0]
var _digest := ""

func indexWorld(world: Node) -> Error:
	if not world.is_inside_tree() or _digest:
		return ERR_UNCONFIGURED
	_world = world
	var records := []
	var next := 3
	for node in world.get_tree().get_nodes_in_group(GROUP):
		if not world.is_ancestor_of(node):
			continue
		var id := next
		if node is Player:
			id = node.playerIndex+1
			if id not in [1,2]:
				return ERR_INVALID_DATA
		else:
			next += 1
		if bindSpawn(id,node) != OK:
			return ERR_ALREADY_EXISTS
		var script := node.get_script() as Script
		records.append([id,str(world.get_path_to(node)),node.get_class(),script.resource_path if script else ""])
	if not _nodes.has(1) or not _nodes.has(2):
		return ERR_INVALID_DATA
	records.sort_custom(func(a,b): return a[0]<b[0])
	_digest = JSON.stringify(records).sha256_text()
	return OK

func registryDigest() -> String:
	return _digest

func keyFor(node: Node) -> String:
	return _world.scene_file_path + "/" + str(_world.get_path_to(node))

func idFor(node: Node) -> int:
	return _ids.get(node,0)

func resolve(id: int) -> Node:
	return _nodes.get(id)

func ids() -> Array:
	return _nodes.keys()

func bindSpawn(id: int, node: Node) -> Error:
	if id <= 0 or _nodes.has(id) or _ids.has(node) or _retired.has(id):
		return ERR_INVALID_DATA
	_nodes[id] = node
	_ids[node] = id
	node.tree_exiting.connect(retire.bind(id),CONNECT_ONE_SHOT)
	registered.emit(id)
	return OK

func allocate(author: int, node: Node) -> int:
	if author not in [0,1,2]:
		return 0
	_counters[author] += 1
	var id: int = ((author+1)<<48) + _counters[author]
	return id if bindSpawn(id,node) == OK else 0

func retire(id: int) -> void:
	if id >= (1 << 48):
		_retired[id] = true
	if _nodes.has(id):
		_ids.erase(_nodes[id])
		_nodes.erase(id)
		_retired[id] = true
		removed.emit(id)

func capture() -> Dictionary:
	return {"digest":_digest,"counters":_counters.duplicate(),"retired":_retired.duplicate()}

func restore(data: Dictionary) -> Error:
	if data.get("digest") != _digest or not data.get("counters") is Array or data.counters.size()!=3 or not data.get("retired") is Dictionary:
		return ERR_INVALID_DATA
	_counters = data.counters.duplicate()
	for id in data.retired:
		retire(id)
	_retired.merge(data.retired)
	return OK
