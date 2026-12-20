extends Node
## Autoload Singleton: GameManager
## Mengelola state global permainan, kas negara Rp1 Triliun, progresi skenario 1-4,
## timer Panen Raya, nyawa lembur, snapshot respawn S2/S3/S4, dan statistik akhir.

signal kas_changed(kas_miliar: float)
signal scenario_changed(scenario_num: int, title: String)
signal mission_updated(text: String)
signal sawit_progress_changed(cleaned: int, total: int)
signal peti_changed(opened: int, total: int)
signal nyawa_changed(nyawa: int)
signal harvest_timer_changed(seconds_left: float)
signal carried_tandan_changed(count: int)
signal radio_comment_emitted(speaker: String, text: String)
signal game_finished(ending_type: String, kas_miliar: float)

const TARGET_KAS_MILIAR: float = 1000.0 # Rp1 Triliun
const HARVEST_DURATION: float = 60.0
const TOTAL_SAWIT_KLASTER: int = 3
const TOTAL_PETI: int = 3

# Konfigurasi Ekonomi Terpusat (GDD Bab 6.2)
const REWARD_SAWIT_KLASTER: float = 38.0
const REWARD_PETI_DEFAULT: float = 50.0
const REWARD_BOSS_GANODERMA: float = 130.0
const REWARD_TANDAN_EMAS: float = 75.0
const BONUS_KECEPATAN_MILIAR: float = 50.0
const BONUS_TANPA_GAMEOVER_MILIAR: float = 50.0
const SPEED_BONUS_LIMIT_SEC: float = 18.0 * 60.0 # < 18 menit

const SCENARIO_SCENES: Dictionary = {
	1: "res://scenes/maps/scenario_01.tscn",
	2: "res://scenes/maps/scenario_02.tscn",
	3: "res://scenes/maps/scenario_03.tscn",
	4: "res://scenes/maps/scenario_04.tscn",
}

const SCENARIO_TITLES: Dictionary = {
	1: "Zona Pembibitan (Sektor Barat)",
	2: "Perkebunan Tengah (Sektor Timur)",
	3: "Pusat Kebun (Sawit Agung)",
	4: "Panen Raya & Setoran Istana",
}

var kas_negara_miliar: float = 0.0
var current_scenario: int = 1
var nyawa_lembur: int = 3

var slime_s1_killed: int = 0
var slime_s1_target: int = 10
var peti_s1_opened: bool = false

var sawit_cleaned: int = 0
var peti_opened: int = 0

var harvest_active: bool = false
var harvest_time_left: float = HARVEST_DURATION
var carried_tandan: int = 0
var delivered_tandan: int = 0

var last_checkpoint_pos: Vector2 = Vector2.ZERO
var manifest_data: Dictionary = {}

# Statistik playthrough & bonus akhir
var is_run_active: bool = false
var total_play_time: float = 0.0
var total_enemies_killed: int = 0
var had_game_over: bool = false
var speed_bonus_awarded: bool = false
var no_gameover_bonus_awarded: bool = false
var ending_result: String = ""

# Persistensi status Agen Bara lintas skenario & snapshot retry S2/S3/S4
var player_state: Dictionary = {}
var s2_entry_snapshot: Dictionary = {}
var s3_entry_snapshot: Dictionary = {}
var s4_entry_snapshot: Dictionary = {}


func _ready() -> void:
	manifest_data = load_asset_manifest()
	_emit_all_initial()


func _process(delta: float) -> void:
	if is_run_active and not get_tree().paused:
		total_play_time += delta

	if not harvest_active or get_tree().paused:
		return
	harvest_time_left = maxf(0.0, harvest_time_left - delta)
	harvest_timer_changed.emit(harvest_time_left)
	if harvest_time_left <= 0.0:
		harvest_active = false
		finish_game()


