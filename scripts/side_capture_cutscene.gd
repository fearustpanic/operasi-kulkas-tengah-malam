extends Node2D

signal cutscene_finished

var rina_x: float = 120.0
var rina_y: float = 532.0
var cage_x: float = 890.0
var cage_y: float = 515.0

var cat_node: Node2D
var stage: int = 0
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
    bubble_panel.size = Vector2(340, 46)
    bubble_panel.z_index = 16
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#FFF8EE")
    sb.border_color = Color("#FF8FAB")
    sb.border_width_left = 3
    sb.border_width_top = 3
    sb.border_width_right = 3
    sb.border_width_bottom = 3
    sb.corner_radius_top_left = 22
    sb.corner_radius_top_right = 22
    sb.corner_radius_bottom_left = 22
    sb.corner_radius_bottom_right = 22
    bubble_panel.add_theme_stylebox_override("panel", sb)
    add_child(bubble_panel)

    bubble_lbl = Label.new()
    bubble_lbl.size = Vector2(340, 46)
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
        bubble_panel.position = Vector2(clampf(rina_x - 170.0, 20.0, 920.0), rina_y - 130.0)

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
        var stop_x := cage_x - 74.0
        rina_x = move_toward(rina_x, stop_x, 220.0 * delta)
        _update_carried_cat()
        if absf(rina_x - stop_x) < 4.0:
            stage = 3
            stage_t = 1.05
            carrying = false
            cage_locked = true
            cat_node.position = Vector2(cage_x, cage_y + 10.0)
            cat_node.z_index = 11
            SoundManager.play_cage_lock()
            SoundManager.play_meow()
            _set_bubble("Kak Rina: Nah, istirahat dulu di kandang!")

    elif stage == 3:
        rina_x = move_toward(rina_x, cage_x - 120.0, 80.0 * delta)
        stage_t -= delta
        if stage_t <= 0.0:
            stage = 4
            emit_signal("cutscene_finished")

    queue_redraw()

func _update_carried_cat() -> void:
    if cat_node == null:
        return
    var bob := sin(anim_t) * 4.0
    cat_node.position = Vector2(rina_x + 30.0, rina_y - 18.0 + bob)

func _draw() -> void:
    var cx := cage_x
    var cy := cage_y
    var outline := Color("#24150E")
    var bar_col := Color("#5C6B8A")

    # Kandang berkubah bulat lucu (bukan kotak kaku!)
    draw_circle(Vector2(cx, cy - 6), 54.0, outline)
    draw_circle(Vector2(cx, cy - 6), 50.0, Color("#DCE7F5"))
    draw_rect(Rect2(Vector2(cx - 54, cy - 6), Vector2(108, 48)), Color("#DCE7F5"), true)
    # Bantal pink empuk di alas kandang
    draw_set_transform(Vector2(cx, cy + 30), 0.0, Vector2(1.4, 0.48))
    draw_circle(Vector2.ZERO, 28.0, Color("#FFCCD5"))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    # Pegangan atap kandang melengkung & alas bulat
    draw_arc(Vector2(cx, cy - 56), 16.0, PI, TAU, 14, outline, 6.0)
    draw_line(Vector2(cx - 56, cy + 42), Vector2(cx + 56, cy + 42), outline, 8.0, true)
    draw_line(Vector2(cx - 52, cy + 42), Vector2(cx + 52, cy + 42), bar_col, 4.0, true)

    if cage_locked:
        for bx in [-32.0, -16.0, 0.0, 16.0, 32.0]:
            var top_y := cy - sqrt(maxf(0.0, 2400.0 - bx * bx)) - 4.0
            draw_line(Vector2(cx + bx, top_y), Vector2(cx + bx, cy + 40), bar_col, 3.5, true)
        draw_line(Vector2(cx - 50, cy + 4), Vector2(cx + 50, cy + 4), bar_col, 3.0, true)
        draw_arc(Vector2(cx, cy - 2), 7.0, PI, TAU, 10, Color("#FFD43B"), 3.0)
        draw_circle(Vector2(cx, cy + 7), 10.0, outline)
        draw_circle(Vector2(cx, cy + 7), 7.8, Color("#FAB005"))

    _draw_rina_side(Vector2(rina_x, rina_y))

func _draw_rina_side(pos: Vector2) -> void:
    var outline := Color("#24150E")
    var skin := Color("#FFD6B0")
    var hair := Color("#4A2C2A")
    var shirt := Color("#74C0FC")
    var pants := Color("#3B5BDB")

    var leg_sw := sin(anim_t) * 12.0 if (stage == 0 or stage == 2) else 0.0
    draw_line(pos + Vector2(-4, 12), pos + Vector2(-6 + leg_sw, 34), outline, 12.0, true)
    draw_line(pos + Vector2(-4, 12), pos + Vector2(-6 + leg_sw, 34), pants, 7.5, true)
    draw_line(pos + Vector2(6, 12), pos + Vector2(6 - leg_sw, 34), outline, 12.0, true)
    draw_line(pos + Vector2(6, 12), pos + Vector2(6 - leg_sw, 34), pants, 7.5, true)

    # Badan kapsul bulat (bukan persegi!)
    draw_line(pos + Vector2(0, -14), pos + Vector2(0, 8), outline, 34.0, true)
    draw_line(pos + Vector2(0, -14), pos + Vector2(0, 8), shirt, 28.0, true)

    var head := pos + Vector2(2, -44)
    draw_circle(head + Vector2(-18, -4), 9.5, outline)
    draw_circle(head + Vector2(-18, -4), 7.5, hair)
    draw_circle(head + Vector2(-12, -8), 5.0, Color("#FF8FAB"))
    draw_circle(head, 17.5, outline)
    draw_circle(head, 15.0, skin)
    draw_arc(head, 15.5, PI * 0.75, PI * 2.05, 16, hair, 8.0)
    draw_circle(head + Vector2(8, -2), 2.5, outline)
    draw_circle(head + Vector2(6, 4), 3.2, Color(1.0, 0.56, 0.72, 0.65))

    var arm_end := pos + (Vector2(30, -14) if carrying else Vector2(18, -2))
    draw_line(pos + Vector2(4, -14), arm_end, outline, 11.0, true)
    draw_line(pos + Vector2(4, -14), arm_end, shirt, 7.0, true)
    draw_circle(arm_end, 5.5, skin)
