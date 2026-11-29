class_name Shockwave
extends Hitbox
## Onda de choque criada pelo chefe. Viaja rente ao chão; pule para desviar.

@export var speed: float = 360.0
@export var lifetime: float = 2.4

## 1 = direita, -1 = esquerda (definido por quem cria a onda).
var direction: float = 1.0

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	super()
	add_to_group("boss_projectiles")
	sprite.flip_h = direction < 0.0
	sprite.play(&"default")
	var fade := create_tween()
	fade.tween_interval(lifetime - 0.3)
	fade.tween_property(self, "modulate:a", 0.0, 0.3)
	fade.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta
