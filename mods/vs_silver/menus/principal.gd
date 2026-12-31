extends Node2D
## Menu principal de VS Silver (port de armarInicio de menu-silver.hxc): fondo negro, el dibujo de Silver contra
## Boyfriend en lineas celestes que laten con la musica, la firma de tiza y cuatro letreros de comic escalonados.

const LUGARES: Array[Vector2] = [Vector2(70, 205), Vector2(112, 300), Vector2(62, 395), Vector2(104, 490)]
const BOTONES: Array[String] = ["story", "freeplay", "options", "credits"]
const APAGADO := Color("99bdca")

static var elegido: int = 0
## Lo pone titulo.gd al salir del Welcome (llega ya en negro): con ello la entrada es la toma que pasa de 3D a 2D.
static var desde_welcome: Texture2D

var t: float = 0.0
var pulso: float = 0.0
var prisma: float = 0.0
var ocupado: bool = false
var dibujo: Sprite2D
var lineas: ShaderMaterial
var sello: ShaderMaterial
var marca: ShaderMaterial
var prisma_panel: ShaderMaterial
var flechita: Sprite2D
var flecha_en: Vector2
## Inclinacion de los letreros (medida en sus dibujos): la flecha la copia.
const INCLINA := 0.105
var letreros: Array[Sprite2D] = []
## Entrada en 3D (pedido del usuario): cada letrero cae dando vueltas desde cerca de la camara, se acomoda en su
## lugar y vuelve a quedar plano. Cuanto tarda cada uno, cada cuanto sale el siguiente y si ya aterrizo.
const CAIDA := 0.78
const CAIDA_PASO := 0.12
var aterrizo: Array[bool] = [false, false, false, false]
var entro: bool = false
## Toma de 3D a 2D: la imagen del Welcome que se va al fondo, cuanto dura y donde quedan al final el dibujo y el logo.
const TOMA := 1.0
## De donde sale el logo (centro y ancho): del fondo de la pantalla, grande, hacia su esquina.
const LOGO_WELCOME := Vector3(640.0, 330.0, 620.0)
var foto: Sprite2D
var dibujo_en: Transform2D
var logo_en: Transform2D
var candado: Sprite2D
var candado_x: float = 0.0
## LUGARES corridos a la orilla izquierda de la pantalla real (en pantalla ancha sobra espacio a los lados).
var lugares: Array[Vector2] = []
var aviso: Label
var confirmar: CanvasLayer
var espanol: bool = true
## Entrada escondida al Estudio (pedido del usuario): cinco toques seguidos al logo de arriba a la izquierda.
const TOQUES_ESTUDIO := 5
var logo: Sprite2D
var toques_logo: int = 0
var ultimo_toque_logo: float = -9.0


