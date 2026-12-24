extends Node2D

var scroll_offset: float = 0.0
var anim_t: float = 0.0
var time_period: String = "Siang"
var clock_text: String = "12:00"
var is_night_lights: bool = false

var sky_top := Color("#007CEB")
var sky_bottom := Color("#3BA8FF")
var shadow_tint := Color(0, 0, 0, 0.0)
var glow_alpha: float = 0.0

var stars: Array[Vector3] = []
var birds: Array[Vector3] = []

func _ready() -> void:
    z_index = -10
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _update_device_time()

    for i in range(44):
        stars.append(Vector3(randf_range(0.0, 1280.0), randf_range(12.0, 240.0), randf_range(0.0, TAU)))
    for i in range(7):
        birds.append(Vector3(randf_range(80.0, 1200.0), randf_range(65.0, 175.0), randf_range(0.0, TAU)))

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
        sky_top = Color("#1E90FF")
        sky_bottom = Color("#9BE0FF")
        shadow_tint = Color(1.0, 0.90, 0.72, 0.08)
        is_night_lights = false
        glow_alpha = 0.15
    elif hr >= 11 and hr < 15:
        # Biru cerah ikonik seperti foto referensi pasar Jepang!
        time_period = "Siang"
        sky_top = Color("#0078EB")
        sky_bottom = Color("#2FA4FF")
        shadow_tint = Color(0, 0, 0, 0.0)
        is_night_lights = false
        glow_alpha = 0.0
    elif hr >= 15 and hr < 18:
        time_period = "Senja"
        sky_top = Color("#483475")
        sky_bottom = Color("#F58B67")
        shadow_tint = Color(0.28, 0.12, 0.20, 0.22)
        is_night_lights = true
        glow_alpha = 0.72
    else:
        time_period = "Malam"
        sky_top = Color("#0F1D3A")
        sky_bottom = Color("#223F6B")
        shadow_tint = Color(0.06, 0.10, 0.24, 0.34)
        is_night_lights = true
        glow_alpha = 1.0

func _draw() -> void:
    # 1. Langit Pixel Banded sesuai jam perangkat
    var bands := 10
    var bh := 460.0 / float(bands)
    for i in range(bands):
        var t := float(i) / float(bands - 1)
        draw_rect(Rect2(Vector2(0, float(i) * bh), Vector2(1280, bh + 2.0)), sky_top.lerp(sky_bottom, t), true)

    # 2. Bintang & Bulan (Malam/Senja) atau Burung & Awan Pixel (Pagi/Siang)
    if is_night_lights:
        for s in stars:
            var tw := 0.35 + 0.65 * absf(sin(anim_t * 2.2 + s.z))
            var sz := 4.0 if tw > 0.7 else 2.0
            draw_rect(Rect2(Vector2(s.x, s.y), Vector2(sz, sz)), Color(1.0, 0.96, 0.78, tw * glow_alpha), true)
        draw_circle(Vector2(1090, 96), 36.0, Color("#FFF3B0"))
        draw_circle(Vector2(1106, 86), 30.0, sky_top.lerp(sky_bottom, 0.2))
    else:
        for b in birds:
            var bx := fposmod(b.x - scroll_offset * 0.08 - anim_t * 14.0, 1340.0) - 30.0
            var by := b.y + sin(anim_t * 4.0 + b.z) * 5.0
            var wing := 4.0 if sin(anim_t * 8.0 + b.z) > 0.0 else -2.0
            draw_line(Vector2(bx - 7, by - wing), Vector2(bx, by), Color("#102A43"), 2.5)
            draw_line(Vector2(bx, by), Vector2(bx + 7, by - wing), Color("#102A43"), 2.5)

    # 3. Tiang Listrik & Kabel Melengkung Pixel Art (persis referensi download 29!)
    var pole_span := 520.0
    var pole_base := -fposmod(scroll_offset * 0.25, pole_span)
    for i in range(-1, 5):
        var px := pole_base + float(i) * pole_span
        draw_rect(Rect2(Vector2(px - 5, 165), Vector2(10, 220)), Color("#2B3D54"), true)
        draw_rect(Rect2(Vector2(px - 26, 178), Vector2(52, 6)), Color("#2B3D54"), true)
        draw_rect(Rect2(Vector2(px - 18, 196), Vector2(36, 5)), Color("#2B3D54"), true)
        # Insulator putih kecil
        for ix in [-22, -12, 12, 22]:
            draw_rect(Rect2(Vector2(px + float(ix) - 2, 173), Vector2(4, 5)), Color("#E8F1F8"), true)
        # Kabel listrik melengkung ke tiang berikutnya
        var nx := px + pole_span
        for seg in range(10):
            var t0 := float(seg) / 10.0
            var t1 := float(seg + 1) / 10.0
            var x0 := lerpf(px, nx, t0)
            var x1 := lerpf(px, nx, t1)
            var y0 := 180.0 + sin(t0 * PI) * 34.0
            var y1 := 180.0 + sin(t1 * PI) * 34.0
            draw_line(Vector2(x0, y0), Vector2(x1, y1), Color("#132030"), 2.0)
            draw_line(Vector2(x0, y0 + 20.0), Vector2(x1, y1 + 20.0), Color("#1B2D42"), 1.5)

    # 4. Deretan Toko Pasar Ikan Jalanan Jepang Pixel Art (scroll parallax 0.55x)
    var block_w := 980.0
    var base_x := -fposmod(scroll_offset * 0.55, block_w)
    for rep in range(3):
        var sx := base_x + float(rep) * block_w - block_w
        if sx + block_w < -60.0 or sx > 1340.0:
            continue
        _draw_shop_corner_pink(sx)
        _draw_shop_tamimaru_yellow(sx + 180.0)
        _draw_shop_minato_teal(sx + 600.0)

    # 5. Lapisan warna suasana waktu (Senja/Malam) di atas bangunan
    if shadow_tint.a > 0.01:
        draw_rect(Rect2(Vector2(0, 210), Vector2(1280, 355)), shadow_tint, true)

