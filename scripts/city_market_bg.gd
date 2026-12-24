extends Node2D

var scroll_offset: float = 0.0
var anim_t: float = 0.0
var time_period: String = "Malam"
var clock_text: String = "00:00"
var is_night_lights: bool = true

var sky_top := Color("#162340")
var sky_bottom := Color("#2B486B")
var far_city_col := Color("#1D3252")
var near_city_col := Color("#263F63")
var lamp_alpha: float = 1.0

var stars: Array[Vector3] = []
var fireflies: Array[Vector3] = []
var far_domes: Array[Vector2] = []
var near_shops: Array[Vector3] = []

func _ready() -> void:
    z_index = -10
    _update_device_time()

    for i in range(45):
        stars.append(Vector3(randf_range(0.0, 1280.0), randf_range(15.0, 300.0), randf_range(0.0, TAU)))

    for i in range(18):
        fireflies.append(Vector3(randf_range(0.0, 1280.0), randf_range(180.0, 500.0), randf_range(0.0, TAU)))

    for i in range(16):
        far_domes.append(Vector2(randf_range(80.0, 130.0), randf_range(140.0, 260.0)))

    for i in range(14):
        near_shops.append(Vector3(randf_range(95.0, 145.0), randf_range(115.0, 200.0), float(i % 3)))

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
        sky_top = Color("#63B3ED")
        sky_bottom = Color("#FBD38D")
        far_city_col = Color("#718096")
        near_city_col = Color("#4A5568")
        is_night_lights = false
        lamp_alpha = 0.2
    elif hr >= 11 and hr < 15:
        time_period = "Siang"
        sky_top = Color("#3182CE")
        sky_bottom = Color("#BEE3F8")
        far_city_col = Color("#5A7896")
        near_city_col = Color("#3E5B78")
        is_night_lights = false
        lamp_alpha = 0.08
    elif hr >= 15 and hr < 18:
        time_period = "Senja"
        sky_top = Color("#4C3575")
        sky_bottom = Color("#F6997A")
        far_city_col = Color("#3B2D5C")
        near_city_col = Color("#2D224A")
        is_night_lights = true
        lamp_alpha = 0.78
    else:
        time_period = "Malam"
        sky_top = Color("#13223D")
        sky_bottom = Color("#26496E")
        far_city_col = Color("#1A3052")
        near_city_col = Color("#203D61")
        is_night_lights = true
        lamp_alpha = 1.0

