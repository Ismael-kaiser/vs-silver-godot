extends Node2D
## Presentacion con los creadores (pedido del usuario): un solo viaje en 3D, de noche, sobre agua quieta.
## La camara vuela de un creador a otro; cada uno se enciende con el ritmo (aro de luz, nombre y papel de pie
## sobre el agua, con su reflejo) y las auroras del Welcome se van prendiendo en el cielo. Despues sale el logo
## de Godot en su niebla y al final Silver, a contraluz, abre los ojos. No adelanta nada del mod.
## Trae su propia musica de orquesta (menus/musica/presentacion.mp3), hecha con instrumentos reales grabados
## y libres (CC0); termina en el tono y tempo del Welcome.
## La abre titulo.gd; al terminar avisa con «termino». Enter, clic o toque la saltan.

signal termino

const TOTAL := 64.0
## Un pulso de presentacion.mp3 (136 por minuto, el mismo de menu.ogg).
const PULSO := 60.0 / 136.0
## El mp3 empieza con este silencio propio del formato, en segundos.
const ARRANQUE_MP3 := 0.025
const CENTRO := Vector2(640.0, 360.0)
const P := "res://mods/vs_silver/characters/"
const RETRATOS := "res://mods/vs_silver/menus/creditos/"
## Pesan: el aviso de audifonos los va cargando mientras tanto.
const PESADOS: Array[String] = [P + "silver/sprites.res", P + "silver/ojos.res"]
const NEGRO := Color(0.004, 0.006, 0.014)
const CELESTE := Color(0.16, 0.68, 1.0)

## Golpes de la musica, medidos en presentacion.mp3: pulso y fuerza. Cada 4 pulsos cae uno fuerte y a medio
## compas otro mas chico. Sacuden la imagen, dan un destello y avivan las auroras.
const GOLPES: Array[Vector2] = [Vector2(0.0, 0.9), Vector2(4.0, 0.8), Vector2(8.0, 0.8), Vector2(12.0, 1.0), Vector2(14.0, 0.6),
	Vector2(16.0, 0.85), Vector2(18.0, 0.5), Vector2(20.0, 0.85), Vector2(22.0, 0.6), Vector2(24.0, 0.85), Vector2(26.0, 0.5),
	Vector2(28.0, 1.0), Vector2(30.0, 0.75), Vector2(32.0, 0.9), Vector2(34.0, 0.65), Vector2(36.0, 0.9), Vector2(38.0, 0.75),
	Vector2(40.0, 0.85), Vector2(44.0, 0.9), Vector2(48.0, 0.4), Vector2(56.0, 0.9), Vector2(58.0, 0.5), Vector2(60.0, 0.6),
	Vector2(61.0, 0.5), Vector2(62.0, 0.6), Vector2(63.0, 0.7)]
## Pulso en que la camara LLEGA a cada parada: siempre en un golpe fuerte, y ahi mismo se enciende el creador.
## La ultima es mar abierto, antes del logo de Godot.
const LLEGADAS: Array[float] = [4.0, 8.0, 12.0, 16.0, 20.0, 24.0, 28.0, 32.0, 36.0, 40.0, 44.0]
## Pulsos que dura el vuelo de una parada a la siguiente.
const VUELO := 1.2
## Metros entre una parada y la siguiente.
const TRECHO := 18.0
## Retrato, nombre, papel en espanol y en ingles, parada, lado (0 = solo) y pulsos que espera para encenderse.
const NOMBRES: Array[Array] = [
	["0.png", "Damon Nightmares", "Director, charts y programación", "Director, charts and programming", 0, 0.0, 0.0],
	["2.png", "Chitogamess", "Codirector, música, charts y arte", "Co-director, music, charts and art", 1, 0.0, 0.0],
	["3.png", "Ian_Elix40", "Sprites de Silver e icono", "Silver sprites and icon", 2, 0.0, 0.0],
	["15.png", "Hanako", "Artista", "Artist", 3, 0.0, 0.0],
	["7.png", "Luisuke Destroyer", "Voz de Silver", "Voice of Silver", 4, 0.0, 0.0],
	["1.png", "Cientify [JS]", "Programador en Godot", "Godot programmer", 5, 0.0, 0.0],
	["4.png", "NagaiXD", "Eventos", "Events", 6, -2.7, 0.0],
	["5.png", "ContraSakar", "Ayuda con el código", "Code support", 6, 2.7, 0.5],
	["12.png", "Jeyzel Arts", "Skins de Boyfriend y Girlfriend", "Boyfriend and Girlfriend skins", 7, 0.0, 0.0],
	["6.png", "Efen", "Música", "Music", 8, -4.8, 0.0],
	["9.png", "Keoni", "Canción original de un remix", "Original song of a remix", 8, -1.6, 0.5],
	["10.png", "MarStarBro", "Canción original de un remix", "Original song of a remix", 8, 1.6, 1.0],
	["8.png", "Delta-Zerone", "Escala cromática", "Chromatic scale", 8, 4.8, 1.5],
	["13.png", "cherrythecool", "Creador del motor Funkin' Godot", "Creator of the Funkin' Godot engine", 9, 0.0, 0.0],
]
## Apariciones de Silver, como relampagos: pulso, cuanto dura, donde pisa, medida, volteado, donde esta la luz
## (0 a 1) y si es una toma larga (se queda prendida) o un relampago (se apaga solo). Nunca tapan un nombre:
## van a la orilla o entre dos creadores; con medida 0 es solo el relampago, sin figura.
const APARICIONES: Array[Array] = [
	[0.0, 3.3, Vector2(934.0, 486.0), 0.27, false, Vector2(0.73, 0.56), true],
	[14.0, 2.0, Vector2(1150.0, 600.0), 0.42, false, Vector2(0.90, 0.42), false],
	[22.0, 2.0, Vector2(108.0, 600.0), 0.42, true, Vector2(0.08, 0.42), false],
	[30.0, 2.0, Vector2(640.0, 432.0), 0.30, false, Vector2(0.50, 0.38), false],
	[34.0, 2.0, Vector2(1160.0, 600.0), 0.42, false, Vector2(0.91, 0.42), false],
	[38.0, 2.0, Vector2(640.0, 400.0), 0.0, false, Vector2(0.50, 0.30), false],
	[44.0, 3.7, Vector2(190.0, 1790.0), 2.90, false, Vector2(0.36, 0.30), true],
]
## Retratos que son fotos cuadradas: se recortan en circulo para que quepan en el aro.
const FOTOS: Array[String] = ["8.png", "9.png", "10.png", "13.png"]
## Donde espera Silver, lejos de todo lo demas.
const FINAL := Vector3(0.0, 0.0, -420.0)
## El logo de Godot: una toma en 3D pintada con Blender (herramientas/intro-3d/godot_niebla.py) donde su letrero
## de neon celeste sale de la niebla mientras una lampara parpadea; suena una lampara de verdad al prender.
const TOMA_GODOT := "res://mods/vs_silver/menus/video/godot_niebla.ogv"
## Alto de cada franja negra: deja la imagen en 2.39 a 1, como en el cine.
const FRANJA := 92.0

