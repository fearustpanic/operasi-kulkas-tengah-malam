extends Node2D

const SheetLoader = preload("res://scripts/sprite_sheet_loader.gd")

var vel_y: float = 0.0
var is_grounded: bool = true
var jumps_left: int = 2
var is_rolling: bool = false
var roll_timer: float = 0.0
var keep_rolling: bool = false
var under_ceiling: bool = false
var pass_through_timer: float = 0.0

var carried_fish: String = "none"
var is_running_anim: bool = false
var is_crouching_pounce: bool = false
var is_steal_leaping: bool = false
var is_captured: bool = false
var is_dizzy: bool = false
var is_sulky: bool = false

var anim_frame_t: float = 0.0
var roll_angle: float = 0.0
var dizzy_phase: float = 0.0
var visual_scale := Vector2.ONE
var dust_particles: CPUParticles2D

var pose_frames: Array[Texture2D] = []
var run_empty_frames: Array[Texture2D] = []
var run_salmon_frames: Array[Texture2D] = []
var cached_skin_idx: int = -1

const GRAVITY := 1750.0
const JUMP_FORCE := -685.0
const DOUBLE_JUMP_FORCE := -615.0

func _ready() -> void:
    z_index = 6
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _refresh_skin_if_needed()

    dust_particles = CPUParticles2D.new()
    dust_particles.position = Vector2(-10, 28)
    dust_particles.emitting = false
    dust_particles.one_shot = true
    dust_particles.amount = 14
    dust_particles.lifetime = 0.36
    dust_particles.explosiveness = 0.9
    dust_particles.spread = 140.0
    dust_particles.gravity = Vector2(0, 120)
    dust_particles.initial_velocity_min = 45.0
    dust_particles.initial_velocity_max = 115.0
    dust_particles.scale_amount_min = 5.0
    dust_particles.scale_amount_max = 9.0
    dust_particles.color = Color("#FFF0D9")
    add_child(dust_particles)

func _refresh_skin_if_needed() -> void:
    if cached_skin_idx != GameState.cat_skin_index:
        cached_skin_idx = GameState.cat_skin_index
        pose_frames = SheetLoader.load_donat_skin("donat_sheet", cached_skin_idx, false)
        run_empty_frames = SheetLoader.load_donat_skin("donat_run_anim", cached_skin_idx, true)
        run_salmon_frames = SheetLoader.load_donat_skin("donat_salmon_run_anim", cached_skin_idx, true)

func set_carried_fish(kind: String) -> void:
    carried_fish = kind
    queue_redraw()

func set_captured(state: bool) -> void:
    is_captured = state
    if state:
        is_rolling = false
        keep_rolling = false
        under_ceiling = false
        roll_timer = 0.0
        visual_scale = Vector2.ONE
    queue_redraw()

func set_dizzy(state: bool) -> void:
    is_dizzy = state
    if state:
        visual_scale = Vector2(1.20, 0.84)
    queue_redraw()

func set_sulky(state: bool) -> void:
    is_sulky = state
    queue_redraw()

func get_mouth_position() -> Vector2:
    return position + Vector2(36.0, 2.0)

func spawn_dust() -> void:
    dust_particles.restart()

func try_jump() -> void:
    if is_captured or jumps_left <= 0:
        return
    if is_rolling and under_ceiling:
        return
    is_rolling = false
    roll_timer = 0.0
    vel_y = JUMP_FORCE if jumps_left == 2 else DOUBLE_JUMP_FORCE
    jumps_left -= 1
    is_grounded = false
    visual_scale = Vector2(0.88, 1.15)
    dust_particles.restart()
    SoundManager.play_jump()

func try_roll(drop_down: bool = false) -> void:
    if is_captured:
        return
    is_rolling = true
    roll_timer = 0.85
    if drop_down:
        pass_through_timer = 0.28
        if is_grounded:
            position.y += 6.0
            is_grounded = false
    if not is_grounded:
        vel_y = maxf(vel_y, 620.0)
    visual_scale = Vector2(1.14, 0.86)
    dust_particles.restart()
    SoundManager.play_disguise(true)

