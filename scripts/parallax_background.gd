extends CanvasLayer
## Fundo em camadas com parallax horizontal.
## Cada Sprite2D filho com os metadados "factor" (e opcionalmente "drift") rola conforme a câmera;
## sprites sem "factor" ficam parados (ex.: o céu).


func _process(_delta: float) -> void:
	# Sem câmera (ex.: tela inicial) só as camadas com "drift" se movem.
	var camera := get_viewport().get_camera_2d()
	var camera_x := camera.get_screen_center_position().x if camera != null else 0.0
	var time := Time.get_ticks_msec() / 1000.0
	for child in get_children():
		var sprite := child as Sprite2D
		if sprite == null or sprite.texture == null or not sprite.has_meta("factor"):
			continue
		var tile := float(sprite.texture.get_width())
		var offset := camera_x * float(sprite.get_meta("factor")) + time * float(sprite.get_meta("drift", 0.0))
		var rect := sprite.region_rect
		rect.position.x = fposmod(offset, tile)
		sprite.region_rect = rect
