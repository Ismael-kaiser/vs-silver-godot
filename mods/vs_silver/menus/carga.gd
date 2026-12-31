class_name SilverCarga
extends Node2D
## Pantalla de carga de VS Silver: un espacio 3D (rejilla de neon que corre hacia el horizonte bajo un cielo de
## neon con auroras y estrellas), la silueta de Silver flotando en ese espacio y una barra con su porcentaje.
## No ensena nada de la cancion. Carga en segundo plano la escena de la cancion y lo pesado que va a usar,
## y al terminar entra a ella.
## Uso desde un menu, despues de llenar Game.load_settings:
##   SilverCarga.ir(SongLoader.get_scene_path(cancion, SilverMenus.CANCIONES))

const ESCENA := "res://mods/vs_silver/menus/carga.tscn"
const PROPIO := "res://mods/vs_silver/menus/carga/"
const MOD := "res://mods/vs_silver/"

## Escena de la cancion a la que se entra al terminar. Vacio: vuelve al menu principal.
static var destino := ""
## Lo que se va cargando. Al terminar pasa al cache del motor (AssetCache), que lo mantiene en memoria
## hasta que termine la siguiente carga: asi lo que dos canciones comparten (escenarios, fondos, sombreadores,
## estilo de notas) no se vuelve a leer del disco.
static var guardado: Array[Resource] = []
var _avisado := false

var rutas: PackedStringArray = []
var cifra: Label
var rotulo: Label
var barra: Control
## El espacio 3D: se pinta aparte, mas chico que la pantalla, y se estira (es suave; asi casi no le quita a la carga).
var camara: Camera3D
var cielo: ShaderMaterial
var piso: ShaderMaterial
var auroras: ShaderMaterial
var siluetas: Array[Sprite3D] = []
var entra := 0.0
var va := 0.0
var t := 0.0
var listo := false
var cual := 0
var pedido := false
var cuadro_ms := 0
var saliendo := false
## La escena de la cancion no existe o no cargo: se vuelve al menu en vez de quedarse en la carga.
var roto := false


## Guarda a donde ir y abre la pantalla de carga.
static func ir(ruta_escena: String) -> void:
	destino = ruta_escena
	SceneManager.swap_to_file(ESCENA)


## Suelta lo que se guardo en la ultima carga.
static func soltar() -> void:
	guardado = []


func _ready() -> void:
	# La musica del menu se apaga al entrar a la carga.
	var musica: AudioStreamPlayer = MenuSounds.music
	if musica.playing:
		var apaga := create_tween()
		apaga.tween_property(musica, ^"volume_db", -60.0, 0.35)
		apaga.tween_callback(func() -> void:
			musica.stop()
			musica.volume_db = 0.0)

	_armar_espacio()
	# La barra, abajo, a lo ancho; arriba de ella el letrero y el porcentaje.
	barra = Control.new()
	barra.size = Vector2(1280.0, 720.0)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.draw.connect(_dibujar_barra)
	add_child(barra)
	rotulo = SilverMenus.texto(self, "", Vector2(158.0, 594.0), 24, Color("eafbff"))
	cifra = SilverMenus.texto(self, "0%", Vector2(150.0, 590.0), 30, Color.WHITE)
	cifra.size = Vector2(974.0, 34.0)
	cifra.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	soltar()
	_juntar()


## El espacio: camara, cielo, rejilla y la silueta de Silver flotando a un lado. Todo sin luces ni sombras.
func _armar_espacio() -> void:
	var ligero := SilverMenus.efectos_ligeros()
	var lados := SilverMenus.lados()
	var mundo := SubViewport.new()
	mundo.own_world_3d = true
	mundo.size = Vector2i(640, 360) if ligero else Vector2i(1280, 720)
	mundo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(mundo)
	var hoja_auroras := SubViewport.new()
	hoja_auroras.disable_3d = true
	hoja_auroras.size = Vector2i(256, 128)
	hoja_auroras.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(hoja_auroras)
	var hoja := ColorRect.new()
	hoja.size = hoja_auroras.size
	auroras = ShaderMaterial.new()
	auroras.shader = load(SilverMenus.S + "auroras.gdshader")
	hoja.material = auroras
	hoja_auroras.add_child(hoja)
	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.background_mode = Environment.BG_COLOR
	ambiente.environment.background_color = Color.BLACK
	mundo.add_child(ambiente)
	camara = Camera3D.new()
	camara.fov = 62.0
	camara.far = 400.0
	mundo.add_child(camara)
	var boveda := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 180.0
	esfera.height = 360.0
	boveda.mesh = esfera
	cielo = ShaderMaterial.new()
	cielo.shader = load(SilverMenus.S + "carga_cielo.gdshader")
	cielo.render_priority = -10
	cielo.set_shader_parameter(&"u_auroras", hoja_auroras.get_texture())
	boveda.material_override = cielo
	mundo.add_child(boveda)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(700.0, 700.0)
	suelo.mesh = plano
	piso = ShaderMaterial.new()
	piso.shader = load(SilverMenus.S + "carga_piso.gdshader")
	suelo.material_override = piso
	mundo.add_child(suelo)
	# La silueta: tres copias de colores apenas corridas, como luz de neon, que siempre miran a la camara.
	var hoja_silueta: Texture2D = load(PROPIO + "carga_silueta.png")
	for tinte: Color in [Color(1.0, 0.2, 0.8, 0.75), Color(0.2, 0.9, 1.0, 0.75), Color(1.0, 1.0, 1.0, 1.0)]:
		var s := Sprite3D.new()
		s.texture = hoja_silueta
		s.pixel_size = 0.0125
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.modulate = tinte
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		s.render_priority = siluetas.size()
		mundo.add_child(s)
		siluetas.push_back(s)
	var vista := Sprite2D.new()
	vista.texture = mundo.get_texture()
	vista.centered = false
	vista.position = Vector2(-lados, 0.0)
	vista.scale = Vector2((1280.0 + 2.0 * lados) / mundo.size.x, 720.0 / mundo.size.y)
	add_child(vista)
	_mover_espacio()


