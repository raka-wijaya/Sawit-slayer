extends CharacterBody2D
class_name EnemyBase
## AI reusable untuk 3 jenis kuman reguler sesuai GDD Bab 5:
## - SLIME   (40 HP, 10 DMG, 15 EXP, Rp2 Miliar)
## - JAMUR   (70 HP, 5 DMG/dtk spora area, 30 EXP, Rp5 Miliar)
## - KUMBANG (90 HP, 20 DMG seruduk, stun 1.5s bila tabrak dinding/pohon/batu, 45 EXP, Rp8 Miliar)

signal enemy_died(enemy: EnemyBase)

enum EnemyKind { SLIME, JAMUR, KUMBANG }

@export var kind: EnemyKind = EnemyKind.SLIME
@export var tile_size_px: float = 128.0
@export var spore_scene: PackedScene

@onready var sprite: Sprite2D = $Sprite2D

var enemy_type: String = "SLIME"
var max_hp: int = 40
var current_hp: int = 40
var contact_damage: int = 10
var exp_reward: int = 15
var kas_reward_miliar: float = 2.0
var move_speed: float = 110.0

var _player: Node2D = null
var _action_timer: float = 0.0
var _state: String = "idle" # idle, telegraph, charge, stun
var _charge_dir: Vector2 = Vector2.ZERO
var _stun_timer: float = 0.0
var _is_dead: bool = false
var _hop_phase: float = 0.0
var _jamur_telegraph_pending: bool = false

var _hp_bg: ColorRect = null
var _hp_fill: ColorRect = null
var _telegraph_line: Line2D = null


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4 # Layer 3: Enemy
	collision_mask = 1 | 2 | 4
	_apply_preset()
	_setup_hp_bar()
	_setup_telegraph_line()
	_player = get_tree().get_first_node_in_group("player") as Node2D


func _apply_preset() -> void:
	match kind:
		EnemyKind.SLIME:
			enemy_type = "SLIME"
			max_hp = 40
			contact_damage = 10
			exp_reward = 15
			kas_reward_miliar = 2.0
			move_speed = 115.0
			_set_texture("res://assets/enemies/sprite_slime.png")
		EnemyKind.JAMUR:
			enemy_type = "JAMUR"
			max_hp = 70
			contact_damage = 5
			exp_reward = 30
			kas_reward_miliar = 5.0
			move_speed = 0.0
			_action_timer = 2.0
			_set_texture("res://assets/enemies/sprite_jamur.png")
		EnemyKind.KUMBANG:
			enemy_type = "KUMBANG"
			max_hp = 90
			contact_damage = 20
			exp_reward = 45
			kas_reward_miliar = 8.0
			move_speed = 90.0
			_set_texture("res://assets/enemies/sprite_kumbang.png")
	current_hp = max_hp


