class_name CombatSuspension extends Node
## Pauses participating actors without stopping the camera, dialogue or unrelated rooms.

## Rooms opt in so empty-room and navigation waits remain independent of combat pauses.
signal suspensionChanged(suspended: bool)

## Optional dialogue panel whose input must stay active while combat waits.
@export var conversation: NpcConversation

## The travel owner supplies the participants once for this area.
var players: Array[Player] = []
var _reasons: Dictionary[StringName, bool] = {}
var _savedModes: Dictionary[int, int] = {}

func _ready() -> void:
	# Signals from inside a nested NPC scene are lost when the world is repacked.
	if is_instance_valid(conversation):
		conversation.conversationStarted.connect(setPaused.bind(&"dialogue", true))
		conversation.conversationFinished.connect(setPaused.bind(&"dialogue", false))

## Overlapping pause requests must all finish before combat resumes.
func setPaused(reason: StringName, paused: bool) -> void:
	var wasPaused := not _reasons.is_empty()
	if paused:
		_reasons[reason] = true
	else:
		_reasons.erase(reason)
	var suspended := not _reasons.is_empty()
	if suspended == wasPaused:
		return
	if suspended:
		for player in players:
			hold(player)
		for effect in _playerEffects():
			hold(effect)
	else:
		_restoreModes()
	suspensionChanged.emit(suspended)

## Save each participant once so its original process mode survives the pause.
func hold(node: Node) -> void:
	if _reasons.is_empty() or not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	var id := node.get_instance_id()
	if not _savedModes.has(id):
		_savedModes[id] = node.process_mode
		node.process_mode = Node.PROCESS_MODE_DISABLED

## Discard only the participating hunters' attacks when relocating them.
func clearAttacks() -> void:
	for effect in _playerEffects():
		effect.queue_free()

func _playerEffects() -> Array[Node]:
	var effects: Array[Node] = []
	for node in get_tree().root.find_children("*", "", true, false):
		if node is MagicShot and players.has(node.player):
			effects.append(node)
		elif node is WhipAttack:
			for player in players:
				if player.playerIndex == node.playerIndex:
					effects.append(node)
					break
	return effects

func _restoreModes() -> void:
	# A room reset may have removed some of the actors during a fade.
	for id in _savedModes:
		var node := instance_from_id(id) as Node
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			node.process_mode = _savedModes[id]
	_savedModes.clear()

func _exit_tree() -> void:
	_restoreModes()
