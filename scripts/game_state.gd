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

func _ready() -> void:
    load_progress()

func load_progress() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) != OK:
        return
    total_points = int(cfg.get_value("player", "total_points", 0))
    best_distance = int(cfg.get_value("player", "best_distance", 0))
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
