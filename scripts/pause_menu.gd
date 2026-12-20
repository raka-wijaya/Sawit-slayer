extends CanvasLayer
## Menu Jeda (Pause Menu) untuk semua skenario gameplay.

@onready var root_panel: Control = $RootPanel
@onready var main_box: Control = $RootPanel/CenterCard/MainBox
@onready var settings_box: Control = $RootPanel/CenterCard/SettingsBox
@onready var sfx_slider: HSlider = $RootPanel/CenterCard/SettingsBox/VolumeRow/SfxSlider
@onready var lbl_vol_val: Label = $RootPanel/CenterCard/SettingsBox/VolumeRow/LblVolVal
@onready var btn_touch_mode: Button = $RootPanel/CenterCard/SettingsBox/TouchRow/BtnTouchMode

const TOUCH_MODE_LABELS: Array = ["Otomatis", "Selalu Tampil", "Sembunyikan"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if root_panel:
		root_panel.visible = false
	if settings_box:
		settings_box.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		toggle_pause()
		get_viewport().set_input_as_handled()


func toggle_pause() -> void:
	var new_paused := not get_tree().paused
	get_tree().paused = new_paused
	if root_panel:
		root_panel.visible = new_paused
	if main_box:
		main_box.visible = true
	if settings_box:
		settings_box.visible = false


func _on_btn_lanjutkan_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	get_tree().paused = false
	if root_panel:
		root_panel.visible = false


func _on_btn_ulangi_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	get_tree().paused = false
	if GameManager:
		var sc := GameManager.current_scenario
		if sc == 2:
			GameManager.retry_scenario_2()
		elif sc == 3:
			GameManager.restore_s3_snapshot()
			GameManager.goto_scenario(3)
		elif sc == 4:
			GameManager.retry_scenario_4()
		else:
			GameManager.reset_run()
			GameManager.goto_scenario(1)
	else:
		get_tree().reload_current_scene()


func _on_btn_pengaturan_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	if main_box:
		main_box.visible = false
	if settings_box:
		settings_box.visible = true
	_sync_settings_ui()


func _on_btn_menu_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	get_tree().paused = false
	if GameManager:
		GameManager.is_run_active = false
		GameManager.harvest_active = false
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")


func _sync_settings_ui() -> void:
	if not AudioManager:
		return
	if sfx_slider:
		sfx_slider.value = AudioManager.get_volume_percent()
	if lbl_vol_val:
		lbl_vol_val.text = "%d%%" % int(round(AudioManager.get_volume_percent()))
	if btn_touch_mode:
		btn_touch_mode.text = TOUCH_MODE_LABELS[clampi(AudioManager.touch_controls_mode, 0, 2)]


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
	var hud := get_tree().current_scene.find_child("HUD", true, false)
	if hud and hud.has_method("refresh_touch_controls_visibility"):
		hud.refresh_touch_controls_visibility()


func _on_btn_kembali_settings_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	if settings_box:
		settings_box.visible = false
	if main_box:
		main_box.visible = true
