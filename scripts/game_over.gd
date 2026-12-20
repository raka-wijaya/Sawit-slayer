extends Control
## Layar Game Over — Wabah Tak Terkendali (3 Nyawa Lembur Habis di Skenario 2)

@onready var lbl_quote: Label = $CenterCard/VBox/LblQuote
@onready var lbl_stats: Label = $CenterCard/VBox/LblStats


func _ready() -> void:
	get_tree().paused = false
	if AudioManager:
		AudioManager.play_sfx("boss_appear")
	if lbl_quote:
		lbl_quote.text = "\"Kebun gagal panen! Kuman-kuman sudah bikin markas di pohon sawit saya. Ulangi misi sebelum laporan anggaran meledak!\""
	if lbl_stats and GameManager:
		lbl_stats.text = "Kas Terkumpul: %s\nSawit Sehat: %d%%  |  Peti: %d / %d  |  Musuh Dikalahkan: %d\nWaktu Bermain: %s" % [
			GameManager.format_rupiah(GameManager.kas_negara_miliar),
			GameManager.get_sawit_sehat_percent(),
			GameManager.peti_opened,
			GameManager.TOTAL_PETI,
			GameManager.total_enemies_killed,
			GameManager.format_duration(GameManager.total_play_time),
		]


func _on_btn_coba_s2_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	if GameManager:
		GameManager.retry_scenario_2()


func _on_btn_ulangi_awal_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	if GameManager:
		GameManager.reset_run()
		GameManager.goto_scenario(1)


func _on_btn_menu_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
