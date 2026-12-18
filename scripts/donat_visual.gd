extends Node2D

var is_disguised: bool = false
var has_salmon: bool = false
var tail_phase: float = 0.0

func _process(delta: float) -> void:
    if not is_disguised:
        tail_phase += delta * 5.0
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
    var orange := Color("#E88D3F")
    var dark_orange := Color("#B8621B")
    var cream := Color("#FFE5C4")
    var outline := Color("#2B1B12")

    var tail_tip := Vector2(-34, sin(tail_phase) * 8.0)
    draw_line(Vector2(-20, 0), tail_tip, dark_orange, 8.0, true)
    draw_circle(tail_tip, 4.0, dark_orange)

    draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.15, 0.95))
    draw_circle(Vector2.ZERO, 26.0, outline)
    draw_circle(Vector2.ZERO, 23.5, orange)
    draw_circle(Vector2(2, 4), 14.0, cream)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    draw_line(Vector2(-10, -18), Vector2(-4, -12), dark_orange, 4.0, true)
    draw_line(Vector2(-16, -12), Vector2(-10, -7), dark_orange, 4.0, true)

    var ear_left := PackedVector2Array([Vector2(6, -18), Vector2(16, -28), Vector2(20, -14)])
    var ear_right := PackedVector2Array([Vector2(6, 18), Vector2(16, 28), Vector2(20, 14)])
    draw_colored_polygon(ear_left, orange)
    draw_colored_polygon(ear_right, orange)

    draw_circle(Vector2(15, -7), 3.2, outline)
    draw_circle(Vector2(15, 7), 3.2, outline)
    draw_circle(Vector2(16, -8), 1.0, Color.WHITE)
    draw_circle(Vector2(16, 6), 1.0, Color.WHITE)
    draw_circle(Vector2(22, 0), 2.5, Color("#FF8FA3"))

    # Potongan salmon di mulut saat fase kabur
    if has_salmon:
        var salmon_poly := PackedVector2Array([
            Vector2(23, -8), Vector2(38, -5), Vector2(38, 5), Vector2(23, 8)
        ])
        draw_colored_polygon(salmon_poly, Color("#FF7F6B"))
        draw_line(Vector2(27, -6), Vector2(27, 6), Color("#FFE5D9"), 2.0)
        draw_line(Vector2(33, -5), Vector2(33, 5), Color("#FFE5D9"), 2.0)

func _draw_pillow() -> void:
    var pillow_color := Color("#C9B79C")
    var border_color := Color("#7A6855")
    var rect := Rect2(Vector2(-28, -24), Vector2(56, 48))
    draw_rect(rect, pillow_color, true)
    draw_rect(rect, border_color, false, 3.0)
    draw_circle(Vector2.ZERO, 4.0, border_color)
