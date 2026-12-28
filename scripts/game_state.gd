extends Node

const SAVE_PATH := "user://donat_save.cfg"

var best_distance: int = 0
var best_score: int = 0
var loading_done: bool = false
var skip_title_once: bool = false
var sprite_cache: Dictionary = {}

func _ready() -> void:
    load_progress()

func load_progress() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) != OK:
        return
    best_distance = int(cfg.get_value("player", "best_distance", 0))
    best_score = int(cfg.get_value("player", "best_score", 0))

func save_progress() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("player", "best_distance", best_distance)
    cfg.set_value("player", "best_score", best_score)
    cfg.save(SAVE_PATH)

func submit_run(dist: int, score: int) -> void:
    if dist > best_distance:
        best_distance = dist
    if score > best_score:
        best_score = score
    save_progress()

func get_story_lines() -> Array:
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
            "text": "Aku mau melompat mencuri Ikan Salmon itu lalu kabur sejauh mungkin! Jangan sampai tertangkap atau ditukar Ikan Asin!"
        }
    ]