func _draw() -> void:
    var bands := 12
    var band_h := 565.0 / float(bands)
    for i in range(bands):
        var t := float(i) / float(bands - 1)
        draw_rect(Rect2(Vector2(0, float(i) * band_h), Vector2(1280, band_h + 2.0)), sky_top.lerp(sky_bottom, t), true)

    if is_night_lights:
        for s in stars:
            var tw := 0.35 + 0.65 * absf(sin(anim_t * 2.2 + s.z))
            draw_circle(Vector2(s.x, s.y), 1.6 + tw * 1.4, Color(1.0, 0.96, 0.80, tw * lamp_alpha))
        draw_circle(Vector2(1070, 108), 44.0, Color(1.0, 0.94, 0.68, 0.95))
        draw_circle(Vector2(1088, 96), 38.0, sky_top.lerp(sky_bottom, 0.18))
    else:
        draw_circle(Vector2(1060, 112), 46.0, Color("#FFE66D"))
        draw_circle(Vector2(1060, 112), 62.0, Color(1.0, 0.92, 0.55, 0.25))

    # Awan lembut membulat di langit
    for ci in range(5):
        var cx := fposmod(float(ci) * 320.0 - scroll_offset * 0.05, 1520.0) - 120.0
        var cy := 120.0 + float(ci % 2) * 52.0
        var c_alpha := 0.16 if is_night_lights else 0.72
        draw_circle(Vector2(cx, cy), 30.0, Color(1, 1, 1, c_alpha))
        draw_circle(Vector2(cx + 28, cy - 8), 35.0, Color(1, 1, 1, c_alpha))
        draw_circle(Vector2(cx + 58, cy), 27.0, Color(1, 1, 1, c_alpha))

    # Layer 1: Bukit & gedung berkubah bulat (tidak tajam kotak!)
    var far_span := 1650.0
    var far_x := -fposmod(scroll_offset * 0.14, far_span)
    for rep in range(2):
        var cursor := far_x + float(rep) * far_span
        for b in far_domes:
            var w := b.x
            var h := b.y
            if cursor + w > -40.0 and cursor < 1320.0:
                var top_y := 545.0 - h
                draw_circle(Vector2(cursor + w * 0.5, top_y + w * 0.35), w * 0.45, far_city_col)
                draw_rect(Rect2(Vector2(cursor + 6, top_y + w * 0.35), Vector2(w - 12, h)), far_city_col, true)
                if is_night_lights:
                    for wy in range(int(top_y + w * 0.45), 500, 28):
                        for wx in range(int(cursor) + 18, int(cursor + w - 18), 22):
                            if ((wx * 7 + wy * 3) % 4) != 0:
                                draw_circle(Vector2(wx, wy), 4.5, Color(1.0, 0.90, 0.55, 0.35 * lamp_alpha))
            cursor += w

    # Layer 2: Pepohonan taman kota & ruko beratap lengkung lembut
    var near_span := 1560.0
    var near_x := -fposmod(scroll_offset * 0.28, near_span)
    for rep in range(2):
        var cursor := near_x + float(rep) * near_span
        for nb in near_shops:
            var w := nb.x
            var h := nb.y
            if cursor + w > -50.0 and cursor < 1330.0:
                var cx := cursor + w * 0.5
                var ty := 555.0 - h
                draw_circle(Vector2(cx, ty + 24), w * 0.44, near_city_col)
                draw_rect(Rect2(Vector2(cursor + 10, ty + 24), Vector2(w - 20, h)), near_city_col, true)
                # Pohon kota bundar di sela bangunan
                draw_circle(Vector2(cursor + w - 4, 495), 34.0, near_city_col.lightened(0.08))
            cursor += w

    # Layer 3: Tenda Pasar Melengkung & Untaian Lampion Bulat Hangat
    var stall_w := 260.0
    var stall_x := -fposmod(scroll_offset * 0.50, stall_w)
    var awning_colors := [Color("#FF758F"), Color("#4EA8DE"), Color("#F4A261"), Color("#52B788")]
    var idx_base := int(floor(scroll_offset * 0.50 / stall_w))

    for i in range(-1, 7):
        var sx := stall_x + float(i) * stall_w
        var c_idx := posmod(idx_base + i, awning_colors.size())
        var main_col: Color = awning_colors[c_idx]

        # Tiang bulat + kanopi kubah melengkung lembut
        draw_line(Vector2(sx + 24, 412), Vector2(sx + 24, 565), Color("#3D2418"), 6.0, true)
        draw_line(Vector2(sx + 204, 412), Vector2(sx + 204, 565), Color("#3D2418"), 6.0, true)

        draw_set_transform(Vector2(sx + 114, 412), 0.0, Vector2(1.9, 0.65))
        draw_arc(Vector2.ZERO, 54.0, PI, TAU, 24, Color("#24150E"), 8.0)
        draw_circle(Vector2.ZERO, 51.0, main_col)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        # Tutup separuh bawah kubah agar membentuk atap setengah lingkaran rapi + rumbai bulat
        draw_rect(Rect2(Vector2(sx + 14, 412), Vector2(200, 40)), Color(0.14, 0.22, 0.34, 0.72), true)
        for bi in range(7):
            var bx := sx + 26.0 + float(bi) * 29.0
            var bcol := main_col if (bi % 2 == 0) else Color("#FFF3E0")
            draw_circle(Vector2(bx, 415), 14.5, Color("#24150E"))
            draw_circle(Vector2(bx, 415), 12.2, bcol)

        # Untaian lampion pasar bulat berpendar
        for lx in [sx + 68.0, sx + 114.0, sx + 160.0]:
            var ly := 436.0 + (8.0 if lx == sx + 114.0 else 0.0)
            if lamp_alpha > 0.15:
                draw_circle(Vector2(lx, ly), 28.0, Color(1.0, 0.85, 0.45, 0.18 * lamp_alpha))
                draw_circle(Vector2(lx, ly), 13.0, Color(1.0, 0.88, 0.50, 0.42 * lamp_alpha))
            draw_circle(Vector2(lx, ly), 7.5, Color("#24150E"))
            draw_circle(Vector2(lx, ly), 5.5, Color("#FFE066"))

    # Kunang-kunang / pendar cahaya kota
    for f in fireflies:
        var fx := fposmod(f.x - scroll_offset * 0.25, 1280.0)
        var fy := f.y + sin(anim_t * 2.0 + f.z) * 14.0
        var glow := 0.35 + 0.65 * absf(sin(anim_t * 2.5 + f.z))
        draw_circle(Vector2(fx, fy), 10.0, Color(0.55, 0.95, 1.0, 0.14 * glow))
        draw_circle(Vector2(fx, fy), 3.2, Color(0.88, 1.0, 1.0, 0.72 * glow))
