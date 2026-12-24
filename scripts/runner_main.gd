extends Node2D

const CityBGScript = preload("res://scripts/city_market_bg.gd")
const RunnerCatScript = preload("res://scripts/runner_cat.gd")
const RunnerControlsScript = preload("res://scripts/runner_controls.gd")
const SideCutsceneScript = preload("res://scripts/side_capture_cutscene.gd")
const UiFlowScript = preload("res://scripts/ui_flow.gd")
const PixelSprites = preload("res://scripts/pixel_sprites.gd")

const GROUND_Y := 565.0
const CAT_CHASE_X := 355.0
const LEVEL_GOAL_METERS := 300

var bg_node: Node2D
var cat: Node2D
var controls: CanvasLayer
var ui_flow: CanvasLayer
var hud_layer: CanvasLayer
var hud_art: Node2D
var fish_tex: Dictionary = {}

var game_started: bool = false
var game_over: bool = false
var phase: int = 1
var holding_steal: bool = false
var steal_progress: float = 0.0
var steal_duration: float = 0.90
var stall_world_x: float = 550.0

var scroll_x: float = 0.0
var run_speed: float = 340.0
var distance_m: int = 0
var level_goal_unlocked: bool = false
var anim_t: float = 0.0

# Nyawa hanya 1 hati: sekali menabrak langsung pusing "Aduhh!" & tertangkap!
var max_hp: int = 1
var hp: int = 1

var count_red_fish: int = 0
var count_blue_fish: int = 0
var count_biscuit: int = 0

var next_spawn_x: float = 920.0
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
    "TANGKAP KUCING OREN ITU!",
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
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    fish_tex = PixelSprites.make_fish_textures()

    SoundManager.set_panic_mode(false)
    SoundManager.play_bgm("cute")

    bg_node = CityBGScript.new()
    add_child(bg_node)

    cat = RunnerCatScript.new()
    cat.position = Vector2(260.0, GROUND_Y - 28.0)
    add_child(cat)

    controls = RunnerControlsScript.new()
    controls.connect("jump_pressed", _on_jump_input)
    controls.connect("roll_pressed", _on_roll_input)
    controls.connect("steal_changed", _on_steal_hold_changed)
    add_child(controls)

    _setup_hud()
    _setup_shout_bubble()
    _setup_result_popup()

    ui_flow = UiFlowScript.new()
    ui_flow.connect("mission_ready", _on_mission_ready)
    add_child(ui_flow)

    run_speed = 340.0 if GameState.current_level == 1 else 400.0
    _generate_chunks_ahead()
    get_tree().paused = true

func _make_style(bg: Color, border: Color, radius: int = 20, bw: int = 3) -> StyleBoxFlat:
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
    shout_panel.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#EE3316"), 16, 3))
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

    lbl_red = _make_hud_num(Vector2(808, 22))
    lbl_blue = _make_hud_num(Vector2(968, 22))
    lbl_biscuit = _make_hud_num(Vector2(1118, 22))

    lbl_dist = Label.new()
    lbl_dist.text = "0m"
    lbl_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl_dist.position = Vector2(470, 14)
    lbl_dist.size = Vector2(220, 40)
    lbl_dist.add_theme_font_size_override("font_size", 30)
    lbl_dist.add_theme_color_override("font_color", Color("#FFE891"))
    lbl_dist.add_theme_color_override("font_outline_color", Color("#200B38"))
    lbl_dist.add_theme_constant_override("outline_size", 7)
    hud_layer.add_child(lbl_dist)

    lbl_time = Label.new()
    lbl_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl_time.position = Vector2(465, 50)
    lbl_time.size = Vector2(230, 26)
    lbl_time.add_theme_font_size_override("font_size", 14)
    lbl_time.add_theme_color_override("font_color", Color("#FFF3DE"))
    lbl_time.add_theme_color_override("font_outline_color", Color("#200B38"))
    lbl_time.add_theme_constant_override("outline_size", 4)
    hud_layer.add_child(lbl_time)

    steal_bar_panel = Panel.new()
    steal_bar_panel.position = Vector2(440, 622)
    steal_bar_panel.size = Vector2(380, 44)
    steal_bar_panel.visible = false
    steal_bar_panel.add_theme_stylebox_override("panel", _make_style(Color(0.13, 0.08, 0.24, 0.90), Color("#FFE066"), 20, 3))
    hud_layer.add_child(steal_bar_panel)

    var s_lbl := Label.new()
    s_lbl.text = "CURI IKAN SALMON"
    s_lbl.position = Vector2(14, 10)
    s_lbl.add_theme_font_size_override("font_size", 13)
    s_lbl.add_theme_color_override("font_color", Color("#FFE066"))
    steal_bar_panel.add_child(s_lbl)

    steal_bar = ProgressBar.new()
    steal_bar.position = Vector2(158, 12)
    steal_bar.size = Vector2(204, 20)
    steal_bar.show_percentage = false
    steal_bar.add_theme_stylebox_override("background", _make_style(Color("#2D284A"), Color("#564E7A"), 10, 1))
    steal_bar.add_theme_stylebox_override("fill", _make_style(Color("#EE3316"), Color("#FF922B"), 10, 0))
    steal_bar_panel.add_child(steal_bar)

