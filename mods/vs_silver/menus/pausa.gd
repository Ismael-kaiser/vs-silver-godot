extends CanvasLayer
## Pausa de VS Silver: panel de vidrio negro mate en diagonal a la derecha; la cancion y las opciones van alineadas a un mismo margen.
## Las letras las escribe el juego y se achican hasta caber en su renglon. Al pausar se esconde suave la interfaz del
## juego y al continuar sale la misma cuenta del inicio de la cancion (CountdownContainer, con el estilo del HUD).
## ISRA Y ALE. Para Alejandra Fulguera, mi amor: te extraño.

const PRINCIPAL: Array[String] = ["resume", "restart", "difficulty", "exit"]
const DIFICULTAD: Array[String] = ["easy", "normal", "hard", "back"]
const TEXTOS: Dictionary = {
	"resume": ["Resume", "Continuar"], "restart": ["Restart", "Reiniciar"], "difficulty": ["Difficulty", "Dificultad"],
	"exit": ["Exit to menu", "Salir al menu"], "easy": ["Easy", "Facil"], "normal": ["Normal", "Normal"],
	"hard": ["Hard", "Dificil"], "back": ["Back", "Volver"],
}
const CLARO := Color("e6eaee")
const GRIS := Color("b4bbc4")
const TINTA := Color("14161a")
## Panel: la diagonal va de lado a lado de la pantalla; sus otras orillas quedan fuera.
const PANEL := Vector2(838.0, -10.0)
const PANEL_MEDIDA := Vector2(660.0, 740.0)
const PANEL_INCLINA := 178.0
## Margen derecho de todo lo escrito en el panel, alto de cada opcion, separacion y donde acaba la ultima.
const MARGEN := 1234.0
## Inclinacion de las letras: la misma de la orilla del panel.
const INCLINADO := 0.24
const ALTO := 54.0
const PASO := 66.0
const FONDO_FILAS := 690.0
## En el telefono van mas separados, para tocarlos con el dedo.
var paso := PASO
var tactil := false

var es: bool = true
## Con una sola dificultad (canciones ocultas) no se ofrece cambiarla.
var principal: Array[String] = PRINCIPAL
var opciones: Array[String] = PRINCIPAL
var elegida: int = 0
var entrada: float = 0.0
var cambio: float = 1.0
var abierto: float = 0.0
var cuenta: float = -1.0
var mostrado: int = -1
var activo: bool = true
var fondo: ColorRect
var panel: ColorRect
var titulo: Node2D
var ayuda: Label
var conteo: CountdownContainer
var filas: Array[Node2D] = []
var datos: Array[Node2D] = []
var musica: AudioStreamPlayer
var alfa_hud: float = 1.0


## Una pieza de vidrio oscuro; «ajustes» son los valores de shaders/cristal.gdshader que cambian en ella.
func _vidrio(padre: Node, medida: Vector2, inclina: float, ajustes: Dictionary) -> ColorRect:
	var c := ColorRect.new()
	c.size = medida
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load(SilverMenus.S + "cristal.gdshader")
	m.set_shader_parameter(&"u_medida", medida)
	m.set_shader_parameter(&"u_inclina", inclina)
	for clave: StringName in ajustes:
		m.set_shader_parameter(clave, ajustes[clave])
	c.material = m
	padre.add_child(c)
	return c


