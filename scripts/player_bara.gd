extends CharacterBody2D
class_name PlayerBara
## Skrip utama karakter pemain: Agen Bara (Pemanen & Penyuluh Elit Negara)
## Membutuhkan aset dari res://assets/characters/bara_frames.tres

signal hp_changed(current_hp: int, max_hp: int)
signal ep_changed(current_ep: float, max_ep: float)
signal stats_changed(level: int, exp_total: int, next_exp: int, atk: int)
signal weapon_changed(tier: int, weapon_name: String)
signal inventory_changed(pupuk: int, pupuk_super: int, disinfektan: int)
signal buff_changed(disinfektan_time_left: float)
signal dash_cd_changed(remaining: float, total: float)
signal took_damage(amount: int)
signal died

enum EgrekTier {
	BIASA = 1,
	DISINFEKTAN = 2,
	BIO_LASER = 3,
}

# Tabel progresi sesuai GDD Bab 4.1
const LEVEL_EXP_THRESHOLDS: Array[int] = [0, 100, 280, 520]
const LEVEL_MAX_HP: Array[int] = [100, 120, 140, 160]
# Dasar murni agar (Dasar + Bonus Egrek +0/+12/+20) = 20 / 32 / 48 / 65 tepat sesuai GDD Bab 4.1
const LEVEL_BASE_ATK: Array[int] = [20, 32, 36, 45]

# Bonus senjata sesuai GDD Bab 4.2
const EGREK_BONUS_ATK: Dictionary = {
	EgrekTier.BIASA: 0,
	EgrekTier.DISINFEKTAN: 12,
	EgrekTier.BIO_LASER: 20,
}
const EGREK_RANGE_SCALE: Dictionary = {
	EgrekTier.BIASA: 1.2,
	EgrekTier.DISINFEKTAN: 1.45,
	EgrekTier.BIO_LASER: 1.75,
}
const EGREK_NAMES: Dictionary = {
	EgrekTier.BIASA: "Egrek Biasa",
	EgrekTier.DISINFEKTAN: "Egrek Disinfektan",
	EgrekTier.BIO_LASER: "Egrek Bio-Laser",
}

@export_group("Pergerakan & Dash")
@export var move_speed: float = 280.0
@export var dash_speed: float = 700.0
@export var dash_duration: float = 0.18
@export var invuln_after_hit: float = 0.6
@export var dash_iframe_duration: float = 0.30

@export_group("Pertarungan")
@export var tile_size_px: float = 128.0
@export var base_attack_cooldown: float = 0.35
@export var attack_active_time: float = 0.14
@export var spray_ep_cost: float = 30.0
@export var base_spray_radius: float = 190.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_pivot: Node2D = $AttackPivot
@onready var attack_hitbox: Area2D = $AttackPivot/AttackHitbox
@onready var fx_slash: Sprite2D = $AttackPivot/FxSlash
@onready var fx_spray: Sprite2D = $FxSpray
@onready var interact_area: Area2D = $InteractArea
@onready var camera: Camera2D = get_node_or_null("Camera2D")

var level: int = 1
var exp_total: int = 0
var max_hp: int = 100
var current_hp: int = 100
var max_ep: float = 100.0
var current_ep: float = 100.0
var egrek_tier: EgrekTier = EgrekTier.BIASA

var count_pupuk: int = 3
var count_pupuk_super: int = 0
var count_disinfektan: int = 1

var facing: Vector2 = Vector2.RIGHT
var is_attacking: bool = false
var is_dashing: bool = false
var is_invulnerable: bool = false
var is_input_locked: bool = false

var _attack_cd_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _dash_cd_total: float = 2.0
var _invuln_timer: float = 0.0
var _disinfektan_buff_timer: float = 0.0
var _spray_fx_timer: float = 0.0
var _hit_this_swing: Array[Node] = []
var _is_dead: bool = false

