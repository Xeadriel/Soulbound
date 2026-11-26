extends SceneTree
## Authoring utility: saves real TileMapLayer cells and Room nodes, never generates on play.
## Run with Godot --headless --editor --path . --script res://Tools/BuildDeathTemple.gd.

const TILE := 64
const SOURCE := 2
const FLOOR := Vector2i(3, 5)
const OUTPUT := "res://Scenes/World/Maps/DeathTemple.tscn"
const TILESET := "res://Resources/TileSets/DeathTemple.tres"

var temple: Node2D
var floorCells: Dictionary[Vector2i, bool] = {}
var rooms: Array[Rect2i] = []
var gates: Array[Dictionary] = []
var pillars: Array[Vector2i] = []

func _initialize() -> void:
	_build.call_deferred()

func _node(parent: Node, child: Node, nodeName: String) -> Node:
	child.name = nodeName
	parent.add_child(child)
	child.owner = temple
	return child

func _point(cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE) + Vector2.ONE * TILE / 2.0

func _center(rect: Rect2i) -> Vector2i:
	return rect.position + rect.size / 2

func _carve(rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			floorCells[Vector2i(x, y)] = true

func _detector(parent: Node, nodeName: String, size: Vector2) -> Area2D:
	# Own the shape explicitly: packing an inherited Area would discard child overrides.
	var area := _node(parent, Area2D.new(), nodeName) as Area2D
	area.set_script(load("res://Scripts/World/WorldObjects/Properties/PropertyDetectingPlayer.gd"))
	area.collision_layer = 0
	area.collision_mask = PhysicsLayers.bit(PhysicsLayers.PLAYER_PRESENCE)
	var shape := RectangleShape2D.new()
	shape.size = size
	var collider := _node(area, CollisionShape2D.new(), "CollisionShape2D") as CollisionShape2D
	collider.shape = shape
	area.body_entered.connect(Callable(area, "_on_body_entered"), CONNECT_PERSIST)
	area.body_exited.connect(Callable(area, "_on_body_exited"), CONNECT_PERSIST)
	return area

func _layout() -> void:
	var sizes := [Vector2i(6, 5), Vector2i(9, 7), Vector2i(6, 5), Vector2i(13, 9), Vector2i(6, 5), Vector2i(9, 7), Vector2i(6, 5), Vector2i(15, 17), Vector2i(9, 7)]
	for row in 10:
		var physical: Array[Rect2i] = []
		var x := 1
		for column in 9:
			var size: Vector2i = sizes[column]
			if row == 0 and column >= 6:
				size = Vector2i(9, 7) if column == 7 else Vector2i(6, 5)
			var rect := Rect2i(Vector2i(x, row * 22 + 11 - size.y / 2), size)
			physical.append(rect)
			_carve(rect)
			x += size.x + 1
		if row % 2 == 0:
			physical.reverse()
		rooms.append_array(physical)
	for index in range(1, rooms.size()):
		var a := _center(rooms[index - 1])
		var b := _center(rooms[index])
		if a.y == b.y:
			_carve(Rect2i(Vector2i(mini(a.x, b.x), a.y - 1), Vector2i(absi(a.x - b.x) + 1, 2)))
			var left := rooms[index] if rooms[index].position.x < rooms[index - 1].position.x else rooms[index - 1]
			gates.append({"cell": Vector2i(left.end.x, a.y), "horizontal": false, "stone": index % 3 != 0})
		else:
			_carve(Rect2i(Vector2i(a.x - 1, mini(a.y, b.y)), Vector2i(2, absi(a.y - b.y) + 1)))
			gates.append({"cell": Vector2i(a.x, rooms[index - 1].end.y + 1), "horizontal": true, "stone": true})
	for rect in rooms:
		if rect.size.x >= 13:
			for xOffset in [3, rect.size.x - 4]:
				for yOffset in [2, rect.size.y - 3]:
					var cell := rect.position + Vector2i(xOffset, yOffset)
					pillars.append(cell)
					floorCells.erase(cell)

func _build() -> void:
	if not Engine.is_editor_hint():
		push_error("BuildDeathTemple must run with --editor so inherited scene connections save correctly.")
		quit(1)
		return
	_layout()
	var jungle: TileMapLayer = load("res://Scenes/World/Maps/DraftJungleDungeon.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	var baseline := 0
	for cell in jungle.get_used_cells():
		if jungle.get_cell_tile_data(cell).get_collision_polygons_count(0) == 0:
			baseline += 1
	var tiles: TileSet = jungle.tile_set.duplicate(true)
	jungle.free()
	# Reuse the atlas definitions; give the visible wall faces full-cell collision.
	var atlas: TileSetAtlasSource = tiles.get_source(SOURCE)
	atlas.texture = load("res://Assets/TileSet/wall_sheetx2.png")
	for coords in [Vector2i(3, 4), Vector2i(3, 0), Vector2i(4, 2), Vector2i(3, 2)]:
		var data := atlas.get_tile_data(coords, 0)
		data.set_collision_polygons_count(0, 1)
		data.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-32, -32), Vector2(32, -32), Vector2(32, 32), Vector2(-32, 32)]))
		data.z_index = 0
	tiles.set_physics_layer_collision_layer(0, PhysicsLayers.bit(PhysicsLayers.OBSTACLE))
	DirAccess.make_dir_recursive_absolute("res://Resources/TileSets")
	assert(ResourceSaver.save(tiles, TILESET, ResourceSaver.FLAG_CHANGE_PATH) == OK)
	tiles.take_over_path(TILESET)
	assert(floorCells.size() >= baseline * 5, "Temple needs at least five times jungle floor area")
	temple = Node2D.new()
	temple.name = "DeathTemple"
	temple.set_script(load("res://Scripts/World/DeathTemple.gd"))
	temple.set("jungleFloorCells", baseline)
	temple.set("templeFloorCells", floorCells.size())
	var centers := PackedVector2Array()
	for rect in rooms:
		centers.append(_point(_center(rect)))
	temple.set("roomCenters", centers)
	var backdrop := _node(temple, CanvasLayer.new(), "Backdrop") as CanvasLayer
	backdrop.layer = -10
	var background := _node(backdrop, ColorRect.new(), "Color") as ColorRect
	background.color = Color(0.035, 0.03, 0.055)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var terrain := _node(temple, TileMapLayer.new(), "TileMap") as TileMapLayer
	terrain.tile_set = tiles
	terrain.modulate = Color(0.85, 0.83, 0.98)
	for cell: Vector2i in floorCells:
		terrain.set_cell(cell, SOURCE, FLOOR)
	var walls: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in floorCells:
		for y in range(-1, 2):
			for x in range(-1, 2):
				var neighbor := cell + Vector2i(x, y)
				if not floorCells.has(neighbor):
					walls[neighbor] = true
	for cell: Vector2i in walls:
		var coords := Vector2i(3, 4)
		if floorCells.has(cell + Vector2i.UP):
			coords = Vector2i(3, 4)
		elif floorCells.has(cell + Vector2i.RIGHT):
			coords = Vector2i(4, 2)
		elif floorCells.has(cell + Vector2i.LEFT):
			coords = Vector2i(3, 2)
		terrain.set_cell(cell, SOURCE, coords)
	for cell in pillars:
		terrain.set_cell(cell, SOURCE, Vector2i(3, 4))
	var objects := _node(temple, Node2D.new(), "2DObjects")
	var roomParent := _node(objects, Node2D.new(), "Rooms")
	var themes := ["Sanctuary", "Threshold", "Awakening", "Veils", "Names", "Procession", "Stillness", "Sanctum", "Vestibule"]
	for index in rooms.size():
		var room := _node(roomParent, Node2D.new(), "Temple%02d%s" % [index + 1, themes[index % themes.size()]]) as Node2D
		room.position = Vector2(rooms[index].position * TILE)
		room.set_script(load("res://Scripts/World/WorldObjects/Room.gd"))
		room.set_meta("routeIndex", index)
		room.set_meta("floorRect", rooms[index])
		var detector := _detector(room, "PropertyDetectingPlayer", Vector2(rooms[index].size * TILE))
		detector.position = Vector2(rooms[index].size * TILE) / 2.0
	var doors := _node(objects, Node2D.new(), "Doors")
	for index in gates.size():
		var gate: Dictionary = gates[index]
		var scenePath := "res://Scenes/World/WorldObjects/DoorTrigger.tscn" if gate.stone else "res://Scenes/World/WorldObjects/Door.tscn"
		var door: Node2D = load(scenePath).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		_node(doors, door, "Passage%02d" % (index + 1))
		door.set("isHorizontal", gate.horizontal)
		door.scale = Vector2(2, 2)
		door.position = _point(gate.cell) - (Vector2(32, 0) if gate.horizontal else Vector2(0, 32))
		if gate.stone:
			door.set("open", true)
		else:
			door.position.y -= 32
		door.set_meta("joinsRooms", Vector2i(index, index + 1))
	var players := _node(objects, Node2D.new(), "Players")
	for index in 2:
		var scenePath := "res://Scenes/Players/Player.tscn" if index == 0 else "res://Scenes/Players/Player2.tscn"
		var player: Node2D = load(scenePath).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		_node(players, player, "Sword" if index == 0 else "Mage")
		player.position = centers[2] + Vector2(0, -32 if index == 0 else 32)
		player.set("whipAttackSpawner", load("res://Scenes/Players/WhipAttack.tscn"))
		if index == 1:
			player.modulate = Color(0.72, 0.92, 1)
	var camera: Node2D = load("res://Scenes/UserInterface/AutoCamera.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_node(objects, camera, "AutoCamera")
	camera.position = centers[2]
	var spawnParent := _node(temple, Node2D.new(), "SpawnPoints")
	for index in 30:
		var marker := _node(spawnParent, Marker2D.new(), "Death%02d" % (index + 1)) as Marker2D
		marker.position = centers[index * 3 + 2]
		marker.set_meta("roomIndex", index * 3 + 2)
	var sanctuary := _node(objects, Node2D.new(), "ReturnSanctuary") as Node2D
	sanctuary.position = _point(Vector2i(rooms[0].end.x - 1, _center(rooms[0]).y))
	var returnDoor: Node2D = load("res://Scenes/World/WorldObjects/DoorTrigger.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_node(sanctuary, returnDoor, "ReturnGate")
	returnDoor.set("isHorizontal", false)
	returnDoor.scale = Vector2(2, 2)
	var exitArea := _detector(sanctuary, "ExitDetector", Vector2(128, 128))
	exitArea.position = Vector2(-64, 0)
	var projectiles := _node(temple, Node2D.new(), "Projectiles")
	projectiles.add_to_group("ProjectileNode", true)
	var hud := _node(temple, CanvasLayer.new(), "HUD")
	var label := _node(hud, Label.new(), "Status") as Label
	label.position = Vector2(10, 7)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.07))
	label.add_theme_constant_override("outline_size", 4)
	label = _node(hud, Label.new(), "Controls") as Label
	label.position = Vector2(10, 322)
	label.text = "WASD / IJKL: move · E / O: doors · Shift: dash · M: overview\nPageDown / PageUp: deeper / shallower · Home / End: first / deepest · R: reset"
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.07))
	label.add_theme_constant_override("outline_size", 4)
	var packed := PackedScene.new()
	assert(packed.pack(temple) == OK)
	assert(ResourceSaver.save(packed, OUTPUT) == OK)
	print("TEMPLE BUILT: rooms=", rooms.size(), " floor=", floorCells.size(), " jungle=", baseline, " ratio=", float(floorCells.size()) / baseline)
	temple.free()
	quit()
