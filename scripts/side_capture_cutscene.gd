extends Node2D

signal cutscene_finished

const PixelSprites = preload("res://scripts/pixel_sprites.gd")

var rina_x: float = 110.0
var merchant_x: float = 55.0
var char_y: float = 532.0
var cage_x: float = 920.0
var cage_y: float = 516.0

var cat_node: Node2D
var fish_textures: Dictionary = {}
var merchant_holds_red: bool = false
var merchant_holds_blue: bool = true

# 0=lari ke Donat, 1=pedagang tukar ikan merah->biru, 2=Kak Rina angkat, 3=bawa ke kandang, 4=kunci, 5=selesai
var stage: int = 0
var stage_t: float = 0.0
var anim_t: float = 0.0
var carrying: bool = false
var cage_locked: bool = false

var bubble_panel: Panel
var bubble_lbl: Label

func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    fish_textures = PixelSprites.make_fish_textures()

func start_sequence(start_x: float, target_cat: Node2D, ground_y: float) -> void:
    z_index = 12
    rina_x = start_x
    merchant_x = start_x - 54.0
    char_y = ground_y - 34.0
    cat_node = target_cat
    cage_x = clampf(cat_node.position.x + 290.0, 620.0, 1080.0)
    cage_y = ground_y - 44.0
    stage = 0
    _build_bubble()
    _set_bubble("Pak Pedagang: Woi! Ikan merah mahal itu!")
    SoundManager.speak_dialog("Woi! Balikin ikan merah mahal itu, kucing gembul!", 0.92, 1.08)

func _build_bubble() -> void:
    bubble_panel = Panel.new()
    bubble_panel.size = Vector2(390, 46)
    bubble_panel.z_index = 16
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color("#FFF8EE")
    sb.border_color = Color("#200B38")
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
    bubble_lbl.size = Vector2(390, 46)
    bubble_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    bubble_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    bubble_lbl.add_theme_font_size_override("font_size", 14)
    bubble_lbl.add_theme_color_override("font_color", Color("#200B38"))
    bubble_panel.add_child(bubble_lbl)

func _set_bubble(txt: String) -> void:
    if bubble_lbl != null:
        bubble_lbl.text = txt

func _process(delta: float) -> void:
    anim_t += delta * 12.0

    var focus_x := merchant_x if stage <= 1 else rina_x
    if bubble_panel != null:
        bubble_panel.position = Vector2(clampf(focus_x - 195.0, 20.0, 870.0), char_y - 132.0)

    if stage == 0:
        # Pak Pedagang & Kak Rina lari menghampiri Donat
        var m_target := cat_node.position.x - 42.0
        var r_target := cat_node.position.x - 94.0
        merchant_x = move_toward(merchant_x, m_target, 320.0 * delta)
        rina_x = move_toward(rina_x, r_target, 300.0 * delta)
        if absf(merchant_x - m_target) < 4.0:
            stage = 1
            stage_t = 1.45
            cat_node.set("is_captured", true)
            cat_node.set("is_rolling", false)
            # TUKAR IKAN! Ikan merah mahal diambil pedagang, Donat dikasih ikan biru murah!
            merchant_holds_red = true
            merchant_holds_blue = false
            cat_node.call("set_carried_fish", "blue")
            SoundManager.play_tick()
            SoundManager.play_meow()
            _set_bubble("Pak Pedagang: Tukar ikan biru murah aja! Ini mahal!")
            SoundManager.speak_dialog("Ini ikan merah mahal! Nih, tukar dengan ikan biru yang murah saja!", 0.92, 1.05)

    elif stage == 1:
        # Tunggu sebentar agar pemain melihat jelas pertukaran Ikan Merah -> Ikan Biru
        stage_t -= delta
        if stage_t <= 0.0:
            stage = 2
            stage_t = 0.65

    elif stage == 2:
        # Pak Pedagang mundur puas memegang ikan merahnya, Kak Rina maju menggendong Donat!
        merchant_x = move_toward(merchant_x, cat_node.position.x - 135.0, 160.0 * delta)
        var r_grab := cat_node.position.x - 36.0
        rina_x = move_toward(rina_x, r_grab, 250.0 * delta)
        if absf(rina_x - r_grab) < 4.0 and not carrying:
            carrying = true
            cat_node.z_index = 14
            SoundManager.play_meow()
            _set_bubble("Kak Rina: Duh Donat! Sini digendong masuk kandang!")
            SoundManager.speak_dialog("Aduh Donat! Sini digendong Kak Rina masuk kandang!", 1.25, 1.05)
        if carrying:
            _update_carried_cat()
            stage_t -= delta
            if stage_t <= 0.0:
                stage = 3

    elif stage == 3:
        var stop_x := cage_x - 74.0
        rina_x = move_toward(rina_x, stop_x, 225.0 * delta)
        _update_carried_cat()
        if absf(rina_x - stop_x) < 4.0:
            stage = 4
            stage_t = 1.05
            carrying = false
            cage_locked = true
            cat_node.position = Vector2(cage_x, cage_y + 10.0)
            cat_node.z_index = 11
            SoundManager.play_cage_lock()
            SoundManager.play_meow()
            _set_bubble("Kak Rina: Makan ikan birunya di kandang dulu ya!")

    elif stage == 4:
        rina_x = move_toward(rina_x, cage_x - 124.0, 85.0 * delta)
        stage_t -= delta
        if stage_t <= 0.0:
            stage = 5
            emit_signal("cutscene_finished")

    queue_redraw()

