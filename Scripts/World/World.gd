extends TileMapLayer

func _enter_tree() -> void:
	WorldStart.ensureLocal()

func _ready() -> void:
	if OS.is_debug_build() and GameSessionController.isOnline():
		add_child(load("res://Scenes/UserInterface/Menu/NetworkDiagnostics.tscn").instantiate())
	if ReplicationManager.bindWorld(self) != OK:
		push_error("World registration failed")
		return
	if GlobalStates.session.checkpointKey.is_empty():
		$StartCheckpoint.activate(0)
	var registry := ReplicationManager.registry
	for id in registry.ids():
		var enemy := registry.resolve(id)
		if enemy is MiniBossDeathHighPriest or enemy is SeveredTotem:
			enemy.died.connect(_defeated.bind(registry.keyFor(enemy)))

func _defeated(key: String) -> void:
	if GameSessionController.isWorldAuthority() and key not in GlobalStates.session.bosses:
		GlobalStates.session.bosses.append(key)

var _elapsed := 0.0

func _process(delta: float) -> void:
	if GameSessionController.isWorldAuthority():
		_elapsed += delta
		if _elapsed >= 1.0:
			_elapsed -= 1.0
			GlobalStates.session.playtime += 1
