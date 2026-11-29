class_name Enemy
extends CharacterBody2D
## Inimigo terrestre: patrulha, persegue o jogador, ataca com um chute e morre.
## Usa Hurtbox (recebe dano do jogador) e Hitbox (dano de contato + chute).

signal died(enemy: Enemy)

enum State { PATROL, CHASE, ATTACK, HURT, DEAD }

@export_group("Atributos")
@export var max_health: int = 3
@export var gravity: float = 1900.0

@export_group("Movimento")
@export var patrol_speed: float = 70.0
@export var chase_speed: float = 150.0
## Distância máxima (px) que ele se afasta do ponto onde nasceu ao patrulhar.
@export var patrol_range: float = 160.0

@export_group("Percepção")
@export var detect_range: float = 420.0
@export var lose_range: float = 600.0
@export var vertical_tolerance: float = 140.0

@export_group("Ataque")
@export var attack_range: float = 100.0
@export var attack_cooldown: float = 1.3
@export var attack_lunge: float = 170.0
## Frames da animação "attack" em que o chute causa dano (inclusive).
@export var attack_active_frames: Vector2i = Vector2i(1, 2)

@export_group("Dano")
@export var hurt_time: float = 0.35

@export_group("Recompensa")
@export var coin_drops: int = 1
@export_range(0.0, 1.0) var heart_drop_chance: float = 0.15

var health: int
var state: State = State.PATROL
## 1 = direita, -1 = esquerda. A arte original olha para a direita.
var facing: int = -1

var _origin_x: float
var _hurt_timer: float = 0.0
var _attack_cd: float = 0.0
var _turn_cd: float = 0.0
var _attack_offset_x: float = 0.0
var _ledge_offset_x: float = 0.0
var _player: Player

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var ledge_ray: RayCast2D = $LedgeRay
@onready var hitbox: Hitbox = $Hitbox
@onready var attack_shape: CollisionShape2D = $Hitbox/AttackShape
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hit_sfx: AudioStreamPlayer = $HitSfx
@onready var death_sfx: AudioStreamPlayer = $DeathSfx


func _ready() -> void:
	health = max_health
	_origin_x = global_position.x
	_attack_offset_x = absf(attack_shape.position.x)
	_ledge_offset_x = absf(ledge_ray.position.x)
	attack_shape.disabled = true
	_set_facing(facing)

	hurtbox.damage_received.connect(_on_damage_received)
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.frame_changed.connect(_on_frame_changed)
	sprite.play(&"walk")


func _physics_process(delta: float) -> void:
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_turn_cd = maxf(_turn_cd - delta, 0.0)

	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 1100.0)

	match state:
		State.PATROL:
			_process_patrol()
		State.CHASE:
			_process_chase()
		State.ATTACK:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			if not _has_ground_ahead():
				velocity.x = 0.0
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			_hurt_timer -= delta
			if _hurt_timer <= 0.0:
				_recover()
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)

	move_and_slide()
	_update_visuals()


# --- IA ----------------------------------------------------------------------

func _process_patrol() -> void:
	velocity.x = facing * patrol_speed
	if is_on_floor() and _turn_cd <= 0.0:
		var beyond_range := (global_position.x - _origin_x) * facing > patrol_range
		if is_on_wall() or not _has_ground_ahead() or beyond_range:
			_set_facing(-facing)
			_turn_cd = 0.5
	_look_for_player()


func _process_chase() -> void:
	var player := _get_player()
	if player == null:
		_return_to_patrol()
		return

	var dx := player.global_position.x - global_position.x
	var dy := absf(player.global_position.y - global_position.y)
	if absf(dx) > lose_range or dy > vertical_tolerance * 2.0:
		_return_to_patrol()
		return

	if absf(dx) > 8.0:
		_set_facing(1 if dx > 0.0 else -1)

	if absf(dx) <= attack_range and dy <= vertical_tolerance and _attack_cd <= 0.0:
		_start_attack()
		return

	var too_close := absf(dx) < attack_range * 0.7
	if too_close or is_on_wall() or not _has_ground_ahead():
		velocity.x = 0.0
	else:
		velocity.x = facing * chase_speed