func _update_carried_cat() -> void:
    if cat_node == null:
        return
    var bob := sin(anim_t) * 3.5
    cat_node.position = Vector2(rina_x + 34.0, char_y - 20.0 + bob)

func _draw() -> void:
    var outline := Color("#200B38")
    _draw_cage(outline)
    _draw_merchant_side(Vector2(merchant_x, char_y), outline)
    _draw_rina_side(Vector2(rina_x, char_y), outline)

func _draw_cage(outline: Color) -> void:
    var cx := cage_x
    var cy := cage_y
    var bar_col := Color("#5C6B8A")
    draw_rect(Rect2(Vector2(cx - 56, cy - 42), Vector2(112, 84)), Color("#DCE7F5"), true)
    draw_rect(Rect2(Vector2(cx - 42, cy + 20), Vector2(84, 18)), Color("#FFCCD5"), true)
    draw_rect(Rect2(Vector2(cx - 60, cy - 48), Vector2(120, 12)), bar_col, true)
    draw_rect(Rect2(Vector2(cx - 60, cy - 48), Vector2(120, 12)), outline, false, 3.0)
    draw_rect(Rect2(Vector2(cx - 56, cy - 42), Vector2(112, 84)), outline, false, 4.0)
    if cage_locked:
        for bx in range(int(cx - 42), int(cx + 46), 16):
            draw_line(Vector2(bx, cy - 40), Vector2(bx, cy + 40), bar_col, 3.5)
        draw_line(Vector2(cx - 54, cy), Vector2(cx + 54, cy), bar_col, 3.0)
        draw_rect(Rect2(Vector2(cx - 9, cy - 4), Vector2(18, 16)), Color("#FAB005"), true)
        draw_rect(Rect2(Vector2(cx - 9, cy - 4), Vector2(18, 16)), outline, false, 2.5)

func _draw_merchant_side(pos: Vector2, outline: Color) -> void:
    var moving := (stage == 0 or stage == 2)
    var sw := sin(anim_t) * 12.0 if moving else 0.0
    # Kaki & celemek pedagang ikan
    draw_line(pos + Vector2(-4, 12), pos + Vector2(-6 + sw, 34), outline, 11.0)
    draw_line(pos + Vector2(6, 12), pos + Vector2(6 - sw, 34), outline, 11.0)
    draw_rect(Rect2(pos + Vector2(-15, -24), Vector2(30, 40)), Color("#2B59C3"), true)
    draw_rect(Rect2(pos + Vector2(-12, -16), Vector2(24, 30)), Color("#FFF8EE"), true)
    draw_rect(Rect2(pos + Vector2(-15, -24), Vector2(30, 40)), outline, false, 3.0)
    # Kepala + ikat kepala hachimaki khas penjual ikan pasar Jepang!
    var head := pos + Vector2(2, -42)
    draw_circle(head, 16.5, outline)
    draw_circle(head, 14.0, Color("#F2C094"))
    draw_rect(Rect2(head + Vector2(-15, -12), Vector2(30, 7)), Color("#FFFFFF"), true)
    draw_rect(Rect2(head + Vector2(-15, -12), Vector2(30, 7)), outline, false, 2.0)
    draw_circle(head + Vector2(7, -2), 2.5, outline)

    # Tangan memegang Ikan Biru (sebelum tukar) atau Ikan Merah Mahal (setelah diambil balik!)
    var hand := pos + Vector2(24, -10)
    draw_line(pos + Vector2(6, -12), hand, outline, 9.0)
    draw_line(pos + Vector2(6, -12), hand, Color("#2B59C3"), 5.5)
    if merchant_holds_red:
        draw_texture_rect(fish_textures["red"], Rect2(hand + Vector2(-8, -22), Vector2(56, 24)), false)
    elif merchant_holds_blue:
        draw_texture_rect(fish_textures["blue"], Rect2(hand + Vector2(-6, -16), Vector2(50, 20)), false)

func _draw_rina_side(pos: Vector2, outline: Color) -> void:
    var moving := (stage == 0 or stage == 2 or stage == 3)
    var sw := sin(anim_t) * 12.0 if moving else 0.0
    draw_line(pos + Vector2(-4, 12), pos + Vector2(-6 + sw, 34), outline, 11.0)
    draw_line(pos + Vector2(6, 12), pos + Vector2(6 - sw, 34), outline, 11.0)
    draw_rect(Rect2(pos + Vector2(-14, -22), Vector2(28, 38)), Color("#74C0FC"), true)
    draw_rect(Rect2(pos + Vector2(-14, -22), Vector2(28, 38)), outline, false, 3.0)

    var head := pos + Vector2(2, -42)
    draw_circle(head + Vector2(-16, -4), 8.5, outline)
    draw_circle(head + Vector2(-16, -4), 6.5, Color("#4A2C2A"))
    draw_circle(head + Vector2(-11, -8), 4.5, Color("#FF8FAB"))
    draw_circle(head, 16.5, outline)
    draw_circle(head, 14.0, Color("#FFD6B0"))
    draw_arc(head, 14.5, PI * 0.75, PI * 2.05, 14, Color("#4A2C2A"), 7.5)
    draw_circle(head + Vector2(7, -2), 2.5, outline)
    draw_circle(head + Vector2(5, 4), 3.0, Color(1.0, 0.56, 0.72, 0.65))

    var arm_end := pos + (Vector2(30, -14) if carrying else Vector2(18, -2))
    draw_line(pos + Vector2(4, -14), arm_end, outline, 10.0)
    draw_line(pos + Vector2(4, -14), arm_end, Color("#74C0FC"), 6.5)