var _carry_badge: Node2D = null
var _carry_label: Label = null
var _weapon_glow: ColorRect = null


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2 # Layer 2: Player
	collision_mask = 1 | 4 # World/Tile + Enemy

	if sprite and sprite.sprite_frames == null:
		var frames := load("res://assets/characters/bara_frames.tres")
		if frames:
			sprite.sprite_frames = frames

	if attack_hitbox:
		attack_hitbox.collision_layer = 8 # Layer 4: AttackHitbox
		attack_hitbox.collision_mask = 4  # Layer 3: Enemy
		attack_hitbox.monitoring = false
		if not attack_hitbox.body_entered.is_connected(_on_attack_hitbox_body_entered):
			attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
		if not attack_hitbox.area_entered.is_connected(_on_attack_hitbox_area_entered):
			attack_hitbox.area_entered.connect(_on_attack_hitbox_area_entered)

	if fx_slash:
		fx_slash.visible = false
	if fx_spray:
		fx_spray.visible = false

	_setup_visual_badges()
	_restore_from_game_manager()
	_apply_weapon_reach()
	_update_weapon_visual()
	_emit_all_stats()


func _exit_tree() -> void:
	if GameManager and not _is_dead:
		GameManager.save_player_state(self)


func _setup_visual_badges() -> void:
	# Indikator visual Tandan Sawit Emas yang sedang dibawa (Skenario 4)
	_carry_badge = Node2D.new()
	_carry_badge.position = Vector2(0, -78)
	_carry_badge.visible = false
	_carry_badge.z_index = 20
	add_child(_carry_badge)

	var icon := Sprite2D.new()
	if ResourceLoader.exists("res://assets/items_weapons/item_sawit_emas.png"):
		icon.texture = load("res://assets/items_weapons/item_sawit_emas.png")
	icon.scale = Vector2(0.55, 0.55)
	_carry_badge.add_child(icon)

	_carry_label = Label.new()
	_carry_label.position = Vector2(14, -14)
	_carry_label.add_theme_font_size_override("font_size", 18)
	_carry_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
	_carry_label.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.05))
	_carry_label.add_theme_constant_override("outline_size", 4)
	_carry_badge.add_child(_carry_label)

	# Penanda visual upgrade senjata di dekat bahu/senjata Bara
	_weapon_glow = ColorRect.new()
	_weapon_glow.size = Vector2(14, 14)
	_weapon_glow.position = Vector2(26, -24)
	_weapon_glow.visible = false
	add_child(_weapon_glow)

	if GameManager:
		if not GameManager.carried_tandan_changed.is_connected(_on_carried_tandan_changed):
			GameManager.carried_tandan_changed.connect(_on_carried_tandan_changed)
		_on_carried_tandan_changed(GameManager.carried_tandan)


func _on_carried_tandan_changed(count: int) -> void:
	if _carry_badge and _carry_label:
		_carry_badge.visible = count > 0
		_carry_label.text = "x%d" % count


func _restore_from_game_manager() -> void:
	if not GameManager or GameManager.player_state.is_empty():
		return
	var st: Dictionary = GameManager.player_state
	level = clampi(int(st.get("level", 1)), 1, 4)
	exp_total = int(st.get("exp_total", 0))
	max_hp = int(st.get("max_hp", LEVEL_MAX_HP[level - 1]))
	current_hp = clampi(int(st.get("current_hp", max_hp)), 1, max_hp)
	current_ep = clampf(float(st.get("current_ep", max_ep)), 0.0, max_ep)
	egrek_tier = clampi(int(st.get("egrek_tier", 1)), 1, 3) as EgrekTier
	count_pupuk = int(st.get("count_pupuk", 3))
	count_pupuk_super = int(st.get("count_pupuk_super", 0))
	count_disinfektan = int(st.get("count_disinfektan", 1))


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_update_timers(delta)
	if is_input_locked:
		velocity = Vector2.ZERO
		_update_animation()
		return
	_handle_movement()
	_handle_actions()
	_update_animation()