func _mover_espacio() -> void:
	auroras.set_shader_parameter(&"u_tiempo", t * 1.6)
	cielo.set_shader_parameter(&"u_tiempo", t)
	piso.set_shader_parameter(&"u_tiempo", t)
	# Se avanza sobre la rejilla, mas rapido conforme carga.
	piso.set_shader_parameter(&"u_avance", -(t * 7.0 + va * 30.0))
	piso.set_shader_parameter(&"u_carga", va)
	camara.position = Vector3(0.7 * sin(t * 0.31), 1.7 + 0.18 * sin(t * 0.47), 6.0)
	camara.look_at(Vector3(1.2 + 0.3 * sin(t * 0.2), 2.3, -14.0))
	var suave := 1.0 - pow(1.0 - entra, 3.0)
	for i: int in siluetas.size():
		var corre: float = [-0.07, 0.07, 0.0][i] * (1.0 + 0.6 * sin(t * 3.1))
		siluetas[i].position = Vector3(3.3 + corre, 2.55 + 0.16 * sin(t * 1.3), -1.6 - 0.01 * i)
		siluetas[i].modulate.a = (1.0 if i == 2 else 0.75) * suave


## La barra: una pista inclinada de vidrio oscuro con orilla de acero, llena de luz hasta donde va la carga.
func _dibujar_barra() -> void:
	var pista := Rect2(150.0, 634.0, 980.0, 18.0)
	_cinta(pista.grow(4.0), Color(0.59, 0.75, 0.84), Color(0.59, 0.75, 0.84, 0.6))
	_cinta(pista, Color(0.02, 0.03, 0.06), Color(0.03, 0.05, 0.09))
	var lleno := Rect2(pista.position, Vector2(pista.size.x * va, pista.size.y))
	if lleno.size.x > 1.0:
		_cinta(lleno, Color(0.20, 0.85, 1.0), Color(0.75, 0.97, 1.0))
		_cinta(Rect2(lleno.position + Vector2(2.0, 0.0), Vector2(lleno.size.x, 6.0)), Color(1.0, 1.0, 1.0, 0.25), Color(1.0, 1.0, 1.0, 0.55))
		# Destello que la recorre.
		var luz := pista.position.x - 60.0 + (pista.size.x + 120.0) * fposmod(t * 0.6, 1.0)
		var de := maxf(luz, lleno.position.x)
		var a := minf(luz + 60.0, lleno.end.x)
		if a > de:
			_cinta(Rect2(de, pista.position.y, a - de, pista.size.y), Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.8))
	for n: int in range(1, 10):
		var x := pista.position.x + pista.size.x * n / 10.0
		barra.draw_line(Vector2(x, pista.end.y + 8.0), Vector2(x - 2.0, pista.end.y + 14.0), Color(0.59, 0.75, 0.84, 0.7), 2.0, true)