var pulso := 0.0
var es := true
var ligero := false
var acabo := false
var sonido: AudioStreamPlayer
var mundo: Node2D
## El lugar en 3D y lo que lo pinta en pantalla.
var vista: SubViewport
var pantalla: Sprite2D
var nitidez := 1.0
## Pixeles que sobran por lado en el lugar, para el temblor.
const MARGEN := 14.0
var lugar: Node3D
var camara: Camera3D
var boveda: MeshInstance3D
var suelo: MeshInstance3D
var motas: CPUParticles3D
var cielo: ShaderMaterial
var auroras: ShaderMaterial
var piso: ShaderMaterial
var gente: Array[Dictionary] = []
## Luces, nubes, humo y la silueta de Silver que aparecen encima del lugar con los golpes.
var luces: ShaderMaterial
var nubes: ShaderMaterial
var humo: ShaderMaterial
var aparecido: AnimatedSprite2D
## Donde se para la camara y a donde mira en cada parada.
var reposos: Array[Vector3] = []
var centros: Array[Vector3] = []
var silueta: AnimatedSprite3D
var ojos: AnimatedSprite3D
var ojos_espejo: AnimatedSprite3D
var mirada := Vector3.ZERO
var resplandor: StandardMaterial3D
var chispa: StandardMaterial3D
var video: VideoStreamPlayer
var video_puesto := false
var lampara: AudioStreamPlayer
var lampara_sono := false
var velo: ColorRect
var equipo: Label
var hecho: Label
var gracias: Label
var ayuda: Label
var cine: ShaderMaterial
var franjas: Array[ColorRect] = []


static func pedir() -> void:
	for ruta: String in PESADOS:
		ResourceLoader.load_threaded_request(ruta)


static func _traer(ruta: String) -> Resource:
	if ResourceLoader.load_threaded_get_status(ruta) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return ResourceLoader.load_threaded_get(ruta)
	return load(ruta)


func _ready() -> void:
	es = SilverMenus.es()
	ligero = SilverMenus.efectos_ligeros()
	mundo = Node2D.new()
	add_child(mundo)
	_armar_lugar()
	for n: Array in NOMBRES:
		gente.push_back(_persona(n))
	_armar_final()
	_armar_apariciones()
	video = VideoStreamPlayer.new()
	if ResourceLoader.exists(TOMA_GODOT):
		video.stream = load(TOMA_GODOT)
	video.expand = true
	video.size = Vector2(1280.0, 720.0)
	video.volume_db = -80.0
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	video.visible = false
	# En pantalla ancha se agranda parejo para llegar a las orillas.
	var cubre := (1280.0 + 2.0 * SilverMenus.lados()) / 1280.0
	video.scale = Vector2.ONE * cubre
	video.position = CENTRO * (1.0 - cubre)
	mundo.add_child(video)
	lampara = AudioStreamPlayer.new()
	lampara.stream = load("res://mods/vs_silver/menus/musica/lampara.wav")
	lampara.bus = MenuSounds.music.bus
	lampara.volume_db = -4.0
	add_child(lampara)
	_letras()
	sonido = AudioStreamPlayer.new()
	sonido.stream = load("res://mods/vs_silver/menus/musica/presentacion.mp3")
	sonido.bus = MenuSounds.music.bus
	add_child(sonido)
	sonido.play()
	_pintar()


