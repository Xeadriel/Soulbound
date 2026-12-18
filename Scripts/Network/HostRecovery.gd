class_name HostRecovery extends RefCounted
## A migration keeps the twin assignments, even when Steam issues new peer IDs.

var survivor := ""
var missing := ""
var epoch := 0
var active := false
var confirmed := false
var admitted := false
var synchronized := false
var saveFailed := false

func reserve(local: String, other: String, previous: int) -> void:
	survivor = local
	missing = other
	epoch = previous+1
	active = false
	confirmed = false
	admitted = false
	synchronized = false
	saveFailed = false

func lost(user: String) -> void:
	if user != missing or active:
		return
	active = true
	PauseCoordinator.hold(&"disconnect",true)

func confirmSuccessor(user: String, value: int) -> bool:
	if not active or value != epoch or user != survivor:
		return false
	confirmed = true
	return true

func admit(user: String, value: int) -> bool:
	if not confirmed or user != missing or value != epoch:
		return false
	admitted = true
	return true

func resume(value: int) -> bool:
	if value != epoch or not admitted or not synchronized:
		return false
	active = false
	PauseCoordinator.hold(&"disconnect",false)
	return true

func save() -> void:
	var checkpoint := CheckpointState.new().capture(ReplicationManager.world,GlobalStates.session)
	saveFailed = SaveManager.new().writeRecovery(checkpoint) != OK
