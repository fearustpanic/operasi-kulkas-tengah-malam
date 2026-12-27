extends Node2D

const CityBGScript = preload("res://scripts/city_market_bg.gd")
const RunnerCatScript = preload("res://scripts/runner_cat.gd")
const RunnerControlsScript = preload("res://scripts/runner_controls.gd")
const SideCutsceneScript = preload("res://scripts/side_capture_cutscene.gd")
const UiFlowScript = preload("res://scripts/ui_flow.gd")
const AnimActors = preload("res://scripts/anim_actors.gd")

const GROUND_Y := 598.0
const CAT_CHASE_X := 425.0
const LEVEL_GOAL_METERS := 150

var bg_node: Node2D
var cat: Node2D
var controls: CanvasLayer
var ui_flow: CanvasLayer
var hud_layer: CanvasLayer
var hud_art: Node2D

var game_started: bool = false
var game_over: bool = false
var phase: int = 1

var holding_steal: bool = false
var holding_roll_btn: bool = false
var steal_progress: float = 0.0
var steal_duration: float = 0.42
var steal_leaping: bool = false
var steal_leap_t: float = 0.0
var steal_start_pos := Vector2.ZERO
var fish_grabbed: bool = false
var stall_world_x: float = 520.0

var scroll_x: float = 0.0
var run_speed: float = 245.0
var distance_m: int = 0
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
var steal_bar_panel: Panel
var steal_bar: ProgressBar

var result_layer: CanvasLayer
var result_title: Label
var result_desc: Label
var result_btn_retry: Button
var result_btn_next: Button

func _ready() -> void:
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

func _setup_shout_bubble() -> void:
    shout_panel = Panel.new()
    shout_panel.size = Vector2(265, 38)
    shout_panel.visible = false
    shout_panel.z_index = 14
    shout_panel.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#24152E"), 10, 3))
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
    hud_art.draw.connect(_on_hud_draw)
    hud_layer.add_child(hud_art)

    lbl_red = _make_hud_num(Vector2(822, 22))
    lbl_blue = _make_hud_num(Vector2(980, 22))
    lbl_biscuit = _make_hud_num(Vector2(1126, 22))

    lbl_dist = Label.new()
    lbl_dist.text = "0m"
    lbl_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl_dist.position = Vector2(470, 14)
    lbl_dist.size = Vector2(220, 40)
    lbl_dist.add_theme_font_size_override("font_size", 30)
    lbl_dist.add_theme_color_override("font_color", Color("#FFE891"))
    lbl_dist.add_theme_color_override("font_outline_color", Color("#24152E"))
    lbl_dist.add_theme_constant_override("outline_size", 7)
    hud_layer.add_child(lbl_dist)

    lbl_time = Label.new()
    lbl_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl_time.position = Vector2(465, 50)
    lbl_time.size = Vector2(230, 26)
    lbl_time.add_theme_font_size_override("font_size", 14)
    lbl_time.add_theme_color_override("font_color", Color("#FFF3DE"))
    lbl_time.add_theme_color_override("font_outline_color", Color("#24152E"))
    lbl_time.add_theme_constant_override("outline_size", 4)
    hud_layer.add_child(lbl_time)

    steal_bar_panel = Panel.new()
    steal_bar_panel.position = Vector2(450, 646)
    steal_bar_panel.size = Vector2(380, 42)
    steal_bar_panel.visible = false
    steal_bar_panel.add_theme_stylebox_override("panel", _make_style(Color(0.13, 0.08, 0.24, 0.90), Color("#FFE066"), 12, 3))
    hud_layer.add_child(steal_bar_panel)

    var s_lbl := Label.new()
    s_lbl.text = "ANCANG-ANCANG!"
    s_lbl.position = Vector2(14, 9)
    s_lbl.add_theme_font_size_override("font_size", 13)
    s_lbl.add_theme_color_override("font_color", Color("#FFE066"))
    steal_bar_panel.add_child(s_lbl)

    steal_bar = ProgressBar.new()
    steal_bar.position = Vector2(158, 11)
    steal_bar.size = Vector2(204, 20)
    steal_bar.show_percentage = false
    steal_bar.add_theme_stylebox_override("background", _make_style(Color("#2D284A"), Color("#564E7A"), 8, 1))
    steal_bar.add_theme_stylebox_override("fill", _make_style(Color("#EE3316"), Color("#FF922B"), 8, 0))
    steal_bar_panel.add_child(steal_bar)

