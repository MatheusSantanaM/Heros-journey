class_name FloatingText
extends Label
## Texto que sobe e some (pontos, cura...). Use FloatingText.popup(...).


static func popup(parent: Node, world_position: Vector2, message: String, color: Color = Color.WHITE) -> void:
	if parent == null:
		return
	var label := FloatingText.new()
	label.text = message
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.14))
	label.add_theme_constant_override("outline_size", 8)
	label.z_index = 100
	label.position = world_position - Vector2(34.0, 20.0)
	parent.add_child(label)

	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 64.0, 0.9)
	tween.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.4)
	tween.chain().tween_callback(label.queue_free)
