extends RefCounted

static func load_single_texture(base_name: String) -> Texture2D:
    var cache_key := "single_" + base_name
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var found_path: String = _find_asset_path(base_name)
    if found_path == "":
        GameState.sprite_cache[cache_key] = null
        return null

    var img := Image.load_from_file(found_path)
    if img == null or img.is_empty():
        GameState.sprite_cache[cache_key] = null
        return null

    var tex := ImageTexture.create_from_image(img)
    GameState.sprite_cache[cache_key] = tex
    return tex

static func load_sheet(base_name: String, cols: int = 3, rows: int = 2, inner_clear_cells: Array = [], crop_top_ratios: Dictionary = {}) -> Array[Texture2D]:
    var cache_key := "sheet_%s_%dx%d" % [base_name, cols, rows]
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var images: Array[Image] = _extract_sheet_images(base_name, cols, rows, inner_clear_cells, crop_top_ratios, false, 210)
    var frames: Array[Texture2D] = []
    for im in images:
        frames.append(ImageTexture.create_from_image(im))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func load_anim_sheet(base_name: String, cols: int = 3, rows: int = 2) -> Array[Texture2D]:
    var cache_key := "anim_%s_%dx%d" % [base_name, cols, rows]
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var images: Array[Image] = _extract_sheet_images(base_name, cols, rows, [], {}, true, 210)
    var frames: Array[Texture2D] = []
    for im in images:
        frames.append(ImageTexture.create_from_image(im))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func load_donat_skin(base_name: String, skin_idx: int, is_anim: bool = false, protect_hat_acc: int = -1) -> Array[Texture2D]:
    var cache_key := "donat_%s_skin_%d_hat_%d" % [base_name, skin_idx, protect_hat_acc]
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var raw_key := "raw_%s" % base_name
    var base_images: Array[Image] = []
    if GameState.sprite_cache.has(raw_key):
        base_images = GameState.sprite_cache[raw_key]
    else:
        base_images = _extract_sheet_images(base_name, 3, 2, [], {}, is_anim, 210)
        GameState.sprite_cache[raw_key] = base_images

    var frames: Array[Texture2D] = []
    for i in range(base_images.size()):
        var im: Image = base_images[i]
        if skin_idx == 0:
            frames.append(ImageTexture.create_from_image(im))
        else:
            var protect_salmon: bool = (base_name == "donat_salmon_run_anim") or base_name.begins_with("donat_acc_") and base_name.ends_with("_run") or (base_name == "donat_sheet" and (i == 1 or i == 2))
            var prot_top_y: float = 0.0
            if base_name == "donat_acc_idle_sheet":
                if i == 1:
                    prot_top_y = 0.25 # Topi Jerami
                elif i == 5:
                    prot_top_y = 0.22 # Mahkota Raja
            elif protect_hat_acc == 1:
                prot_top_y = 0.24
            elif protect_hat_acc == 5:
                prot_top_y = 0.21
            var recolored: Image = _recolor_fur_region(im, skin_idx, 0.0, 0.0, 1.0, 1.0, 0.20, 0.22, protect_salmon, prot_top_y)
            frames.append(ImageTexture.create_from_image(recolored))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func load_exchange_cutscene_skin(skin_idx: int) -> Array[Texture2D]:
    var cache_key := "exchange_cutscene_skin_%d" % skin_idx
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var raw_key := "raw_exchange_cutscene_sheet"
    var base_images: Array[Image] = []
    if GameState.sprite_cache.has(raw_key):
        base_images = GameState.sprite_cache[raw_key]
    else:
        # Resolusi lebih tinggi (360px) & bersihkan kantong hijau di dalam jeruji kandang di semua sel!
        base_images = _extract_sheet_images("exchange_cutscene_sheet", 3, 2, [0, 1, 2, 3, 4, 5], {}, true, 360)
        GameState.sprite_cache[raw_key] = base_images

    var frames: Array[Texture2D] = []
    for i in range(base_images.size()):
        var im: Image = base_images[i]
        if skin_idx == 0:
            frames.append(ImageTexture.create_from_image(im))
        else:
            # Batasi area pewarnaan bulu khusus pada zona tubuh Donat di tiap adegan pertukaran
            var rx0: float = 0.18
            var rx1: float = 0.48
            var ry0: float = 0.28
            var ry1: float = 0.85
            if i == 4:
                rx0 = 0.18
                rx1 = 0.50
                ry0 = 0.40
                ry1 = 0.92
            elif i == 5:
                rx0 = 0.34
                rx1 = 0.68
                ry0 = 0.56
                ry1 = 0.96
            var recolored: Image = _recolor_fur_region(im, skin_idx, rx0, ry0, rx1, ry1, 0.36, 0.34, true, 0.0)
            frames.append(ImageTexture.create_from_image(recolored))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func _extract_sheet_images(base_name: String, cols: int, rows: int, inner_clear_cells: Array, crop_top_ratios: Dictionary, uniform_anim_bounds: bool, target_cell_w: int) -> Array[Image]:
    var result: Array[Image] = []
    var found_path: String = _find_asset_path(base_name)
    if found_path == "":
        print("[SpriteSheetLoader] File belum ditemukan: assets/sprites/%s.(jpg/png)" % base_name)
        return result

    var src_img := Image.load_from_file(found_path)
    if src_img == null or src_img.is_empty():
        return result

    src_img.convert(Image.FORMAT_RGBA8)
    var sw: int = src_img.get_width()
    var sh: int = src_img.get_height()
    var cw: int = sw / cols
    var ch: int = sh / rows

    var bg_sample: Color = src_img.get_pixel(4, 4)
    var wm_w: int = int(float(sw) * 0.08)
    var wm_h: int = int(float(sh) * 0.12)
    for y in range(sh - wm_h, sh):
        for x in range(sw - wm_w, sw):
            src_img.set_pixel(x, y, bg_sample)

    var cleaned_cells: Array[Image] = []
    var used_rects: Array[Rect2i] = []
    var cell_idx: int = 0

    for r in range(rows):
        for c in range(cols):
            var cell := src_img.get_region(Rect2i(c * cw, r * ch, cw, ch))
            var target_w: int = target_cell_w
            var target_h: int = maxi(1, int(round(float(target_w) * float(ch) / float(cw))))
            cell.resize(target_w, target_h, Image.INTERPOLATE_NEAREST)
            var clear_inner: bool = inner_clear_cells.has(cell_idx)
            _strip_outer_background(cell, clear_inner)
            cleaned_cells.append(cell)
            used_rects.append(cell.get_used_rect())
            cell_idx += 1

    if uniform_anim_bounds:
        var max_w: int = 8
        var max_h: int = 8
        for ur in used_rects:
            if ur.size.x > max_w:
                max_w = ur.size.x
            if ur.size.y > max_h:
                max_h = ur.size.y

        var pad: int = 2
        var out_w: int = max_w + pad * 2
        var out_h: int = max_h + pad * 2
        for i in range(cleaned_cells.size()):
            var cell: Image = cleaned_cells[i]
            var ur: Rect2i = used_rects[i]
            var canvas_img := Image.create_empty(out_w, out_h, false, Image.FORMAT_RGBA8)
            if ur.size.x > 4 and ur.size.y > 4:
                var dst_x: int = (out_w - ur.size.x) / 2
                var dst_y: int = out_h - pad - ur.size.y
                canvas_img.blit_rect(cell, ur, Vector2i(dst_x, dst_y))
            result.append(canvas_img)
        return result

    for i in range(cleaned_cells.size()):
        var cell: Image = cleaned_cells[i]
        var ur: Rect2i = used_rects[i]
        if ur.size.x > 4 and ur.size.y > 4:
            if crop_top_ratios.has(i):
                var keep_ratio: float = float(crop_top_ratios[i])
                ur.size.y = maxi(8, int(round(float(ur.size.y) * keep_ratio)))
            var pad: int = 2
            var cropped := Image.create_empty(ur.size.x + pad * 2, ur.size.y + pad * 2, false, Image.FORMAT_RGBA8)
            cropped.blit_rect(cell, ur, Vector2i(pad, pad))
            result.append(cropped)
        else:
            result.append(cell)

    return result

