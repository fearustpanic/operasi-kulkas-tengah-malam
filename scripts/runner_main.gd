extends Node2D

const CityBGScript = preload("res://scripts/city_market_bg.gd")
const RunnerCatScript = preload("res://scripts/runner_cat.gd")
const RunnerControlsScript = preload("res://scripts/runner_controls.gd")
const SideCutsceneScript = preload("res://scripts/side_capture_cutscene.gd")
const UiFlowScript = preload("res://scripts/ui_flow.gd")
const PixelSprites = preload("res://scripts/pixel_sprites.gd")
const SheetLoader = preload("res://scripts/sprite_sheet_loader.gd")

const GROUND_Y := 598.0
const CAT_CHASE_X := 425.0
const LEVEL_GOAL_METERS := 150

var bg_node: Node2D
var cat: Node2D
var controls: CanvasLayer
var ui_flow: CanvasLayer
var hud_layer: CanvasLayer
var hud_art: Node2D
var hud_menu_btn: Button

var pause_layer: CanvasLayer
var is_paused_menu: bool = false

var fish_tex: Dictionary = {}
var rina_run: Array[Texture2D] = []
var merchant_run: Array[Texture2D] = []
var warga_run: Array[Texture2D] = []
var props_frames: Array[Texture2D] = []
var items_frames: Array[Texture2D] = []

var game_started: bool = false
var game_over: bool = false
var phase: int = 1

var steal_triggered: bool = false
var holding_roll_btn: bool = false
var steal_leaping: bool = false
var steal_leap_t: float = 0.0
var steal_start_pos := Vector2.ZERO
var fish_grabbed: bool = false
var stall_world_x: float = 520.0

var scroll_x: float = 0.0
var run_speed: float = 245.0
var distance_m: int = 0
var run_points: int = 0
var level_goal_unlocked: bool = false
var anim_t: float = 0.0

var max_hp: int = 1
var hp: int = 1

var count_red_fish: int = 0
var count_blue_fish: int = 0
var count_biscuit: int = 0

var next_spawn_x: float = 1180.0
var platforms: Array = []
var obstacles: Array = []
var collectibles: Array = []

var chaser_offset: float = 0.0
var shout_panel: Panel
var shout_label: Label
var shout_timer: float = 0.0
var shout_idx: int = 0
var shout_lines: Array[String] = [
    "WOI! IKAN SALMON MAHAL ITU!",
    "BALIKIN IKAN SALMONKU, GEMBUL!",
    "HEI! HARGANYA 500 RIBU!",
    "TANGKAP KUCING GEMBUL ITU!",
    "JANGAN LARI, DONAT!"
]

var lbl_red: Label
var lbl_blue: Label
var lbl_biscuit: Label
var lbl_dist: Label
var lbl_time: Label
var lbl_pts: Label

var result_layer: CanvasLayer
var result_title: Label
var result_desc: Label
var result_btn_retry: Button
var result_btn_shop: Button
var result_btn_menu: Button
var result_btn_next: Button

func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    fish_tex = PixelSprites.make_fish_textures()
    rina_run = SheetLoader.load_anim_sheet("rina_run_anim", 3, 2)
    merchant_run = SheetLoader.load_anim_sheet("pedagang_run_anim", 3, 2)
    warga_run = SheetLoader.load_anim_sheet("warga_run_anim", 3, 2)
    props_frames = SheetLoader.load_sheet("props_sheet", 3, 2, [0, 1])
    items_frames = SheetLoader.load_sheet("items_sheet", 3, 2, [3, 4], {3: 0.39, 4: 0.39})

    SoundManager.set_panic_mode(false)
    SoundManager.play_bgm("cute")

    bg_node = CityBGScript.new()
    add_child(bg_node)

    cat = RunnerCatScript.new()
    cat.position = Vector2(240.0, GROUND_Y - 28.0)
    add_child(cat)

    controls = RunnerControlsScript.new()
    controls.connect("jump_pressed", _on_jump_input)
    controls.connect("roll_pressed", _on_roll_input)
    controls.connect("roll_changed", _on_roll_hold_changed)
    controls.connect("steal_changed", _on_steal_hold_changed)
    add_child(controls)

    _setup_hud()
    _setup_pause_menu()
    _setup_shout_bubble()
    _setup_result_popup()

    ui_flow = UiFlowScript.new()
    ui_flow.connect("mission_ready", _on_mission_ready)
    add_child(ui_flow)

    run_speed = 245.0 if GameState.current_level == 1 else 285.0
    _generate_chunks_ahead()
    get_tree().paused = true

func _make_style(bg: Color, border: Color, radius: int = 12, bw: int = 3) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = bg
    sb.border_color = border
    sb.border_width_left = bw
    sb.border_width_top = bw
    sb.border_width_right = bw
    sb.border_width_bottom = bw
    sb.corner_radius_top_left = radius
    sb.corner_radius_top_right = radius
    sb.corner_radius_bottom_left = radius
    sb.corner_radius_bottom_right = radius
    return sb

