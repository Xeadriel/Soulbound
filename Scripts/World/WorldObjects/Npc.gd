class_name Npc extends WorldObject
## A stationary conversation partner built from the same properties as other world objects.

## Keeps authored conversations separate from the placed NPC scene.
@export var dialogue: DialogueResource
## Allows one resource to provide multiple conversation entry points later.
@export var dialogueTitle := "greeting"
## Explicit map references keep a preview's hunters separate from other instanced maps.
@export var players: Array[Player] = []

@onready var conversation: NpcConversation = $Conversation
@onready var interactable: PropertyInteractable = $PropertyInteractable

func _ready() -> void:
	$PropertyCollidable.staticBody.collision_layer = PhysicsLayers.bit(PhysicsLayers.PLAYER)

func onInteract(playerIndex: int) -> void:
	for player in players:
		if is_instance_valid(player) and player.playerIndex == playerIndex and interactable.overlaps_body(player):
			conversation.startConversation(dialogue, dialogueTitle, player, players)
			return

## Preview teleports and overview must not leave the hunters in a conversation state.
func endConversation() -> void:
	conversation.finish()

func captureLive() -> Dictionary:
	var data := super.captureLive()
	data.dialogue = conversation.captureLive()
	return data

func applyLive(data: Dictionary) -> void:
	super.applyLive(data)
	conversation.applyLive(data.dialogue)