func _make_hud_num(pos: Vector2) -> Label:
    var l := Label.new()
    l.text = "0"
    l.position = pos
    l.size = Vector2(90, 40)
    l.add_theme_font_size_override("font_size", 28)
    l.add_theme_color_override("font_color", Color.WHITE)
    l.add_theme_color_override("font_outline_color", Color("#24152E"))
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
    card.position = Vector2(320, 145)
    card.size = Vector2(640, 405)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#24152E"), 20, 5))
    result_layer.add_child(card)

    result_title = Label.new()
    result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_title.position = Vector2(20, 26)
    result_title.size = Vector2(600, 52)
    result_title.add_theme_font_size_override("font_size", 34)
    result_title.add_theme_color_override("font_color", Color("#D62246"))
    card.add_child(result_title)

    result_desc = Label.new()
    result_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
    result_desc.position = Vector2(35, 90)
    result_desc.size = Vector2(570, 175)
    result_desc.add_theme_font_size_override("font_size", 19)
    result_desc.add_theme_color_override("font_color", Color("#24152E"))
    card.add_child(result_desc)

    result_btn_retry = Button.new()
    result_btn_retry.text = "ULANGI LEVEL"
    result_btn_retry.position = Vector2(65, 298)
    result_btn_retry.size = Vector2(235, 68)
    _style_popup_btn(result_btn_retry, Color("#FF9408"), Color("#FFB03B"))
    result_btn_retry.pressed.connect(_on_retry_pressed)
    card.add_child(result_btn_retry)

    result_btn_next = Button.new()
    result_btn_next.text = "LEVEL 2 >>"
    result_btn_next.position = Vector2(340, 298)
    result_btn_next.size = Vector2(235, 68)
    _style_popup_btn(result_btn_next, Color("#69DB7C"), Color("#8CE99A"))
    result_btn_next.pressed.connect(_on_next_level_pressed)
    card.add_child(result_btn_next)

func _style_popup_btn(btn: Button, bg: Color, hover: Color) -> void:
    btn.add_theme_stylebox_override("normal", _make_style(bg, Color("#24152E"), 14, 4))
    btn.add_theme_stylebox_override("hover", _make_style(hover, Color("#24152E"), 14, 4))
    btn.add_theme_color_override("font_color", Color("#24152E"))
    btn.add_theme_font_size_override("font_size", 21)

func _on_mission_ready() -> void:
    game_started = true
    hud_layer.visible = true
    controls.call("set_active", true)
    controls.call("set_steal_mode", true)
    get_tree().paused = false
    ui_flow.call("show_temp_instruction", "Tahan [LOMPAT CURI / Spasi / Panah Atas] untuk melompat meraih Ikan Salmon!", 3.0)

func _on_jump_input() -> void:
    if game_started and not game_over and phase == 2:
        cat.call("try_jump")

func _on_roll_input() -> void:
    if game_started and not game_over and phase == 2:
        cat.call("try_roll", true)

func _on_roll_hold_changed(is_holding: bool) -> void:
    holding_roll_btn = is_holding

func _on_steal_hold_changed(is_holding: bool) -> void:
    holding_steal = is_holding

func _input(event: InputEvent) -> void:
    if not game_started or game_over:
        return
    if event is InputEventKey:
        var ke := event as InputEventKey
        if not ke.pressed or ke.echo:
            return
        if phase == 2:
            if ke.keycode == KEY_UP or ke.keycode == KEY_W:
                cat.call("try_jump")
            elif ke.keycode == KEY_SPACE:
                cat.call("try_roll", false)
            elif ke.keycode == KEY_DOWN or ke.keycode == KEY_S:
                cat.call("try_roll", true)

func _process(delta: float) -> void:
    anim_t += delta
    lbl_time.text = str(bg_node.call("get_time_badge_text"))

    if not game_started or game_over:
        return

    if phase == 1:
        _process_steal_phase(delta)
    else:
        _process_chase_phase(delta)

    hud_art.queue_redraw()
    queue_redraw()