func _style_popup_btn(btn: Button, bg: Color, hover: Color, font_sz: int = 18) -> void:
    btn.add_theme_stylebox_override("normal", _make_style(bg, Color("#200B38"), 12, 4))
    btn.add_theme_stylebox_override("hover", _make_style(hover, Color("#200B38"), 12, 4))
    btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.12), Color("#200B38"), 12, 4))
    btn.add_theme_color_override("font_color", Color("#200B38"))
    btn.add_theme_color_override("font_hover_color", Color("#200B38"))
    btn.add_theme_font_size_override("font_size", font_sz)

func _setup_shout_bubble() -> void:
    shout_panel = Panel.new()
    shout_panel.size = Vector2(265, 38)
    shout_panel.visible = false
    shout_panel.z_index = 14
    shout_panel.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#200B38"), 8, 3))
    add_child(shout_panel)

    shout_label = Label.new()
    shout_label.size = Vector2(265, 38)
    shout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    shout_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    shout_label.add_theme_font_size_override("font_size", 13)
    shout_label.add_theme_color_override("font_color", Color("#C92A2A"))
    shout_panel.add_child(shout_label)

func _setup_hud() -> void:
    hud_layer = CanvasLayer.new()
    hud_layer.layer = 15
    hud_layer.visible = false
    add_child(hud_layer)

    hud_art = Node2D.new()
    hud_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    hud_art.draw.connect(_on_hud_draw)
    hud_layer.add_child(hud_art)

    lbl_red = _make_hud_num(Vector2(760, 22))
    lbl_blue = _make_hud_num(Vector2(908, 22))
    lbl_biscuit = _make_hud_num(Vector2(1046, 22))

    # Tombol MENU di pojok kanan atas HUD (selalu mudah dijangkau!)
    hud_menu_btn = Button.new()
    hud_menu_btn.text = "MENU"
    hud_menu_btn.position = Vector2(1168, 18)
    hud_menu_btn.size = Vector2(92, 42)
    _style_popup_btn(hud_menu_btn, Color("#FFF8EE"), Color("#FFE8CC"), 16)
    hud_menu_btn.pressed.connect(_open_pause_menu)
    hud_layer.add_child(hud_menu_btn)

    lbl_pts = Label.new()
    lbl_pts.text = "+0 Poin"
    lbl_pts.position = Vector2(92, 28)
    lbl_pts.size = Vector2(180, 32)
    lbl_pts.add_theme_font_size_override("font_size", 20)
    lbl_pts.add_theme_color_override("font_color", Color("#FFE891"))
    lbl_pts.add_theme_color_override("font_outline_color", Color("#200B38"))
    lbl_pts.add_theme_constant_override("outline_size", 5)
    hud_layer.add_child(lbl_pts)

    lbl_dist = Label.new()
    lbl_dist.text = "0m"
    lbl_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl_dist.position = Vector2(455, 14)
    lbl_dist.size = Vector2(220, 40)
    lbl_dist.add_theme_font_size_override("font_size", 30)
    lbl_dist.add_theme_color_override("font_color", Color("#FFE891"))
    lbl_dist.add_theme_color_override("font_outline_color", Color("#200B38"))
    lbl_dist.add_theme_constant_override("outline_size", 7)
    hud_layer.add_child(lbl_dist)

    lbl_time = Label.new()
    lbl_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl_time.position = Vector2(450, 50)
    lbl_time.size = Vector2(230, 26)
    lbl_time.add_theme_font_size_override("font_size", 14)
    lbl_time.add_theme_color_override("font_color", Color("#FFF3DE"))
    lbl_time.add_theme_color_override("font_outline_color", Color("#200B38"))
    lbl_time.add_theme_constant_override("outline_size", 4)
    hud_layer.add_child(lbl_time)

func _setup_pause_menu() -> void:
    pause_layer = CanvasLayer.new()
    pause_layer.layer = 24
    pause_layer.visible = false
    pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(pause_layer)

    var dim := ColorRect.new()
    dim.size = Vector2(1280, 720)
    dim.color = Color(0.06, 0.08, 0.16, 0.62)
    pause_layer.add_child(dim)

    var card := Panel.new()
    card.position = Vector2(420, 155)
    card.size = Vector2(440, 410)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#200B38"), 18, 5))
    pause_layer.add_child(card)

    var title := Label.new()
    title.text = "MENU PERMAINAN"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.position = Vector2(20, 26)
    title.size = Vector2(400, 44)
    title.add_theme_font_size_override("font_size", 28)
    title.add_theme_color_override("font_color", Color("#200B38"))
    card.add_child(title)

    var btn_resume := Button.new()
    btn_resume.text = "LANJUT MAIN"
    btn_resume.position = Vector2(70, 92)
    btn_resume.size = Vector2(300, 58)
    _style_popup_btn(btn_resume, Color("#69DB7C"), Color("#8CE99A"), 20)
    btn_resume.pressed.connect(_close_pause_menu)
    card.add_child(btn_resume)

    var btn_retry := Button.new()
    btn_retry.text = "ULANGI LEVEL"
    btn_retry.position = Vector2(70, 166)
    btn_retry.size = Vector2(300, 58)
    _style_popup_btn(btn_retry, Color("#FF9408"), Color("#FFB03B"), 20)
    btn_retry.pressed.connect(_on_retry_pressed)
    card.add_child(btn_retry)

    var btn_shop := Button.new()
    btn_shop.text = "TOKO AKSESORIS"
    btn_shop.position = Vector2(70, 240)
    btn_shop.size = Vector2(300, 58)
    _style_popup_btn(btn_shop, Color("#FFE066"), Color("#FFF099"), 20)
    btn_shop.pressed.connect(_on_pause_shop_pressed)
    card.add_child(btn_shop)

    var btn_home := Button.new()
    btn_home.text = "MENU UTAMA"
    btn_home.position = Vector2(70, 314)
    btn_home.size = Vector2(300, 58)
    _style_popup_btn(btn_home, Color("#8AB4F8"), Color("#B8D4FF"), 20)
    btn_home.pressed.connect(_on_main_menu_pressed)
    card.add_child(btn_home)