func reset_run() -> void:
	kas_negara_miliar = 0.0
	current_scenario = 1
	nyawa_lembur = 3
	slime_s1_killed = 0
	peti_s1_opened = false
	sawit_cleaned = 0
	peti_opened = 0
	harvest_active = false
	harvest_time_left = HARVEST_DURATION
	carried_tandan = 0
	delivered_tandan = 0
	last_checkpoint_pos = Vector2.ZERO
	is_run_active = true
	total_play_time = 0.0
	total_enemies_killed = 0
	had_game_over = false
	speed_bonus_awarded = false
	no_gameover_bonus_awarded = false
	ending_result = ""
	player_state = {
		"level": 1,
		"exp_total": 0,
		"max_hp": 100,
		"current_hp": 100,
		"current_ep": 100.0,
		"egrek_tier": 1,
		"count_pupuk": 3,
		"count_pupuk_super": 0,
		"count_disinfektan": 1,
	}
	s2_entry_snapshot = {}
	s3_entry_snapshot = {}
	s4_entry_snapshot = {}
	_emit_all_initial()


func _emit_all_initial() -> void:
	kas_changed.emit(kas_negara_miliar)
	scenario_changed.emit(current_scenario, SCENARIO_TITLES.get(current_scenario, ""))
	sawit_progress_changed.emit(sawit_cleaned, TOTAL_SAWIT_KLASTER)
	peti_changed.emit(peti_opened, TOTAL_PETI)
	nyawa_changed.emit(nyawa_lembur)
	carried_tandan_changed.emit(carried_tandan)
	mission_updated.emit("Basmi Slime Biru (0 / %d) & Buka Peti S1" % slime_s1_target)


func save_player_state(player: Node) -> void:
	if player == null:
		return
	player_state = {
		"level": player.get("level"),
		"exp_total": player.get("exp_total"),
		"max_hp": player.get("max_hp"),
		"current_hp": player.get("current_hp"),
		"current_ep": player.get("current_ep"),
		"egrek_tier": int(player.get("egrek_tier")),
		"count_pupuk": player.get("count_pupuk"),
		"count_pupuk_super": player.get("count_pupuk_super"),
		"count_disinfektan": player.get("count_disinfektan"),
	}


func capture_scenario_snapshot(scenario_num: int) -> void:
	var snap := {
		"kas": kas_negara_miliar,
		"sawit_cleaned": sawit_cleaned,
		"peti_opened": peti_opened,
		"total_enemies_killed": total_enemies_killed,
		"player_state": player_state.duplicate(true),
	}
	match scenario_num:
		2:
			s2_entry_snapshot = snap
		3:
			s3_entry_snapshot = snap
		4:
			s4_entry_snapshot = snap


func restore_s3_snapshot() -> void:
	if s3_entry_snapshot.is_empty():
		return
	kas_negara_miliar = s3_entry_snapshot.get("kas", kas_negara_miliar)
	total_enemies_killed = s3_entry_snapshot.get("total_enemies_killed", total_enemies_killed)
	player_state = s3_entry_snapshot.get("player_state", player_state).duplicate(true)
	player_state["current_hp"] = player_state.get("max_hp", 100)
	player_state["current_ep"] = 100.0
	kas_changed.emit(kas_negara_miliar)


func retry_scenario_2() -> void:
	nyawa_lembur = 3
	if not s2_entry_snapshot.is_empty():
		kas_negara_miliar = s2_entry_snapshot.get("kas", kas_negara_miliar)
		sawit_cleaned = s2_entry_snapshot.get("sawit_cleaned", 0)
		peti_opened = s2_entry_snapshot.get("peti_opened", 1)
		total_enemies_killed = s2_entry_snapshot.get("total_enemies_killed", total_enemies_killed)
		player_state = s2_entry_snapshot.get("player_state", player_state).duplicate(true)
		player_state["current_hp"] = player_state.get("max_hp", 100)
		player_state["current_ep"] = 100.0
	is_run_active = true
	harvest_active = false
	get_tree().paused = false
	advance_scenario(2)
	get_tree().change_scene_to_file(SCENARIO_SCENES[2])


