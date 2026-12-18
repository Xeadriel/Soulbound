class_name SaveManager extends RefCounted
## User-facing names never become filesystem paths.
var lastError := ""
var _root: String

func _init(root := "user://saves") -> void:
	_root = ProjectSettings.globalize_path(root)
	if DirAccess.make_dir_recursive_absolute(_root.path_join("backups")) != OK:
		lastError = "Cannot create save directory."

func _file(id: String) -> String:
	if id == "recovery":
		return "recovery.json"
	if id.length() == 32 and id.is_valid_hex_number(false):
		return "slot_"+id+".json"
	return ""

func _decode(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var input := FileAccess.open(path,FileAccess.READ)
	if not input or input.get_length() > 8388608:
		return {}
	var parser := JSON.new()
	if parser.parse(input.get_as_text()) != OK or not parser.data is Dictionary:
		return {}
	var data: Dictionary = parser.data
	if not data.get("label") is String or not data.get("timestamp") is String or not data.get("checkpoint") is String:
		return {}
	if not data.get("shared") is Dictionary or GameSession.new().applyShared(data.shared) != OK:
		return {}
	return CheckpointState.new().migrate(data)

func readSlot(id: String) -> Dictionary:
	lastError = ""
	var file := _file(id)
	if file:
		var data := _decode(_root.path_join(file))
		if data:
			return data
		var backup := _decode(_root.path_join("backups").path_join(file))
		if backup:
			lastError = "Recovered from backup."
			return backup
	lastError = "Save missing, damaged or incompatible."
	return {}

func listSlots() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var seen := {}
	for dir in [_root,_root.path_join("backups")]:
		for file in DirAccess.get_files_at(dir):
			var id := file.get_basename().trim_prefix("slot_")
			if file != _file(id) or seen.has(id):
				continue
			seen[id] = true
			var data := readSlot(id)
			list.append({"id":id,"label":data.get("label","Damaged save"),"area":str(data.get("checkpoint","")).get_file(),
				"time":int(data.get("shared",{}).get("playtime",0)),"timestamp":data.get("timestamp",""),"warning":lastError})
	list.sort_custom(func(a,b): return a.timestamp > b.timestamp)
	return list

func createSlot(label: String, data: Dictionary) -> String:
	var id := Crypto.new().generate_random_bytes(16).hex_encode()
	if _write(id,label,data) != OK:
		return ""
	return id

func writeSlot(id: String, data: Dictionary, confirmed: bool) -> Error:
	if not confirmed or id == "recovery":
		return ERR_UNAUTHORIZED
	var old := readSlot(id)
	return _write(id,old.label,data) if old else ERR_INVALID_DATA

func renameSlot(id: String, label: String) -> Error:
	var old := readSlot(id)
	if not old or id == "recovery":
		return ERR_INVALID_DATA
	return _write(id,label,old)

func deleteSlot(id: String, confirmed: bool) -> Error:
	if not confirmed or id == "recovery" or not _file(id):
		return ERR_UNAUTHORIZED
	for dir in [_root.path_join("backups"),_root]:
		var path: String = dir.path_join(_file(id))
		if FileAccess.file_exists(path):
			var error := DirAccess.remove_absolute(path)
			if error:
				return error
	return OK

func writeRecovery(data: Dictionary) -> Error:
	return _write("recovery","Recovery Autosave",data)

func _write(id: String, label: String, original: Dictionary) -> Error:
	lastError = "Could not save. Check the slot name and available disk space."
	var file := _file(id)
	if not file or label.strip_edges().is_empty():
		return ERR_INVALID_PARAMETER
	var path := _root.path_join(file)
	var tmp := path + ".tmp"
	var backup := _root.path_join("backups").path_join(file)
	var data := original.duplicate(true)
	data.label = label.strip_edges().left(48)
	data.timestamp = Time.get_datetime_string_from_system(false,true)
	var out := FileAccess.open(tmp,FileAccess.WRITE)
	if not out:
		return FileAccess.get_open_error()
	out.store_string(JSON.stringify(data))
	out.close()
	if not _decode(tmp):
		return ERR_INVALID_DATA
	if _decode(path):
		if DirAccess.copy_absolute(path,backup+".tmp") != OK or not _decode(backup+".tmp"):
			return ERR_FILE_CANT_WRITE
		if DirAccess.rename_absolute(backup+".tmp",backup) != OK:
			return ERR_FILE_CANT_WRITE
	if DirAccess.rename_absolute(tmp,path) != OK:
		return ERR_FILE_CANT_WRITE
	lastError = ""
	return OK