func _process_steal_phase(delta: float) -> void:
    if steal_leaping:
        steal_leap_t += delta / 0.56
        var t := clampf(steal_leap_t, 0.0, 1.0)
        var p0 := steal_start_pos
        var p1 := Vector2(stall_world_x - 10.0, GROUND_Y - 215.0)
        var p2 := Vector2(stall_world_x + 76.0, GROUND_Y - 28.0)
        var omt := 1.0 - t
        cat.position = (omt * omt) * p0 + (2.0 * omt * t) * p1 + (t * t) * p2

        if (not fish_grabbed) and t >= 0.48:
            fish_grabbed = true
            cat.call("set_carried_fish", "red")
            cat.call("spawn_dust")
            count_red_fish += 1
            lbl_red.text = str(count_red_fish)
            SoundManager.play_coin()
            SoundManager.play_meow()

        if t >= 1.0:
            steal_leaping = false
            cat.set("is_steal_leaping", false)
            cat.call("land_on", GROUND_Y - 28.0)
            _start_endless_chase()
        return

    var key_steal: bool = holding_steal or Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_ENTER)
    var pounce_x := stall_world_x - 115.0

    if cat.position.x < pounce_x:
        var approach_spd := 260.0 if key_steal else 120.0
        cat.position.x = move_toward(cat.position.x, pounce_x, approach_spd * delta)
        cat.set("is_running_anim", true)
        cat.set("is_crouching_pounce", false)
    else:
        cat.set("is_running_anim", false)
        if key_steal:
            cat.set("is_crouching_pounce", true)
            steal_progress += delta
            steal_bar_panel.visible = true
            steal_bar.value = (steal_progress / steal_duration) * 100.0
            if int(steal_progress * 10.0) != int((steal_progress - delta) * 10.0):
                SoundManager.play_tick()
            if steal_progress >= steal_duration:
                steal_bar_panel.visible = false
                cat.set("is_crouching_pounce", false)
                cat.set("is_steal_leaping", true)
                cat.set("is_grounded", false)
                cat.call("spawn_dust")
                steal_leaping = true
                steal_leap_t = 0.0
                steal_start_pos = cat.position
                SoundManager.play_jump()
        else:
            cat.set("is_crouching_pounce", false)
            if steal_progress > 0.0:
                steal_progress = maxf(0.0, steal_progress - delta * 1.4)
                steal_bar.value = (steal_progress / steal_duration) * 100.0
                steal_bar_panel.visible = steal_progress > 0.05

func _start_endless_chase() -> void:
    phase = 2
    steal_bar_panel.visible = false
    cat.set("is_running_anim", true)

    controls.call("set_steal_mode", false)
    SoundManager.play_alarm()
    SoundManager.play_char_voice("merchant")
    SoundManager.set_panic_mode(true)

    shout_timer = 0.0
    shout_panel.visible = true
    ui_flow.call("show_temp_instruction", "KABUR! [Panah Atas/W] Lompat 2x  |  [Spasi/Panah Bawah/GULING] Lewat Kolong!", 3.0)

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
    shout_panel.position = Vector2(clampf(65.0 + chaser_offset, 18.0, 420.0), GROUND_Y - 156.0 + sin(anim_t * 10.0) * 3.0)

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

    _generate_chunks_ahead()
    _cleanup_passed_objects()

func _on_hit_obstacle() -> void:
    if game_over:
        return
    hp = 0
    hud_art.queue_redraw()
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
    result_desc.text = "Donat pusing menabrak rintangan! Pak Pedagang menarik\nkembali Ikan Salmon mahal dan menukarnya dengan\nIkan Asin biru, lalu Kak Rina menggendongnya ke kandang!\n\nJarak: %dm  |  Rekor: %dm\nIkan Salmon: %d   |   Ikan Asin: %d   |   Biskuit: %d" % [
        distance_m, GameState.best_distance, count_red_fish, count_blue_fish, count_biscuit
    ]

    var can_next: bool = (GameState.current_level < GameState.max_level) and (level_goal_unlocked or distance_m >= LEVEL_GOAL_METERS)
    result_btn_next.visible = can_next
    result_btn_retry.position.x = 65 if can_next else 202
    result_layer.visible = true

func _on_retry_pressed() -> void:
    GameState.skip_title_once = true
    get_tree().paused = false
    get_tree().reload_current_scene()