func _update_timers(delta: float) -> void:
	_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)
	if _dash_cd_timer > 0.0:
		_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
		dash_cd_changed.emit(_dash_cd_timer, _dash_cd_total)

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
		if _invuln_timer <= 0.0 and not is_dashing:
			is_invulnerable = false
			if sprite:
				sprite.modulate = Color.WHITE

	if _disinfektan_buff_timer > 0.0:
		_disinfektan_buff_timer = maxf(0.0, _disinfektan_buff_timer - delta)
		buff_changed.emit(_disinfektan_buff_timer)
		if _disinfektan_buff_timer <= 0.0:
			_emit_stats()

	if _spray_fx_timer > 0.0:
		_spray_fx_timer = maxf(0.0, _spray_fx_timer - delta)
		if _spray_fx_timer <= 0.0 and fx_spray:
			fx_spray.visible = false

	# Regenerasi EP Pupuk (+20% lebih cepat saat Level 4)
	var ep_regen: float = 8.0 * (1.2 if level >= 4 else 1.0)
	if current_ep < max_ep:
		current_ep = minf(max_ep, current_ep + ep_regen * delta)
		ep_changed.emit(current_ep, max_ep)

	if is_dashing:
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			is_dashing = false


func _handle_movement() -> void:
	var input_dir: Vector2 = Input.get_vector("gerak_kiri", "gerak_kanan", "gerak_atas", "gerak_bawah")
	if input_dir.length_squared() > 0.01:
		facing = input_dir.normalized()
		if sprite:
			sprite.flip_h = facing.x < -0.05
		if attack_pivot:
			attack_pivot.rotation = facing.angle()
		if _weapon_glow:
			_weapon_glow.position = Vector2(-36 if sprite and sprite.flip_h else 24, -22)

	if is_dashing:
		velocity = facing * dash_speed
	elif is_attacking:
		velocity = input_dir * (move_speed * 0.45)
	else:
		velocity = input_dir * move_speed
	move_and_slide()


func _is_pointer_blocking_ui() -> bool:
	var vp := get_viewport()
	if vp == null:
		return false
	return vp.gui_get_hovered_control() != null


func _handle_actions() -> void:
	if Input.is_action_just_pressed("serang") and _attack_cd_timer <= 0.0 and not is_dashing:
		if not (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _is_pointer_blocking_ui()):
			perform_egrek_attack()

	if Input.is_action_just_pressed("dash") and _dash_cd_timer <= 0.0 and not is_dashing:
		if not (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and _is_pointer_blocking_ui()):
			perform_dash()

	if Input.is_action_just_pressed("spray"):
		perform_spray_360()

	if Input.is_action_just_pressed("item_1"):
		use_pupuk_biasa()
	elif Input.is_action_just_pressed("item_2"):
		use_pupuk_super()
	elif Input.is_action_just_pressed("item_3"):
		use_disinfektan()


func _update_animation() -> void:
	if not sprite or sprite.sprite_frames == null:
		return
	if is_attacking:
		if sprite.animation != &"attack":
			sprite.play(&"attack")
	elif velocity.length_squared() > 25.0:
		if sprite.animation != &"walk":
			sprite.play(&"walk")
	else:
		if sprite.animation != &"idle":
			sprite.play(&"idle")


func get_total_attack(target_enemy_type: String = "") -> int:
	var base_atk: int = LEVEL_BASE_ATK[clampi(level - 1, 0, LEVEL_BASE_ATK.size() - 1)]
	var weapon_bonus: int = EGREK_BONUS_ATK.get(egrek_tier, 0)
	var total: float = float(base_atk + weapon_bonus)

	# Efek unik Tier 2: +25% damage vs Jamur Ganoderma & Bos
	if egrek_tier == EgrekTier.DISINFEKTAN and (target_enemy_type == "JAMUR" or target_enemy_type == "BOSS"):
		total *= 1.25

	# Buff Cairan Disinfektan: +30% ATK selama 12 detik
	if _disinfektan_buff_timer > 0.0:
		total *= 1.30

	return int(round(total))