func _make_hud_num(pos: Vector2) -> Label:
    var l := Label.new()
    l.text = "0"
    l.position = pos
    l.size = Vector2(90, 40)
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
    card.position = Vector2(320, 145)
    card.size = Vector2(640, 405)
    card.add_theme_stylebox_override("panel", _make_style(Color("#FFF8EE"), Color("#FF9408"), 34, 5))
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
    result_desc.add_theme_color_override("font_color", Color("#200B38"))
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
    btn.add_theme_stylebox_override("normal", _make_style(bg, Color("#200B38"), 28, 3))
    btn.add_theme_stylebox_override("hover", _make_style(hover, Color("#200B38"), 28, 3))
    btn.add_theme_color_override("font_color", Color("#200B38"))
    btn.add_theme_font_size_override("font_size", 21)

func _on_mission_ready() -> void:
    game_started = true
    hud_layer.visible = true
    controls.call("set_active", true)
    controls.call("set_steal_mode", true)
    get_tree().paused = false
    ui_flow.call("show_temp_instruction", "Tahan [CURI / E / Spasi] untuk mencuri Ikan Salmon di rak atas!", 3.0)

func _on_jump_input() -> void:
    if game_started and not game_over and phase == 2:
        cat.call("try_jump")

func _on_roll_input() -> void:
    if game_started and not game_over and phase == 2:
        cat.call("try_roll", true)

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
    var key_steal: bool = holding_steal or Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER)
    var target_x := stall_world_x - 74.0

    if cat.position.x < target_x:
        var approach_spd := 250.0 if key_steal else 95.0
        cat.position.x = move_toward(cat.position.x, target_x, approach_spd * delta)
        cat.set("is_running_anim", true)
    else:
        cat.set("is_running_anim", false)

    if key_steal and cat.position.x >= target_x - 16.0:
        steal_progress += delta
        steal_bar_panel.visible = true
        steal_bar.value = (steal_progress / steal_duration) * 100.0
        if int(steal_progress * 10.0) != int((steal_progress - delta) * 10.0):
            SoundManager.play_tick()
        if steal_progress >= steal_duration:
            _start_endless_chase()
    elif steal_progress > 0.0:
        steal_progress = maxf(0.0, steal_progress - delta * 1.4)
        steal_bar.value = (steal_progress / steal_duration) * 100.0
        steal_bar_panel.visible = steal_progress > 0.05

func _start_endless_chase() -> void:
    phase = 2
    steal_bar_panel.visible = false
    cat.call("set_carried_fish", "red")
    cat.set("is_running_anim", true)
    count_red_fish += 1
    lbl_red.text = str(count_red_fish)

    controls.call("set_steal_mode", false)
    SoundManager.play_alarm()
    SoundManager.play_meow()
    SoundManager.set_panic_mode(true)
    SoundManager.speak_dialog("Woi! Ikan Salmon mahal dicuri! Kejar kucing gembul itu!", 0.95, 1.12)

    shout_timer = 0.0
    shout_panel.visible = true
    ui_flow.call("show_temp_instruction", "WARGA MENGEJAR! [Panah Atas/W] Lompat 2x  |  [Spasi/Panah Bawah] Berguling!", 3.0)

