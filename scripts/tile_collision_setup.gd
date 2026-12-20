@tool
extends TileMapLayer
## Helper otomatis konfigurasi TileSet + Collision Polygon untuk tileset_sawit.png (1024x128 px, 8 tile @128x128)
## Indeks kolom atlas:
##   0 = rumput          (berjalan bebas)
##   1 = rumput_bunga    (berjalan bebas)
##   2 = tanah           (berjalan bebas)
##   3 = jalan           (berjalan bebas)
##   4 = tanah_busuk     (berjalan bebas)
##   5 = arena_bos       (berjalan bebas)
##   6 = air             (COLLISION / TIDAK BISA DILEWATI)
##   7 = pagar           (COLLISION / TIDAK BISA DILEWATI)
##
## Kompatibilitas: Godot 4.3+ (TileMapLayer).
## Jika memakai Godot 4.0-4.2, ubah `extends TileMapLayer` menjadi `extends TileMap`.

@export var tileset_texture_path: String = "res://assets/tiles/tileset_sawit.png"
@export var tile_pixel_size: int = 128
@export var collision_tile_indices: Array[int] = [6, 7] # air & pagar
@export var rebuild_now: bool = false:
	set(value):
		if value:
			build_tileset_with_collisions()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if tile_set == null:
		build_tileset_with_collisions()


func build_tileset_with_collisions() -> void:
	if not ResourceLoader.exists(tileset_texture_path):
		push_error("Tileset tidak ditemukan di: %s" % tileset_texture_path)
		return

	var tex: Texture2D = load(tileset_texture_path)
	var ts := TileSet.new()
	ts.tile_size = Vector2i(tile_pixel_size, tile_pixel_size)

	# Physics Layer index 0 -> Collision Layer 1 (World / Tile)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var source := TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(tile_pixel_size, tile_pixel_size)

	var total_cols: int = int(tex.get_width() / tile_pixel_size)
	var half: float = float(tile_pixel_size) * 0.5
	var full_box := PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, half),
		Vector2(-half, half),
	])

	for x in range(total_cols):
		var coords := Vector2i(x, 0)
		source.create_tile(coords)
		if x in collision_tile_indices:
			var tile_data: TileData = source.get_tile_data(coords, 0)
			if tile_data:
				tile_data.add_collision_polygon(0)
				tile_data.set_collision_polygon_points(0, 0, full_box)

	ts.add_source(source, 0)
	tile_set = ts
	print("[SawitSlayer] TileSet & Collision selesai dibangun (%d tile, solid indices: %s)." % [total_cols, str(collision_tile_indices)])