## El lugar: noche, estrellas, las auroras del Welcome (apagadas al principio) y agua que refleja.
func _armar_lugar() -> void:
	var lados := SilverMenus.lados()
	var ancho := 1280.0 + 2.0 * lados
	vista = SubViewport.new()
	vista.own_world_3d = true
	# Se pinta a los pixeles reales de la ventana (hasta el doble de 720) para que no salga borroso, con un margen
	# para que el temblor no ensene la orilla.
	nitidez = 0.5 if ligero else clampf(DisplayServer.window_get_size().y / 720.0, 1.0, 2.0)
	vista.size = Vector2i(roundi((ancho + 2.0 * MARGEN) * nitidez), roundi((720.0 + 2.0 * MARGEN) * nitidez))
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vista)
	var hoja_auroras := SubViewport.new()
	hoja_auroras.disable_3d = true
	hoja_auroras.size = Vector2i(256, 128) if ligero else Vector2i(512, 256)
	hoja_auroras.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(hoja_auroras)
	var hoja := ColorRect.new()
	hoja.size = hoja_auroras.size
	auroras = ShaderMaterial.new()
	auroras.shader = load(SilverMenus.S + "auroras.gdshader")
	auroras.set_shader_parameter(&"u_pasos", 26 if ligero else 48)
	hoja.material = auroras
	hoja_auroras.add_child(hoja)
	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.background_mode = Environment.BG_COLOR
	ambiente.environment.background_color = Color.BLACK
	if not ligero:
		ambiente.environment.glow_enabled = true
		ambiente.environment.glow_intensity = 0.6
		ambiente.environment.glow_bloom = 0.04
		ambiente.environment.glow_hdr_threshold = 0.85
	vista.add_child(ambiente)
	lugar = Node3D.new()
	vista.add_child(lugar)
	camara = Camera3D.new()
	camara.fov = 45.0
	camara.far = 400.0
	lugar.add_child(camara)
	boveda = MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 150.0
	esfera.height = 300.0
	boveda.mesh = esfera
	cielo = ShaderMaterial.new()
	cielo.shader = load(SilverMenus.S + "cielo_welcome.gdshader")
	cielo.render_priority = -10
	cielo.set_shader_parameter(&"u_auroras", hoja_auroras.get_texture())
	boveda.material_override = cielo
	lugar.add_child(boveda)
	suelo = MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(500.0, 500.0)
	suelo.mesh = plano
	piso = ShaderMaterial.new()
	piso.shader = load(SilverMenus.S + "piso_intro.gdshader")
	suelo.material_override = piso
	lugar.add_child(suelo)
	# Polvo de luz flotando alrededor de la camara.
	motas = CPUParticles3D.new()
	motas.amount = 24 if ligero else 70
	motas.lifetime = 7.0
	motas.preprocess = 7.0
	var punto := QuadMesh.new()
	punto.size = Vector2(0.05, 0.05)
	var m_punto := StandardMaterial3D.new()
	m_punto.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_punto.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_punto.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m_punto.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m_punto.vertex_color_use_as_albedo = true
	m_punto.albedo_texture = load("res://mods/vs_silver/fondos/particula.png")
	m_punto.render_priority = 3
	punto.material = m_punto
	motas.mesh = punto
	motas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motas.emission_box_extents = Vector3(7.0, 2.0, 9.0)
	motas.direction = Vector3(0.0, 1.0, 0.0)
	motas.gravity = Vector3.ZERO
	motas.initial_velocity_min = 0.04
	motas.initial_velocity_max = 0.20
	motas.scale_amount_min = 0.5
	motas.scale_amount_max = 1.6
	var desvanece := Gradient.new()
	desvanece.colors = PackedColorArray([Color(0.5, 0.85, 1.0, 0.0), Color(0.55, 0.9, 1.0, 0.7), Color(0.7, 0.7, 1.0, 0.0)])
	desvanece.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	motas.color_ramp = desvanece
	lugar.add_child(motas)
	pantalla = Sprite2D.new()
	pantalla.texture = vista.get_texture()
	pantalla.centered = false
	pantalla.scale = Vector2.ONE / nitidez
	pantalla.position = Vector2(-lados - MARGEN, -MARGEN)
	mundo.add_child(pantalla)
	# Paradas de la camara: frente a cada creador, un poco de lado; si van varios juntos, al centro y mas lejos.
	for i: int in LLEGADAS.size():
		var z := -TRECHO * i
		var cuantos := _cuantos(i)
		if i == LLEGADAS.size() - 1:
			# Mar abierto: la camara sigue de largo mirando al cielo.
			reposos.push_back(Vector3(0.0, 1.9, z - 10.0))
			centros.push_back(Vector3(0.0, 5.5, z - 60.0))
		elif cuantos >= 4:
			reposos.push_back(Vector3(0.0, 1.15, z + 10.6))
			centros.push_back(Vector3(0.0, 1.0, z))
		elif cuantos >= 2:
			reposos.push_back(Vector3(0.0, 1.35, z + 8.2))
			centros.push_back(Vector3(0.0, 1.30, z))
		else:
			reposos.push_back(Vector3(1.25 if i % 2 == 0 else -1.25, 1.35, z + 6.8))
			centros.push_back(Vector3(0.0, 1.62, z))


## Cuantos creadores hay en una parada.
static func _cuantos(parada: int) -> int:
	var n := 0
	for fila: Array in NOMBRES:
		if fila[4] == parada:
			n += 1
	return n


## Luces que se suman encima del lugar (rayos, horizonte), nubes, humo y la silueta de Silver en negro.
func _armar_apariciones() -> void:
	var fondo := ColorRect.new()
	fondo.position = Vector2(-30.0, -30.0)
	fondo.size = Vector2(1340.0, 780.0)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SilverMenus.alargar(fondo)
	luces = ShaderMaterial.new()
	luces.shader = load(SilverMenus.S + "luces_suma.gdshader")
	luces.set_shader_parameter(&"u_medida", fondo.size)
	luces.set_shader_parameter(&"u_niebla", 0.0)
	fondo.material = luces
	mundo.add_child(fondo)
	nubes = _placa("intro_nubes", fondo)
	humo = _placa("intro_humo", fondo)
	aparecido = AnimatedSprite2D.new()
	aparecido.sprite_frames = _traer(P + "silver/sprites.res")
	aparecido.centered = false
	aparecido.play(&"idle")
	aparecido.modulate = Color(NEGRO, 0.0)
	mundo.add_child(aparecido)