func perform_egrek_attack() -> void:
	is_attacking = true
	_hit_this_swing.clear()

	# Tier 3 Bio-Laser memotong cooldown serangan 15%
	var cd_mult: float = 0.85 if egrek_tier == EgrekTier.BIO_LASER else 1.0
	_attack_cd_timer = base_attack_cooldown * cd_mult

	if AudioManager:
		AudioManager.play_sfx("laser" if egrek_tier == EgrekTier.BIO_LASER else "slash")

	if fx_slash:
		var fx_path := "res://assets/items_weapons/fx_laser.png" if egrek_tier == EgrekTier.BIO_LASER else "res://assets/items_weapons/fx_slash.png"
		var tex := load(fx_path)
		if tex:
			fx_slash.texture = tex
		match egrek_tier:
			EgrekTier.BIASA:
				fx_slash.modulate = Color(0.95, 1.0, 0.95)
			EgrekTier.DISINFEKTAN:
				fx_slash.modulate = Color(0.35, 1.0, 0.55)
			EgrekTier.BIO_LASER:
				fx_slash.modulate = Color(0.45, 0.95, 1.0)
		fx_slash.visible = true

	if attack_hitbox:
		attack_hitbox.monitoring = true

	# Bonus gelombang Bio-Laser jarak pendek
	if egrek_tier == EgrekTier.BIO_LASER:
		_fire_bio_laser_wave()

	await get_tree().create_timer(attack_active_time).timeout
	if not is_instance_valid(self):
		return
	is_attacking = false
	if attack_hitbox:
		attack_hitbox.monitoring = false
	if fx_slash:
		fx_slash.visible = false


func _fire_bio_laser_wave() -> void:
	var wave := Area2D.new()
	wave.collision_layer = 8 # Layer 4: AttackHitbox
	wave.collision_mask = 4  # Layer 3: Enemy
	wave.global_position = global_position + facing * 56.0
	wave.rotation = facing.angle()

	var spr := Sprite2D.new()
	var tex := load("res://assets/items_weapons/fx_laser.png")
	if tex:
		spr.texture = tex
	spr.scale = Vector2(0.85, 0.85)
	spr.modulate = Color(0.55, 0.95, 1.0)
	wave.add_child(spr)

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 30.0
	col.shape = shape
	wave.add_child(col)

	get_tree().current_scene.add_child(wave)
	var hit_flag := [false]
	wave.body_entered.connect(func(body: Node) -> void:
		if hit_flag[0] or not is_instance_valid(wave):
			return
		if body.is_in_group("enemies") and body.has_method("take_damage"):
			hit_flag[0] = true
			var e_type: String = body.get("enemy_type") if "enemy_type" in body else ""
			var dmg: int = int(round(get_total_attack(e_type) * 0.65))
			body.take_damage(dmg)
			wave.queue_free()
	)

	var tween := wave.create_tween()
	tween.tween_property(wave, "global_position", wave.global_position + facing * 240.0, 0.28)
	tween.tween_callback(wave.queue_free)


func perform_dash() -> void:
	is_dashing = true
	is_invulnerable = true
	_dash_timer = dash_duration
	_invuln_timer = maxf(_invuln_timer, dash_iframe_duration)
	# Cooldown Dash: 2.0s (Lv.1-2) -> 1.6s (Lv.3+)
	_dash_cd_total = 1.6 if level >= 3 else 2.0
	_dash_cd_timer = _dash_cd_total
	dash_cd_changed.emit(_dash_cd_timer, _dash_cd_total)
	if AudioManager:
		AudioManager.play_sfx("dash")
	if sprite:
		sprite.modulate.a = 0.65
	FxHelper.spawn_sparkle_burst(get_tree(), global_position, Color(0.5, 0.9, 1.0), 5)


