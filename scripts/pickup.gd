class_name Pickup
extends Area2D
## Item coletável animado: moeda (+10 pontos) ou coração (cura 1 de vida).
## Pode ser criado no editor ou por código com Pickup.spawn(...).

enum Kind { COIN, HEART }

const COIN_FRAMES: SpriteFrames = preload("res://sprites/items/coin_frames.tres")
const HEART_FRAMES: SpriteFrames = preload("res://sprites/items/heart_frames.tres")
const COIN_SOUND: AudioStream = preload("res://audio/coin.wav")
const HEART_SOUND: AudioStream = preload("res://audio/heart.wav")
const SCENE_PATH: String = "res://scenes/items/pickup.tscn"

@export var kind: Kind = Kind.COIN

## Se verdadeiro, o item dá um pulinho ao aparecer (drops de inimigos).
var pop_on_ready: bool = false

var _collected: bool = false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var sfx: AudioStreamPlayer = $Sfx


## Cria um Pickup por código (invocação). Seguro de chamar durante callbacks de física.
static func spawn(parent: Node, world_position: Vector2, pickup_kind: Kind = Kind.COIN, pop: bool = false) -> Pickup:
	var scene := load(SCENE_PATH) as PackedScene
	var item := scene.instantiate() as Pickup
	item.kind = pickup_kind
	item.pop_on_ready = pop
	var parent_2d := parent as Node2D
	item.position = parent_2d.to_local(world_position) if parent_2d != null else world_position
	parent.add_child.call_deferred(item)
	return item


func _ready() -> void:
	sprite.sprite_frames = COIN_FRAMES if kind == Kind.COIN else HEART_FRAMES
	sprite.play(&"default")
	sfx.stream = COIN_SOUND if kind == Kind.COIN else HEART_SOUND

	# Flutuação suave.
	var bob := sprite.create_tween().set_loops()
	bob.tween_property(sprite, "position:y", -5.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(sprite, "position:y", 5.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	if pop_on_ready:
		var start := position
		var drift := randf_range(-60.0, 60.0)
		var arc := create_tween()
		arc.tween_property(self, "position:y", start.y - 70.0, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		arc.tween_property(self, "position:y", start.y + 6.0, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		create_tween().tween_property(self, "position:x", start.x + drift, 0.45)


func _physics_process(_delta: float) -> void:
	# Verifica continuamente: um coração com vida cheia espera até o jogador se ferir.
	if _collected:
		return
	for body in get_overlapping_bodies():
		if body is Player and _try_collect(body as Player):
			return


func _try_collect(player: Player) -> bool:
	if player.is_dead():
		return false

	var scene := get_tree().current_scene
	if kind == Kind.COIN:
		player.add_coin()
		FloatingText.popup(scene, global_position + Vector2(0, -30), "+10", Color(1.0, 0.85, 0.3))
	elif player.heal(1):
		FloatingText.popup(scene, global_position + Vector2(0, -30), "+1 vida", Color(1.0, 0.5, 0.6))
	else:
		return false

	_collected = true
	sprite.visible = false
	set_deferred("monitoring", false)
	sfx.play()
	sfx.finished.connect(queue_free)
	return true
