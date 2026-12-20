extends Area2D
class_name ToxicSporeCloud
## Awan spora beracun dari Jamur Ganoderma (5 DMG per detik selama 2 detik)

@export var damage_per_tick: int = 5
@export var tick_interval: float = 1.0
@export var duration: float = 2.0

var _tick_timer: float = 0.25


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player
	z_index = 2

	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(18):
		var a := (float(i) / 18.0) * TAU
		pts.append(Vector2(cos(a), sin(a)) * 44.0)
	ring.polygon = pts
	ring.color = Color(0.62, 0.24, 0.78, 0.45)
	add_child(ring)

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 44.0
	col.shape = shape
	add_child(col)

	var tween := create_tween()
	tween.tween_property(ring, "color:a", 0.0, duration)
	tween.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = tick_interval
		for body in get_overlapping_bodies():
			if body.is_in_group("player") and body.has_method("take_damage"):
				body.take_damage(damage_per_tick)
