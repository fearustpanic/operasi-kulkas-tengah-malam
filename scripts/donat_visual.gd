extends Node2D

var is_disguised: bool = false
var has_salmon: bool = false
var tail_phase: float = 0.0
var paw_phase: float = 0.0
var blink_timer: float = 2.5
var is_blinking: bool = false

func _process(delta: float) -> void:
    tail_phase += delta * 5.2
    var parent_body := get_parent() as CharacterBody2D
    if parent_body != null and parent_body.velocity.length() > 12.0 and not is_disguised:
        paw_phase += delta * 14.0
    else:
        paw_phase = lerpf(paw_phase, 0.0, 8.0 * delta)

    blink_timer -= delta
    if blink_timer <= 0.0:
        if is_blinking:
            is_blinking = false
            blink_timer = randf_range(2.0, 4.2)
        else:
            is_blinking = true
            blink_timer = 0.14

    queue_redraw()

func set_disguised(state: bool) -> void:
    is_disguised = state
    queue_redraw()

func set_has_salmon(state: bool) -> void:
    has_salmon = state
    queue_redraw()

func _draw() -> void:
    if is_disguised:
        _draw_pillow()
    else:
        _draw_cat()

func _draw_cat() -> void:
    var orange := Color("#FF9F4A")
    var dark_orange := Color("#D97224")
    var cream := Color("#FFF0D9")
    var pink := Color("#FF9EBB")
    var outline := Color("#3D2418")

    draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.18, 0.92))
    draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.22))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    var paw_shift := sin(paw_phase) * 4.5
    draw_circle(Vector2(10 + paw_shift, -17), 5.5, cream)
    draw_circle(Vector2(10 - paw_shift, 17), 5.5, cream)
    draw_circle(Vector2(-12 - paw_shift, -16), 5.5, cream)
    draw_circle(Vector2(-12 + paw_shift, 16), 5.5, cream)

    var tail_tip := Vector2(-35, sin(tail_phase) * 9.0)
    draw_line(Vector2(-20, 0), tail_tip, outline, 11.0, true)
    draw_line(Vector2(-20, 0), tail_tip, dark_orange, 7.5, true)
    draw_circle(tail_tip, 4.5, cream)

    draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.16, 0.98))
    draw_circle(Vector2.ZERO, 26.5, outline)
    draw_circle(Vector2.ZERO, 24.0, orange)
    draw_circle(Vector2(3, 3), 15.0, cream)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    draw_line(Vector2(-11, -18), Vector2(-4, -12), dark_orange, 4.2, true)
    draw_line(Vector2(-17, -11), Vector2(-10, -6), dark_orange, 4.2, true)
    draw_line(Vector2(-14, 14), Vector2(-8, 10), dark_orange, 3.8, true)

    var ear_l := PackedVector2Array([Vector2(6, -18), Vector2(16, -29), Vector2(21, -14)])
    var ear_r := PackedVector2Array([Vector2(6, 18), Vector2(16, 29), Vector2(21, 14)])
    draw_colored_polygon(ear_l, orange)
    draw_colored_polygon(ear_r, orange)
    draw_colored_polygon(PackedVector2Array([Vector2(10, -18), Vector2(16, -24), Vector2(18, -16)]), pink)
    draw_colored_polygon(PackedVector2Array([Vector2(10, 18), Vector2(16, 24), Vector2(18, 16)]), pink)

    draw_circle(Vector2(17, -12), 4.0, Color(1.0, 0.58, 0.72, 0.65))
    draw_circle(Vector2(17, 12), 4.0, Color(1.0, 0.58, 0.72, 0.65))

    if is_blinking:
        draw_line(Vector2(15, -10), Vector2(15, -4), outline, 2.5, true)
        draw_line(Vector2(15, 4), Vector2(15, 10), outline, 2.5, true)
    else:
        draw_circle(Vector2(15, -7), 4.0, outline)
        draw_circle(Vector2(15, 7), 4.0, outline)
        draw_circle(Vector2(16.5, -8.2), 1.4, Color.WHITE)
        draw_circle(Vector2(16.5, 5.8), 1.4, Color.WHITE)

    draw_circle(Vector2(22, 0), 2.8, pink)
    draw_line(Vector2(20, -10), Vector2(26, -15), outline, 1.4, true)
    draw_line(Vector2(20, 10), Vector2(26, 15), outline, 1.4, true)

    if has_salmon:
        var salmon_poly := PackedVector2Array([
            Vector2(24, -9), Vector2(40, -6), Vector2(40, 6), Vector2(24, 9)
        ])
        draw_colored_polygon(salmon_poly, Color("#FF7F6B"))
        draw_line(Vector2(28, -7), Vector2(28, 7), Color("#FFF0E6"), 2.2)
        draw_line(Vector2(34, -6), Vector2(34, 6), Color("#FFF0E6"), 2.2)

