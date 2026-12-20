extends Control
## Cutscene Pembuka (Skippable) — Titah Darurat Sang Presiden Republik Sawitlandia

@onready var lbl_speaker: Label = $DialogBox/VBox/LblSpeaker
@onready var lbl_text: Label = $DialogBox/VBox/LblText
@onready var lbl_progress: Label = $DialogBox/VBox/BottomRow/LblProgress
@onready var portrait_presiden: TextureRect = $Stage/PortraitPresiden
@onready var portrait_bara: TextureRect = $Stage/PortraitBara

const DIALOGS: Array = [
	{
		"speaker": "NARATOR REPUBLIK SAWITLANDIA",
		"focus": "none",
		"text": "Tujuh hari menjelang Panen Raya, wabah Kuman Mutan meledak dari limbah laboratorium! Pohon sawit menguning dan ambisi Patung Emas Sawit Sang Presiden terancam batal!"
	},
	{
		"speaker": "PRESIDEN SAWITLANDIA",
		"focus": "presiden",
		"text": "Bara! Saya tidak mau tahu soal kuman atau jamur! Bulan ini kas negara HARUS tembus SATU TRILIUN dari sawit untuk patung emas saya!"
	},
	{
		"speaker": "PRESIDEN SAWITLANDIA",
		"focus": "presiden",
		"text": "Bersihkan kebun, bikin pohonnya sehat lagi, dan kalahkan Raja Super-Kuman—atau kamu saya tugaskan menghitung pelepah satu per satu sampai pensiun!"
	},
	{
		"speaker": "AGEN BARA (PENYULUH & PEMANEN ELIT)",
		"focus": "bara",
		"text": "Siap, Pak Presiden! Bermodal Egrek Bio-Steril dan surat tugas lembur tanpa batas, saya berangkat membasmi kuman di Zona Pembibitan!"
	}
]

var _index: int = 0


func _ready() -> void:
	_show_line(0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("serang") or event.is_action_pressed("interaksi") or event.is_action_pressed("ui_accept"):
		_on_btn_lanjut_pressed()
	elif event.is_action_pressed("pausa"):
		_on_btn_skip_pressed()


func _show_line(idx: int) -> void:
	_index = idx
	if _index >= DIALOGS.size():
		_start_gameplay()
		return
	var entry: Dictionary = DIALOGS[_index]
	if lbl_speaker:
		lbl_speaker.text = entry["speaker"]
	if lbl_text:
		lbl_text.text = entry["text"]
	if lbl_progress:
		lbl_progress.text = "Dialog %d / %d  •  [Spasi/Klik: Lanjut]" % [_index + 1, DIALOGS.size()]
	var focus: String = entry["focus"]
	if portrait_presiden:
		portrait_presiden.modulate = Color.WHITE if focus != "bara" else Color(0.55, 0.55, 0.55, 0.85)
	if portrait_bara:
		portrait_bara.modulate = Color.WHITE if focus != "presiden" else Color(0.55, 0.55, 0.55, 0.85)


func _on_btn_lanjut_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	_show_line(_index + 1)


func _on_btn_skip_pressed() -> void:
	if AudioManager:
		AudioManager.play_sfx("ui_click")
	_start_gameplay()


func _start_gameplay() -> void:
	if GameManager:
		GameManager.goto_scenario(1)
	else:
		get_tree().change_scene_to_file("res://scenes/maps/scenario_01.tscn")