func _ready() -> void:
	for l: Vector2 in LUGARES:
		lugares.push_back(l - Vector2(SilverMenus.lados(), 0.0))
	SilverMenus.musica_menu()
	Conductor.target_audio = MenuSounds.music
	Conductor.tempo = 102.0
	if not Conductor.beat_hit.is_connected(_al_pulso):
		Conductor.beat_hit.connect(_al_pulso)
	espanol = SilverMenus.es()

	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.size = Vector2(1280.0, 720.0)
	# No se come los toques ni los clics: los lee _unhandled_input.
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	SilverMenus.alargar(fondo)
	dibujo = SilverMenus.pieza(self, "dibujo-lineas", Vector2(0.0, -8.0))
	dibujo.scale = Vector2(1304.0, 735.0) / dibujo.texture.get_size()
	SilverMenus.cubrir(dibujo)
	lineas = SilverMenus.material("lineas_inicio", dibujo.texture)
	dibujo.material = lineas
	var firma := SilverMenus.pieza(self, "firma", Vector2.ZERO)
	firma.centered = true
	firma.scale = Vector2.ONE * 240.0 / firma.texture.get_width()
	firma.position = Vector2(69.0 - SilverMenus.lados(), 10.0) + firma.texture.get_size() * firma.scale / 2.0
	firma.rotation_degrees = -4.0
	sello = SilverMenus.material("celeste", firma.texture)
	sello.set_shader_parameter(&"uFirma", 1.0)
	firma.material = sello
	logo = firma
	logo_en = firma.transform
	dibujo_en = dibujo.transform
	if desde_welcome:
		foto = Sprite2D.new()
		foto.texture = desde_welcome
		desde_welcome = null
		foto.position = Vector2(640.0, 360.0)
		foto.scale = Vector2(1280.0 + 2.0 * SilverMenus.lados(), 720.0) / foto.texture.get_size()
		add_child(foto)
		move_child(foto, dibujo.get_index())
		dibujo.modulate.a = 0.0
	# Prueba: --probar-logo da los cinco toques al logo, como lo haria una persona.
	if SilverMenus.args().has("--probar-logo"):
		get_tree().create_timer(1.2).timeout.connect(func() -> void:
			for k: int in TOQUES_ESTUDIO:
				var toque := InputEventMouseButton.new()
				toque.button_index = MOUSE_BUTTON_LEFT
				toque.pressed = true
				toque.position = logo.position
				_unhandled_input(toque))

	# Marca de agua (pedido de Damon): Silver en arcoiris, abajo, tamano mediano. Es la silueta de la pantalla
	# de carga con su mismo sombreador, a media opacidad para que no pelee con el dibujo.
	var silueta := Sprite2D.new()
	silueta.texture = load("res://mods/vs_silver/menus/carga/carga_silueta.png")
	silueta.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	silueta.centered = false
	silueta.scale = Vector2(0.62, 0.62)
	silueta.position = Vector2(1280.0 + SilverMenus.lados() - silueta.texture.get_width() * 0.62 - 26.0, 720.0 - silueta.texture.get_height() * 0.62 - 14.0)
	marca = ShaderMaterial.new()
	marca.shader = load("res://mods/vs_silver/menus/carga/silueta.gdshader")
	marca.set_shader_parameter(&"bitmap", silueta.texture)
	marca.set_shader_parameter(&"uEje", 0.0)
	marca.set_shader_parameter(&"openfl_Alphav", 0.0)
	silueta.material = marca
	add_child(silueta)
	create_tween().tween_method(func(v: float) -> void: marca.set_shader_parameter(&"openfl_Alphav", v), 0.0, 0.5, 0.6).set_delay(0.4)

	flechita = SilverMenus.pieza(self, "flechita", Vector2.ZERO)
	flechita.centered = true
	flechita.scale = Vector2.ONE * 0.26
	# Va inclinada igual que los letreros (bajan 6 grados hacia la derecha) y sobre su misma linea.
	flechita.rotation = INCLINA
	flechita.modulate.a = 0.0
	flecha_en = _lugar_flecha(elegido)
	flechita.position = flecha_en
	prisma_panel = SilverMenus.material("panel", flechita.texture)
	for i: int in BOTONES.size():
		var s := SilverMenus.pieza(self, _nombre(i, i == elegido), Vector2(-560.0, lugares[i].y))
		var m := SilverMenus.material("panel", s.texture)
		s.material = m
		s.modulate.a = 0.0
		letreros.push_back(s)
	flechita.material = prisma_panel
	if not SilverMenus.libre():
		candado = SilverMenus.pieza(self, "candado-comic", Vector2.ZERO)
		candado.modulate.a = 0.0
		create_tween().tween_property(candado, ^"modulate:a", 1.0, 0.3).set_delay(1.3)
	_alinear_candado()
	aviso = SilverMenus.texto(self, "", Vector2(48.0 - SilverMenus.lados(), 648.0), 18, Color("acfff1"))
	confirmar = load("res://mods/vs_silver/menus/confirmar.gd").new()
	add_child(confirmar)


