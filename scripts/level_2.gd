extends LevelBase
## Fase 2: corredor com inimigos e a arena do chefe.
## Ao entrar na arena a porta de pedra (Gate) fecha — pintada em tempo de execução com o AutoTile —
## a câmera trava e a luta começa. Ao vencer, a porta de saída aparece.

## Área da arena (x, y, largura, altura): a câmera fica presa nela durante a luta.
@export var arena_rect: Rect2i = Rect2i(2944, 52, 1152, 648)
## Células (coluna, linha) pintadas no Gate para fechar a arena.
@export var gate_column: int = 46
@export var gate_top_row: int = 3
@export var gate_bottom_row: int = 8

var fight_started: bool = false
var boss_defeated: bool = false

@onready var boss: Boss = $Boss
@onready var boss_trigger: Area2D = $BossTrigger
@onready var gate: TileMapLayer = $Gate


func _ready() -> void:
	super()
	boss.arena_left = float(arena_rect.position.x) + 70.0
	boss.arena_right = float(arena_rect.end.x) - 70.0
	boss.health_changed.connect(hud.set_boss_health)
	boss.slam_impact.connect(_on_boss_slam)
	boss.defeated.connect(_on_boss_defeated)
	boss_trigger.body_entered.connect(_on_trigger_entered)


func _on_trigger_entered(body: Node2D) -> void:
	if fight_started or boss_defeated or not (body is Player):
		return
	if (body as Player).is_dead():
		return
	fight_started = true
	_close_gate()
	apply_camera_limits(arena_rect)
	hud.show_boss(boss.boss_name, boss.max_health)
	boss.activate()


func _close_gate() -> void:
	var cells: Array[Vector2i] = []
	for row in range(gate_top_row, gate_bottom_row + 1):
		cells.append(Vector2i(gate_column, row))
	# AutoTile em tempo de execução: o TileSet escolhe sozinho a peça certa de cada célula.
	gate.set_cells_terrain_connect(cells, 0, 1)


func _on_boss_slam() -> void:
	player.shake_camera(12.0, 0.35)


func _on_boss_defeated() -> void:
	boss_defeated = true
	hud.hide_boss()
	gate.clear()
	player.add_score(1000)
	FloatingText.popup(self, boss.global_position + Vector2(0, -260), "+1000", Color(1.0, 0.9, 0.5))
	# Recompensa invocada por código: várias moedas e um coração.
	for i in 12:
		Pickup.spawn(self, boss.global_position + Vector2(randf_range(-60.0, 60.0), -120.0), Pickup.Kind.COIN, true)
	Pickup.spawn(self, boss.global_position + Vector2(0, -140), Pickup.Kind.HEART, true)
	goal.reveal()


func _before_respawn() -> void:
	if fight_started and not boss_defeated:
		fight_started = false
		boss.reset()
		gate.clear()
		hud.hide_boss()
		get_tree().call_group("boss_projectiles", "queue_free")
		apply_camera_limits(camera_limits)
