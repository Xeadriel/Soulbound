extends Node

func run() -> void:
	var r = PlayerReplica.new()
	r.pushPose(0,Vector2.ZERO,3)
	r.pushPose(100,Vector2(100,0),3)
	assert(r.sample(50).is_equal_approx(Vector2(50,0)))
	r.snap(Vector2(8,9),4)
	r.pushPose(110,Vector2.ZERO,3)
	assert(r.sample(155) == Vector2(8,9))
	print("PASS Twins")
