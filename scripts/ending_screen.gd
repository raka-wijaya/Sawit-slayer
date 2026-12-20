extends Control
## Layar Penutup: True Ending (Patung Emas Sawit >= Rp1 Triliun) & Alternate Ending (Lembur Berlanjut)

@onready var lbl_badge: Label = $CenterCard/VBox/LblBadge
@onready var lbl_title: Label = $CenterCard/VBox/LblTitle
@onready var lbl_dialog: Label = $CenterCard/VBox/LblDialog
@onready var lbl_stats: Label = $CenterCard/VBox/LblStats
@onready var btn_ulangi_s4: Button = $CenterCard/VBox/BtnRow/BtnUlangiS4
@onready var statue_visual: Control = $CenterCard/VBox/VisualRow/StatueVisual
@onready var presiden_rect: TextureRect = $CenterCard/VBox/VisualRow/PresidenSprite
@onready var bara_rect: TextureRect = $CenterCard/VBox/VisualRow/BaraSprite


func _ready() -> void:
	get_tree().paused = false
	var kas: float = GameManager.kas_negara_miliar if GameManager else 0.0
	var is_true: bool = GameManager != null and kas >= GameManager.TARGET_KAS_MILIAR

	if is_true:
		if AudioManager:
			AudioManager.play_sfx("boss_defeat")
		if lbl_badge:
			lbl_badge.text = "TRUE ENDING • BINTANG 5 • PEMANEN TELADAN REPUBLIK"
			lbl_badge.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
		if lbl_title:
			lbl_title.text = "PATUNG EMAS SAWIT 50 METER DIRESMIKAN!"
		if lbl_dialog:
			lbl_dialog.text = "Presiden: \"LUAR BIASA, BARA! Satu triliun masuk rekening negara! Hasrat saya akhirnya terpuaskan—besok kita resmikan patung sawit emas setinggi 50 meter. Kamu dapat bonus satu hari libur!\""
		if statue_visual:
			statue_visual.visible = true
		if btn_ulangi_s4:
			btn_ulangi_s4.visible = false
	else:
		if AudioManager:
			AudioManager.play_sfx("error")
		if lbl_badge:
			lbl_badge.text = "ALTERNATE ENDING • KURANG SETORAN"
			lbl_badge.add_theme_color_override("font_color", Color(1.0, 0.65, 0.3))
		if lbl_title:
			lbl_title.text = "LEMBUR BERLANJUT!"
		var kurang_m := maxf(0.0, 1000.0 - kas)
		if lbl_dialog:
			lbl_dialog.text = "Presiden: \"Lho kok cuma %s? Kurang %.0f Miliar nih, Bara! Kurang jauh dari target patung emas saya. Istirahat lima menit, habis itu ayo panen ulang—lembur lagi ya!\"" % [
				GameManager.format_rupiah(kas) if GameManager else "Rp 0",
				kurang_m,
			]
		if statue_visual:
			statue_visual.visible = false
		if bara_rect:
			bara_rect.modulate = Color(0.78, 0.78, 0.88)
		if btn_ulangi_s4:
			btn_ulangi_s4.visible = true

	if lbl_stats and GameManager:
		var bonus_parts: Array[String] = []
		if GameManager.speed_bonus_awarded:
			bonus_parts.append("Kecepatan <18m (+Rp50M)")
		if GameManager.no_gameover_bonus_awarded:
			bonus_parts.append("Tanpa Game Over (+Rp50M)")
		var bonus_txt := ", ".join(bonus_parts) if not bonus_parts.is_empty() else "Tidak ada"
		lbl_stats.text = (
			"Total Kas Negara: %s\n" % GameManager.format_rupiah(GameManager.kas_negara_miliar)
			+ "Tandan Emas Disetor: %d tandan  |  Bonus: %s\n" % [GameManager.delivered_tandan, bonus_txt]
			+ "Sawit Sehat: %d%%  |  Peti Terbuka: %d / %d\n" % [GameManager.get_sawit_sehat_percent(), GameManager.peti_opened, GameManager.TOTAL_PETI]
			+ "Total Musuh Dikalahkan: %d  |  Waktu Main: %s" % [GameManager.total_enemies_killed, GameManager.format_duration(GameManager.total_play_time)]
		)


func _on_btn_ulangi_s4_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	if GameManager:
		GameManager.retry_scenario_4()


func _on_btn_main_lagi_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	if GameManager:
		GameManager.reset_run()
		GameManager.goto_scenario(1)


func _on_btn_menu_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