func land_on(surface_y: float) -> void:
    if not is_grounded and vel_y > 160.0:
        visual_scale = Vector2(1.16, 0.86)
        dust_particles.restart()
    position.y = surface_y
    vel_y = 0.0
    is_grounded = true
    jumps_left = 2

func get_hitbox() -> Rect2:
    if is_rolling:
        return Rect2(position + Vector2(-20, 8), Vector2(40, 20))
    return Rect2(position + Vector2(-24, -22), Vector2(48, 50))

func _process(delta: float) -> void:
    _refresh_skin_if_needed()

    if is_dizzy:
        dizzy_phase += delta * 6.5

    if is_captured:
        visual_scale = visual_scale.lerp(Vector2.ONE, 10.0 * delta)
        queue_redraw()
        return

    if pass_through_timer > 0.0:
        pass_through_timer = maxf(0.0, pass_through_timer - delta)

    if is_rolling:
        roll_angle += delta * 13.0
        if keep_rolling or under_ceiling:
            roll_timer = maxf(roll_timer, 0.14)
        else:
            roll_timer -= delta
            if roll_timer <= 0.0:
                is_rolling = false

    if is_running_anim:
        # 12 frame per detik untuk siklus lari 6-frame yang mulus seperti game pixel art asli!
        anim_frame_t += delta * 12.0

    var target_scale := Vector2(1.18, 0.82) if is_crouching_pounce else Vector2.ONE
    visual_scale = visual_scale.lerp(target_scale, 12.0 * delta)
    queue_redraw()

func _draw() -> void:
    var tex: Texture2D = null
    var rot: float = 0.0
    var target_h: float = 82.0
    var center_draw: bool = false

    if is_captured:
        if is_dizzy and pose_frames.size() >= 5:
            tex = pose_frames[4]
            target_h = 92.0
        elif is_sulky and pose_frames.size() >= 6:
            tex = pose_frames[5]
            target_h = 82.0
        elif pose_frames.size() >= 1:
            tex = pose_frames[0]
    elif is_steal_leaping:
        if carried_fish == "red" and run_salmon_frames.size() >= 6:
            tex = run_salmon_frames[4]
            target_h = 86.0
        elif pose_frames.size() >= 3:
            tex = pose_frames[2]
            target_h = 88.0
    elif is_rolling:
        if pose_frames.size() >= 4:
            tex = pose_frames[3]
            target_h = 60.0
            rot = roll_angle
            center_draw = true
    elif not is_grounded:
        if carried_fish == "red" and run_salmon_frames.size() >= 6:
            # Frame 4 = pose melompat merentang, Frame 5 = pose mendarat!
            tex = run_salmon_frames[4] if vel_y < 140.0 else run_salmon_frames[5]
            target_h = 86.0
        elif pose_frames.size() >= 3:
            tex = pose_frames[2]
            target_h = 86.0
        rot = clampf(vel_y * 0.00022, -0.16, 0.18)
    elif is_running_anim:
        var fi: int = int(anim_frame_t) % 6
        if carried_fish == "red" and run_salmon_frames.size() >= 6:
            tex = run_salmon_frames[fi]
            target_h = 84.0
        elif run_empty_frames.size() >= 6:
            tex = run_empty_frames[fi]
            target_h = 84.0
        elif pose_frames.size() >= 2:
            tex = pose_frames[1 if carried_fish == "red" else 0]
    else:
        if pose_frames.size() >= 1:
            tex = pose_frames[0]
            target_h = 80.0

    if tex == null:
        return

    var aspect: float = float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
    var draw_h: float = target_h
    var draw_w: float = draw_h * aspect

    draw_set_transform(Vector2(0, 6.0 if is_crouching_pounce else 0.0), rot, visual_scale)
    var rect := Rect2(Vector2(-draw_w * 0.5, 32.0 - draw_h), Vector2(draw_w, draw_h))
    if center_draw:
        rect = Rect2(Vector2(-draw_w * 0.5, 4.0 - draw_h * 0.5), Vector2(draw_w, draw_h))
    draw_texture_rect(tex, rect, false)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
