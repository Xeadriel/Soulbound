extends Node

func run() -> void:
	var recovery = HostRecovery.new()
	recovery.reserve("g","h",6)
	recovery.lost("h")
	assert(PauseCoordinator.isPaused())
	assert(not recovery.admit("stranger",7))
	assert(not recovery.resume(6))
	assert(recovery.confirmSuccessor("g",7))
	assert(recovery.admit("h",7))
	assert(not recovery.resume(7))
	assert(PauseCoordinator.isPaused())
	PauseCoordinator.reset()
	print("PASS Migration")
