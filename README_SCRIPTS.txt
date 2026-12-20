SAWIT SLAYER: MISI 1 TRILIUN — STARTER SCRIPTS (GODOT 4.x GDSCRIPT)
====================================================================

1. CARA PASANG
   - Ekstrak isi ZIP aset (`Sawit_Slayer_Assets-v3.zip`) ke: res://assets/
   - Ekstrak folder `scripts/` dari ZIP ini ke:              res://scripts/
   - Aktifkan Autoload GameManager:
     Project -> Project Settings -> Globals -> Autoload
     Path: res://scripts/game_manager.gd | Node Name: GameManager

2. DAFTAR FILE SKRIP
   - scripts/game_manager.gd          : State global (Kas Negara Rp1 T, skenario 1-4, timer 60s, nyawa lembur, format Rupiah)
   - scripts/player_bara.gd           : Pergerakan 8 arah Agen Bara, serangan Egrek 3 tier, Dash i-frame, Spray Q 360°, item 1/2/3, Level 1-4
   - scripts/enemy_base.gd            : AI Kuman Slime, Jamur Ganoderma (spora), & Kumbang Tanduk (charge + stun 1.5s tabrak dinding)
   - scripts/boss_ganoderma.gd        : AI 2 Fase Lord Ganoderma (600 HP, kipas spora 3->5 arah, summon Slime, telegraph merah 1.2s)
   - scripts/projectile_spore.gd      : Proyektil spora (dipakai otomatis oleh Jamur & Bos)
   - scripts/tile_collision_setup.gd  : @tool script pembuat TileSet & collision polygon otomatis (index 6=air, 7=pagar)
   - scripts/interactables.gd         : Peti Kayu Harta, Tugu Checkpoint, Pohon Sawit (tahan E 3 detik), & Tandan Sawit Emas
   - scripts/hud_controller.gd        : Penghubung sinyal PlayerBara & GameManager ke UI Bar & Label

3. WAJIB: INPUT MAP (Project Settings -> Input Map)
   Tambahkan action persis dengan nama berikut:
   - gerak_kiri   : A / Left Arrow
   - gerak_kanan  : D / Right Arrow
   - gerak_atas   : W / Up Arrow
   - gerak_bawah  : S / Down Arrow
   - serang       : Space / Left Mouse Button
   - dash         : Shift / Right Mouse Button
   - spray        : Q
   - interaksi     : E
   - item_1       : 1 (Pupuk Anti-Kuman +45 HP)
   - item_2       : 2 (Pupuk Super +90 HP & EP 100%)
   - item_3       : 3 (Cairan Disinfektan +30% ATK 12 dtk)

4. WAJIB: PHYSICS COLLISION LAYERS (Project Settings -> Layer Names -> 2D Physics)
   - Layer 1 (bit 1)  : World / Tile (air & pagar)
   - Layer 2 (bit 2)  : Player (Agen Bara)
   - Layer 3 (bit 4)  : Enemy (Slime, Jamur, Kumbang, Bos)
   - Layer 4 (bit 8)  : AttackHitbox (Egrek & Bio-Laser)
   - Layer 5 (bit 16) : Interactable (Peti, Tugu, Sawit, Tandan Emas)

5. STRUKTUR NODE MINIMAL
   a) PlayerBara (CharacterBody2D -> scripts/player_bara.gd, Layer 2, Mask 1|4)
      ├── CollisionShape2D
      ├── AnimatedSprite2D          (auto-load res://assets/characters/bara_frames.tres)
      ├── AttackPivot (Node2D)
      │   ├── AttackHitbox (Area2D, Layer 4, Mask 4)
      │   │   └── CollisionShape2D
      │   └── FxSlash (Sprite2D)
      ├── FxSpray (Sprite2D)
      └── InteractArea (Area2D, Layer 5, Mask 16)
          └── CollisionShape2D

   b) Enemy (CharacterBody2D -> scripts/enemy_base.gd)
      ├── CollisionShape2D
      └── Sprite2D

   c) LordGanoderma (CharacterBody2D -> scripts/boss_ganoderma.gd)
      ├── CollisionShape2D
      └── AnimatedSprite2D          (auto-load res://assets/enemies/boss_frames.tres)

   d) MapTile (TileMapLayer -> scripts/tile_collision_setup.gd)
      * Centang `Rebuild Now` di Inspector untuk langsung membangun TileSet 128x128
        beserta collision polygon pada index 6 (tile_air) & index 7 (tile_pagar).

   e) SawitObject (Area2D -> scripts/interactables.gd)
      ├── CollisionShape2D
      └── Sprite2D

   f) HUD (CanvasLayer -> scripts/hud_controller.gd)
      * Sambungkan referensi PlayerBara, BossGanoderma, dan label/TextureProgressBar lewat Inspector.