func _process_chase_phase(delta: float) -> void:
    cat.position.x = lerpf(cat.position.x, CAT_CHASE_X, 4.5 * delta)

    var max_spd := 640.0 if GameState.current_level == 1 else 720.0
    run_speed = minf(max_spd, run_speed + 7.5 * delta)
    scroll_x += run_speed * delta
    bg_node.call("set_scroll", scroll_x)

    distance_m = int(scroll_x / 22.0)
    lbl_dist.text = "%dm" % distance_m
    if distance_m > GameState.best_distance:
        GameState.best_distance = distance_m

    if not level_goal_unlocked and distance_m >= LEVEL_GOAL_METERS and GameState.current_level < GameState.max_level:
        level_goal_unlocked = true
        SoundManager.play_victory()
        ui_flow.call("show_temp_instruction", "300m TERCAPAI! Level 2 terbuka - terus lari kejar rekor!", 3.0)

    # Pengejar bergerak dinamis tepat di belakang Donat di atas jalan aspal yang utuh
    chaser_offset = 18.0 + sin(anim_t * 1.8) * 16.0

    shout_timer -= delta
    if shout_timer <= 0.0:
        shout_timer = 2.6
        shout_label.text = shout_lines[shout_idx % shout_lines.size()]
        shout_idx += 1
    shout_panel.position = Vector2(clampf(36.0 + chaser_offset, 12.0, 420.0), GROUND_Y - 148.0 + sin(anim_t * 10.0) * 3.0)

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
            if cat_world_x > px - 18.0 and cat_world_x < px + pw + 18.0:
                if prev_bottom <= py + 15.0 and curr_bottom >= py:
                    cat.call("land_on", py - 28.0)
                    landed = true
                    break

    if not landed and curr_bottom >= GROUND_Y:
        cat.call("land_on", GROUND_Y - 28.0)
        landed = true

    if not landed and cat.position.y + 28.0 < GROUND_Y - 2.0:
        cat.set("is_grounded", false)

    var cat_box: Rect2 = cat.call("get_hitbox")
    var world_cat_box := Rect2(cat_box.position + Vector2(scroll_x, 0.0), cat_box.size)

    for ob_item in obstacles:
        var ob: Dictionary = ob_item
        if bool(ob["hit"]):
            continue
        var ob_rect := Rect2(Vector2(float(ob["x"]), float(ob["y"])), Vector2(float(ob["w"]), float(ob["h"])))
        if world_cat_box.intersects(ob_rect):
            ob["hit"] = true
            _on_hit_obstacle()
            return

    for c_item in collectibles:
        var col: Dictionary = c_item
        if bool(col["collected"]):
            continue
        var c_pos := Vector2(float(col["x"]) - scroll_x, float(col["y"]))
        if c_pos.distance_to(cat.position) < 46.0:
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

    var cut := SideCutsceneScript.new()
    add_child(cut)
    cut.connect("cutscene_finished", _show_game_over_popup)
    cut.call("start_sequence", 125.0 + chaser_offset, cat, GROUND_Y)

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
    SoundManager.stop_dialog()
    GameState.skip_title_once = true
    get_tree().paused = false
    get_tree().reload_current_scene()

func _on_next_level_pressed() -> void:
    SoundManager.stop_dialog()
    GameState.current_level += 1
    GameState.skip_title_once = true
    get_tree().paused = false
    get_tree().reload_current_scene()

