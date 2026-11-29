class_name Player
extends CharacterBody2D
## Protagonista: movimento, pulo, ataque, dano e morte.

signal health_changed(current: int, maximum: int)
signal died
signal coins_changed(total: int)
signal score_changed(total: int)

enum State { IDLE, RUN, JUMP, FALL, ATTACK, HURT, DEAD }

@export_group("Movimento")
@export var move_speed: float = 450.0
@export var acceleration: float = 4000.0
@export var deceleration: float = 5000.0

@export_group("Pulo")
@export var jump_velocity: float = -800.0
@export var gravity: float = 1900.0
@export var max_fall_speed: float = 1100.0
## Ao soltar o botão durante a subida, a velocidade vertical é multiplicada por isso.
@export_range(0.0, 1.0) var jump_cut_multiplier: float = 0.4
## Tempo (s) em que ainda se pode pular depois de sair da plataforma.
@export var coyote_time: float = 0.1
## Tempo (s) em que um pulo apertado um pouco antes de pousar ainda vale.
@export var jump_buffer_time: float = 0.12

@export_group("Vida")
@export var max_health: int = 3
@export var invulnerability_time: float = 1.0
@export var blink_interval: float = 0.1
## Tempo (s) sem controle após levar dano.
@export var hurt_time: float = 0.25

@export_group("Ataque")
@export var attack_cooldown: float = 0.15
## Frames da animação "attack" em que o hitbox fica ativo (inclusive).
@export var attack_active_frames: Vector2i = Vector2i(1, 3)

@export_group("Queda")
## Se o jogador passar dessa posição Y (caiu da fase), ele morre.
@export var fall_limit_y: float = 900.0

var health: int
var coins: int = 0
var score: int = 0
var state: State = State.IDLE
## 1 = direita, -1 = esquerda. A arte original olha para a direita.
var facing: int = 1

var _input_dir: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _hurt_timer: float = 0.0
var _invuln_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _hitbox_offset_x: float = 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var camera: Camera2D = $Camera2D
@onready var hitbox: Hitbox = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var sfx_jump: AudioStreamPlayer = $Sfx/Jump
@onready var sfx_attack: AudioStreamPlayer = $Sfx/Attack
@onready var sfx_hit: AudioStreamPlayer = $Sfx/Hit
@onready var sfx_hurt: AudioStreamPlayer = $Sfx/Hurt
@onready var sfx_death: AudioStreamPlayer = $Sfx/Death


func _ready() -> void:
	health = max_health
	_hitbox_offset_x = absf(hitbox_shape.position.x)
	hitbox.monitoring = false

	hurtbox.damage_received.connect(_on_damage_received)
	hitbox.hit_registered.connect(_on_hit_registered)
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.frame_changed.connect(_on_frame_changed)

	health_changed.emit(health, max_health)


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_apply_gravity(delta)

	match state:
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, deceleration * delta)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, deceleration * 0.2 * delta)
			_hurt_timer -= delta
			if _hurt_timer <= 0.0:
				state = State.IDLE
		State.ATTACK:
			# No chão o golpe prende o personagem; no ar ele ainda controla o movimento.
			_handle_horizontal(delta, false, not is_on_floor())
			_handle_jump()
		_:
			_handle_horizontal(delta, true, true)
			_handle_jump()
			_update_locomotion_state()
			_handle_attack_input()

	move_and_slide()
	_update_visuals()

	if state != State.DEAD and global_position.y > fall_limit_y:
		_die(Vector2.ZERO)


# --- Movimento ---------------------------------------------------------------

func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	_attack_cooldown_timer = maxf(_attack_cooldown_timer - delta, 0.0)

	if _invuln_timer > 0.0:
		_invuln_timer -= delta
		if _invuln_timer <= 0.0:
			_invuln_timer = 0.0
			sprite.modulate.a = 1.0
			# Reativar a hurtbox faz o Hitbox notificar de novo se ainda houver contato.
			hurtbox.set_deferred("monitorable", true)
		else:
			var blink_off := int(_invuln_timer / blink_interval) % 2 == 0
			sprite.modulate.a = 0.3 if blink_off else 1.0


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)


func _handle_horizontal(delta: float, can_turn: bool, can_move: bool) -> void:
	var direction := Input.get_axis("walk_left", "walk_right")
	_input_dir = direction

	if can_move and direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * move_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, deceleration * delta)

	if can_turn and direction != 0.0:
		facing = 1 if direction > 0.0 else -1


func _handle_jump() -> void:
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		sfx_jump.play()

	# Pulo de altura variável: soltar o botão corta a subida.
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier


func _update_locomotion_state() -> void:
	if not is_on_floor():
		state = State.JUMP if velocity.y < 0.0 else State.FALL
	elif _input_dir != 0.0:
		state = State.RUN
	else:
		state = State.IDLE


# --- Ataque ------------------------------------------------------------------

func _handle_attack_input() -> void:
	if Input.is_action_just_pressed("attack") and _attack_cooldown_timer <= 0.0:
		_start_attack()


func _start_attack() -> void:
	state = State.ATTACK
	hitbox_shape.position.x = _hitbox_offset_x * facing
	sfx_attack.play()
	sprite.play(&"attack")
	sprite.set_frame_and_progress(0, 0.0)


func _end_attack() -> void:
	hitbox.set_deferred("monitoring", false)
	_attack_cooldown_timer = attack_cooldown
	state = State.IDLE


func _on_frame_changed() -> void:
	if state != State.ATTACK or sprite.animation != &"attack":
		return
	var active := sprite.frame >= attack_active_frames.x and sprite.frame <= attack_active_frames.y
	hitbox.set_deferred("monitoring", active)


func _on_animation_finished() -> void:
	if state == State.ATTACK and sprite.animation == &"attack":
		_end_attack()
	elif state == State.DEAD and sprite.animation == &"death":
		died.emit()


# --- Dano e morte ------------------------------------------------------------

func _on_damage_received(amount: int, knockback: Vector2) -> void:
	if state == State.DEAD or _invuln_timer > 0.0:
		return

	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)

	if health == 0:
		_die(knockback)
		return

	hitbox.set_deferred("monitoring", false)
	state = State.HURT
	_hurt_timer = hurt_time
	velocity = knockback

	_invuln_timer = invulnerability_time
	hurtbox.set_deferred("monitorable", false)

	sfx_hurt.play()
	sprite.play(&"hit")
	sprite.set_frame_and_progress(0, 0.0)


func _die(knockback: Vector2) -> void:
	state = State.DEAD
	_invuln_timer = 0.0
	sprite.modulate.a = 1.0
	velocity.x = knockback.x * 0.5
	hitbox.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	sfx_death.play()
	sprite.play(&"death")
	sprite.set_frame_and_progress(0, 0.0)


# --- API pública (itens, checkpoints, fase) ----------------------------------

func is_dead() -> bool:
	return state == State.DEAD


func add_coin(amount: int = 1) -> void:
	coins += amount
	coins_changed.emit(coins)
	add_score(10 * amount)


func add_score(points: int) -> void:
	score += points
	score_changed.emit(score)


## Define os totais ao entrar numa fase (vindos do GameState).
func set_totals(new_score: int, new_coins: int) -> void:
	score = new_score
	coins = new_coins
	score_changed.emit(score)
	coins_changed.emit(coins)


## Tremor de câmera (golpes do chefe, etc.).
func shake_camera(strength: float = 10.0, duration: float = 0.3) -> void:
	var steps := maxi(int(duration / 0.03), 1)
	var tween := create_tween()
	for i in steps:
		var falloff := 1.0 - float(i) / float(steps)
		var shake := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength * falloff
		tween.tween_property(camera, "offset", shake, 0.03)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.03)


## Cura vida. Retorna false se já estava com a vida cheia (ou morto).
func heal(amount: int) -> bool:
	if is_dead() or health >= max_health:
		return false
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)
	return true


## Renasce na posição dada com vida cheia e um instante de invulnerabilidade.
func respawn(at: Vector2) -> void:
	global_position = at
	velocity = Vector2.ZERO
	health = max_health
	state = State.IDLE
	facing = 1
	_hurt_timer = 0.0
	_attack_cooldown_timer = 0.0
	_invuln_timer = invulnerability_time
	hurtbox.set_deferred("monitorable", false)
	hitbox.set_deferred("monitoring", false)
	sprite.modulate.a = 1.0
	sprite.play(&"idle")
	camera.reset_smoothing()
	health_changed.emit(health, max_health)


func _on_hit_registered(_target: Hurtbox) -> void:
	sfx_hit.play()


# --- Animação ----------------------------------------------------------------

func _update_visuals() -> void:
	sprite.flip_h = facing < 0

	match state:
		State.IDLE:
			_play_loop(&"idle")
		State.RUN:
			_play_loop(&"run")
		State.JUMP, State.FALL:
			if sprite.animation != &"jump":
				sprite.play(&"jump")
			sprite.pause()
			sprite.frame = 1 if velocity.y < 0.0 else 2


func _play_loop(anim: StringName) -> void:
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)
