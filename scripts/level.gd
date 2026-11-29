class_name LevelBase
extends Node2D
## Base das fases: liga jogador, HUD, inimigos e checkpoints; controla morte, Game Over e vitória.

enum Phase { PLAYING, DEAD, WON }

## Área da fase (x, y, largura, altura) usada como limite da câmera.
@export var camera_limits: Rect2i = Rect2i(0, 52, 7168, 648)
## Próxima fase. Vazio = esta é a última (ao chegar na porta, vai para a tela de vitória).
@export_file("*.tscn") var next_scene: String = ""
@export var completed_title: String = "Fase concluída!"
@export var enemy_points: int = 100

var phase: Phase = Phase.PLAYING
var respawn_position: Vector2
var kills: int = 0
var total_enemies: int = 0

@onready var player: Player = $Player
@onready var hud: HUD = $HUD
@onready var goal: Goal = $Goal


func _ready() -> void:
	GameState.apply_to(player)
	respawn_position = player.global_position

	player.health_changed.connect(hud.set_health)
	player.coins_changed.connect(hud.set_coins)
	player.score_changed.connect(hud.set_score)
	player.died.connect(_on_player_died)
	goal.reached.connect(_on_goal_reached)
	hud.continue_requested.connect(_on_continue_requested)

	for node in get_tree().get_nodes_in_group("checkpoints"):
		(node as Checkpoint).activated.connect(_on_checkpoint_activated)

	var enemies := get_tree().get_nodes_in_group("enemies")
	total_enemies = enemies.size()
	for node in enemies:
		(node as Enemy).died.connect(_on_enemy_died)

	hud.set_health(player.health, player.max_health)
	hud.set_coins(player.coins)
	hud.set_score(player.score)
	hud.set_lives(GameState.lives)

	apply_camera_limits(camera_limits)


func apply_camera_limits(rect: Rect2i) -> void:
	var camera := player.camera
	camera.limit_left = rect.position.x
	camera.limit_top = rect.position.y
	camera.limit_right = rect.end.x
	camera.limit_bottom = rect.end.y


## Gancho para fases com eventos próprios: chamado antes do jogador renascer.
func _before_respawn() -> void:
	pass


func _on_enemy_died(enemy: Enemy) -> void:
	kills += 1
	GameState.kills += 1
	player.add_score(enemy_points)
	FloatingText.popup(self, enemy.global_position + Vector2(0, -100), "+%d" % enemy_points, Color(1.0, 0.9, 0.5))


func _on_checkpoint_activated(spawn_position: Vector2) -> void:
	respawn_position = spawn_position


func _on_player_died() -> void:
	if phase != Phase.PLAYING:
		return
	phase = Phase.DEAD
	GameState.lives -= 1
	GameState.save_from(player)
	hud.set_lives(maxi(GameState.lives, 0))

	if GameState.lives <= 0:
		hud.show_message("Game Over", "", 0.0)
		await get_tree().create_timer(1.4).timeout
		GameState.finish(GameState.Result.GAME_OVER)
	else:
		hud.show_message("Você morreu", "Vidas restantes: %d\nPressione Enter para continuar do último checkpoint" % GameState.lives)


func _on_goal_reached() -> void:
	if phase != Phase.PLAYING:
		return
	phase = Phase.WON
	GameState.save_from(player)
	if next_scene.is_empty():
		GameState.finish(GameState.Result.VICTORY)
		return
	get_tree().paused = true
	var summary := "Pontos: %d    Moedas: %d    Inimigos: %d/%d" % [player.score, player.coins, kills, total_enemies]
	hud.show_message(completed_title, summary + "\nPressione Enter para a próxima fase", 1.0)


func _on_continue_requested() -> void:
	match phase:
		Phase.DEAD:
			hud.hide_message()
			_before_respawn()
			player.respawn(respawn_position)
			phase = Phase.PLAYING
		Phase.WON:
			get_tree().paused = false
			get_tree().change_scene_to_file(next_scene)