func retry_scenario_4() -> void:
	if not s4_entry_snapshot.is_empty():
		kas_negara_miliar = s4_entry_snapshot.get("kas", kas_negara_miliar)
		player_state = s4_entry_snapshot.get("player_state", player_state).duplicate(true)
	player_state["current_hp"] = player_state.get("max_hp", 100)
	player_state["current_ep"] = 100.0
	carried_tandan = 0
	delivered_tandan = 0
	speed_bonus_awarded = false
	no_gameover_bonus_awarded = false
	ending_result = ""
	is_run_active = true
	get_tree().paused = false
	advance_scenario(4)
	get_tree().change_scene_to_file(SCENARIO_SCENES[4])


func add_kas(amount_miliar: float) -> void:
	kas_negara_miliar = maxf(0.0, kas_negara_miliar + amount_miliar)
	kas_changed.emit(kas_negara_miliar)


func apply_s1_respawn_penalty() -> void:
	var penalty: float = kas_negara_miliar * 0.10
	kas_negara_miliar = maxf(0.0, kas_negara_miliar - penalty)
	kas_changed.emit(kas_negara_miliar)
	emit_radio_comment("Ajudan Istana", "Aduh Bara! Jatuh di pembibitan kena potongan kas 10%%. Bangkit lagi!")


func register_enemy_defeated(enemy_type: String, reward_miliar: float) -> void:
	total_enemies_killed += 1
	add_kas(reward_miliar)
	if current_scenario == 1 and enemy_type == "SLIME":
		slime_s1_killed = mini(slime_s1_killed + 1, slime_s1_target)
		_update_s1_mission_text()


func register_peti_opened(bonus_miliar: float = REWARD_PETI_DEFAULT) -> void:
	peti_opened = mini(peti_opened + 1, TOTAL_PETI)
	if current_scenario == 1:
		peti_s1_opened = true
	add_kas(bonus_miliar)
	peti_changed.emit(peti_opened, TOTAL_PETI)
	if current_scenario == 1:
		_update_s1_mission_text()


func _update_s1_mission_text() -> void:
	if is_s1_gate_open():
		mission_updated.emit("Peti & Slime beres! Menuju papan EAST!")
	elif slime_s1_killed >= slime_s1_target and not peti_s1_opened:
		mission_updated.emit("Slime habis! Buka Peti Kayu untuk Pupuk!")
	else:
		var peti_txt := "OK" if peti_s1_opened else "Belum"
		mission_updated.emit("Basmi Slime (%d/%d) | Peti S1: %s" % [slime_s1_killed, slime_s1_target, peti_txt])


func is_s1_gate_open() -> bool:
	return slime_s1_killed >= slime_s1_target and peti_s1_opened


func register_sawit_cleaned() -> void:
	sawit_cleaned = mini(sawit_cleaned + 1, TOTAL_SAWIT_KLASTER)
	sawit_progress_changed.emit(sawit_cleaned, TOTAL_SAWIT_KLASTER)
	add_kas(REWARD_SAWIT_KLASTER)
	if current_scenario == 2:
		mission_updated.emit("Bersihkan Klaster Sawit (%d / %d)" % [sawit_cleaned, TOTAL_SAWIT_KLASTER])
		if sawit_cleaned >= TOTAL_SAWIT_KLASTER:
			mission_updated.emit("Semua klaster sehat! Menuju Pusat Kebun (EAST)!")


func pickup_tandan() -> void:
	carried_tandan += 1
	carried_tandan_changed.emit(carried_tandan)


func deposit_carried_tandan() -> int:
	if carried_tandan <= 0:
		return 0
	var count := carried_tandan
	carried_tandan = 0
	delivered_tandan += count
	carried_tandan_changed.emit(carried_tandan)
	add_kas(float(count) * REWARD_TANDAN_EMAS)
	return count


func emit_radio_comment(speaker: String, text: String) -> void:
	radio_comment_emitted.emit(speaker, text)


