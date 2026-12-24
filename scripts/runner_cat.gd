extends Node2D

var vel_y: float = 0.0
var is_grounded: bool = true
var jumps_left: int = 2
var is_rolling: bool = false
var roll_timer: float = 0.0
var has_salmon: bool = false
var invuln_timer: float = 0.0
var is_running_anim: bool = false
var is_captured: bool = false

var run_phase: float = 0.0
var visual_scale := Vector2.ONE
var dust_particles: CPUParticles2D

const GRAVITY := 1750.0
const JUMP_FORCE := -670.0
const DOUBLE_JUMP_FORCE := -600.0

func _ready() -> void:
    z_index = 6
    dust_particles = CPUParticles2D.new()
    dust_particles.position = Vector2(-10, 26)
    dust_particles.emitting = false
    dust_particles.one_shot = true
    dust_particles.amount = 14
    dust_particles.lifetime = 0.38
    dust_particles.explosiveness = 0.9
    dust_particles.spread = 140.0
    dust_particles.gravity = Vector2(0, 120)
    dust_particles.initial_velocity_min = 40.0
    dust_particles.initial_velocity_max = 110.0
    dust_particles.scale_amount_min = 4.0
    dust_particles.scale_amount_max = 8.0
    dust_particles.color = Color("#FFF0D9")
    add_child(dust_particles)

func try_jump() -> void:
    if is_captured or jumps_left <= 0:
        return
    is_rolling = false
    roll_timer = 0.0
    vel_y = JUMP_FORCE if jumps_left == 2 else DOUBLE_JUMP_FORCE
    jumps_left -= 1
    is_grounded = false
    visual_scale = Vector2(0.84, 1.22)
    dust_particles.restart()
    SoundManager.play_jump()

func try_roll() -> void:
    if is_captured:
        return
    is_rolling = true
    roll_timer = 0.58
    if not is_grounded:
        vel_y = maxf(vel_y, 520.0) # Fast drop agar cepat mendarat seperti Subway Surfers!
    visual_scale = Vector2(1.24, 0.76)
    dust_particles.restart()
    SoundManager.play_disguise(true)

func land_on(surface_y: float) -> void:
    if not is_grounded and vel_y > 160.0:
        visual_scale = Vector2(1.22, 0.80)
        dust_particles.restart()
    position.y = surface_y
    vel_y = 0.0
    is_grounded = true
    jumps_left = 2

func trigger_hurt() -> void:
    invuln_timer = 1.6
    visual_scale = Vector2(1.3, 0.72)
    SoundManager.play_hurt()
    SoundManager.play_meow()

func get_hitbox() -> Rect2:
    if is_rolling:
        return Rect2(position + Vector2(-24, 2), Vector2(48, 28))
    return Rect2(position + Vector2(-28, -22), Vector2(56, 52))

func _process(delta: float) -> void:
    if is_captured:
        run_phase += delta * 16.0
        queue_redraw()
        return

    if invuln_timer > 0.0:
        invuln_timer = maxf(0.0, invuln_timer - delta)

    if is_rolling:
        roll_timer -= delta
        if roll_timer <= 0.0:
            is_rolling = false

    if is_running_anim:
        run_phase += delta * (18.0 if is_grounded else 9.0)
    else:
        run_phase += delta * 3.5

    visual_scale = visual_scale.lerp(Vector2.ONE, 11.0 * delta)
    queue_redraw()

