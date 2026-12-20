extends RefCounted
class_name FxHelper
## Utilitas efek visual ringan untuk Sawit Slayer:
## - Floating damage / heal / EXP / kas text
## - Expanding pixel ring burst (level up, sawit clean, boss phase/death)
## - Sparkle particle burst


static func spawn_floating_text(tree: SceneTree, world_pos: Vector2, text: String, color: Color = Color.WHITE, font_size: int = 20) -> void:
	if tree == null or tree.current_scene == null:
		return
	var holder := Node2D.new()
	holder.global_position = world_pos + Vector2(randf_range(-14.0, 14.0), -28.0)
	holder.z_index = 50

	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-110, -16)
	lbl.custom_minimum_size = Vector2(220, 32)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.06, 0.95))
	lbl.add_theme_constant_override("outline_size", 5)
	holder.add_child(lbl)

	tree.current_scene.add_child(holder)

	var tween := holder.create_tween()
	tween.set_parallel(true)
	tween.tween_property(holder, "global_position:y", holder.global_position.y - 44.0, 0.85).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.85).set_delay(0.25)
	tween.chain().tween_callback(holder.queue_free)


static func spawn_ring_burst(tree: SceneTree, world_pos: Vector2, color: Color, start_radius: float = 16.0, end_radius: float = 140.0, duration: float = 0.45) -> void:
	if tree == null or tree.current_scene == null:
		return
	var ring := Line2D.new()
	ring.global_position = world_pos
	ring.z_index = 40
	ring.width = 6.0
	ring.default_color = color
	ring.closed = true
	var pts := PackedVector2Array()
	for i in range(24):
		var a := (float(i) / 24.0) * TAU
		pts.append(Vector2(cos(a), sin(a)) * start_radius)
	ring.points = pts
	tree.current_scene.add_child(ring)

	var scale_target := end_radius / maxf(1.0, start_radius)
	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(scale_target, scale_target), duration).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(ring.queue_free)


static func spawn_sparkle_burst(tree: SceneTree, world_pos: Vector2, color: Color, count: int = 8) -> void:
	if tree == null or tree.current_scene == null:
		return
	for i in range(count):
		var rect := ColorRect.new()
		rect.size = Vector2(10, 10)
		rect.color = color
		rect.global_position = world_pos - Vector2(5, 5)
		rect.z_index = 45
		tree.current_scene.add_child(rect)

		var angle := (float(i) / float(count)) * TAU + randf_range(-0.25, 0.25)
		var dist := randf_range(38.0, 85.0)
		var target := rect.global_position + Vector2(cos(angle), sin(angle)) * dist

		var tween := rect.create_tween()
		tween.set_parallel(true)
		tween.tween_property(rect, "global_position", target, 0.42).set_ease(Tween.EASE_OUT)
		tween.tween_property(rect, "modulate:a", 0.0, 0.42)
		tween.chain().tween_callback(rect.queue_free)
