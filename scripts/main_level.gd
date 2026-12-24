extends Node2D

const PlayerScene = preload("res://scenes/player.tscn")
const ToyScene = preload("res://scenes/squeaky_toy.tscn")
const CamScene = preload("res://scenes/security_cam.tscn")
const FridgeScene = preload("res://scenes/fridge.tscn")
const VacuumScene = preload("res://scenes/robot_vacuum.tscn")
const OwnerScene = preload("res://scenes/sleepy_owner.tscn")
const BedScene = preload("res://scenes/bed_zone.tscn")
const CreakScene = preload("res://scenes/creaky_floor.tscn")
const MobileControlsScript = preload("res://scripts/mobile_controls.gd")
const UiFlowScript = preload("res://scripts/ui_flow.gd")

var room_size := Vector2(1280, 720)
var noise_level: float = 0.0
var max_noise: float = 100.0
var total_noise_events: int = 0
var elapsed_time: float = 0.0

var phase: int = 1
var game_started: bool = false
var game_over: bool = false

var player: CharacterBody2D
var bed_zone: Area2D
var fridge: Area2D
var mobile_controls: CanvasLayer
var ui_flow: CanvasLayer
var hud_layer: CanvasLayer

var noise_bar: ProgressBar
var raid_panel: Panel
var raid_bar: ProgressBar
var timer_label: Label

var result_layer: CanvasLayer
var result_title: Label
var result_desc: Label
var result_btn: Button

func _ready() -> void:
    SoundManager.set_panic_mode(false)
    _setup_lighting()
    _setup_walls_and_furniture()
    _spawn_entities()
    _setup_hud()
    _setup_result_popup()

    mobile_controls = MobileControlsScript.new()
    add_child(mobile_controls)

    ui_flow = UiFlowScript.new()
    ui_flow.connect("mission_ready", _on_mission_ready)
    add_child(ui_flow)

    get_tree().paused = true

func _make_style(bg: Color, border: Color, radius: int = 18, bw: int = 3) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = bg
    sb.border_color = border
    sb.border_width_left = bw
    sb.border_width_top = bw
    sb.border_width_right = bw
    sb.border_width_bottom = bw
    sb.corner_radius_top_left = radius
    sb.corner_radius_top_right = radius
    sb.corner_radius_bottom_left = radius
    sb.corner_radius_bottom_right = radius
    return sb

func _draw() -> void:
    if GameState.current_level == 1:
        _draw_level_1_floor()
    else:
        _draw_level_2_floor()

func _draw_level_1_floor() -> void:
    # Lantai kayu madu ruang tamu (kiri-tengah)
    draw_rect(Rect2(Vector2.ZERO, room_size), Color("#9C7654"), true)
    for y in range(0, int(room_size.y), 48):
        draw_line(Vector2(0, y), Vector2(room_size.x, y), Color("#856244"), 2.0)

    # Karpet ruang tamu merah marun pastel
    draw_rect(Rect2(Vector2(65, 225), Vector2(275, 255)), Color("#C46D6D"), true)
    draw_rect(Rect2(Vector2(79, 239), Vector2(247, 227)), Color("#F2C6B6"), false, 4.0)
    for ry in range(235, 475, 18):
        draw_line(Vector2(57, ry), Vector2(65, ry), Color("#FFF0D9"), 3.0)
        draw_line(Vector2(340, ry), Vector2(348, ry), Color("#FFF0D9"), 3.0)

    # Ubin dapur papan catur biru-mint di sisi kanan
    for x in range(860, 1280, 60):
        for y in range(0, 720, 60):
            var is_light := (((x / 60) + (y / 60)) % 2) == 0
            var tile_col := Color("#C5D6DC") if is_light else Color("#A6BCC5")
            draw_rect(Rect2(Vector2(x, y), Vector2(60, 60)), tile_col, true)

    # Dekorasi bantal sofa & cangkir di meja kopi
    draw_circle(Vector2(125, 115), 15.0, Color("#FFE066"))
    draw_circle(Vector2(245, 115), 15.0, Color("#FF9EBB"))
    draw_circle(Vector2(400, 355), 11.0, Color("#FFF8EE"))
    draw_circle(Vector2(400, 355), 7.0, Color("#7F4F24"))