static func _recolor_fur_region(src: Image, skin_idx: int, rx0: float, ry0: float, rx1: float, ry1: float, min_sat: float, min_val: float, protect_salmon: bool, protect_hat_top: float) -> Image:
    var img: Image = src.duplicate()
    var w: int = img.get_width()
    var h: int = img.get_height()
    var x_start: int = int(float(w) * rx0)
    var y_start: int = int(float(h) * ry0)
    var x_end: int = int(float(w) * rx1)
    var y_end: int = int(float(h) * ry1)

    var urect: Rect2i = img.get_used_rect()
    var bx0: float = maxf(float(x_start), float(urect.position.x))
    var by0: float = maxf(float(y_start), float(urect.position.y))
    var bx1: float = minf(float(x_end), float(urect.position.x + urect.size.x))
    var by1: float = minf(float(y_end), float(urect.position.y + urect.size.y))
    var bw: float = maxf(1.0, (bx1 - bx0) * (0.92 if protect_salmon else 1.0))
    var bh: float = maxf(1.0, by1 - by0)

    for y in range(y_start, y_end):
        for x in range(x_start, x_end):
            var c: Color = img.get_pixel(x, y)
            if c.a < 0.5:
                continue
            var hue: float = c.h
            var sat: float = c.s
            var val: float = c.v
            var nx: float = clampf((float(x) - bx0) / bw, 0.0, 1.0)
            var ny: float = clampf((float(y) - by0) / bh, 0.0, 1.0)

            # Lindungi Topi Jerami & Mahkota Raja di puncak kepala agar tetap kuning/emas!
            if protect_hat_top > 0.0 and ny < protect_hat_top and nx > 0.42:
                continue

            # Lindungi Ikan Salmon merah di mulut Donat
            if protect_salmon and nx >= 0.52 and ny >= 0.28:
                if (hue <= 0.028 or hue >= 0.92) and sat >= 0.42:
                    continue

            var is_orange_fur: bool = (hue >= 0.022 and hue <= 0.135 and sat >= min_sat and val >= min_val)
            if not is_orange_fur:
                continue

            var nc: Color = c
            if skin_idx == 1:
                # Coklat Moka
                nc = Color.from_hsv(0.072, sat * 0.50, val * 0.72, c.a)
            elif skin_idx == 2:
                # Abu Mochi
                nc = Color.from_hsv(0.59, sat * 0.20, lerpf(val * 0.82, 0.80, 0.22), c.a)
            elif skin_idx == 3:
                # Putih Salju
                if val < 0.72:
                    nc = Color.from_hsv(0.09, sat * 0.10, lerpf(val, 0.86, 0.58), c.a)
                else:
                    nc = Color.from_hsv(0.09, sat * 0.05, lerpf(val, 0.97, 0.80), c.a)
            elif skin_idx == 4:
                # Belang Tiga (Calico)
                var in_orange_patch: bool = (nx >= 0.56 and ny <= 0.44) or (nx <= 0.20 and ny <= 0.46)
                var in_dark_patch: bool = (nx >= 0.21 and nx <= 0.48 and ny >= 0.16 and ny <= 0.58)
                if in_orange_patch:
                    nc = c
                elif in_dark_patch:
                    nc = Color.from_hsv(0.06, sat * 0.26, val * 0.34, c.a)
                else:
                    nc = Color.from_hsv(0.09, sat * 0.06, lerpf(val, 0.96, 0.78), c.a)
            elif skin_idx == 5:
                # Hitam Tuxedo (bulu hitam arang alami, dada & kaki tetap krem/putih!)
                nc = Color.from_hsv(0.62, sat * 0.14, clampf(val * 0.28, 0.14, 0.32), c.a)

            img.set_pixel(x, y, nc)
    return img

