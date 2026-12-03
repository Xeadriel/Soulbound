class_name StateConversation extends StatePlayer
## Holds a hunter while the shared dialogue panel owns the initiating player's input.

var conversation: NpcConversation

func enter(_previous_state_path: String, data := {}) -> void:
	conversation = data["conversation"]
	player.isConversing = true
	player.velocity = Vector2.ZERO
	player.idleAnimation()

func physicsProcess(_delta: float) -> void:
	player.velocity = Vector2.ZERO
	if not is_instance_valid(conversation) or not conversation.active:
		transition(STATEIDLE)

func exit() -> void:
	player.isConversing = false
	conversation = null
