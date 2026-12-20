extends CharacterBody2D
class_name BossGanoderma
## Bos Skenario 3: Lord Ganoderma (600 HP, 2 Fase sesuai GDD Bab 5.2)
## - Fase 1 (100%-51%): 3 bola spora kipas tiap 3 dtk + panggil 2 Slime tiap 14 dtk
## - Fase 2 (50%-0%): Speed +35%, 5 bola spora, Ledakan Lendir Merah (1.2s telegraph, 30 DMG) + 2.0s punish window

signal boss_hp_changed(current_hp: int, max_hp: int, phase: int)
signal boss_defeated

@export var max_hp: int = 600
@export var base_speed: float = 95.0
@export var slime_scene: PackedScene

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_point: Node2D = get_node_or_null("AttackPoint")

var enemy_type: String = "BOSS"
var current_hp: int = 600
var phase: int = 1
var is_active: bool = false

var _player: Node2D = null
var _spore_timer: float = 2.6
var _spore_telegraph_pending: bool = false
var _summon_timer: float = 14.0
var _hazard_timer: float = 6.5
var _exhaust_timer: float = 0.0
var _is_dead: bool = false


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	collision_layer = 4 # Layer 3: Enemy
	collision_mask = 1 | 2
	current_hp = max_hp
	if slime_scene == null and ResourceLoader.exists("res://scenes/enemies/enemy_slime.tscn"):
		slime_scene = load("res://scenes/enemies/enemy_slime.tscn")
	if sprite and sprite.sprite_frames == null:
		var frames := load("res://assets/enemies/boss_frames.tres")
		if frames:
			sprite.sprite_frames = frames
	if sprite:
		sprite.play(&"phase1")
	_player = get_tree().get_first_node_in_group("player") as Node2D
	boss_hp_changed.emit(current_hp, max_hp, phase)


func activate_boss() -> void:
	if _is_dead:
		return
	is_active = true
	if AudioManager:
		AudioManager.play_sfx("boss_appear")
	FxHelper.spawn_floating_text(get_tree(), global_position + Vector2(0, -64), "LORD GANODERMA MUNCUL!", Color(0.9, 0.35, 1.0), 22)
	boss_hp_changed.emit(current_hp, max_hp, phase)


func _physics_process(delta: float) -> void:
	if not is_active or _is_dead:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		return

	# Punish window 2 detik setelah Ledakan Lendir Merah
	if _exhaust_timer > 0.0:
		_exhaust_timer -= delta
		velocity = Vector2.ZERO
		if sprite:
			sprite.modulate = Color(1.0, 0.9, 0.55)
		if _exhaust_timer <= 0.0 and sprite:
			sprite.modulate = Color.WHITE
		return

	var spd: float = base_speed * (1.35 if phase == 2 else 1.0)
	var dir := (_player.global_position - global_position).normalized()
	velocity = dir * spd
	move_and_slide()

	_spore_timer -= delta
	if _spore_timer <= 0.6 and not _spore_telegraph_pending:
		_spore_telegraph_pending = true
		if sprite:
			sprite.modulate = Color(0.92, 0.45, 1.0)
		FxHelper.spawn_ring_burst(get_tree(), global_position, Color(0.75, 0.25, 0.95, 0.8), 24.0, 88.0, 0.5)

	if _spore_timer <= 0.0:
		_spore_timer = 3.0
		_spore_telegraph_pending = false
		if sprite:
			sprite.modulate = Color.WHITE
		_fire_spore_fan(3 if phase == 1 else 5)

	if phase == 1:
		_summon_timer -= delta
		if _summon_timer <= 0.0:
			_summon_timer = 14.0
			_summon_slimes(2)
	else:
		_hazard_timer -= delta
		if _hazard_timer <= 0.0:
			_hazard_timer = 7.0
			_trigger_red_slime_explosion()


func _fire_spore_fan(count: int) -> void:
	var origin: Vector2 = attack_point.global_position if attack_point else global_position
	var base_dir := (_player.global_position - origin).normalized()
	var spread_deg: float = 18.0
	var start_angle := -spread_deg * float(count - 1) * 0.5

	for i in range(count):
		var angle_rad := deg_to_rad(start_angle + float(i) * spread_deg)
		var dir := base_dir.rotated(angle_rad)

		var area := Area2D.new()
		area.set_script(preload("res://scripts/projectile_spore.gd"))
		area.set("direction", dir)
		area.set("damage", 25 if phase == 1 else 28)
		area.set("speed", 250.0 if phase == 1 else 300.0)
		area.global_position = origin

		var spr := Sprite2D.new()
		if ResourceLoader.exists("res://assets/items_weapons/fx_spore.png"):
			spr.texture = load("res://assets/items_weapons/fx_spore.png")
		spr.scale = Vector2(0.7, 0.7)
		area.add_child(spr)

		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 22.0
		col.shape = shape
		area.add_child(col)
		get_tree().current_scene.add_child(area)


func _summon_slimes(amount: int) -> void:
	if slime_scene == null:
		return
	var existing := get_tree().get_nodes_in_group("enemies").size()
	if existing >= 5:
		return # Batasi agar arena tidak penuh
	FxHelper.spawn_floating_text(get_tree(), global_position + Vector2(0, -48), "Panggil Kuman Slime!", Color(0.45, 0.85, 1.0), 18)
	for i in range(amount):
		var slime := slime_scene.instantiate() as Node2D
		var offset := Vector2(randf_range(-160.0, 160.0), randf_range(80.0, 160.0))
		slime.global_position = global_position + offset
		get_tree().current_scene.add_child(slime)


