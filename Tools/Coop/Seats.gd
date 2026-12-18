extends Node

func run() -> void:
	var c = GameSessionController
	assert(c.configure("g","h",["h","g"],true) == OK)
	assert(c.getLocalInputProfile(0) == null)
	assert(c.getLocalInputProfile(1) == PlayerInputProfile.forPlayer(0))
	assert(not c.isWorldAuthority())
	assert(c.configure("A","A",["B","A"],false) == OK)
	assert(c.getLocalInputProfile(0) == PlayerInputProfile.forPlayer(1))
	assert(c.isLocallyControlled(1) and c.isWorldAuthority())
	assert(c.configure("A","A",["A","A"],false) != OK)
	GlobalStates.startNewGame()
	assert(GlobalStates.session.bottles.size() == 1)
	print("PASS Seats")