func _on_next_level_pressed() -> void:
    GameState.current_level += 1
    GameState.skip_title_once = true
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
    var outline := Color("#24152E")

    var stall_sx := stall_world_x - scroll_x
    if stall_sx > -280.0 and stall_sx < 1400.0:
        _draw_starting_stall(stall_sx, outline)

    # Platform atap tenda vektor rapi tanpa kaki melayang
    for p_item in platforms:
        var p: Dictionary = p_item
        var sx: float = float(p["x"]) - scroll_x
        var sy: float = float(p["y"])
        var sw: float = float(p["w"])
        if sx + sw < -40.0 or sx > 1320.0:
            continue
        var c1 := Color("#F7B538") if (int(p["col_idx"]) % 2 == 0) else Color("#20A39E")
        var c2 := Color("#FFF3D6")
        AnimActors.draw_outlined_capsule(self, Vector2(sx + 14, sy + 24), Vector2(sx + sw - 14, sy + 24), Color("#8C5A3C"), 16.0, 5.0)
        var n_st := int(sw / 24.0)
        var step_w := sw / maxf(1.0, float(n_st))
        for i in range(n_st):
            var ax := sx + float(i) * step_w
            var col := c1 if (i % 2 == 0) else c2
            draw_rect(Rect2(Vector2(ax, sy), Vector2(step_w, 16)), col, true)
            draw_circle(Vector2(ax + step_w * 0.5, sy + 16), step_w * 0.5, col)
        draw_rect(Rect2(Vector2(sx, sy), Vector2(sw, 16)), outline, false, 3.0)

    for ob_item in obstacles:
        var ob: Dictionary = ob_item
        var ox: float = float(ob["x"]) - scroll_x
        var oy: float = float(ob["y"])
        var ow: float = float(ob["w"])
        var oh: float = float(ob["h"])
        if ox + ow < -80.0 or ox > 1360.0:
            continue
        var kind: String = str(ob["kind"])
        if kind == "roadblock":
            _draw_orange_roadblock(ox, oy, ow, outline)
        elif kind == "parked_car":
            _draw_parked_car(ox, oy, ow, outline)
        elif kind == "watermelon":
            _draw_watermelon_basket(Vector2(ox + ow * 0.5, GROUND_Y), outline)
        elif kind == "fish_bucket":
            _draw_fish_bucket(Vector2(ox + ow * 0.5, GROUND_Y), outline)
        else:
            _draw_rice_sacks(Vector2(ox + ow * 0.5, GROUND_Y), outline)

    for c_item in collectibles:
        var col: Dictionary = c_item
        if bool(col["collected"]):
            continue
        var cx: float = float(col["x"]) - scroll_x
        if cx < -40.0 or cx > 1320.0:
            continue
        var cy: float = float(col["y"]) + sin(anim_t * 5.0 + float(col["x"]) * 0.02) * 5.0
        var k: String = str(col["kind"])
        if k == "biscuit":
            AnimActors.draw_biscuit(self, Vector2(cx, cy), 1.0)
        else:
            AnimActors.draw_fish(self, Vector2(cx, cy), k, 0.95, anim_t * 3.0 + float(col["x"]) * 0.02)

    if phase == 2 and not game_over:
        _draw_chaser_crowd()

