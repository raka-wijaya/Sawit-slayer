SAWIT SLAYER: MISI 1 TRILIUN — ASSET PACK (GODOT ENGINE)
=========================================================

1. LOKASI EKSTRAK
   Ekstrak seluruh isi ZIP ini ke folder:
       res://assets/
   (Pastikan langsung berisi characters/, enemies/, environment/, items_weapons/, tiles/, ui/
    agar path di file .tres dan assets_manifest.json langsung cocok.)

2. SETTING WAJIB PIXEL ART DI GODOT
   Project Settings -> Rendering -> Textures -> Canvas Textures
   -> Default Texture Filter = Nearest
   (Agar semua sprite pixel art tetap tajam dan tidak blur saat diperbesar.)

3. SHORTCUT ASET SIAP PAKAI (GODOT)
   - Pemain (Agen Bara):
     * Langsung drag `res://assets/characters/bara_frames.tres` ke properti Sprite Frames
       pada node `AnimatedSprite2D` (animasi: idle, walk, attack).
     * Alternatif Sprite2D: `sprite_bara_sheet.png` (512x128 px, hframes = 4).
   - Bos (Lord Ganoderma):
     * Drag `res://assets/enemies/boss_frames.tres` ke `AnimatedSprite2D`
       (animasi: phase1, phase2).
     * Alternatif Sprite2D: `sprite_boss_sheet.png` (384x192 px, hframes = 2).
   - TileMap / TileSet:
     * Masukkan `tiles/tileset_sawit.png` (1024x128 px) sebagai TileSetAtlasSource
       dengan `texture_region_size = Vector2i(128, 128)`.
     * Urutan indeks kolom atlas (x, 0):
       0 = rumput, 1 = rumput_bunga, 2 = tanah, 3 = jalan,
       4 = tanah_busuk, 5 = arena_bos, 6 = air (collision), 7 = pagar (collision).
   - HUD Bar (TextureProgressBar):
     * Texture Under    = `ui/ui_bar_frame.png` (252x36 px)
     * Texture Progress = `ui/ui_bar_hp_fill.png` / `ui_bar_boss_fill.png` / `ui_bar_xp_fill.png` (234x18 px)
     * Texture Progress Offset = Vector2(9, 9)
   - Kontrol Mobile:
     * Gunakan `ui/ui_btn_dpad.png`, `ui/ui_btn_attack.png`, `ui/ui_btn_item.png` pada node `TouchScreenButton`.

4. CONTOH LOAD MANIFEST DI GDSCRIPT
   var txt := FileAccess.get_file_as_string("res://assets/assets_manifest.json")
   var manifest: Dictionary = JSON.parse_string(txt)
   print(manifest["engine"], " | Total PNG: ", manifest["total_png_assets"])