func _open_pause_menu() -> void:
    if not game_started or game_over or is_paused_menu:
        return
    is_paused_menu = true
    SoundManager.play_tick()
    controls.call("set_active", false)
    pause_layer.visible = true
    get_tree().paused = true

func _close_pause_menu() -> void:
    if not is_paused_menu:
        return
    is_paused_menu = false
    SoundManager.play_tick()
    pause_layer.visible = false
    controls.call("set_active", true)
    get_tree().paused = false

func _make_hud_num(pos: Vector2) -> Label:
    var l := Label.new()
    l.text = "0"
    l.position = pos
    l.size = Vector2(85, 40)
    l.add_theme_font_size_override("font_size", 28)
    l.add_theme_color_override("font_color", Color.WHITE)
    l.add_theme_color_override("font_outline_color", Color("#200B38"))
    l.add_theme_constant_override("outline_size", 7)
    hud_layer.add_child(l)
    return l

func _setup_result_popup() -> void:
    result_layer = CanvasLayer.new()
    result_layer.layer = 22
    result_layer.visible = false
    add_child(result_layer)

    var dim := ColorRect.new()
    dim.size = Vector2(1280, 720)
    dim.color = Color(0.08, 0.08, 0.16, 0.58)
    result_layer.add_child(dim)

    var card := Panel.new()
    card.position = Vector2(280, 115)
    card.size = Vector2(720, 465)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#200B38"), 20, 5))
    result_layer.add_child(card)

    result_title = Label.new()
    result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_title.position = Vector2(20, 24)
    result_title.size = Vector2(680, 50)
    result_title.add_theme_font_size_override("font_size", 32)
    result_title.add_theme_color_override("font_color", Color("#D62246"))
    card.add_child(result_title)

    result_desc = Label.new()
    result_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
    result_desc.position = Vector2(35, 84)
    result_desc.size = Vector2(650, 195)
    result_desc.add_theme_font_size_override("font_size", 19)
    result_desc.add_theme_color_override("font_color", Color("#200B38"))
    card.add_child(result_desc)

    result_btn_retry = Button.new()
    result_btn_retry.text = "ULANGI"
    result_btn_retry.size = Vector2(204, 58)
    _style_popup_btn(result_btn_retry, Color("#FF9408"), Color("#FFB03B"), 18)
    result_btn_retry.pressed.connect(_on_retry_pressed)
    card.add_child(result_btn_retry)

    result_btn_shop = Button.new()
    result_btn_shop.text = "TOKO AKSESORIS"
    result_btn_shop.size = Vector2(204, 58)
    _style_popup_btn(result_btn_shop, Color("#FFE066"), Color("#FFF099"), 17)
    result_btn_shop.pressed.connect(_on_shop_pressed)
    card.add_child(result_btn_shop)

    result_btn_menu = Button.new()
    result_btn_menu.text = "MENU UTAMA"
    result_btn_menu.size = Vector2(204, 58)
    _style_popup_btn(result_btn_menu, Color("#8AB4F8"), Color("#B8D4FF"), 18)
    result_btn_menu.pressed.connect(_on_main_menu_pressed)
    card.add_child(result_btn_menu)

    result_btn_next = Button.new()
    result_btn_next.text = "LEVEL 2 >>"
    result_btn_next.size = Vector2(204, 58)
    _style_popup_btn(result_btn_next, Color("#69DB7C"), Color("#8CE99A"), 18)
    result_btn_next.pressed.connect(_on_next_level_pressed)
    card.add_child(result_btn_next)

func _on_mission_ready() -> void:
    game_started = true
    hud_layer.visible = true
    hud_menu_btn.visible = true
    controls.call("set_active", true)
    controls.call("set_steal_mode", true)
    get_tree().paused = false
    ui_flow.call("show_temp_instruction", "Tekan [LOMPAT CURI / Spasi / Panah Atas] untuk melompat menyambar Ikan Salmon!", 3.0)

func _on_jump_input() -> void:
    if game_started and not game_over and not is_paused_menu and phase == 2:
        cat.call("try_jump")

func _on_roll_input() -> void:
    if game_started and not game_over and not is_paused_menu and phase == 2:
        cat.call("try_roll", true)

