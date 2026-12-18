extends Node2D

const PlayerScene = preload("res://scenes/player.tscn")
const ToyScene = preload("res://scenes/squeaky_toy.tscn")
const CamScene = preload("res://scenes/security_cam.tscn")
const FridgeScene = preload("res://scenes/fridge.tscn")
const VacuumScene = preload("res://scenes/robot_vacuum.tscn")
const OwnerScene = preload("res://scenes/sleepy_owner.tscn")
const BedScene = preload("res://scenes/bed_zone.tscn")
const MobileControlsScript = preload("res://scripts/mobile_controls.gd")

var room_size := Vector2(1280, 720)
var noise_level: float = 0.0
var max_noise: float = 100.0
var total_noise_events: int = 0
var elapsed_time: float = 0.0

var phase: int = 1
var game_started: bool = false
var game_over: bool = false

var world: Node2D
var player: CharacterBody2D
var bed_zone: Area2D
var noise_bar: ProgressBar
var raid_bar: ProgressBar
var status_label: Label
var timer_label: Label
var restart_btn: Button
var title_overlay: ColorRect

func _ready() -> void:
    SoundManager.set_panic_mode(false)
    _setup_lighting()
    _setup_walls_and_furniture()

    world = Node2D.new()
    world.name = "World"
    world.process_mode = Node.PROCESS_MODE_DISABLED
    add_child(world)

    _spawn_entities()
    _setup_hud()
    add_child(MobileControlsScript.new())
    _setup_title_screen()

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, room_size), Color("#6E543D"), true)
    for y in range(0, int(room_size.y), 48):
        draw_line(Vector2(0, y), Vector2(room_size.x, y), Color("#59422E"), 2.0)

    draw_rect(Rect2(Vector2(70, 210), Vector2(280, 300)), Color("#8C4A4A"), true)
    draw_rect(Rect2(Vector2(82, 222), Vector2(256, 276)), Color("#B86B6B"), false, 3.0)

    draw_rect(Rect2(Vector2(860, 0), Vector2(420, 720)), Color("#7A7D7D"), true)
    for x in range(860, 1280, 60):
        draw_line(Vector2(x, 0), Vector2(x, 720), Color("#636666"), 2.0)
    for y in range(0, 720, 60):
        draw_line(Vector2(860, y), Vector2(1280, y), Color("#636666"), 2.0)

func _setup_lighting() -> void:
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_CANVAS
    env.glow_enabled = true
    env.glow_intensity = 0.65
    env.glow_bloom = 0.25
    env_node.environment = env
    add_child(env_node)

    var modulate := CanvasModulate.new()
    modulate.color = Color("#1F2A44")
    add_child(modulate)

    var moon := PointLight2D.new()
    moon.position = Vector2(140, 120)
    moon.color = Color("#8AB4FF")
    moon.energy = 1.1
    moon.texture = _create_radial_light(512)
    moon.texture_scale = 2.0
    moon.shadow_enabled = true
    add_child(moon)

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
    _add_obstacle(Vector2(640, 16), Vector2(1280, 32), Color("#3B312B"))
    _add_obstacle(Vector2(640, 704), Vector2(1280, 32), Color("#3B312B"))
    _add_obstacle(Vector2(16, 360), Vector2(32, 720), Color("#3B312B"))
    _add_obstacle(Vector2(1264, 360), Vector2(32, 720), Color("#3B312B"))

    _add_obstacle(Vector2(180, 150), Vector2(190, 65), Color("#5E716A"))
    _add_obstacle(Vector2(380, 380), Vector2(110, 150), Color("#4A3525"))
    _add_obstacle(Vector2(640, 200), Vector2(36, 260), Color("#3B312B"))
    _add_obstacle(Vector2(640, 580), Vector2(36, 220), Color("#3B312B"))
    _add_obstacle(Vector2(920, 470), Vector2(150, 95), Color("#5C4033"))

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
    bed_zone = BedScene.instantiate()
    bed_zone.position = Vector2(125, 595)
    bed_zone.safely_asleep.connect(_on_victory)
    world.add_child(bed_zone)

    var vacuum := VacuumScene.instantiate()
    world.add_child(vacuum)

    player = PlayerScene.instantiate()
    player.position = Vector2(180, 360)
    world.add_child(player)

    for pos in [Vector2(490, 240), Vector2(540, 480), Vector2(780, 350), Vector2(1010, 280)]:
        var toy := ToyScene.instantiate()
        toy.position = pos
        toy.noise_made.connect(_on_noise_made)
        world.add_child(toy)

    var cam1 := CamScene.instantiate()
    cam1.position = Vector2(605, 50)
    cam1.rotation_degrees = 125.0
    cam1.player_spotted.connect(_on_caught)
    world.add_child(cam1)

    var cam2 := CamScene.instantiate()
    cam2.position = Vector2(1230, 560)
    cam2.rotation_degrees = 200.0
    cam2.sweep_speed = 1.35
    cam2.player_spotted.connect(_on_caught)
    world.add_child(cam2)

    var fridge := FridgeScene.instantiate()
    fridge.position = Vector2(1195, 130)
    fridge.salmon_stolen.connect(_on_salmon_stolen)
    fridge.raid_progress_changed.connect(_on_raid_progress_changed)
    world.add_child(fridge)