func _exit_tree() -> void:
	if Conductor.beat_hit.is_connected(_al_pulso):
		Conductor.beat_hit.disconnect(_al_pulso)


func _al_pulso(_compas: int) -> void:
	pulso = 1.0


## Nombre del dibujo del letrero: el elegido es mas grande y brilla en celeste.
func _nombre(k: int, elegida: bool) -> String:
	return "letrero-comic-" + BOTONES[k] + ("-sel" if elegida else "") + ("-es" if espanol else "")


func _alinear_candado() -> void:
	candado_x = lugares[1].x + letreros[1].texture.get_width() - 14.0
	if candado:
		candado.position = Vector2(candado_x, lugares[1].y + letreros[1].texture.get_height() / 2.0 - candado.texture.get_height() / 2.0 + 6.0)


func _elegir(i: int, sonido: bool) -> void:
	elegido = posmod(i, BOTONES.size())
	for k: int in letreros.size():
		letreros[k].texture = SilverMenus.img(_nombre(k, k == elegido))
		letreros[k].material.set_shader_parameter(&"bitmap", letreros[k].texture)
	_alinear_candado()
	if sonido:
		MenuSounds.scroll.play()


func _unhandled_input(event: InputEvent) -> void:
	# Mientras los letreros caen todavia no se puede elegir.
	if not entro:
		return
	if ocupado or t < 0.5:
		return
	if event.is_action_pressed(&"menu_up"):
		_elegir(elegido - 1, true)
	elif event.is_action_pressed(&"menu_down"):
		_elegir(elegido + 1, true)
	elif event.is_action_pressed(&"menu_cancel"):
		ocupado = true
		MenuSounds.cancel.play()
		SceneManager.transition_to_file(SilverMenus.TITULO)
	elif event.is_action_pressed(&"menu_accept"):
		_aceptar()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_elegir(elegido + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), true)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Tocar (o hacer clic en) un letrero entra a esa opcion. La posicion sale del evento: en el telefono no hay cursor.
		var punto: Vector2 = make_input_local(event).position
		# El logo: cinco toques seguidos (menos de 1.2 s entre uno y otro) abren el Estudio.
		var medio_logo: Vector2 = logo.texture.get_size() * 240.0 / logo.texture.get_width() / 2.0 if logo else Vector2.ZERO
		if logo and Rect2(logo.position - medio_logo, medio_logo * 2.0).has_point(punto):
			toques_logo = toques_logo + 1 if t - ultimo_toque_logo < 1.2 else 1
			ultimo_toque_logo = t
			logo.scale = Vector2.ONE * 240.0 / logo.texture.get_width() * 1.08
			create_tween().tween_property(logo, ^"scale", Vector2.ONE * 240.0 / logo.texture.get_width(), 0.18)
			if toques_logo >= TOQUES_ESTUDIO:
				ocupado = true
				MenuSounds.confirm.play()
				SceneManager.transition_to_file(SilverMenus.ESTUDIO)
			return
		for k: int in letreros.size():
			if SilverMenus.dentro(letreros[k], punto):
				_elegir(k, false)
				_aceptar()
				return