func _draw_starting_stall(sx: float, outline: Color) -> void:
    # Tiang & meja lapak ikan 2 tingkat
    AnimActors.draw_outlined_capsule(self, Vector2(sx - 84, GROUND_Y - 190), Vector2(sx - 84, GROUND_Y - 4), Color("#7A4E32"), 9.0, 4.0)
    AnimActors.draw_outlined_capsule(self, Vector2(sx + 84, GROUND_Y - 190), Vector2(sx + 84, GROUND_Y - 4), Color("#7A4E32"), 9.0, 4.0)
    draw_rect(Rect2(Vector2(sx - 92, GROUND_Y - 96), Vector2(184, 96)), Color("#B87B4B"), true)
    draw_rect(Rect2(Vector2(sx - 92, GROUND_Y - 96), Vector2(184, 96)), outline, false, 3.5)

    # Atap tenda merah-kuning bergelombang
    for i in range(6):
        var col := Color("#EE4B3B") if (i % 2 == 0) else Color("#FFD43B")
        var ax := sx - 96.0 + float(i) * 32.0
        draw_rect(Rect2(Vector2(ax, GROUND_Y - 208), Vector2(32, 28)), col, true)
        draw_circle(Vector2(ax + 16, GROUND_Y - 180), 16.0, col)
    draw_rect(Rect2(Vector2(sx - 96, GROUND_Y - 208), Vector2(192, 28)), outline, false, 3.5)

    # Rak BAWAH: Bak es + Ikan Asin (biru murah)
    draw_rect(Rect2(Vector2(sx - 72, GROUND_Y - 56), Vector2(144, 24)), Color("#D0EBFF"), true)
    draw_rect(Rect2(Vector2(sx - 72, GROUND_Y - 56), Vector2(144, 24)), outline, false, 2.5)
    AnimActors.draw_fish(self, Vector2(sx, GROUND_Y - 46), "blue", 1.1, anim_t * 2.0)

    # Rak ATAS: Bak es + Ikan Salmon (merah mahal) berkilau sampai disambar Donat!
    draw_rect(Rect2(Vector2(sx - 72, GROUND_Y - 108), Vector2(144, 24)), Color("#FFF3BF"), true)
    draw_rect(Rect2(Vector2(sx - 72, GROUND_Y - 108), Vector2(144, 24)), outline, false, 2.5)
    if not fish_grabbed:
        var pulse := 1.0 + sin(anim_t * 6.0) * 0.12
        draw_circle(Vector2(sx, GROUND_Y - 114), 34.0 * pulse, Color(1.0, 0.90, 0.40, 0.28))
        AnimActors.draw_fish(self, Vector2(sx, GROUND_Y - 114), "red", 1.3, anim_t * 3.5)

func _draw_orange_roadblock(ox: float, oy: float, ow: float, outline: Color) -> void:
    # Plang perbaikan jalan oranye dengan kolong bawah lega untuk berguling!
    AnimActors.draw_outlined_capsule(self, Vector2(ox + 12, oy + 16), Vector2(ox + 6, GROUND_Y - 3), Color("#495057"), 7.0, 4.0)
    AnimActors.draw_outlined_capsule(self, Vector2(ox + ow - 12, oy + 16), Vector2(ox + ow - 6, GROUND_Y - 3), Color("#495057"), 7.0, 4.0)
    var blink := 0.55 + 0.45 * absf(sin(anim_t * 8.0 + ox * 0.02))
    for lx in [ox + 20.0, ox + ow - 20.0]:
        draw_circle(Vector2(lx, oy), 18.0 * blink, Color(1.0, 0.65, 0.0, 0.30 * blink))
        draw_circle(Vector2(lx, oy), 8.5, outline)
        draw_circle(Vector2(lx, oy), 6.0, Color("#FFD43B") if blink > 0.7 else Color("#FF6B00"))

    var board := Rect2(Vector2(ox, oy + 10), Vector2(ow, 50))
    draw_rect(board, Color("#FF6B00"), true)
    for sx in range(8, int(ow) - 18, 28):
        var st := PackedVector2Array([
            Vector2(ox + float(sx), oy + 12), Vector2(ox + float(sx) + 12, oy + 12),
            Vector2(ox + float(sx) + 2, oy + 58), Vector2(ox + float(sx) - 8, oy + 58)
        ])
        draw_colored_polygon(st, Color("#FFF8EE"))
    draw_rect(board, outline, false, 3.5)

func _draw_parked_car(ox: float, oy: float, ow: float, outline: Color) -> void:
    var chassis_bot := GROUND_Y - 44.0
    draw_rect(Rect2(Vector2(ox + 16, GROUND_Y - 5), Vector2(ow - 32, 7)), Color(0, 0, 0, 0.25), true)
    for wx in [ox + 26.0, ox + ow - 26.0]:
        draw_circle(Vector2(wx, GROUND_Y - 19.0), 19.0, outline)
        draw_circle(Vector2(wx, GROUND_Y - 19.0), 14.5, Color("#2B2D42"))
        draw_circle(Vector2(wx, GROUND_Y - 19.0), 7.0, Color("#CED4DA"))
    draw_rect(Rect2(Vector2(ox + 18, oy), Vector2(ow - 38, 42)), Color("#EBF8FF"), true)
    draw_rect(Rect2(Vector2(ox + 18, oy), Vector2(ow - 38, 42)), outline, false, 3.5)
    draw_rect(Rect2(Vector2(ox, chassis_bot - 42), Vector2(ow, 42)), Color("#5DA9E9"), true)
    draw_rect(Rect2(Vector2(ox, chassis_bot - 42), Vector2(ow, 42)), outline, false, 3.5)
    draw_rect(Rect2(Vector2(ox + 26, oy + 8), Vector2(36, 26)), Color("#233D5A"), true)
    draw_rect(Rect2(Vector2(ox + 70, oy + 8), Vector2(64, 26)), Color("#233D5A"), true)
    draw_rect(Rect2(Vector2(ox + 4, chassis_bot - 18), Vector2(ow - 8, 7)), Color("#FF9408"), true)
    draw_rect(Rect2(Vector2(ox + 2, chassis_bot - 32), Vector2(8, 12)), Color("#FFE066"), true)
    draw_rect(Rect2(Vector2(ox + ow - 10, chassis_bot - 32), Vector2(8, 12)), Color("#FF595E"), true)