func _draw_shop_corner_pink(x: float) -> void:
    # Kedai pojok kiri: papan mint-hijau & tenda pink-koral
    var y_bot := 565.0
    draw_rect(Rect2(Vector2(x, 300), Vector2(176, y_bot - 300)), Color("#3B332E"), true)
    # Papan nama mint
    draw_rect(Rect2(Vector2(x + 8, 286), Vector2(118, 62)), Color("#9FD3B8"), true)
    draw_rect(Rect2(Vector2(x + 8, 286), Vector2(118, 62)), Color("#1C252C"), false, 3.0)
    draw_rect(Rect2(Vector2(x + 28, 300), Vector2(16, 30)), Color("#1D2D35"), true)
    draw_rect(Rect2(Vector2(x + 56, 304), Vector2(52, 8)), Color("#1D2D35"), true)
    draw_rect(Rect2(Vector2(x + 56, 320), Vector2(40, 8)), Color("#1D2D35"), true)
    # Tenda pink miring
    draw_rect(Rect2(Vector2(x - 4, 366), Vector2(178, 30)), Color("#D66874"), true)
    draw_rect(Rect2(Vector2(x - 4, 392), Vector2(178, 8)), Color("#A84652"), true)
    # Jendela hangat & meja depan
    var win_col := Color("#FFE082") if is_night_lights else Color("#1D242B")
    draw_rect(Rect2(Vector2(x + 20, 412), Vector2(130, 96)), win_col, true)
    draw_rect(Rect2(Vector2(x + 14, 514), Vector2(46, 51)), Color("#6B4C3B"), true)