func perform_spray_360() -> void:
	if level < 2:
		FxHelper.spawn_floating_text(get_tree(), global_position, "Spray terbuka di Lv.2!", Color(1.0, 0.85, 0.4), 16)
		return
	if current_ep < spray_ep_cost:
		FxHelper.spawn_floating_text(get_tree(), global_position, "EP Pupuk kurang!", Color(1.0, 0.5, 0.4), 16)
		return

	current_ep -= spray_ep_cost
	ep_changed.emit(current_ep, max_ep)

	if AudioManager:
		AudioManager.play_sfx("spray")

	var radius: float = base_spray_radius * (1.25 if level >= 4 else 1.0)
	if fx_spray:
		var tex := load("res://assets/items_weapons/fx_spray.png")
		if tex:
			fx_spray.texture = tex
		var s: float = radius / 40.0
		fx_spray.scale = Vector2(s, s)
		fx_spray.modulate = Color(0.45, 1.0, 0.65, 0.82)
		fx_spray.visible = true
		_spray_fx_timer = 0.30
	FxHelper.spawn_ring_burst(get_tree(), global_position, Color(0.35, 0.95, 0.55), 32.0, radius, 0.32)

	# Area damage 360 derajat ke semua musuh dalam radius
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node2D and global_position.distance_to(enemy.global_position) <= radius:
			if enemy.has_method("take_damage"):
				var e_type: String = enemy.get("enemy_type") if "enemy_type" in enemy else ""
				enemy.take_damage(int(round(get_total_attack(e_type) * 1.1)))


func _on_attack_hitbox_body_entered(body: Node) -> void:
	_try_hit_target(body)


func _on_attack_hitbox_area_entered(area: Area2D) -> void:
	_try_hit_target(area.get_parent())


func _try_hit_target(target: Node) -> void:
	if target == null or target == self or target in _hit_this_swing:
		return
	if target.is_in_group("enemies") and target.has_method("take_damage"):
		_hit_this_swing.append(target)
		var e_type: String = target.get("enemy_type") if "enemy_type" in target else ""
		target.take_damage(get_total_attack(e_type))


func gain_exp(amount: int) -> void:
	exp_total += amount
	var leveled_up := false
	while level < LEVEL_EXP_THRESHOLDS.size() and exp_total >= LEVEL_EXP_THRESHOLDS[level]:
		level += 1
		max_hp = LEVEL_MAX_HP[level - 1]
		current_hp = max_hp # Bonus heal penuh saat naik level
		leveled_up = true
		hp_changed.emit(current_hp, max_hp)
	if leveled_up:
		if AudioManager:
			AudioManager.play_sfx("level_up")
		FxHelper.spawn_ring_burst(get_tree(), global_position, Color(1.0, 0.88, 0.25), 24.0, 140.0, 0.55)
		FxHelper.spawn_sparkle_burst(get_tree(), global_position, Color(0.45, 1.0, 0.55), 12)
		var unlock_msg := "LEVEL UP! LV.%d" % level
		if level == 2:
			unlock_msg = "LV.2! Skill Spray [Q] Terbuka!"
		elif level == 3:
			unlock_msg = "LV.3! Dash Cooldown 1.6 dtk!"
		elif level == 4:
			unlock_msg = "LV.4! Spray +25% & EP Regen +20%!"
		FxHelper.spawn_floating_text(get_tree(), global_position + Vector2(0, -24), unlock_msg, Color(1.0, 0.92, 0.3), 22)
	_emit_stats()
	if GameManager:
		GameManager.save_player_state(self)


func upgrade_egrek(new_tier: EgrekTier) -> void:
	if new_tier > egrek_tier:
		egrek_tier = new_tier
		_apply_weapon_reach()
		_update_weapon_visual()
		weapon_changed.emit(int(egrek_tier), EGREK_NAMES.get(egrek_tier, "Egrek"))
		_emit_stats()
		FxHelper.spawn_ring_burst(get_tree(), global_position, Color(0.35, 1.0, 0.75), 20.0, 120.0, 0.5)
		FxHelper.spawn_floating_text(get_tree(), global_position, "Senjata: %s!" % EGREK_NAMES.get(egrek_tier, "Egrek"), Color(0.4, 1.0, 0.8), 22)
		if GameManager:
			GameManager.save_player_state(self)


