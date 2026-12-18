extends TileMapLayer

func _enter_tree() -> void:
	WorldStart.ensureLocal()

func _ready() -> void:
	if ReplicationManager.bindWorld(self) != OK:
		push_error("World registration failed")
