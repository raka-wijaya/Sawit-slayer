extends Node2D
## Skenario 4 — Panen Raya & Setoran Istana (60 Detik)
## Tanpa musuh! Kumpulkan Tandan Sawit Emas dan bawa ke zona Truk SETOR ISTANA (+Rp75 Miliar/tandan).

@onready var tile_map: TileMapLayer = $MapTile
@onready var player: PlayerBara = $PlayerBara
@onready var tandan_container: Node2D = $TandanSpawns

const MAP_W: int = 22
const MAP_H: int = 13
const TILE_PX: int = 128

const TANDAN_SPOT_TILES: Array = [
	Vector2i(4, 3), Vector2i(7, 3), Vector2i(10, 3), Vector2i(13, 3), Vector2i(16, 3),
	Vector2i(4, 9), Vector2i(7, 9), Vector2i(10, 9), Vector2i(13, 9), Vector2i(16, 9),
	Vector2i(6, 6), Vector2i(12, 6)
]

var _tandan_scene: PackedScene = null
var _occupied_spots: Dictionary = {}


func _ready() -> void:
	_tandan_scene = load("res://scenes/interactables/golden_harvest.tscn") if ResourceLoader.exists("res://scenes/interactables/golden_harvest.tscn") else null

	if GameManager:
		GameManager.current_scenario = 4
		GameManager.is_run_active = true
		GameManager.scenario_changed.emit(4, GameManager.SCENARIO_TITLES[4])
		if not GameManager.harvest_active:
			GameManager.start_panen_raya()
		GameManager.emit_radio_comment("Presiden", "WAKTU 60 DETIK! Petik Tandan Sawit Emas dan setor ke Truk Istana di sisi Timur!")

	_build_tilemap()
	_configure_camera()
	_spawn_initial_tandan()


func _build_tilemap() -> void:
	if tile_map.has_method("build_tileset_with_collisions"):
		tile_map.build_tileset_with_collisions()

	for y in range(MAP_H):
		for x in range(MAP_W):
			var idx := 0
			if x == 0 or x == MAP_W - 1 or y == 0 or y == MAP_H - 1:
				idx = 7 # pagar
			elif y == 6 and x >= 1 and x <= 19:
				idx = 3 # jalan setoran menuju Truk Istana
			elif (x + y) % 3 == 0:
				idx = 1 # rumput bunga cerah
			tile_map.set_cell(Vector2i(x, y), 0, Vector2i(idx, 0))


func _configure_camera() -> void:
	if player and player.camera:
		player.camera.limit_left = 0
		player.camera.limit_top = 0
		player.camera.limit_right = MAP_W * TILE_PX
		player.camera.limit_bottom = MAP_H * TILE_PX


func _spawn_initial_tandan() -> void:
	for i in range(8):
		_spawn_tandan_at_spot(i)


func _spawn_tandan_at_spot(spot_idx: int) -> void:
	if _tandan_scene == null or tandan_container == null:
		return
	if _occupied_spots.has(spot_idx):
		return
	var tile: Vector2i = TANDAN_SPOT_TILES[spot_idx % TANDAN_SPOT_TILES.size()]
	var item := _tandan_scene.instantiate() as SawitInteractable
	item.kind = SawitInteractable.ObjectKind.TANDAN_EMAS
	item.kas_bonus_miliar = GameManager.REWARD_TANDAN_EMAS if GameManager else 75.0
	item.position = Vector2(tile.x * TILE_PX + 64, tile.y * TILE_PX + 64)
	_occupied_spots[spot_idx] = true
	item.tandan_collected.connect(func():
		_occupied_spots.erase(spot_idx)
		_schedule_respawn()
	)
	tandan_container.add_child(item)


func _schedule_respawn() -> void:
	get_tree().create_timer(1.6).timeout.connect(func():
		if not is_inside_tree():
			return
		var free_spots: Array[int] = []
		for i in range(TANDAN_SPOT_TILES.size()):
			if not _occupied_spots.has(i):
				free_spots.append(i)
		if not free_spots.is_empty():
			var chosen: int = free_spots[randi() % free_spots.size()]
			_spawn_tandan_at_spot(chosen)
	)