func _on_roll_hold_changed(is_holding: bool) -> void:
    holding_roll_btn = is_holding

func _on_steal_hold_changed(is_holding: bool) -> void:
    if is_holding and phase == 1 and not is_paused_menu:
        steal_triggered = true

func _input(event: InputEvent) -> void:
    if not game_started or game_over:
        return
    if event is InputEventKey:
        var ke := event as InputEventKey
        if not ke.pressed or ke.echo:
            return
        if ke.keycode == KEY_ESCAPE:
            if is_paused_menu:
                _close_pause_menu()
            else:
                _open_pause_menu()
            return
        if is_paused_menu:
            return
        if phase == 1:
            if ke.keycode == KEY_UP or ke.keycode == KEY_W or ke.keycode == KEY_SPACE or ke.keycode == KEY_E or ke.keycode == KEY_ENTER:
                steal_triggered = true
        elif phase == 2:
            if ke.keycode == KEY_UP or ke.keycode == KEY_W:
                cat.call("try_jump")
            elif ke.keycode == KEY_SPACE:
                cat.call("try_roll", false)
            elif ke.keycode == KEY_DOWN or ke.keycode == KEY_S:
                cat.call("try_roll", true)

func _process(delta: float) -> void:
    anim_t += delta
    lbl_time.text = str(bg_node.call("get_time_badge_text"))

    if not game_started or game_over or is_paused_menu:
        return

    if phase == 1:
        _process_steal_phase(delta)
    else:
        _process_chase_phase(delta)

    hud_art.queue_redraw()
    queue_redraw()

func _process_steal_phase(delta: float) -> void:
    if steal_leaping:
        steal_leap_t += delta / 0.54
        var t := clampf(steal_leap_t, 0.0, 1.0)
        var p0 := steal_start_pos
        var p1 := Vector2(stall_world_x - 8.0, GROUND_Y - 230.0)
        var p2 := Vector2(stall_world_x + 80.0, GROUND_Y - 28.0)
        var omt := 1.0 - t
        cat.position = (omt * omt) * p0 + (2.0 * omt * t) * p1 + (t * t) * p2

        if (not fish_grabbed) and t >= 0.48:
            fish_grabbed = true
            cat.call("set_carried_fish", "red")
            cat.call("spawn_dust")
            count_red_fish += 1
            lbl_red.text = str(count_red_fish)
            _update_live_points()
            SoundManager.play_coin()
            SoundManager.play_meow()

        if t >= 1.0:
            steal_leaping = false
            cat.set("is_steal_leaping", false)
            cat.call("land_on", GROUND_Y - 28.0)
            _start_endless_chase()
        return

    var launch_x := stall_world_x - 108.0
    if cat.position.x < launch_x:
        var approach_spd := 310.0 if steal_triggered else 155.0
        cat.position.x = move_toward(cat.position.x, launch_x, approach_spd * delta)
        cat.set("is_running_anim", true)
    else:
        cat.set("is_running_anim", false)
        if steal_triggered:
            cat.set("is_steal_leaping", true)
            cat.set("is_grounded", false)
            cat.call("spawn_dust")
            steal_leaping = true
            steal_leap_t = 0.0
            steal_start_pos = cat.position
            SoundManager.play_jump()

func _start_endless_chase() -> void:
    phase = 2
    cat.set("is_running_anim", true)

    controls.call("set_steal_mode", false)
    SoundManager.play_alarm()
    SoundManager.play_char_voice("merchant")
    SoundManager.set_panic_mode(true)

    shout_timer = 0.0
    shout_panel.visible = true
    ui_flow.call("show_temp_instruction", "KABUR! [Panah Atas/W] Lompat 2x  |  [Spasi/Panah Bawah/GULING] Lewat Kolong!", 3.0)

func _update_live_points() -> void:
    run_points = distance_m + (count_red_fish * 15) + (count_blue_fish * 8) + (count_biscuit * 5)
    lbl_pts.text = "+%d Poin" % run_points

