@tool
class_name LightingMaskCache extends RefCounted
## Keeps unchanged chunks intact and samples neighboring cells before softening edges.

const CHUNK_CELLS := 16
const SOFTEN_PIXELS := 2

var _images: Dictionary[Vector2i, Image] = {}
var _cells: Dictionary[Vector2i, bool] = {}

func rebuild(mask: IndoorMask) -> void:
	_images.clear()
	_cells.clear()
	updateCells(mask, mask.get_used_cells())

## Returns dirty chunk coordinates, including chunks removed by erasing shelter.
func updateCells(mask: IndoorMask, cells: Array[Vector2i]) -> Array[Vector2i]:
	var dirty: Dictionary[Vector2i, bool] = {}
	var tileSize := mask.tile_set.tile_size.x
	var chunkSize := tileSize * CHUNK_CELLS
	for cell: Vector2i in cells:
		var occupied := mask.get_cell_source_id(cell) >= 0
		if occupied == _cells.has(cell):
			continue
		if occupied:
			_cells[cell] = true
		else:
			_cells.erase(cell)
		var first := Vector2i(floori(float(cell.x * tileSize - SOFTEN_PIXELS) / chunkSize), floori(float(cell.y * tileSize - SOFTEN_PIXELS) / chunkSize))
		var last := Vector2i(floori(float((cell.x + 1) * tileSize + SOFTEN_PIXELS - 1) / chunkSize), floori(float((cell.y + 1) * tileSize + SOFTEN_PIXELS - 1) / chunkSize))
		for y in range(first.y, last.y + 1):
			for x in range(first.x, last.x + 1):
				dirty[Vector2i(x, y)] = true
	for chunk: Vector2i in dirty:
		var image := _rasterize(mask, chunk, tileSize)
		if image == null:
			_images.erase(chunk)
		else:
			_images[chunk] = image
	var result: Array[Vector2i] = []
	result.assign(dirty.keys())
	return result

func chunks() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	result.assign(_images.keys())
	return result

func imageForChunk(chunk: Vector2i) -> Image:
	return _images.get(chunk)

func _rasterize(mask: IndoorMask, chunk: Vector2i, tileSize: int) -> Image:
	var size := tileSize * CHUNK_CELLS
	var haloSize := size + SOFTEN_PIXELS * 2
	var source := Image.create(haloSize, haloSize, false, Image.FORMAT_L8)
	source.fill(Color.BLACK)
	var found := false
	var margin := ceili(float(SOFTEN_PIXELS) / tileSize)
	for y in range(-margin, CHUNK_CELLS + margin):
		for x in range(-margin, CHUNK_CELLS + margin):
			if mask.get_cell_source_id(chunk * CHUNK_CELLS + Vector2i(x, y)) < 0:
				continue
			found = true
			source.fill_rect(Rect2i(Vector2i(x, y) * tileSize + Vector2i.ONE * SOFTEN_PIXELS, Vector2i.ONE * tileSize), Color.WHITE)
	if not found:
		return null
	var pixels := source.get_data()
	var horizontal := PackedByteArray()
	horizontal.resize(size * haloSize)
	var width := SOFTEN_PIXELS * 2 + 1
	for y in range(haloSize):
		var row := y * haloSize
		var total := 0
		for x in range(width):
			total += pixels[row + x]
		for x in range(size):
			horizontal[y * size + x] = roundi(float(total) / width)
			if x < size - 1:
				total += pixels[row + x + width] - pixels[row + x]
	var output := PackedByteArray()
	output.resize(size * size)
	for x in range(size):
		var total := 0
		for y in range(width):
			total += horizontal[y * size + x]
		for y in range(size):
			output[y * size + x] = roundi(float(total) / width)
			total += horizontal[(y + width) * size + x] - horizontal[y * size + x] if y < size - 1 else 0
	return Image.create_from_data(size, size, false, Image.FORMAT_L8, output)
