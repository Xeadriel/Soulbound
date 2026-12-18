class_name State extends Node
## Base class for all states. Override the methods you need.

## Emitted when the state finishes and wants to transition to another state.
## Use transition() instead of emitting this directly.
@warning_ignore("unused_signal")
signal finished(_next_state_path: String, _data: Dictionary)

## True while this is the state machine's current state. Set by the state machine.
var isActive := false

## Asks the state machine to switch to another state. Does nothing if this state is
## no longer active, so a late timer or animation callback cannot switch the state
## after something else already did.
func transition(nextStatePath: String, data: Dictionary = {}) -> void:
	if isActive:
		finished.emit(nextStatePath, data)

## Called by the state machine on the engine's main loop tick.
func process(_delta: float) -> void:
	pass

## Called by the state machine on the engine's physics update tick.
func physicsProcess(_delta: float) -> void:
	pass

## Called by the state machine upon changing the active state. The `data` parameter
## is a dictionary with arbitrary data the state can use to initialize itself.
func enter(_previous_state_path: String, _data := {}) -> void:
	pass

## Called by the state machine before changing the active state. Use this function
## to clean up the state.
func exit() -> void:
	pass

## Optional interruption hook shared by players and enemies. Cleanup still belongs in exit().
func getInterrupted(_newState: String) -> void:
	pass

## Called by the state machine when the owner's AnimatedSprite2D finishes an
## animation while this state is active.
func onAnimationFinished(_animationName: String) -> void:
	pass

## Retain simple state-local progress without serializing node references.
func captureState() -> Dictionary:
	var values := {}
	for field in get_property_list():
		if field.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not field.usage & PROPERTY_USAGE_EDITOR:
			var value = get(field.name)
			if typeof(value) in [TYPE_BOOL,TYPE_INT,TYPE_FLOAT,TYPE_VECTOR2,TYPE_VECTOR2I]:
				values[field.name] = value
	return values

func restoreState(data: Dictionary) -> Error:
	var current := captureState()
	for key in current:
		if data.has(key) and typeof(current[key]) == typeof(data[key]):
			set(key,data[key])
	return OK