func _draw_shop_tamimaru_yellow(x: float) -> void:
    # Kedai Ikan "No.8 TAMIMARU": papan putih-oranye, tenda kuning cerah, tirai noren, papan menu!
    var y_bot := 565.0
    # Rangka atas & bangunan
    draw_rect(Rect2(Vector2(x, 232), Vector2(414, y_bot - 232)), Color("#23272E"), true)
    # Papan nama besar putih-oranye-merah
    draw_rect(Rect2(Vector2(x + 6, 242), Vector2(402, 102)), Color("#F7F5F0"), true)
    draw_rect(Rect2(Vector2(x + 6, 242), Vector2(402, 102)), Color("#1B2028"), false, 4.0)
    # Kotak logo oranye kiri
    draw_rect(Rect2(Vector2(x + 18, 254), Vector2(96, 78)), Color("#F27F1B"), true)
    draw_rect(Rect2(Vector2(x + 30, 266), Vector2(72, 12)), Color("#FFF8E8"), true)
    draw_rect(Rect2(Vector2(x + 36, 286), Vector2(60, 12)), Color("#FFF8E8"), true)
    draw_rect(Rect2(Vector2(x + 28, 306), Vector2(76, 12)), Color("#FFF8E8"), true)
    # Strip teks merah "No.8 TAMIMARU"
    draw_rect(Rect2(Vector2(x + 128, 254), Vector2(264, 14)), Color("#2A3B4C"), true)
    draw_rect(Rect2(Vector2(x + 128, 276), Vector2(264, 28)), Color("#E84A27"), true)
    for tx in range(138, 382, 18):
        draw_rect(Rect2(Vector2(x + float(tx), 284), Vector2(10, 12)), Color("#FFF8EE"), true)
    draw_rect(Rect2(Vector2(x + 148, 314), Vector2(224, 14)), Color("#3FA34D"), true)

    # Atap Tenda Kuning Cerah bergaris (persis referensi!)
    draw_rect(Rect2(Vector2(x - 6, 354), Vector2(426, 38)), Color("#F7C631"), true)
    for i in range(0, 420, 28):
        draw_rect(Rect2(Vector2(x - 4 + float(i), 354), Vector2(14, 34)), Color("#FFE066"), true)
    draw_rect(Rect2(Vector2(x - 6, 386), Vector2(426, 8)), Color("#C98A14"), true)
    draw_rect(Rect2(Vector2(x - 6, 354), Vector2(426, 40)), Color("#1B2028"), false, 3.0)

    # Interior gelap hangat + tirai noren krem + lampu pendar saat malam
    var inner_col := Color("#3D3024") if is_night_lights else Color("#191D24")
    draw_rect(Rect2(Vector2(x + 16, 396), Vector2(382, 169)), inner_col, true)
    if glow_alpha > 0.1:
        draw_circle(Vector2(x + 205, 445), 95.0, Color(1.0, 0.84, 0.42, 0.20 * glow_alpha))

    # Tirai Noren menggantung di pintu kedai
    for ni in range(4):
        var nx := x + 24.0 + float(ni) * 34.0
        draw_rect(Rect2(Vector2(nx, 398), Vector2(28, 38)), Color("#E6DFC5"), true)
        draw_rect(Rect2(Vector2(nx + 8, 408), Vector2(12, 16)), Color("#2B2D42"), true)

    # Kaca jendela kanan dengan poster menu kuning
    draw_rect(Rect2(Vector2(x + 258, 402), Vector2(130, 118)), Color("#2A3442"), true)
    draw_rect(Rect2(Vector2(x + 268, 412), Vector2(26, 34)), Color("#F7D060"), true)
    draw_rect(Rect2(Vector2(Vector2(x + 302, 412).x, 412), Vector2(26, 34)), Color("#FFF3D6"), true)
    draw_rect(Rect2(Vector2(x + 336, 412), Vector2(26, 34)), Color("#F7D060"), true)

    # Papan tulis menu A-frame & bangku kecil di depan kedai
    draw_rect(Rect2(Vector2(x + 36, 488), Vector2(42, 66)), Color("#243442"), true)
    draw_rect(Rect2(Vector2(x + 36, 488), Vector2(42, 66)), Color("#C9966B"), false, 4.0)
    draw_rect(Rect2(Vector2(x + 114, 520), Vector2(28, 45)), Color("#D8E2EC"), true)