func _draw_pillow() -> void:
    # Bantal sofa menggembung (plump cushion) warna peach-pastel & rumbai empuk
    var outline := Color("#6E4B3A")
    var base_col := Color("#F7C8A0")
    var puff_col := Color("#FFE2C4")
    var stripe_col := Color(0.90, 0.56, 0.45, 0.35)
    var pom_col := Color("#FF8FAB")

    # Bayangan lembut bantal di lantai
    draw_set_transform(Vector2(0, 7), 0.0, Vector2(1.25, 0.92))
    draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.24))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    # 4 rumbai sudut empuk (pom-pom)
    for corner in [Vector2(-26, -21), Vector2(26, -21), Vector2(26, 21), Vector2(-26, 21)]:
        draw_circle(corner, 6.2, outline)
        draw_circle(corner, 4.4, pom_col)

    # Siluet bantal menggembung (sisi melengkung keluar, bukan kotak kaku)
    var outer_pts := PackedVector2Array([
        Vector2(-24, -19), Vector2(0, -24), Vector2(24, -19),
        Vector2(29, 0), Vector2(24, 19), Vector2(0, 24),
        Vector2(-24, 19), Vector2(-29, 0)
    ])
    var inner_pts := PackedVector2Array([
        Vector2(-22, -17), Vector2(0, -21.5), Vector2(22, -17),
        Vector2(26.5, 0), Vector2(22, 17), Vector2(0, 21.5),
        Vector2(-22, 17), Vector2(-26.5, 0)
    ])
    draw_colored_polygon(outer_pts, outline)
    draw_colored_polygon(inner_pts, base_col)

    # Efek menggembung (highlight lembut di bagian atas tengah)
    draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.15, 0.82))
    draw_circle(Vector2.ZERO, 17.5, puff_col)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    # Motif kotak-kotak lembut khas bantal sofa (plaid)
    draw_line(Vector2(-22, -7), Vector2(22, -7), stripe_col, 4.0, true)
    draw_line(Vector2(-22, 7), Vector2(22, 7), stripe_col, 4.0, true)
    draw_line(Vector2(-9, -18), Vector2(-9, 18), stripe_col, 4.0, true)
    draw_line(Vector2(9, -18), Vector2(9, 18), stripe_col, 4.0, true)

    # Lipatan jahitan empuk di 4 sudut dalam + label kain kecil di pinggir
    draw_line(Vector2(-20, -15), Vector2(-13, -9), Color("#C98A63"), 2.0, true)
    draw_line(Vector2(20, -15), Vector2(13, -9), Color("#C98A63"), 2.0, true)
    draw_line(Vector2(-20, 15), Vector2(-13, 9), Color("#C98A63"), 2.0, true)
    draw_line(Vector2(20, 15), Vector2(13, 9), Color("#C98A63"), 2.0, true)
    draw_rect(Rect2(Vector2(25, -4), Vector2(6, 8)), Color("#FFF8EE"), true)
