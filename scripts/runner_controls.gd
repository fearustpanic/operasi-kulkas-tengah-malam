extends CanvasLayer

signal jump_pressed
signal roll_pressed
signal roll_changed(holding: bool)
signal steal_changed(holding: bool)

const MOUSE_ID := -99

var pad_node: Node2D
var active_gameplay: bool = false
var steal_mode: bool = true

var roll_pos := Vector2(145, 595)
var roll_rad: float = 64.0
var roll_touch: int = -1

var jump_pos := Vector2(1135, 590)
var jump_rad: float = 72.0
var jump_touch: int = -1

var steal_pos := Vector2(1070, 585)
var steal_rad: float = 78.0
var steal_touch: int = -1

var lbl_roll: Label
var lbl_jump: Label
var lbl_steal: Label

func _ready() -> void:
    layer = 10
    visible = false
    pad_node = Node2D.new()
    pad_node.draw.connect(_on_draw)
    add_child(pad_node)

    lbl_roll = _make_label("GULING", roll_pos, 18)
    lbl_jump = _make_label("LOMPAT", jump_pos, 20)
    lbl_steal = _make_label("LOMPAT\nCURI", steal_pos, 20)
    set_steal_mode(true)

func _make_label(txt: String, center: Vector2, fsize: int) -> Label:
    var l := Label.new()
    l.text = txt
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.position = center - Vector2(68, 30)
    l.size = Vector2(136, 60)
    l.add_theme_font_size_override("font_size", fsize)
    l.add_theme_color_override("font_color", Color("#2B1B12"))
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

func _on_draw() -> void:
    if steal_mode:
        var col := Color("#FFE066") if steal_touch == -1 else Color("#FFF3BF")
        pad_node.draw_circle(steal_pos, steal_rad + 6.0, Color("#200B38"))
        pad_node.draw_circle(steal_pos, steal_rad, col)
        pad_node.draw_arc(steal_pos, steal_rad - 6.0, 0.0, TAU, 36, Color("#FFF9DB"), 3.0)
    else:
        var r_col := Color(0.95, 0.80, 0.65, 0.85) if roll_touch == -1 else Color("#FFF0D9")
        pad_node.draw_circle(roll_pos, roll_rad + 4.0, Color("#200B38"))
        pad_node.draw_circle(roll_pos, roll_rad, r_col)
        pad_node.draw_arc(roll_pos, roll_rad - 5.0, 0.0, TAU, 36, Color("#FFF4E6"), 3.0)

        var j_col := Color(0.55, 0.91, 0.60, 0.88) if jump_touch == -1 else Color("#D3F9D8")
        pad_node.draw_circle(jump_pos, jump_rad + 4.0, Color("#200B38"))
        pad_node.draw_circle(jump_pos, jump_rad, j_col)
        pad_node.draw_arc(jump_pos, jump_rad - 5.0, 0.0, TAU, 36, Color("#EBFBEE"), 3.0)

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
        if steal_touch == -1 and pos.distance_to(steal_pos) <= steal_rad + 22.0:
            steal_touch = pid
            emit_signal("steal_changed", true)
            pad_node.queue_redraw()
    else:
        if jump_touch == -1 and pos.distance_to(jump_pos) <= jump_rad + 24.0:
            jump_touch = pid
            emit_signal("jump_pressed")
            pad_node.queue_redraw()
        elif roll_touch == -1 and pos.distance_to(roll_pos) <= roll_rad + 24.0:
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
