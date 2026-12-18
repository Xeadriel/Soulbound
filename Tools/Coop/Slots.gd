extends Node

func run() -> void:
	var root = "user://test_" + str(Time.get_ticks_usec())
	var saves = SaveManager.new(root)
	GlobalStates.startNewGame()
	var d = {"schema":1,"content":1,"checkpoint":"Start","map":"World","objects":{},"shared":GlobalStates.session.captureShared()}
	var a = saves.createSlot("Run",d)
	var b = saves.createSlot("Run",d)
	assert(a != b and saves.listSlots().size() == 2)
	assert(saves.deleteSlot(b,false) != OK)
	assert(saves.writeSlot(a,d,false) != OK)
	assert(saves.writeRecovery(d) == OK)
	assert(saves.readSlot(b).checkpoint == d.checkpoint)
	assert(saves.readSlot("../other").is_empty())
	assert(saves.writeSlot(a,d,true) == OK)
	var broken := FileAccess.open(root.path_join("slot_" + a + ".json"),FileAccess.WRITE)
	broken.store_string("{")
	broken.close()
	assert(saves.readSlot(a).checkpoint == d.checkpoint)
	assert(saves.renameSlot(b,"Other") == OK)
	assert(saves.deleteSlot(b,true) == OK)
	assert(saves.readSlot(b).is_empty())
	print("PASS Slots")
