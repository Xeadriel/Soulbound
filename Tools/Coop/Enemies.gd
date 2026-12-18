extends Node

func run() -> void:
	GameSessionController.configure("g","h",["h","g"],true)
	var enemy = load("res://Scenes/Enemies/Goblin.tscn").instantiate()
	add_child(enemy)
	enemy.wake()
	assert(not enemy.stateMachine.is_physics_processing())
	var replica = EnemyReplica.new()
	var data = replica.capture(enemy)
	replica.apply(enemy,data)
	assert(enemy.hp == data.hp)
	print("PASS Enemies")
