extends Control
## Tela final: "Game Over" (perdeu todas as vidas) ou "Vitória" (derrotou o chefe).
## Mostra a pontuação, o nome do autor e os créditos; o botão volta ao início da demo.

## >>> Coloque aqui o seu nome <<<
@export var author_name: String = "Matheus Santana"

const CREDITS_TEXT: String = """[b]Créditos e recursos de terceiros[/b]
• Engine: Godot 4 (licença MIT).
• Sprites do protagonista, dos inimigos e do chefe: gerados com IA; personagens inspirados na franquia Persona (Atlus) — uso educacional, sem fins lucrativos.
• Tileset (com AutoTile), cenários, itens, interface e efeitos sonoros: criados por código com auxílio de IA.
• Programação: escrita com auxílio de IA e adaptada pelo autor."""

const SOUND_GAME_OVER: AudioStream = preload("res://audio/game_over.wav")
const SOUND_VICTORY: AudioStream = preload("res://audio/victory.wav")

@onready var title_label: Label = $Margin/Box/Title
@onready var subtitle_label: Label = $Margin/Box/Subtitle
@onready var stats_label: Label = $Margin/Box/Stats
@onready var author_label: Label = $Margin/Box/Author
@onready var credits_label: RichTextLabel = $Margin/Box/Credits
@onready var retry_button: Button = $Margin/Box/Buttons/RetryButton
@onready var quit_button: Button = $Margin/Box/Buttons/QuitButton
@onready var sfx: AudioStreamPlayer = $Sfx


func _ready() -> void:
	var won := GameState.result == GameState.Result.VICTORY
	title_label.text = "VITÓRIA!" if won else "GAME OVER"
	title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35) if won else Color(0.92, 0.25, 0.3))
	subtitle_label.text = "O Harpista foi derrotada. A jornada do herói continua..." if won else "Suas vidas acabaram. Tente de novo!"
	stats_label.text = "Pontuação: %d     Moedas: %d     Inimigos derrotados: %d" % [GameState.score, GameState.coins, GameState.kills]
	author_label.text = "Desenvolvido por: %s" % author_name
	credits_label.text = CREDITS_TEXT

	retry_button.pressed.connect(_on_retry_pressed)
	quit_button.pressed.connect(get_tree().quit)
	quit_button.visible = not OS.has_feature("web")
	retry_button.grab_focus()

	sfx.stream = SOUND_VICTORY if won else SOUND_GAME_OVER
	sfx.play()


func _on_retry_pressed() -> void:
	GameState.restart_demo()
