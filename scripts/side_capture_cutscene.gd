extends Node2D

signal cutscene_finished

var rina_x: float = 120.0
var rina_y: float = 532.0
var cage_x: float = 890.0
var cage_y: float = 515.0

var cat_node: Node2D
var stage: int = 0 # 0=lari ke Donat, 1=angkat, 2=bawa ke kandang, 3=kunci, 4=selesai
var stage_t: float = 0.0
var anim_t: float = 0.0
var carrying: bool = false
var cage_locked: bool = false

var bubble_panel: Panel
var bubble_lbl: Label

func start_sequence(start_x: float, target_cat: Node2D, ground_y: float) -> void:
    z_index = 12
    rina_x = start_x
    rina_y = ground_y - 34.0
    cat_node = target_cat
    cage_x = clampf(cat_node.position.x + 280.0, 560.0, 1080.0)
    cage_y = ground_y - 42.0
    stage = 0
    _build_bubble()
    _set_bubble("Kak Rina: Berhenti, Donat! Ketangkap kamu!")
    SoundManager.speak_dialog("Berhenti Donat! Akhirnya ketangkap juga!", 1.25, 1.08)

func _build_bubble() -> void:
    bubble_panel = Panel.new()
    bubble_panel.size = Vector2(330, 44)
    bubble_panel.z_index = 16
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#FFF8EE")
    sb.border_color = Color("#FF8FAB")
    sb.border_width_left = 3
    sb.border_width_top = 3
    sb.border_width_right = 3
    sb.border_width_bottom = 3
    sb.corner_radius_top_left = 18
    sb.corner_radius_top_right = 18
    sb.corner_radius_bottom_left = 18
    sb.corner_radius_bottom_right = 18
    bubble_panel.add_theme_stylebox_override("panel", sb)
    add_child(bubble_panel)

    bubble_lbl = Label.new()
    bubble_lbl.size = Vector2(330, 44)
    bubble_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    bubble_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    bubble_lbl.add_theme_font_size_override("font_size", 14)
    bubble_lbl.add_theme_color_override("font_color", Color("#2B1B12"))
    bubble_panel.add_child(bubble_lbl)

func _set_bubble(txt: String) -> void:
    if bubble_lbl != null:
        bubble_lbl.text = txt

func _process(delta: float) -> void:
    anim_t += delta * 12.0

    if bubble_panel != null:
        bubble_panel.position = Vector2(clampf(rina_x - 165.0, 20.0, 930.0), rina_y - 128.0)

    if stage == 0:
        var target_x := cat_node.position.x - 36.0
        rina_x = move_toward(rina_x, target_x, 310.0 * delta)
        if absf(rina_x - target_x) < 4.0:
            stage = 1
            stage_t = 0.55
            carrying = true
            cat_node.set("is_captured", true)
            cat_node.set("is_rolling", false)
            cat_node.z_index = 14
            SoundManager.play_meow()
            _set_bubble("Kak Rina: Sini digendong! Masuk kandang ya!")
            SoundManager.speak_dialog("Sini digendong Kak Rina! Ayo masuk kandang, Donat!", 1.25, 1.05)

    elif stage == 1:
        stage_t -= delta
        _update_carried_cat()
        if stage_t <= 0.0:
            stage = 2

    elif stage == 2:
        var stop_x := cage_x - 68.0
        rina_x = move_toward(rina_x, stop_x, 220.0 * delta)
        _update_carried_cat()
        if absf(rina_x - stop_x) < 4.0:
            stage = 3
            stage_t = 1.05
            carrying = false
            cage_locked = true
            cat_node.position = Vector2(cage_x, cage_y + 8.0)
            cat_node.z_index = 11
            SoundManager.play_cage_lock()
            SoundManager.play_meow()
            _set_bubble("Kak Rina: Nah, istirahat dulu di kandang!")

    elif stage == 3:
        rina_x = move_toward(rina_x, cage_x - 115.0, 80.0 * delta)
        stage_t -= delta
        if stage_t <= 0.0:
            stage = 4
            emit_signal("cutscene_finished")

    queue_redraw()

func _update_carried_cat() -> void:
    if cat_node == null:
        return
    var bob := sin(anim_t) * 4.0
    cat_node.position = Vector2(rina_x + 28.0, rina_y - 18.0 + bob)

