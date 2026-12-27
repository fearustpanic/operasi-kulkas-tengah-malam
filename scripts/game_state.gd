extends Node

const SAVE_PATH := "user://donat_save.cfg"

var current_level: int = 1
var max_level: int = 2
var best_distance: int = 0
var total_points: int = 0
var loading_done: bool = false
var skip_title_once: bool = false
var open_shop_once: bool = false
var sprite_cache: Dictionary = {}

var cat_skin_index: int = 0
var equipped_accessory: int = -1
var unlocked_accessories: Array[int] = []

var accessories: Array[Dictionary] = [
    {"name": "Pita Polkadot", "price": 50, "slot": "head", "scale": 0.24, "dx": -0.05, "dy": 0.04, "anchor_bottom": true},
    {"name": "Topi Jerami", "price": 100, "slot": "head", "scale": 0.32, "dx": 0.00, "dy": 0.10, "anchor_bottom": true},
    {"name": "Kacamata Keren", "price": 150, "slot": "eyes", "scale": 0.20, "dx": 0.01, "dy": 0.00, "anchor_bottom": false},
    {"name": "Syal Rajut", "price": 200, "slot": "neck", "scale": 0.34, "dx": -0.01, "dy": 0.02, "anchor_bottom": false},
    {"name": "Topi Koki", "price": 300, "slot": "head", "scale": 0.32, "dx": -0.01, "dy": 0.07, "anchor_bottom": true},
    {"name": "Mahkota Raja", "price": 500, "slot": "head", "scale": 0.25, "dx": 0.00, "dy": 0.06, "anchor_bottom": true}
]

var cat_skins: Array[Dictionary] = [
    {
        "name": "Oren Gembul",
        "base": Color("#FF9408"),
        "spot": Color("#D62246"),
        "stripe": Color("#E85D04"),
        "belly": Color("#FFF8D6"),
        "cheek": Color("#FF3B7F"),
        "nose": Color("#FF3B7F"),
        "under": Color("#8AB4F8"),
        "tint": Color("#FFFFFF")
    },
    {
        "name": "Moka Latte",
        "base": Color("#D49B6A"),
        "spot": Color("#7F4324"),
        "stripe": Color("#A86438"),
        "belly": Color("#FFF6E8"),
        "cheek": Color("#FF758F"),
        "nose": Color("#E05A76"),
        "under": Color("#A3B8D9"),
        "tint": Color("#DEC4B0")
    },
    {
        "name": "Abu Mochi",
        "base": Color("#9FB1C7"),
        "spot": Color("#4C5C78"),
        "stripe": Color("#6F83A0"),
        "belly": Color("#F5F9FF"),
        "cheek": Color("#FF70A6"),
        "nose": Color("#FF70A6"),
        "under": Color("#B8B8F3"),
        "tint": Color("#C2D2E8")
    },
    {
        "name": "Putih Salju",
        "base": Color("#F5EFE6"),
        "spot": Color("#C2B8AD"),
        "stripe": Color("#D9CFC3"),
        "belly": Color("#FFFFFF"),
        "cheek": Color("#FF85A1"),
        "nose": Color("#FF85A1"),
        "under": Color("#A5C8FF"),
        "tint": Color("#FFF8F0")
    },
    {
        "name": "Belang Tiga",
        "base": Color("#FFF6E5"),
        "spot": Color("#3A2529"),
        "stripe": Color("#FF8C24"),
        "belly": Color("#FFFFFF"),
        "cheek": Color("#FF5C8A"),
        "nose": Color("#FF5C8A"),
        "under": Color("#9AB8F5"),
        "tint": Color("#FFE8C8")
    },
    {
        "name": "Stroberi Pink",
        "base": Color("#FF9EBB"),
        "spot": Color("#D6336C"),
        "stripe": Color("#F06595"),
        "belly": Color("#FFF0F6"),
        "cheek": Color("#FF2A6D"),
        "nose": Color("#FF2A6D"),
        "under": Color("#B197FC"),
        "tint": Color("#FFC2D9")
    }
]

func _ready() -> void:
    load_progress()

func load_progress() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) != OK:
        return
    total_points = int(cfg.get_value("player", "total_points", 0))
    best_distance = int(cfg.get_value("player", "best_distance", 0))
    cat_skin_index = int(cfg.get_value("player", "cat_skin_index", 0))
    equipped_accessory = int(cfg.get_value("player", "equipped_accessory", -1))
    var saved_acc = cfg.get_value("player", "unlocked_accessories", [])
    unlocked_accessories.clear()
    if saved_acc is Array:
        for item in saved_acc:
            unlocked_accessories.append(int(item))

func save_progress() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("player", "total_points", total_points)
    cfg.set_value("player", "best_distance", best_distance)
    cfg.set_value("player", "cat_skin_index", cat_skin_index)
    cfg.set_value("player", "equipped_accessory", equipped_accessory)
    cfg.set_value("player", "unlocked_accessories", unlocked_accessories)
    cfg.save(SAVE_PATH)

func add_points(amount: int) -> void:
    total_points += maxi(0, amount)
    save_progress()

func is_accessory_unlocked(idx: int) -> bool:
    return unlocked_accessories.has(idx)

func buy_accessory(idx: int) -> bool:
    if idx < 0 or idx >= accessories.size():
        return false
    if is_accessory_unlocked(idx):
        return true
    var price: int = int(accessories[idx]["price"])
    if total_points < price:
        return false
    total_points -= price
    unlocked_accessories.append(idx)
    equipped_accessory = idx
    save_progress()
    return true

func equip_accessory(idx: int) -> void:
    if idx == -1 or is_accessory_unlocked(idx):
        equipped_accessory = idx
        save_progress()

func get_cat_palette() -> Dictionary:
    var idx: int = clampi(cat_skin_index, 0, cat_skins.size() - 1)
    return cat_skins[idx]

func get_level_title(lvl: int) -> String:
    if lvl == 1:
        return "LEVEL 1: Pasar Ikan Tamimaru"
    return "LEVEL 2: Jalan Pasar Minato"

func get_level_story(lvl: int) -> Array:
    if lvl == 1:
        return [
            {
                "speaker": "Donat (12 kg)",
                "mood": "hungry",
                "text": "Kak Rina mengajakku jalan ke Pasar Ikan Tamimaru, tapi hanya mau membelikanku Ikan Asin murah!"
            },
            {
                "speaker": "Donat (12 kg)",
                "mood": "sneaky",
                "text": "Padahal di rak atas ada Ikan Salmon merah super mahal yang warnanya berkilau menggiurkan sekali!"
            },
            {
                "speaker": "Donat (12 kg)",
                "mood": "happy",
                "text": "Aku mau melompat mencuri Ikan Salmon itu lalu kabur! Kumpulkan banyak poin untuk beli aksesoris keren!"
            }
        ]
    return [
        {
            "speaker": "Donat (12 kg)",
            "mood": "happy",
            "text": "Berhasil lolos ke Jalan Pasar Minato! Di depan kedai ada stok Ikan Salmon yang lebih besar lagi!"
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "hungry",
            "text": "Hati-hati! Pak Pedagang, warga pasar, dan Kak Rina kali ini berlari lebih semangat mengejar kita!"
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "sneaky",
            "text": "Lompat dua kali dengan Panah Atas, berguling di bawah mobil dan plang oranye dengan Spasi atau Panah Bawah!"
        }
    ]