func _draw_level_2_floor() -> void:
    # Level 2: Lantai kayu oak cerah di tengah & kamar tidur kanan
    draw_rect(Rect2(Vector2.ZERO, room_size), Color("#B89878"), true)
    for x in range(0, int(room_size.x), 56):
        draw_line(Vector2(x, 0), Vector2(x, room_size.y), Color("#A38364"), 2.0)

    # Ubin dapur krem-terakota di sisi KIRI (dibalik dari Level 1!)
    for x in range(0, 420, 60):
        for y in range(0, 720, 60):
            var is_light := (((x / 60) + (y / 60)) % 2) == 0
            var tile_col := Color("#F2DEC9") if is_light else Color("#DEBA9D")
            draw_rect(Rect2(Vector2(x, y), Vector2(60, 60)), tile_col, true)

    # Karpet kamar tidur pastel mint di sisi KANAN atas
    draw_rect(Rect2(Vector2(885, 65), Vector2(345, 255)), Color("#6BA39E"), true)
    draw_rect(Rect2(Vector2(900, 80), Vector2(315, 225)), Color("#C8EAE6"), false, 4.0)

    # Dekorasi mangkuk buah di meja pulau tengah & lampu meja kamar
    draw_circle(Vector2(610, 255), 14.0, Color("#FFF4E6"))
    draw_circle(Vector2(605, 252), 5.0, Color("#FF6B6B"))
    draw_circle(Vector2(615, 258), 5.0, Color("#8CE99A"))
    draw_circle(Vector2(675, 275), 10.0, Color("#FFE066"))

func _setup_lighting() -> void:
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_CANVAS
    env.glow_enabled = true
    env.glow_intensity = 0.55
    env.glow_bloom = 0.2
    env_node.environment = env
    add_child(env_node)

    var modulate := CanvasModulate.new()
    modulate.color = Color("#646E9C") if GameState.current_level == 1 else Color("#6D6594")
    add_child(modulate)

    var moon := PointLight2D.new()
    moon.position = Vector2(180, 170) if GameState.current_level == 1 else Vector2(1060, 160)
    moon.color = Color("#B5D0FF") if GameState.current_level == 1 else Color("#D0BFFF")
    moon.energy = 0.95
    moon.texture = _create_radial_light(512)
    moon.texture_scale = 2.4
    moon.shadow_enabled = true
    add_child(moon)

    var hallway_lamp := PointLight2D.new()
    hallway_lamp.position = Vector2(640, 360)
    hallway_lamp.color = Color("#FFD6A5")
    hallway_lamp.energy = 0.65
    hallway_lamp.texture = _create_radial_light(512)
    hallway_lamp.texture_scale = 2.1
    add_child(hallway_lamp)

func _create_radial_light(size: int) -> GradientTexture2D:
    var tex := GradientTexture2D.new()
    tex.width = size
    tex.height = size
    tex.fill = GradientTexture2D.FILL_RADIAL
    tex.fill_from = Vector2(0.5, 0.5)
    tex.fill_to = Vector2(0.5, 0.0)
    var grad := Gradient.new()
    grad.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
    tex.gradient = grad
    return tex

