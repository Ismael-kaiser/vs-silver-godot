extends Node
## Pantalla ancha al estilo V-Slice (pedido del usuario, version de telefono): la imagen no se estira.
## El mundo de la cancion se ve mas ancho (la camara muestra mas escenario a los lados) y la interfaz, que esta
## hecha para 1280x720, queda centrada. Las capas que cubren toda la pantalla (filtros, franjas, destellos) se
## alargan hasta las orillas.
## Calidad (Configuracion > Video): rapida 720 lineas, media 900 o HD con todas las de la pantalla.
## En la computadora se prueba con --movil (ventana 20:9) y --hd.

const BASE := Vector2(1280.0, 720.0)

var activo: bool = false
## Cuanto se corre la interfaz para quedar centrada.
var corrimiento: float = 0.0
var capas: Array[Node] = []
var capas_sucias: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Despues de todo lo demas: las franjas y filtros que otros guiones acomodan cada cuadro se alargan al final.
	process_priority = 1000
	var prueba := SilverMenus.args().has("--movil")
	activo = Global.is_mobile or prueba
	if not activo:
		set_process(false)
		return
	var ventana := get_window()
	if prueba:
		ventana.size = Vector2i(1800, 810)
	ventana.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is CanvasLayer or n is ColorRect or n is TextureRect:
			capas_sucias = true)
	poner_calidad()


## La ventana siempre va a resolucion de pantalla; cuantas lineas se pintan de verdad lo pone el monitor
## (720 o 900 agrandadas suave, o todas en HD). Antes se usaba el modo «viewport», que agrandaba sin
## suavizar y dejaba los bordes dentados.
func poner_calidad() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var monitor: Node = get_tree().root.get_node_or_null(^"MonitorSilver")
	if monitor:
		monitor.aplicar_calidad_movil.call_deferred()


func _process(_delta: float) -> void:
	var ancho: float = get_viewport().get_visible_rect().size.x
	corrimiento = maxf(0.0, (ancho - BASE.x) / 2.0)
	var raiz := get_viewport()
	# Menus (sin camara): todo se corre al centro. En las canciones manda la camara, que ya mira al centro.
	var sin_camara := raiz.get_camera_2d() == null
	if sin_camara:
		raiz.canvas_transform = Transform2D(0.0, Vector2(corrimiento, 0.0))
	if capas_sucias:
		capas_sucias = false
		capas = get_tree().root.find_children("*", "CanvasLayer", true, false)
	for capa: Node in capas:
		if not is_instance_valid(capa):
			capas_sucias = true
			continue
		var c := capa as CanvasLayer
		# La cortina de cambio de pantalla ya cubre todo el ancho por si sola: si se corre, deja un hueco a la
		# izquierda y la transicion se ve como un cuadro.
		if c.follow_viewport_enabled or c.name in [&"TouchControls", &"SceneManager", &"MundoSilver"] or c.get_parent() == null:
			continue
		if c.offset.x != corrimiento:
			c.offset.x = corrimiento
		_alargar(c)



## Lo que cubre la pantalla entera (1280 de ancho desde la orilla) se alarga para tapar tambien los lados.
func _alargar(capa: CanvasLayer) -> void:
	for hijo: Node in capa.get_children():
		var r := hijo as Control
		if r == null or not (r is ColorRect or r is TextureRect):
			continue
		var marcado: bool = r.has_meta(&"pantalla_entera")
		if not marcado and (absf(r.position.x) > 0.5 or absf(r.size.x - BASE.x) > 0.5):
			continue
		r.set_meta(&"pantalla_entera", true)
		r.position.x = -corrimiento
		r.size.x = BASE.x + 2.0 * corrimiento