func _trigger_red_slime_explosion() -> void:
	FxHelper.spawn_floating_text(get_tree(), global_position + Vector2(0, -56), "AWAS LEDAKAN LENDIR!", Color(1.0, 0.3, 0.3), 20)
	for i in range(3):
		var target_pos: Vector2 = _player.global_position + Vector2(randf_range(-130.0, 130.0), randf_range(-130.0, 130.0))
		_spawn_hazard_circle(target_pos, 84.0, 1.2, 30)
	# Bos kelelahan selama 2 detik tepat setelah ledakan selesai
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(self) and not _is_dead:
			_exhaust_timer = 2.0
			FxHelper.spawn_floating_text(get_tree(), global_position + Vector2(0, -44), "BOS KELELAHAN! SERANG!", Color(1.0, 0.92, 0.35), 18)
	)


func _spawn_hazard_circle(pos: Vector2, radius: float, delay: float, dmg: int) -> void:
	var marker := Node2D.new()
	marker.global_position = pos
	marker.z_index = 5

	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in range(24):
		var a := (float(k) / 24.0) * TAU
		pts.append(Vector2(cos(a), sin(a)) * radius)
	ring.polygon = pts
	ring.color = Color(0.92, 0.20, 0.20, 0.35)
	marker.add_child(ring)

	var outline := Line2D.new()
	outline.closed = true
	outline.width = 4.0
	outline.default_color = Color(1.0, 0.25, 0.25, 0.9)
	outline.points = pts
	marker.add_child(outline)

	get_tree().current_scene.add_child(marker)

	var tween := marker.create_tween()
	tween.tween_property(ring, "color", Color(0.95, 0.12, 0.12, 0.85), delay)
	tween.tween_callback(func() -> void:
		if not _is_dead and is_instance_valid(_player) and _player.global_position.distance_to(pos) <= radius:
			if _player.has_method("take_damage"):
				_player.take_damage(dmg)
		if is_instance_valid(get_tree()):
			FxHelper.spawn_ring_burst(get_tree(), pos, Color(1.0, 0.35, 0.2), 20.0, radius * 1.2, 0.25)
		marker.queue_free()
	)


func take_damage(amount: int) -> void:
	if _is_dead:
		return
	current_hp = maxi(0, current_hp - amount)
	if AudioManager:
		AudioManager.play_sfx("hit")
	FxHelper.spawn_floating_text(get_tree(), global_position + Vector2(0, -32), "-%d" % amount, Color(1.0, 0.95, 0.45), 20)

	if sprite:
		sprite.modulate = Color(1.0, 0.4, 0.4)
		get_tree().create_timer(0.1).timeout.connect(func() -> void:
			if is_instance_valid(sprite) and not _is_dead and _exhaust_timer <= 0.0:
				sprite.modulate = Color.WHITE
		)

	# Transisi Fase 2 saat HP <= 50% (300 HP)
	if phase == 1 and current_hp > 0 and current_hp <= int(max_hp * 0.5):
		phase = 2
		if sprite:
			sprite.play(&"phase2")
		_hazard_timer = 1.5
		if AudioManager:
			AudioManager.play_sfx("boss_phase2")
		FxHelper.spawn_ring_burst(get_tree(), global_position, Color(0.95, 0.2, 0.5), 32.0, 220.0, 0.55)
		FxHelper.spawn_floating_text(get_tree(), global_position + Vector2(0, -72), "FASE 2: MURKA SUPER-KUMAN!", Color(1.0, 0.35, 0.65), 22)

	boss_hp_changed.emit(current_hp, max_hp, phase)

	if current_hp <= 0:
		_on_defeated()


func _on_defeated() -> void:
	if _is_dead:
		return
	_is_dead = true
	is_active = false
	collision_layer = 0
	collision_mask = 0
	remove_from_group("enemies")

	# Bersihkan slime panggilan yang tersisa di arena
	for node in get_tree().get_nodes_in_group("enemies"):
		if node != self and is_instance_valid(node):
			node.queue_free()

	if AudioManager:
		AudioManager.play_sfx("boss_defeat")

	if _player and is_instance_valid(_player) and _player.has_method("gain_exp"):
		_player.gain_exp(200)
	if GameManager:
		GameManager.add_kas(GameManager.REWARD_BOSS_GANODERMA)
		GameManager.total_enemies_killed += 1

	FxHelper.spawn_ring_burst(get_tree(), global_position, Color(0.35, 1.0, 0.65), 30.0, 420.0, 0.9)
	FxHelper.spawn_sparkle_burst(get_tree(), global_position, Color(1.0, 0.9, 0.3), 16)
	FxHelper.spawn_floating_text(get_tree(), global_position + Vector2(0, -40), "+200 EXP | +Rp130 Miliar!", Color(1.0, 0.92, 0.3), 24)

	boss_defeated.emit()

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.4, 1.4), 0.7)
	tween.tween_property(self, "modulate:a", 0.0, 0.7)
	tween.chain().tween_callback(queue_free)
