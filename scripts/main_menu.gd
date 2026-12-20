extends Control
## Layar Menu Utama Sawit Slayer: Misi 1 Triliun

@onready var settings_panel: Control = $SettingsPanel
@onready var sfx_slider: HSlider = $SettingsPanel/VBox/VolumeRow/SfxSlider
@onready var lbl_vol_val: Label = $SettingsPanel/VBox/VolumeRow/LblVolVal
@onready var btn_touch_mode: Button = $SettingsPanel/VBox/TouchRow/BtnTouchMode

const TOUCH_MODE_LABELS: Array = ["Otomatis", "Selalu Tampil", "Sembunyikan"]


func _ready() -> void:
	get_tree().paused = false
	if settings_panel:
		settings_panel.visible = false
	_sync_settings_ui()


func _sync_settings_ui() -> void:
	if not AudioManager:
		return
	if sfx_slider:
		sfx_slider.value = AudioManager.get_volume_percent()
	if lbl_vol_val:
		lbl_vol_val.text = "%d%%" % int(round(AudioManager.get_volume_percent()))
	if btn_touch_mode:
		btn_touch_mode.text = TOUCH_MODE_LABELS[clampi(AudioManager.touch_controls_mode, 0, 2)]


func _on_btn_mulai_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	if GameManager:
		GameManager.reset_run()
	get_tree().change_scene_to_file("res://scenes/main/intro_cutscene.tscn")


func _on_btn_pengaturan_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	_sync_settings_ui()
	if settings_panel:
		settings_panel.visible = true


func _on_btn_keluar_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	get_tree().quit()


func _on_sfx_slider_changed(value: float) -> void:
	if AudioManager:
		AudioManager.set_volume_percent(value)
	if lbl_vol_val:
		lbl_vol_val.text = "%d%%" % int(round(value))


func _on_btn_touch_mode_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
		AudioManager.touch_controls_mode = (AudioManager.touch_controls_mode + 1) % 3
	_sync_settings_ui()


func _on_btn_tutup_settings_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	if settings_panel:
		settings_panel.visible = false
