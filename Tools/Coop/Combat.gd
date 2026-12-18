extends Node

func run() -> void:
	var hits = CombatEvents.new()
	hits.beginSwing(1)
	assert(hits.recordContact(1,42))
	assert(not hits.recordContact(1,42))
	assert(hits.recordContact(1,43))
	hits.beginSwing(1)
	assert(hits.recordContact(1,42))
	var shot = MagicShot.new()
	var replica = ProjectileReplica.new()
	shot.speed = 99
	var data = replica.capture(shot)
	shot.speed = 1
	replica.apply(shot,data)
	assert(shot.speed == 99)
	shot.free()
	print("PASS Combat")
