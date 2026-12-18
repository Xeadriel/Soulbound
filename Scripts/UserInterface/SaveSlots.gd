extends VBoxContainer
## Slot names and IDs stay on this machine. Only loaded progress crosses the wire.
signal selected(id: String)
var saves := SaveManager.new()
var _slots: Array[Dictionary] = []
var _pending := ""

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	%Load.pressed.connect(_select)
	%NewSave.pressed.connect(_save)
	%Rename.pressed.connect(_rename)
	%Delete.pressed.connect(_ask.bind("Delete"))
	%Overwrite.pressed.connect(_ask.bind("Overwrite"))
	$Confirm.confirmed.connect(_confirm)
	$List.item_selected.connect(_picked)
	openForPause()

func openForLobby(canSelect: bool) -> void:
	%Load.visible = true
	%Load.disabled = not canSelect
	%NewSave.hide()
	%Overwrite.hide()
	_refresh()

func openForPause() -> void:
	%Load.hide()
	%NewSave.show()
	%Overwrite.show()
	_refresh()

func _refresh() -> void:
	_slots = saves.listSlots()
	$List.clear()
	for row in _slots:
		$List.add_item("%s   %s   %02d:%02d:%02d   %s" % [row.label,row.area,row.time/3600,(row.time/60)%60,row.time%60,row.timestamp])
	if _slots:
		$List.select(0)
	_picked(0)

func _picked(index: int) -> void:
	var locked: bool = _slots.is_empty() or _slots[index].id == "recovery"
	for button in [%Delete,%Overwrite,%Rename]:
		button.disabled = locked
	$Status.text = _slots[index].warning if _slots else "No saves yet"

func _id() -> String:
	return _slots[$List.selected].id if $List.selected >= 0 else ""

func _select() -> void:
	if _id():
		selected.emit(_id())

func _ask(action: String) -> void:
	_pending = action
	$Confirm.dialog_text = "%s %s?" % [action,_slots[$List.selected].label]
	$Confirm.popup_centered()

func _confirm() -> void:
	if _pending == "Delete":
		_result(saves.deleteSlot(_id(),true))
	else:
		_save(true)

func _rename() -> void:
	_result(saves.renameSlot(_id(),$Name.text))

func _result(error: Error) -> void:
	_refresh()
	$Status.text = "Done" if error == OK else error_string(error)

func _save(overwrite := false) -> void:
	PauseCoordinator.hold(&"save",true)
	var data := CheckpointState.new().capture(ReplicationManager.world,GlobalStates.session)
	var error := OK
	if overwrite:
		error = saves.writeSlot(_id(),data,true)
	elif not saves.createSlot($Name.text,data):
		error = ERR_FILE_CANT_WRITE
	PauseCoordinator.hold(&"save",false)
	_result(error)
