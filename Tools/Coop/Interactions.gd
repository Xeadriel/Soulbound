extends Node

func run() -> void:
	var replica = InteractionReplica.new()
	var a = Player.new()
	var b = Player.new()
	ReplicationManager.registry.bindSpawn(1,a)
	ReplicationManager.registry.bindSpawn(2,b)
	replica.travel([Vector2(12,8),Vector2(24,8)],5)
	replica.travel([Vector2.ZERO,Vector2.ZERO],4)
	assert(b.global_position == Vector2(24,8))
	a.free()
	b.free()
	print("PASS Interactions")
