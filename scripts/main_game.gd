extends Node
## Wrapper scene main_game.tscn agar bisa langsung dijalankan menuju Skenario 1.


func _ready() -> void:
	if GameManager:
		GameManager.reset_run()
		GameManager.call_deferred("goto_scenario", 1)
	else:
		get_tree().call_deferred("change_scene_to_file", "res://scenes/maps/scenario_01.tscn")