func _generate_chunks_ahead() -> void:
    var target_x := scroll_x + 2100.0
    while next_spawn_x < target_x:
        var pattern := randi() % 5
        var x0 := next_spawn_x

        if pattern == 0:
            # Plang Perbaikan Penutup Jalan Berwarna Oranye (GULING di kolongnya!) + Biskuit di bawah
            obstacles.append({"x": x0 + 90.0, "y": GROUND_Y - 110.0, "w": 124.0, "h": 78.0, "kind": "roadblock", "hit": false})
            for i in range(3):
                collectibles.append({"x": x0 + 106.0 + float(i) * 44.0, "y": GROUND_Y - 20.0, "kind": "biscuit", "collected": false})
            next_spawn_x += 410.0

        elif pattern == 1:
            # Keranjang Semangka & Jeruk Pasar (LOMPAT!) + lengkungan Ikan Salmon
            obstacles.append({"x": x0 + 85.0, "y": GROUND_Y - 56.0, "w": 66.0, "h": 56.0, "kind": "watermelon", "hit": false})
            for i in range(4):
                var arc_y := GROUND_Y - 96.0 - sin(float(i) / 3.0 * PI) * 85.0
                collectibles.append({"x": x0 + 48.0 + float(i) * 52.0, "y": arc_y, "kind": "red", "collected": false})
            next_spawn_x += 390.0

        elif pattern == 2:
            # Mobil Pasar Terparkir (GULING melewati kolong mobil!) + Biskuit di kolong & Ikan Salmon di atas atap
            obstacles.append({"x": x0 + 75.0, "y": GROUND_Y - 118.0, "w": 162.0, "h": 86.0, "kind": "parked_car", "hit": false})
            for i in range(3):
                collectibles.append({"x": x0 + 108.0 + float(i) * 46.0, "y": GROUND_Y - 20.0, "kind": "biscuit", "collected": false})
            for i in range(3):
                collectibles.append({"x": x0 + 102.0 + float(i) * 52.0, "y": GROUND_Y - 165.0, "kind": "red", "collected": false})
            next_spawn_x += 460.0

        elif pattern == 3:
            # 2 Platform Tenda Bertingkat + Karung Beras Gembung
            platforms.append({"x": x0 + 40.0, "y": 445.0, "w": 165.0, "col_idx": 1})
            platforms.append({"x": x0 + 250.0, "y": 340.0, "w": 175.0, "col_idx": 2})
            obstacles.append({"x": x0 + 275.0, "y": GROUND_Y - 56.0, "w": 72.0, "h": 56.0, "kind": "rice_sacks", "hit": false})
            for i in range(3):
                collectibles.append({"x": x0 + 68.0 + float(i) * 46.0, "y": 398.0, "kind": "blue", "collected": false})
            for i in range(3):
                collectibles.append({"x": x0 + 280.0 + float(i) * 52.0, "y": 292.0, "kind": "red", "collected": false})
            next_spawn_x += 535.0

        else:
            # Kombo Jalanan: Ember Ikan (LOMPAT!) -> Plang Perbaikan Jalan Oranye (GULING!) + Tenda di atas
            obstacles.append({"x": x0 + 50.0, "y": GROUND_Y - 52.0, "w": 56.0, "h": 52.0, "kind": "fish_bucket", "hit": false})
            obstacles.append({"x": x0 + 250.0, "y": GROUND_Y - 110.0, "w": 124.0, "h": 78.0, "kind": "roadblock", "hit": false})
            platforms.append({"x": x0 + 235.0, "y": 395.0, "w": 155.0, "col_idx": 0})
            for i in range(3):
                collectibles.append({"x": x0 + 265.0 + float(i) * 46.0, "y": 348.0, "kind": "blue", "collected": false})
            next_spawn_x += 520.0

func _cleanup_passed_objects() -> void:
    var cut_x := scroll_x - 360.0
    platforms = platforms.filter(func(p: Dictionary) -> bool: return float(p["x"]) + float(p["w"]) > cut_x)
    obstacles = obstacles.filter(func(o: Dictionary) -> bool: return float(o["x"]) + float(o["w"]) > cut_x)
    collectibles = collectibles.filter(func(c: Dictionary) -> bool: return (not bool(c["collected"])) and float(c["x"]) > cut_x)

func _draw() -> void:
    var outline := Color("#200B38")

    _draw_japanese_street_road(outline)

    var stall_sx := stall_world_x - scroll_x
    if stall_sx > -280.0 and stall_sx < 1400.0:
        _draw_starting_two_fish_stall(stall_sx, outline)

    var plat_tops := [Color("#F7C631"), Color("#18A88C"), Color("#FF758F"), Color("#4EA8DE")]
    for p_item in platforms:
        var p: Dictionary = p_item
        var sx: float = float(p["x"]) - scroll_x
        var sy: float = float(p["y"])
        var sw: float = float(p["w"])
        if sx + sw < -40.0 or sx > 1320.0:
            continue
        var top_col: Color = plat_tops[int(p["col_idx"]) % plat_tops.size()]
        draw_rect(Rect2(Vector2(sx + 6, sy + 12), Vector2(sw - 12, 22)), Color("#6B4C3B"), true)
        draw_rect(Rect2(Vector2(sx + 6, sy + 12), Vector2(sw - 12, 22)), outline, false, 3.0)
        draw_rect(Rect2(Vector2(sx, sy), Vector2(sw, 16)), top_col, true)
        draw_rect(Rect2(Vector2(sx, sy), Vector2(sw, 16)), outline, false, 3.0)
        for bx in range(int(sx + 12), int(sx + sw - 8), 22):
            draw_circle(Vector2(bx, sy + 16), 7.5, top_col)

    for ob_item in obstacles:
        var ob: Dictionary = ob_item
        var ox: float = float(ob["x"]) - scroll_x
        var oy: float = float(ob["y"])
        var ow: float = float(ob["w"])
        var oh: float = float(ob["h"])
        if ox + ow < -60.0 or ox > 1340.0:
            continue
        var kind: String = str(ob["kind"])
        if kind == "watermelon":
            _draw_watermelon_basket(Vector2(ox + ow * 0.5, oy + oh), outline)
        elif kind == "fish_bucket":
            _draw_fish_bucket(Vector2(ox + ow * 0.5, oy + oh), outline)
        elif kind == "rice_sacks":
            _draw_rice_sacks(Vector2(ox + ow * 0.5, oy + oh), outline)
        elif kind == "parked_car":
            _draw_parked_car(ox, oy, ow, oh, outline)
        else:
            _draw_orange_roadblock(ox, oy, ow, oh, outline)

    for c_item in collectibles:
        var col: Dictionary = c_item
        if bool(col["collected"]):
            continue
        var cx: float = float(col["x"]) - scroll_x
        if cx < -40.0 or cx > 1320.0:
            continue
        var cy: float = float(col["y"]) + sin(anim_t * 5.0 + float(col["x"]) * 0.02) * 5.0
        _draw_collectible_icon(self, Vector2(cx, cy), str(col["kind"]), 1.0)

    if phase == 2 and not game_over:
        _draw_chaser_crowd(outline)