func _process_chase_phase(delta: float) -> void:
    cat.position.x = lerpf(cat.position.x, CAT_CHASE_X, 4.5 * delta)

    var hold_roll: bool = holding_roll_btn or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
    cat.set("keep_rolling", hold_roll)

    var max_spd := 410.0 if GameState.current_level == 1 else 470.0
    var accel := 3.2 if GameState.current_level == 1 else 3.8
    run_speed = minf(max_spd, run_speed + accel * delta)
    scroll_x += run_speed * delta
    bg_node.call("set_scroll", scroll_x)

    distance_m = int(scroll_x / 22.0)
    lbl_dist.text = "%dm" % distance_m
    _update_live_points()

    if distance_m > GameState.best_distance:
        GameState.best_distance = distance_m

    if not level_goal_unlocked and distance_m >= LEVEL_GOAL_METERS and GameState.current_level < GameState.max_level:
        level_goal_unlocked = true
        SoundManager.play_victory()
        ui_flow.call("show_temp_instruction", "HEBAT! 150m tercapai & Level 2 terbuka - terus lari kejar rekor!", 3.0)

    chaser_offset = 14.0 + sin(anim_t * 1.6) * 14.0

    shout_timer -= delta
    if shout_timer <= 0.0:
        shout_timer = 3.2
        shout_label.text = shout_lines[shout_idx % shout_lines.size()]
        shout_idx += 1
        SoundManager.play_char_voice("merchant")
    shout_panel.position = Vector2(clampf(65.0 + chaser_offset, 18.0, 420.0), GROUND_Y - 172.0)

    var prev_bottom: float = cat.position.y + 28.0
    var vy: float = float(cat.get("vel_y"))
    vy += 1750.0 * delta
    cat.set("vel_y", vy)
    cat.position.y += vy * delta
    var curr_bottom: float = cat.position.y + 28.0
    var cat_world_x: float = scroll_x + cat.position.x
    var landed := false
    var allow_platform: bool = float(cat.get("pass_through_timer")) <= 0.0

    if vy >= 0.0 and allow_platform:
        for p_item in platforms:
            var p: Dictionary = p_item
            var px: float = float(p["x"])
            var py: float = float(p["y"])
            var pw: float = float(p["w"])
            if cat_world_x > px - 20.0 and cat_world_x < px + pw + 20.0:
                if prev_bottom <= py + 16.0 and curr_bottom >= py:
                    cat.call("land_on", py - 28.0)
                    landed = true
                    break

    if not landed and curr_bottom >= GROUND_Y:
        cat.call("land_on", GROUND_Y - 28.0)
        landed = true

    if not landed and cat.position.y + 28.0 < GROUND_Y - 2.0:
        cat.set("is_grounded", false)

    var has_overhead: bool = false
    for ob_item in obstacles:
        var ob: Dictionary = ob_item
        var k_ob: String = str(ob["kind"])
        if k_ob == "roadblock" or k_ob == "parked_car":
            var ox0: float = float(ob["x"]) - 30.0
            var ox1: float = float(ob["x"]) + float(ob["w"]) + 30.0
            if cat_world_x >= ox0 and cat_world_x <= ox1 and cat.position.y >= GROUND_Y - 58.0:
                has_overhead = true
                break
    cat.set("under_ceiling", has_overhead)

    var cat_box: Rect2 = cat.call("get_hitbox")
    var world_cat_box := Rect2(cat_box.position + Vector2(scroll_x, 0.0), cat_box.size)
    var cat_is_rolling: bool = bool(cat.get("is_rolling"))

    for ob_item in obstacles:
        var ob: Dictionary = ob_item
        if bool(ob["hit"]):
            continue
        var k_ob: String = str(ob["kind"])
        if (k_ob == "roadblock" or k_ob == "parked_car") and cat_is_rolling and cat.position.y >= GROUND_Y - 48.0:
            continue
        var ob_rect := Rect2(
            Vector2(float(ob["x"]) + 10.0, float(ob["y"]) + 8.0),
            Vector2(maxf(12.0, float(ob["w"]) - 20.0), maxf(12.0, float(ob["h"]) - 12.0))
        )
        if world_cat_box.intersects(ob_rect):
            ob["hit"] = true
            _on_hit_obstacle()
            return

    for c_item in collectibles:
        var col: Dictionary = c_item
        if bool(col["collected"]):
            continue
        var c_pos := Vector2(float(col["x"]) - scroll_x, float(col["y"]))
        if c_pos.distance_to(cat.position) < 52.0:
            col["collected"] = true
            SoundManager.play_coin()
            var k: String = str(col["kind"])
            if k == "red":
                count_red_fish += 1
                lbl_red.text = str(count_red_fish)
            elif k == "blue":
                count_blue_fish += 1
                lbl_blue.text = str(count_blue_fish)
            else:
                count_biscuit += 1
                lbl_biscuit.text = str(count_biscuit)
            _update_live_points()

    _generate_chunks_ahead()
    _cleanup_passed_objects()

func _on_hit_obstacle() -> void:
    if game_over:
        return
    hp = 0
    hud_menu_btn.visible = false
    hud_art.queue_redraw()
    _update_live_points()
    GameState.add_points(run_points)
    _trigger_caught_cutscene()

func _trigger_caught_cutscene() -> void:
    game_over = true
    shout_panel.visible = false
    SoundManager.set_panic_mode(false)
    controls.call("set_active", false)
    cat.set("is_running_anim", false)
    cat.position.y = minf(cat.position.y, GROUND_Y - 28.0)

    var min_clear := scroll_x - 120.0
    var max_clear := scroll_x + 1350.0
    obstacles = obstacles.filter(func(o: Dictionary) -> bool:
        var ox: float = float(o["x"])
        return ox < min_clear or ox > max_clear
    )
    collectibles = collectibles.filter(func(c: Dictionary) -> bool:
        var cx: float = float(c["x"])
        return cx < min_clear or cx > max_clear
    )
    queue_redraw()

    var cut := SideCutsceneScript.new()
    add_child(cut)
    cut.connect("cutscene_finished", _show_game_over_popup)
    cut.call("start_sequence", 145.0 + chaser_offset, cat, GROUND_Y)