func _setup_walls_and_furniture() -> void:
    var wall_col := Color("#4A3F55")
    _add_obstacle(Vector2(640, 16), Vector2(1280, 32), wall_col)
    _add_obstacle(Vector2(640, 704), Vector2(1280, 32), wall_col)
    _add_obstacle(Vector2(16, 360), Vector2(32, 720), wall_col)
    _add_obstacle(Vector2(1264, 360), Vector2(32, 720), wall_col)

    if GameState.current_level == 1:
        # Denah Level 1: Ruang Tamu kiri -> Penyekat vertikal -> Dapur kanan
        _add_obstacle(Vector2(185, 115), Vector2(190, 66), Color("#6BA39E")) # Sofa
        _add_obstacle(Vector2(400, 380), Vector2(110, 150), Color("#7A5138")) # Meja kopi
        _add_obstacle(Vector2(640, 170), Vector2(36, 260), wall_col) # Penyekat atas
        _add_obstacle(Vector2(640, 560), Vector2(36, 240), wall_col) # Penyekat bawah
        _add_obstacle(Vector2(930, 470), Vector2(150, 95), Color("#8A5D43")) # Meja makan
    else:
        # Denah Level 2: Dapur Kiri -> Meja Pulau Tengah -> Kamar Tidur Kanan
        _add_obstacle(Vector2(185, 355), Vector2(306, 44), Color("#7C5A48")) # Meja konter dapur
        _add_obstacle(Vector2(640, 265), Vector2(170, 130), Color("#A67C52")) # Meja pulau tengah
        _add_obstacle(Vector2(640, 565), Vector2(42, 230), Color("#59443A")) # Rak buku penyekat
        _add_obstacle(Vector2(970, 415), Vector2(160, 86), Color("#6C5B7B")) # Meja rias / lemari kamar

func _add_obstacle(pos: Vector2, size: Vector2, color: Color) -> void:
    var body := StaticBody2D.new()
    body.position = pos
    var half := size * 0.5
    var pts := PackedVector2Array([
        Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
        Vector2(half.x, half.y), Vector2(-half.x, half.y)
    ])
    var poly := Polygon2D.new()
    poly.polygon = pts
    poly.color = color
    body.add_child(poly)

    var col := CollisionShape2D.new()
    var rect := RectangleShape2D.new()
    rect.size = size
    col.shape = rect
    body.add_child(col)

    var occ := LightOccluder2D.new()
    var occ_poly := OccluderPolygon2D.new()
    occ_poly.polygon = pts
    occ.occluder = occ_poly
    body.add_child(occ)
    add_child(body)

func _spawn_entities() -> void:
    if GameState.current_level == 1:
        _spawn_level_1()
    else:
        _spawn_level_2()

func _spawn_level_1() -> void:
    # Kasur di tengah-kiri (bersih tidak tertutup joystick kiri bawah!)
    bed_zone = BedScene.instantiate()
    bed_zone.position = Vector2(130, 345)
    bed_zone.safely_asleep.connect(_on_victory)
    add_child(bed_zone)

    var vacuum := VacuumScene.instantiate()
    vacuum.call("set_waypoints", [
        Vector2(290, 550), Vector2(520, 550), Vector2(520, 370),
        Vector2(760, 370), Vector2(760, 220), Vector2(1040, 220)
    ] as Array[Vector2])
    add_child(vacuum)

    player = PlayerScene.instantiate()
    player.position = Vector2(235, 345)
    add_child(player)

    for pos in [Vector2(495, 225), Vector2(540, 495), Vector2(790, 355), Vector2(1015, 285)]:
        var toy := ToyScene.instantiate()
        toy.position = pos
        toy.noise_made.connect(_on_noise_made)
        add_child(toy)

    var cam1 := CamScene.instantiate()
    cam1.position = Vector2(605, 50)
    cam1.rotation_degrees = 125.0
    cam1.sweep_speed = 1.15
    cam1.player_spotted.connect(_on_caught)
    add_child(cam1)

    var cam2 := CamScene.instantiate()
    cam2.position = Vector2(1230, 560)
    cam2.rotation_degrees = 200.0
    cam2.sweep_speed = 1.35
    cam2.player_spotted.connect(_on_caught)
    add_child(cam2)

    fridge = FridgeScene.instantiate()
    fridge.position = Vector2(1195, 130)
    fridge.set("face_right", false)
    fridge.salmon_stolen.connect(_on_salmon_stolen)
    fridge.raid_progress_changed.connect(_on_raid_progress)
    add_child(fridge)

