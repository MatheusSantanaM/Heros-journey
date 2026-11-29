class_name Hurtbox
extends Area2D
## Área que recebe dano. É passiva: quem detecta é o Hitbox.
## Quem a possui (jogador, inimigo...) escuta o sinal damage_received.

signal damage_received(amount: int, knockback: Vector2)


func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO) -> void:
	damage_received.emit(amount, knockback)