## Una placa de ambiente del tamano del fondo, que se suma a la luz. Si falta su imagen, no se pone.
func _placa(nombre: String, fondo: ColorRect) -> ShaderMaterial:
	var c := ColorRect.new()
	c.position = fondo.position
	c.size = fondo.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load(SilverMenus.S + "placa_cine.gdshader")
	var ruta := SilverMenus.IMG + nombre + ".png"
	c.visible = ResourceLoader.exists(ruta)
	if c.visible:
		m.set_shader_parameter(&"u_hoja", load(ruta))
	c.material = m
	mundo.add_child(c)
	return m


func _letrero(padre: Node3D, dice: String, medida: int, pixel: float, tope: float, color: Color, fuente: Font, prioridad: int) -> Label3D:
	var l := Label3D.new()
	l.text = dice
	l.font = fuente
	l.font_size = medida
	# Si el texto es muy largo se achica para que quepa en la toma.
	var largo := fuente.get_string_size(dice, HORIZONTAL_ALIGNMENT_LEFT, -1, medida).x * pixel
	l.pixel_size = pixel * minf(1.0, tope / maxf(largo, 0.01))
	l.outline_size = roundi(medida * 0.2)
	l.outline_modulate = Color.BLACK
	l.modulate = color
	l.shaded = false
	l.double_sided = true
	l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.render_priority = prioridad
	l.outline_render_priority = prioridad - 1
	padre.add_child(l)
	return l


## Un creador: retrato en su aro de luz, el papel en letras chicas y espaciadas, una linea y el nombre en grande,
## de pie sobre el agua. Debajo va una copia al reves: es su reflejo.
func _persona(n: Array) -> Dictionary:
	var parada: int = n[4]
	var cuantos := _cuantos(parada)
	var raiz := Node3D.new()
	raiz.position = Vector3(n[5], 0.0, -TRECHO * parada)
	raiz.scale = Vector3.ONE * (0.52 if cuantos >= 4 else (0.72 if cuantos >= 2 else 1.0))
	raiz.visible = false
	lugar.add_child(raiz)
	var espejo := Node3D.new()
	espejo.scale = Vector3(1.0, -1.0, 1.0)
	raiz.add_child(espejo)
	var tope := 5.6 if cuantos >= 2 else 6.6
	var abierta := FontVariation.new()
	abierta.base_font = load(SilverMenus.FUENTE)
	var espaciada := FontVariation.new()
	espaciada.base_font = load(SilverMenus.FUENTE)
	espaciada.spacing_glyph = 6
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(2.0, 2.0)
	var raya := QuadMesh.new()
	raya.size = Vector2(1.0, 0.026)
	var haz := QuadMesh.new()
	haz.size = Vector2(2.6, 14.0)
	var fotos: Array[ShaderMaterial] = []
	var nombres: Array[Label3D] = []
	var papeles: Array[Label3D] = []
	var rayas: Array[MeshInstance3D] = []
	var dice_papel := String(n[2] if es else n[3]).to_upper()
	for abajo: bool in [false, true]:
		var padre: Node3D = espejo if abajo else raiz
		var prioridad := -3 if abajo else 2
		var m := ShaderMaterial.new()
		m.shader = load(SilverMenus.S + "retrato_intro.gdshader")
		m.set_shader_parameter(&"u_foto", load(RETRATOS + "alta/" + String(n[0])))
		m.set_shader_parameter(&"u_redondo", 1.0 if FOTOS.has(n[0]) else 0.0)
		m.render_priority = prioridad
		var retrato := MeshInstance3D.new()
		retrato.mesh = cuadro
		retrato.material_override = m
		retrato.position.y = 2.38
		padre.add_child(retrato)
		fotos.push_back(m)
		var papel := _letrero(padre, dice_papel, 64, 0.003575, tope, Color("9fd6ff"), espaciada, prioridad)
		papel.position.y = 1.30
		papeles.push_back(papel)
		var nombre := _letrero(padre, n[1], 160, 0.00434, tope, Color.WHITE, abierta, prioridad)
		nombre.position.y = 0.62
		nombres.push_back(nombre)
		var blanco := StandardMaterial3D.new()
		blanco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		blanco.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		blanco.cull_mode = BaseMaterial3D.CULL_DISABLED
		blanco.render_priority = prioridad
		var linea := MeshInstance3D.new()
		linea.mesh = raya
		linea.material_override = blanco
		linea.position.y = 1.07
		padre.add_child(linea)
		rayas.push_back(linea)
	var largo_nombre := abierta.get_string_size(n[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 160).x * nombres[0].pixel_size
	var largo_papel := espaciada.get_string_size(dice_papel, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * papeles[0].pixel_size
	var largo := minf(tope, maxf(largo_nombre, largo_papel)) + 0.3
	# Haz de luz que cae sobre el al encenderse.
	var franja := Gradient.new()
	franja.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	franja.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.18), Color(1, 1, 1, 1), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0)])
	var a_lo_ancho := GradientTexture2D.new()
	a_lo_ancho.gradient = franja
	var m_haz := StandardMaterial3D.new()
	m_haz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_haz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_haz.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m_haz.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_haz.albedo_texture = a_lo_ancho
	m_haz.albedo_color = Color(CELESTE, 0.0)
	m_haz.render_priority = 1
	var luz := MeshInstance3D.new()
	luz.mesh = haz
	luz.material_override = m_haz
	luz.position = Vector3(0.0, 7.0, -0.2)
	raiz.add_child(luz)
	return {"raiz": raiz, "parada": parada, "demora": n[6], "abierta": abierta, "fotos": fotos,
		"nombres": nombres, "papeles": papeles, "rayas": rayas, "z": raiz.position.z, "largo": largo, "haz": m_haz}


