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
var roomSpecs: Array = []
var cellOwners: Dictionary[Vector2i, int] = {}
var anchors: Array[Vector2i] = []
var basinCells: Dictionary[Vector2i, bool] = {}
const SECTIONS := ["Last Light", "Veil Procession", "Hall of Veils", "Still Waters", "Echoes and Judgment", "Deep Sanctums"]
const ENCOUNTER_POINTS := [
	[Vector2(168, 352), Vector2(488, 416), Vector2(296, 480)],
	[Vector2(160, 160), Vector2(352, 288), Vector2(608, 160)],
	[Vector2(96, 160), Vector2(224, 288), Vector2(352, 160)],
]

func _initialize() -> void:
	_build.call_deferred()

func _node(parent: Node, child: Node, nodeName: String) -> Node:
	child.name = nodeName
	parent.add_child(child)
	child.owner = temple
	return child

func _point(cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE) + Vector2.ONE * TILE / 2.0

func _addRoomSpawns(room: Node2D, index: int) -> void:
	var pointsParent := _node(room, Node2D.new(), "EnemySpawnPoints")
	var points: Array[Marker2D] = []
	for pointIndex in ENCOUNTER_POINTS[index].size():
		var point := _node(pointsParent, Marker2D.new(), "Point%d" % (pointIndex + 1)) as Marker2D
		point.position = ENCOUNTER_POINTS[index][pointIndex]
		points.append(point)
	for species in 2:
		var spawner := _node(room, Node2D.new(), "GrabberSpawner" if species == 0 else "ChargerSpawner")
		spawner.set_script(load("res://Scripts/Enemies/EnemySpawner.gd"))
		var scenes: Array[PackedScene] = [load("res://Scenes/Enemies/GraspingShadow.tscn" if species == 0 else "res://Scenes/Enemies/DashingSpectre.tscn")]
		spawner.set("enemyScenes", scenes)
		spawner.set("spawnPoints", points)
		spawner.set("countOwnedEnemies", true)
		spawner.set("pauseWhenRoomEmpty", true)
		spawner.set("maxAlive", 8 if species == 0 else 3)
		spawner.set("initialDelay", 3.0 if species == 0 else 6.0)
		spawner.set("minInterval", 4.0 if species == 0 else 12.0)
		spawner.set("maxInterval", 4.0 if species == 0 else 12.0)
		spawner.set("intervalJitter", 0.0)
		var frames: SpriteFrames = load("res://Resources/SpriteFrames/ShadowFrames.tres" if species == 0 else "res://Resources/SpriteFrames/SpectreFrames.tres")
		spawner.set("warningTexture", frames.get_frame_texture("idleFront", 0))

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

func _polygon(spec: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Array in spec.polygon:
		points.append(Vector2(point[0], point[1]))
	return points

func _layout() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Resources/World/DeathTemplePlan.json"))
	roomSpecs = plan.rooms
	for index in roomSpecs.size():
		var spec: Dictionary = roomSpecs[index]
		var origin := Vector2i(spec.origin[0], spec.origin[1])
		var size := Vector2i(spec.size[0], spec.size[1])
		var rect := Rect2i(origin, size)
		rooms.append(rect)
		var polygon := _polygon(spec)
		for y in size.y:
			for x in size.x:
				if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), polygon):
					var cell := origin + Vector2i(x, y)
					assert(not floorCells.has(cell), "Authored room footprints overlap")
					floorCells[cell] = true
					cellOwners[cell] = index
		for fixture: Array in spec.fixtures:
			var footprint := Rect2i(origin + Vector2i(fixture[0], fixture[1]), Vector2i(fixture[2], fixture[3]))
			for y in range(footprint.position.y, footprint.end.y):
				for x in range(footprint.position.x, footprint.end.x):
					var cell := Vector2i(x, y)
					if floorCells.has(cell):
						pillars.append(cell)
						if spec.inlay == "basin":
							basinCells[cell] = true
						floorCells.erase(cell)
		var best := Vector2i.ZERO
		var distance := INF
		for cell: Vector2i in floorCells:
			if cellOwners.get(cell, -1) != index:
				continue
			var clear := true
			for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				clear = clear and floorCells.has(cell + offset)
			var next := Vector2(cell - _center(rect)).length_squared()
			if clear and next < distance:
				best = cell
				distance = next
		assert(distance < INF, "Room has no safe co-op spawn")
		anchors.append(best)
	for link: Dictionary in plan.links:
		var path: Array = link.path
		for segment in range(1, path.size()):
			var a := Vector2i(path[segment - 1][0], path[segment - 1][1])
			var b := Vector2i(path[segment][0], path[segment][1])
			if a.y == b.y:
				_carve(Rect2i(Vector2i(mini(a.x, b.x), a.y - 1), Vector2i(absi(a.x - b.x) + 1, 2)))
			else:
				assert(a.x == b.x, "Connector must have explicitly authored orthogonal turns")
				_carve(Rect2i(Vector2i(a.x - 1, mini(a.y, b.y)), Vector2i(2, absi(a.y - b.y) + 1)))
		var a := Vector2(path[0][0], path[0][1])
		var b := Vector2(path[1][0], path[1][1])
		var midpoint := (a + b) / 2.0
		var horizontal: bool = link.door == "horizontal"
		midpoint = Vector2(midpoint.x, floorf(midpoint.y) + 0.5) if horizontal else Vector2(floorf(midpoint.x) + 0.5, midpoint.y)
		gates.append({"position": midpoint * TILE, "horizontal": horizontal, "stone": link.material == "stone"})

