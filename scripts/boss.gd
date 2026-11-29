class_name Boss
extends CharacterBody2D
## A Harpista: chefe da fase 2.
## O ataque especial segue exatamente os 3 quadros da spritesheet:
##   quadro 0 = preparação, quadro 1 = ergue a lira, quadro 2 = golpe no chão com explosão.

signal health_changed(current: int, maximum: int)
signal slam_impact
signal defeated

enum State { DORMANT, INTRO, WALK, ATTACK, DEAD }
enum AttackPhase { WINDUP, RAISE, SLAM, RECOVER }

const SHOCKWAVE_SCENE: PackedScene = preload("res://scenes/enemies/shockwave.tscn")
const DEBRIS_SCENE: PackedScene = preload("res://scenes/enemies/debris.tscn")

@export var boss_name: String = "O Harpista"
@export var max_health: int = 24
@export var gravity: float = 1900.0

@export_group("Movimento")
@export var walk_speed: float = 90.0
@export var enraged_speed_multiplier: float = 1.45
## Limites da arena (X global). Se left >= right, não limita.
@export var arena_left: float = 0.0
@export var arena_right: float = 0.0

@export_group("Ataque especial")
@export var attack_range: float = 320.0
@export var attack_cooldown: float = 1.4
@export var windup_time: float = 0.7
@export var raise_time: float = 0.55
@export var slam_time: float = 0.5
@export var recover_time: float = 0.7
@export var slam_active_time: float = 0.28
@export var shockwave_speed: float = 360.0
## Distância (px) da explosão à frente do corpo.
@export var impact_offset: float = 55.0
@export var debris_count: int = 4

@export_group("Fúria")
@export_range(0.0, 1.0) var enrage_health_ratio: float = 0.5

var health: int
var state: State = State.DORMANT
var attack_phase: AttackPhase = AttackPhase.WINDUP
var enraged: bool = false
## 1 = direita, -1 = esquerda. A arte olha para a direita.
var facing: int = -1

var _phase_timer: float = 0.0
var _cooldown: float = 0.0
var _slam_active_left: float = 0.0
var _slam_offset_x: float = 0.0
var _start_position: Vector2
var _player: Player

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var contact_hitbox: Hitbox = $ContactHitbox
@onready var slam_hitbox: Hitbox = $SlamHitbox
@onready var slam_shape: CollisionShape2D = $SlamHitbox/SlamShape
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hit_sfx: AudioStreamPlayer = $HitSfx
@onready var slam_sfx: AudioStreamPlayer = $SlamSfx
@onready var intro_sfx: AudioStreamPlayer = $IntroSfx
@onready var death_sfx: AudioStreamPlayer = $DeathSfx


func _ready() -> void:
	_start_position = global_position
	_slam_offset_x = absf(slam_shape.position.x)
	slam_shape.disabled = true
	hurtbox.damage_received.connect(_on_damage_received)
	sprite.animation_finished.connect(_on_animation_finished)
	reset()


## Volta ao estado inicial (usado quando o jogador morre durante a luta).
func reset() -> void:
	state = State.DORMANT
	health = max_health
	enraged = false
	facing = -1
	velocity = Vector2.ZERO
	global_position = _start_position
	_cooldown = 1.0
	sprite.modulate = Color.WHITE
	sprite.speed_scale = 1.0
	sprite.play(&"idle")
	slam_shape.set_deferred("disabled", true)
	contact_hitbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	health_changed.emit(health, max_health)


## Começa a luta: rugido de introdução e depois o chefe passa a andar e atacar.
func activate() -> void:
	if state != State.DORMANT:
		return
	state = State.INTRO
	_phase_timer = 1.4
	intro_sfx.play()
	slam_impact.emit()


func is_alive() -> bool:
	return state != State.DEAD


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 1100.0)
	_cooldown = maxf(_cooldown - delta, 0.0)

	if _slam_active_left > 0.0:
		_slam_active_left -= delta
		if _slam_active_left <= 0.0:
			slam_shape.set_deferred("disabled", true)

	match state:
		State.DORMANT, State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
		State.INTRO:
			velocity.x = 0.0
			_phase_timer -= delta
			if _phase_timer <= 0.0:
				state = State.WALK
				contact_hitbox.set_deferred("monitoring", true)
				hurtbox.set_deferred("monitorable", true)
		State.WALK:
			_process_walk()
		State.ATTACK:
			_process_attack(delta)

	move_and_slide()
	if arena_right > arena_left:
		global_position.x = clampf(global_position.x, arena_left, arena_right)
	_update_visuals()


# --- IA ----------------------------------------------------------------------

func _process_walk() -> void:
	var player := _get_player()
	if player == null:
		velocity.x = 0.0
		return

	var dx := player.global_position.x - global_position.x
	facing = 1 if dx > 0.0 else -1

	if absf(dx) <= attack_range and _cooldown <= 0.0:
		_start_attack()
		return

	var speed := walk_speed * (enraged_speed_multiplier if enraged else 1.0)
	velocity.x = 0.0 if absf(dx) < 90.0 else facing * speed


func _get_player() -> Player:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if _player == null or _player.is_dead():
		return null
	return _player


# --- Ataque especial (segue os quadros da spritesheet) -----------------------