func _draw() -> void:
    # 1. Gambar Kandang Donat di pinggir pasar (tampak samping)
    var cx := cage_x
    var cy := cage_y
    var outline := Color("#2B1B12")
    var bar_col := Color("#5C6B8A")

    # Alas & latar dalam kandang
    draw_rect(Rect2(Vector2(cx - 56, cy - 42), Vector2(112, 84)), Color("#DCE7F5"), true)
    # Bantal pink empuk di dalam kandang
    draw_set_transform(Vector2(cx, cy + 28), 0.0, Vector2(1.4, 0.5))
    draw_circle(Vector2.ZERO, 28.0, Color("#FFCCD5"))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    # Atap kandang & papan nama DONAT
    draw_rect(Rect2(Vector2(cx - 60, cy - 48), Vector2(120, 12)), bar_col, true)
    draw_rect(Rect2(Vector2(cx - 60, cy - 48), Vector2(120, 12)), outline, false, 2.5)
    draw_rect(Rect2(Vector2(cx - 42, cy - 66), Vector2(84, 20)), Color("#FFE066"), true)
    draw_rect(Rect2(Vector2(cx - 42, cy - 66), Vector2(84, 20)), outline, false, 2.0)

    # Bingkai luar & jeruji depan (tertutup gembok saat Donat masuk!)
    draw_rect(Rect2(Vector2(cx - 56, cy - 42), Vector2(112, 84)), outline, false, 4.0)
    if cage_locked:
        for bx in range(int(cx - 42), int(cx + 46), 16):
            draw_line(Vector2(bx, cy - 40), Vector2(bx, cy + 40), bar_col, 3.5)
        draw_line(Vector2(cx - 54, cy), Vector2(cx + 54, cy), bar_col, 3.0)
        # Gembok emas
        draw_arc(Vector2(cx, cy - 4), 7.0, PI, TAU, 10, Color("#FFD43B"), 3.0)
        draw_rect(Rect2(Vector2(cx - 9, cy - 4), Vector2(18, 16)), Color("#FAB005"), true)
        draw_rect(Rect2(Vector2(cx - 9, cy - 4), Vector2(18, 16)), outline, false, 2.0)

    # 2. Gambar Kak Rina (tampak samping, cepol lucu + baju pastel!)
    _draw_rina_side(Vector2(rina_x, rina_y))

func _draw_rina_side(pos: Vector2) -> void:
    var outline := Color("#2B1B12")
    var skin := Color("#FFD6B0")
    var hair := Color("#4A2C2A")
    var shirt := Color("#74C0FC")
    var pants := Color("#3B5BDB")

    var leg_sw := sin(anim_t) * 12.0 if (stage == 0 or stage == 2) else 0.0

    # Kaki berjalan
    draw_line(pos + Vector2(-4, 12), pos + Vector2(-6 + leg_sw, 34), outline, 11.0, true)
    draw_line(pos + Vector2(-4, 12), pos + Vector2(-6 + leg_sw, 34), pants, 7.0, true)
    draw_line(pos + Vector2(6, 12), pos + Vector2(6 - leg_sw, 34), outline, 11.0, true)
    draw_line(pos + Vector2(6, 12), pos + Vector2(6 - leg_sw, 34), pants, 7.0, true)

    # Badan piyama pastel
    var body := Rect2(pos + Vector2(-15, -24), Vector2(30, 40))
    draw_rect(body, shirt, true)
    draw_rect(body, outline, false, 3.0)

    # Kepala, rambut cepol & pita pink
    var head := pos + Vector2(2, -44)
    draw_circle(head + Vector2(-18, -4), 9.5, outline)
    draw_circle(head + Vector2(-18, -4), 7.5, hair)
    draw_circle(head + Vector2(-12, -8), 5.0, Color("#FF8FAB"))
    draw_circle(head, 17.5, outline)
    draw_circle(head, 15.0, skin)
    draw_arc(head, 15.5, PI * 0.75, PI * 2.05, 16, hair, 8.0)
    # Mata & pipi
    draw_circle(head + Vector2(8, -2), 2.5, outline)
    draw_circle(head + Vector2(6, 4), 3.2, Color(1.0, 0.56, 0.72, 0.65))

    # Lengan menggendong ke depan
    var arm_end := pos + (Vector2(30, -14) if carrying else Vector2(18, -2))
    draw_line(pos + Vector2(4, -14), arm_end, outline, 11.0, true)
    draw_line(pos + Vector2(4, -14), arm_end, shirt, 7.0, true)
    draw_circle(arm_end, 5.5, skin)