func _show_game_over_popup() -> void:
    result_title.text = "TERTANGKAP & DITUKAR!"
    result_desc.text = "Pak Pedagang menukar Ikan Salmon dengan Ikan Asin,\nlalu Kak Rina menggendong Donat ke kandang!\n\nJarak: %dm  |  Rekor: %dm\nSalmon: %d  |  Ikan Asin: %d  |  Biskuit: %d\n\nPoin Didapat: +%d  (Total Poin: %d)" % [
        distance_m, GameState.best_distance, count_red_fish, count_blue_fish, count_biscuit,
        run_points, GameState.total_points
    ]

    var can_next: bool = (GameState.current_level < GameState.max_level) and (level_goal_unlocked or distance_m >= LEVEL_GOAL_METERS)
    result_btn_next.visible = can_next
    if can_next:
        result_btn_retry.position = Vector2(132, 304)
        result_btn_next.position = Vector2(384, 304)
        result_btn_shop.position = Vector2(132, 378)
        result_btn_menu.position = Vector2(384, 378)
    else:
        result_btn_retry.position = Vector2(40, 344)
        result_btn_shop.position = Vector2(258, 344)
        result_btn_menu.position = Vector2(476, 344)
    result_layer.visible = true

func _on_retry_pressed() -> void:
    GameState.skip_title_once = true
    GameState.open_shop_once = false
    get_tree().paused = false
    get_tree().reload_current_scene()

func _on_shop_pressed() -> void:
    GameState.open_shop_once = true
    GameState.skip_title_once = false
    get_tree().paused = false
    get_tree().reload_current_scene()

func _on_pause_shop_pressed() -> void:
    if phase == 2 and not game_over and run_points > 0:
        GameState.add_points(run_points)
    _on_shop_pressed()

func _on_main_menu_pressed() -> void:
    if phase == 2 and not game_over and run_points > 0:
        GameState.add_points(run_points)
    GameState.skip_title_once = false
    GameState.open_shop_once = false
    get_tree().paused = false
    get_tree().reload_current_scene()

func _on_next_level_pressed() -> void:
    GameState.current_level += 1
    GameState.skip_title_once = true
    GameState.open_shop_once = false
    get_tree().paused = false
    get_tree().reload_current_scene()

func _generate_chunks_ahead() -> void:
    var target_x := scroll_x + 2200.0
    while next_spawn_x < target_x:
        var pattern := randi() % 6
        var x0 := next_spawn_x

        if pattern == 0:
            platforms.append({"x": x0 + 120.0, "y": GROUND_Y - 128.0, "w": 210.0, "col_idx": 0})
            for i in range(4):
                collectibles.append({"x": x0 + 148.0 + float(i) * 48.0, "y": GROUND_Y - 176.0, "kind": "red", "collected": false})
            for i in range(3):
                collectibles.append({"x": x0 + 405.0 + float(i) * 52.0, "y": GROUND_Y - 26.0, "kind": "biscuit", "collected": false})
            next_spawn_x += 620.0

        elif pattern == 1:
            obstacles.append({"x": x0 + 150.0, "y": GROUND_Y - 110.0, "w": 130.0, "h": 66.0, "kind": "roadblock", "hit": false})
            for i in range(3):
                collectibles.append({"x": x0 + 170.0 + float(i) * 44.0, "y": GROUND_Y - 20.0, "kind": "biscuit", "collected": false})
            next_spawn_x += 680.0

        elif pattern == 2:
            obstacles.append({"x": x0 + 140.0, "y": GROUND_Y - 54.0, "w": 68.0, "h": 54.0, "kind": "watermelon", "hit": false})
            for i in range(4):
                var arc_y := GROUND_Y - 98.0 - sin(float(i) / 3.0 * PI) * 80.0
                collectibles.append({"x": x0 + 102.0 + float(i) * 50.0, "y": arc_y, "kind": "red", "collected": false})
            next_spawn_x += 650.0

        elif pattern == 3:
            obstacles.append({"x": x0 + 135.0, "y": GROUND_Y - 124.0, "w": 170.0, "h": 80.0, "kind": "parked_car", "hit": false})
            for i in range(3):
                collectibles.append({"x": x0 + 168.0 + float(i) * 48.0, "y": GROUND_Y - 20.0, "kind": "biscuit", "collected": false})
            next_spawn_x += 740.0

        elif pattern == 4:
            platforms.append({"x": x0 + 80.0, "y": GROUND_Y - 124.0, "w": 195.0, "col_idx": 1})
            platforms.append({"x": x0 + 325.0, "y": GROUND_Y - 216.0, "w": 205.0, "col_idx": 0})
            for i in range(3):
                collectibles.append({"x": x0 + 118.0 + float(i) * 50.0, "y": GROUND_Y - 170.0, "kind": "blue", "collected": false})
            for i in range(3):
                collectibles.append({"x": x0 + 362.0 + float(i) * 52.0, "y": GROUND_Y - 262.0, "kind": "red", "collected": false})
            next_spawn_x += 670.0

        else:
            var k_low := "fish_bucket" if (randi() % 2 == 0) else "rice_sacks"
            var w_low := 62.0 if k_low == "fish_bucket" else 76.0
            obstacles.append({"x": x0 + 145.0, "y": GROUND_Y - 52.0, "w": w_low, "h": 52.0, "kind": k_low, "hit": false})
            for i in range(3):
                collectibles.append({"x": x0 + 125.0 + float(i) * 50.0, "y": GROUND_Y - 128.0, "kind": "blue", "collected": false})
            next_spawn_x += 650.0

