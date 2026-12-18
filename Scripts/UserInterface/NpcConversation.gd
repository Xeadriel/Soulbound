class_name NpcConversation extends CanvasLayer
## Displays Dialogue Manager lines while only the initiating hunter advances the conversation.

## Maps can suspend combat without pausing this panel or changing its controls.
signal conversationStarted
signal conversationFinished

var active := false
var _participants: Array[Player] = []
var _initiator: Player
var _resource: DialogueResource
var _line: DialogueLine
var _loading := false
var _generation := 0

@onready var _speaker: Label = $Panel/Margin/Content/Speaker
@onready var _text: DialogueLabel = $Panel/Margin/Content/Text
@onready var _hint: Label = $Panel/Margin/Content/Hint

func _ready() -> void:
	hide()
	set_process(false)

## Uses explicit participants because multiple standalone maps can be instanced in one tree.
func startConversation(resource: DialogueResource, title: String, initiator: Player, participants: Array[Player]) -> void:
	if active or resource == null or participants.is_empty():
		return
	for player in participants:
		if not is_instance_valid(player) or not player.can_process() or player.isConversing:
			return
	active = true
	_generation += 1
	_resource = resource
	_initiator = initiator
	_participants = participants.duplicate()
	InputBuffer.discardPresses()
	for player in _participants:
		player.stateMachine.interrupt("StateConversation", {"conversation": self})
	_hint.text = "%s: continue" % [_actionName(initiator.inputProfile.interact)] if initiator.inputProfile else ""
	show()
	set_process(true)
	conversationStarted.emit()
	_showLine(title)

func _process(_delta: float) -> void:
	if not is_instance_valid(_initiator):
		finish()
		return
	var input := _initiator.inputProfile

	if input and InputBuffer.consumePress(input.interact) and not _loading:
		if GameSessionController.isWorldAuthority():
			advance(_initiator.playerIndex)
		else:
			ReplicationManager.transactions.request(_initiator.playerIndex,ReplicationManager.registry.idFor(get_parent()),&"talk",{})

func _showLine(key: String) -> void:
	_loading = true
	var generation := _generation
	var line: DialogueLine = await _resource.get_next_dialogue_line(key)
	if not active or generation != _generation:
		return
	_loading = false
	if line == null:
		finish()
		return
	_line = line
	_speaker.text = line.character
	_text.dialogue_line = line
	_text.type_out()

## Idempotent so normal completion, cancellation and scene removal all release the hunters.
func finish() -> void:
	if not active:
		return
	active = false
	_generation += 1
	_loading = false
	_text.is_typing = false
	for player in _participants:
		if not is_instance_valid(player):
			continue
		var state := player.stateMachine.currentState as StateConversation
		if state != null and state.conversation == self:
			player.stateMachine.interrupt("StateIdle")
	_participants.clear()
	_initiator = null
	_line = null
	_resource = null
	InputBuffer.discardPresses()
	hide()
	set_process(false)
	conversationFinished.emit()

func _exit_tree() -> void:
	finish()

func _actionName(action: StringName) -> String:
	var events := InputMap.action_get_events(action)
	return events[0].as_text().trim_suffix(" (Physical)") if not events.is_empty() else String(action)

func currentLineKey() -> String:
	return str(_line.id) if _line else ""

func captureLive() -> Dictionary:
	if not active or not _line:
		return {}
	return {"key":currentLineKey(),"speaker":_speaker.text,"text":_line.text,
		"initiator":_initiator.playerIndex,"next":_line.next_id}

func applyLive(data: Dictionary) -> void:
	if data.is_empty():
		finish()
		return
	if not active:
		var npc := get_parent() as Npc
		_resource = npc.dialogue
		_participants = npc.players.duplicate()
		for participant in _participants:
			if participant.playerIndex == data.initiator:
				_initiator = participant
		if not _initiator:
			return
		active = true
		for participant in _participants:
			participant.stateMachine.interrupt("StateConversation",{"conversation":self})
		show()
		set_process(true)
		_hint.text = "%s: continue" % _actionName(_initiator.inputProfile.interact) if _initiator.inputProfile else ""
		conversationStarted.emit()
	if currentLineKey() != data.key:
		_line = DialogueLine.new()
		_line.id = data.key
		_line.text = data.text
		_line.next_id = data.next
		_speaker.text = data.speaker
		_text.text = data.text

func advance(twin: int) -> void:
	if not active or _loading or not _line or twin != _initiator.playerIndex:
		return
	if _text.is_typing:
		_text.skip_typing()
	else:
		_showLine(_line.next_id)
