extends Node2D

const SheetLoader = preload("res://scripts/sprite_sheet_loader.gd")

var bg_tex: Texture2D = null
var scroll_offset: float = 0.0
var anim_t: float = 0.0
var time_period: String = "Siang"
var clock_text: String = "12:00"
var is_night_lights: bool = false

var bg_tint := Color("#FFFFFF")
var night_overlay := Color(0, 0, 0, 0.0)
var lamp_glow: float = 0.0
var stars: Array[Vector3] = []

func _ready() -> void:
    z_index = -10
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    bg_tex = SheetLoader.load_single_texture("market_bg")
    _update_device_time()

    for i in range(40):
        stars.append(Vector3(randf_range(20.0, 1260.0), randf_range(12.0, 175.0), randf_range(0.0, TAU)))

func has_custom_bg() -> bool:
    return bg_tex != null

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
        bg_tint = Color("#FFF4E0")
        night_overlay = Color(1.0, 0.88, 0.68, 0.06)
        is_night_lights = false
        lamp_glow = 0.15
    elif hr >= 11 and hr < 15:
        time_period = "Siang"
        bg_tint = Color("#F5F7FA")
        night_overlay = Color(0, 0, 0, 0.0)
        is_night_lights = false
        lamp_glow = 0.0
    elif hr >= 15 and hr < 18:
        time_period = "Senja"
        bg_tint = Color("#F5B895")
        night_overlay = Color(0.32, 0.14, 0.24, 0.16)
        is_night_lights = true
        lamp_glow = 0.65
    else:
        time_period = "Malam"
        # Nuansa malam yang lembut dan estetik (latar sedikit teduh agar Donat & rintangan menonjol!)
        bg_tint = Color("#738EC2")
        night_overlay = Color(0.06, 0.10, 0.24, 0.24)
        is_night_lights = true
        lamp_glow = 1.0

func _draw() -> void:
    if bg_tex != null:
        # Scroll 1.0x agar trotoar & jalan aspal menyatu presisi dengan langkah kaki Donat dan rintangan!
        var tile_w: float = 1280.0
        var base_x: float = -fposmod(scroll_offset, tile_w)
        for rep in range(3):
            var x: float = base_x + float(rep - 1) * tile_w
            if x + tile_w < -20.0 or x > 1300.0:
                continue
            draw_texture_rect(bg_tex, Rect2(Vector2(x, 0.0), Vector2(tile_w, 720.0)), false, bg_tint)

        if night_overlay.a > 0.01:
            draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), night_overlay, true)

        # Bintang berkedip lembut di area langit saat malam/senja + pendar hangat lampu lentera
        if is_night_lights:
            for s in stars:
                var tw := 0.35 + 0.65 * absf(sin(anim_t * 2.2 + s.z))
                draw_rect(Rect2(Vector2(s.x, s.y), Vector2(3, 3)), Color(1.0, 0.96, 0.78, tw * 0.75 * lamp_glow), true)
            for rep in range(3):
                var x: float = base_x + float(rep - 1) * tile_w
                if x + tile_w < -20.0 or x > 1300.0:
                    continue
                _draw_soft_lamp(Vector2(x + 90.0, 462.0), 44.0)
                _draw_soft_lamp(Vector2(x + 405.0, 462.0), 44.0)
                _draw_soft_lamp(Vector2(x + 792.0, 505.0), 58.0)
                _draw_soft_lamp(Vector2(x + 1188.0, 460.0), 44.0)
    else:
        draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("#1B365D"), true)

func _draw_soft_lamp(center: Vector2, rad: float) -> void:
    # Pendar berlapis sangat lembut (tanpa pinggiran lingkaran kaku!)
    draw_circle(center, rad, Color(1.0, 0.85, 0.42, 0.08 * lamp_glow))
    draw_circle(center, rad * 0.62, Color(1.0, 0.90, 0.55, 0.14 * lamp_glow))
    draw_circle(center, rad * 0.30, Color(1.0, 0.95, 0.72, 0.22 * lamp_glow))
