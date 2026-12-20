extends Node2D
## Skenario 2 — Perkebunan Tengah (Sektor Timur)
## Objektif: Pulihkan 3 Klaster Sawit (tahan E 3 dtk setelah penjaga kalah), temukan 2 peti tersembunyi,
## dan buka gerbang menuju Pusat Kebun (Boss Arena).

@onready var tile_map: TileMapLayer = $MapTile
@onready var player: PlayerBara = $PlayerBara
@onready var gate_east: ScenarioGate = $GateEast

const MAP_W: int = 30
const MAP_H: int = 18
const TILE_PX: int = 128

var _gate_opened_once: bool = false


func _ready() -> void:
	if GameManager:
		GameManager.current_scenario = 2
		GameManager.is_run_active = true
		GameManager.harvest_active = false
		GameManager.scenario_changed.emit(2, GameManager.SCENARIO_TITLES[2])
		GameManager.sawit_progress_changed.connect(_on_sawit_progress)
		GameManager.capture_scenario_snapshot(2)

	_build_tilemap()
	_configure_camera()

	if player and GameManager:
		GameManager.last_checkpoint_pos = player.global_position
		GameManager.emit_radio_comment("Ajudan Istana", "Wabah berat di Sektor Timur! Kalahkan penjaga klaster lalu tahan [E] 3 dtk di pohon utama.")

	_on_sawit_progress(GameManager.sawit_cleaned if GameManager else 0, 3)


func _build_tilemap() -> void:
	if tile_map.has_method("build_tileset_with_collisions"):
		tile_map.build_tileset_with_collisions()

	for y in range(MAP_H):
		for x in range(MAP_W):
			var idx := 0 # rumput
			if x == 0 or x == MAP_W - 1 or y == 0 or y == MAP_H - 1:
				idx = 7 # pagar solid
			elif x == 12 and not ((y >= 5 and y <= 6) or (y >= 12 and y <= 13)):
				idx = 6 # kanal air membelah peta dengan 2 jembatan
			elif y == 9 and x >= 1 and x <= MAP_W - 2:
				idx = 3 # jalan utama barat-timur
			elif (x == 12 and (y >= 5 and y <= 6 or y >= 12 and y <= 13)):
				idx = 3 # jembatan jalan batu
			elif (x >= 6 and x <= 10 and y >= 2 and y <= 6) or (x >= 16 and x <= 20 and y >= 2 and y <= 6) or (x >= 20 and x <= 25 and y >= 11 and y <= 15):
				idx = 4 # tanah busuk di sekitar 3 klaster sawit
			elif (x + y) % 6 == 0:
				idx = 1 # rumput bunga
			elif (x == 15 and (y <= 3 or y >= 15)):
				idx = 2 # tanah tersembunyi dekat peti utara & selatan
			tile_map.set_cell(Vector2i(x, y), 0, Vector2i(idx, 0))


func _configure_camera() -> void:
	if player and player.camera:
		player.camera.limit_left = 0
		player.camera.limit_top = 0
		player.camera.limit_right = MAP_W * TILE_PX
		player.camera.limit_bottom = MAP_H * TILE_PX


func _on_sawit_progress(cleaned: int, total: int) -> void:
	if _gate_opened_once:
		return
	if cleaned >= total:
		_gate_opened_once = true
		if gate_east:
			gate_east.set_gate_open(true)
		if AudioManager:
			AudioManager.play_sfx("mission_complete")
		if GameManager:
			GameManager.emit_radio_comment("Presiden", "100% klaster sawit sehat! Gerbang Pusat Kebun terbuka—siap hadapi Lord Ganoderma!")
