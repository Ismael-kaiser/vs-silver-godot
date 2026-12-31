extends Node2D
## Modo historia de VS Silver (port de armarHistoria/moverHistoria): fondo negro con trama; a la izquierda el titulo,
## las tres canciones, los puntos, la dificultad y JUGAR con su flecha; a la derecha la tarjeta que pasa por las tres.

const DIFICULTADES: Array[String] = ["easy", "normal", "hard"]

static var cual: int = 1

var t: float = 0.0
var e: String = ""
var tarjetas: Array[Sprite2D] = []
var puntos: Label
var dificultad: Sprite2D
var entra: Sprite2D
var flecha: Sprite2D
var elegido: bool = false
var puntos_vistos: float = 0.0
## Deslizar con el dedo o el raton para cambiar la dificultad.
var apretado: bool = false
var deslizado: bool = false
var desliza_suma: float = 0.0
const PASO_DESLIZA := 90.0


func _centrado(nombre: String, y: float) -> Sprite2D:
	var s := SilverMenus.pieza(self, nombre, Vector2(0.0, y))
	s.position.x = 340.0 - s.texture.get_width() / 2.0
	return s


func _ready() -> void:
	SilverMenus.musica_menu()
	e = "-es" if SilverMenus.es() else ""
	SilverMenus.cubrir(SilverMenus.pieza(self, "historia-negro", Vector2.ZERO))
	var titulo := _centrado("historia-titulo" + e, -140.0)
	create_tween().tween_property(titulo, ^"position:y", 40.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_centrado("historia-canciones" + e, 190.0)
	# Cinco canciones en el orden oficial: van mas juntas y un poco mas chicas para caber sobre el puntaje.
	var lista: Array[String] = ["timeless", "absolution", "0", "1", "2"]
	for i: int in lista.size():
		var c := _centrado("historia-lista-" + lista[i], 218.0 + i * 44.0)
		c.scale = Vector2(0.8, 0.8)
		c.position.x = 340.0 - c.texture.get_width() * 0.4
		c.modulate.a = 0.0
		create_tween().tween_property(c, ^"modulate:a", 1.0, 0.4).set_delay(0.15 + 0.08 * i)
	# La tarjeta grande: las tres van una encima de otra y se funden cada pocos segundos.
	for n: String in ["sunset", "chaotic", "spatial"]:
		var tj := SilverMenus.pieza(self, "historia-tarjeta-" + n, Vector2(720.0, 70.0))
		tj.modulate.a = 0.0
		tarjetas.push_back(tj)
	tarjetas[0].modulate.a = 1.0
	tarjetas[0].position.y = 800.0
	create_tween().tween_property(tarjetas[0], ^"position:y", 70.0, 0.65).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT).set_delay(0.1)
	puntos = SilverMenus.texto(self, "", Vector2(0.0, 452.0), 26, Color("e8f6fa"))
	dificultad = _centrado("historia-dif-normal" + e, 500.0)
	dificultad.centered = true
	entra = SilverMenus.pieza(self, "historia-jugar" + e, Vector2.ZERO)
	entra.centered = true
	entra.position = Vector2(340.0 + 40.0, 800.0 + entra.texture.get_height() / 2.0)
	create_tween().tween_property(entra, ^"position:y", 565.0 + entra.texture.get_height() / 2.0, 0.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT).set_delay(0.45)
	flecha = SilverMenus.pieza(self, "flecha-moderna", Vector2(0.0, 800.0))
	_poner_dificultad(false)


func _total() -> int:
	var suma := 0
	for cancion: StringName in SilverMenus.SEMANA:
		suma += int(Highscores.get_score(cancion, DIFICULTADES[cual]).get("score", 0)) if str(Highscores.get_score(cancion, DIFICULTADES[cual]).get("score", "N/A")) != "N/A" else 0
	return suma


func _poner_dificultad(brinco: bool) -> void:
	dificultad.texture = SilverMenus.img("historia-dif-" + DIFICULTADES[cual] + e)
	dificultad.position = Vector2(340.0, 500.0 + dificultad.texture.get_height() / 2.0)
	if brinco:
		dificultad.scale = Vector2(1.15, 1.15)
		create_tween().tween_property(dificultad, ^"scale", Vector2.ONE, 0.2)