func _spawn_level_2() -> void:
    # Kasur di KANAN ATAS (bersih dari tombol aksi kanan bawah!)
    bed_zone = BedScene.instantiate()
    bed_zone.position = Vector2(1140, 145)
    bed_zone.safely_asleep.connect(_on_victory)
    add_child(bed_zone)

    # 3 Zona Papan Kayu Berderit di jalur pintas (bisa dilewati diam-diam pakai Robot Vakum!)
    for c_pos in [Vector2(455, 215), Vector2(640, 390), Vector2(810, 560)]:
        var creak := CreakScene.instantiate()
        creak.position = c_pos
        creak.noise_made.connect(_on_noise_made)
        add_child(creak)

    # Robot Vakum mengitari Dapur Pulau sampai depan Kulkas kiri atas
    var vacuum := VacuumScene.instantiate()
    vacuum.set("move_speed", 155.0)
    vacuum.call("set_waypoints", [
        Vector2(940, 260), Vector2(820, 260), Vector2(820, 125),
        Vector2(455, 125), Vector2(455, 245), Vector2(240, 245)
    ] as Array[Vector2])
    add_child(vacuum)

    player = PlayerScene.instantiate()
    player.position = Vector2(1015, 155)
    add_child(player)

    for pos in [Vector2(285, 165), Vector2(560, 115), Vector2(315, 535), Vector2(895, 555)]:
        var toy := ToyScene.instantiate()
        toy.position = pos
        toy.noise_made.connect(_on_noise_made)
        add_child(toy)

    # 3 CCTV dengan sudut pandang baru
    var cam1 := CamScene.instantiate()
    cam1.position = Vector2(390, 48)
    cam1.rotation_degrees = 95.0
    cam1.sweep_angle = 44.0
    cam1.sweep_speed = 1.35
    cam1.player_spotted.connect(_on_caught)
    add_child(cam1)

    var cam2 := CamScene.instantiate()
    cam2.position = Vector2(640, 336)
    cam2.rotation_degrees = 90.0
    cam2.sweep_angle = 50.0
    cam2.sweep_speed = 1.45
    cam2.player_spotted.connect(_on_caught)
    add_child(cam2)

    var cam3 := CamScene.instantiate()
    cam3.position = Vector2(1232, 415)
    cam3.rotation_degrees = 205.0
    cam3.sweep_angle = 38.0
    cam3.sweep_speed = 1.4
    cam3.player_spotted.connect(_on_caught)
    add_child(cam3)

    # Kulkas di KIRI ATAS menghadap ke kanan!
    fridge = FridgeScene.instantiate()
    fridge.position = Vector2(82, 155)
    fridge.set("face_right", true)
    fridge.salmon_stolen.connect(_on_salmon_stolen)
    fridge.raid_progress_changed.connect(_on_raid_progress)
    add_child(fridge)

