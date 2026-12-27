extends Node2D

var scroll_offset: float = 0.0
var anim_t: float = 0.0
var time_period: String = "Malam"
var clock_text: String = "20:00"
var is_night_lights: bool = true

var sky_top := Color("#162647")
var sky_bot := Color("#2B4873")
var far_col := Color("#1F3559")
var shop_dim := Color(0.08, 0.12, 0.25, 0.26)
var lamp_glow: float = 1.0

var stars: Array[Vector3] = []
var birds: Array[Vector3] = []

func _ready() -> void:
    z_index = -10
    _update_device_time()
    for i in range(30):
        var sx := randf_range(90.0, 1240.0)
        var sy := randf_range(16.0, 128.0)
        if sy < 68.0 and sx > 720.0:
            sy = randf_range(76.0, 132.0)
        stars.append(Vector3(sx, sy, randf_range(0.0, TAU)))
    for i in range(6):
        birds.append(Vector3(randf_range(60.0, 1220.0), randf_range(60.0, 165.0), randf_range(0.0, TAU)))

func set_scroll(px: float) -> void:
    scroll_offset = px

func get_time_badge_text() -> String:
    return "%s | %s" % [clock_text, time_period]

func _process(delta: float) -> void:
    anim_t += delta
    if int(anim_t * 2.0) % 10 == 0:
        _update_device_time()
    queue_redraw()

func _update_device_time() -> void:
    var dt: Dictionary = Time.get_datetime_dict_from_system()
    var hr: int = int(dt["hour"])
    var mn: int = int(dt["minute"])
    clock_text = "%02d:%02d" % [hr, mn]

    if hr >= 5 and hr < 11:
        time_period = "Pagi"
        sky_top = Color("#4DA8DA")
        sky_bot = Color("#FDE4B4")
        far_col = Color("#6288A8")
        shop_dim = Color(1.0, 0.90, 0.72, 0.08)
        is_night_lights = false
        lamp_glow = 0.15
    elif hr >= 11 and hr < 15:
        time_period = "Siang"
        sky_top = Color("#2F95E8")
        sky_bot = Color("#A5DBFF")
        far_col = Color("#5886AE")
        shop_dim = Color(0, 0, 0, 0.0)
        is_night_lights = false
        lamp_glow = 0.0
    elif hr >= 15 and hr < 18:
        time_period = "Senja"
        sky_top = Color("#4B3573")
        sky_bot = Color("#F69C7B")
        far_col = Color("#4A3563")
        shop_dim = Color(0.28, 0.12, 0.22, 0.18)
        is_night_lights = true
        lamp_glow = 0.75
    else:
        time_period = "Malam"
        sky_top = Color("#132242")
        sky_bot = Color("#2A4A75")
        far_col = Color("#1D3357")
        shop_dim = Color(0.06, 0.10, 0.24, 0.26)
        is_night_lights = true
        lamp_glow = 1.0

