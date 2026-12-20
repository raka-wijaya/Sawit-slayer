extends Node2D
## Skenario 1 — Zona Pembibitan (Sektor Barat)
## Objektif: Kalahkan 10 Kuman Slime Biru & buka 1 Peti Kayu -> gerbang EAST terbuka ke Skenario 2.

@onready var tile_map: TileMapLayer = $MapTile
@onready var player: PlayerBara = $PlayerBara
@onready var gate_east: ScenarioGate = $GateEast

const MAP_W: int = 22
const MAP_H: int = 12
const TILE_PX: int = 128

var _seedling_sprites: Array[Sprite2D] = []
var _gate_opened_once: bool = false


func _ready() -> void:
	if GameManager:
		GameManager.current_scenario = 1
		GameManager.is_run_active = true
		GameManager.harvest_active = false
		GameManager.scenario_changed.emit(1, GameManager.SCENARIO_TITLES[1])
		GameManager.kas_changed.connect(_check_gate_condition)
		GameManager.peti_changed.connect(func(_o, _t): _check_gate_condition(0.0))

	_build_tilemap()
	_configure_camera()
	_collect_seedlings()
	_restore_if_already_cleared()

	if player and GameManager:
		GameManager.last_checkpoint_pos = player.global_position
		GameManager.emit_radio_comment("Presiden", "Basmi 10 Slime Biru & buka Peti Kayu, lalu ikuti papan EAST!")


func _build_tilemap() -> void:
	if tile_map.has_method("build_tileset_with_collisions"):
		tile_map.build_tileset_with_collisions()

	for y in range(MAP_H):
		for x in range(MAP_W):
			var idx := 0 # rumput
			if x == 0 or x == MAP_W - 1 or y == 0 or y == MAP_H - 1:
				idx = 7 # pagar solid
			elif x >= 15 and x <= 17 and y >= 2 and y <= 3:
				idx = 6 # air solid
			elif y == 6 and x >= 1 and x <= MAP_W - 2:
				idx = 3 # jalan batu ke EAST
			elif (x >= 6 and x <= 18 and (y == 4 or y == 8)) or (x == 11 and y >= 3 and y <= 9):
				idx = 4 # tanah busuk area slime
			elif (x + y) % 5 == 0:
				idx = 1 # rumput bunga
			tile_map.set_cell(Vector2i(x, y), 0, Vector2i(idx, 0))


func _configure_camera() -> void:
	if player and player.camera:
		player.camera.limit_left = 0
		player.camera.limit_top = 0
		player.camera.limit_right = MAP_W * TILE_PX
		player.camera.limit_bottom = MAP_H * TILE_PX


func _collect_seedlings() -> void:
	var deco := get_node_or_null("Seedlings")
	if deco:
		for child in deco.get_children():
			if child is Sprite2D:
				_seedling_sprites.append(child)


func _restore_if_already_cleared() -> void:
	_check_gate_condition(0.0)


func _check_gate_condition(_unused: float) -> void:
	if _gate_opened_once or not GameManager:
		return
	if GameManager.is_s1_gate_open():
		_gate_opened_once = true
		if gate_east:
			gate_east.set_gate_open(true)
		_turn_seedlings_healthy()
		if AudioManager:
			AudioManager.play_sfx("sawit_clean")
		GameManager.emit_radio_comment("Presiden", "Bagus Bara! Bibit pembibitan hijau kembali! Lanjut ke Sektor Timur (EAST)!")


func _turn_seedlings_healthy() -> void:
	var tex_sehat: Texture2D = load("res://assets/environment/sprite_sawit_sehat.png") if ResourceLoader.exists("res://assets/environment/sprite_sawit_sehat.png") else null
	for spr in _seedling_sprites:
		if is_instance_valid(spr):
			if tex_sehat:
				spr.texture = tex_sehat
			FxHelper.spawn_sparkle_burst(get_tree(), spr.global_position, Color(0.45, 1.0, 0.55), 6)
