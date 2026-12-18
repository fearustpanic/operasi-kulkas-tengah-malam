extends CanvasLayer

const MOUSE_POINTER_ID := -99

var pad_node: Node2D

var joy_center := Vector2(165, 555)
var joy_radius: float = 82.0
var knob_pos := Vector2(165, 555)
var joy_touch_id: int = -1

var btn_disguise_pos := Vector2(1120, 565)
var btn_disguise_radius: float = 60.0
var disguise_touch_id: int = -1

var btn_interact_pos := Vector2(980, 615)
var btn_interact_radius: float = 54.0
var interact_touch_id: int = -1

func _ready() -> void:
    layer = 10
    for act in ["move_left", "move_right", "move_up", "move_down"]:
        InputMap.action_set_deadzone(act, 0.05)

    pad_node = Node2D.new()
    pad_node.draw.connect(_on_pad_draw)
    add_child(pad_node)

    _add_btn_label("NYAMAR", btn_disguise_pos)
    _add_btn_label("AKSI", btn_interact_pos)

func _exit_tree() -> void:
    _release_move_actions()
    _send_action("disguise", false)
    _send_action("interact", false)

func _add_btn_label(text: String, center: Vector2) -> void:
    var lbl := Label.new()
    lbl.text = text
    lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
    lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    lbl.position = center - Vector2(55, 16)
    lbl.size = Vector2(110, 32)
    add_child(lbl)

func _on_pad_draw() -> void:
    pad_node.draw_circle(joy_center, joy_radius, Color(0.12, 0.16, 0.24, 0.45))
    pad_node.draw_arc(joy_center, joy_radius, 0.0, TAU, 36, Color(1, 1, 1, 0.45), 3.0)
    var knob_col := Color("#FFAD60") if joy_touch_id != -1 else Color(1.0, 0.72, 0.45, 0.75)
    pad_node.draw_circle(knob_pos, 32.0, knob_col)

    var d_col := Color(0.85, 0.76, 0.62, 0.9) if disguise_touch_id != -1 else Color(0.78, 0.70, 0.58, 0.55)
    pad_node.draw_circle(btn_disguise_pos, btn_disguise_radius, d_col)
    pad_node.draw_arc(btn_disguise_pos, btn_disguise_radius, 0.0, TAU, 32, Color(1, 1, 1, 0.65), 3.0)

    var i_col := Color(1.0, 0.88, 0.35, 0.92) if interact_touch_id != -1 else Color(0.95, 0.82, 0.32, 0.55)
    pad_node.draw_circle(btn_interact_pos, btn_interact_radius, i_col)
    pad_node.draw_arc(btn_interact_pos, btn_interact_radius, 0.0, TAU, 32, Color(1, 1, 1, 0.65), 3.0)

func _input(event: InputEvent) -> void:
    # 1. Input Mouse untuk tes di Windows PC
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        var m_pos := pad_node.get_local_mouse_position()
        if event.pressed:
            _handle_pointer_down(MOUSE_POINTER_ID, m_pos)
        else:
            _handle_pointer_up(MOUSE_POINTER_ID)
    elif event is InputEventMouseMotion:
        if joy_touch_id == MOUSE_POINTER_ID:
            _update_joystick(pad_node.get_local_mouse_position())

    # 2. Input Multi-Touch untuk HP Android / iOS / Web Mobile
    elif event is InputEventScreenTouch:
        var t_pos: Vector2 = pad_node.make_input_local(event).position
        if event.pressed:
            _handle_pointer_down(event.index, t_pos)
        else:
            _handle_pointer_up(event.index)
    elif event is InputEventScreenDrag:
        if event.index == joy_touch_id:
            var d_pos: Vector2 = pad_node.make_input_local(event).position
            _update_joystick(d_pos)

func _handle_pointer_down(pointer_id: int, pos: Vector2) -> void:
    if disguise_touch_id == -1 and pos.distance_to(btn_disguise_pos) <= btn_disguise_radius + 14.0:
        disguise_touch_id = pointer_id
        _send_action("disguise", true)
        pad_node.queue_redraw()
    elif interact_touch_id == -1 and pos.distance_to(btn_interact_pos) <= btn_interact_radius + 14.0:
        interact_touch_id = pointer_id
        _send_action("interact", true)
        pad_node.queue_redraw()
    elif joy_touch_id == -1 and pos.x < 520.0 and pos.y > 260.0:
        joy_touch_id = pointer_id
        _update_joystick(pos)

func _handle_pointer_up(pointer_id: int) -> void:
    if pointer_id == joy_touch_id:
        joy_touch_id = -1
        knob_pos = joy_center
        _release_move_actions()
        pad_node.queue_redraw()
    elif pointer_id == disguise_touch_id:
        disguise_touch_id = -1
        _send_action("disguise", false)
        pad_node.queue_redraw()
    elif pointer_id == interact_touch_id:
        interact_touch_id = -1
        _send_action("interact", false)
        pad_node.queue_redraw()

func _send_action(action_name: String, is_pressed: bool) -> void:
    var ev := InputEventAction.new()
    ev.action = action_name
    ev.pressed = is_pressed
    ev.strength = 1.0 if is_pressed else 0.0
    Input.parse_input_event(ev)

func _update_joystick(touch_pos: Vector2) -> void:
    var offset := touch_pos - joy_center
    if offset.length() > joy_radius:
        offset = offset.normalized() * joy_radius
    knob_pos = joy_center + offset

    var norm := offset / joy_radius
    var deadzone := 0.12

    if norm.x < -deadzone:
        Input.action_press("move_left", clampf(-norm.x, 0.0, 1.0))
        Input.action_release("move_right")
    elif norm.x > deadzone:
        Input.action_press("move_right", clampf(norm.x, 0.0, 1.0))
        Input.action_release("move_left")
    else:
        Input.action_release("move_left")
        Input.action_release("move_right")

    if norm.y < -deadzone:
        Input.action_press("move_up", clampf(-norm.y, 0.0, 1.0))
        Input.action_release("move_down")
    elif norm.y > deadzone:
        Input.action_press("move_down", clampf(norm.y, 0.0, 1.0))
        Input.action_release("move_up")
    else:
        Input.action_release("move_up")
        Input.action_release("move_down")

    pad_node.queue_redraw()

func _release_move_actions() -> void:
    Input.action_release("move_left")
    Input.action_release("move_right")
    Input.action_release("move_up")
    Input.action_release("move_down")