func _look_for_player() -> void:
	var player := _get_player()
	if player == null:
		return
	var dx := player.global_position.x - global_position.x
	var dy := absf(player.global_position.y - global_position.y)
	if absf(dx) <= detect_range and dy <= vertical_tolerance:
		# Enxerga à frente; só percebe atrás se o jogador estiver bem perto.
		if signf(dx) == float(facing) or absf(dx) < 140.0:
			state = State.CHASE
			sprite.speed_scale = 1.6


func _return_to_patrol() -> void:
	state = State.PATROL
	_origin_x = global_position.x
	sprite.speed_scale = 1.0


func _get_player() -> Player:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if _player == null or _player.is_dead():
		return null
	return _player


func _has_ground_ahead() -> bool:
	if not is_on_floor():
		return true
	ledge_ray.force_raycast_update()
	return ledge_ray.is_colliding()


func _set_facing(direction: int) -> void:
	facing = direction
	ledge_ray.position.x = _ledge_offset_x * facing


# --- Ataque ------------------------------------------------------------------

func _start_attack() -> void:
	state = State.ATTACK
	velocity.x = facing * attack_lunge
	_attack_cd = attack_cooldown
	attack_shape.position.x = _attack_offset_x * facing
	sprite.speed_scale = 1.0
	sprite.play(&"attack")
	sprite.set_frame_and_progress(0, 0.0)


func _on_frame_changed() -> void:
	if state != State.ATTACK or sprite.animation != &"attack":
		return
	var active := sprite.frame >= attack_active_frames.x and sprite.frame <= attack_active_frames.y
	attack_shape.set_deferred("disabled", not active)


func _on_animation_finished() -> void:
	if state == State.ATTACK and sprite.animation == &"attack":
		attack_shape.set_deferred("disabled", true)
		state = State.CHASE
		sprite.speed_scale = 1.6
	elif state == State.DEAD and sprite.animation == &"death":
		queue_free()


# --- Dano e morte ------------------------------------------------------------

func _on_damage_received(amount: int, knockback: Vector2) -> void:
	if state == State.DEAD:
		return

	health -= amount
	hit_sfx.play()
	_flash()
	attack_shape.set_deferred("disabled", true)

	if health <= 0:
		_die(knockback)
		return

	state = State.HURT
	_hurt_timer = hurt_time
	velocity = knockback * 0.8
	_set_facing(-1 if knockback.x > 0.0 else 1)  # vira para quem o atingiu
	hitbox.set_deferred("monitoring", false)
	sprite.speed_scale = 1.0
	sprite.play(&"hit")
	sprite.set_frame_and_progress(0, 0.0)


func _recover() -> void:
	hitbox.set_deferred("monitoring", true)
	state = State.CHASE
	sprite.speed_scale = 1.6


func _die(knockback: Vector2) -> void:
	state = State.DEAD
	hitbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	velocity = Vector2(knockback.x * 0.6, minf(knockback.y, 0.0) * 0.6)
	death_sfx.play()
	sprite.speed_scale = 1.0
	sprite.play(&"death")
	sprite.set_frame_and_progress(0, 0.0)
	died.emit(self)
	_drop_loot()


## Invoca moedas (e às vezes um coração) onde o inimigo morreu.
func _drop_loot() -> void:
	var parent := get_parent()
	if parent == null:
		return
	for i in coin_drops:
		Pickup.spawn(parent, global_position + Vector2(randf_range(-12.0, 12.0), -45.0), Pickup.Kind.COIN, true)
	if randf() < heart_drop_chance:
		Pickup.spawn(parent, global_position + Vector2(0.0, -45.0), Pickup.Kind.HEART, true)


func _flash() -> void:
	sprite.modulate = Color(1.0, 0.4, 0.4)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25)


# --- Animação ----------------------------------------------------------------

func _update_visuals() -> void:
	sprite.flip_h = facing < 0
	if state == State.PATROL or state == State.CHASE:
		if sprite.animation != &"walk" or not sprite.is_playing():
			sprite.play(&"walk")