func _floorAlternative(cell: Vector2i) -> int:
	var index: int = cellOwners.get(cell, -1)
	if index < 0:
		return 0
	var spec: Dictionary = roomSpecs[index]
	var rect := rooms[index]
	var local := Vector2(cell - _center(rect))
	var accent := false
	match String(spec.inlay):
		"axis":
			accent = absi(int(local.x if rect.size.y > rect.size.x else local.y)) == 2
		"ring":
			accent = absf(local.length() - (minf(rect.size.x, rect.size.y) / 2.0 - 3.0)) < 0.6
		"cross":
			accent = absf(local.x) == 2 or absf(local.y) == 2
		"split":
			accent = absf(local.x) == 4
		"basin":
			accent = (absi(int(local.x)) == 5 and absf(local.y) <= 6) or (absi(int(local.y)) == 6 and absf(local.x) <= 5)
		"altar":
			accent = cell.y == rect.position.y + 4 and absf(local.x) < 3
	return 8 if accent else SECTIONS.find(spec.section) + 1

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
	var colors := [Color(1.18, 1.11, 1.0), Color(1.02, 0.98, 0.98), Color(1.1, 0.96, 0.98), Color(0.92, 1.08, 1.0), Color(1.18, 1.05, 0.94), Color(1.0, 0.91, 0.98), Color(1.1, 1.08, 1.0), Color(1.35, 1.26, 1.05)]
	for index in colors.size():
		atlas.create_alternative_tile(FLOOR, index + 1)
		atlas.get_tile_data(FLOOR, index + 1).modulate = colors[index]
	# Solid fixture tops reuse the original paving; only their southern edge is a wall face.
	for alternative in [9, 10]:
		atlas.create_alternative_tile(FLOOR, alternative)
		var top := atlas.get_tile_data(FLOOR, alternative)
		top.modulate = Color(0.34, 0.40, 0.52) if alternative == 10 else Color(1.25, 1.21, 1.12)
		top.set_collision_polygons_count(0, 1)
		top.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-32, -32), Vector2(32, -32), Vector2(32, 32), Vector2(-32, 32)]))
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
	for anchor in anchors:
		centers.append(_point(anchor))
	temple.set("roomCenters", centers)
	var backdrop := _node(temple, CanvasLayer.new(), "Backdrop") as CanvasLayer
	backdrop.layer = -10
	var background := _node(backdrop, ColorRect.new(), "Color") as ColorRect
	background.color = Color(0.035, 0.03, 0.055)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var terrain := _node(temple, TileMapLayer.new(), "TileMap") as TileMapLayer
	terrain.tile_set = tiles
	terrain.modulate = Color.WHITE
	var navigation := _node(terrain, NavigationRegion2D.new(), "EnemyNavigation")
	navigation.set_script(load("res://Scripts/World/EnemyNavigation.gd"))
	for cell: Vector2i in floorCells:
		terrain.set_cell(cell, SOURCE, FLOOR, _floorAlternative(cell))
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
	var fixtureCells: Dictionary[Vector2i, bool] = {}
	for cell in pillars:
		fixtureCells[cell] = true
	for cell in pillars:
		if not fixtureCells.has(cell + Vector2i.DOWN):
			terrain.set_cell(cell, SOURCE, Vector2i(3, 4))
		else:
			var interior := fixtureCells.has(cell + Vector2i.LEFT) and fixtureCells.has(cell + Vector2i.RIGHT) and fixtureCells.has(cell + Vector2i.UP)
			terrain.set_cell(cell, SOURCE, FLOOR, 10 if basinCells.has(cell) and interior else 9)
	var objects := _node(temple, Node2D.new(), "2DObjects")
	var roomParent := _node(objects, Node2D.new(), "Rooms")
	for index in rooms.size():
		var room := _node(roomParent, Node2D.new(), "Temple%02d%s" % [index + 1, roomSpecs[index].name]) as Node2D
		room.position = Vector2(rooms[index].position * TILE)
		room.set_script(load("res://Scripts/World/WorldObjects/Room.gd"))
		room.set_meta("routeIndex", index)
		room.set_meta("floorRect", rooms[index])
		room.set_meta("section", roomSpecs[index].section)
		room.set_meta("displayName", roomSpecs[index].title)
		room.set_meta("designIntent", roomSpecs[index].intent)
		room.set_meta("floorPolygon", _polygon(roomSpecs[index]))
		var detector := _detector(room, "PropertyDetectingPlayer", Vector2(rooms[index].size * TILE))
		detector.get_node("CollisionShape2D").free()
		var collider := _node(detector, CollisionPolygon2D.new(), "RoomFootprint") as CollisionPolygon2D
		var polygon := _polygon(roomSpecs[index])
		for vertex in polygon.size():
			polygon[vertex] *= TILE
		collider.polygon = polygon
		if index < ENCOUNTER_POINTS.size():
			_addRoomSpawns(room, index)
	var doors := _node(objects, Node2D.new(), "Doors")
	for index in gates.size():
		var gate: Dictionary = gates[index]
		var scenePath := "res://Scenes/World/WorldObjects/DoorTrigger.tscn" if gate.stone else "res://Scenes/World/WorldObjects/Door.tscn"
		var door: Node2D = load(scenePath).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		_node(doors, door, "Passage%02d" % (index + 1))
		door.set("isHorizontal", gate.horizontal)
		door.scale = Vector2(2, 2)
		door.position = gate.position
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
	for index in rooms.size() / 3:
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
	var stranger: Node2D = load("res://Scenes/World/WorldObjects/Npc.tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_node(sanctuary, stranger, "Bob")
	stranger.position = Vector2(-160, 160)
	stranger.set("dialogue", load("res://Resources/Dialogue/DeathTempleStranger.dialogue"))
	# Copy the typed array so scene packing records an override, without an early Player dependency.
	var participants: Array = stranger.get("players").duplicate()
	participants.assign([players.get_node("Sword"), players.get_node("Mage")])
	stranger.set("players", participants)
	var projectiles := _node(temple, Node2D.new(), "Projectiles")
	projectiles.add_to_group("ProjectileNode", true)
	players.get_node("Mage").set("projectileParent", projectiles)
	var encounters := _node(temple, Node.new(), "Encounters")
	encounters.set_script(load("res://Scripts/World/DeathTempleEncounters.gd"))
	var encounterRooms: Array = encounters.get("rooms").duplicate()
	encounterRooms.assign(roomParent.get_children().slice(0, ENCOUNTER_POINTS.size()))
	encounters.set("rooms", encounterRooms)
	encounters.set("playersRoot", players)
	encounters.set("projectilesRoot", projectiles)
	encounters.set("navigation", navigation)
	encounters.set("npc", stranger)
	var hud := _node(temple, CanvasLayer.new(), "HUD")
	var label := _node(hud, Label.new(), "Status") as Label
	label.position = Vector2(10, 7)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.07))
	label.add_theme_constant_override("outline_size", 4)
	label = _node(hud, Label.new(), "Controls") as Label
	label.position = Vector2(10, 322)
	label.text = "WASD / IJKL: move · E / O: interact · Shift: dash · M: overview\nPageDown / PageUp: deeper / shallower · Home / End: first / deepest · R: reset"
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.07))
	label.add_theme_constant_override("outline_size", 4)
	var packed := PackedScene.new()
	assert(packed.pack(temple) == OK)
	assert(ResourceSaver.save(packed, OUTPUT) == OK)
	print("TEMPLE BUILT: rooms=", rooms.size(), " floor=", floorCells.size(), " jungle=", baseline, " ratio=", float(floorCells.size()) / baseline)
	temple.free()
	quit()