## Letras centradas en su hueco: bajan de tamano hasta caber, asi nunca se salen.
func _letras(padre: Node, dice: String, hueco: Rect2, medida: int, color: Color) -> Label:
	var fuente: Font = load(SilverMenus.FUENTE)
	while medida > 8 and fuente.get_string_size(dice, HORIZONTAL_ALIGNMENT_LEFT, -1, medida).x > hueco.size.x:
		medida -= 1
	var l := SilverMenus.texto(padre, dice, hueco.position, medida, color)
	l.size = hueco.size
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Un renglon de letras inclinadas que acaba en el margen derecho; su origen es ese margen, a media altura.
func _renglon(padre: Node, dice: String, y: float, ancho: float, alto: float, medida: int, color: Color) -> Node2D:
	var n := Node2D.new()
	n.skew = INCLINADO
	n.position = Vector2(MARGEN, y + alto / 2.0)
	padre.add_child(n)
	var l := _letras(n, dice, Rect2(-ancho, -alto / 2.0, ancho, alto), medida, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return n


## Raya blanca que nace en el margen derecho y se desvanece hacia la izquierda.
func _raya(padre: Node, y: float, largo: float, alfa: float) -> void:
	var r := Line2D.new()
	r.gradient = Gradient.new()
	r.gradient.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	r.width = 2.5
	r.points = PackedVector2Array([Vector2(MARGEN, y), Vector2(MARGEN - largo, y)])
	r.modulate.a = alfa
	padre.add_child(r)


## Metal pulido con un destello que lo recorre (shaders/acero.gdshader).
func _acero(pieza: CanvasItem, ajustes: Dictionary) -> void:
	var m := ShaderMaterial.new()
	m.shader = load(SilverMenus.S + "acero.gdshader")
	for clave: StringName in ajustes:
		m.set_shader_parameter(clave, ajustes[clave])
	pieza.material = m


## Donde va la orilla diagonal del panel a esa altura.
func _orilla(y: float) -> float:
	return PANEL.x + PANEL_INCLINA * (1.0 - (y - PANEL.y) / PANEL_MEDIDA.y)


## Una opcion: su letra al margen derecho con una raya abajo. La elegida es mas grande y blanca, sobre una franja negra
## que va de la orilla del panel hasta el borde de la pantalla, y brilla como metal.
func _opcion(dice: String, mia: bool, y: float) -> Node2D:
	var n := Node2D.new()
	add_child(n)
	if mia:
		var franja := _vidrio(n, Vector2(600.0, ALTO), PANEL_INCLINA * ALTO / PANEL_MEDIDA.y,
			{&"u_borde": 0.0, &"u_borde_alfa": 0.0, &"u_color": Color(0.0, 0.0, 0.0, 0.72)})
		franja.position.x = _orilla(y + ALTO)
	var medida := 36 if mia else 28
	var l: Label = _renglon(n, dice, 0.0, 320.0, ALTO, medida, Color.WHITE if mia else GRIS).get_child(0)
	var ancho: float = l.get_theme_font(&"font").get_string_size(dice, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size(&"font_size")).x
	if mia:
		_acero(l, {&"u_medio": ALTO / 2.0, &"u_alto": 13.0, &"u_desde": l.size.x - ancho, &"u_hasta": l.size.x})
	_raya(n, ALTO, ancho + (70.0 if mia else 20.0), 1.0 if mia else 0.35)
	return n


## El titulo: letras grandes inclinadas con sombra negra, como las de la cuenta, y una linea blanca que se desvanece.
func _armar_titulo(dice: String) -> void:
	titulo = Node2D.new()
	add_child(titulo)
	var inclinado := Node2D.new()
	inclinado.skew = INCLINADO
	inclinado.position = Vector2(16.0, 0.0)
	titulo.add_child(inclinado)
	var l := _letras(inclinado, dice, Rect2(0.0, 0.0, 420.0, 66.0), 64, Color.WHITE)
	l.add_theme_color_override(&"font_shadow_color", TINTA)
	l.add_theme_constant_override(&"shadow_offset_x", 4)
	l.add_theme_constant_override(&"shadow_offset_y", 4)
	var raya := Line2D.new()
	var blanco := Gradient.new()
	blanco.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	raya.gradient = blanco
	raya.width = 3.0
	var largo: float = l.get_theme_font(&"font").get_string_size(dice, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
	raya.points = PackedVector2Array([Vector2(0.0, 74.0), Vector2(largo + 90.0, 74.0)])
	titulo.add_child(raya)


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = 1.0
	es = SilverMenus.es()
	fondo = ColorRect.new()
	fondo.color = Color(0.0, 0.0, 0.0, 0.0)
	fondo.size = Vector2(1280.0, 720.0)
	# No se come los toques ni los clics: los lee _unhandled_input.
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	panel = _vidrio(self, PANEL_MEDIDA, PANEL_INCLINA, {&"u_borde": 0.0, &"u_borde_alfa": 0.0,
		&"u_color": Color(0.03, 0.035, 0.045, 0.80), &"u_difumina": 3.0,
		# Pedido de Damon: rayos de luz desde la esquina de arriba a la derecha y un mar de luces debajo del titulo.
		&"u_mar": 0.40, &"u_foco": Vector2(1280.0, 0.0) - PANEL})
	# La orilla del panel es una linea de metal aparte, siempre delante: la franja de la opcion elegida no la tapa.
	var orilla := Line2D.new()
	orilla.points = PackedVector2Array([Vector2(PANEL_INCLINA, 0.0), Vector2(0.0, PANEL_MEDIDA.y)])
	orilla.width = 4.0
	orilla.antialiased = true
	orilla.z_index = 1
	_acero(orilla, {&"u_rumbo": Vector2(0.0, 1.0), &"u_hasta": PANEL_MEDIDA.y, &"u_ancho": 70.0, &"u_paso": 3.2})
	panel.add_child(orilla)
	_armar_titulo("Pausa" if es else "Paused")
	tactil = Global.is_mobile or SilverMenus.args().has("--movil")
	ayuda = SilverMenus.texto(self, "Arriba/Abajo: elegir   Enter: aceptar   Esc: seguir" if es else "Up/Down: choose   Enter: accept   Esc: resume",
		Vector2.ZERO, 15, CLARO)
	ayuda.add_theme_color_override(&"font_outline_color", TINTA)
	ayuda.add_theme_constant_override(&"outline_size", 8)
	ayuda.visible = not tactil
	if tactil:
		paso = 76.0

	# Datos de la cancion, dentro del panel.
	var juego := Game.instance
	if juego and juego.metadata and juego.metadata.difficulties.size() < 2:
		principal = PRINCIPAL.filter(func(o: String) -> bool: return o != "difficulty")
		opciones = principal
	if juego:
		var dif := String(Game.load_settings[&"song_difficulty"])
		var nombre_dif: String = TEXTOS[dif][int(es)] if TEXTOS.has(dif) else dif.capitalize()
		datos.push_back(_renglon(self, String(juego.metadata.display_name) if juego.metadata else "", 38.0, 200.0, 36.0, 28, CLARO))
		datos.push_back(_renglon(self, ("Dificultad: " if es else "Difficulty: ") + nombre_dif, 74.0, 200.0, 24.0, 16, CLARO))
		# Contorno negro: el nombre de la cancion y la dificultad resaltan sobre los rayos de luz.
		for n: Node2D in datos:
			n.get_child(0).add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
			n.get_child(0).add_theme_constant_override(&"outline_size", 9 if n == datos[0] else 6)
		if juego.hud is CanvasItem:
			alfa_hud = juego.hud.modulate.a
		musica = AudioStreamPlayer.new()
		if juego.hud and juego.hud.get(&"hud_skin") and juego.hud.hud_skin.pause_music:
			musica.stream = juego.hud.hud_skin.pause_music
			musica.volume_linear = 0.0
			add_child(musica)
			musica.play()
			create_tween().tween_property(musica, ^"volume_linear", 0.9, 0.55).set_delay(0.3)
	_reposo(&"reposar", [true])
	_armar_filas()


## Avisa a los guiones de la cancion: el escenario y los personajes siguen en reposo mientras dura la pausa.
func _reposo(que: StringName, con: Array) -> void:
	if is_instance_valid(Game.instance):
		for guion: Node in Game.instance.find_children("*", "FunkinScript", true, false):
			if guion.has_method(que):
				guion.callv(que, con)


func _armar_filas() -> void:
	elegida = 0
	entrada = minf(entrada, 0.35)
	_pintar()


func _pintar() -> void:
	for n: Node2D in filas:
		n.queue_free()
	filas.clear()
	for i: int in opciones.size():
		filas.push_back(_opcion(TEXTOS[opciones[i]][int(es)], i == elegida, _altura(i, opciones.size())))
	cambio = 0.0
	_colocar_filas()


func _unhandled_input(event: InputEvent) -> void:
	if not activo or cuenta >= 0.0 or abierto < 0.2 or event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed(&"menu_down") or event.is_action_pressed(&"menu_up"):
		elegida = wrapi(elegida + (1 if event.is_action_pressed(&"menu_down") else -1), 0, opciones.size())
		MenuSounds.scroll.play()
		_pintar()
	# Enter es a la vez «aceptar» y «pausa»: se mira primero aceptar; si no, cualquier opcion reanudaba.
	elif event.is_action_pressed(&"menu_accept"):
		get_viewport().set_input_as_handled()
		_aceptar(opciones[elegida])
	elif event.is_action_pressed(&"game_pause") or event.is_action_pressed(&"menu_cancel"):
		get_viewport().set_input_as_handled()
		if opciones == DIFICULTAD:
			opciones = principal
			_armar_filas()
		else:
			cuenta = 0.0
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		for i: int in filas.size():
			# La zona que se toca es todo el renglon, de la orilla del panel al borde de la pantalla.
			var zona := Rect2(filas[i].position + Vector2(_orilla(filas[i].position.y + ALTO), (ALTO - paso) / 2.0), Vector2(700.0, paso))
			if zona.has_point(event.position - offset):
				elegida = i
				_pintar()
				_aceptar(opciones[i])
				return


func _aceptar(opcion: String) -> void:
	match opcion:
		"resume":
			# Continuar con cuenta: el menu se va, la escena vuelve y la cancion sigue despues del «go!».
			cuenta = 0.0
		"restart":
			_cerrar()
			SceneManager.reload_current_scene()
		"difficulty":
			opciones = DIFICULTAD
			_armar_filas()
		"back":
			opciones = principal
			_armar_filas()
		"easy", "normal", "hard":
			Game.load_settings[&"song_difficulty"] = StringName(opcion)
			_cerrar()
			SceneManager.reload_current_scene()
		"exit":
			_cerrar()
			Game.instance.finish_song(true)


## Lo que no cuelga del HUD tambien se va: las flechas de Silver cuando estan detras de su cabeza,
## el letrero del titulo y la letra, y las franjas de cine.
func _fundir_extras(cuanto: float) -> void:
	var juego := Game.instance
	if not is_instance_valid(juego):
		return
	for guion: Node in juego.find_children("*", "FunkinScript", true, false):
		if "capa_titulo" in guion and guion.capa_titulo:
			for hijo: Node in guion.capa_titulo.get_children():
				if hijo is CanvasItem:
					hijo.modulate.a = cuanto
		if "barra_arriba" in guion and guion.barra_arriba:
			guion.barra_arriba.modulate.a = cuanto
			guion.barra_abajo.modulate.a = cuanto
		if "en_cabeza" in guion and guion.en_cabeza and guion.hud and guion.hud.opponent_renderer:
			guion.hud.opponent_renderer.modulate.a = cuanto


func _cerrar() -> void:
	if not activo:
		return
	_fundir_extras(1.0)
	_reposo(&"reposar", [false])
	activo = false
	hide()
	var juego := Game.instance
	if is_instance_valid(juego):
		if juego.hud is CanvasItem:
			juego.hud.modulate.a = alfa_hud
		if is_instance_valid(Conductor.instance):
			Engine.time_scale = Conductor.instance.rate
		juego.process_mode = Node.PROCESS_MODE_INHERIT
		Conductor.active = true
		juego.unpaused.emit()
	queue_free()


func _exit_tree() -> void:
	if activo:
		_cerrar()


func _process(delta: float) -> void:
	if not activo:
		return
	var juego := Game.instance
	if cuenta >= 0.0:
		if cuenta == 0.0:
			_reposo(&"soltar_reposo", [])
		cuenta += delta
		entrada = maxf(0.0, entrada - delta * 4.0)
		if is_instance_valid(juego) and juego.hud is CanvasItem:
			juego.hud.modulate.a = alfa_hud * minf(1.0, cuenta / 0.6)
		if musica:
			musica.volume_linear = minf(musica.volume_linear, 0.9 * maxf(0.0, 1.0 - cuenta / 0.8))
		# Los mismos cuatro tiempos del inicio: solo voz, 2, 1 y go!
		var n := int(cuenta / Conductor.beat_delta)
		if n > 3:
			_cerrar()
			return
		if n != mostrado:
			mostrado = n
			if conteo == null and is_instance_valid(juego) and juego.hud and juego.hud.get(&"hud_skin"):
				conteo = CountdownContainer.new()
				conteo.hud_skin = juego.hud.hud_skin
				conteo.scale = conteo.hud_skin.countdown_scale
				conteo.position = Vector2(640.0, 360.0)
				add_child(conteo)
			if conteo:
				conteo.display_countdown_sprite(n)
				conteo.play_countdown_sound(n)
	else:
		abierto += delta
		entrada = minf(1.0, entrada + delta * 3.5)
		if is_instance_valid(juego) and juego.hud is CanvasItem:
			juego.hud.modulate.a = alfa_hud * maxf(0.0, 1.0 - abierto / 0.3)
	cambio = minf(1.0, cambio + delta * 6.0)
	# Pedido del usuario: al pausar se dejan ver los personajes; el velo es ligero.
	fondo.color.a = 0.28 * entrada
	_fundir_extras(clampf(1.0 - abierto / 0.3, 0.0, 1.0) if cuenta < 0.0 else minf(1.0, cuenta / 0.6))
	var falta := (1.0 - entrada) * (1.0 - entrada) * (1.0 - entrada)
	# Pantalla ancha (telefono): el panel va pegado a la orilla derecha y el titulo a la izquierda.
	var lados := SilverMenus.lados()
	panel.position = PANEL + Vector2(lados + falta * 460.0, 0.0)
	# El titulo y la ayuda entran deslizandose desde la izquierda.
	titulo.position = Vector2(44.0 - lados - falta * 160.0, 34.0)
	ayuda.position = Vector2(40.0 - lados - falta * 220.0, 650.0)
	titulo.modulate.a = entrada
	ayuda.modulate.a = entrada
	for l: Node2D in datos:
		l.modulate.a = entrada
		l.position.x = MARGEN + lados + falta * 460.0
	_colocar_filas()


func _altura(i: int, cuantas: int) -> float:
	return FONDO_FILAS - ALTO - paso * (cuantas - 1 - i)


## Las opciones entran en cascada y la elegida llega deslizandose.
func _colocar_filas() -> void:
	for i: int in filas.size():
		var k := clampf(entrada * 1.6 - i * 0.12, 0.0, 1.0)
		var f := 1.0 - k
		var y := _altura(i, filas.size())
		var x := SilverMenus.lados() + f * f * f * 440.0
		if i == elegida:
			x += 18.0 * (1.0 - cambio) * (1.0 - cambio)
		filas[i].position = Vector2(x, y)
		filas[i].modulate.a = k


# Para Ale: si pudiera pausar el tiempo, sería en uno de tus abrazos. Isra.
