class_name GameSession extends Resource
## Everything that belongs in a save file: inventory, quick slots, map progress.
## GlobalStates.session holds the running game's session (null when no game runs).

signal inventoryChanged(item: GlobalConstants.ItemIndices, count: int)
signal quickSlotsChanged(playerIndex: int)
## A bottle was added, filled or emptied.
signal bottlesChanged

const PLAYER_COUNT := 2
const QUICK_SLOT_COUNT := 4

@export var inventory : Dictionary[GlobalConstants.ItemIndices, int] = {}
## quickSlots[playerIndex][GlobalConstants.QuickSlotIndices] = item id
@export var quickSlots : Array[Array] = []
## What each bottle the players own holds, one entry per bottle. Both players share
## them. Bottles are never used up; inventory[BOTTLE] is how many there are.
@export var bottles : Array[GlobalConstants.BottleContent] = []
## Names of the rooms the players have been in (used as a set).
@export var seenRooms : Dictionary[String, bool] = {}
## Name of the room a player entered last, empty before the first room.
@export var currentRoom : String = ""
@export var currentDungeon : String
## Results of completed boss encounters, keyed by boss name.
@export var chaliceChoices: Dictionary[StringName, GlobalConstants.ChaliceChoice] = {}

var checkpointKey := ""
var bosses: Array[String] = []
var flags := {}
var playtime := 0

func _init() -> void:
	for item in GlobalConstants.ItemIndices.values():
		inventory[item] = 0
	for playerIndex in PLAYER_COUNT:
		var slots := []
		slots.resize(QUICK_SLOT_COUNT)
		slots.fill(GlobalConstants.ItemIndices.NOTHING)
		quickSlots.append(slots)

# --- inventory ---

func getItemCount(item : GlobalConstants.ItemIndices) -> int:
	return inventory.get(item, 0)

func setItemCount(item : GlobalConstants.ItemIndices, count : int) -> void:
	inventory[item] = count
	inventoryChanged.emit(item, count)

func addItem(item : GlobalConstants.ItemIndices, amount : int = 1) -> void:
	setItemCount(item, getItemCount(item) + amount)

## Takes [param amount] of the item out of the inventory. Returns false (and takes
## nothing) if there are not enough.
func removeItem(item : GlobalConstants.ItemIndices, amount : int = 1) -> bool:
	if getItemCount(item) < amount:
		return false
	setItemCount(item, getItemCount(item) - amount)
	return true

# --- bottles ---

## Gives the players another bottle holding [param content].
func addBottle(content := GlobalConstants.BottleContent.EMPTY) -> void:
	bottles.append(content)
	setItemCount(GlobalConstants.ItemIndices.BOTTLE, bottles.size())
	bottlesChanged.emit()

## How many bottles hold [param content].
func bottlesWith(content : GlobalConstants.BottleContent) -> int:
	return bottles.count(content)

## Empties the first bottle holding [param content]. Returns false (and changes
## nothing) if no bottle holds it.
func takeFromBottle(content : GlobalConstants.BottleContent) -> bool:
	var index := bottles.find(content)
	if index == -1:
		return false
	bottles[index] = GlobalConstants.BottleContent.EMPTY
	bottlesChanged.emit()
	return true

## Fills every empty bottle with [param content]. Returns how many were filled.
func fillEmptyBottles(content : GlobalConstants.BottleContent) -> int:
	var filled := 0
	for i in bottles.size():
		if bottles[i] == GlobalConstants.BottleContent.EMPTY:
			bottles[i] = content
			filled += 1
	if filled > 0:
		bottlesChanged.emit()
	return filled

# --- quick slots ---

func getQuickSlotItem(playerIndex : int, slot : GlobalConstants.QuickSlotIndices) -> GlobalConstants.ItemIndices:
	return quickSlots[playerIndex][slot]

