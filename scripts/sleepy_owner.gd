extends Node2D

signal player_spotted

@export var move_speed: float = 105.0
var waypoints: Array[Vector2] = [
    Vector2(1100, 610),
    Vector2(1100, 370),
    Vector2(760, 370),
    Vector2(510, 370),
    Vector2(510, 200)
]
var current_idx: int = 1
var direction_step: int = 1
var player_in_cone: Node2D = null
var vision_cone: Area2D
var raycast: RayCast2D

func _ready() -> void:
    if waypoints.size() > 0:
        position = waypoints[0]
    current_idx = 1 if waypoints.size() > 1 else 0
    z_index = 4
    _setup_nodes_by_code()

func set_waypoints(pts: Array[Vector2]) -> void:
    waypoints = pts
    if waypoints.size() > 0:
        position = waypoints[0]
    current_idx = 1 if waypoints.size() > 1 else 0
    direction_step = 1

func _setup_nodes_by_code() -> void:
    var cone_pts := PackedVector2Array([
        Vector2(16, 0),
        Vector2(250, -85),
        Vector2(250, 85)
    ])

    vision_cone = Area2D.new()
    var col_poly := CollisionPolygon2D.new()
    col_poly.polygon = cone_pts
    vision_cone.add_child(col_poly)

    var cone_vis := Polygon2D.new()
    cone_vis.polygon = cone_pts
    cone_vis.color = Color(1.0, 0.92, 0.45, 0.32)
    vision_cone.add_child(cone_vis)

    vision_cone.body_entered.connect(func(b): if b.is_in_group("player"): player_in_cone = b)
    vision_cone.body_exited.connect(func(b): if b == player_in_cone: player_in_cone = null)
    add_child(vision_cone)

    var flash := PointLight2D.new()
    flash.position = Vector2(95, 0)
    flash.color = Color("#FFF099")
    flash.energy = 1.25
    flash.texture = _create_radial_light(256)
    flash.texture_scale = 1.4
    flash.shadow_enabled = true
    add_child(flash)

    raycast = RayCast2D.new()
    raycast.enabled = true
    add_child(raycast)

func _create_radial_light(size: int) -> GradientTexture2D:
    var tex := GradientTexture2D.new()
    tex.width = size
    tex.height = size
    tex.fill = GradientTexture2D.FILL_RADIAL
    tex.fill_from = Vector2(0.5, 0.5)
    tex.fill_to = Vector2(0.5, 0.0)
    var grad := Gradient.new()
    grad.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
    tex.gradient = grad
    return tex

func _draw() -> void:
    draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.85, 1.25))
    draw_circle(Vector2.ZERO, 22.0, Color("#4A6FA5"))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    draw_circle(Vector2(2, 0), 14.0, Color("#F1C27D"))
    draw_circle(Vector2(-2, 0), 13.0, Color("#2B1D14"))
    draw_rect(Rect2(Vector2(10, 12), Vector2(14, 6)), Color("#D9D9D9"), true)

func _physics_process(delta: float) -> void:
    if waypoints.size() < 2:
        return
    var target := waypoints[current_idx]
    var to_target := target - position
    if to_target.length() < 8.0:
        current_idx += direction_step
        if current_idx >= waypoints.size():
            current_idx = waypoints.size() - 2
            direction_step = -1
        elif current_idx < 0:
            current_idx = 1
            direction_step = 1
    else:
        position += to_target.normalized() * move_speed * delta
        rotation = lerp_angle(rotation, to_target.angle(), 6.0 * delta)

    if player_in_cone != null:
        check_line_of_sight()

func check_line_of_sight() -> void:
    if player_in_cone.has_method("is_hidden") and player_in_cone.is_hidden():
        return
    raycast.target_position = to_local(player_in_cone.global_position)
    raycast.force_raycast_update()
    if raycast.is_colliding() and raycast.get_collider() == player_in_cone:
        SoundManager.play_spotted()
        emit_signal("player_spotted")