func _draw_japanese_street_road(outline: Color) -> void:
    # Jalan aspal & trotoar pasar yang utuh (tanpa genangan air!)
    draw_rect(Rect2(Vector2(0, GROUND_Y), Vector2(1280, 18)), Color("#C9D1D9"), true)
    draw_rect(Rect2(Vector2(0, GROUND_Y + 18), Vector2(1280, 140)), Color("#5C6773"), true)
    draw_line(Vector2(0, GROUND_Y), Vector2(1280, GROUND_Y), outline, 3.5)
    draw_line(Vector2(0, GROUND_Y + 18), Vector2(1280, GROUND_Y + 18), Color("#3A424D"), 3.0)

    var dash_w := 140.0
    var base_x := -fposmod(scroll_x, dash_w)
    for i in range(-1, 11):
        var tx := base_x + float(i) * dash_w
        draw_line(Vector2(tx, GROUND_Y), Vector2(tx, GROUND_Y + 18), Color("#8B95A1"), 2.0)
        draw_rect(Rect2(Vector2(tx + 18, GROUND_Y + 62), Vector2(68, 10)), Color("#EDF2F7"), true)

func _draw_orange_roadblock(ox: float, oy: float, ow: float, oh: float, outline: Color) -> void:
    # Plang Perbaikan Penutup Jalan Berwarna Oranye (kolong bawah terbuka lebar untuk BERGULING!)
    var leg_col := Color("#495057")
    var orange_col := Color("#FF6B00")
    var white_col := Color("#FFF8EE")

    # Kaki penyangga tipis di ujung kiri & kanan menyentuh trotoar
    draw_line(Vector2(ox + 10, oy + 18), Vector2(ox + 4, GROUND_Y), outline, 8.0)
    draw_line(Vector2(ox + 10, oy + 18), Vector2(ox + 4, GROUND_Y), leg_col, 4.0)
    draw_line(Vector2(ox + ow - 10, oy + 18), Vector2(ox + ow - 4, GROUND_Y), outline, 8.0)
    draw_line(Vector2(ox + ow - 10, oy + 18), Vector2(ox + ow - 4, GROUND_Y), leg_col, 4.0)

    # Lampu peringatan oranye berkedip di puncak kiri & kanan plang
    var blink := 0.55 + 0.45 * absf(sin(anim_t * 8.0 + ox * 0.02))
    for lx in [ox + 18.0, ox + ow - 18.0]:
        draw_circle(Vector2(lx, oy + 4), 16.0 * blink, Color(1.0, 0.55, 0.0, 0.32 * blink))
        draw_circle(Vector2(lx, oy + 4), 8.0, outline)
        draw_circle(Vector2(lx, oy + 4), 5.8, Color("#FFB703") if blink > 0.7 else orange_col)

    # Papan palang utama berwarna Oranye Terang dengan garis putih diagonal (y = oy+14 .. GROUND_Y-36)
    var board_rect := Rect2(Vector2(ox, oy + 14), Vector2(ow, 56))
    draw_rect(board_rect, orange_col, true)
    # Garis-garis strip putih tegas khas plang proyek jalan
    for sx in range(8, int(ow) - 18, 28):
        var stripe := PackedVector2Array([
            Vector2(ox + float(sx), oy + 16),
            Vector2(ox + float(sx) + 12.0, oy + 16),
            Vector2(ox + float(sx) + 2.0, oy + 68),
            Vector2(ox + float(sx) - 8.0, oy + 68)
        ])
        draw_colored_polygon(stripe, white_col)
    draw_rect(board_rect, outline, false, 3.5)

    # Bayangan tipis di aspal menandakan celah kolong terbuka
    draw_rect(Rect2(Vector2(ox + 14, GROUND_Y - 4), Vector2(ow - 28, 6)), Color(0, 0, 0, 0.22), true)