## El final: Silver de pie sobre el agua, a contraluz; solo se ve su silueta y luego sus ojos.
func _armar_final() -> void:
	var cuadros: SpriteFrames = _traer(P + "silver/sprites.res")
	var tam := cuadros.get_frame_texture(&"idle", 0).get_size()
	var pixel := 3.4 / tam.y
	var pie := FINAL - Vector3(tam.x * pixel * 0.5, 0.0, 0.0)
	silueta = _figura(cuadros, pie, pixel, 2)
	silueta.modulate = NEGRO
	ojos = _figura(_traer(P + "silver/ojos.res"), pie, pixel, 3)
	ojos_espejo = _figura(ojos.sprite_frames, pie, pixel, -3)
	ojos_espejo.scale = Vector3(1.0, -1.0, 1.0)
	# Los ojos estan en (229, 199) del cuadro, contando desde arriba a la izquierda.
	mirada = pie + Vector3(229.0 * pixel, (tam.y - 199.0) * pixel, 0.0)
	resplandor = _luz_redonda(FINAL + Vector3(0.0, 2.0, -1.2), 22.0, 0)
	chispa = _luz_redonda(mirada + Vector3(0.0, 0.0, 0.05), 2.6, 4)


func _figura(cuadros: SpriteFrames, pie: Vector3, pixel: float, prioridad: int) -> AnimatedSprite3D:
	var s := AnimatedSprite3D.new()
	s.sprite_frames = cuadros
	s.centered = false
	s.pixel_size = pixel
	s.shaded = false
	s.double_sided = true
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.render_priority = prioridad
	s.position = pie
	s.play(&"idle")
	lugar.add_child(s)
	return s


## Una mancha redonda de luz celeste que se suma a lo que hay detras.
func _luz_redonda(en: Vector3, medida: float, prioridad: int) -> StandardMaterial3D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	var mancha := GradientTexture2D.new()
	mancha.gradient = g
	mancha.fill = GradientTexture2D.FILL_RADIAL
	mancha.fill_from = Vector2(0.5, 0.5)
	mancha.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = mancha
	m.albedo_color = Color(CELESTE, 0.0)
	m.render_priority = prioridad
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(medida, medida)
	var malla := MeshInstance3D.new()
	malla.mesh = cuadro
	malla.material_override = m
	malla.position = en
	lugar.add_child(malla)
	return m


func _letras() -> void:
	equipo = _centrado(("Con " if es else "With ") + "Gorkil, Siwsi, Nebula, KittySleeper, Luscious77 " + ("y" if es else "and") + " Fazzoc", 452.0, 24)
	hecho = _centrado("Hecho con Godot Engine" if es else "Made with Godot Engine", 566.0, 40)
	gracias = _centrado("Basado en Friday Night Funkin', de The Funkin' Crew" if es else "Based on Friday Night Funkin' by The Funkin' Crew", 584.0, 26)
	velo = ColorRect.new()
	velo.size = Vector2(1280.0, 720.0)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)
	SilverMenus.alargar(velo)
	# Acabado de cine sobre toda la imagen y, encima, las franjas negras.
	var acabado := ColorRect.new()
	acabado.size = Vector2(1280.0, 720.0)
	acabado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cine = ShaderMaterial.new()
	cine.shader = load(SilverMenus.S + "cine.gdshader")
	if ResourceLoader.exists(SilverMenus.IMG + "intro_lente.png"):
		cine.set_shader_parameter(&"u_lente", load(SilverMenus.IMG + "intro_lente.png"))
	acabado.material = cine
	add_child(acabado)
	SilverMenus.alargar(acabado)
	cine.set_shader_parameter(&"u_aspecto", acabado.size.x / 720.0)
	for k: int in 2:
		var franja := ColorRect.new()
		franja.color = Color.BLACK
		franja.size = Vector2(1280.0, 360.0)
		franja.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(franja)
		SilverMenus.alargar(franja)
		franjas.push_back(franja)
	var toca := Global.is_mobile or SilverMenus.args().has("--movil")
	var dice := ("Toca para saltar" if es else "Tap to skip") if toca else ("Enter para saltar" if es else "Enter to skip")
	ayuda = SilverMenus.texto(self, dice, Vector2(880.0, 684.0), 16, Color("8d97a5"))
	ayuda.size.x = 360.0
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _centrado(dice: String, y: float, medida: int) -> Label:
	var l := SilverMenus.texto(self, dice, Vector2(0.0, y), medida, Color("e6eefb"))
	l.size.x = 1280.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override(&"outline_size", 8)
	l.add_theme_color_override(&"font_outline_color", Color.BLACK)
	return l


func _process(delta: float) -> void:
	pulso += delta / PULSO
	# Si la musica y la imagen se separan, manda la musica.
	if sonido.playing:
		var oido := sonido.get_playback_position() / PULSO
		if absf(oido - pulso) > 0.15:
			pulso = oido
	_pintar()
	if pulso >= TOTAL and not acabo:
		acabo = true
		termino.emit()


## El sonido sigue sobre el logo: la cuerda se queda cuatro compases encima de la musica del Welcome y se va
## apagando. Devuelve el punto en que debe entrar esa musica para que caigan juntas. Si la saltaron, se apaga rapido.
func soltar_sonido(padre: Node) -> float:
	var va := sonido.get_playback_position() - TOTAL * PULSO - ARRANQUE_MP3
	sonido.reparent(padre)
	if acabo:
		sonido.finished.connect(sonido.queue_free)
	else:
		var tw := sonido.create_tween()
		tw.tween_property(sonido, ^"volume_db", -50.0, 0.4)
		tw.tween_callback(sonido.queue_free)
	return maxf(0.0, va) if acabo else 0.0