func _apply_weapon_reach() -> void:
	if not attack_hitbox:
		return
	var reach_tiles: float = EGREK_RANGE_SCALE.get(egrek_tier, 1.2)
	var ratio: float = reach_tiles / 1.2
	attack_hitbox.position = Vector2.ZERO
	attack_hitbox.scale = Vector2(ratio, ratio)
	if fx_slash:
		fx_slash.position = Vector2(tile_size_px * 0.58 * ratio, 0.0)
		fx_slash.scale = Vector2(1.15 * ratio, 1.35 * ratio)


func _update_weapon_visual() -> void:
	if not _weapon_glow:
		return
	match egrek_tier:
		EgrekTier.BIASA:
			_weapon_glow.visible = false
		EgrekTier.DISINFEKTAN:
			_weapon_glow.visible = true
			_weapon_glow.color = Color(0.25, 0.95, 0.45, 0.9)
		EgrekTier.BIO_LASER:
			_weapon_glow.visible = true
			_weapon_glow.color = Color(0.35, 0.95, 1.0, 0.95)


func add_item(item_id: String, qty: int = 1) -> void:
	match item_id:
		"pupuk":
			count_pupuk += qty
		"pupuk_super":
			count_pupuk_super += qty
		"disinfektan":
			count_disinfektan += qty
	inventory_changed.emit(count_pupuk, count_pupuk_super, count_disinfektan)
	if GameManager:
		GameManager.save_player_state(self)


func use_pupuk_biasa() -> void:
	if count_pupuk <= 0:
		FxHelper.spawn_floating_text(get_tree(), global_position, "Pupuk habis!", Color(1.0, 0.5, 0.4), 16)
		return
	var helped_sawit := _try_boost_nearby_sawit()
	if current_hp >= max_hp and not helped_sawit:
		FxHelper.spawn_floating_text(get_tree(), global_position, "HP sudah penuh!", Color(0.85, 0.95, 0.85), 16)
		return
	count_pupuk -= 1
	heal(45)
	if AudioManager:
		AudioManager.play_sfx("item_use")
	FxHelper.spawn_sparkle_burst(get_tree(), global_position, Color(0.35, 0.95, 0.45), 8)
	FxHelper.spawn_floating_text(get_tree(), global_position, "+45 HP" if not helped_sawit else "+45 HP & Pupuk Sawit!", Color(0.4, 1.0, 0.55), 18)
	inventory_changed.emit(count_pupuk, count_pupuk_super, count_disinfektan)
	if GameManager:
		GameManager.save_player_state(self)


func _try_boost_nearby_sawit() -> bool:
	if not interact_area:
		return false
	for area in interact_area.get_overlapping_areas():
		if area.has_method("boost_with_pupuk") and area.boost_with_pupuk(self):
			return true
	return false


func use_pupuk_super() -> void:
	if count_pupuk_super <= 0:
		FxHelper.spawn_floating_text(get_tree(), global_position, "Pupuk Super habis!", Color(1.0, 0.5, 0.4), 16)
		return
	count_pupuk_super -= 1
	heal(90)
	current_ep = max_ep
	ep_changed.emit(current_ep, max_ep)
	if AudioManager:
		AudioManager.play_sfx("item_use")
	FxHelper.spawn_ring_burst(get_tree(), global_position, Color(0.35, 1.0, 0.6), 18.0, 95.0, 0.35)
	FxHelper.spawn_floating_text(get_tree(), global_position, "+90 HP & EP 100%!", Color(0.4, 1.0, 0.75), 18)
	inventory_changed.emit(count_pupuk, count_pupuk_super, count_disinfektan)
	if GameManager:
		GameManager.save_player_state(self)