func _draw_parked_car(ox: float, oy: float, ow: float, oh: float, outline: Color) -> void:
    # Mobil Boks / Van Pasar Terparkir (kolong tinggi antara roda depan & belakang untuk BERGULING!)
    var body_col := Color("#4EA8DE")
    var roof_col := Color("#EBF8FF")
    var chassis_bottom := GROUND_Y - 34.0

    # Bayangan kolong mobil di aspal
    draw_rect(Rect2(Vector2(ox + 14, GROUND_Y - 5), Vector2(ow - 28, 8)), Color(0, 0, 0, 0.26), true)

    # Roda kiri & kanan di ujung mobil (menyisakan kolong luas di tengah!)
    for wx in [ox + 26.0, ox + ow - 26.0]:
        draw_circle(Vector2(wx, GROUND_Y - 17.0), 17.0, outline)
        draw_circle(Vector2(wx, GROUND_Y - 17.0), 13.0, Color("#2B2D42"))
        draw_circle(Vector2(wx, GROUND_Y - 17.0), 6.5, Color("#CED4DA"))

    # Badan mobil kotak-bulat khas mobil kei-van pasar Jepang (di atas kolong!)
    var lower_rect := Rect2(Vector2(ox, chassis_bottom - 44.0), Vector2(ow, 44.0))
    var upper_rect := Rect2(Vector2(ox + 14.0, oy + 4.0), Vector2(ow - 34.0, 44.0))
    draw_rect(upper_rect, roof_col, true)
    draw_rect(upper_rect, outline, false, 3.5)
    draw_rect(lower_rect, body_col, true)
    draw_rect(lower_rect, outline, false, 3.5)

    # Garis aksen oranye di samping mobil & bumper depan-belakang
    draw_rect(Rect2(Vector2(ox + 4, chassis_bottom - 22.0), Vector2(ow - 8, 8)), Color("#FF9408"), true)
    draw_rect(Rect2(Vector2(ox - 4, chassis_bottom - 10.0), Vector2(14, 10)), Color("#ADB5BD"), true)
    draw_rect(Rect2(Vector2(ox + ow - 10, chassis_bottom - 10.0), Vector2(14, 10)), Color("#ADB5BD"), true)

    # Kaca jendela depan & samping
    draw_rect(Rect2(Vector2(ox + 22, oy + 12), Vector2(36, 26)), Color("#1D3557"), true)
    draw_rect(Rect2(Vector2(ox + 66, oy + 12), Vector2(66, 26)), Color("#1D3557"), true)
    draw_line(Vector2(ox + 26, oy + 32), Vector2(ox + 42, oy + 16), Color(1, 1, 1, 0.35), 3.0)

    # Lampu depan kuning & lampu belakang merah
    draw_rect(Rect2(Vector2(ox + 2, chassis_bottom - 34.0), Vector2(8, 12)), Color("#FFE066"), true)
    draw_rect(Rect2(Vector2(ox + ow - 10, chassis_bottom - 34.0), Vector2(8, 12)), Color("#FF595E"), true)

