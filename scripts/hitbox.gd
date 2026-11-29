class_name Hitbox
extends Area2D
## Área que causa dano. Detecta Hurtbox pelas camadas/máscaras de colisão:
## configure a máscara para apontar apenas para a camada do alvo
## (ex.: hitbox do jogador -> "enemy_hurtbox").

signal hit_registered(hurtbox: Hurtbox)

@export var damage: int = 1
@export var knockback_force: float = 350.0
@export var knockback_upward: float = 300.0


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if not (area is Hurtbox):
		return

	var target := area as Hurtbox
	var direction: float = signf(target.global_position.x - global_position.x)
	if direction == 0.0:
		direction = 1.0

	var knockback := Vector2(direction * knockback_force, -knockback_upward)
	target.take_damage(damage, knockback)
	hit_registered.emit(target)