func _draw_watermelon_basket(c: Vector2, outline: Color) -> void:
    draw_circle(c + Vector2(-12, -38), 17.5, outline)
    draw_circle(c + Vector2(-12, -38), 14.8, Color("#40C057"))
    draw_arc(c + Vector2(-12, -38), 10.5, -1.0, 1.4, 10, Color("#2B8A3E"), 3.0, true)
    draw_circle(c + Vector2(14, -36), 13.5, outline)
    draw_circle(c + Vector2(14, -36), 11.0, Color("#FF922B"))
    draw_circle(c + Vector2(3, -47), 10.5, outline)
    draw_circle(c + Vector2(3, -47), 8.2, Color("#FA5252"))
    AnimActors.draw_outlined_capsule(self, c + Vector2(-20, -16), c + Vector2(20, -16), Color("#D99B58"), 28.0, 5.0)
    AnimActors.draw_outlined_capsule(self, c + Vector2(-22, -26), c + Vector2(22, -26), Color("#F2C48D"), 7.0, 4.0)

func _draw_fish_bucket(c: Vector2, outline: Color) -> void:
    AnimActors.draw_fish(self, c + Vector2(0, -45), "blue", 0.9, anim_t * 2.5)
    AnimActors.draw_outlined_capsule(self, c + Vector2(-13, -20), c + Vector2(13, -20), Color("#339AF0"), 34.0, 5.0)
    AnimActors.draw_outlined_capsule(self, c + Vector2(-19, -34), c + Vector2(19, -34), Color("#D0EBFF"), 7.5, 4.0)

func _draw_rice_sacks(c: Vector2, outline: Color) -> void:
    for off in [Vector2(-16, -18), Vector2(16, -18), Vector2(0, -37)]:
        draw_set_transform(c + off, 0.0, Vector2(1.25, 0.85))
        draw_circle(Vector2.ZERO, 19.5, outline)
        draw_circle(Vector2.ZERO, 16.8, Color("#E9D8A6"))
        draw_circle(Vector2(0, -4), 9.5, Color("#FFF4D6"))
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        draw_line(c + off + Vector2(-10, -14), c + off + Vector2(10, -14), Color("#CA6702"), 3.0, true)

func _draw_chaser_crowd() -> void:
    # 3 Pengejar dengan animasi sendi kaki-lutut-lengan 60 FPS!
    var base_x := 142.0 + chaser_offset
    var ph := anim_t * 14.5
    AnimActors.draw_human(self, Vector2(base_x - 68.0, GROUND_Y), "warga", ph + 1.2, false, "run", 0.4, "none", false)
    AnimActors.draw_human(self, Vector2(base_x + 6.0, GROUND_Y), "rina", ph + 2.4, false, "run", 0.5, "none", false)
    AnimActors.draw_human(self, Vector2(base_x + 86.0, GROUND_Y), "merchant", ph, false, "run", 0.7, "none", false)

func _on_hud_draw() -> void:
    for i in range(max_hp):
        AnimActors.draw_heart(hud_art, Vector2(54.0 + float(i) * 54.0, 42.0), i < hp, 1.05)

    AnimActors.draw_fish(hud_art, Vector2(782, 42), "red", 0.92, anim_t * 2.0)
    AnimActors.draw_fish(hud_art, Vector2(942, 42), "blue", 0.92, anim_t * 2.0)
    AnimActors.draw_biscuit(hud_art, Vector2(1092, 42), 1.05)