func _setup_hp_bar() -> void:
	_hp_bg = ColorRect.new()
	_hp_bg.size = Vector2(68, 8)
	_hp_bg.position = Vector2(-34, -58)
	_hp_bg.color = Color(0.1, 0.1, 0.1, 0.85)
	_hp_bg.visible = false
	add_child(_hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.size = Vector2(64, 4)
	_hp_fill.position = Vector2(2, 2)
	_hp_fill.color = Color(0.92, 0.25, 0.25)
	_hp_bg.add_child(_hp_fill)


func _setup_telegraph_line() -> void:
	_telegraph_line = Line2D.new()
	_telegraph_line.width = 8.0
	_telegraph_line.default_color = Color(1.0, 0.35, 0.2, 0.65)
	_telegraph_line.visible = false
	_telegraph_line.z_index = -1
	add_child(_telegraph_line)


func _set_texture(res_path: String) -> void:
	if sprite and ResourceLoader.exists(res_path):
		sprite.texture = load(res_path)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		return

	if _stun_timer > 0.0:
		_stun_timer -= delta
		velocity = Vector2.ZERO
		if _telegraph_line:
			_telegraph_line.visible = false
		if sprite:
			sprite.modulate = Color(1.0, 0.9, 0.35)
		if _stun_timer <= 0.0 and sprite:
			sprite.modulate = Color.WHITE
		return

	var dist := global_position.distance_to(_player.global_position)

	match kind:
		EnemyKind.SLIME:
			_ai_slime(delta, dist)
		EnemyKind.JAMUR:
			_ai_jamur(delta, dist)
		EnemyKind.KUMBANG:
			_ai_kumbang(delta, dist)

	move_and_slide()
	_check_contact_damage()


func _ai_slime(delta: float, dist: float) -> void:
	if dist <= tile_size_px * 4.5:
		var dir := (_player.global_position - global_position).normalized()
		velocity = dir * move_speed
		_hop_phase += delta * 10.0
		if sprite:
			sprite.flip_h = dir.x < 0.0
			sprite.position.y = -absf(sin(_hop_phase)) * 8.0
	else:
		velocity = Vector2.ZERO
		if sprite:
			sprite.position.y = 0.0


func _ai_jamur(delta: float, dist: float) -> void:
	velocity = Vector2.ZERO
	if dist > tile_size_px * 6.0:
		_jamur_telegraph_pending = false
		if sprite:
			sprite.modulate = Color.WHITE
		return
	_action_timer -= delta
	if _action_timer <= 0.55 and not _jamur_telegraph_pending:
		_jamur_telegraph_pending = true
		if sprite:
			sprite.modulate = Color(0.95, 0.55, 1.0)
	if _action_timer <= 0.0:
		_action_timer = 2.5
		_jamur_telegraph_pending = false
		if sprite:
			sprite.modulate = Color.WHITE
		var dir := (_player.global_position - global_position).normalized()
		_spawn_spore(dir, 5)


func _ai_kumbang(delta: float, dist: float) -> void:
	match _state:
		"idle":
			velocity = Vector2.ZERO
			if _telegraph_line:
				_telegraph_line.visible = false
			if dist <= tile_size_px * 4.5:
				_state = "telegraph"
				_action_timer = 0.8
				_charge_dir = (_player.global_position - global_position).normalized()
				if sprite:
					sprite.modulate = Color(1.0, 0.55, 0.55)
					sprite.flip_h = _charge_dir.x < 0.0
				if _telegraph_line:
					_telegraph_line.points = PackedVector2Array([Vector2.ZERO, _charge_dir * 280.0])
					_telegraph_line.visible = true
		"telegraph":
			velocity = Vector2.ZERO
			_action_timer -= delta
			if _action_timer <= 0.0:
				_state = "charge"
				_action_timer = 0.65
				if _telegraph_line:
					_telegraph_line.visible = false
				if sprite:
					sprite.modulate = Color.WHITE
		"charge":
			velocity = _charge_dir * 420.0
			_action_timer -= delta
			if get_slide_collision_count() > 0:
				for i in get_slide_collision_count():
					var col := get_slide_collision(i)
					var collider := col.get_collider()
					if collider is TileMapLayer or collider is StaticBody2D:
						# Stun 1.5 detik jika menabrak pagar/pohon/batu
						_stun_timer = 1.5
						_state = "idle"
						velocity = Vector2.ZERO
						FxHelper.spawn_floating_text(get_tree(), global_position, "STUNNED!", Color(1.0, 0.9, 0.3), 18)
						return
			if _action_timer <= 0.0:
				_state = "idle"


func _spawn_spore(dir: Vector2, dmg: int) -> void:
	var spore: Node2D
	if spore_scene:
		spore = spore_scene.instantiate() as Node2D
	else:
		var area := Area2D.new()
		area.set_script(preload("res://scripts/projectile_spore.gd"))
		var spr := Sprite2D.new()
		if ResourceLoader.exists("res://assets/items_weapons/fx_spore.png"):
			spr.texture = load("res://assets/items_weapons/fx_spore.png")
		spr.scale = Vector2(0.55, 0.55)
		area.add_child(spr)
		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 18.0
		col.shape = shape
		area.add_child(col)
		spore = area

	spore.global_position = global_position
	if "direction" in spore:
		spore.set("direction", dir)
	if "damage" in spore:
		spore.set("damage", dmg)
	if "spawns_toxic_cloud" in spore:
		spore.set("spawns_toxic_cloud", true)
	get_tree().current_scene.add_child(spore)


func _check_contact_damage() -> void:
	if _is_dead:
		return
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider and collider.is_in_group("player") and collider.has_method("take_damage"):
			collider.take_damage(contact_damage)


func take_damage(amount: int) -> void:
	if _is_dead:
		return
	current_hp = maxi(0, current_hp - amount)
	if AudioManager:
		AudioManager.play_sfx("hit")
	FxHelper.spawn_floating_text(get_tree(), global_position, "-%d" % amount, Color(1.0, 0.95, 0.45), 18)

	if _hp_bg and _hp_fill:
		_hp_bg.visible = current_hp > 0 and current_hp < max_hp
		_hp_fill.size.x = 64.0 * (float(current_hp) / float(maxi(1, max_hp)))

	if sprite:
		sprite.modulate = Color(1.0, 0.35, 0.35)
		get_tree().create_timer(0.1).timeout.connect(func() -> void:
			if is_instance_valid(sprite) and not _is_dead and _stun_timer <= 0.0:
				sprite.modulate = Color.WHITE
		)
	if current_hp <= 0:
		_die()


func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	collision_layer = 0
	collision_mask = 0
	remove_from_group("enemies")
	if _telegraph_line:
		_telegraph_line.visible = false
	if AudioManager:
		AudioManager.play_sfx("enemy_die")
	FxHelper.spawn_sparkle_burst(get_tree(), global_position, Color(0.55, 0.95, 0.55), 8)
	FxHelper.spawn_floating_text(get_tree(), global_position + Vector2(0, -18), "+%d EXP | +Rp%.0fM" % [exp_reward, kas_reward_miliar], Color(0.55, 1.0, 0.65), 16)

	if _player and is_instance_valid(_player) and _player.has_method("gain_exp"):
		_player.gain_exp(exp_reward)
	if GameManager:
		GameManager.register_enemy_defeated(enemy_type, kas_reward_miliar)

	enemy_died.emit(self)
	queue_free()
