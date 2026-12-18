extends Node

func run() -> void:
	var p = PauseCoordinator
	assert(p.requestMenu(true,0,0))
	assert(not p.requestMenu(true,0,0))
	p.hold(&"disconnect",true)
	assert(p.requestMenu(false,0,1))
	assert(p.isPaused())
	p.hold(&"disconnect",false)
	assert(not p.isPaused())
	print("PASS Pause")