func _draw_shop_minato_teal(x: float) -> void:
    # Toko Sebelah: papan merah-putih, tenda hijau tosca, & VENDING MACHINE MERAH ikonik!
    var y_bot := 565.0
    draw_rect(Rect2(Vector2(x, 240), Vector2(374, y_bot - 240)), Color("#20262E"), true)

    # Papan nama atas merah-putih
    draw_rect(Rect2(Vector2(x + 6, 244), Vector2(362, 98)), Color("#F7F5F0"), true)
    draw_rect(Rect2(Vector2(x + 6, 244), Vector2(362, 98)), Color("#1B2028"), false, 4.0)
    draw_rect(Rect2(Vector2(x + 14, 252), Vector2(142, 82)), Color("#D92B2B"), true)
    # Gelombang putih khas logo minuman
    draw_line(Vector2(x + 24, 294), Vector2(x + 146, 286), Color("#FFFFFF"), 6.0)
    draw_line(Vector2(x + 28, 306), Vector2(x + 142, 300), Color("#FFFFFF"), 4.0)
    # Tulisan biru-hijau besar di sisi kanan papan
    for gx in range(172, 352, 26):
        draw_rect(Rect2(Vector2(x + float(gx), 282), Vector2(18, 42)), Color("#1A5E63"), true)
    draw_rect(Rect2(Vector2(x + 172, 260), Vector2(180, 12)), Color("#5C8591"), true)

    # Tenda Hijau Tosca cerah (persis referensi!)
    draw_rect(Rect2(Vector2(x - 4, 360), Vector2(382, 36)), Color("#18A88C"), true)
    for i in range(0, 376, 30):
        draw_rect(Rect2(Vector2(x - 2 + float(i), 360), Vector2(14, 32)), Color("#2EC4A6"), true)
    draw_rect(Rect2(Vector2(x - 4, 390), Vector2(382, 8)), Color("#0F6E5B"), true)
    draw_rect(Rect2(Vector2(x - 4, 360), Vector2(382, 38)), Color("#1B2028"), false, 3.0)

    # VENDING MACHINE MERAH MENYALA (ikon dari gambar referensi!)
    var vm_x := x + 16.0
    var vm_y := 406.0
    if glow_alpha > 0.1:
        draw_circle(Vector2(vm_x + 48, vm_y + 62), 78.0, Color(0.82, 0.96, 1.0, 0.22 * glow_alpha))
    draw_rect(Rect2(Vector2(vm_x, vm_y), Vector2(96, 159)), Color("#D92626"), true)
    draw_rect(Rect2(Vector2(vm_x, vm_y), Vector2(96, 159)), Color("#1B2028"), false, 3.5)
    # Etalase minuman bercahaya putih-biru
    draw_rect(Rect2(Vector2(vm_x + 10, vm_y + 12), Vector2(76, 72)), Color("#EBF8FF"), true)
    var can_cols := [Color("#FF595E"), Color("#1982C4"), Color("#8AC926"), Color("#FFCA3A")]
    for row in range(3):
        for col_i in range(6):
            var cx := vm_x + 16.0 + float(col_i) * 11.0
            var cy := vm_y + 20.0 + float(row) * 20.0
            draw_rect(Rect2(Vector2(cx, cy), Vector2(7, 13)), can_cols[(row + col_i) % can_cols.size()], true)
    # Slot ambil kaleng bawah
    draw_rect(Rect2(Vector2(vm_x + 14, vm_y + 114), Vector2(68, 28)), Color("#22262E"), true)

    # Box pendingin abu-abu & tempat sampah di samping vending machine
    draw_rect(Rect2(Vector2(x + 126, 480), Vector2(72, 85)), Color("#5C6B73"), true)
    draw_rect(Rect2(Vector2(x + 126, 480), Vector2(72, 85)), Color("#1B2028"), false, 3.0)
    # Spanduk bendera biru vertikal di pojok kanan
    draw_rect(Rect2(Vector2(x + 318, 418), Vector2(46, 134)), Color("#1E6FD9"), true)
    draw_rect(Rect2(Vector2(x + 328, 434), Vector2(26, 16)), Color("#FFFFFF"), true)
    draw_rect(Rect2(Vector2(x + 328, 464), Vector2(26, 16)), Color("#FFE066"), true)
