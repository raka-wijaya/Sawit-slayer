extends Area2D
class_name ProjectileSpore
## Proyektil bola spora untuk Jamur Ganoderma & Lord Ganoderma

@export var damage: int = 12
@export var speed: float = 260.0
@export var lifetime: float = 3.5
@export var spawns_toxic_cloud: bool = false

var direction: Vector2 = Vector2.DOWN
var _consumed: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 2 # Layer 1 (World/Tile) & Layer 2 (Player)
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(_on_timeout)


func _physics_process(delta: float) -> void:
	global_position += direction.normalized() * speed * delta


func _on_body_entered(body: Node) -> void:
	if _consumed:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		_consumed = true
		body.take_damage(damage)
		_maybe_spawn_cloud()
		queue_free()
	elif body is TileMapLayer or body is StaticBody2D:
		_consumed = true
		_maybe_spawn_cloud()
		queue_free()


func _on_timeout() -> void:
	if _consumed or not is_inside_tree():
		return
	_consumed = true
	_maybe_spawn_cloud()
	queue_free()


func _maybe_spawn_cloud() -> void:
	if not spawns_toxic_cloud or get_tree() == null or get_tree().current_scene == null:
		return
	var cloud := Area2D.new()
	cloud.set_script(preload("res://scripts/toxic_cloud.gd"))
	cloud.global_position = global_position
	get_tree().current_scene.call_deferred("add_child", cloud)
