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

    var images: Array[Image] = _extract_sheet_images(base_name, cols, rows, inner_clear_cells, crop_top_ratios, false, 210, false)
    var frames: Array[Texture2D] = []
    for im in images:
        frames.append(ImageTexture.create_from_image(im))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func load_anim_sheet(base_name: String, cols: int = 3, rows: int = 2, target_cell_w: int = 210, deep_clean_blue: bool = false) -> Array[Texture2D]:
    var cache_key := "anim_%s_%dx%d_%d_%s" % [base_name, cols, rows, target_cell_w, str(deep_clean_blue)]
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var inner_cells: Array = [0, 1, 2, 3, 4, 5] if deep_clean_blue else []
    var images: Array[Image] = _extract_sheet_images(base_name, cols, rows, inner_cells, {}, true, target_cell_w, deep_clean_blue)
    var frames: Array[Texture2D] = []
    for im in images:
        frames.append(ImageTexture.create_from_image(im))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func load_exchange_cutscene() -> Array[Texture2D]:
    var cache_key := "exchange_cutscene_orange"
    if GameState.sprite_cache.has(cache_key):
        return GameState.sprite_cache[cache_key]

    var images: Array[Image] = _extract_sheet_images("exchange_cutscene_sheet", 3, 2, [0, 1, 2, 3, 4, 5], {}, true, 360, false)
    var frames: Array[Texture2D] = []
    for im in images:
        frames.append(ImageTexture.create_from_image(im))

    GameState.sprite_cache[cache_key] = frames
    return frames

static func _extract_sheet_images(base_name: String, cols: int, rows: int, inner_clear_cells: Array, crop_top_ratios: Dictionary, uniform_anim_bounds: bool, target_cell_w: int, deep_clean_blue: bool) -> Array[Image]:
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
            _strip_outer_background(cell, clear_inner, deep_clean_blue)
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

static func _find_asset_path(base_name: String) -> String:
    for ext in ["png", "jpg", "jpeg", "webp"]:
        var res_path := "res://assets/sprites/%s.%s" % [base_name, ext]
        var abs_path := ProjectSettings.globalize_path(res_path)
        if FileAccess.file_exists(abs_path):
            return abs_path
    return ""

static func _strip_outer_background(img: Image, clear_inner_pockets: bool, deep_clean_blue: bool) -> void:
    var w: int = img.get_width()
    var h: int = img.get_height()
    var bg: Color = (img.get_pixel(3, 3) + img.get_pixel(w - 4, 3) + img.get_pixel(3, h - 4) + img.get_pixel(w - 4, h - 4)) * 0.25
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

    var thresh_sq: float = 0.045 if is_chroma_green else (0.042 if deep_clean_blue else 0.018)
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
        elif deep_clean_blue:
            var dr: float = col.r - bg.r
            var dg: float = col.g - bg.g
            var db: float = col.b - bg.b
            var dist_sq: float = dr * dr + dg * dg + db * db
            # Hapus latar biru & bayangan biru latar di sekitar Donat tanpa menyentuh outline gelap
            is_bg = (dist_sq <= thresh_sq) or (col.b > col.g + 0.05 and col.b > col.r + 0.14 and col.v > 0.24)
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
                elif deep_clean_blue:
                    var dr: float = c.r - bg.r
                    var dg: float = c.g - bg.g
                    var db: float = c.b - bg.b
                    var is_blue_pocket: bool = (dr * dr + dg * dg + db * db) <= 0.032 or (c.b > c.g + 0.06 and c.b > c.r + 0.15 and c.v > 0.24)
                    if is_blue_pocket:
                        img.set_pixel(x, y, Color(0, 0, 0, 0))
                else:
                    var dr: float = c.r - bg.r
                    var dg: float = c.g - bg.g
                    var db: float = c.b - bg.b
                    if (dr * dr + dg * dg + db * db) <= 0.007:
                        img.set_pixel(x, y, Color(0, 0, 0, 0))

    var fringe_passes: int = 2 if deep_clean_blue else 1
    for _pass in range(fringe_passes):
        var to_clear: Array[Vector2i] = []
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                var c: Color = img.get_pixel(x, y)
                if c.a < 0.1 or c.v < 0.25:
                    continue
                var near_trans: bool = (
                    img.get_pixel(x - 1, y).a < 0.1 or img.get_pixel(x + 1, y).a < 0.1 or
                    img.get_pixel(x, y - 1).a < 0.1 or img.get_pixel(x, y + 1).a < 0.1
                )
                if near_trans:
                    if is_chroma_green:
                        if (c.g - maxf(c.r, c.b)) > 0.25 and c.g > 0.45:
                            to_clear.append(Vector2i(x, y))
                    elif deep_clean_blue:
                        var dr: float = c.r - bg.r
                        var dg: float = c.g - bg.g
                        var db: float = c.b - bg.b
                        if (dr * dr + dg * dg + db * db) <= 0.060 or (c.b > c.g + 0.03 and c.b > c.r + 0.08):
                            to_clear.append(Vector2i(x, y))
                    else:
                        var dr: float = c.r - bg.r
                        var dg: float = c.g - bg.g
                        var db: float = c.b - bg.b
                        if (dr * dr + dg * dg + db * db) <= 0.024:
                            to_clear.append(Vector2i(x, y))
        for pt in to_clear:
            img.set_pixel(pt.x, pt.y, Color(0, 0, 0, 0))