func _draw() -> void:
    # 1. Gradasi langit halus (14 pita)
    var bands := 14
    var bh := 460.0 / float(bands)
    for i in range(bands):
        var t := float(i) / float(bands - 1)
        draw_rect(Rect2(Vector2(0, float(i) * bh), Vector2(1280, bh + 2.0)), sky_top.lerp(sky_bot, t), true)

    # 2. Awan melayang lembut (0.06x parallax)
    for ci in range(5):
        var cx := fposmod(float(ci) * 310.0 - scroll_offset * 0.06 - anim_t * 8.0, 1520.0) - 120.0
        var cy := 96.0 + float(ci % 2) * 44.0
        var ca := 0.16 if is_night_lights else 0.78
        draw_circle(Vector2(cx, cy), 28.0, Color(1, 1, 1, ca))
        draw_circle(Vector2(cx + 28, cy - 10), 36.0, Color(1, 1, 1, ca))
        draw_circle(Vector2(cx + 60, cy - 2), 26.0, Color(1, 1, 1, ca))

    # 3. Bintang/Bulan (Malam) atau Burung mengepak (Siang)
    if is_night_lights:
        for s in stars:
            var tw := 0.35 + 0.65 * absf(sin(anim_t * 2.4 + s.z))
            draw_circle(Vector2(s.x, s.y), 1.4 + tw * 1.4, Color(1.0, 0.96, 0.78, tw * 0.85 * lamp_glow))
    else:
        for b in birds:
            var bx := fposmod(b.x - scroll_offset * 0.10 - anim_t * 22.0, 1340.0) - 30.0
            var by := b.y + sin(anim_t * 4.5 + b.z) * 6.0
            var wing := sin(anim_t * 9.0 + b.z) * 5.0
            draw_line(Vector2(bx - 8, by - wing), Vector2(bx, by), Color("#1E3A5F"), 2.2, true)
            draw_line(Vector2(bx, by), Vector2(bx + 8, by - wing), Color("#1E3A5F"), 2.2, true)

    # 4. Parallax Jauh: Siluet atap rumah & pepohonan kota (0.20x)
    var far_w := 320.0
    var far_x := -fposmod(scroll_offset * 0.20, far_w)
    for i in range(-1, 6):
        var fx := far_x + float(i) * far_w
        draw_circle(Vector2(fx + 55, 390), 58.0, far_col.lightened(0.05))
        draw_circle(Vector2(fx + 275, 405), 48.0, far_col.lightened(0.05))
        var roof := PackedVector2Array([Vector2(fx + 80, 355), Vector2(fx + 165, 308), Vector2(fx + 250, 355)])
        draw_colored_polygon(roof, far_col)
        draw_rect(Rect2(Vector2(fx + 95, 355), Vector2(140, 160)), far_col, true)

    # 5. Tiang listrik & kabel melengkung (0.38x)
    var pole_w := 560.0
    var pole_x := -fposmod(scroll_offset * 0.38, pole_w)
    for i in range(-1, 4):
        var px := pole_x + float(i) * pole_w
        draw_line(Vector2(px, 165), Vector2(px, 560), Color("#384A63"), 9.0, true)
        draw_line(Vector2(px - 28, 182), Vector2(px + 28, 182), Color("#384A63"), 6.0, true)
        draw_line(Vector2(px - 20, 202), Vector2(px + 20, 202), Color("#384A63"), 5.0, true)
        var nx := px + pole_w
        for seg in range(10):
            var t0 := float(seg) / 10.0
            var t1 := float(seg + 1) / 10.0
            var y0 := 184.0 + sin(t0 * PI) * 32.0
            var y1 := 184.0 + sin(t1 * PI) * 32.0
            draw_line(Vector2(lerpf(px, nx, t0), y0), Vector2(lerpf(px, nx, t1), y1), Color("#182538"), 2.0, true)
            draw_line(Vector2(lerpf(px, nx, t0), y0 + 20.0), Vector2(lerpf(px, nx, t1), y1 + 20.0), Color("#203048"), 1.6, true)

    # 6. Deretan Kedai Pasar Jalanan Jepang (0.68x parallax agar terasa kedalaman 3D!)
    var block_w := 1040.0
    var shop_x := -fposmod(scroll_offset * 0.68, block_w)
    for rep in range(3):
        var sx := shop_x + float(rep - 1) * block_w
        if sx + block_w < -60.0 or sx > 1340.0:
            continue
        _draw_yellow_eatery(sx)
        _draw_teal_fish_shop(sx + 340.0)
        _draw_coral_corner_shop(sx + 710.0)

    # 7. Lapisan atmosfer malam lembut di belakang jalur lari
    if shop_dim.a > 0.01:
        draw_rect(Rect2(Vector2(0, 240), Vector2(1280, 358)), shop_dim, true)

    # 8. Lentera menyala hangat saat malam/senja (di atas lapisan atmosfer!)
    if lamp_glow > 0.1:
        for rep in range(3):
            var sx := shop_x + float(rep - 1) * block_w
            if sx + block_w < -60.0 or sx > 1340.0:
                continue
            _draw_lantern(Vector2(sx + 28, 466))
            _draw_lantern(Vector2(sx + 306, 466))
            _draw_lantern(Vector2(sx + 654, 462))
            _draw_lantern(Vector2(sx + 986, 466))

    # 9. Trotoar & Jalan Aspal Foreground (1.0x sinkron 100% dengan langkah kaki!)
    var gy := 598.0
    draw_rect(Rect2(Vector2(0, gy - 18), Vector2(1280, 20)), Color("#C5CCD6"), true)
    draw_line(Vector2(0, gy - 18), Vector2(1280, gy - 18), Color("#24152E"), 3.0)
    draw_rect(Rect2(Vector2(0, gy), Vector2(1280, 125)), Color("#4E5968"), true)
    draw_line(Vector2(0, gy), Vector2(1280, gy), Color("#24152E"), 3.5)

    var dash_w := 148.0
    var road_x := -fposmod(scroll_offset, dash_w)
    for i in range(-1, 11):
        var rx := road_x + float(i) * dash_w
        draw_line(Vector2(rx, gy - 18), Vector2(rx, gy), Color("#8D97A5"), 2.0)
        draw_rect(Rect2(Vector2(rx + 24, gy + 54), Vector2(68, 9)), Color("#DDE5EE"), true)