func _setup_hud() -> void:
    var hud := CanvasLayer.new()
    add_child(hud)

    var panel := ColorRect.new()
    panel.position = Vector2(16, 16)
    panel.size = Vector2(650, 112)
    panel.color = Color(0.08, 0.1, 0.16, 0.8)
    hud.add_child(panel)

    status_label = Label.new()
    status_label.position = Vector2(28, 22)
    status_label.text = "FASE 1: Curi Salmon! [WASD] Jalan | [Spasi] Nyamar | [E] Naik Robot / Buka Kulkas"
    hud.add_child(status_label)

    var l_noise := Label.new()
    l_noise.position = Vector2(28, 54)
    l_noise.text = "Kebisingan:"
    hud.add_child(l_noise)

    noise_bar = ProgressBar.new()
    noise_bar.position = Vector2(140, 54)
    noise_bar.size = Vector2(330, 22)
    noise_bar.modulate = Color("#FF6B6B")
    hud.add_child(noise_bar)

    var l_raid := Label.new()
    l_raid.position = Vector2(28, 86)
    l_raid.text = "Buka Kulkas:"
    hud.add_child(l_raid)

    raid_bar = ProgressBar.new()
    raid_bar.position = Vector2(140, 86)
    raid_bar.size = Vector2(330, 22)
    raid_bar.modulate = Color("#FFE66D")
    hud.add_child(raid_bar)

    timer_label = Label.new()
    timer_label.position = Vector2(495, 56)
    timer_label.text = "Waktu: 00.0 dtk"
    hud.add_child(timer_label)

func _setup_title_screen() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 10
    add_child(layer)

    title_overlay = ColorRect.new()
    title_overlay.size = room_size
    title_overlay.color = Color(0.05, 0.07, 0.13, 0.88)
    layer.add_child(title_overlay)

    var title := Label.new()
    title.position = Vector2(340, 175)
    title.scale = Vector2(2.2, 2.2)
    title.text = "OPERASI KULKAS TENGAH MALAM"
    title.modulate = Color("#FFE680")
    title_overlay.add_child(title)

    var guide := Label.new()
    guide.position = Vector2(330, 265)
    guide.text = """Pukul 02.00 dini hari. Perut Donat keroncongan hebat!

1. [WASD] Jalan | [Spasi] Nyamar jadi bantal sofa (aman dari CCTV & Majikan)
2. [E] Naik/Turun Robot Vakum (bebas suara bebek & lebih cepat!)
3. Tahan [E] di Kulkas (kanan atas) untuk curi salmon
4. ALARM BERBUNYI! Kabur ke Kasur (kiri bawah) & tekan [Spasi] pura-pura tidur!"""
    title_overlay.add_child(guide)

    var start_btn := Button.new()
    start_btn.position = Vector2(470, 455)
    start_btn.size = Vector2(340, 56)
    start_btn.text = "MULAI MISI  (Spasi / E / Klik)"
    start_btn.pressed.connect(_start_game)
    title_overlay.add_child(start_btn)

func _start_game() -> void:
    if game_started:
        return
    game_started = true
    title_overlay.visible = false
    world.process_mode = Node.PROCESS_MODE_INHERIT

func _input(event: InputEvent) -> void:
    if not game_started:
        if event is InputEventKey and event.pressed and not event.echo:
            if event.keycode == KEY_SPACE or event.keycode == KEY_E or event.keycode == KEY_ENTER:
                _start_game()
                get_viewport().set_input_as_handled()
        return

    if game_over:
        if event is InputEventKey and event.pressed and not event.echo:
            if event.keycode == KEY_E or event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
                get_tree().reload_current_scene()

func _process(delta: float) -> void:
    if not game_started or game_over:
        return

    elapsed_time += delta
    timer_label.text = "Waktu: %.1f dtk" % elapsed_time

    if noise_level > 0.0:
        noise_level = maxf(0.0, noise_level - 8.0 * delta)
        noise_bar.value = noise_level

func _on_raid_progress_changed(val: float) -> void:
    raid_bar.value = val

func _on_salmon_stolen() -> void:
    phase = 2
    player.call("set_has_salmon", true)
    bed_zone.call("activate_escape_goal")
    SoundManager.set_panic_mode(true)

    var owner_npc := OwnerScene.instantiate()
    owner_npc.player_spotted.connect(_on_caught)
    world.add_child(owner_npc)

    status_label.text = "ALARM! Majikan bangun! Bawa salmon ke KASUR (kiri bawah) & tekan [Spasi]!"
    status_label.modulate = Color("#FFE066")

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
    world.process_mode = Node.PROCESS_MODE_DISABLED
    status_label.text = "KETAHUAN! Diet Donat diperketat! Tekan [E] atau [Spasi] untuk ulang."
    status_label.modulate = Color("#FF7B7B")
	if restart_btn: restart_btn.visible = true

func _on_victory() -> void:
    if game_over:
        return
    game_over = true
    SoundManager.set_panic_mode(false)
    world.process_mode = Node.PROCESS_MODE_DISABLED

    var rank := "B (Kucing Berisik)"
    if elapsed_time <= 35.0 and total_noise_events == 0:
        rank = "S (Ninja Gembul!)"
    elif elapsed_time <= 55.0 and total_noise_events <= 1:
        rank = "A (Maling Halus)"

    status_label.text = "TAMAT! Waktu %.1f dtk | Rank %s | Ketuk [AKSI] / tekan [E] main lagi." % [elapsed_time, rank]
    status_label.modulate = Color("#8CE99A")
	if restart_btn: restart_btn.visible = true