func _draw_starting_two_fish_stall(sx: float, outline: Color) -> void:
    draw_line(Vector2(sx - 88, 360), Vector2(sx - 88, GROUND_Y), outline, 7.0)
    draw_line(Vector2(sx + 88, 360), Vector2(sx + 88, GROUND_Y), outline, 7.0)
    draw_rect(Rect2(Vector2(sx - 94, 466), Vector2(188, GROUND_Y - 466)), Color("#B87B4B"), true)
    draw_rect(Rect2(Vector2(sx - 94, 466), Vector2(188, GROUND_Y - 466)), outline, false, 3.5)

    draw_rect(Rect2(Vector2(sx - 98, 346), Vector2(196, 32)), Color("#F7C631"), true)
    for i in range(0, 192, 32):
        draw_rect(Rect2(Vector2(sx - 98 + float(i), 346), Vector2(16, 32)), Color("#EE3316"), true)
    draw_rect(Rect2(Vector2(sx - 98, 346), Vector2(196, 32)), outline, false, 3.5)

    draw_rect(Rect2(Vector2(sx - 76, 514), Vector2(152, 26)), Color("#D0EBFF"), true)
    draw_rect(Rect2(Vector2(sx - 76, 514), Vector2(152, 26)), outline, false, 2.5)
    draw_texture_rect(fish_tex["blue"], Rect2(Vector2(sx - 44, 504), Vector2(88, 32)), false)

    draw_rect(Rect2(Vector2(sx - 76, 456), Vector2(152, 26)), Color("#FFF3BF"), true)
    draw_rect(Rect2(Vector2(sx - 76, 456), Vector2(152, 26)), outline, false, 2.5)
    if phase == 1:
        var pulse := 1.0 + sin(anim_t * 6.0) * 0.12
        draw_circle(Vector2(sx, 444), 38.0 * pulse, Color(1.0, 0.88, 0.35, 0.34))
        draw_texture_rect(fish_tex["red"], Rect2(Vector2(sx - 50, 424), Vector2(100, 44)), false)

func _draw_watermelon_basket(bottom_center: Vector2, outline: Color) -> void:
    var c := bottom_center
    draw_circle(c + Vector2(-12, -38), 18.0, outline)
    draw_circle(c + Vector2(-12, -38), 15.5, Color("#40C057"))
    draw_arc(c + Vector2(-12, -38), 11.0, -1.0, 1.4, 10, Color("#2B8A3E"), 3.0)
    draw_circle(c + Vector2(14, -36), 14.0, outline)
    draw_circle(c + Vector2(14, -36), 11.6, Color("#FF922B"))
    draw_circle(c + Vector2(3, -48), 11.0, outline)
    draw_circle(c + Vector2(3, -48), 8.8, Color("#FA5252"))
    draw_line(c + Vector2(-22, -16), c + Vector2(22, -16), outline, 32.0, true)
    draw_line(c + Vector2(-22, -16), c + Vector2(22, -16), Color("#D99B58"), 26.0, true)

func _draw_fish_bucket(bottom_center: Vector2, outline: Color) -> void:
    var c := bottom_center
    draw_texture_rect(fish_tex["blue"], Rect2(c + Vector2(-28, -56), Vector2(56, 22)), false)
    draw_line(c + Vector2(-14, -20), c + Vector2(14, -20), outline, 38.0, true)
    draw_line(c + Vector2(-14, -20), c + Vector2(14, -20), Color("#339AF0"), 32.0, true)
    draw_line(c + Vector2(-20, -34), c + Vector2(20, -34), outline, 9.0, true)
    draw_line(c + Vector2(-20, -34), c + Vector2(20, -34), Color("#D0EBFF"), 4.5, true)

func _draw_rice_sacks(bottom_center: Vector2, outline: Color) -> void:
    var c := bottom_center
    for off in [Vector2(-16, -18), Vector2(16, -18), Vector2(0, -38)]:
        draw_set_transform(c + off, 0.0, Vector2(1.25, 0.88))
        draw_circle(Vector2.ZERO, 20.0, outline)
        draw_circle(Vector2.ZERO, 17.5, Color("#E9D8A6"))
        draw_circle(Vector2(0, -4), 10.0, Color("#FFF4D6"))
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        draw_line(c + off + Vector2(-10, -14), c + off + Vector2(10, -14), Color("#CA6702"), 3.0, true)

func _draw_chaser_crowd(outline: Color) -> void:
    var run_bob := absf(sin(anim_t * 14.0)) * 9.0
    var base_x := 118.0 + chaser_offset
    _draw_runner_person(Vector2(base_x - 74.0, GROUND_Y - 34.0 - run_bob), Color("#52B788"), Color("#2B2D42"), false, outline, false, false)
    _draw_runner_person(Vector2(base_x - 22.0, GROUND_Y - 34.0 - absf(cos(anim_t * 14.0)) * 9.0), Color("#74C0FC"), Color("#4A2C2A"), false, outline, true, false)
    _draw_runner_person(Vector2(base_x + 36.0, GROUND_Y - 34.0 - run_bob), Color("#2B59C3"), Color("#4A2C2A"), true, outline, false, true)

