extends CanvasLayer
## Menghubungkan sinyal PlayerBara & GameManager ke UI HUD serta mengelola Kontrol Mobile & Pause.

@export var player_path: NodePath
@export var boss_path: NodePath

@export_group("Label & Bar")
@export var lbl_hero: Label
@export var lbl_hp_val: Label
@export var lbl_ep_val: Label
@export var lbl_exp_atk: Label
@export var bar_hp: TextureProgressBar
@export var bar_ep: TextureProgressBar
@export var lbl_mission: Label
@export var lbl_kas: Label
@export var lbl_sawit_peti: Label
@export var lbl_nyawa: Label
@export var lbl_timer: Label
@export var lbl_tandan: Label
@export var boss_panel: Control
@export var lbl_boss_name: Label
@export var bar_boss: TextureProgressBar
@export var lbl_item1: Label
@export var lbl_item2: Label
@export var lbl_item3: Label
@export var lbl_weapon_slot: Label
@export var icon_weapon_slot: TextureRect
@export var lbl_spray_status: Label
@export var lbl_dash_status: Label
@export var hearts_container: HBoxContainer
@export var dialog_toast: Control
@export var lbl_dialog_text: Label
@export var mobile_controls: Control

var _player: PlayerBara = null
var _boss: BossGanoderma = null
var _toast_timer: float = 0.0
var _tex_heart_full: Texture2D = null
var _tex_heart_empty: Texture2D = null
var _tex_egrek: Texture2D = null
var _tex_laser: Texture2D = null


func _ready() -> void:
	_tex_heart_full = load("res://assets/ui/ui_heart.png") if ResourceLoader.exists("res://assets/ui/ui_heart.png") else null
	_tex_heart_empty = load("res://assets/ui/ui_heart_empty.png") if ResourceLoader.exists("res://assets/ui/ui_heart_empty.png") else null
	_tex_egrek = load("res://assets/items_weapons/item_egrek.png") if ResourceLoader.exists("res://assets/items_weapons/item_egrek.png") else null
	_tex_laser = load("res://assets/items_weapons/item_bio_laser.png") if ResourceLoader.exists("res://assets/items_weapons/item_bio_laser.png") else null

	if dialog_toast:
		dialog_toast.visible = false
	if boss_panel:
		boss_panel.visible = false
	if bar_boss:
		bar_boss.visible = false
	if lbl_timer:
		lbl_timer.visible = false
	if lbl_tandan:
		lbl_tandan.visible = false

	_connect_game_manager()
	_bind_player()
	_bind_boss()
	_setup_mobile_controls()
	refresh_touch_controls_visibility()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and dialog_toast:
			dialog_toast.visible = false


func _connect_game_manager() -> void:
	if not GameManager:
		return
	GameManager.kas_changed.connect(_on_kas_changed)
	GameManager.mission_updated.connect(_on_mission_updated)
	GameManager.sawit_progress_changed.connect(func(_c, _t): _refresh_summary())
	GameManager.peti_changed.connect(func(_o, _t): _refresh_summary())
	GameManager.nyawa_changed.connect(_on_nyawa_changed)
	GameManager.harvest_timer_changed.connect(_on_timer_changed)
	GameManager.carried_tandan_changed.connect(_on_carried_tandan_changed)
	GameManager.radio_comment_emitted.connect(_on_radio_comment)
	GameManager.scenario_changed.connect(func(s_num, _title):
		if lbl_timer:
			lbl_timer.visible = (s_num == 4)
		if lbl_tandan:
			lbl_tandan.visible = (s_num == 4)
		_refresh_summary()
	)
	_on_kas_changed(GameManager.kas_negara_miliar)
	_on_nyawa_changed(GameManager.nyawa_lembur)
	_on_carried_tandan_changed(GameManager.carried_tandan)
	if lbl_timer:
		lbl_timer.visible = (GameManager.current_scenario == 4)
	if lbl_tandan:
		lbl_tandan.visible = (GameManager.current_scenario == 4)
	_refresh_summary()


