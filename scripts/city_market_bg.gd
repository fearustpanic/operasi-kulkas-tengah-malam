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
var far_buildings: Array[Vector2] = []
var near_buildings: Array[Vector3] = []

func _ready() -> void:
    z_index = -10
    _update_device_time()

    for i in range(45):
        stars.append(Vector3(randf_range(0.0, 1280.0), randf_range(15.0, 310.0), randf_range(0.0, TAU)))

    for i in range(18):
        fireflies.append(Vector3(randf_range(0.0, 1280.0), randf_range(180.0, 500.0), randf_range(0.0, TAU)))

    for i in range(18):
        far_buildings.append(Vector2(randf_range(65.0, 115.0), randf_range(140.0, 290.0)))

    for i in range(14):
        near_buildings.append(Vector3(randf_range(85.0, 145.0), randf_range(120.0, 240.0), float(i % 3)))

func set_scroll(px: float) -> void:
    scroll_offset = px

func get_time_badge_text() -> String:
    return "%s ? %s" % [clock_text, time_period]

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
    # 1. Gradasi langit sesuai waktu perangkat
    var bands := 12
    var band_h := 560.0 / float(bands)
    for i in range(bands):
        var t := float(i) / float(bands - 1)
        var col := sky_top.lerp(sky_bottom, t)
        draw_rect(Rect2(Vector2(0, float(i) * band_h), Vector2(1280, band_h + 2.0)), col, true)

    # 2. Bintang & Bulan (Malam/Senja) atau Matahari & Awan (Pagi/Siang)
    if is_night_lights:
        for s in stars:
            var tw := 0.35 + 0.65 * absf(sin(anim_t * 2.2 + s.z))
            draw_circle(Vector2(s.x, s.y), 1.6 + tw * 1.4, Color(1.0, 0.96, 0.80, tw * lamp_alpha))
        draw_circle(Vector2(1070, 108), 44.0, Color(1.0, 0.94, 0.68, 0.95))
        draw_circle(Vector2(1088, 96), 38.0, sky_top.lerp(sky_bottom, 0.18))
    else:
        draw_circle(Vector2(1060, 112), 46.0, Color("#FFE66D"))
        draw_circle(Vector2(1060, 112), 62.0, Color(1.0, 0.92, 0.55, 0.25))
        for ci in range(5):
            var cx := fposmod(float(ci) * 310.0 - scroll_offset * 0.05, 1480.0) - 100.0
            var cy := 95.0 + float(ci % 2) * 48.0
            draw_circle(Vector2(cx, cy), 28.0, Color(1, 1, 1, 0.78))
            draw_circle(Vector2(cx + 26, cy - 8), 32.0, Color(1, 1, 1, 0.78))
            draw_circle(Vector2(cx + 54, cy), 25.0, Color(1, 1, 1, 0.78))

    # 3. Parallax Layer 1: Siluet gedung perkotaan jauh
    var far_span := 1800.0
    var far_x := -fposmod(scroll_offset * 0.14, far_span)
    for rep in range(2):
        var cursor := far_x + float(rep) * far_span
        for b in far_buildings:
            var w := b.x
            var h := b.y
            if cursor + w > -40.0 and cursor < 1320.0:
                draw_rect(Rect2(Vector2(cursor, 540.0 - h), Vector2(w - 6.0, h)), far_city_col, true)
                if is_night_lights:
                    for wy in range(int(555.0 - h), 490, 26):
                        for wx in range(int(cursor) + 10, int(cursor + w - 18), 20):
                            var lit := ((wx * 7 + wy * 3) % 5) != 0
                            if lit:
                                draw_rect(Rect2(Vector2(wx, wy), Vector2(9, 12)), Color(1.0, 0.90, 0.55, 0.35 * lamp_alpha), true)
            cursor += w

    # 4. Parallax Layer 2: Ruko & apartemen kota lebih dekat
    var near_span := 1680.0
    var near_x := -fposmod(scroll_offset * 0.30, near_span)
    for rep in range(2):
        var cursor := near_x + float(rep) * near_span
        for nb in near_buildings:
            var w := nb.x
            var h := nb.y
            if cursor + w > -40.0 and cursor < 1320.0:
                var rect := Rect2(Vector2(cursor, 550.0 - h), Vector2(w - 8.0, h))
                draw_rect(rect, near_city_col, true)
                draw_rect(rect, Color("#111F36"), false, 2.5)
                # Papan neon mini di ruko saat malam/senja
                if is_night_lights and int(nb.z) == 1:
                    draw_rect(Rect2(Vector2(cursor + 12, 550.0 - h + 22), Vector2(w - 32, 16)), Color("#FF8FAB"), true)
            cursor += w

    # 5. Parallax Layer 3: Deretan Tenda Pasar Perkotaan & Untaian Lampu Gantung
    var stall_w := 240.0
    var stall_x := -fposmod(scroll_offset * 0.52, stall_w)
    var awning_colors := [Color("#E85D75"), Color("#4EA8DE"), Color("#F4A261"), Color("#52B788")]
    var idx_base := int(floor(scroll_offset * 0.52 / stall_w))

    for i in range(-1, 8):
        var sx := stall_x + float(i) * stall_w
        var c_idx := posmod(idx_base + i, awning_colors.size())
        var main_col: Color = awning_colors[c_idx]

        # Tiang & badan lapak latar belakang
        draw_rect(Rect2(Vector2(sx + 16, 425), Vector2(185, 135)), Color(0.14, 0.22, 0.34, 0.85), true)
        draw_line(Vector2(sx + 20, 415), Vector2(sx + 20, 560), Color("#3D2418"), 5.0)
        draw_line(Vector2(sx + 196, 415), Vector2(sx + 196, 560), Color("#3D2418"), 5.0)

        # Atap tenda bergaris warna-warni
        for s_i in range(6):
            var stripe_col := main_col if (s_i % 2 == 0) else Color("#FFF3E0")
            draw_rect(Rect2(Vector2(sx + 12 + float(s_i) * 32.0, 396), Vector2(32.0, 28.0)), stripe_col, true)
        draw_rect(Rect2(Vector2(sx + 12, 396), Vector2(192.0, 28.0)), Color("#2B1B12"), false, 2.5)

        # Untaian kabel lampu pasar + lentera berpendar hangat
        var p0 := Vector2(sx + 12, 396)
        var p1 := Vector2(sx + 108, 422)
        var p2 := Vector2(sx + 204, 396)
        draw_line(p0, p1, Color("#1E1E2E"), 2.0, true)
        draw_line(p1, p2, Color("#1E1E2E"), 2.0, true)

        for lp in [Vector2(sx + 60, 409), Vector2(sx + 108, 422), Vector2(sx + 156, 409)]:
            if lamp_alpha > 0.15:
                draw_circle(lp, 26.0, Color(1.0, 0.85, 0.45, 0.18 * lamp_alpha))
                draw_circle(lp, 12.0, Color(1.0, 0.90, 0.55, 0.42 * lamp_alpha))
            draw_circle(lp, 5.0, Color("#FFF3B0"))

    # 6. Pendar partikel cahaya lembut di udara (nuansa cozy referensi)
    for f in fireflies:
        var fx := fposmod(f.x - scroll_offset * 0.25, 1280.0)
        var fy := f.y + sin(anim_t * 2.0 + f.z) * 14.0
        var glow := 0.35 + 0.65 * absf(sin(anim_t * 2.5 + f.z))
        draw_circle(Vector2(fx, fy), 10.0, Color(0.55, 0.95, 1.0, 0.14 * glow))
        draw_circle(Vector2(fx, fy), 3.0, Color(0.88, 1.0, 1.0, 0.72 * glow))