func use_disinfektan() -> void:
	if count_disinfektan <= 0:
		FxHelper.spawn_floating_text(get_tree(), global_position, "Disinfektan habis!", Color(1.0, 0.5, 0.4), 16)
		return
	count_disinfektan -= 1
	_disinfektan_buff_timer = 12.0
	buff_changed.emit(_disinfektan_buff_timer)
	_emit_stats()
	if AudioManager:
		AudioManager.play_sfx("item_use")
	FxHelper.spawn_ring_burst(get_tree(), global_position, Color(0.3, 0.85, 1.0), 18.0, 95.0, 0.35)
	FxHelper.spawn_floating_text(get_tree(), global_position, "ATK +30% (12 dtk)!", Color(0.4, 0.9, 1.0), 18)
	inventory_changed.emit(count_pupuk, count_pupuk_super, count_disinfektan)
	if GameManager:
		GameManager.save_player_state(self)


func heal(amount: int) -> void:
	current_hp = mini(max_hp, current_hp + amount)
	hp_changed.emit(current_hp, max_hp)
	if GameManager:
		GameManager.save_player_state(self)


func take_damage(amount: int) -> void:
	if is_invulnerable or current_hp <= 0 or _is_dead:
		return
	current_hp = maxi(0, current_hp - amount)
	is_invulnerable = true
	_invuln_timer = invuln_after_hit
	took_damage.emit(amount)
	if AudioManager:
		AudioManager.play_sfx("player_hurt")
	FxHelper.spawn_floating_text(get_tree(), global_position, "-%d" % amount, Color(1.0, 0.32, 0.32), 20)
	_shake_camera(7.0, 0.16)
	if sprite:
		sprite.modulate = Color(1.0, 0.45, 0.45, 0.85)
		get_tree().create_timer(0.12).timeout.connect(func() -> void:
			if is_instance_valid(sprite) and is_invulnerable:
				sprite.modulate = Color(1.0, 1.0, 1.0, 0.7)
		)
	hp_changed.emit(current_hp, max_hp)

	if current_hp <= 0:
		_on_defeated()


func _shake_camera(strength: float, duration: float) -> void:
	if camera == null:
		return
	var tween := create_tween()
	tween.tween_property(camera, "offset", Vector2(randf_range(-strength, strength), randf_range(-strength, strength)), duration * 0.5)
	tween.tween_property(camera, "offset", Vector2.ZERO, duration * 0.5)


func _on_defeated() -> void:
	_is_dead = true
	died.emit()
	if GameManager:
		if GameManager.current_scenario == 1:
			_is_dead = false
			GameManager.apply_s1_respawn_penalty()
			respawn_at(GameManager.last_checkpoint_pos)
		elif GameManager.current_scenario == 2:
			var is_over: bool = GameManager.lose_life_and_check_gameover()
			if not is_over:
				_is_dead = false
				respawn_at(GameManager.last_checkpoint_pos)
			else:
				get_tree().change_scene_to_file("res://scenes/ui/game_over.tscn")
		else:
			# S3 Bos: kembalikan inventaris & status saat masuk arena, ulang Fase 1
			GameManager.restore_s3_snapshot()
			get_tree().change_scene_to_file(GameManager.SCENARIO_SCENES[3])


func respawn_at(pos: Vector2) -> void:
	global_position = pos
	current_hp = max_hp
	current_ep = max_ep
	is_invulnerable = true
	_invuln_timer = 1.2
	if sprite:
		sprite.modulate = Color(1, 1, 1, 0.75)
	hp_changed.emit(current_hp, max_hp)
	ep_changed.emit(current_ep, max_ep)
	FxHelper.spawn_ring_burst(get_tree(), global_position, Color(0.45, 1.0, 0.65), 16.0, 100.0, 0.4)


func _emit_all_stats() -> void:
	hp_changed.emit(current_hp, max_hp)
	ep_changed.emit(current_ep, max_ep)
	weapon_changed.emit(int(egrek_tier), EGREK_NAMES.get(egrek_tier, "Egrek"))
	inventory_changed.emit(count_pupuk, count_pupuk_super, count_disinfektan)
	_emit_stats()


func _emit_stats() -> void:
	var next_exp: int = LEVEL_EXP_THRESHOLDS[level] if level < LEVEL_EXP_THRESHOLDS.size() else LEVEL_EXP_THRESHOLDS[-1]
	stats_changed.emit(level, exp_total, next_exp, get_total_attack())
