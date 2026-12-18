class_name InteractionReplica extends RefCounted

var revision := 0

func capture() -> Dictionary:
	var registry := ReplicationManager.registry
	return {"revision":revision,"positions":[registry.resolve(1).global_position,registry.resolve(2).global_position]}

func apply(data: Dictionary) -> Error:
	if not data.get("positions") is Array or data.positions.size() != 2:
		return ERR_INVALID_DATA
	var points: Array[Vector2] = []
	points.assign(data.positions)
	travel(points,data.revision)
	return OK

func travel(positions: Array[Vector2], value: int) -> void:
	if value <= revision:
		return
	revision = value
	for i in 2:
		ReplicationManager.registry.resolve(i+1).global_position = positions[i]
		ReplicationManager.twins[i].snap(positions[i],revision)
	if is_instance_valid(ReplicationManager.world):
		ReplicationManager.world.get_node("2DObjects/AutoCamera").snapToPlayers()
	if GameSessionController.isWorldAuthority():
		ReplicationManager.publish(&"travel",0,capture())
