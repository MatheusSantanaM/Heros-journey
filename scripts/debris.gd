class_name Debris
extends Hitbox
## Pedra que cai do teto durante a fase enfurecida do chefe.

const TEXTURES: Array[Texture2D] = [
	preload("res://sprites/fx/debris_a.png"),
	preload("res://sprites/fx/debris_b.png"),
]

@export var fall_gravity: float = 1500.0

## Altura do chão (definida por quem cria o destroço).
var ground_y: float = 576.0

var _fall_speed: float = 0.0
var _landed: bool = false

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	super()
	add_to_group("boss_projectiles")
	sprite.texture = TEXTURES[randi() % TEXTURES.size()]
	sprite.create_tween().set_loops().tween_property(sprite, "rotation", TAU, 0.8).from(0.0)


func _physics_process(delta: float) -> void:
	if _landed:
		return
	_fall_speed += fall_gravity * delta
	position.y += _fall_speed * delta
	if global_position.y >= ground_y - 20.0:
		_land()


func _land() -> void:
	_landed = true
	set_deferred("monitoring", false)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2(1.6, 0.5), 0.25)
	tween.tween_property(self, "modulate:a", 0.0, 0.35)
	tween.chain().tween_callback(queue_free)
