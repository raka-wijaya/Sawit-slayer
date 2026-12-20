extends Area2D
class_name SawitInteractable
## Objek interaktif reusable untuk Skenario 1-4:
## - CHEST          : Peti Kayu Harta (upgrade Egrek / pupuk + Rp50 Miliar)
## - CHECKPOINT     : Tugu Checkpoint (simpan posisi respawn + heal 100% + komentar radio)
## - SAWIT_KLASTER  : Pohon Sawit layu (kalahkan penjaga -> tahan E 3 detik -> berubah sehat)
## - TANDAN_EMAS    : Tandan Sawit Emas (Panen Raya S4 -> bawa ke zona SETOR ISTANA)

signal sawit_cleaned
signal chest_opened
signal tandan_collected

enum ObjectKind { CHEST, CHECKPOINT, SAWIT_KLASTER, TANDAN_EMAS }

@export var kind: ObjectKind = ObjectKind.CHEST
@export var reward_item: String = "pupuk_super" # pupuk / pupuk_super / disinfektan / egrek_lv2 / egrek_lv3
@export var extra_reward_item: String = "" # opsional item tambahan (misal Peti Utara S2: egrek_lv2 + pupuk_super)
@export var kas_bonus_miliar: float = 50.0
@export var hold_duration: float = 3.0 # khusus SAWIT_KLASTER
@export var guardian_group: String = "" # grup musuh penjaga klaster sawit
@export var sibling_tree_paths: Array[NodePath] = []
@export var bonus_disinfektan_on_clean: int = 0
@export var checkpoint_comment: String = "Ajudan Istana: 'Ingat Bara, target kita Rp1 Triliun! Jangan lupa ngopi!'"

@onready var sprite: Sprite2D = $Sprite2D

var is_used: bool = false
var _player_inside: PlayerBara = null
var _hold_progress: float = 0.0

var _prompt_label: Label = null
var _progress_bg: ColorRect = null
var _progress_fill: ColorRect = null


func _ready() -> void:
	collision_layer = 16 # Layer 5: Interactable
	collision_mask = 2   # Layer 2: Player
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	_set_initial_texture()
	_setup_ui_prompts()


func _setup_ui_prompts() -> void:
	_prompt_label = Label.new()
	_prompt_label.position = Vector2(-150, -96)
	_prompt_label.custom_minimum_size = Vector2(300, 28)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 15)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.55))
	_prompt_label.add_theme_color_override("font_outline_color", Color(0.04, 0.1, 0.05))
	_prompt_label.add_theme_constant_override("outline_size", 4)
	_prompt_label.visible = false
	_prompt_label.z_index = 25
	add_child(_prompt_label)

	if kind == ObjectKind.SAWIT_KLASTER:
		_progress_bg = ColorRect.new()
		_progress_bg.size = Vector2(104, 12)
		_progress_bg.position = Vector2(-52, -68)
		_progress_bg.color = Color(0.08, 0.14, 0.09, 0.9)
		_progress_bg.visible = false
		_progress_bg.z_index = 25
		add_child(_progress_bg)

		_progress_fill = ColorRect.new()
		_progress_fill.size = Vector2(0, 8)
		_progress_fill.position = Vector2(2, 2)
		_progress_fill.color = Color(0.35, 0.95, 0.45)
		_progress_bg.add_child(_progress_fill)


func _set_initial_texture() -> void:
	match kind:
		ObjectKind.CHEST:
			_load_tex("res://assets/environment/sprite_chest.png")
		ObjectKind.CHECKPOINT:
			_load_tex("res://assets/environment/sprite_tugu.png")
		ObjectKind.SAWIT_KLASTER:
			_load_tex("res://assets/environment/sprite_sawit_layu.png")
		ObjectKind.TANDAN_EMAS:
			_load_tex("res://assets/items_weapons/item_sawit_emas.png")


func _remaining_guardians() -> int:
	if guardian_group.is_empty():
		return 0
	var count := 0
	for n in get_tree().get_nodes_in_group(guardian_group):
		if is_instance_valid(n) and n.is_in_group("enemies"):
			count += 1
	return count


