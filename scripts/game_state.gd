extends Node

const SAVE_PATH := "user://donat_save.cfg"

var best_distance: int = 0
var best_score: int = 0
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
            "mood": "happy",
            "text": "Hari ini Kak Rina mengajakku jalan-jalan ke Pasar Ikan Tamimaru! Dari jauh saja, aroma ikan segarnya sudah bikin perutku keroncongan."
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "hungry",
            "text": "Eh, tapi Kak Rina bilang aku sedang diet, jadi aku cuma boleh makan Ikan Asin murah... Padahal di rak atas lapak ada Ikan Salmon merah raksasa!"
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "sneaky",
            "text": "Mumpung Pak Pedagang dan Kak Rina sedang lengah, aku akan melompat menyambar Ikan Salmon itu lalu kabur sekuat tenaga!"
        },
        {
            "speaker": "Donat (12 kg)",
            "mood": "chase",
            "text": "Lompati keranjang buah & karung beras, lalu berguling di kolong mobil dan plang jalan! Jangan sampai tertangkap atau Salmonku ditukar Ikan Asin!"
        }
    ]
