extends Area2D
class_name ScenarioGate
## Gerbang perpindahan skenario (misalnya Papan EAST S1 -> S2, S2 -> S3, S3 -> S4)

@export var target_scenario: int = 2
@export var gate_title: String = "EAST -> SKENARIO BERIKUTNYA"
@export var locked_message: String = "Selesaikan misi area ini dulu!"
@export var is_open: bool = false

var _triggered: bool = false
var _banner: Label = null
var _glow: ColorRect = null


func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	body_entered.connect(_on_body_entered)

	_glow = ColorRect.new()
	_glow.size = Vector2(112, 160)
	_glow.position = Vector2(-56, -80)
	_glow.color = Color(0.9, 0.25, 0.25, 0.28)
	add_child(_glow)

	_banner = Label.new()
	_banner.position = Vector2(-130, -110)
	_banner.custom_minimum_size = Vector2(260, 32)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 16)
	_banner.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.05))
	_banner.add_theme_constant_override("outline_size", 4)
	add_child(_banner)

	set_gate_open(is_open)


func set_gate_open(open_state: bool) -> void:
	is_open = open_state
	if _glow:
		_glow.color = Color(0.3, 0.95, 0.45, 0.38) if is_open else Color(0.85, 0.25, 0.25, 0.25)
	if _banner:
		_banner.text = gate_title if is_open else "GERBANG TERKUNCI"
		_banner.add_theme_color_override("font_color", Color(0.55, 1.0, 0.6) if is_open else Color(1.0, 0.55, 0.45))


func _on_body_entered(body: Node) -> void:
	if _triggered or not (body is PlayerBara):
		return
	if not is_open:
		FxHelper.spawn_floating_text(get_tree(), global_position, locked_message, Color(1.0, 0.55, 0.45), 18)
		if AudioManager:
			AudioManager.play_sfx("error")
		return
	_triggered = true
	if AudioManager:
		AudioManager.play_sfx("mission_complete")
	if GameManager:
		GameManager.save_player_state(body)
		GameManager.goto_scenario(target_scenario)
