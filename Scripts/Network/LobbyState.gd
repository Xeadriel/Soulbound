class_name LobbyState extends RefCounted
## Only the lobby owner edits the authoritative assignment.

var members: Array[String] = []
var owners: Array[String] = ["",""]
var confirmed := {}
var slot := ""
var revision := 0
var allowFriends := false

func reset(host: String, guest: String) -> void:
	members = [host,guest]
	owners = ["",""]
	slot = ""
	confirmed.clear()
	revision += 1

## Joining or leaving invalidates readiness without discarding the host's save.
func replaceGuest(user: String) -> void:
	for twin in 2:
		if owners[twin] != members[0]:
			owners[twin] = ""
	members[1] = user
	confirmed.clear()
	revision += 1

func choose(user: String, twin: int) -> bool:
	if not user or user not in members or twin not in [0,1] or owners[twin] != "":
		return false
	if user in owners:
		owners[owners.find(user)] = ""
	owners[twin] = user
	confirmed.clear()
	revision += 1
	return true

func ready(user: String, value: bool) -> bool:
	if not user or user not in owners or "" in owners:
		return false
	confirmed[user] = value
	return true

func selectSave(user: String, id: String) -> bool:
	if user != members[0] or slot == id:
		return false
	slot = id
	confirmed.clear()
	revision += 1
	return true

func canStart() -> bool:
	return "" not in owners and confirmed.get(owners[0],false) and confirmed.get(owners[1],false)

func capture() -> Dictionary:
	return {"members":members,"owners":owners,"ready":confirmed,"revision":revision,"allow":allowFriends}

func apply(data: Dictionary) -> void:
	members.assign(data.members)
	owners.assign(data.owners)
	revision = data.revision
	confirmed = data.ready
	allowFriends = data.allow