static func _find_asset_path(base_name: String) -> String:
    for ext in ["png", "jpg", "jpeg", "webp"]:
        var res_path := "res://assets/sprites/%s.%s" % [base_name, ext]
        var abs_path := ProjectSettings.globalize_path(res_path)
        if FileAccess.file_exists(abs_path):
            return abs_path
    return ""

static func _strip_outer_background(img: Image, clear_inner_pockets: bool) -> void:
    var w: int = img.get_width()
    var h: int = img.get_height()
    var bg: Color = (img.get_pixel(2, 2) + img.get_pixel(w - 3, 2) + img.get_pixel(2, h - 3) + img.get_pixel(w - 3, h - 3)) * 0.25
    var is_chroma_green: bool = (bg.g > 0.75 and bg.r < 0.25 and bg.b < 0.25)

    var visited := PackedByteArray()
    visited.resize(w * h)
    var queue: Array[int] = []

    for x in range(w):
        var top_i: int = x
        var bot_i: int = (h - 1) * w + x
        if visited[top_i] == 0:
            visited[top_i] = 1
            queue.append(top_i)
        if visited[bot_i] == 0:
            visited[bot_i] = 1
            queue.append(bot_i)

    for y in range(h):
        var left_i: int = y * w
        var right_i: int = y * w + (w - 1)
        if visited[left_i] == 0:
            visited[left_i] = 1
            queue.append(left_i)
        if visited[right_i] == 0:
            visited[right_i] = 1
            queue.append(right_i)

    var thresh_sq: float = 0.045 if is_chroma_green else 0.018
    var head: int = 0
    while head < queue.size():
        var idx: int = queue[head]
        head += 1
        var px: int = idx % w
        var py: int = idx / w
        var col: Color = img.get_pixel(px, py)
        var is_bg: bool = false
        if is_chroma_green:
            is_bg = ((col.g - maxf(col.r, col.b)) > 0.38 and col.g > 0.55)
        else:
            var dr: float = col.r - bg.r
            var dg: float = col.g - bg.g
            var db: float = col.b - bg.b
            is_bg = (dr * dr + dg * dg + db * db) <= thresh_sq
        if not is_bg:
            continue
        img.set_pixel(px, py, Color(0, 0, 0, 0))

        if px > 0:
            var n1: int = idx - 1
            if visited[n1] == 0:
                visited[n1] = 1
                queue.append(n1)
        if px < w - 1:
            var n2: int = idx + 1
            if visited[n2] == 0:
                visited[n2] = 1
                queue.append(n2)
        if py > 0:
            var n3: int = idx - w
            if visited[n3] == 0:
                visited[n3] = 1
                queue.append(n3)
        if py < h - 1:
            var n4: int = idx + w
            if visited[n4] == 0:
                visited[n4] = 1
                queue.append(n4)

    if clear_inner_pockets:
        for y in range(h):
            for x in range(w):
                var c: Color = img.get_pixel(x, y)
                if c.a < 0.1:
                    continue
                if is_chroma_green:
                    if (c.g - maxf(c.r, c.b)) > 0.42 and c.g > 0.58:
                        img.set_pixel(x, y, Color(0, 0, 0, 0))
                else:
                    var dr: float = c.r - bg.r
                    var dg: float = c.g - bg.g
                    var db: float = c.b - bg.b
                    if (dr * dr + dg * dg + db * db) <= 0.007:
                        img.set_pixel(x, y, Color(0, 0, 0, 0))

    for y in range(1, h - 1):
        for x in range(1, w - 1):
            var c: Color = img.get_pixel(x, y)
            if c.a < 0.1 or c.v < 0.26:
                continue
            var near_trans: bool = (
                img.get_pixel(x - 1, y).a < 0.1 or img.get_pixel(x + 1, y).a < 0.1 or
                img.get_pixel(x, y - 1).a < 0.1 or img.get_pixel(x, y + 1).a < 0.1
            )
            if near_trans:
                if is_chroma_green:
                    if (c.g - maxf(c.r, c.b)) > 0.25 and c.g > 0.45:
                        img.set_pixel(x, y, Color(0, 0, 0, 0))
                else:
                    var dr: float = c.r - bg.r
                    var dg: float = c.g - bg.g
                    var db: float = c.b - bg.b
                    if (dr * dr + dg * dg + db * db) <= 0.024:
                        img.set_pixel(x, y, Color(0, 0, 0, 0))
