extends Area2D
class_name SetorZone
## Zona Truk Setoran Istana pada Skenario 4 (Panen Raya).
## Pemain membawa Tandan Sawit Emas ke sini untuk menambahkan Rp75 Miliar per tandan.

signal tandan_deposited(count: int, total_kas_added: float)


func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if not (body is PlayerBara):
		return
	if not GameManager:
		return
	if GameManager.carried_tandan <= 0:
		FxHelper.spawn_floating_text(get_tree(), global_position + Vector2(0, -40), "Kumpulkan Tandan Sawit Emas dulu!", Color(1.0, 0.9, 0.45), 18)
		return
	var count := GameManager.deposit_carried_tandan()
	if count > 0:
		var added := float(count) * GameManager.REWARD_TANDAN_EMAS
		if AudioManager:
			AudioManager.play_sfx("harvest_setor")
		FxHelper.spawn_ring_burst(get_tree(), global_position, Color(1.0, 0.88, 0.2), 28.0, 160.0, 0.5)
		FxHelper.spawn_sparkle_burst(get_tree(), global_position, Color(1.0, 0.92, 0.35), 14)
		FxHelper.spawn_floating_text(get_tree(), global_position + Vector2(0, -48), "SETOR %d TANDAN! +Rp%.0f Miliar!" % [count, added], Color(1.0, 0.92, 0.3), 22)
		tandan_deposited.emit(count, added)