func _setup_hud() -> void:
    hud_layer = CanvasLayer.new()
    hud_layer.visible = false
    add_child(hud_layer)

    var pill := Panel.new()
    pill.position = Vector2(18, 16)
    pill.size = Vector2(360, 48)
    pill.add_theme_stylebox_override("panel", _make_style(Color(0.16, 0.14, 0.28, 0.85), Color("#FF9F4A"), 22, 2))
    hud_layer.add_child(pill)

    var lvl_lbl := Label.new()
    lvl_lbl.text = "LV %d" % GameState.current_level
    lvl_lbl.position = Vector2(16, 10)
    lvl_lbl.add_theme_font_size_override("font_size", 18)
    lvl_lbl.add_theme_color_override("font_color", Color("#FFE891"))
    pill.add_child(lvl_lbl)

    noise_bar = ProgressBar.new()
    noise_bar.position = Vector2(78, 14)
    noise_bar.size = Vector2(155, 20)
    noise_bar.show_percentage = false
    noise_bar.add_theme_stylebox_override("background", _make_style(Color("#2D284A"), Color("#564E7A"), 10, 1))
    noise_bar.add_theme_stylebox_override("fill", _make_style(Color("#FF6B8B"), Color("#FFB3C6"), 10, 0))
    pill.add_child(noise_bar)

    timer_label = Label.new()
    timer_label.position = Vector2(250, 11)
    timer_label.text = "00.0s"
    timer_label.add_theme_font_size_override("font_size", 18)
    timer_label.add_theme_color_override("font_color", Color("#FFF8EE"))
    pill.add_child(timer_label)

    raid_panel = Panel.new()
    raid_panel.position = Vector2(490, 625)
    raid_panel.size = Vector2(300, 44)
    raid_panel.visible = false
    raid_panel.add_theme_stylebox_override("panel", _make_style(Color(0.16, 0.14, 0.28, 0.88), Color("#FFE66D"), 20, 2))
    hud_layer.add_child(raid_panel)

    var raid_lbl := Label.new()
    raid_lbl.text = "KULKAS"
    raid_lbl.position = Vector2(16, 10)
    raid_lbl.add_theme_font_size_override("font_size", 15)
    raid_lbl.add_theme_color_override("font_color", Color("#FFE66D"))
    raid_panel.add_child(raid_lbl)

    raid_bar = ProgressBar.new()
    raid_bar.position = Vector2(92, 12)
    raid_bar.size = Vector2(190, 20)
    raid_bar.show_percentage = false
    raid_bar.add_theme_stylebox_override("background", _make_style(Color("#2D284A"), Color("#564E7A"), 10, 1))
    raid_bar.add_theme_stylebox_override("fill", _make_style(Color("#FFE66D"), Color("#FFF8DC"), 10, 0))
    raid_panel.add_child(raid_bar)

func _setup_result_popup() -> void:
    result_layer = CanvasLayer.new()
    result_layer.layer = 20
    result_layer.visible = false
    add_child(result_layer)

    var dim := ColorRect.new()
    dim.size = room_size
    dim.color = Color(0.08, 0.07, 0.16, 0.65)
    result_layer.add_child(dim)

    var card := Panel.new()
    card.position = Vector2(365, 200)
    card.size = Vector2(550, 300)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#FF9F4A"), 30, 5))
    result_layer.add_child(card)

    result_title = Label.new()
    result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_title.position = Vector2(25, 32)
    result_title.size = Vector2(500, 54)
    result_title.add_theme_font_size_override("font_size", 36)
    card.add_child(result_title)

    result_desc = Label.new()
    result_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
    result_desc.position = Vector2(40, 102)
    result_desc.size = Vector2(470, 80)
    result_desc.add_theme_font_size_override("font_size", 20)
    result_desc.add_theme_color_override("font_color", Color("#3D2418"))
    card.add_child(result_desc)

    result_btn = Button.new()
    result_btn.position = Vector2(145, 200)
    result_btn.size = Vector2(260, 66)
    result_btn.add_theme_stylebox_override("normal", _make_style(Color("#FF9F4A"), Color("#D97224"), 24, 3))
    result_btn.add_theme_stylebox_override("hover", _make_style(Color("#FFB36B"), Color("#D97224"), 24, 3))
    result_btn.add_theme_color_override("font_color", Color("#3D2418"))
    result_btn.add_theme_font_size_override("font_size", 22)
    result_btn.pressed.connect(_on_result_button_pressed)
    card.add_child(result_btn)

func _on_mission_ready() -> void:
    game_started = true
    hud_layer.visible = true
    mobile_controls.call("set_active", true)
    get_tree().paused = false

func _on_raid_progress(v: float) -> void:
    raid_bar.value = v
    raid_panel.visible = (v > 0.5 and phase == 1 and not game_over)

func _update_context_action_button() -> void:
    var near_bed: bool = bed_zone.call("is_player_ready")
    var near_fridge: bool = fridge.call("is_player_ready")
    var riding_vac: bool = player.call("is_riding_vacuum")
    var near_vac: bool = player.call("has_nearby_vacuum")

    # Cegah tombol BUKA / TIDUR tidak sengaja menaikkan robot vakum
    player.call("set_block_vacuum_mount", near_bed or near_fridge)

    if near_bed:
        mobile_controls.call("set_action_prompt", "TIDUR", "sleep")
    elif near_fridge:
        mobile_controls.call("set_action_prompt", "BUKA", "fridge")
    elif riding_vac:
        mobile_controls.call("set_action_prompt", "TURUN", "vacuum")
    elif near_vac:
        mobile_controls.call("set_action_prompt", "NAIK", "vacuum")
    else:
        mobile_controls.call("set_action_prompt", "AKSI", "idle")