## Cinta inclinada que va de un color a otro, de izquierda a derecha.
func _cinta(r: Rect2, de: Color, a: Color) -> void:
	var ladea := r.size.y * 0.20
	barra.draw_polygon(PackedVector2Array([r.position + Vector2(ladea, 0.0), Vector2(r.end.x + ladea, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([de, a, a, de]))


func _agregar(ruta: String) -> void:
	if not ruta.is_empty() and ruta not in rutas and ResourceLoader.exists(ruta):
		rutas.append(ruta)


## Pone primero las piezas de un recurso (hojas de personajes, escenario...) y luego el recurso,
## para que la barra avance parejo en vez de esperar todo en un solo paso.
func _con_partes(ruta: String, hondo: int) -> void:
	if ruta.is_empty() or ruta in rutas or not ResourceLoader.exists(ruta):
		return
	if hondo > 0:
		for parte: String in ResourceLoader.get_dependencies(ruta):
			var de: String = parte.get_slice("::", 2) if parte.contains("::") else parte
			if not de.get_extension() in ["gd", "gdshaderinc"]:
				_con_partes(de, hondo - 1)
	rutas.append(ruta)


func _carpeta(carpeta: String, terminaciones: PackedStringArray) -> void:
	for archivo: String in ResourceLoader.list_directory(carpeta):
		if archivo.get_extension() in terminaciones:
			_agregar(carpeta + "/" + archivo)


## Lista de lo que la cancion va a pedir: su escena, sus recursos (personajes, escenario, notas, HUD),
## sus pistas y lo que los guiones del mod cargan sobre la marcha (fondos, sombreadores, estilo de notas).
func _juntar() -> void:
	if not destino.is_empty() and not ResourceLoader.exists(destino):
		push_warning("Carga: no existe la escena %s" % destino)
		destino = ""
	if destino.is_empty():
		return
	var cancion := "%s/%s" % [Game.load_settings[&"songs_folder"], Game.load_settings[&"song_name"]]
	_con_partes(cancion + "/assets.tres", 3)
	_con_partes(destino, 2)
	_agregar(cancion + "/meta.tres")
	_carpeta(cancion + "/tracks", ["ogg", "mp3", "wav"])
	_carpeta(cancion + "/scripts", ["tscn", "scn"])
	if not String(Game.load_settings[&"songs_folder"]).begins_with(MOD):
		return
	# Las canciones ocultas no usan los fondos ni los sombreadores de las de Silver.
	if String(Game.load_settings[&"songs_folder"]) == SilverMenus.COVERS:
		_carpeta(MOD + "hud", ["png"])
		_agregar(SilverMenus.FUENTE)
		_agregar(MOD + "menus/pausa.tscn")
		return
	_carpeta(MOD + "shaders", ["gdshader"])
	_carpeta(MOD + "fondos", ["png"])
	_carpeta(MOD + "styles/silver", ["png", "res", "tres"])
	_carpeta(MOD + "stages", ["png"])
	_carpeta(MOD + "hud", ["png"])
	_agregar(MOD + "characters/silver/accesorios.png")
	_agregar(SilverMenus.FUENTE)
	_agregar(MOD + "menus/pausa.tscn")


## Los recursos se piden de uno en uno: pedidos todos a la vez, dos hilos chocan al leer
## un mismo guion compartido y la escena del personaje falla al cargar.
func _cargar() -> float:
	var parte: Array = []
	while cual < rutas.size():
		var ruta := rutas[cual]
		if not pedido:
			ResourceLoader.load_threaded_request(ruta)
			pedido = true
		var estado := ResourceLoader.load_threaded_get_status(ruta, parte)
		if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var lleva: float = parte[0]
			return (cual + lleva) / rutas.size()
		if estado == ResourceLoader.THREAD_LOAD_LOADED:
			guardado.append(ResourceLoader.load_threaded_get(ruta))
		else:
			push_warning("Carga: no se pudo cargar %s" % ruta)
			if ruta == destino:
				roto = true
		cual += 1
		pedido = false
		# Lo que ya estaba en cache sale al instante; lo demas espera al siguiente cuadro.
		if Time.get_ticks_msec() - cuadro_ms > 4:
			return float(cual) / rutas.size()
	return 1.0


func _process(delta: float) -> void:
	t += delta
	cuadro_ms = Time.get_ticks_msec()
	entra = minf(1.0, entra + delta * 2.2)
	# Avance real de 0 a 1: lo ya cargado mas lo que lleva el recurso en curso.
	var meta := _cargar()
	listo = cual >= rutas.size()
	if listo and not _avisado and SilverMenus.args().has("--bot"):
		_avisado = true
		print("CARGA lista en %.2f s (%d recursos)" % [t, rutas.size()])
	# La barra corre hacia lo que ya se cargo, sin saltos (un cuadro largo no la hace brincar).
	va += (meta - va) * minf(1.0, minf(delta, 1.0 / 30.0) * 8.0)
	_mover_espacio()
	barra.queue_redraw()
	var puntos := "CARGANDO" if SilverMenus.es() else "LOADING"
	puntos += ".".repeat(int(t * 2.5) % 4)
	if rotulo.text != puntos:
		rotulo.text = puntos
	var dice := "%d%%" % floori(va * 100.0 + 0.5)
	if cifra.text != dice:
		cifra.text = dice
	if listo and not saliendo and va > 0.995:
		saliendo = true
		if roto:
			destino = ""
		AssetCache.hold("%s/%s" % [Game.load_settings[&"songs_folder"], Game.load_settings[&"song_name"]], guardado)
		SceneManager.swap_to_file(SilverMenus.PRINCIPAL if destino.is_empty() else destino)


# Para Ale: esperar vale la pena cuando al final estás tú. Te extraño. Isra.