func _cleanup_passed_objects() -> void:
    var cut_x := scroll_x - 360.0
    platforms = platforms.filter(func(p: Dictionary) -> bool: return float(p["x"]) + float(p["w"]) > cut_x)
    obstacles = obstacles.filter(func(o: Dictionary) -> bool: return float(o["x"]) + float(o["w"]) > cut_x)
    collectibles = collectibles.filter(func(c: Dictionary) -> bool: return (not bool(c["collected"])) and float(c["x"]) > cut_x)

func _draw() -> void:
    var outline := Color("#200B38")

    if not bg_node.call("has_custom_bg"):
        draw_rect(Rect2(Vector2(0, GROUND_Y), Vector2(1280, 140)), Color("#5C6773"), true)
        draw_line(Vector2(0, GROUND_Y), Vector2(1280, GROUND_Y), outline, 3.5)

    var stall_sx := stall_world_x - scroll_x
    if stall_sx > -280.0 and stall_sx < 1400.0:
        _draw_starting_two_fish_stall(stall_sx, outline)

    for p_item in platforms:
        var p: Dictionary = p_item
        var sx: float = float(p["x"]) - scroll_x
        var sy: float = float(p["y"])
        var sw: float = float(p["w"])
        if sx + sw < -40.0 or sx > 1320.0:
            continue
        if items_frames.size() >= 5:
            var pt: Texture2D = items_frames[3] if (int(p["col_idx"]) % 2 == 0) else items_frames[4]
            draw_rect(Rect2(Vector2(sx + 8.0, sy + 24.0), Vector2(sw - 16.0, 12.0)), Color("#7A4E32"), true)
            draw_rect(Rect2(Vector2(sx + 8.0, sy + 24.0), Vector2(sw - 16.0, 12.0)), outline, false, 3.0)
            draw_texture_rect(pt, Rect2(Vector2(sx, sy - 6.0), Vector2(sw, 38.0)), false)
        else:
            draw_rect(Rect2(Vector2(sx, sy), Vector2(sw, 22)), Color("#F7C631"), true)
            draw_rect(Rect2(Vector2(sx, sy), Vector2(sw, 22)), outline, false, 3.0)

    for ob_item in obstacles:
        var ob: Dictionary = ob_item
        var ox: float = float(ob["x"]) - scroll_x
        var oy: float = float(ob["y"])
        var ow: float = float(ob["w"])
        var oh: float = float(ob["h"])
        if ox + ow < -80.0 or ox > 1360.0:
            continue
        var kind: String = str(ob["kind"])
        if props_frames.size() >= 6:
            var cx: float = ox + ow * 0.5
            if kind == "roadblock":
                _draw_sprite_grounded(props_frames[1], Vector2(cx, GROUND_Y + 4.0), 120.0)
            elif kind == "parked_car":
                _draw_sprite_grounded(props_frames[2], Vector2(cx, GROUND_Y + 6.0), 132.0)
            elif kind == "watermelon":
                _draw_sprite_grounded(props_frames[3], Vector2(cx, GROUND_Y + 6.0), 78.0)
            elif kind == "fish_bucket":
                _draw_sprite_grounded(props_frames[4], Vector2(cx, GROUND_Y + 6.0), 76.0)
            else:
                _draw_sprite_grounded(props_frames[5], Vector2(cx, GROUND_Y + 6.0), 82.0)
        else:
            draw_rect(Rect2(Vector2(ox, oy), Vector2(ow, oh)), Color("#FF6B00"), true)
            draw_rect(Rect2(Vector2(ox, oy), Vector2(ow, oh)), outline, false, 3.0)

    for c_item in collectibles:
        var col: Dictionary = c_item
        if bool(col["collected"]):
            continue
        var cx: float = float(col["x"]) - scroll_x
        if cx < -40.0 or cx > 1320.0:
            continue
        var cy: float = float(col["y"]) + sin(anim_t * 5.0 + float(col["x"]) * 0.02) * 5.0
        _draw_collectible_icon(self, Vector2(cx, cy), str(col["kind"]), 0.92)

    if phase == 2 and not game_over:
        _draw_chaser_crowd()

