extends Node2D

const PlayerScene = preload("res://scenes/player.tscn")

var room_size := Vector2(1280, 720)
var player: CharacterBody2D

func _ready() -> void:
    _setup_lighting()
    _setup_walls_and_furniture()
    _spawn_player()

func _draw() -> void:
    # Lantai kayu hangat
    draw_rect(Rect2(Vector2.ZERO, room_size), Color("#6E543D"), true)
    for y in range(0, int(room_size.y), 48):
        draw_line(Vector2(0, y), Vector2(room_size.x, y), Color("#59422E"), 2.0)

    # Karpet ruang tamu (area aman di sisi kiri)
    draw_rect(Rect2(Vector2(70, 210), Vector2(280, 300)), Color("#8C4A4A"), true)
    draw_rect(Rect2(Vector2(82, 222), Vector2(256, 276)), Color("#B86B6B"), false, 3.0)

    # Lantai ubin dapur di sisi kanan
    draw_rect(Rect2(Vector2(860, 0), Vector2(420, 720)), Color("#7A7D7D"), true)
    for x in range(860, 1280, 60):
        draw_line(Vector2(x, 0), Vector2(x, 720), Color("#636666"), 2.0)
    for y in range(0, 720, 60):
        draw_line(Vector2(860, y), Vector2(1280, y), Color("#636666"), 2.0)

func _setup_lighting() -> void:
    # Suasana biru gelap pukul 02.00 dini hari
    var modulate := CanvasModulate.new()
    modulate.color = Color("#1F2A44")
    add_child(modulate)

    # Cahaya bulan masuk dari jendela kiri atas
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
    # Dinding luar ruangan
    _add_obstacle(Vector2(640, 16), Vector2(1280, 32), Color("#3B312B"))
    _add_obstacle(Vector2(640, 704), Vector2(1280, 32), Color("#3B312B"))
    _add_obstacle(Vector2(16, 360), Vector2(32, 720), Color("#3B312B"))
    _add_obstacle(Vector2(1264, 360), Vector2(32, 720), Color("#3B312B"))

    # Sofa ruang tamu
    _add_obstacle(Vector2(180, 150), Vector2(190, 65), Color("#5E716A"))
    # Meja kopi
    _add_obstacle(Vector2(380, 380), Vector2(110, 150), Color("#4A3525"))
    # Dinding penyekat ruang tamu & dapur (menyisakan lorong atas & bawah)
    _add_obstacle(Vector2(640, 200), Vector2(36, 260), Color("#3B312B"))
    _add_obstacle(Vector2(640, 580), Vector2(36, 220), Color("#3B312B"))
    # Meja makan dapur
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

func _spawn_player() -> void:
    player = PlayerScene.instantiate()
    player.position = Vector2(180, 360)
    add_child(player)