func _draw_yellow_eatery(x: float) -> void:
    var outline := Color("#24152E")
    draw_rect(Rect2(Vector2(x + 12, 310), Vector2(312, 272)), Color("#8C6245"), true)
    draw_rect(Rect2(Vector2(x + 12, 310), Vector2(312, 272)), outline, false, 3.0)
    # Atap genteng abu-biru
    draw_rect(Rect2(Vector2(x + 4, 344), Vector2(328, 42)), Color("#4C5B6E"), true)
    draw_rect(Rect2(Vector2(x + 4, 344), Vector2(328, 42)), outline, false, 3.0)
    # Papan kayu nama kedai
    draw_rect(Rect2(Vector2(x + 92, 324), Vector2(148, 36)), Color("#C98A52"), true)
    draw_rect(Rect2(Vector2(x + 92, 324), Vector2(148, 36)), outline, false, 3.0)
    # Tenda garis kuning-oranye bergelombang
    for i in range(10):
        var col := Color("#F7B538") if (i % 2 == 0) else Color("#E87A24")
        var ax := x + 12.0 + float(i) * 31.2
        draw_rect(Rect2(Vector2(ax, 388), Vector2(31.2, 34)), col, true)
        draw_circle(Vector2(ax + 15.6, 422), 15.6, col)
    draw_rect(Rect2(Vector2(x + 12, 388), Vector2(312, 34)), outline, false, 3.0)
    # Pintu geser hangat & tirai noren berkibar lembut!
    var win_c := Color("#FFE08A") if is_night_lights else Color("#3E4A59")
    draw_rect(Rect2(Vector2(x + 105, 444), Vector2(124, 134)), win_c, true)
    draw_rect(Rect2(Vector2(x + 105, 444), Vector2(124, 134)), outline, false, 3.0)
    var sway := sin(anim_t * 3.0 + x * 0.01) * 4.0
    for ni in range(4):
        var nx := x + 112.0 + float(ni) * 29.0
        var n_poly := PackedVector2Array([Vector2(nx, 434), Vector2(nx + 24, 434), Vector2(nx + 24 + sway, 468), Vector2(nx + sway, 468)])
        draw_colored_polygon(n_poly, Color("#F4EBD9"))
        draw_polyline(n_poly + PackedVector2Array([n_poly[0]]), outline, 2.0, true)