func _draw() -> void:
    # Efek berkedip saat baru kena rintangan
    if invuln_timer > 0.0 and (int(invuln_timer * 18.0) % 2 == 0):
        return

    var outline := Color("#2B1B12")
    var orange := Color("#FF9F4A")
    var dark_orange := Color("#D97224")
    var cream := Color("#FFF3DE")
    var pink := Color("#FF9EBB")

    # Bayangan di bawah kaki saat di tanah
    if is_grounded and not is_captured:
        draw_set_transform(Vector2(0, 29), 0.0, Vector2(1.45, 0.35))
        draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.28))
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    var rot := 0.0
    if is_rolling:
        rot = run_phase * 0.9
    elif not is_grounded and not is_captured:
        rot = clampf(vel_y * 0.00035, -0.22, 0.25)

    draw_set_transform(Vector2.ZERO, rot, visual_scale)

    if is_rolling:
        # Wujud guling bulat chubby seperti bola bulu!
        draw_circle(Vector2(0, 8), 24.0, outline)
        draw_circle(Vector2(0, 8), 21.0, orange)
        draw_circle(Vector2(0, 12), 12.0, cream)
        draw_arc(Vector2(0, 8), 15.0, 0.2, 2.4, 12, dark_orange, 3.5)
        draw_arc(Vector2(0, 8), 15.0, 3.3, 5.2, 12, dark_orange, 3.5)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        return

    # 1. Ekor gembul di sisi kiri (belakang)
    var tail_wag := sin(run_phase * 0.6) * 9.0
    var tail_p1 := Vector2(-34, -2 + tail_wag * 0.4)
    var tail_p2 := Vector2(-48, -14 + tail_wag)
    draw_line(Vector2(-24, 4), tail_p1, outline, 13.0, true)
    draw_line(tail_p1, tail_p2, outline, 12.0, true)
    draw_line(Vector2(-24, 4), tail_p1, dark_orange, 8.5, true)
    draw_line(tail_p1, tail_p2, dark_orange, 8.0, true)
    draw_circle(tail_p2, 5.5, cream)

    # 2. Kaki belakang (lebih gelap sedikit agar terlihat 2.5D)
    var leg_a := sin(run_phase) * 10.0 if (is_running_anim or is_captured) else 0.0
    var leg_b := -leg_a
    _draw_leg(Vector2(-15 + leg_b * 0.6, 20 + absf(leg_b) * 0.25), dark_orange, outline)
    _draw_leg(Vector2(14 + leg_a * 0.6, 20 + absf(leg_a) * 0.25), dark_orange, outline)

    # 3. Badan super chubby oval tampak samping (gaya Sheep Jumpy!)
    draw_set_transform(Vector2(0, 2), rot, Vector2(visual_scale.x * 1.24, visual_scale.y * 0.96))
    draw_circle(Vector2.ZERO, 29.0, outline)
    draw_circle(Vector2.ZERO, 26.0, orange)
    draw_circle(Vector2(2, 9), 17.5, cream)
    draw_set_transform(Vector2.ZERO, rot, visual_scale)

    # Belang tabby di punggung atas
    draw_line(Vector2(-14, -22), Vector2(-10, -11), dark_orange, 4.5, true)
    draw_line(Vector2(-2, -24), Vector2(0, -12), dark_orange, 4.5, true)
    draw_line(Vector2(9, -22), Vector2(9, -12), dark_orange, 4.2, true)

    # 4. Kaki depan mungil
    _draw_leg(Vector2(-20 + leg_a * 0.7, 22 - absf(leg_a) * 0.2), cream, outline)
    _draw_leg(Vector2(18 + leg_b * 0.7, 22 - absf(leg_b) * 0.2), cream, outline)

    # 5. Kepala samping menghadap kanan + telinga pink
    var head := Vector2(26, -6)
    draw_colored_polygon(PackedVector2Array([head + Vector2(-8, -12), head + Vector2(-12, -27), head + Vector2(2, -16)]), outline)
    draw_colored_polygon(PackedVector2Array([head + Vector2(-6, -12), head + Vector2(-10, -23), head + Vector2(0, -15)]), orange)
    draw_colored_polygon(PackedVector2Array([head + Vector2(2, -14), head + Vector2(7, -28), head + Vector2(14, -12)]), outline)
    draw_colored_polygon(PackedVector2Array([head + Vector2(3, -14), head + Vector2(7, -24), head + Vector2(12, -12)]), orange)
    draw_colored_polygon(PackedVector2Array([head + Vector2(5, -14), head + Vector2(7, -21), head + Vector2(10, -14)]), pink)

    draw_circle(head, 18.5, outline)
    draw_circle(head, 15.8, orange)
    draw_circle(head + Vector2(7, 4), 8.5, cream)

    # Mata besar kartun ekspresif (terbelalak lucu saat lari / ketangkap!)
    draw_circle(head + Vector2(7, -4), 6.2, outline)
    draw_circle(head + Vector2(7, -4), 4.6, Color.WHITE)
    draw_circle(head + Vector2(8.8, -4), 2.5, outline)
    draw_circle(head + Vector2(9.6, -5.2), 1.0, Color.WHITE)

    # Pipi merona, hidung pink & kumis
    draw_circle(head + Vector2(3, 5), 4.2, Color(1.0, 0.56, 0.72, 0.72))
    draw_circle(head + Vector2(15, 1), 2.8, pink)
    draw_line(head + Vector2(11, 5), head + Vector2(21, 3), outline, 1.5, true)
    draw_line(head + Vector2(11, 8), head + Vector2(20, 10), outline, 1.5, true)

    # 6. Potongan salmon segar di mulut setelah mencuri!
    if has_salmon:
        var s_pos := head + Vector2(17, 6)
        var salmon_poly := PackedVector2Array([
            s_pos + Vector2(-4, -5), s_pos + Vector2(18, -9),
            s_pos + Vector2(23, 0), s_pos + Vector2(18, 9), s_pos + Vector2(-4, 5)
        ])
        draw_colored_polygon(salmon_poly, outline)
        var salmon_in := PackedVector2Array([
            s_pos + Vector2(-2, -3.5), s_pos + Vector2(16, -7),
            s_pos + Vector2(20, 0), s_pos + Vector2(16, 7), s_pos + Vector2(-2, 3.5)
        ])
        draw_colored_polygon(salmon_in, Color("#FF7F6B"))
        draw_line(s_pos + Vector2(4, -4), s_pos + Vector2(4, 4), Color("#FFF0E6"), 2.2)
        draw_line(s_pos + Vector2(11, -5), s_pos + Vector2(11, 5), Color("#FFF0E6"), 2.2)

    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_leg(pos: Vector2, fill_col: Color, outline: Color) -> void:
    draw_circle(pos, 7.2, outline)
    draw_circle(pos, 5.2, fill_col)
