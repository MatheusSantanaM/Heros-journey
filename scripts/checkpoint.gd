class_name Checkpoint
extends Area2D
## Santuário de checkpoint: ao tocar, define o ponto de renascimento e cura o jogador.

signal activated(spawn_position: Vector2)

var is_active: bool = false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var sfx: AudioStreamPlayer = $Sfx


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	sprite.play(&"off")


func _on_body_entered(body: Node2D) -> void:
	if is_active or not (body is Player):
		return
	var player := body as Player
	if player.is_dead():
		return

	is_active = true
	sprite.play(&"on")
	sfx.play()
	player.heal(player.max_health)
	FloatingText.popup(get_tree().current_scene, global_position + Vector2(0, -70), "Checkpoint!", Color(0.5, 1.0, 0.9))
	activated.emit(global_position + Vector2(0, 28))