## Puts an item into a quick slot. If the item already sits in another of the
## player's slots, the two slots swap. Returns false for items that cannot be equipped.
func assignQuickSlot(playerIndex : int, slot : GlobalConstants.QuickSlotIndices, item : GlobalConstants.ItemIndices) -> bool:
	var data := ItemDatabase.getItem(item)
	if data == null or not data.equippable:
		return false
	var slots : Array = quickSlots[playerIndex]
	var previousSlot := slots.find(item)
	if previousSlot != -1:
		slots[previousSlot] = slots[slot]
	slots[slot] = item
	quickSlotsChanged.emit(playerIndex)
	return true

# --- map ---

func markRoomVisited(roomName : String) -> void:
	currentRoom = roomName
	seenRooms[roomName] = true

## Transfer value data only. Slot arrays must not alias a running session.
func captureShared() -> Dictionary:
	return {"checkpoint":checkpointKey,"bosses":bosses.duplicate(),"flags":flags.duplicate(true),"playtime":playtime,"items":inventory.values(), "slots":quickSlots.duplicate(true),
		"bottles":bottles.duplicate(), "rooms":seenRooms.keys(), "room":currentRoom,
		"dungeon":currentDungeon, "choices":chaliceChoices.duplicate()}

func applyShared(data: Dictionary) -> Error:
	for field in ["items","slots","bottles","rooms"]:
		if not data.get(field) is Array:
			return ERR_INVALID_DATA
	if not data.get("room") is String or not data.get("dungeon") is String or not data.get("choices") is Dictionary:
		return ERR_INVALID_DATA
	if data.items.size() != inventory.size() or data.slots.size() != PLAYER_COUNT:
		return ERR_INVALID_DATA
	for count in data.items:
		if not _integer(count,1000000):
			return ERR_INVALID_DATA
	for row in data.slots:
		if not row is Array or row.size() != QUICK_SLOT_COUNT:
			return ERR_INVALID_DATA
		for item in row:
			if not _integer(item,inventory.size()-1):
				return ERR_INVALID_DATA
	if data.items[GlobalConstants.ItemIndices.BOTTLE] != data.bottles.size():
		return ERR_INVALID_DATA
	for content in data.bottles:
		if not _integer(content,GlobalConstants.BottleContent.size()-1):
			return ERR_INVALID_DATA
	for room in data.rooms:
		if not room is String:
			return ERR_INVALID_DATA
	for boss in data.choices:
		if not (boss is String or boss is StringName) or not _integer(data.choices[boss],GlobalConstants.ChaliceChoice.size()-1):
			return ERR_INVALID_DATA
	if not data.get("bosses") is Array or not data.get("flags") is Dictionary or not data.get("checkpoint") is String or not _integer(data.get("playtime"),2147483647):
		return ERR_INVALID_DATA
	for key in data.bosses:
		if not key is String:
			return ERR_INVALID_DATA
	checkpointKey = data.checkpoint
	bosses.assign(data.bosses)
	flags = data.flags.duplicate(true)
	playtime = int(data.playtime)
	for i in inventory:
		inventory[i] = int(data.items[i])
	for i in PLAYER_COUNT:
		quickSlots[i] = data.slots[i].map(func(v): return int(v))
	bottles.clear()
	for content in data.bottles:
		bottles.append(int(content))
	seenRooms.clear()
	for room in data.rooms:
		seenRooms[room] = true
	currentRoom = data.room
	currentDungeon = data.dungeon
	chaliceChoices.clear()
	for boss in data.choices:
		chaliceChoices[StringName(boss)] = int(data.choices[boss])
	for i in inventory:
		inventoryChanged.emit(i,inventory[i])
	bottlesChanged.emit()
	for i in PLAYER_COUNT:
		quickSlotsChanged.emit(i)
	return OK

func _integer(value: Variant, highest: int) -> bool:
	return (value is int or value is float) and value >= 0 and value <= highest and value == int(value)