func _process(delta: float) -> void:
	if is_used or _player_inside == null:
		return

	if kind == ObjectKind.SAWIT_KLASTER:
		var rem := _remaining_guardians()
		if rem > 0:
			_hold_progress = 0.0
			if _progress_bg:
				_progress_bg.visible = false
			if _prompt_label:
				_prompt_label.text = "Kalahkan %d kuman penjaga dulu!" % rem
				_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45))
				_prompt_label.visible = true
			return

		if _prompt_label:
			_prompt_label.text = "Tahan [E] Pulihkan Sawit"
			_prompt_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
			_prompt_label.visible = true

		if Input.is_action_pressed("interaksi"):
			_hold_progress += delta
			if _progress_bg and _progress_fill:
				_progress_bg.visible = true
				_progress_fill.size.x = 100.0 * clampf(_hold_progress / hold_duration, 0.0, 1.0)
			if _hold_progress >= hold_duration:
				_activate(_player_inside)
		else:
			_hold_progress = maxf(0.0, _hold_progress - delta * 2.0)
			if _progress_bg and _progress_fill:
				_progress_bg.visible = _hold_progress > 0.02
				_progress_fill.size.x = 100.0 * clampf(_hold_progress / hold_duration, 0.0, 1.0)
	elif kind == ObjectKind.CHEST:
		if _prompt_label:
			_prompt_label.text = "Tekan [E] Buka Peti"
			_prompt_label.visible = true
		if Input.is_action_just_pressed("interaksi"):
			_activate(_player_inside)


func boost_with_pupuk(player: PlayerBara) -> bool:
	if is_used or kind != ObjectKind.SAWIT_KLASTER:
		return false
	if _remaining_guardians() > 0:
		FxHelper.spawn_floating_text(get_tree(), global_position, "Kalahkan penjaga dulu!", Color(1.0, 0.5, 0.45), 16)
		return false
	_hold_progress += hold_duration * 0.5
	if _hold_progress >= hold_duration:
		_activate(player)
	return true


func _on_body_entered(body: Node) -> void:
	if body is PlayerBara:
		_player_inside = body
		if kind == ObjectKind.SAWIT_KLASTER and not body.took_damage.is_connected(_on_player_took_damage):
			body.took_damage.connect(_on_player_took_damage)
		# Checkpoint aktif otomatis saat tersentuh & Tandan Emas langsung terambil untuk disetor
		if not is_used and (kind == ObjectKind.CHECKPOINT or kind == ObjectKind.TANDAN_EMAS):
			_activate(body)


func _on_body_exited(body: Node) -> void:
	if body == _player_inside:
		if body is PlayerBara and body.took_damage.is_connected(_on_player_took_damage):
			body.took_damage.disconnect(_on_player_took_damage)
		_player_inside = null
		_hold_progress = 0.0
		if _prompt_label:
			_prompt_label.visible = false
		if _progress_bg:
			_progress_bg.visible = false


func _on_player_took_damage(_amount: int) -> void:
	if kind == ObjectKind.SAWIT_KLASTER and not is_used and _hold_progress > 0.0:
		_hold_progress = 0.0
		if _progress_bg and _progress_fill:
			_progress_fill.size.x = 0.0
			_progress_bg.visible = false
		FxHelper.spawn_floating_text(get_tree(), global_position, "Terganggu serangan!", Color(1.0, 0.45, 0.35), 16)


func _grant_item_to_player(player: PlayerBara, item_id: String) -> String:
	match item_id:
		"egrek_lv2":
			player.upgrade_egrek(PlayerBara.EgrekTier.DISINFEKTAN)
			return "Egrek Disinfektan"
		"egrek_lv3":
			player.upgrade_egrek(PlayerBara.EgrekTier.BIO_LASER)
			return "Egrek Bio-Laser"
		"pupuk":
			player.add_item("pupuk", 1)
			return "Pupuk Anti-Kuman"
		"pupuk_super":
			player.add_item("pupuk_super", 1)
			return "Pupuk Super"
		"disinfektan":
			player.add_item("disinfektan", 1)
			return "Cairan Disinfektan"
	return ""