func advance_scenario(new_scenario: int) -> void:
	current_scenario = clampi(new_scenario, 1, 4)
	harvest_active = false
	carried_tandan = 0
	carried_tandan_changed.emit(carried_tandan)
	capture_scenario_snapshot(current_scenario)
	scenario_changed.emit(current_scenario, SCENARIO_TITLES.get(current_scenario, ""))
	match current_scenario:
		1:
			_update_s1_mission_text()
		2:
			mission_updated.emit("Bersihkan Klaster Sawit (%d / %d)" % [sawit_cleaned, TOTAL_SAWIT_KLASTER])
		3:
			mission_updated.emit("Kalahkan Lord Ganoderma (2 Fase)!")
		4:
			start_panen_raya()


func goto_scenario(scenario_num: int) -> void:
	advance_scenario(scenario_num)
	var path: String = SCENARIO_SCENES.get(scenario_num, SCENARIO_SCENES[1])
	get_tree().change_scene_to_file(path)


func start_panen_raya() -> void:
	harvest_time_left = HARVEST_DURATION
	harvest_active = true
	carried_tandan = 0
	delivered_tandan = 0
	carried_tandan_changed.emit(carried_tandan)
	harvest_timer_changed.emit(harvest_time_left)
	mission_updated.emit("Kumpulkan Tandan Emas & setor ke Truk Istana!")


func lose_life_and_check_gameover() -> bool:
	nyawa_lembur = maxi(0, nyawa_lembur - 1)
	nyawa_changed.emit(nyawa_lembur)
	if nyawa_lembur <= 0:
		had_game_over = true
		is_run_active = false
		ending_result = "GAME_OVER"
		game_finished.emit("GAME_OVER", kas_negara_miliar)
		return true
	return false


func finish_game() -> void:
	harvest_active = false
	is_run_active = false
	# Setor otomatis bila masih ada tandan tersisa di tangan? Tidak, harus disetor sebelum waktu habis!
	# Hitung bonus kecepatan (<18 menit) dan bonus tanpa Game Over
	if not speed_bonus_awarded and total_play_time <= SPEED_BONUS_LIMIT_SEC:
		speed_bonus_awarded = true
		add_kas(BONUS_KECEPATAN_MILIAR)
	if not no_gameover_bonus_awarded and not had_game_over:
		no_gameover_bonus_awarded = true
		add_kas(BONUS_TANPA_GAMEOVER_MILIAR)

	if kas_negara_miliar >= TARGET_KAS_MILIAR:
		ending_result = "TRUE_ENDING"
		game_finished.emit("TRUE_ENDING", kas_negara_miliar)
	else:
		ending_result = "ALTERNATE_ENDING"
		game_finished.emit("ALTERNATE_ENDING", kas_negara_miliar)
	get_tree().change_scene_to_file("res://scenes/ui/ending_screen.tscn")


func get_sawit_sehat_percent() -> int:
	if current_scenario >= 3 and sawit_cleaned >= TOTAL_SAWIT_KLASTER:
		return 100
	return int(round((float(sawit_cleaned) / float(TOTAL_SAWIT_KLASTER)) * 100.0))


func format_rupiah(miliar: float) -> String:
	var total_rupiah: int = int(round(miliar * 1_000_000_000.0))
	var s: String = str(abs(total_rupiah))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "." + out
		out = s[i] + out
		count += 1
	return ("-Rp " if total_rupiah < 0 else "Rp ") + out


func format_duration(seconds: float) -> String:
	var total_s := maxi(0, int(round(seconds)))
	var m := total_s / 60
	var s := total_s % 60
	return "%02d:%02d" % [m, s]


func load_asset_manifest() -> Dictionary:
	var path := "res://assets/assets_manifest.json"
	if not FileAccess.file_exists(path):
		push_warning("Manifest tidak ditemukan di %s" % path)
		return {}
	var raw := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw)
	if parsed is Dictionary:
		return parsed
	return {}