func _draw_starting_two_fish_stall(sx: float, outline: Color) -> void:
    var stall_base_y: float = GROUND_Y - 22.0
    var w_tint: Color = bg_node.call("get_world_tint")
    var stall_tint: Color = w_tint.lerp(Color.WHITE, 0.25)

    if props_frames.size() >= 1:
        _draw_sprite_grounded(props_frames[0], Vector2(sx, stall_base_y), 174.0, stall_tint)
    else:
        draw_rect(Rect2(Vector2(sx - 85, stall_base_y - 135), Vector2(170, 135)), Color("#B87B4B") * stall_tint, true)
        draw_rect(Rect2(Vector2(sx - 85, stall_base_y - 135), Vector2(170, 135)), outline, false, 3.5)

    var b_tex: Texture2D = items_frames[1] if items_frames.size() >= 2 else fish_tex["blue"]
    var b_asp: float = float(b_tex.get_width()) / maxf(1.0, float(b_tex.get_height()))
    var bh: float = 24.0
    var bw: float = bh * b_asp
    draw_texture_rect(b_tex, Rect2(Vector2(sx - bw * 0.5, stall_base_y - 60.0), Vector2(bw, bh)), false, stall_tint)

    if not fish_grabbed:
        var r_tex: Texture2D = items_frames[0] if items_frames.size() >= 1 else fish_tex["red"]
        var r_asp: float = float(r_tex.get_width()) / maxf(1.0, float(r_tex.get_height()))
        var rh: float = 34.0
        var rw: float = rh * r_asp
        draw_texture_rect(r_tex, Rect2(Vector2(sx - rw * 0.5, stall_base_y - 110.0), Vector2(rw, rh)), false)

func _draw_chaser_crowd() -> void:
    var base_x := 142.0 + chaser_offset
    var f_warga: int = int(anim_t * 11.0 + 1.0) % 6
    var f_rina: int = int(anim_t * 11.0 + 3.0) % 6
    var f_merch: int = int(anim_t * 11.0) % 6

    if warga_run.size() >= 6:
        _draw_sprite_grounded(warga_run[f_warga], Vector2(base_x - 74.0, GROUND_Y + 4.0), 116.0)
    if rina_run.size() >= 6:
        _draw_sprite_grounded(rina_run[f_rina], Vector2(base_x + 4.0, GROUND_Y + 4.0), 118.0)
    if merchant_run.size() >= 6:
        _draw_sprite_grounded(merchant_run[f_merch], Vector2(base_x + 86.0, GROUND_Y + 4.0), 118.0)

func _draw_sprite_grounded(tex: Texture2D, bottom_center: Vector2, target_h: float, tint: Color = Color.WHITE) -> void:
    var aspect: float = float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
    var dw: float = target_h * aspect
    draw_texture_rect(tex, Rect2(Vector2(bottom_center.x - dw * 0.5, bottom_center.y - target_h), Vector2(dw, target_h)), false, tint)

func _on_hud_draw() -> void:
    for i in range(max_hp):
        var h_pos := Vector2(54.0 + float(i) * 56.0, 42.0)
        if items_frames.size() >= 6:
            var ht: Texture2D = items_frames[5]
            var hasp: float = float(ht.get_width()) / maxf(1.0, float(ht.get_height()))
            var hh: float = 38.0
            var hw: float = hh * hasp
            var h_tint := Color.WHITE if i < hp else Color(0.25, 0.28, 0.42, 0.65)
            hud_art.draw_texture_rect(ht, Rect2(h_pos - Vector2(hw * 0.5, hh * 0.5), Vector2(hw, hh)), false, h_tint)
        else:
            hud_art.draw_circle(h_pos, 16.0, Color("#FF5C77") if i < hp else Color("#283655"))

    _draw_collectible_icon(hud_art, Vector2(720, 42), "red", 1.0)
    _draw_collectible_icon(hud_art, Vector2(868, 42), "blue", 1.0)
    _draw_collectible_icon(hud_art, Vector2(1012, 42), "biscuit", 1.0)

func _draw_collectible_icon(canvas: Node2D, pos: Vector2, kind: String, sc: float) -> void:
    if items_frames.size() >= 3:
        if kind == "red":
            var rt: Texture2D = items_frames[0]
            var r_h: float = 30.0 * sc
            var r_w: float = r_h * (float(rt.get_width()) / maxf(1.0, float(rt.get_height())))
            canvas.draw_texture_rect(rt, Rect2(pos - Vector2(r_w * 0.5, r_h * 0.5), Vector2(r_w, r_h)), false)
        elif kind == "blue":
            var bt: Texture2D = items_frames[1]
            var b_h: float = 26.0 * sc
            var b_w: float = b_h * (float(bt.get_width()) / maxf(1.0, float(bt.get_height())))
            canvas.draw_texture_rect(bt, Rect2(pos - Vector2(b_w * 0.5, b_h * 0.5), Vector2(b_w, b_h)), false)
        else:
            var kt: Texture2D = items_frames[2]
            var k_h: float = 36.0 * sc
            var k_w: float = k_h * (float(kt.get_width()) / maxf(1.0, float(kt.get_height())))
            canvas.draw_texture_rect(kt, Rect2(pos - Vector2(k_w * 0.5, k_h * 0.5), Vector2(k_w, k_h)), false)
        return

    if kind == "red":
        var sz := Vector2(58, 26) * sc
        canvas.draw_texture_rect(fish_tex["red"], Rect2(pos - sz * 0.5, sz), false)
    elif kind == "blue":
        var sz := Vector2(54, 22) * sc
        canvas.draw_texture_rect(fish_tex["blue"], Rect2(pos - sz * 0.5, sz), false)
    else:
        canvas.draw_circle(pos, 12.0 * sc, Color("#FFD43B"))