func _start_attack() -> void:
	state = State.ATTACK
	velocity.x = 0.0
	_set_attack_phase(AttackPhase.WINDUP)
	sprite.play(&"attack")
	sprite.pause()
	sprite.frame = 0


func _set_attack_phase(phase: AttackPhase) -> void:
	attack_phase = phase
	var speed_up := 0.75 if enraged else 1.0
	match phase:
		AttackPhase.WINDUP:
			_phase_timer = windup_time * speed_up
		AttackPhase.RAISE:
			_phase_timer = raise_time * speed_up
		AttackPhase.SLAM:
			_phase_timer = slam_time
		AttackPhase.RECOVER:
			_phase_timer = recover_time * speed_up


func _process_attack(delta: float) -> void:
	velocity.x = 0.0
	_phase_timer -= delta
	if _phase_timer > 0.0:
		return

	match attack_phase:
		AttackPhase.WINDUP:
			sprite.frame = 1                      # ergue a lira sobre a cabeça
			_set_attack_phase(AttackPhase.RAISE)
			_flash_telegraph()
		AttackPhase.RAISE:
			sprite.frame = 2                      # golpe no chão + explosão
			_set_attack_phase(AttackPhase.SLAM)
			_do_slam()
		AttackPhase.SLAM:
			_set_attack_phase(AttackPhase.RECOVER)
		AttackPhase.RECOVER:
			_cooldown = attack_cooldown * (0.7 if enraged else 1.0)
			state = State.WALK


func _do_slam() -> void:
	slam_sfx.play()
	slam_impact.emit()
	_slam_active_left = slam_active_time
	slam_shape.position.x = _slam_offset_x * facing
	slam_shape.set_deferred("disabled", false)

	var impact_x := global_position.x + facing * impact_offset
	_spawn_shockwave(impact_x, facing)
	if enraged:
		_spawn_shockwave(impact_x, -facing)
		_rain_debris()


func _spawn_shockwave(at_x: float, direction: int) -> void:
	var wave := SHOCKWAVE_SCENE.instantiate() as Shockwave
	wave.direction = float(direction)
	wave.speed = shockwave_speed
	wave.position = _to_parent_local(Vector2(at_x, global_position.y))
	get_parent().add_child.call_deferred(wave)


func _rain_debris() -> void:
	for i in debris_count:
		if state == State.DEAD:
			return
		var left := arena_left + 80.0 if arena_right > arena_left else global_position.x - 500.0
		var right := arena_right - 80.0 if arena_right > arena_left else global_position.x + 500.0
		var rock := DEBRIS_SCENE.instantiate() as Debris
		rock.ground_y = global_position.y
		rock.position = _to_parent_local(Vector2(randf_range(left, right), 0.0))
		get_parent().add_child.call_deferred(rock)
		await get_tree().create_timer(0.25).timeout


func _to_parent_local(world_position: Vector2) -> Vector2:
	var parent_2d := get_parent() as Node2D
	return parent_2d.to_local(world_position) if parent_2d != null else world_position


# --- Dano e morte ------------------------------------------------------------

func _on_damage_received(amount: int, _knockback: Vector2) -> void:
	if state == State.DORMANT or state == State.INTRO or state == State.DEAD:
		return

	health = maxi(health - amount, 0)
	hit_sfx.play()
	_flash_hit()
	health_changed.emit(health, max_health)

	if health <= 0:
		_die()
	elif not enraged and float(health) <= float(max_health) * enrage_health_ratio:
		enraged = true
		intro_sfx.play()
		slam_impact.emit()
		sprite.modulate = Color(1.0, 0.55, 0.55)
		create_tween().tween_property(sprite, "modulate", Color(1.0, 0.8, 0.8), 0.6)


func _die() -> void:
	state = State.DEAD
	slam_shape.set_deferred("disabled", true)
	contact_hitbox.set_deferred("monitoring", false)
	slam_hitbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	get_tree().call_group("boss_projectiles", "queue_free")
	death_sfx.play()
	slam_impact.emit()
	sprite.modulate = Color.WHITE
	sprite.speed_scale = 1.0
	sprite.play(&"death")
	sprite.set_frame_and_progress(0, 0.0)


func _on_animation_finished() -> void:
	if state == State.DEAD and sprite.animation == &"death":
		defeated.emit()


func _flash_hit() -> void:
	sprite.modulate = Color(1.0, 0.45, 0.45)
	create_tween().tween_property(sprite, "modulate", Color(1.0, 0.8, 0.8) if enraged else Color.WHITE, 0.2)


func _flash_telegraph() -> void:
	sprite.modulate = Color(1.0, 0.9, 0.5)
	create_tween().tween_property(sprite, "modulate", Color(1.0, 0.8, 0.8) if enraged else Color.WHITE, 0.45)


# --- Animação ----------------------------------------------------------------

func _update_visuals() -> void:
	sprite.flip_h = facing < 0
	match state:
		State.DORMANT, State.INTRO:
			if sprite.animation != &"idle":
				sprite.play(&"idle")
		State.WALK:
			var moving := absf(velocity.x) > 5.0
			var wanted := &"walk" if moving else &"idle"
			if sprite.animation != wanted or not sprite.is_playing():
				sprite.play(wanted)