func _draw_teal_fish_shop(x: float) -> void:
    var outline := Color("#24152E")
    draw_rect(Rect2(Vector2(x + 8, 252), Vector2(348, 330)), Color("#7A5238"), true)
    draw_rect(Rect2(Vector2(x + 8, 252), Vector2(348, 330)), outline, false, 3.0)
    draw_rect(Rect2(Vector2(x, 240), Vector2(364, 46)), Color("#4C5B6E"), true)
    draw_rect(Rect2(Vector2(x, 240), Vector2(364, 46)), outline, false, 3.0)
    # Jendela lantai 2
    var w2 := Color("#F6C96E") if is_night_lights else Color("#526A80")
    draw_rect(Rect2(Vector2(x + 62, 304), Vector2(210, 44)), w2, true)
    draw_rect(Rect2(Vector2(x + 62, 304), Vector2(210, 44)), outline, false, 3.0)
    # Tenda garis teal-putih
    for i in range(10):
        var col := Color("#20A39E") if (i % 2 == 0) else Color("#EEF6F5")
        var ax := x + 8.0 + float(i) * 29.0
        draw_rect(Rect2(Vector2(ax, 386), Vector2(29.0, 34)), col, true)
        draw_circle(Vector2(ax + 14.5, 420), 14.5, col)
    draw_rect(Rect2(Vector2(x + 8, 386), Vector2(290, 34)), outline, false, 3.0)
    # Interior toko + Mesin Minuman Merah ikonik!
    draw_rect(Rect2(Vector2(x + 26, 434), Vector2(246, 146)), Color("#243140"), true)
    var vx := x + 286.0
    draw_rect(Rect2(Vector2(vx, 444), Vector2(68, 136)), Color("#D93838"), true)
    draw_rect(Rect2(Vector2(vx, 444), Vector2(68, 136)), outline, false, 3.0)
    draw_rect(Rect2(Vector2(vx + 8, 454), Vector2(52, 56)), Color("#EBF8FF"), true)
    for r in range(3):
        for c in range(5):
            var cc := Color("#FF922B") if ((r + c) % 2 == 0) else Color("#339AF0")
            draw_rect(Rect2(Vector2(vx + 12 + float(c) * 9, 460 + float(r) * 16), Vector2(6, 11)), cc, true)
    draw_rect(Rect2(Vector2(vx + 10, 542), Vector2(48, 22)), Color("#232933"), true)

func _draw_coral_corner_shop(x: float) -> void:
    var outline := Color("#24152E")
    draw_rect(Rect2(Vector2(x + 14, 304), Vector2(298, 278)), Color("#9C7454"), true)
    draw_rect(Rect2(Vector2(x + 14, 304), Vector2(298, 278)), outline, false, 3.0)
    var roof := PackedVector2Array([Vector2(x, 356), Vector2(x + 70, 294), Vector2(x + 322, 294), Vector2(x + 322, 356)])
    draw_colored_polygon(roof, Color("#4C5B6E"))
    draw_polyline(roof + PackedVector2Array([roof[0]]), outline, 3.0, true)
    # Tenda koral hangat
    draw_rect(Rect2(Vector2(x + 10, 392), Vector2(304, 32)), Color("#E06D67"), true)
    for i in range(9):
        draw_circle(Vector2(x + 26.0 + float(i) * 33.5, 424), 16.5, Color("#E06D67"))
    draw_rect(Rect2(Vector2(x + 10, 392), Vector2(304, 32)), outline, false, 3.0)
    var win_c := Color("#FFE08A") if is_night_lights else Color("#3E5063")
    draw_rect(Rect2(Vector2(x + 116, 448), Vector2(168, 128)), win_c, true)
    draw_rect(Rect2(Vector2(x + 116, 448), Vector2(168, 128)), outline, false, 3.0)

func _draw_lantern(pos: Vector2) -> void:
    draw_circle(pos, 38.0, Color(1.0, 0.85, 0.42, 0.10 * lamp_glow))
    draw_circle(pos, 20.0, Color(1.0, 0.90, 0.55, 0.20 * lamp_glow))
    draw_circle(pos, 10.5, Color("#24152E"))
    draw_circle(pos, 8.2, Color("#FFF0A6"))
