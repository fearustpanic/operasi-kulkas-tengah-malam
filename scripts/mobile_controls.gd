extends CanvasLayer

const MOUSE_POINTER_ID := -99

var pad_node: Node2D
var active_gameplay: bool = false

var joy_center := Vector2(160, 560)
var joy_radius: float = 78.0
var knob_pos := Vector2(160, 560)
var joy_touch_id: int = -1

var btn_disguise_pos := Vector2(1135, 570)
var btn_disguise_radius: float = 56.0
var disguise_touch_id: int = -1

var btn_interact_pos := Vector2(990, 615)
var btn_interact_radius: float = 54.0
var interact_touch_id: int = -1

var interact_label: Label
var action_mode: String = "idle" # idle, fridge, sleep, vacuum

func _ready() -> void:
    layer = 10
    visible = false
    for act in ["move_left", "move_right", "move_up", "move_down"]:
        InputMap.action_set_deadzone(act, 0.05)

    pad_node = Node2D.new()
    pad_node.draw.connect(_on_pad_draw)
    add_child(pad_node)

    _add_btn_label("NYAMAR", btn_disguise_pos)
    interact_label = _add_btn_label("AKSI", btn_interact_pos)

func set_action_prompt(label_text: String, mode: String) -> void:
    if interact_label != null and interact_label.text != label_text:
        interact_label.text = label_text
    if action_mode != mode:
        action_mode = mode
        if pad_node != null:
            pad_node.queue_redraw()

func set_active(state: bool) -> void:
    active_gameplay = state
    visible = state
    if not state:
        joy_touch_id = -1
        disguise_touch_id = -1
        interact_touch_id = -1
        knob_pos = joy_center
        _release_move_actions()
        _send_action("disguise", false)
        _send_action("interact", false)
        if pad_node != null:
            pad_node.queue_redraw()

func _exit_tree() -> void:
    _release_move_actions()
    _send_action("disguise", false)
    _send_action("interact", false)

func _add_btn_label(text: String, center: Vector2) -> Label:
    var lbl := Label.new()
    lbl.text = text
    lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
    lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    lbl.position = center - Vector2(56, 16)
    lbl.size = Vector2(112, 32)
    lbl.add_theme_font_size_override("font_size", 16)
    lbl.add_theme_color_override("font_color", Color("#3D2418"))
    add_child(lbl)
    return lbl

func _on_pad_draw() -> void:
    # Joystick pastel lembut
    pad_node.draw_circle(joy_center, joy_radius, Color(1.0, 0.96, 0.90, 0.22))
    pad_node.draw_arc(joy_center, joy_radius, 0.0, TAU, 40, Color(1.0, 0.85, 0.70, 0.65), 3.0)
    var knob_col := Color("#FF9F4A") if joy_touch_id != -1 else Color(1.0, 0.68, 0.38, 0.85)
    pad_node.draw_circle(knob_pos, 29.0, knob_col)
    pad_node.draw_arc(knob_pos, 29.0, 0.0, TAU, 32, Color("#FFF4E6"), 2.5)

    # Tombol NYAMAR (selalu khusus menyamar)
    var d_col := Color("#FFE5C4") if disguise_touch_id != -1 else Color(0.96, 0.85, 0.74, 0.82)
    pad_node.draw_circle(btn_disguise_pos, btn_disguise_radius, d_col)
    pad_node.draw_arc(btn_disguise_pos, btn_disguise_radius, 0.0, TAU, 36, Color("#FF9F4A"), 3.5)

    # Tombol AKSI kontekstual (warna berubah sesuai situasi!)
    var base_i := Color(0.95, 0.88, 0.58, 0.55)
    var ring_i := Color(1.0, 0.96, 0.85, 0.7)
    if action_mode == "fridge":
        base_i = Color("#FFE066")
        ring_i = Color("#FFF9DB")
    elif action_mode == "sleep":
        base_i = Color("#8CE99A")
        ring_i = Color("#EBFBEE")
    elif action_mode == "vacuum":
        base_i = Color("#74C0FC")
        ring_i = Color("#E7F5FF")

    if interact_touch_id != -1:
        base_i = base_i.lightened(0.18)

    pad_node.draw_circle(btn_interact_pos, btn_interact_radius, base_i)
    pad_node.draw_arc(btn_interact_pos, btn_interact_radius, 0.0, TAU, 36, ring_i, 4.0)

func _input(event: InputEvent) -> void:
    if not active_gameplay or get_tree().paused:
        return

    if event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        if mb.button_index == MOUSE_BUTTON_LEFT:
            var m_pos := pad_node.get_local_mouse_position()
            if mb.pressed:
                _handle_pointer_down(MOUSE_POINTER_ID, m_pos)
            else:
                _handle_pointer_up(MOUSE_POINTER_ID)
    elif event is InputEventMouseMotion:
        if joy_touch_id == MOUSE_POINTER_ID:
            _update_joystick(pad_node.get_local_mouse_position())
    elif event is InputEventScreenTouch:
        var st := event as InputEventScreenTouch
        var local_ev := pad_node.make_input_local(st) as InputEventScreenTouch
        if st.pressed:
            _handle_pointer_down(st.index, local_ev.position)
        else:
            _handle_pointer_up(st.index)
    elif event is InputEventScreenDrag:
        var sd := event as InputEventScreenDrag
        if sd.index == joy_touch_id:
            var local_drag := pad_node.make_input_local(sd) as InputEventScreenDrag
            _update_joystick(local_drag.position)

func _handle_pointer_down(pointer_id: int, pos: Vector2) -> void:
    if disguise_touch_id == -1 and pos.distance_to(btn_disguise_pos) <= btn_disguise_radius + 14.0:
        disguise_touch_id = pointer_id
        _send_action("disguise", true)
        pad_node.queue_redraw()
    elif interact_touch_id == -1 and pos.distance_to(btn_interact_pos) <= btn_interact_radius + 14.0:
        interact_touch_id = pointer_id
        _send_action("interact", true)
        pad_node.queue_redraw()
    elif joy_touch_id == -1 and pos.x < 480.0 and pos.y > 290.0:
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
