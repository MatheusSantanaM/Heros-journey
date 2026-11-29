class_name HUD
extends CanvasLayer
## Interface: vida, vidas, moedas, pontuação, barra do chefe e tela de mensagem.
## Roda em PROCESS_MODE_ALWAYS para aceitar Enter mesmo com o jogo pausado.

signal continue_requested

const HEART_FULL: Texture2D = preload("res://sprites/ui/heart_full.png")
const HEART_EMPTY: Texture2D = preload("res://sprites/ui/heart_empty.png")

var _accept_enabled: bool = false

@onready var hearts: HBoxContainer = $TopBar/Hearts
@onready var lives_label: Label = $TopBar/LifeBox/LivesLabel
@onready var coin_label: Label = $TopBar/CoinBox/CoinLabel
@onready var score_label: Label = $TopBar/ScoreLabel
@onready var boss_bar: VBoxContainer = $BossBar
@onready var boss_name_label: Label = $BossBar/BossName
@onready var boss_health: ProgressBar = $BossBar/BossHealth
@onready var overlay: ColorRect = $Overlay
@onready var title_label: Label = $Overlay/Box/Title
@onready var subtitle_label: Label = $Overlay/Box/Subtitle


func _unhandled_input(event: InputEvent) -> void:
	if overlay.visible and _accept_enabled and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_accept_enabled = false
		continue_requested.emit()


func set_health(current: int, maximum: int) -> void:
	for child in hearts.get_children():
		child.queue_free()
	for i in maximum:
		var heart := TextureRect.new()
		heart.texture = HEART_FULL if i < current else HEART_EMPTY
		heart.custom_minimum_size = Vector2(44, 44)
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hearts.add_child(heart)


func set_lives(total: int) -> void:
	lives_label.text = "x %d" % total


func set_coins(total: int) -> void:
	coin_label.text = "x %d" % total


func set_score(total: int) -> void:
	score_label.text = "Pontos: %05d" % total


func show_boss(boss_name: String, maximum: int) -> void:
	boss_name_label.text = boss_name
	boss_health.max_value = maximum
	boss_health.value = maximum
	boss_bar.visible = true


func set_boss_health(current: int, maximum: int) -> void:
	boss_health.max_value = maximum
	create_tween().tween_property(boss_health, "value", float(current), 0.25)


func hide_boss() -> void:
	boss_bar.visible = false


func show_message(title: String, subtitle: String, delay: float = 0.8) -> void:
	title_label.text = title
	subtitle_label.text = subtitle
	overlay.visible = true
	_accept_enabled = false
	if delay <= 0.0:
		return
	await get_tree().create_timer(delay, true).timeout
	_accept_enabled = overlay.visible


func hide_message() -> void:
	overlay.visible = false
	_accept_enabled = false
