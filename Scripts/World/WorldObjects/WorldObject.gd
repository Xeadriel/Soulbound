class_name WorldObject extends AnimatedSprite2D
## Base for objects placed in the world. Behaviors such as being interactable,
## collidable or whippable are added as Property* child nodes.

## If true, interacting with this object puts the player into StateInteracting
## until they interact again (e.g. puzzle terminals).
@export var locksPlayerWhileInteracting := false

## Called when a player interacts with this object. playerIndex is 0 or 1.
func onInteract(_playerIndex: int) -> void:
	pass

func appear():
	visible = true
	# add some particles here
	process_mode = Node.PROCESS_MODE_INHERIT

func _enter_tree() -> void:
	add_to_group(&"NetworkEntities")

## Applying a replica must never emit a second reward or lever event.
func captureLive() -> Dictionary:
	var data := {"visible":visible,"animation":animation}
	if self is DoorBase:
		data.open = (self as DoorBase).propertyCollidable.process_mode == PROCESS_MODE_DISABLED
	if self is Door:
		data.unlocked = (self as Door).unlocked
	if self is Lever:
		data.lever = (self as Lever).leverState
	if self is PuzzleTerminal:
		data.users = (self as PuzzleTerminal).whoActivated.duplicate()
	return data

func applyLive(data: Dictionary) -> void:
	visible = data.visible
	if self is Door:
		(self as Door).unlocked = data.unlocked
		(self as Door).isOpen = data.open
	if self is DoorBase:
		# Preserve resting poses such as Closed. Reapplying a snapshot must not replay Close.
		var door := self as DoorBase
		var wasOpen := door.propertyCollidable.process_mode == PROCESS_MODE_DISABLED
		if wasOpen != data.open or animation != data.animation:
			door.setOpen(data.open,data.animation)
	elif sprite_frames and sprite_frames.has_animation(data.animation):
		play(data.animation)
	if self is Lever:
		(self as Lever).leverState = data.lever
	if self is PuzzleTerminal:
		(self as PuzzleTerminal).whoActivated = data.users.duplicate()

func captureProgress() -> Dictionary:
	if self is Chest and animation == "open":
		return captureLive()
	if self is Door and (self as Door).unlocked and (self as Door).key != GlobalConstants.ItemIndices.NOTHING:
		return captureLive()
	return {}