static func _fase(x: float, a: float, b: float) -> float:
	return clampf((x - a) / (b - a), 0.0, 1.0)


## Arranca rapido y se va frenando.
static func _frena(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


## Hacia cual parada va (o en cual esta) la camara: cambia cuando despega.
func _parada() -> int:
	var i := 0
	for k: int in LLEGADAS.size():
		if pulso >= LLEGADAS[k] - VUELO:
			i = k
	return i


## Mientras espera frente a alguien, la camara sigue avanzando muy despacio.
static func _deriva(pulsos: float) -> Vector3:
	return Vector3(0.0, 0.0, -0.16 * pulsos)


## El viaje: la camara despega poco antes de cada golpe fuerte y llega a la parada siguiente justo en el.
func _viajar(segundos: float) -> void:
	var i := _parada()
	var sale: float = LLEGADAS[i] - VUELO
	# Antes del primer vuelo espera lejos, mirando el horizonte donde aparece Silver.
	var desde: Vector3 = reposos[0] + Vector3(0.0, 0.5, 30.0) + _deriva(minf(pulso, sale) * 2.0)
	var mira_desde: Vector3 = desde + Vector3(1.5, 0.35, -20.0)
	if i > 0:
		desde = reposos[i - 1] + _deriva(sale - LLEGADAS[i - 1])
		mira_desde = centros[i - 1]
	var avance := _fase(pulso, sale, LLEGADAS[i])
	# Acelera todo el vuelo y se clava en el golpe.
	var en: Vector3 = desde.lerp(reposos[i], pow(avance, 2.2)) + _deriva(maxf(0.0, pulso - LLEGADAS[i]))
	var mira: Vector3 = mira_desde.lerp(centros[i], smoothstep(0.0, 1.0, _fase(pulso, sale, sale + VUELO * 0.7)))
	# Respira un poco, como camara en mano.
	en += Vector3(sin(segundos * 0.9) * 0.05, sin(segundos * 1.3) * 0.035, 0.0)
	camara.look_at_from_position(en, mira, Vector3.UP)
	# En el vuelo se ladea apenas y abre el lente.
	var lanza := sin(avance * PI)
	camara.rotate_object_local(Vector3.FORWARD, (0.06 if i % 2 == 0 else -0.06) * lanza)
	camara.fov = 45.0 + 11.0 * lanza


func _pintar_persona(t: Dictionary, segundos: float) -> void:
	var raiz: Node3D = t["raiz"]
	var parada: int = t["parada"]
	var r: float = pulso - LLEGADAS[parada] - float(t["demora"])
	# Se apaga cuando la camara le pasa por un lado.
	var cerca := smoothstep(1.2, 3.8, camara.position.z - float(t["z"]))
	raiz.visible = r > -0.05 and cerca > 0.01 and pulso < 48.0
	if not raiz.visible:
		return
	# Se enciende de golpe, en el pulso; a medio compas vuelve a destellar con el otro golpe.
	var llega := _frena(_fase(r, -0.05, 0.5))
	var sube := _frena(_fase(r, 0.0, 0.7))
	var chispazo := exp(-maxf(0.0, r) * 2.4)
	var medio: float = r + float(t["demora"]) - 2.0
	if medio >= 0.0:
		chispazo = maxf(chispazo, 0.55 * exp(-medio * 2.6))
	for k: int in 2:
		# El reflejo se ve mas apagado.
		var alfa := cerca * (1.0 if k == 0 else 0.8)
		var foto: ShaderMaterial = t["fotos"][k]
		foto.set_shader_parameter(&"u_llega", llega)
		foto.set_shader_parameter(&"u_destello", chispazo)
		foto.set_shader_parameter(&"u_tiempo", segundos)
		foto.set_shader_parameter(&"u_alfa", alfa)
		var nombre: Label3D = t["nombres"][k]
		nombre.modulate.a = sube * alfa
		nombre.outline_modulate.a = sube * alfa
		nombre.position.y = 0.62 - 0.30 * (1.0 - sube)
		var papel: Label3D = t["papeles"][k]
		papel.modulate.a = sube * alfa
		papel.outline_modulate.a = sube * alfa
		var raya: MeshInstance3D = t["rayas"][k]
		raya.scale.x = maxf(0.001, float(t["largo"]) * llega)
		(raya.material_override as StandardMaterial3D).albedo_color.a = alfa
	# El nombre llega con las letras abiertas y se van juntando.
	(t["abierta"] as FontVariation).spacing_glyph = roundi(37.0 * (1.0 - sube))
	(t["haz"] as StandardMaterial3D).albedo_color.a = (0.05 + 0.50 * chispazo) * llega * cerca


func _pintar() -> void:
	var segundos := pulso * PULSO
	var golpe := 0.0
	for g: Vector2 in GOLPES:
		if pulso >= g.x:
			golpe = maxf(golpe, g.y * exp(-(pulso - g.x) * 2.2))
	var en_godot := pulso >= 48.0 and pulso < 56.0
	var en_final := pulso >= 56.0
	pantalla.visible = not en_godot
	# Silver solo esta en el lugar durante el final (de lejos se alcanzaria a ver).
	for figura: AnimatedSprite3D in [silueta, ojos, ojos_espejo]:
		figura.visible = en_final
	video.visible = en_godot
	vista.render_target_update_mode = SubViewport.UPDATE_DISABLED if en_godot else SubViewport.UPDATE_ALWAYS
	# Las auroras empiezan apagadas y se prenden poco a poco; cada golpe las aviva.
	var noche := 0.30 * _fase(pulso, 6.0, 44.0) + 0.16 * golpe
	var foco := Vector2(0.5, 0.45)
	var brilla := 0.0
	var onda := Vector3(0.0, 0.0, 2.0)
	if en_final:
		var crece := _fase(pulso, 57.0, 63.5)
		noche = 0.25 + 1.1 * crece * crece
		brilla = 0.25 + 0.6 * crece
		_pintar_final(crece)
		# Con cada pulso sale un aro de luz de sus pies.
		onda = Vector3(FINAL.x, FINAL.z, fposmod(pulso, 1.0) if pulso >= 57.0 else 2.0)
		piso.set_shader_parameter(&"u_fuerza", 0.4 + 0.6 * crece)
	elif not en_godot:
		_viajar(segundos)
		var i := _parada()
		var r: float = pulso - LLEGADAS[i]
		if i < LLEGADAS.size() - 1 and r >= 0.0:
			var c: Vector3 = centros[i]
			# Un aro de luz sale de sus pies al llegar y otro con el golpe de medio compas.
			onda = Vector3(c.x, c.z, _fase(r, 0.0, 2.0) if r < 2.0 else _fase(r, 2.0, 4.0))
			var punto := (camara.unproject_position(c + Vector3(0.0, 0.9, 0.0)) / nitidez - Vector2(MARGEN, MARGEN)) / Vector2(vista.size.x / nitidez - 2.0 * MARGEN, 720.0)
			foco = Vector2(clampf(punto.x, 0.0, 1.0), clampf(punto.y, 0.0, 1.0))
			brilla = 0.9 * exp(-r * 3.4) + (0.5 * exp(-(r - 2.0) * 3.4) if r >= 2.0 else 0.0)
		piso.set_shader_parameter(&"u_fuerza", 1.0)
	_aparecer(segundos, foco, brilla, en_godot or en_final)
	for t: Dictionary in gente:
		_pintar_persona(t, segundos)
	# El cielo, el agua y el polvo van con la camara: nunca se les ve la orilla.
	boveda.position = camara.position
	suelo.position = Vector3(camara.position.x, 0.0, camara.position.z)
	motas.position = camara.position + Vector3(0.0, 0.6, -7.0)
	cielo.set_shader_parameter(&"u_tiempo", segundos)
	cielo.set_shader_parameter(&"u_noche", noche)
	auroras.set_shader_parameter(&"u_tiempo", segundos)
	auroras.set_shader_parameter(&"u_pulso", golpe)
	piso.set_shader_parameter(&"u_tiempo", segundos)
	piso.set_shader_parameter(&"u_onda", onda)
	# La toma de Godot arranca un poco antes del corte, para que quede prendida justo en el pulso 50; la lampara
	# suena con su primer chispazo.
	if pulso >= 47.28 and not video_puesto and video.stream != null:
		video_puesto = true
		video.play()
	if pulso >= 48.5 and not lampara_sono and pulso < 52.0:
		lampara_sono = true
		lampara.play()
	# La imagen tiembla con los golpes.
	mundo.position = Vector2(sin(segundos * 71.0), cos(segundos * 83.0)) * 9.0 * golpe * golpe
	cine.set_shader_parameter(&"u_tiempo", segundos)
	cine.set_shader_parameter(&"u_foco", foco)
	cine.set_shader_parameter(&"u_brillo", minf(1.2, brilla * 0.8 + 0.35 * golpe))
	cine.set_shader_parameter(&"u_tono", Vector3(0.18, 0.55, 1.0))
	cine.set_shader_parameter(&"u_grano", 0.035 if ligero else 0.07)
	# Las franjas negras empiezan cerradas y se abren con la primera luz.
	var abre := _frena(_fase(pulso, 0.0, 1.6))
	var alto_franja := lerpf(360.0, FRANJA, abre)
	franjas[0].position.y = alto_franja - 360.0
	franjas[1].position.y = 720.0 - alto_franja
	# Sale de lo negro al empezar y corta a negro antes del logo de Godot y antes del final.
	var oscuro := 1.0 - _fase(pulso, 0.0, 0.25)
	if pulso >= 47.0 and pulso < 48.0:
		oscuro = _fase(pulso, 47.6, 48.0)
	elif en_godot:
		oscuro = _fase(pulso, 55.7, 56.0)
	velo.color = Color(0.0, 0.0, 0.0, oscuro)
	if SaveData.get_save_value(&"core", "flashing_lights"):
		if pulso > TOTAL - 0.5:
			velo.color = Color(1.0, 1.0, 1.0, _fase(pulso, TOTAL - 0.5, TOTAL))
		elif golpe > 0.5 and oscuro == 0.0 and not en_godot:
			velo.color = Color(0.80, 0.90, 1.0, (golpe - 0.5) * 0.6)
	equipo.modulate.a = _fase(pulso, 44.3, 45.0) * (1.0 - _fase(pulso, 47.3, 47.7))
	hecho.modulate.a = _fase(pulso, 50.0, 50.7) * (1.0 - _fase(pulso, 55.4, 55.8))
	gracias.modulate.a = _fase(pulso, 57.5, 58.3) * (1.0 - _fase(pulso, 62.8, 63.5))
	ayuda.modulate.a = _fase(pulso, 1.5, 2.5) * 0.9


## Relampagos: con ciertos golpes la luz estalla (rayos, nubes, humo) y se ve la silueta de Silver contra ella.
## El resto del tiempo los rayos salen de quien se acaba de encender.
func _aparecer(segundos: float, foco_creador: Vector2, brillo_creador: float, apagado: bool) -> void:
	var fuerza := 0.0
	var foco := foco_creador
	# Los rayos de un creador son cortos y suaves, para no lavarle el retrato ni el nombre.
	var rayos := 0.30 * brillo_creador
	var resplandor := 0.10 * brillo_creador
	var horizonte := 0.0
	var figura := 0.0
	var ancho := (1280.0 + 2.0 * SilverMenus.lados()) / 1280.0
	for a: Array in APARICIONES:
		var va: float = pulso - float(a[0])
		if va < 0.0 or va > float(a[1]):
			continue
		var luz := 0.0
		if a[6]:
			# Toma larga: prende con el golpe, se queda y se apaga al final.
			luz = _fase(va, 0.0, 0.12) * (1.0 - _fase(va, float(a[1]) - 0.9, float(a[1])))
		else:
			luz = exp(-va * 1.5) * (1.0 - _fase(va, float(a[1]) - 0.5, float(a[1])))
		if luz <= fuerza:
			continue
		fuerza = luz
		foco = a[5]
		# En pantalla ancha lo de los lados se va mas a la orilla.
		foco.x = 0.5 + (foco.x - 0.5)
		rayos = luz * (1.0 if a[6] else 0.9)
		resplandor = luz * (0.85 if a[6] else 0.7)
		horizonte = luz * 0.9 if float(a[0]) == 0.0 else 0.0
		figura = minf(1.0, luz * 2.6) if float(a[3]) > 0.0 else 0.0
		var tam := aparecido.sprite_frames.get_frame_texture(&"idle", 0).get_size()
		var medida: float = a[3]
		var pies: Vector2 = a[2]
		pies.x = 640.0 + (pies.x - 640.0) * ancho
		# Las tomas largas se van acercando muy despacio.
		if a[6]:
			medida *= 1.0 + 0.10 * va / float(a[1])
		aparecido.flip_h = a[4]
		aparecido.scale = Vector2(medida, medida)
		aparecido.position = pies - Vector2(tam.x / 2.0, tam.y) * medida
	if apagado:
		fuerza = 0.0
		figura = 0.0
		rayos = 0.0
		resplandor = 0.0
	aparecido.modulate = Color(NEGRO, figura)
	aparecido.visible = figura > 0.01
	luces.set_shader_parameter(&"u_fuerza", 0.0 if apagado else 1.0)
	luces.set_shader_parameter(&"u_tiempo", segundos)
	luces.set_shader_parameter(&"u_foco", foco)
	luces.set_shader_parameter(&"u_rayos", rayos)
	luces.set_shader_parameter(&"u_resplandor", resplandor)
	luces.set_shader_parameter(&"u_horizonte", horizonte)
	luces.set_shader_parameter(&"u_ancho_horizonte", 1.6)
	luces.set_shader_parameter(&"u_tono", Vector3(0.20, 0.55, 1.0))
	# Las nubes solo con Silver; el humo siempre un poco, y mas con cada luz.
	nubes.set_shader_parameter(&"u_fuerza", 0.75 * fuerza)
	nubes.set_shader_parameter(&"u_tono", Vector3(0.45, 0.72, 1.0))
	nubes.set_shader_parameter(&"u_escala", Vector2.ONE * 0.9)
	nubes.set_shader_parameter(&"u_corre", Vector2(0.47, 0.42) - foco + Vector2(segundos * 0.0015, 0.0))
	nubes.set_shader_parameter(&"u_foco", foco)
	nubes.set_shader_parameter(&"u_cerca", 0.7)
	humo.set_shader_parameter(&"u_fuerza", 0.0 if apagado else 0.04 + 0.45 * maxf(fuerza, 0.3 * brillo_creador))
	humo.set_shader_parameter(&"u_tono", Vector3(0.46, 0.74, 1.1))
	humo.set_shader_parameter(&"u_escala", Vector2(0.85, 0.85))
	humo.set_shader_parameter(&"u_corre", Vector2(segundos * 0.011, 0.0))
	humo.set_shader_parameter(&"u_foco", foco)
	humo.set_shader_parameter(&"u_cerca", 0.85)


## La camara se acerca despacio a Silver; sus ojos se encienden con dos parpadeos y la luz crece detras de el.
func _pintar_final(crece: float) -> void:
	var entra := _fase(pulso, 56.0, 64.0)
	var cerca := 1.0 - pow(1.0 - entra, 2.0)
	var en: Vector3 = (FINAL + Vector3(2.2, 0.7, 30.0)).lerp(mirada + Vector3(0.0, -0.45, 7.2), cerca)
	camara.look_at_from_position(en, (FINAL + Vector3(0.0, 1.9, 0.0)).lerp(mirada, cerca), Vector3.UP)
	camara.fov = 45.0
	var luz := _fase(pulso, 56.5, 56.6) * (1.0 - _fase(pulso, 56.7, 56.9)) * 0.6 + _fase(pulso, 57.0, 57.2)
	var late := exp(-fposmod(pulso, 1.0) * 3.0)
	ojos.frame = silueta.frame
	ojos_espejo.frame = silueta.frame
	ojos.modulate = Color(1.0, 1.0, 1.0, minf(1.0, luz))
	ojos_espejo.modulate = Color(1.0, 1.0, 1.0, minf(1.0, luz) * 0.7)
	chispa.albedo_color.a = minf(1.0, luz) * (0.20 + 0.45 * late * crece)
	resplandor.albedo_color.a = 0.10 + 0.55 * crece + 0.15 * late * crece


# Para Ale: en la presentación de mi vida, tu nombre sale primero. Isra.
