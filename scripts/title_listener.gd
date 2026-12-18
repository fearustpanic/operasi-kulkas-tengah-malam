extends Node

signal start_requested

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS

func _input(event: InputEvent) -> void:
    var mouse_click := (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)
    var tapped := (event is InputEventScreenTouch and event.pressed)
    var key_ok := (event.is_action_pressed("disguise") or event.is_action_pressed("interact"))
    if mouse_click or tapped or key_ok:
        emit_signal("start_requested")
        get_viewport().set_input_as_handled()
        queue_free()
