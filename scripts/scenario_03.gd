extends Node2D
## Skenario 3 — Pusat Kebun (Arena Bos Lord Ganoderma)
## Mengunci gerbang selama pertarungan bos 2 fase, membersihkan wabah & mengubah Sawit Agung jadi emas setelah bos kalah.

@onready var tile_map: TileMapLayer = $MapTile
@onready var player: PlayerBara = $PlayerBara
@onready var boss: BossGanoderma = $LordGanoderma
@onready var gate_east: ScenarioGate = $GateEast
@onready var sawit_agung: Sprite2D = $SawitAgung/Sprite2D
@onready var toxic_goo_group: Node2D = $ToxicGoo

const MAP_W: int = 18
const MAP_H: int = 14
const TILE_PX: int = 128


func _ready() -> void:
	if GameManager:
		GameManager.current_scenario = 3
		GameManager.is_run_active = true
		GameManager.harvest_active = false
		GameManager.scenario_changed.emit(3, GameManager.SCENARIO_TITLES[3])
		GameManager.capture_scenario_snapshot(3)

	_build_tilemap(false)
	_configure_camera()

	if gate_east:
		gate_east.set_gate_open(false)

	if player and GameManager:
		GameManager.last_checkpoint_pos = player.global_position

	if boss:
		boss.boss_defeated.connect(_on_boss_defeated)
		get_tree().create_timer(0.8).timeout.connect(func():
			if is_instance_valid(boss):
				boss.activate_boss()
				if GameManager:
					GameManager.emit_radio_comment("Lord Ganoderma", "Bwahaha! Pohon Sawit Agung ini milik jamur! Jangan harap tembus Rp1 Triliun!")
		)


func _build_tilemap(purified: bool) -> void:
	if tile_map.has_method("build_tileset_with_collisions"):
		tile_map.build_tileset_with_collisions()

	var center := Vector2(8.5, 6.5)
	for y in range(MAP_H):
		for x in range(MAP_W):
			var idx := 0
			if x == 0 or x == MAP_W - 1 or y == 0 or y == MAP_H - 1:
				idx = 7 # pagar solid
			elif Vector2(x, y).distance_to(center) <= 5.2:
				idx = 5 # lantai arena bos
			else:
				idx = 1 if purified else 4 # rumput bunga setelah menang, tanah busuk sebelumnya
			tile_map.set_cell(Vector2i(x, y), 0, Vector2i(idx, 0))


func _configure_camera() -> void:
	if player and player.camera:
		player.camera.limit_left = 0
		player.camera.limit_top = 0
		player.camera.limit_right = MAP_W * TILE_PX
		player.camera.limit_bottom = MAP_H * TILE_PX


func _on_boss_defeated() -> void:
	_build_tilemap(true)

	if sawit_agung and ResourceLoader.exists("res://assets/environment/sprite_sawit_emas.png"):
		sawit_agung.texture = load("res://assets/environment/sprite_sawit_emas.png")
		FxHelper.spawn_ring_burst(get_tree(), sawit_agung.global_position, Color(1.0, 0.88, 0.25), 32.0, 220.0, 0.7)
		FxHelper.spawn_sparkle_burst(get_tree(), sawit_agung.global_position, Color(1.0, 0.92, 0.35), 14)

	if toxic_goo_group:
		var tween := create_tween()
		tween.tween_property(toxic_goo_group, "modulate:a", 0.0, 0.8)
		tween.tween_callback(func(): toxic_goo_group.visible = false)

	if gate_east:
		gate_east.set_gate_open(true)

	if GameManager:
		GameManager.mission_updated.emit("Wabah bersih! Masuk Gerbang Panen Raya (EAST)!")
		GameManager.emit_radio_comment("Presiden", "LORD GANODERMA TUMBANG! Sawit Agung berbuah emas! Cepat panen sebelum truk Istana berangkat!")
