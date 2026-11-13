extends WorldObject
## The puller uses the ordinary interact action at the stake to impale the tethered head.

signal impaleRequested(playerIndex: int)

func onInteract(playerIndex: int) -> void:
	impaleRequested.emit(playerIndex)