func _draw_runner_person(pos: Vector2, shirt: Color, hair: Color, has_net: bool, outline: Color, is_rina: bool, is_merchant: bool) -> void:
    var sw := sin(anim_t * 16.0) * 14.0
    draw_line(pos + Vector2(-3, 12), pos + Vector2(-5 + sw, 34), outline, 11.0, true)
    draw_line(pos + Vector2(5, 12), pos + Vector2(5 - sw, 34), outline, 11.0, true)
    draw_rect(Rect2(pos + Vector2(-14, -22), Vector2(28, 38)), shirt, true)
    if is_merchant:
        draw_rect(Rect2(pos + Vector2(-11, -14), Vector2(22, 28)), Color("#FFF8EE"), true)
    draw_rect(Rect2(pos + Vector2(-14, -22), Vector2(28, 38)), outline, false, 3.0)

    var head := pos + Vector2(3, -40)
    if is_rina:
        draw_circle(head + Vector2(-16, -4), 8.5, hair)
        draw_circle(head + Vector2(-11, -8), 4.5, Color("#FF8FAB"))
    draw_circle(head, 16.0, outline)
    draw_circle(head, 13.5, Color("#FFD6B0"))
    if is_merchant:
        draw_rect(Rect2(head + Vector2(-14, -11), Vector2(28, 6)), Color("#FFFFFF"), true)
    else:
        draw_arc(head, 14.0, PI * 0.8, PI * 2.0, 12, hair, 7.0)
    draw_circle(head + Vector2(7, -2), 2.4, outline)

    var arm_end := pos + Vector2(24, -18 - sin(anim_t * 16.0) * 6.0)
    draw_line(pos + Vector2(4, -12), arm_end, outline, 9.0, true)
    draw_line(pos + Vector2(4, -12), arm_end, shirt, 6.0, true)
    if has_net:
        draw_line(arm_end, arm_end + Vector2(26, -18), Color("#6B4C3B"), 4.0, true)
        draw_arc(arm_end + Vector2(32, -22), 12.0, 0.0, TAU, 14, Color("#FFF8EE"), 2.5)

func _on_hud_draw() -> void:
    # Hanya 1 hati nyawa di kiri atas!
    for i in range(max_hp):
        _draw_heart(hud_art, Vector2(56.0 + float(i) * 58.0, 42.0), i < hp)

    _draw_collectible_icon(hud_art, Vector2(768, 42), "red", 1.05)
    _draw_collectible_icon(hud_art, Vector2(928, 42), "blue", 1.05)
    _draw_collectible_icon(hud_art, Vector2(1084, 42), "biscuit", 1.15)

func _draw_heart(canvas: Node2D, pos: Vector2, filled: bool) -> void:
    var outline := Color("#200B38")
    var fill_col := Color("#FF5C77") if filled else Color("#283655")
    var pts := PackedVector2Array([
        pos + Vector2(0, 18), pos + Vector2(-19, 1), pos + Vector2(-19, -9),
        pos + Vector2(-10, -16), pos + Vector2(0, -8), pos + Vector2(10, -16),
        pos + Vector2(19, -9), pos + Vector2(19, 1)
    ])
    canvas.draw_colored_polygon(pts, fill_col)
    canvas.draw_polyline(pts + PackedVector2Array([pts[0]]), outline, 3.2, true)
    if filled:
        canvas.draw_circle(pos + Vector2(-8, -7), 3.5, Color(1, 1, 1, 0.72))

func _draw_collectible_icon(canvas: Node2D, pos: Vector2, kind: String, sc: float) -> void:
    if kind == "red":
        var sz := Vector2(58, 26) * sc
        canvas.draw_texture_rect(fish_tex["red"], Rect2(pos - sz * 0.5, sz), false)
    elif kind == "blue":
        var sz := Vector2(54, 22) * sc
        canvas.draw_texture_rect(fish_tex["blue"], Rect2(pos - sz * 0.5, sz), false)
    else:
        var outline := Color("#200B38")
        canvas.draw_set_transform(pos, 0.0, Vector2(sc, sc))
        canvas.draw_circle(Vector2(0, 0), 13.0, outline)
        canvas.draw_circle(Vector2(0, 0), 10.5, Color("#FFD43B"))
        canvas.draw_circle(Vector2(-4, -3), 2.0, Color("#B07D56"))
        canvas.draw_circle(Vector2(4, -2), 2.0, Color("#B07D56"))
        canvas.draw_circle(Vector2(0, 4), 2.0, Color("#B07D56"))
        canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