func _aceptar() -> void:
	if BOTONES[elegido] == "freeplay" and candado:
		# Con candado no entra: solo avisa.
		MenuSounds.cancel.play()
		aviso.text = "TERMINA LA HISTORIA PARA ABRIR EL JUEGO LIBRE" if espanol else "FINISH STORY MODE TO UNLOCK FREE PLAY"
		aviso.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_interval(2.0)
		tw.tween_property(aviso, ^"modulate:a", 0.0, 0.6)
		candado.position.x = candado_x + 12.0
		create_tween().tween_property(candado, ^"position:x", candado_x, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		return
	ocupado = true
	MenuSounds.confirm.play()
	confirmar.arrancar((lugares[elegido] + Vector2(120.0 + SilverMenus.lados(), 50.0)) / get_viewport().get_visible_rect().size, false)
	var destino: String = [SilverMenus.HISTORIA, SilverMenus.LIBRE, SilverMenus.OPCIONES, SilverMenus.CREDITOS][elegido]
	if BOTONES[elegido] == "options":
		get_tree().create_timer(1.0).timeout.connect(SilverMenus.abrir_opciones)
	else:
		get_tree().create_timer(1.0).timeout.connect(SceneManager.swap_to_file.bind(destino))


## La toma de 3D a 2D: la imagen del Welcome se inclina y se va al fondo; el dibujo del menu llega desde atras
## como una lamina inclinada que se endereza hasta quedar de frente; y el logo vuela, dando una vuelta, desde
## donde estaba en el Welcome hasta su esquina. Al terminar todo queda exactamente como el menu en 2D.
func _aplanar() -> void:
	var p := clampf(t / TOMA, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - p, 3.0)
	if p >= 1.0:
		foto.queue_free()
		foto = null
		dibujo.modulate.a = 1.0
		logo.transform = logo_en
		return
	# El Welcome se aleja: se achica, se acuesta hacia atras y se apaga.
	var base := Vector2(1280.0 + 2.0 * SilverMenus.lados(), 720.0) / foto.texture.get_size()
	foto.scale = base * Vector2(lerpf(1.0, 0.46, e), lerpf(1.0, 0.46, e) * cos(1.25 * e))
	foto.position = Vector2(640.0, 360.0 - 190.0 * e)
	foto.skew = -0.22 * e
	foto.modulate.a = 1.0 - smoothstep(0.20, 0.85, p)
	# El dibujo llega acostado y mas grande, y se endereza.
	var falta := 1.0 - e
	var medio := dibujo.texture.get_size() * 0.5
	var forma := Transform2D(0.0, dibujo_en.get_scale() * Vector2(1.0 + 0.55 * falta, (1.0 + 0.55 * falta) * cos(1.2 * falta)), 0.30 * falta, Vector2.ZERO)
	var centro := dibujo_en * medio + Vector2(0.0, 230.0 * falta)
	dibujo.transform = Transform2D(forma.x, forma.y, centro - forma.basis_xform(medio))
	dibujo.modulate.a = smoothstep(0.10, 0.75, p)
	# El logo sale del lugar que tenia en el Welcome y da una vuelta completa en el camino.
	var de := Vector2(LOGO_WELCOME.x - SilverMenus.lados(), LOGO_WELCOME.y)
	var ancho := lerpf(LOGO_WELCOME.z, 240.0, e) / logo.texture.get_width()
	logo.position = de.lerp(logo_en.origin, e) + Vector2(0.0, -70.0 * sin(p * PI))
	logo.scale = Vector2(ancho * cos(TAU * e), ancho)
	logo.rotation = deg_to_rad(-4.0) * e
	logo.modulate.a = smoothstep(0.0, 0.25, p)


## Centro de la flecha para una opcion: a la izquierda del letrero, sobre la linea inclinada de sus letras.
func _lugar_flecha(k: int) -> Vector2:
	return lugares[k] + Vector2(-20.0, 44.0 - 20.0 * tan(INCLINA))


## Un letrero cayendo: gira sobre si mismo como una placa en el aire (se ve de canto y se voltea), viene grande
## por estar cerca de la camara y se va achicando hasta posarse. Al llegar queda exactamente como en 2D.
func _caer(k: int) -> void:
	var s := letreros[k]
	var p := clampf((t - (0.42 if foto else 0.10) - CAIDA_PASO * k) / CAIDA, 0.0, 1.0)
	if p >= 1.0:
		if not aterrizo[k]:
			aterrizo[k] = true
			s.transform = Transform2D(0.0, lugares[k])
			s.modulate.a = 1.0
			pulso = maxf(pulso, 0.55)
			MenuSounds.scroll.play()
			entro = k == letreros.size() - 1
		return
	var falta := 1.0 - p
	# Cae rapido y frena al llegar, con un rebote corto.
	var llega := 1.0 - falta * falta * falta
	var rebote := sin(p * PI) * 0.0 if p < 0.82 else -14.0 * sin((p - 0.82) / 0.18 * PI)
	var medio := s.texture.get_size() * 0.5
	var vuelta := falta * 5.4
	var lado := -1.0 if k % 2 == 0 else 1.0
	var escala := 1.0 + 1.9 * falta * falta
	var forma := Transform2D(lado * 0.55 * falta, Vector2(escala, escala * cos(vuelta)), 0.38 * sin(vuelta), Vector2.ZERO)
	var centro := lugares[k] + medio + Vector2(lado * 150.0 * falta, -560.0 * (1.0 - llega) + rebote)
	s.transform = Transform2D(forma.x, forma.y, centro - forma.basis_xform(medio))
	s.modulate.a = minf(1.0, p * 5.0)


func _process(delta: float) -> void:
	t += delta
	if not entro:
		for k: int in letreros.size():
			_caer(k)
	if foto:
		_aplanar()
	pulso = maxf(0.0, pulso - delta * 2.6)
	sello.set_shader_parameter(&"uTiempo", t)
	marca.set_shader_parameter(&"uTiempo", t)
	sello.set_shader_parameter(&"uGolpe", pulso)
	sello.set_shader_parameter(&"uPrisma", prisma)
	# Al elegir un boton el dibujo se abre en prisma y brilla mas fuerte (sutil: hasta 0.4).
	prisma += ((0.4 if ocupado else 0.0) - prisma) * minf(1.0, delta * (6.0 if ocupado else 3.0))
	lineas.set_shader_parameter(&"uTiempo", t)
	lineas.set_shader_parameter(&"uGolpe", pulso + prisma)
	lineas.set_shader_parameter(&"uPrisma", 0.0 if prisma < 0.01 else prisma)
	if foto == null:
		dibujo.position.y = -8.0 + 3.0 * sin(t * 1.1)
	for s: Sprite2D in letreros + [flechita]:
		s.material.set_shader_parameter(&"uPrisma", 0.0 if prisma < 0.01 else prisma)
		s.material.set_shader_parameter(&"uTiempo", t)
	if t > 0.8:
		# Al elegir, todo tiembla un poco.
		var tiembla := Vector2.ZERO if prisma < 0.01 else Vector2((randf() - 0.5) * 12.0, (randf() - 0.5) * 8.0) * prisma
		# La flecha vuela a la opcion elegida, empuja con la musica y se estira al moverse.
		flecha_en = flecha_en.lerp(_lugar_flecha(elegido), minf(1.0, delta * 16.0))
		var salto := absf(_lugar_flecha(elegido).y - flecha_en.y) / 95.0
		flechita.scale = Vector2(1.0 + 0.10 * pulso, 1.0 - 0.06 * pulso + 0.25 * minf(1.0, salto)) * 0.26
		# Empuja a lo largo de la inclinacion, y solo aparece cuando su letrero ya cayo.
		flechita.position = flecha_en + tiembla + Vector2.RIGHT.rotated(INCLINA) * (4.0 * sin(t * 3.8) + 7.0 * pulso)
		flechita.modulate.a = move_toward(flechita.modulate.a, 1.0 if aterrizo[elegido] else 0.0, delta * 6.0)
		for k: int in letreros.size():
			if aterrizo[k]:
				letreros[k].position.x = lugares[k].x + tiembla.x
	var encima := false
	for s: Sprite2D in letreros:
		if SilverMenus.dentro(s, get_global_mouse_position()):
			encima = true
	SilverCursor.sobre_boton = encima and not ocupado
	# Al confirmar, el letrero elegido parpadea.
	letreros[elegido].visible = not ocupado or int(t * 14.0) % 2 == 0
	if candado:
		candado.modulate = Color(Color.WHITE if elegido == 1 else APAGADO, candado.modulate.a)


# Para Ale: de todas las opciones del mundo, siempre te elijo a ti. Isra.
