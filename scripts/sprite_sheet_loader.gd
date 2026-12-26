extends RefCounted

static func load_sheet(base_name: String, cols: int = 3, rows: int = 2) -> Array[Texture2D]:
    if GameState.sprite_cache.has(base_name):
        return GameState.sprite_cache[base_name]

    var empty_arr: Array[Texture2D] = []
    var found_path: String = ""
    for ext in ["png", "jpg", "jpeg", "webp"]:
        var res_path := "res://assets/sprites/%s.%s" % [base_name, ext]
        var abs_path := ProjectSettings.globalize_path(res_path)
        if FileAccess.file_exists(abs_path):
            found_path = abs_path
            break

    if found_path == "":
        print("[SpriteSheetLoader] File belum ditemukan: assets/sprites/%s.(jpg/png) -> memakai fallback." % base_name)
        GameState.sprite_cache[base_name] = empty_arr
        return empty_arr

    var src_img := Image.load_from_file(found_path)
    if src_img == null or src_img.is_empty():
        GameState.sprite_cache[base_name] = empty_arr
        return empty_arr

    src_img.convert(Image.FORMAT_RGBA8)
    var cw: int = src_img.get_width() / cols
    var ch: int = src_img.get_height() / rows
    var frames: Array[Texture2D] = []

    for r in range(rows):
        for c in range(cols):
            var cell := src_img.get_region(Rect2i(c * cw, r * ch, cw, ch))
            var target_w: int = 180
            var target_h: int = maxi(1, int(round(180.0 * float(ch) / float(cw))))
            cell.resize(target_w, target_h, Image.INTERPOLATE_NEAREST)
            _strip_outer_background(cell)
            var used: Rect2i = cell.get_used_rect()
            if used.size.x > 4 and used.size.y > 4:
                var pad: int = 2
                var cropped := Image.create_empty(used.size.x + pad * 2, used.size.y + pad * 2, false, Image.FORMAT_RGBA8)
                cropped.blit_rect(cell, used, Vector2i(pad, pad))
                frames.append(ImageTexture.create_from_image(cropped))
            else:
                frames.append(ImageTexture.create_from_image(cell))

    GameState.sprite_cache[base_name] = frames
    return frames

static func _strip_outer_background(img: Image) -> void:
    var w: int = img.get_width()
    var h: int = img.get_height()
    var bg: Color = img.get_pixel(2, 2)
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

    var thresh_sq: float = 0.028
    var head: int = 0
    while head < queue.size():
        var idx: int = queue[head]
        head += 1
        var px: int = idx % w
        var py: int = idx / w
        var col: Color = img.get_pixel(px, py)
        var dr: float = col.r - bg.r
        var dg: float = col.g - bg.g
        var db: float = col.b - bg.b
        if (dr * dr + dg * dg + db * db) > thresh_sq:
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

    # Bersihkan sisa tipis biru (fringe JPEG) yang menempel di pinggir luar outline
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            var c: Color = img.get_pixel(x, y)
            if c.a < 0.1:
                continue
            var near_trans: bool = (
                img.get_pixel(x - 1, y).a < 0.1 or img.get_pixel(x + 1, y).a < 0.1 or
                img.get_pixel(x, y - 1).a < 0.1 or img.get_pixel(x, y + 1).a < 0.1
            )
            if near_trans:
                var dr: float = c.r - bg.r
                var dg: float = c.g - bg.g
                var db: float = c.b - bg.b
                if (dr * dr + dg * dg + db * db) <= 0.055:
                    img.set_pixel(x, y, Color(0, 0, 0, 0))