func _unhandled_input(event: InputEvent) -> void:
	if elegido:
		return
	if event.is_action_pressed(&"menu_left") or event.is_action_pressed(&"menu_right"):
		cual = posmod(cual + (1 if event.is_action_pressed(&"menu_right") else -1), 3)
		MenuSounds.scroll.play()
		_poner_dificultad(true)
	elif event.is_action_pressed(&"menu_cancel"):
		elegido = true
		MenuSounds.cancel.play()
		SceneManager.transition_to_file(SilverMenus.PRINCIPAL)
	elif event.is_action_pressed(&"menu_accept"):
		_jugar()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# Rueda del raton: cambia la dificultad.
		_cambiar_dificultad(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		# El toque llega como raton: al apretar se arma el deslizar y al soltar, si no se deslizo, es un toque.
		apretado = true
		deslizado = false
		desliza_suma = 0.0
	elif event is InputEventMouseMotion and apretado:
		desliza_suma += event.relative.x
		if absf(desliza_suma) > 18.0:
			deslizado = true
		# Deslizar a la derecha sube la dificultad; a la izquierda la baja.
		if absf(desliza_suma) >= PASO_DESLIZA:
			_cambiar_dificultad(1 if desliza_suma > 0.0 else -1)
			desliza_suma = 0.0
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and apretado:
		apretado = false
		if deslizado:
			return
		var punto: Vector2 = make_input_local(event).position
		var mitad := entra.texture.get_size() / 2.0
		if Rect2(entra.position - mitad, mitad * 2.0).has_point(punto):
			_jugar()
		elif Rect2(dificultad.position - dificultad.texture.get_size() / 2.0, dificultad.texture.get_size()).has_point(punto):
			# La mitad izquierda del letrero baja la dificultad y la derecha la sube.
			_cambiar_dificultad(-1 if punto.x < dificultad.position.x else 1)


func _cambiar_dificultad(lado: int) -> void:
	cual = posmod(cual + lado, 3)
	MenuSounds.scroll.play()
	_poner_dificultad(true)


func _jugar() -> void:
	elegido = true
	MenuSounds.confirm.play()
	# La musica de fondo del menu se apaga suave.
	create_tween().tween_property(MenuSounds.music, ^"volume_db", -60.0, 0.6)
	var dif := DIFICULTADES[cual]
	Game.load_settings[&"songs_folder"] = SilverMenus.CANCIONES
	Game.load_settings[&"song_name"] = SilverMenus.SEMANA[0]
	Game.load_settings[&"song_difficulty"] = dif
	Game.load_settings[&"mode_name"] = "Story Mode"
	Game.load_settings[&"exit_scene_path"] = SilverMenus.HISTORIA
	Game.load_settings[&"playlist"].clear()
	for i: int in range(1, SilverMenus.SEMANA.size()):
		var entrada: Dictionary[StringName, StringName] = {&"name": SilverMenus.SEMANA[i], &"difficulty": StringName(dif)}
		Game.load_settings[&"playlist"].push_back(entrada)
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		MenuSounds.music.stop()
		MenuSounds.music.volume_db = 0.0
		SilverCarga.ir(SongLoader.get_scene_path(SilverMenus.SEMANA[0], SilverMenus.CANCIONES)))


func _process(delta: float) -> void:
	t += delta
	# Tarjeta grande: 2.6 s cada cancion, con un fundido corto.
	var paso := t / 2.6
	var ahora := int(floor(paso)) % 3
	var mezcla := minf(1.0, (paso - floor(paso)) / 0.14)
	if t >= 0.8:
		for k: int in 3:
			tarjetas[k].modulate.a = mezcla if k == ahora else (1.0 - mezcla if k == (ahora + 2) % 3 else 0.0)
			tarjetas[k].position.y = 70.0 + 4.0 * sin(t * 1.3)
	puntos_vistos = lerpf(puntos_vistos, float(_total()), minf(1.0, delta * 8.0))
	var dice := ("PUNTOS  " if e != "" else "SCORE  ") + str(roundi(puntos_vistos))
	if puntos.text != dice:
		puntos.text = dice
		puntos.position.x = 340.0 - puntos.get_minimum_size().x / 2.0
	# La flecha va a media altura de JUGAR y late hacia el.
	flecha.position = Vector2(entra.position.x - entra.texture.get_width() / 2.0 - 150.0 + 8.0 * maxf(0.0, sin(t * 4.2)), entra.position.y - flecha.texture.get_height() / 2.0)
	if elegido:
		entra.visible = int(t * 14.0) % 2 == 0
		return
	var encima := Rect2(entra.position - entra.texture.get_size() / 2.0, entra.texture.get_size()).has_point(get_global_mouse_position())
	SilverCursor.sobre_boton = encima
	entra.modulate = Color("7ff2e4") if encima else Color.WHITE
	entra.scale = Vector2.ONE * (1.06 if encima else 1.0 + 0.02 * sin(t * 3.0))


# Para Ale: mi modo historia favorito es el nuestro, y todavía no se acaba. Isra.
