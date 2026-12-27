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
    {"name": "Pita Polkadot", "price": 50, "run_sheet": "donat_acc_0_run", "idle_idx": 0},
    {"name": "Topi Jerami", "price": 100, "run_sheet": "donat_acc_1_run", "idle_idx": 1},
    {"name": "Kacamata Keren", "price": 150, "run_sheet": "donat_acc_2_run", "idle_idx": 2},
    {"name": "Syal Rajut", "price": 200, "run_sheet": "donat_acc_3_run", "idle_idx": 3},
    {"name": "Topi Koki", "price": 300, "run_sheet": "donat_acc_4_run", "idle_idx": 4},
    {"name": "Mahkota Raja", "price": 500, "run_sheet": "donat_acc_5_run", "idle_idx": 5}
]

# 6 warna kucing alami yang wajar di dunia nyata (tanpa warna pink!)
var cat_skins: Array[Dictionary] = [
    {
        "name": "Oren Gembul",
        "base": Color("#FF9408"),
        "spot": Color("#C95B12"),
        "stripe": Color("#E85D04"),
        "belly": Color("#FFF8D6"),
        "cheek": Color("#FF7B89"),
        "nose": Color("#E06D7A"),
        "under": Color("#8AB4F8")
    },
    {
        "name": "Coklat Moka",
        "base": Color("#B8845A"),
        "spot": Color("#6B3E22"),
        "stripe": Color("#8C5430"),
        "belly": Color("#FFF5E6"),
        "cheek": Color("#E88A8A"),
        "nose": Color("#C96F6F"),
        "under": Color("#9BAFC9")
    },
    {
        "name": "Abu Mochi",
        "base": Color("#9AA8BA"),
        "spot": Color("#4E5B6E"),
        "stripe": Color("#6F7E94"),
        "belly": Color("#F4F7FA"),
        "cheek": Color("#E698A6"),
        "nose": Color("#D17D8E"),
        "under": Color("#A9B5CC")
    },
    {
        "name": "Putih Salju",
        "base": Color("#F5EFE6"),
        "spot": Color("#C2B8AD"),
        "stripe": Color("#D9CFC3"),
        "belly": Color("#FFFFFF"),
        "cheek": Color("#F2A0AE"),
        "nose": Color("#E38C9C"),
        "under": Color("#B6C8DF")
    },
    {
        "name": "Belang Tiga",
        "base": Color("#FFF6E5"),
        "spot": Color("#3A2529"),
        "stripe": Color("#FF8C24"),
        "belly": Color("#FFFFFF"),
        "cheek": Color("#EB8D99"),
        "nose": Color("#D97A88"),
        "under": Color("#A5B6CC")
    },
    {
        "name": "Hitam Tuxedo",
        "base": Color("#343A40"),
        "spot": Color("#1A1D21"),
        "stripe": Color("#212529"),
        "belly": Color("#FFF8EE"),
        "cheek": Color("#D68A96"),
        "nose": Color("#C27482"),
        "under": Color("#5C6673")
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
    cat_skin_index = clampi(int(cfg.get_value("player", "cat_skin_index", 0)), 0, cat_skins.size() - 1)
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
