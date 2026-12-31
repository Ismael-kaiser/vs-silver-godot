extends Node
class_name SilverCanal
## Canal central de señales de VS Silver (las «tuberias»). Cada sistema avisa aqui lo que pasa y los demas
## se conectan a lo que les interesa, en vez de buscarse unos a otros directamente. Asi, si una pieza cambia
## de lugar (como la camara al pasar al lienzo del mundo), las demas no se rompen.
##
## Uso:  SilverCanal.uno().efecto.connect(_al_efecto)   ·   SilverCanal.uno().efecto.emit("flash", null)
## Las conexiones a metodos de un nodo se quitan solas cuando ese nodo se borra.

## Un evento del chart del mod (nombre y valor), en el momento en que suena.
signal efecto(nombre: String, valor: Variant)
## Una cancion ya esta armada y empieza (nombre interno, p. ej. "sunset").
signal cancion_empezo(nombre: String)
## La cancion termino (o se salio de ella).
signal cancion_termino(nombre: String)
## Cambio la pantalla (menu, carga, cancion, derrota...).
signal pantalla_cambio(escena: Node)
## Cada cuadro de la cancion, despues de que los personajes cambian de pose y antes de dibujar: aqui se
## alinean las copias que siguen al dibujo exacto (sombras, reflejos, ojos, aura). t en milisegundos.
signal pose_lista(t: float)

static var _uno: SilverCanal


## El canal (se crea solo la primera vez y vive mientras el juego este abierto).
static func uno() -> SilverCanal:
	if not is_instance_valid(_uno):
		_uno = SilverCanal.new()
		_uno.name = "SilverCanal"
		var arbol := Engine.get_main_loop() as SceneTree
		if arbol:
			arbol.root.add_child.call_deferred(_uno)
	return _uno


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Las pantallas llegan por el canal del motor (Pipes).
	Pipes.scene_changed.connect(pantalla_cambio.emit)