func _bind_player() -> void:
	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as PlayerBara
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as PlayerBara
	if _player == null:
		return

	_player.hp_changed.connect(_on_player_hp_changed)
	_player.ep_changed.connect(_on_player_ep_changed)
	_player.stats_changed.connect(_on_player_stats_changed)
	_player.weapon_changed.connect(_on_player_weapon_changed)
	_player.inventory_changed.connect(_on_player_inventory_changed)
	_player.buff_changed.connect(_on_player_buff_changed)
	_player.dash_cd_changed.connect(_on_player_dash_cd)

	_on_player_hp_changed(_player.current_hp, _player.max_hp)
	_on_player_ep_changed(_player.current_ep, _player.max_ep)
	var next_exp: int = PlayerBara.LEVEL_EXP_THRESHOLDS[_player.level] if _player.level < PlayerBara.LEVEL_EXP_THRESHOLDS.size() else PlayerBara.LEVEL_EXP_THRESHOLDS[-1]
	_on_player_stats_changed(_player.level, _player.exp_total, next_exp, _player.get_total_attack())
	_on_player_weapon_changed(int(_player.egrek_tier), PlayerBara.EGREK_NAMES.get(_player.egrek_tier, "Egrek"))
	_on_player_inventory_changed(_player.count_pupuk, _player.count_pupuk_super, _player.count_disinfektan)


func _bind_boss() -> void:
	if not boss_path.is_empty():
		_boss = get_node_or_null(boss_path) as BossGanoderma
	if _boss == null:
		_boss = get_tree().get_first_node_in_group("boss") as BossGanoderma
	if _boss == null:
		return

	_boss.boss_hp_changed.connect(func(cur: int, mx: int, ph: int):
		var show_bar := _boss.is_active and cur > 0
		if boss_panel:
			boss_panel.visible = show_bar
		if bar_boss:
			bar_boss.visible = show_bar
			bar_boss.max_value = mx
			bar_boss.value = cur
		if lbl_boss_name:
			lbl_boss_name.text = "LORD GANODERMA • FASE %d (%d / %d)" % [ph, cur, mx]
	)
	_boss.boss_defeated.connect(func():
		if boss_panel:
			boss_panel.visible = false
		if bar_boss:
			bar_boss.visible = false
	)


func _on_player_hp_changed(cur: int, mx: int) -> void:
	if bar_hp:
		bar_hp.max_value = mx
		bar_hp.value = cur
	if lbl_hp_val:
		lbl_hp_val.text = "%d / %d" % [cur, mx]


func _on_player_ep_changed(cur: float, mx: float) -> void:
	if bar_ep:
		bar_ep.max_value = mx
		bar_ep.value = cur
	if lbl_ep_val:
		lbl_ep_val.text = "Pupuk %d%%" % int(round((cur / maxf(1.0, mx)) * 100.0))


func _on_player_stats_changed(lv: int, exp_val: int, next_exp: int, atk: int) -> void:
	if lbl_hero:
		lbl_hero.text = "AGEN BARA • LV.%d" % lv
	if lbl_exp_atk:
		if lv >= 4:
			lbl_exp_atk.text = "ATK: %d | EXP: %d (MAX)" % [atk, exp_val]
		else:
			lbl_exp_atk.text = "ATK: %d | EXP: %d/%d" % [atk, exp_val, next_exp]
	if lbl_spray_status:
		if lv < 2:
			lbl_spray_status.text = "[Q] Spray: Lv.2"
			lbl_spray_status.modulate = Color(0.65, 0.65, 0.65)
		else:
			lbl_spray_status.text = "[Q] Spray 360° (30 EP)"
			lbl_spray_status.modulate = Color(0.45, 1.0, 0.65)


func _on_player_weapon_changed(tier: int, weapon_name: String) -> void:
	if lbl_weapon_slot:
		lbl_weapon_slot.text = "Egrek Lv.%d\n%s" % [tier, weapon_name.replace("Egrek ", "")]
	if icon_weapon_slot:
		if tier >= 3 and _tex_laser:
			icon_weapon_slot.texture = _tex_laser
			icon_weapon_slot.modulate = Color.WHITE
		elif _tex_egrek:
			icon_weapon_slot.texture = _tex_egrek
			icon_weapon_slot.modulate = Color(0.45, 1.0, 0.55) if tier == 2 else Color.WHITE


func _on_player_inventory_changed(i1: int, i2: int, i3: int) -> void:
	if lbl_item1:
		lbl_item1.text = "[1] Pupuk x%d" % i1
	if lbl_item2:
		lbl_item2.text = "[2] Super x%d" % i2
	if lbl_item3:
		lbl_item3.text = "[3] Disinf. x%d" % i3