func _process(delta: float) -> void:
    if not game_started or game_over:
        return

    elapsed_time += delta
    timer_label.text = "%.1fs" % elapsed_time
    _update_context_action_button()

    if noise_level > 0.0:
        noise_level = maxf(0.0, noise_level - 8.0 * delta)
        noise_bar.value = noise_level

func _on_salmon_stolen() -> void:
    phase = 2
    raid_panel.visible = false
    player.call("set_has_salmon", true)
    bed_zone.call("activate_escape_goal")
    SoundManager.set_panic_mode(true)

    var owner_npc := OwnerScene.instantiate()
    if GameState.current_level == 1:
        owner_npc.call("set_waypoints", [
            Vector2(1100, 610), Vector2(1100, 370), Vector2(760, 370),
            Vector2(510, 370), Vector2(510, 200)
        ] as Array[Vector2])
    else:
        owner_npc.set("move_speed", 122.0)
        owner_npc.call("set_waypoints", [
            Vector2(160, 570), Vector2(455, 570), Vector2(455, 390),
            Vector2(805, 390), Vector2(805, 240), Vector2(960, 240)
        ] as Array[Vector2])
    owner_npc.player_spotted.connect(_on_caught)
    add_child(owner_npc)

    ui_flow.call("show_temp_instruction", "ALARM! Bawa salmon ke KASUR lalu ketuk [TIDUR]!", 3.0)

func _on_noise_made(amount: float) -> void:
    if game_over:
        return
    total_noise_events += 1
    noise_level += amount
    noise_bar.value = noise_level
    if noise_level >= max_noise:
        SoundManager.play_spotted()
        _on_caught()

func _on_caught() -> void:
    if game_over:
        return
    game_over = true
    SoundManager.set_panic_mode(false)
    player.set_physics_process(false)
    mobile_controls.call("set_active", false)

    result_title.text = "KETAHUAN!"
    result_title.add_theme_color_override("font_color", Color("#E03131"))
    result_desc.text = "Majikan bangun dan porsi diet Donat diperketat...\nJangan menyerah, coba menyelinap lagi!"
    result_btn.text = "ULANGI LEVEL"
    result_layer.visible = true

func _on_victory() -> void:
    if game_over:
        return
    game_over = true
    SoundManager.set_panic_mode(false)
    player.set_physics_process(false)
    mobile_controls.call("set_active", false)

    var rank := "B (Kucing Berisik)"
    if elapsed_time <= 35.0 and total_noise_events == 0:
        rank = "S (Ninja Gembul!)"
    elif elapsed_time <= 55.0 and total_noise_events <= 1:
        rank = "A (Maling Halus)"

    result_title.text = "MISI BERHASIL!"
    result_title.add_theme_color_override("font_color", Color("#2F9E44"))
    result_desc.text = "Waktu: %.1f detik  |  Rank: %s\nDonat pura-pura tidur pulas dengan perut kenyang!" % [elapsed_time, rank]

    if GameState.current_level < GameState.max_level:
        result_btn.text = "LEVEL BERIKUTNYA >>"
    else:
        result_btn.text = "MAIN DARI AWAL"
    result_layer.visible = true

func _on_result_button_pressed() -> void:
    if result_btn.text == "LEVEL BERIKUTNYA >>":
        GameState.current_level += 1
        GameState.skip_title_once = true
    elif result_btn.text == "MAIN DARI AWAL":
        GameState.current_level = 1
        GameState.skip_title_once = false
    else:
        GameState.skip_title_once = true

    get_tree().paused = false
    get_tree().reload_current_scene()
