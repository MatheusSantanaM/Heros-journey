extends Node
## Estado compartilhado entre fases e telas (registrado como autoload "GameState").

enum Result { GAME_OVER, VICTORY }

const LEVELS: Array[String] = [
	"res://scenes/levels/level_1.tscn",
	"res://scenes/levels/level_2.tscn",
]
const END_SCREEN: String = "res://scenes/ui/end_screen.tscn"
const START_LIVES: int = 3

var score: int = 0
var coins: int = 0
var kills: int = 0
var lives: int = START_LIVES
var result: Result = Result.GAME_OVER


func new_run() -> void:
	score = 0
	coins = 0
	kills = 0
	lives = START_LIVES
	result = Result.GAME_OVER


## Guarda os totais do jogador antes de trocar de cena.
func save_from(player: Player) -> void:
	score = player.score
	coins = player.coins


## Restaura os totais no jogador ao entrar numa fase.
func apply_to(player: Player) -> void:
	player.set_totals(score, coins)


func finish(new_result: Result) -> void:
	result = new_result
	get_tree().paused = false
	get_tree().change_scene_to_file(END_SCREEN)


## "Voltar à Demo": começa uma nova partida na primeira fase.
func restart_demo() -> void:
	new_run()
	get_tree().paused = false
	get_tree().change_scene_to_file(LEVELS[0])