func _on_player_buff_changed(sec_left: float) -> void:
	if lbl_item3 and _player:
		if sec_left > 0.1:
			lbl_item3.text = "[3] x%d (%.0fs!)" % [_player.count_disinfektan, sec_left]
		else:
			lbl_item3.text = "[3] Disinf. x%d" % _player.count_disinfektan


func _on_player_dash_cd(rem: float, _total: float) -> void:
	if lbl_dash_status:
		if rem > 0.05:
			lbl_dash_status.text = "[Shift] Dash: %.1fs" % rem
			lbl_dash_status.modulate = Color(0.75, 0.85, 1.0, 0.75)
		else:
			lbl_dash_status.text = "[Shift] Dash SIAP"
			lbl_dash_status.modulate = Color(0.45, 0.9, 1.0)


func _on_kas_changed(kas_miliar: float) -> void:
	if lbl_kas and GameManager:
		lbl_kas.text = GameManager.format_rupiah(kas_miliar)


func _on_mission_updated(text: String) -> void:
	if lbl_mission:
		lbl_mission.text = "MISI: %s" % text


func _on_nyawa_changed(nyawa: int) -> void:
	if lbl_nyawa:
		lbl_nyawa.text = "NYAWA: %d" % nyawa
	if hearts_container:
		var children := hearts_container.get_children()
		for i in range(children.size()):
			var tex_rect := children[i] as TextureRect
			if tex_rect:
				tex_rect.texture = _tex_heart_full if i < nyawa else _tex_heart_empty


func _on_timer_changed(seconds_left: float) -> void:
	if lbl_timer:
		lbl_timer.visible = GameManager != null and GameManager.current_scenario == 4
		lbl_timer.text = "WAKTU PANEN: %d dtk" % int(ceil(seconds_left))
		lbl_timer.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3) if seconds_left <= 10.0 else Color(1.0, 0.9, 0.3))


func _on_carried_tandan_changed(count: int) -> void:
	if lbl_tandan:
		lbl_tandan.visible = GameManager != null and GameManager.current_scenario == 4
		lbl_tandan.text = "TANDAN DIBAWA: %d (Setor ke Truk!)" % count


func _on_radio_comment(speaker: String, text: String) -> void:
	if dialog_toast and lbl_dialog_text:
		lbl_dialog_text.text = "%s: %s" % [speaker, text]
		dialog_toast.visible = true
		_toast_timer = 4.5


func _refresh_summary() -> void:
	if lbl_sawit_peti and GameManager:
		lbl_sawit_peti.text = "Sawit Sehat: %d%% | Peti: %d / %d" % [
			GameManager.get_sawit_sehat_percent(),
			GameManager.peti_opened,
			GameManager.TOTAL_PETI,
		]


func _setup_mobile_controls() -> void:
	if mobile_controls == null:
		return
	var btn_map: Dictionary = {
		"DpadUp": "gerak_atas",
		"DpadDown": "gerak_bawah",
		"DpadLeft": "gerak_kiri",
		"DpadRight": "gerak_kanan",
		"BtnSerang": "serang",
		"BtnDash": "dash",
		"BtnSpray": "spray",
		"BtnAksi": "interaksi",
	}
	for node_name in btn_map.keys():
		var btn := mobile_controls.find_child(node_name, true, false) as BaseButton
		if btn:
			var action_name: String = btn_map[node_name]
			btn.button_down.connect(func(): Input.action_press(action_name))
			btn.button_up.connect(func(): Input.action_release(action_name))


func refresh_touch_controls_visibility() -> void:
	if mobile_controls == null:
		return
	var mode: int = AudioManager.touch_controls_mode if AudioManager else 0
	match mode:
		1:
			mobile_controls.visible = true
			mobile_controls.modulate.a = 1.0
		2:
			mobile_controls.visible = false
		_:
			mobile_controls.visible = true
			mobile_controls.modulate.a = 1.0 if DisplayServer.is_touchscreen_available() else 0.72


func _on_slot_1_pressed() -> void:
	if _player:
		_player.use_pupuk_biasa()


func _on_slot_2_pressed() -> void:
	if _player:
		_player.use_pupuk_super()


func _on_slot_3_pressed() -> void:
	if _player:
		_player.use_disinfektan()


func _on_pause_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	var pause_menu := get_tree().current_scene.find_child("PauseMenu", true, false)
	if pause_menu and pause_menu.has_method("toggle_pause"):
		pause_menu.toggle_pause()
