extends Control
## Tela inicial: título, botão Jogar, painel de controles e sair (fora do navegador).

const SOUND_CONFIRM: AudioStream = preload("res://audio/ui_confirm.wav")

## Linhas da tabela de controles: ação, teclado, controle.
const CONTROLS: Array = [
	["Ação", "Teclado"],
	["Mover", "A / D ou Setas"],
	["Pular", "Espaço ou W"],
	["Atacar", "Z"],
	["Continuar", "Enter"],
]

var _starting: bool = false

@onready var play_button: Button = $Menu/PlayButton
@onready var controls_button: Button = $Menu/ControlsButton
@onready var quit_button: Button = $Menu/QuitButton
@onready var controls_overlay: ColorRect = $ControlsOverlay
@onready var controls_grid: GridContainer = $ControlsOverlay/Panel/Box/Grid
@onready var back_button: Button = $ControlsOverlay/Panel/Box/BackButton
@onready var sfx: AudioStreamPlayer = $Sfx


func _ready() -> void:
	_build_controls_table()
	play_button.pressed.connect(_on_play_pressed)
	controls_button.pressed.connect(_show_controls)
	back_button.pressed.connect(_hide_controls)
	quit_button.pressed.connect(get_tree().quit)
	quit_button.visible = not OS.has_feature("web")
	play_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if controls_overlay.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_hide_controls()


func _build_controls_table() -> void:
	for row_index in CONTROLS.size():
		for text in CONTROLS[row_index]:
			var label := Label.new()
			label.text = text
			label.add_theme_font_size_override("font_size", 24)
			label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.14))
			label.add_theme_constant_override("outline_size", 6)
			if row_index == 0:
				label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.38))
			controls_grid.add_child(label)


func _show_controls() -> void:
	sfx.play()
	controls_overlay.visible = true
	back_button.grab_focus()


func _hide_controls() -> void:
	sfx.play()
	controls_overlay.visible = false
	controls_button.grab_focus()


func _on_play_pressed() -> void:
	if _starting:
		return
	_starting = true
	sfx.play()
	# Pequena pausa para o som de confirmação não ser cortado pela troca de cena.
	await get_tree().create_timer(0.2).timeout
	GameState.restart_demo()
