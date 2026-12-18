extends Node

signal start_requested

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("disguise") or event.is_action_pressed("interact"):
        emit_signal("start_requested")
        get_viewport().set_input_as_handled()
        queue_free()
