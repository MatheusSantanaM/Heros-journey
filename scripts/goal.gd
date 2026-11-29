class_name Goal
extends Area2D
## Porta de saída da fase. Pode começar escondida (fase do chefe) e ser revelada depois.

signal reached

const DOOR_OPEN: Texture2D = preload("res://sprites/items/door_open.png")

@export var starts_active: bool = true

var _opened: bool = false

@onready var sprite: Sprite2D = $Sprite
@onready var sfx: AudioStreamPlayer = $Sfx


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if not starts_active:
		visible = false
		monitoring = false


## Mostra a porta e a torna utilizável.
func reveal() -> void:
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.8)
	set_deferred("monitoring", true)
	sfx.play()


func _on_body_entered(body: Node2D) -> void:
	if _opened or not (body is Player):
		return
	if (body as Player).is_dead():
		return
	_opened = true
	sprite.texture = DOOR_OPEN
	sfx.play()
	reached.emit()
