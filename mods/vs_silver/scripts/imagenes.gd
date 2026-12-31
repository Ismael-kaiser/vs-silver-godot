extends Node
## Clips de imagen de la linea de tiempo del editor (pedido del usuario): una imagen o una escena de Godot que entra y
## sale con la cancion. Evento: {n: imagen, imagen2 o imagen3; a: archivo ("" la quita); x, y: corrida desde el centro;
## e: tamano; g: giro en grados; d: fondo, frente o interfaz; s: cuanto tarda en aparecer o irse}.

var guion: Node
## [inicio, fin, cuanto tarda en entrar, cuanto en salir, nodo]
var puestas: Array = []


func cargar() -> void:
	for p: Array in puestas:
		if is_instance_valid(p[4]):
			p[4].queue_free()
	puestas.clear()
	for cual: String in ["imagen", "imagen2", "imagen3"]:
		var lista: Array = []
		for ev: EventData in guion.game.chart.events:
			if ev.name == &"Silver" and ev.data.get(&"values", {}).get("n", "") == cual:
				lista.push_back(ev)
		for i: int in lista.size():
			var v: Dictionary = lista[i].data[&"values"]
			var archivo := str(v.get("a", ""))
			if archivo.is_empty() or not ResourceLoader.exists(archivo):
				continue
			var fin := INF
			var sale := 0.0
			if i + 1 < lista.size():
				fin = lista[i + 1].time
				sale = float(lista[i + 1].data[&"values"].get("s", 0.0))
			puestas.push_back([lista[i].time, fin, float(v.get("s", 0.0)), sale, _crear(load(archivo), v)])


func _crear(que: Resource, v: Dictionary) -> Node2D:
	var caja := Node2D.new()
	caja.name = "ImagenLinea"
	caja.visible = false
	if que is Image:
		que = ImageTexture.create_from_image(que)
	if que is Texture2D:
		var s := Sprite2D.new()
		s.texture = que
		caja.add_child(s)
	elif que is PackedScene:
		caja.add_child((que as PackedScene).instantiate())
	caja.scale = Vector2.ONE * float(v.get("e", 1.0))
	caja.rotation_degrees = float(v.get("g", 0.0))
	var corre := Vector2(float(v.get("x", 0.0)), float(v.get("y", 0.0)))
	var donde := String(v.get("d", "frente"))
	if donde == "interfaz" or not is_instance_valid(guion.stage):
		caja.position = guion.get_viewport().get_visible_rect().size * 0.5 + corre
		guion.game.hud_layer.add_child(caja)
	else:
		# El centro del escenario: entre los dos que cantan, a la altura del pecho.
		var centro := Vector2.ZERO
		if is_instance_valid(guion.player) and is_instance_valid(guion.opponent):
			centro = (guion.player.global_position + guion.opponent.global_position) * 0.5 - Vector2(0.0, 220.0)
		guion.stage.add_child(caja)
		caja.global_position = centro + corre
		# Delante de los que cantan, o detras de todos ellos.
		var alturas: Array = [guion.player, guion.opponent, guion.spectator].filter(is_instance_valid).map(func(n: Node2D) -> int: return n.z_index)
		if not alturas.is_empty():
			caja.z_index = alturas.max() + 20 if donde == "frente" else alturas.min() - 1
	return caja


func mover(segundo: float) -> void:
	for p: Array in puestas:
		var caja: Node2D = p[4]
		var alfa := 0.0
		if segundo >= p[0] and segundo < p[1] + p[3]:
			alfa = clampf((segundo - p[0]) / p[2], 0.0, 1.0) if p[2] > 0.0 else 1.0
			if segundo > p[1]:
				alfa *= 1.0 - (segundo - p[1]) / p[3]
		caja.visible = alfa > 0.0
		caja.modulate.a = alfa

# Para Ale: en cada cuadro de este juego hay un ratito mio pensando en ti. Isra.