func _activate(player: PlayerBara) -> void:
	if is_used:
		return
	is_used = true
	if _prompt_label:
		_prompt_label.visible = false
	if _progress_bg:
		_progress_bg.visible = false

	match kind:
		ObjectKind.CHEST:
			_load_tex("res://assets/environment/sprite_chest_open.png")
			var reward_names: Array[String] = []
			var r1 := _grant_item_to_player(player, reward_item)
			if not r1.is_empty():
				reward_names.append(r1)
			if not extra_reward_item.is_empty():
				var r2 := _grant_item_to_player(player, extra_reward_item)
				if not r2.is_empty():
					reward_names.append(r2)
			if GameManager:
				GameManager.register_peti_opened(kas_bonus_miliar)
			if AudioManager:
				AudioManager.play_sfx("chest_open")
			FxHelper.spawn_sparkle_burst(get_tree(), global_position, Color(1.0, 0.88, 0.25), 10)
			var txt := "+%s & Rp%.0fM!" % [" + ".join(reward_names), kas_bonus_miliar]
			FxHelper.spawn_floating_text(get_tree(), global_position, txt, Color(1.0, 0.92, 0.35), 18)
			chest_opened.emit()

		ObjectKind.CHECKPOINT:
			_load_tex("res://assets/environment/sprite_tugu_aktif.png")
			player.heal(player.max_hp)
			if GameManager:
				GameManager.last_checkpoint_pos = global_position
				GameManager.emit_radio_comment("Radio Istana", checkpoint_comment)
			if AudioManager:
				AudioManager.play_sfx("checkpoint")
			FxHelper.spawn_ring_burst(get_tree(), global_position, Color(0.4, 0.95, 0.85), 18.0, 96.0, 0.45)
			FxHelper.spawn_floating_text(get_tree(), global_position, "CHECKPOINT! HP 100%", Color(0.45, 1.0, 0.9), 18)

		ObjectKind.SAWIT_KLASTER:
			_load_tex("res://assets/environment/sprite_sawit_sehat.png")
			for path in sibling_tree_paths:
				var sib := get_node_or_null(path) as Sprite2D
				if sib and ResourceLoader.exists("res://assets/environment/sprite_sawit_sehat.png"):
					sib.texture = load("res://assets/environment/sprite_sawit_sehat.png")
			if bonus_disinfektan_on_clean > 0:
				player.add_item("disinfektan", bonus_disinfektan_on_clean)
			if GameManager:
				GameManager.register_sawit_cleaned()
			if AudioManager:
				AudioManager.play_sfx("sawit_clean")
			FxHelper.spawn_ring_burst(get_tree(), global_position, Color(0.45, 1.0, 0.55), 24.0, 150.0, 0.55)
			FxHelper.spawn_sparkle_burst(get_tree(), global_position, Color(0.5, 1.0, 0.6), 12)
			var msg := "Sawit Pulih! +Rp38M"
			if bonus_disinfektan_on_clean > 0:
				msg += " & +1 Disinfektan!"
			FxHelper.spawn_floating_text(get_tree(), global_position, msg, Color(0.5, 1.0, 0.65), 20)
			sawit_cleaned.emit()

		ObjectKind.TANDAN_EMAS:
			if GameManager:
				GameManager.pickup_tandan()
			if AudioManager:
				AudioManager.play_sfx("harvest_pickup")
			FxHelper.spawn_sparkle_burst(get_tree(), global_position, Color(1.0, 0.9, 0.25), 8)
			FxHelper.spawn_floating_text(get_tree(), global_position, "+1 Tandan Emas! Bawa ke Truk!", Color(1.0, 0.92, 0.35), 18)
			tandan_collected.emit()
			queue_free()


func _load_tex(res_path: String) -> void:
	if sprite and ResourceLoader.exists(res_path):
		sprite.texture = load(res_path)
