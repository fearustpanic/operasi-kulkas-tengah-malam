extends CanvasLayer

signal jump_pressed
signal roll_pressed
signal roll_changed(holding: bool)
signal steal_changed(holding: bool)

const MOUSE_ID := -99

var pad_node: Node2D
var active_gameplay: bool = false
var steal_mode: bool = true

var roll_rect := Rect2(Vector2(36, 616), Vector2(154, 74))
var roll_touch: int = -1

var jump_rect := Rect2(Vector2(1090, 616), Vector2(154, 74))
var jump_touch: int = -1

var steal_rect := Rect2(Vector2(1024, 612), Vector2(218, 78))
var steal_touch: int = -1

var lbl_roll: Label
var lbl_jump: Label
var lbl_steal: Label

func _ready() -> void:
    layer = 10
    visible = false
    pad_node = Node2D.new()
    pad_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    pad_node.draw.connect(_on_draw)
    add_child(pad_node)

    lbl_roll = _make_label("GULING", roll_rect, 19)
    lbl_jump = _make_label("LOMPAT", jump_rect, 19)
    lbl_steal = _make_label("LOMPAT CURI", steal_rect, 19)
    set_steal_mode(true)

func _make_label(txt: String, r: Rect2, fsize: int) -> Label:
    var l := Label.new()
    l.text = txt
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.position = r.position
    l.size = r.size
    l.add_theme_font_size_override("font_size", fsize)
    l.add_theme_color_override("font_color", Color("#FFF8EE"))
    l.add_theme_color_override("font_outline_color", Color("#200B38"))
    l.add_theme_constant_override("outline_size", 5)
    add_child(l)
    return l

func set_active(state: bool) -> void:
    active_gameplay = state
    visible = state
    if not state:
        if roll_touch != -1:
            roll_touch = -1
            emit_signal("roll_changed", false)
        jump_touch = -1
        if steal_touch != -1:
            steal_touch = -1
            emit_signal("steal_changed", false)
        if pad_node != null:
            pad_node.queue_redraw()

func set_steal_mode(is_steal: bool) -> void:
    steal_mode = is_steal
    if lbl_steal != null:
        lbl_steal.visible = is_steal
    if lbl_roll != null:
        lbl_roll.visible = not is_steal
    if lbl_jump != null:
        lbl_jump.visible = not is_steal
    if not is_steal and steal_touch != -1:
        steal_touch = -1
        emit_signal("steal_changed", false)
    if pad_node != null:
        pad_node.queue_redraw()

func _draw_retro_btn(r: Rect2, main_col: Color, hi_col: Color, sh_col: Color, pressed: bool) -> void:
    var outline := Color("#200B38")
    var shift := Vector2(0, 3) if pressed else Vector2.ZERO
    var br := Rect2(r.position + shift, r.size)
    # Bayangan bawah tombol retro
    if not pressed:
        pad_node.draw_rect(Rect2(r.position + Vector2(0, 5), r.size), Color(0.08, 0.04, 0.16, 0.55), true)
    # Badan tombol ber-bevel 16-bit semi-transparan
    pad_node.draw_rect(br, main_col, true)
    pad_node.draw_rect(Rect2(br.position + Vector2(4, 4), Vector2(br.size.x - 8, 7)), hi_col, true)
    pad_node.draw_rect(Rect2(br.position + Vector2(4, br.size.y - 11), Vector2(br.size.x - 8, 7)), sh_col, true)
    pad_node.draw_rect(br, outline, false, 4.0)

func _on_draw() -> void:
    if steal_mode:
        _draw_retro_btn(steal_rect, Color(0.95, 0.62, 0.14, 0.88), Color(1.0, 0.85, 0.42, 0.9), Color(0.75, 0.40, 0.06, 0.9), steal_touch != -1)
    else:
        _draw_retro_btn(roll_rect, Color(0.92, 0.52, 0.24, 0.82), Color(1.0, 0.74, 0.46, 0.85), Color(0.68, 0.34, 0.12, 0.85), roll_touch != -1)
        _draw_retro_btn(jump_rect, Color(0.24, 0.72, 0.48, 0.84), Color(0.50, 0.90, 0.68, 0.86), Color(0.14, 0.50, 0.32, 0.86), jump_touch != -1)

func _input(event: InputEvent) -> void:
    if not active_gameplay or get_tree().paused:
        return

    if event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        if mb.button_index == MOUSE_BUTTON_LEFT:
            var mpos := pad_node.get_local_mouse_position()
            if mb.pressed:
                _on_down(MOUSE_ID, mpos)
            else:
                _on_up(MOUSE_ID)
    elif event is InputEventScreenTouch:
        var st := event as InputEventScreenTouch
        var local_ev := pad_node.make_input_local(st) as InputEventScreenTouch
        if st.pressed:
            _on_down(st.index, local_ev.position)
        else:
            _on_up(st.index)

func _on_down(pid: int, pos: Vector2) -> void:
    if steal_mode:
        if steal_touch == -1 and steal_rect.grow(18.0).has_point(pos):
            steal_touch = pid
            emit_signal("steal_changed", true)
            pad_node.queue_redraw()
    else:
        if jump_touch == -1 and jump_rect.grow(18.0).has_point(pos):
            jump_touch = pid
            emit_signal("jump_pressed")
            pad_node.queue_redraw()
        elif roll_touch == -1 and roll_rect.grow(18.0).has_point(pos):
            roll_touch = pid
            emit_signal("roll_pressed")
            emit_signal("roll_changed", true)
            pad_node.queue_redraw()

func _on_up(pid: int) -> void:
    if pid == steal_touch:
        steal_touch = -1
        emit_signal("steal_changed", false)
        pad_node.queue_redraw()
    elif pid == jump_touch:
        jump_touch = -1
        pad_node.queue_redraw()
    elif pid == roll_touch:
        roll_touch = -1
        emit_signal("roll_changed", false)
        pad_node.queue_redraw()
