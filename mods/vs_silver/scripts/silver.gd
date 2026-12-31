extends FunkinScript
## Efectos de VS Silver en Godot. Port por partes de silver.hxc:
##  - tapas de las notas largas (hold covers)
##  - eventos "Silver" del chart: barras de cine, golpes de camara, flash,
##    temblor, giro de camara y telones.
## Los eventos se leen como en el mod: cada tipo es un "canal" con rampas.

const ESTILO := "res://mods/vs_silver/styles/silver"
const DIRECCIONES: PackedStringArray = ["left", "down", "up", "right"]

## Colores por carril (arriba, medio, abajo), como PALETA_SILVER y PALETA_BF del mod.
const PALETA_SILVER := [["ffffff", "8cf0ff", "ffb320"], ["f2faff", "9ad0ff", "4e7dff"], ["fff4b0", "ffc23a", "ff6a1f"], ["ffffff", "c9b8ff", "8a5cff"]]
const PALETA_BF := [["ff6bff", "b45cff", "3f7bff"], ["5cfff4", "35a8ff", "3d3dff"], ["ffe05c", "ff4a8a", "9a45ff"], ["ffb35c", "ff4a5e", "b0103f"]]
## Hojas del estilo: [ancho, alto, modo del sombreador].
const HOJAS := {"receptor": [2019.0, 810.0, 1.0], "nota": [311.0, 311.0, 0.0], "cola": [832.0, 87.0, 2.0], "tapa": [599.0, 599.0, 3.0], "rombo": [1024.0, 512.0, 3.0]}

## Sombras del piso: escala del personaje (s), factor (k) y cuanto bajan, como SOMBRAS del mod.
const SOMBRAS := {"bf": {"s": 0.6692, "k": 0.5, "baja": -30.7}, "gf": {"s": 0.7496, "k": 0.5, "baja": -21.45}, "dad": {"s": 0.7995, "k": 1.0, "baja": -36.75}}

var noche: bool = false
## Quien canta segun la camara: 0 Boyfriend, 1 Silver.
var quien: int = 1
## Contraluz por personaje: {q, c (personaje), m (material), f (frente)}
var bordes: Array[Dictionary] = []
var sombras: Array[Dictionary] = []
var rayos: Sprite2D
var lente: ColorRect
## Rayos de sol volumetricos (rayos_sol.gdshader) y particulas de agua: destellos, rocio y bruma.
var haces: TextureRect
var lienzo_haces: SubViewport
var material_haces: ShaderMaterial
var agua_particulas: Array[GPUParticles2D] = []
var material_lente: ShaderMaterial
## Modo fijo: el destello de lente se pinta solo en los pedacitos donde hay luz (reflejos, aro y raya), no en
## toda su pieza de 3200 x 1800: se ve igual y en el telefono deja de cubrir casi toda la pantalla.
var lente_piezas: Polygon2D
const LENTE_MEDIDA := Vector2(3200.0, 1800.0)

var fondos: Node
var entrada: Node
var espacial: Node
var gravedad: Node
## Carriles: lugar de cada linea sin efectos, cuanto se fue al centro la del jugador y el vuelo de la galaxia.
var casa_x: Array[float] = [0.0, 0.0]
var al_centro: float = 0.0
var vuelo_galaxia: float = 0.0
var serpiente: float = 0.0
## Fuerza de la distorsion (evento glitch) que tambien sacude las flechas.
var glitch_notas: float = 0.0
## Tramo callado con la voz encajonada: blanco y negro con foco. El analisis del audio lo ubica en Timeless Duel:
## al acabar las particulas (118.8 s) la musica casi se apaga y la voz suena encajonada hasta ~131 s.
const CANCION_RECUERDO := "timeless_duel"
const RECUERDO_DESDE := 118800.0
const RECUERDO_HASTA := 131000.0
## Liquido (shaders/liquido.gdshader). Desde, hasta (ms), fuerza y cuanto tarda en crecer (ms). En Absolution, dos avisos
## cortos y el climax; en Spatial Power, el trance de la nota del usuario (1:24), por debajo de las flechas.
const LIQUIDO := {
	"absolution": [Vector4(82000.0, 87000.0, 0.6, 1400.0), Vector4(110000.0, 115000.0, 0.7, 1400.0), Vector4(126000.0, 150000.0, 0.9, 9000.0)],
	"spatial_power": [Vector4(84861.0, 109400.0, 0.85, 700.0)],
}
## Trance (nota del usuario en 1:24 de Spatial Power): fondo casi oscuro, y aura, fantasmas y particulas en los dos.
## Acaba con el golpe de 1:48.8, cuando la cancion quita el eclipse y las franjas.
const TRANCE_DESDE := 84861.0
const TRANCE_HASTA := 108800.0
var trance: float = 0.0
## Pedido del usuario: en el primer «Let's go!» la pantalla da una vuelta completa y cae en el golpe (con destello).
const VUELTA := {"spatial_power": Vector2(24780.0, 25480.0)}
var vuelta: float = 0.0
## Pedido del usuario: cuando solo quedan los ojos encendidos, la camara se centra, se acerca y asi sigue al final.
const OJOS_DESDE := 172700.0
const OJOS_ZOOM := 1.95
var ojos_solos: float = 0.0
## Ritmo del trance, sacado del audio (compases de 1.5 s desde 97.476): de 87 a 96 el bajo se va y todo flota; de
## 94.5 a 97.4 sube; luego los golpes de bajo caen en 0-1/2-1 pulsos en un compas y en 0-1 en el siguiente.
## [milisegundo, fuerza]
const GOLPES_TRANCE: Array[Vector2] = [
	Vector2(85476, 1.0), Vector2(85664, 0.55), Vector2(85851, 0.8),
	Vector2(97289, 0.5), Vector2(97476, 1.0), Vector2(97664, 0.55), Vector2(97851, 0.8),
	Vector2(98976, 1.0), Vector2(99351, 0.8), Vector2(100476, 1.0), Vector2(100664, 0.55), Vector2(100851, 0.8),
	Vector2(101976, 1.0), Vector2(102351, 0.8), Vector2(103289, 0.5), Vector2(103476, 1.0), Vector2(103664, 0.55), Vector2(103851, 0.8),
	Vector2(104976, 1.0), Vector2(105351, 0.8), Vector2(106476, 1.0), Vector2(106664, 0.55), Vector2(106851, 0.8),
	Vector2(107976, 1.0), Vector2(108351, 0.8),
]
## bum = golpe de bajo (1 al caer, se apaga solo); flota = tramo sin bajo; respira = vaiven de un compas; sube = subida.
var bum: float = 0.0
var flota: float = 0.0
var respira: float = 0.0
var sube: float = 0.0
## Cuanto se acerca la camara en el trance.
const TRANCE_ZOOM := 1.35
## Pedido del usuario (solo Spatial Power): cuando Silver toca una nota, su receptor brilla en blanco azulado.
## 1 al tocarla; baja en un tercio de segundo, y en las notas largas se queda encendido.
var toque: Array[float] = [0.0, 0.0, 0.0, 0.0]
var brillos: Array[Sprite2D] = []
## Carril de la ultima nota de cada quien (0 = Boyfriend, 1 = Silver).
var rumbo: Array[int] = [0, 0]
var ultimo_eco: Array[int] = [0, 0]
var liquido: ColorRect
var recuerdo: float = 0.0
var recuerdo_puesto: bool = false
var sin_color: ColorRect
## Pulso de la musica (herramientas/analizar_musica.py): 30 valores por segundo de graves, golpes y energia.
var pulso_hz: float = 30.0
var pulso_graves: Array = []
var pulso_golpes: Array = []
var pulso_todo: Array = []
## Valores de este cuadro: graves y energia suaves, y el golpe (sube de golpe y se apaga).
var m_graves: float = 0.0
var m_todo: float = 0.0
var m_golpe: float = 0.0
var m_lado: float = 1.0
var m_cuenta: int = 0
## Desenfoque de movimiento de las notas: alto de su hoja y su escala, para pasar pixeles de pantalla a la hoja.
var alto_hoja_notas: float = 0.0
## Movimiento de los personajes (pedido del usuario): por personaje, su escala base, la animacion que vio la
## ultima vez, un resorte (estira, rebota y vuelve) y el ladeo hacia donde canta.
var cuerpos: Dictionary = {}
var escala_nota: float = 1.0
const FUERZA_ESTELA := 0.6
## Colas onduladas: mientras hay serpiente, la cola de cada nota larga se dibuja como una linea que se curva.
var hojas_cola: Dictionary = {}
var colas_onduladas: bool = false
var sonido_fallo: AudioStreamPlayer
## Fase de la ola de cada lado: corre con las notas, asi la onda baja (o sube) junto con ellas en tiempo real.
var fase_ola: Array[float] = [0.0, 0.0]
## Cuerda (pedido del usuario: al mecerse la columna se veia tiesa): cada receptor guarda por donde paso,
## y las notas y la cola, cuanto mas lejos de el, repiten ese movimiento con mas retraso.
## historia[lado][carril] = lista de Vector2(t en ms, corrimiento en x).
var historia: Array = [[[], [], [], []], [[], [], [], []]]
## Milisegundos de retraso por cada pixel de distancia al receptor.
const RETRASO_CUERDA := 0.28
var cuerda_activa: bool = false
## Que tanto acompana la ola a las notas (1 = van montadas en ella; menos, la cruzan despacio).
const OLA_ACOMPANA := 0.5
## Que tan cerradas van las curvas de la ola (radianes por pixel): mas alto, mas curvas en cada cola.
const OLA_K := 0.013
## Ondita propia de las colas mientras hay serpiente: rapidez (radianes por segundo) y tamano (en partes de la ola).
const COLA_VIBRA := 7.0
const COLA_LATIGO := 0.0
## Canciones donde Silver drena vida al cantar, como en el mod original (quitaVida/drena de silver.hxc).
const DRENA := ["chaotic_zone", "spatial_power"]
var drenadas: Dictionary = {}
## Temblor de telequinesis de cada receptor del jugador (x: cuanto sube, y: cuanto gira). El fuego lo descuenta para no vibrar.
const SUAVE_TEMBLOR := 0.4
var temblor: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
## Galaxia: figuras que cambian cada dos pulsos y medio (solo Timeless Duel las lleva al maximo).
const GAL_GIRO: Array[float] = [0.0, 82.0, 13.0, -82.0, -12.0, 0.0]
const GAL_ZOOM: Array[float] = [1.0, 1.0, 1.48, 1.0, 1.0, 1.0]
const GAL_OCULTA: Array[float] = [0.0, 0.0, 0.0, 0.0, 1.0, 0.0]
const GAL_ABRE: Array[float] = [0.0, -0.24, 0.0, -0.24, 0.0, 0.84]
const GAL_PROF: Array[float] = [1.38, 0.73, 0.48, 0.83, 1.14, 1.56]
const GAL_DESVIO: Array[float] = [64.0, -138.0, 145.0, 135.0, -105.0, 157.0]
const GAL_IMPULSO: Array[float] = [0.10, 0.19, -0.12, 0.28, 0.14, 0.35]
## En las canciones con galaxia la camara va mas cerca y se abre mientras se ve la galaxia.
const ACERCA := 1.25
var gal_giro: float = 0.0
var gal_zoom: float = 1.0
var gal_oculta: float = 0.0
var gal_abre: float = 0.0
var gal_prof: float = 0.0
var gal_desvio: float = 0.0
var gal_dificultad: float = 0.0
var gal_impulso: float = 0.0
var acercado: float = ACERCA
## Las notas del jugador pasan a un lienzo propio que se proyecta en perspectiva (notas_galaxia.gdshader).
var lienzo_galaxia: SubViewport
var salida_galaxia: TextureRect
var perspectiva: ShaderMaterial
var galaxia_activa: bool = false
var padre_jugador: Node
var indice_jugador: int = 0
## La linea de Silver puede pasar al escenario, detras de su cabeza.
var en_cabeza: bool = false
## Las flechas de Silver van, estan o vuelven de su espalda: al acabar se dejan como estaban.
var espalda_puesta: bool = false
## Eco del «Let's go!» y camara al ritmo de Spatial Power.
var ritmo_espacial: Node
var padre_linea: Node
var indice_linea: int = 0
## Final de Sunset: cuando Silver grita (162 s) la camara se acerca a el y todo oscurece hasta negro.
const GRITO := 162000.0
## Sangria del nombre en el letrero de cada cancion.
const SANGRIA := {"timeless_duel": 90.0, "absolution": 184.0, "sunset": 142.0, "chaotic_zone": 200.0, "spatial_power": 214.0, "endless_encore_remix": 285.0}
const ARTISTAS := {"timeless_duel": "Efen", "absolution": "Chitogamess", "sunset": "Chitogamess", "chaotic_zone": "Chitogamess", "spatial_power": "Chitogamess", "endless_encore_remix": "Chitogamess"}
var cancion: String = ""
var acerca_base: float = 1.03
## Pedido de Damon: cuando las franjas de cine terminan de irse, la imagen se deforma un poco (onda corta).
var hubo_franjas: bool = false
var franja_antes: float = 0.0
var impacto_puesto: bool = false
var fin_franjas: float = -1.0e9
## Pedido de Damon: estrellas tranquilas en la parte alta y oscura del cielo.
var estrellas: ShaderMaterial
var vineta_base: float = 0.35
var capa_titulo: CanvasLayer
var disco: Array[Node] = []
var letra: Label
var letra_dicha: String = ""
## Fantasmas: copias del personaje que se quedan atras al cantar. [lado] -> piezas; lado 0 es Boyfriend.
var fantasmas: Array = [[], []]
var fantasma_de: Array[int] = [0, 0]
var por_cantar: Array[bool] = [false, false]
var silueta_normal: Shader
var silueta_suma: Shader
## Tramos de mas de 7 s sin notas: ahi las flechas y la barra de vida se esconden.
var silencios: Array = []
var filo_arriba: ColorRect
var filo_abajo: ColorRect
var paleta_flechas: int = 0
var luz_notas := Vector3(1.16, 0.97, 0.76)
var kn: float = 0.0
var kb: float = 0.0
var luz_color: int = -1
var madera: Sprite2D
var mar: Sprite2D
var cielo: Sprite2D
var nubes: Sprite2D
var nubes_base := Vector2.ZERO
var lampara: Sprite2D
var agua: ShaderMaterial
var ciudad_luz: ShaderMaterial
var material_madera: ShaderMaterial
var filtro: ColorRect
var material_filtro: ShaderMaterial
var centro := Vector2(0.5, 0.5)
var ladeo: float = 0.0
var flash: float = 0.0
var latidos: int = 0
## Lugar y tamano de cada receptor sin efectos: [lado][carril].
var base_receptor: Array = [[], []]
var base_velocidad: Array[float] = [1.0, 1.0]
## «gira»: altura de las lineas sin girar, sentido de las notas del jugador y rebote al aterrizar.
var linea_y: float = 100.0
## Efectos ligeros (telefono): los mismos efectos, en su version economica.
var ligero: bool = false
## Modo fijo (parte de los efectos ligeros): el mar y el cielo se dibujan una vez y quedan como imagen.
## Color y contraste que suma el filtro de pantalla (version de PC). 1.0 era lo de antes; el usuario dijo que
## la imagen se veia opaca y deslavada.
const COLOR_FILTRO := 3.0
## Retoque de color por capa en modo fijo (lo que antes daba el filtro de pantalla). 1.0 es igual al filtro;
## el usuario lo pidio mas vivo porque la imagen se veia deslavada.
const RETOQUE_FIJO := 1.6
## El mar: MAR_FASES imagenes de una vuelta de sus olas (MAR_CICLO segundos), que se funden de dos en dos.
const MAR_FASES := 8
const MAR_CICLO := 5.0265
const MAR_ESCALA := 0.6
var mar_cuadros: Array[SubViewport] = []
var mar_materiales: Array[ShaderMaterial] = []
var mar_mezcla: ShaderMaterial
var mar_cola: Array[int] = []
var sol_fijo: float = -1.0
## Fondo plano (scripts/plano.gd): cielo, nubes, mar y edificios en una sola imagen ya compuesta en la Mac.
var fondo_plano: SilverPlano
## Material de las capas lisas (arena): lleva el retoque y, con el fondo plano, la vineta.
var material_liso: ShaderMaterial
var cuadro_haces: int = 0
## Modo fijo: el filtro de pantalla (lo mas pesado en el telefono, 12 ms por cuadro) solo se enciende para los
## efectos especiales. El giro y el acercamiento de siempre los hace la camara al dibujar, y la vineta es una
## imagen fija encima del escenario.
var filtro_fijo: bool = false
var vineta_fija: TextureRect
var lienzo_base: Transform2D
var lienzo_tocado: bool = false
## Prueba --filtro=sinbrillo: el filtro de pantalla sin su resplandor (para medir cuanto pesa).
var filtro_sin_brillo: bool = false
var filtro_quitado: bool = false
## Modo fijo: pantalla partida de la gravedad con la forma de la grieta ya dibujada (partida_fija.gdshader).
var material_partida: ShaderMaterial
var horno_grieta: SubViewport
var grieta_horneada := Vector3.ZERO
var filtro_prestado: Dictionary = {}
## Pausa (pedido del usuario): la cancion se detiene, pero el escenario y los personajes siguen en reposo y la camara
## los centra. «centrado» va de 0 a 1; «calma» son los milisegundos de mas que lleva el escenario por las pausas.
var en_reposo: bool = false
var centrado: float = 0.0
var centrado_meta: float = 0.0
var calma: float = 0.0
var baile_calma: float = 0.0
var camara_antes: Array = []
var abajo: bool = false
var baja_puesta: bool = false
var salto_sentido: float = -99999.0
var lado_puesto: float = -1.0

var canales: Dictionary = {}
## Linea de tiempo hecha en el Estudio: se suma encima de los eventos (scripts/linea.gd).
var linea_tiempo := SilverLinea.new()
var mezcla := SilverMezcla.new()
## Clips de imagen de la linea de tiempo; solo existe si la cancion trae alguno.
var imagenes: Node
## colores[hoja][lado * 4 + carril]: lado 0 es Silver y 1 es Boyfriend.
var colores: Dictionary = {}
var estrellita: Texture2D
var capa: CanvasLayer
var barra_arriba: ColorRect
var barra_abajo: ColorRect
var destello: ColorRect
var tiembla: float = 0.0
var fuerza_temblor: float = 0.0
## Tapas activas: clave "lado:direccion" -> {sprite, fin, lado, dir}
var tapas: Dictionary = {}
## Vibracion del telefono (pedido del usuario): un toque corto al acertar y un zumbido mientras se sostiene una larga.
var vibra: bool = Global.is_mobile and SilverMenus.vibracion()
var vibra_otra_vez: int = 0
## Android trata la vibracion normal de Godot como «vibracion al tocar» y la descarta si ese ajuste del telefono
## esta apagado (asi estaba el del usuario). Por eso se pide directo al sistema como vibracion de medios.
var vibra_lista: bool = false
var vibrador: Object
var vibra_efecto: Object
var vibra_uso: Object


func _vibrar(ms: int) -> void:
	if not vibra_lista:
		vibra_lista = true
		if Engine.has_singleton("AndroidRuntime"):
			var actividad: Object = Engine.get_singleton("AndroidRuntime").getActivity()
			var usos: Object = JavaClassWrapper.wrap("android.os.VibrationAttributes")
			vibra_efecto = JavaClassWrapper.wrap("android.os.VibrationEffect")
			if actividad and usos and vibra_efecto:
				vibrador = actividad.getSystemService("vibrator")
				# 19 = USAGE_MEDIA (Android 13 en adelante).
				vibra_uso = usos.createForUsage(19)
		print("VIBRA directo=%s" % (vibrador != null and vibra_uso != null))
	if vibrador and vibra_uso:
		vibrador.vibrate(vibra_efecto.createOneShot(ms, -1), vibra_uso)
	else:
		Input.vibrate_handheld(ms)


## Para revisar con --verifica que luz y sombras usan el cuadro que de verdad se dibuja.
var _usado: Dictionary = {}
var _malos: int = 0
var _vistos: int = 0
var plano_actual: float = 0.0
var segundos_actual: float = 0.0


func _ready() -> void:
	# Corre despues de que el juego mueve animaciones y camara.
	process_priority = 1000
	# Sombras, luz de lampara, reflejos, ojos y aura copian la pose de cada personaje al final del cuadro
	# (despues de que los personajes cambian de pose), no justo antes de dibujar: ahi el dibujo de la copia
	# cambiaba un cuadro despues que los datos de su sombreador y la copia se apagaba un instante en cada
	# cambio de pose (el reflejo y el aura parpadeaban).
	var tardio: Node = load("res://mods/vs_silver/scripts/tardio.gd").new()
	tardio.process_priority = 800
	tardio.hace = _antes_de_dibujar
	add_child(tardio)
	_armar_colores()


## La luz de la lampara y las sombras dependen del cuadro exacto de cada animacion: se calculan al final
## del cuadro (nodo «tardio»). Calculadas antes, usaban el cuadro anterior y parpadeaban al cambiar de cuadro.
func _antes_de_dibujar() -> void:
	if not is_instance_valid(game) or not is_instance_valid(stage):
		return
	# En la pausa el baile de reposo se reinicia AQUI, antes de calcular la luz y las sombras de este cuadro. Antes
	# se reiniciaba despues (en _mover_reposo) y por un cuadro Boyfriend salia con la luz de la pose anterior:
	# parpadeaba cada dos tiempos (reporte del usuario).
	if en_reposo:
		var antes := int(baile_calma)
		baile_calma += get_process_delta_time() / conductor.beat_delta
		if int(baile_calma) != antes:
			_bailar_calma(false)
	_mover_sombras(plano_actual)
	_luz_de_lampara(segundos_actual)
	if SilverMenus.args().has("--verifica"):
		for p: Dictionary in bordes:
			var d: AnimatedSprite2D = p["c"].sprite
			_vistos += 1
			if _usado.get(p["q"], "") != "%s:%d" % [d.animation, d.frame]:
				_malos += 1
		if _vistos % 900 == 0:
			print("VERIFICA atrasados=%d de %d" % [_malos, _vistos])


## Fluidez: cuanto falta para el siguiente cuadro de cada personaje, y donde esta ese cuadro en la hoja.
func _mezclar_cuadros() -> void:
	for p: Dictionary in bordes:
		var c: Character = p["c"]
		var dibujo := c.sprite as AnimatedSprite2D
		var m: ShaderMaterial = p["m"]
		if dibujo == null or not is_instance_valid(c):
			continue
		var cuadros := dibujo.sprite_frames
		var anim := dibujo.animation
		var total := cuadros.get_frame_count(anim)
		var sigue := dibujo.frame + 1
		if sigue >= total:
			sigue = 0 if cuadros.get_animation_loop(anim) else -1
		var actual := cuadros.get_frame_texture(anim, dibujo.frame) as AtlasTexture
		var proximo := cuadros.get_frame_texture(anim, sigue) as AtlasTexture if sigue >= 0 else null
		# Sin cuadro siguiente, detenido, o en otra hoja: se dibuja solo el actual.
		if actual == null or proximo == null or proximo.atlas != actual.atlas or not dibujo.is_playing():
			m.set_shader_parameter(&"u_mezcla", 0.0)
			continue
		m.set_shader_parameter(&"u_actual", Vector4(actual.region.position.x, actual.region.position.y, actual.margin.position.x, actual.margin.position.y))
		m.set_shader_parameter(&"u_siguiente", Vector4(proximo.region.position.x, proximo.region.position.y, proximo.margin.position.x, proximo.margin.position.y))
		m.set_shader_parameter(&"u_siguiente_tam", proximo.region.size)
		m.set_shader_parameter(&"u_mezcla", clampf(dibujo.frame_progress, 0.0, 1.0))


func _vec(hex: String) -> Vector3:
	var c := Color(hex)
	return Vector3(c.r, c.g, c.b)


## Calentamiento: cada sombreador que arranca escondido se dibuja una vez, en 2 px y detras del escenario,
## durante la cuenta. Asi la tarjeta de video lo prepara antes y no hay tiron la primera vez que sale el efecto.
func _calentar() -> void:
	var vistos := {}
	var horno := CanvasLayer.new()
	horno.layer = -128
	add_child(horno)
	var pila: Array[Node] = [get_tree().root]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		pila.append_array(n.get_children())
		# Los materiales de mezcla (suma de luz) cuentan por su tipo de mezcla; los sombreadores, uno por uno.
		var clave: Variant = null
		if n is CanvasItem and n.material is ShaderMaterial:
			clave = n.material
		elif n is CanvasItem and n.material is CanvasItemMaterial:
			clave = "mezcla%d" % (n.material as CanvasItemMaterial).blend_mode
		if clave != null and not vistos.has(clave) and not n.is_visible_in_tree():
			vistos[clave] = true
			var r := ColorRect.new()
			r.size = Vector2(2.0, 2.0)
			r.position = Vector2(2.0 + 3.0 * vistos.size(), 2.0)
			r.material = n.material
			horno.add_child(r)
		# Las particulas que aun no sueltan nada tambien se preparan: una copia de una sola particula.
		if n is GPUParticles2D and n.get_parent() != horno and (not n.emitting or not n.is_visible_in_tree()) and not vistos.has(n.process_material):
			vistos[n.process_material] = true
			var copia: GPUParticles2D = n.duplicate()
			copia.amount = 1
			copia.one_shot = false
			copia.visible = true
			copia.modulate.a = 0.02
			copia.position = Vector2(2.0 + 3.0 * vistos.size(), 8.0)
			horno.add_child(copia)
			copia.emitting = true
	if SilverMenus.args().has("--tiron"):
		print("CALENTADOS ", vistos.size())
	for i: int in 4:
		await get_tree().process_frame
	horno.queue_free()


## Telefono: el mundo (escenario, personajes y camara) se pinta en su propio lienzo a 720 lineas y se agranda
## suave; las notas, la interfaz y los menus siguen a la resolucion de la pantalla, nitidos. En el telefono
## medido (1080x2400) el escenario solo, sin ningun efecto, no pasaba de 34 cuadros a resolucion completa.
var mundo: SubViewport
var mundo_capa: CanvasLayer
var mundo_imagen: TextureRect


func _lineas_mundo() -> int:
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--mundo="):
			return int(argumento.trim_prefix("--mundo="))
	if Global.is_mobile:
		return SilverMenus.lineas_mundo_movil()
	return 0


func _mundo_aparte() -> void:
	var lineas := _lineas_mundo()
	if lineas <= 0:
		return
	var logico := get_viewport().get_visible_rect().size
	mundo_capa = CanvasLayer.new()
	mundo_capa.name = "MundoSilver"
	mundo_capa.layer = -1
	game.add_child(mundo_capa)
	game.move_child(mundo_capa, 0)
	mundo = SubViewport.new()
	# Siempre al tamano logico del juego (720 de alto): asi la camara y los efectos ven exactamente lo mismo
	# que sin lienzo aparte. Con otro tamano (size_2d_override) el render salia escalado y solo se veia la
	# esquina de arriba a la izquierda: la camara parecia corrida en el telefono.
	mundo.size = Vector2i(logico)
	mundo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mundo.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	mundo_capa.add_child(mundo)
	mundo_imagen = TextureRect.new()
	mundo_imagen.texture = mundo.get_texture()
	mundo_imagen.size = logico
	mundo_imagen.stretch_mode = TextureRect.STRETCH_SCALE
	mundo_imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mundo_imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mundo_imagen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mundo_capa.add_child(mundo_imagen)
	# Al cambiar de padre la camara sale del arbol y se borra como «la camara del juego»: se vuelve a poner.
	var cam := FunkinCamera2D.instance
	for nombre: String in ["StageParent", "CharactersParent", "Camera2D"]:
		var n: Node = game.get_node_or_null(nombre)
		if n:
			n.reparent(mundo, false)
	if is_instance_valid(cam):
		FunkinCamera2D.instance = cam
		cam.make_current()
	if SilverMenus.args().has("--camara"):
		get_tree().create_timer(2.5).timeout.connect(func() -> void:
			print("MUNDO size=%s visible=%s canvas=%s global=%s tex=%s rect=%s escala=%s" % [mundo.size, mundo.get_visible_rect().size, mundo.canvas_transform, mundo.global_canvas_transform, mundo.get_texture().get_size(), mundo_imagen.size, mundo_imagen.scale]))
	if SilverMenus.args().has("--hijos"):
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			for h: Node in game.get_children():
				print("HIJO ", h.name, " ", h.get_class(), " ", h.get_child_count())
			for h: Node in get_children():
				print("PROPIO ", h.name, " ", h.get_class()))


## Telefono: el mar, el cielo y los edificios no se pintan en la parte que siempre queda tapada por la arena
## (o por el mar, en el caso del cielo). Medido en el telefono, el mar y las ventanas eran lo mas pesado
## porque su sombreador corria tambien sobre pixeles que nadie ve. Se deja un margen de 140 px por los
## pequenos corrimientos de la camara. La imagen que se ve no cambia.
const RECORTE := {
	"silver_sunset": {"Mar": 793, "Edificios": 1452, "Cielo": 1267},
	"silver_nightfall": {"Mar": 958, "Edificios": 1452, "Cielo": 1266},
}


## Solo en la compilacion de Android: el cielo, las nubes y el mar originales vienen achicados, porque en el
## telefono el fondo plano los reemplaza y ya no se pintan (solo se usan sus medidas para acomodar el sol, los
## rayos y el barandal). La lista con sus medidas reales la escribe herramientas/texturas_movil.py; aqui cada
## capa se agranda lo que le falta, asi todo lo que se calcula con su tamano sale igual.
func _compensar_texturas() -> void:
	const LISTA := "res://mods/vs_silver/texturas_movil.json"
	if not is_instance_valid(stage) or not FileAccess.file_exists(LISTA):
		return
	var medidas: Variant = JSON.parse_string(FileAccess.get_file_as_string(LISTA))
	if not medidas is Dictionary:
		return
	for capa: String in ["Cielo", "Nubes", "Mar"]:
		var s: Sprite2D = stage.get_node_or_null(NodePath(capa + "/Sprite"))
		if s == null or s.texture == null:
			continue
		var real: Variant = medidas.get(s.texture.resource_path)
		if real is Array and real.size() == 2:
			s.scale *= Vector2(float(real[0]), float(real[1])) / s.texture.get_size()


## Modo fijo (telefono y «Efectos ligeros»; pedido del usuario): el mar deja de calcular sus olas en cada cuadro
## y el cielo sus estrellas; se dibujan una vez y quedan como imagen. Medido en el telefono, el mar solo costaba
## 8 ms por cuadro. Si la luz del sol cambia (eclipse, noche), el mar se vuelve a dibujar con la luz nueva.
func _fijar_efectos() -> void:
	# El destello de lente se pinta solo donde hay luz. Prueba: --lente-entera deja la pieza grande, para comparar.
	if lente and material_lente and not SilverMenus.args().has("--lente-entera"):
		# La pieza grande deja de pintarse (medida cero) y su hija pinta solo donde cae cada luz.
		lente.size = Vector2.ZERO
		lente_piezas = Polygon2D.new()
		var blanco := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		blanco.fill(Color.WHITE)
		lente_piezas.texture = ImageTexture.create_from_image(blanco)
		lente_piezas.material = material_lente
		lente.add_child(lente_piezas)
	if material_madera:
		material_madera.set_shader_parameter(&"u_ligero", 1.0)
	# Si el escenario ya trae su fondo plano compuesto, el mar no se dibuja aqui. Pruebas: --sin-plano lo ignora y
	# --hornear-plano lo compone y lo guarda (solo en la computadora).
	var hornea := SilverMenus.args().has("--hornear-plano")
	var con_plano := is_instance_valid(stage) and SilverPlano.hay(self) and not hornea and not SilverMenus.args().has("--sin-plano")
	if not con_plano and mar and agua and mar.material == agua and mar.texture:
		# Las olas se dibujan en MAR_FASES momentos de una vuelta (mismo sombreador del mar) y despues el mar
		# solo funde dos de esas imagenes. Se dibuja la franja con agua, del horizonte para abajo.
		var medida := mar.texture.get_size()
		var y0 := floorf(((0.26 if noche else 0.235) - 0.012) * medida.y)
		var y1 := mar.region_rect.end.y if mar.region_enabled else medida.y
		for k: int in MAR_FASES:
			var m: ShaderMaterial = agua.duplicate()
			m.set_shader_parameter(&"uTiempo", MAR_CICLO * k / MAR_FASES)
			m.set_shader_parameter(&"uTiempoLento", 0.0)
			m.set_shader_parameter(&"uPrisa2", 1.25)
			var lienzo := SubViewport.new()
			lienzo.size = Vector2i(ceili(medida.x * MAR_ESCALA), ceili((y1 - y0) * MAR_ESCALA))
			lienzo.transparent_bg = true
			lienzo.disable_3d = true
			lienzo.render_target_update_mode = SubViewport.UPDATE_DISABLED
			add_child(lienzo)
			var copia := Sprite2D.new()
			copia.texture = mar.texture
			copia.centered = false
			copia.region_enabled = true
			copia.region_rect = Rect2(0.0, y0, medida.x, y1 - y0)
			copia.scale = Vector2(MAR_ESCALA, MAR_ESCALA)
			copia.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			copia.material = m
			lienzo.add_child(copia)
			mar_cuadros.push_back(lienzo)
			mar_materiales.push_back(m)
		mar_mezcla = ShaderMaterial.new()
		mar_mezcla.shader = load("res://mods/vs_silver/shaders/mar_fijo.gdshader")
		mar_mezcla.set_shader_parameter(&"u_franja", Vector2(y0 / medida.y, y1 / medida.y))
		mar.material = mar_mezcla
	if cielo and estrellas and cielo.material == estrellas and cielo.texture:
		if noche:
			estrellas.set_shader_parameter(&"u_tiempo", 1.0)
			SilverFijo.sprite(cielo, self)
		else:
			# De dia las estrellas no se ven: el cielo va sin sombreador.
			cielo.material = null
		estrellas = null
	# Color y contraste: cada capa y cada personaje se retocan al dibujarse (retoque.gdshaderinc).
	var fuerza := RETOQUE_FIJO
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--retoque="):
			fuerza = float(argumento.trim_prefix("--retoque="))
	var liso := ShaderMaterial.new()
	liso.shader = load("res://mods/vs_silver/shaders/retoque.gdshader")
	liso.set_shader_parameter(&"u_retoque", fuerza)
	material_liso = liso
	for capa_lisa: String in ["Cielo", "Nubes", "Arena"]:
		var s: Sprite2D = stage.get_node_or_null(NodePath(capa_lisa + "/Sprite")) if is_instance_valid(stage) else null
		if s and s.material == null:
			s.material = liso
	for m: ShaderMaterial in [mar_mezcla, material_madera, ciudad_luz]:
		if m:
			m.set_shader_parameter(&"u_retoque", fuerza)
	for p: Dictionary in bordes:
		(p["m"] as ShaderMaterial).set_shader_parameter(&"u_retoque", fuerza)
	# Prueba: --sin-precalentar deja que cada sombreador se arme la primera vez que se pinta, como antes.
	if not SilverMenus.args().has("--sin-precalentar"):
		SilverFijo.precalentar(self)
	if con_plano and mar:
		fondo_plano = SilverPlano.new()
		if not fondo_plano.armar(self):
			fondo_plano = null
	elif hornea and mar_mezcla:
		# Espera a que las olas esten dibujadas y la camara quieta.
		get_tree().create_timer(4.0).timeout.connect(SilverPlano.hornear.bind(self))


func _recortar_capas() -> void:
	if not is_instance_valid(stage):
		return
	var filas: Dictionary = RECORTE.get(String(stage.name).to_snake_case(), RECORTE.get(_nombre_escenario(), {}))
	for capa: String in filas:
		var s: Sprite2D = stage.get_node_or_null(NodePath(capa + "/Sprite"))
		if s == null or s.texture == null:
			continue
		s.region_enabled = true
		s.region_rect = Rect2(0.0, 0.0, s.texture.get_width(), minf(float(filas[capa]), s.texture.get_height()))


func _nombre_escenario() -> String:
	var ruta: String = stage.scene_file_path
	return ruta.get_base_dir().get_file()


func _armar_colores() -> void:
	estrellita = load(ESTILO + "/estrellita.png")
	noche = String(Game.load_settings[&"song_name"]) in ["spatial_power", "endless_encore_remix"]
	var luz := Vector3(1.10, 0.80, 1.08) if noche else Vector3(1.16, 0.97, 0.76)
	for hoja: String in HOJAS:
		var juego: Array[ShaderMaterial] = []
		for paleta: Array in [PALETA_SILVER, PALETA_BF]:
			for c: Array in paleta:
				var m := ShaderMaterial.new()
				m.shader = load("res://mods/vs_silver/shaders/%s.gdshader" % ("nota_suma" if hoja == "rombo" else "nota"))
				m.set_shader_parameter(&"u_arriba", _vec(c[0]))
				m.set_shader_parameter(&"u_medio", _vec(c[1]))
				m.set_shader_parameter(&"u_abajo", _vec(c[2]))
				m.set_shader_parameter(&"u_medida", Vector2(HOJAS[hoja][0], HOJAS[hoja][1]))
				m.set_shader_parameter(&"u_modo", HOJAS[hoja][2])
				m.set_shader_parameter(&"u_luz", luz)
				juego.push_back(m)
		colores[hoja] = juego


func _linea(lado: int) -> Strumline2D:
	if hud == null:
		return null
	return hud.opponent_renderer if lado == 0 else hud.player_renderer


## Grados que suma la vuelta: se ladea tantito al reves, da los 360 cada vez mas rapido y en el golpe frena en seco
## con un rebote. Los colores separados, los trazos y el destello van en luz.gdshader.
func _girar_vuelta(t: float) -> float:
	vuelta = 0.0
	if not VUELTA.has(cancion):
		return 0.0
	var de: Vector2 = VUELTA[cancion]
	if t < de.x - 260.0 or t > de.y + 900.0:
		return 0.0
	var toma_vuelo := -9.0 * smoothstep(-260.0, 0.0, t - de.x)
	if t >= de.y:
		var tras := (t - de.y) / 1000.0
		material_filtro.set_shader_parameter(&"u_vuelta", 0.0)
		material_filtro.set_shader_parameter(&"u_flash_entrada", 0.62 * exp(-tras * 6.5) if tras < 0.85 else 0.0)
		vuelta = 0.10 * exp(-tras * 5.0)
		return 6.0 * sin(tras * 19.0) * exp(-tras * 5.5)
	var p := clampf((t - de.x) / (de.y - de.x), 0.0, 1.0)
	material_filtro.set_shader_parameter(&"u_vuelta", sin(p * PI / 2.0) if p > 0.0 else 0.0)
	# Acercada pareja que tapa las esquinas durante todo el giro.
	vuelta = 1.02 * smoothstep(0.0, 0.30, p) * (1.0 - smoothstep(0.93, 1.0, p)) + 0.24 * smoothstep(-260.0, 0.0, t - de.x) * (1.0 - smoothstep(0.0, 0.3, p))
	return lerpf(toma_vuelo, 360.0, 1.0 - cos(p * PI / 2.0))


## Solo los ojos: los tres centrados y la camara acercandose despacio; ya no se va con quien canta.
func _acercar_ojos(t: float) -> void:
	ojos_solos = smoothstep(OJOS_DESDE, OJOS_DESDE + 1800.0, t) if cancion == "spatial_power" else 0.0
	if ojos_solos <= 0.0 or camera == null:
		return
	if not en_reposo:
		var medio := (player.global_position + opponent.global_position) / 2.0
		camera.position_target = Vector2(medio.x, player.global_position.y - 330.0)
	var cerca := OJOS_ZOOM * (1.0 + 0.10 * smoothstep(OJOS_DESDE + 1800.0, 183000.0, t))
	camera.zoom = camera.zoom_target * lerpf(1.0, cerca, ojos_solos * (1.0 - centrado))
	camera.force_update_scroll()


func _llevar_ritmo(t: float) -> void:
	bum = 0.0
	if trance <= 0.0:
		flota = 0.0
		sube = 0.0
		return
	for g: Vector2 in GOLPES_TRANCE:
		if t >= g.x and t < g.x + 900.0:
			bum = maxf(bum, g.y * exp(-(t - g.x) / 190.0))
	flota = smoothstep(86600.0, 88200.0, t) * (1.0 - smoothstep(96900.0, 97450.0, t))
	respira = 0.5 - 0.5 * cos((t - 87000.0) / 1500.0 * TAU)
	sube = smoothstep(94500.0, 97300.0, t) * (1.0 - smoothstep(97440.0, 97480.0, t))


## Trance del 1:24: la camara se acerca sin dejar de seguir a quien canta.
func _acercar_trance(t: float) -> void:
	if trance <= 0.0 or camera == null:
		return
	if not en_reposo and trance > 0.99:
		# Los dos en cuadro, un poco hacia quien canta.
		var medio := (player.global_position + opponent.global_position) / 2.0
		camera.position_target = Vector2(medio.x + (70.0 if quien == 0 else -70.0), player.global_position.y - 285.0)
	# Flotando se acerca poco a poco, en la subida aprieta y cada golpe de bajo da un empujon.
	var cerca := TRANCE_ZOOM + 0.05 * flota * respira + 0.20 * sube + 0.15 * bum
	camera.zoom = camera.zoom_target * lerpf(1.0, cerca, trance * (1.0 - centrado))
	camera.force_update_scroll()
	if en_reposo or filtro_fijo:
		return
	# Cada golpe fuerte abre ademas una onda en la imagen.
	for g: Vector2 in GOLPES_TRANCE:
		if g.y > 0.9 and t >= g.x and t < g.x + 1000.0:
			material_filtro.set_shader_parameter(&"u_choque", (t - g.x) / 1000.0)
			material_filtro.set_shader_parameter(&"u_choque_fuerza", 0.75 * (1.0 - smoothstep(600.0, 1000.0, t - g.x)))
			material_filtro.set_shader_parameter(&"u_tipo", 0.0)
	material_filtro.set_shader_parameter(&"u_prisma", maxf(0.26 * sube, 0.30 * bum) * trance)


func _armar_brillos(linea: Strumline2D) -> void:
	var degradado := Gradient.new()
	degradado.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.32), Color(1, 1, 1, 0)])
	degradado.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	var luz := GradientTexture2D.new()
	luz.gradient = degradado
	luz.fill = GradientTexture2D.FILL_RADIAL
	luz.fill_from = Vector2(0.5, 0.5)
	luz.fill_to = Vector2(0.5, 0.0)
	luz.width = 128
	luz.height = 128
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i: int in mini(4, linea.receptors.size()):
		var s := Sprite2D.new()
		s.texture = luz
		s.material = suma
		s.show_behind_parent = true
		s.visible = false
		linea.receptors[i].add_child(s)
		linea.receptors[i].move_child(s, 0)
		brillos.push_back(s)


func _brillar_receptores(t: float, delta: float) -> void:
	var linea := _linea(0)
	if linea == null or cancion != "spatial_power":
		return
	if brillos.is_empty():
		_armar_brillos(linea)
	for i: int in brillos.size():
		var antes := toque[i]
		var larga: Dictionary = tapas.get("opponent:%d" % i, {})
		toque[i] = maxf(0.8 if not larga.is_empty() and larga["viva"] and t < float(larga["fin"]) * 1000.0 else 0.0, antes - delta * 3.2)
		if antes <= 0.0 and toque[i] <= 0.0:
			continue
		var k := toque[i] * toque[i] * (3.0 - 2.0 * toque[i])
		colores["receptor"][i].set_shader_parameter(&"u_toque", k)
		brillos[i].visible = k > 0.01
		brillos[i].scale = Vector2.ONE * (1.75 + 0.35 * k)
		brillos[i].modulate = Color(k, k, k) if paleta_flechas == 1 else Color(0.45 * k, 0.72 * k, k)


func _pintar_receptores() -> void:
	for lado: int in 2:
		var linea := _linea(lado)
		if linea == null:
			continue
		for c: int in mini(4, linea.receptors.size()):
			var r: Receptor2D = linea.receptors[c]
			if r.sprite:
				r.sprite.material = colores["receptor"][lado * 4 + c]
			if r.splash:
				r.splash.material = colores["rombo"][lado * 4 + c]


func _on_note_spawned(note: Note2D, strumline_key: StringName) -> void:
	if not is_instance_valid(note.data):
		return
	var k := (1 if strumline_key == &"player" else 0) * 4 + note.data.direction % 4
	if note.animated_node is CanvasItem:
		note.animated_node.material = colores["nota"][k]
		# Recuadro de la nota en la hoja, para que el desenfoque de movimiento no tome a la vecina.
		var dibujo := note.animated_node as AnimatedSprite2D
		if dibujo and dibujo.sprite_frames:
			var cuadro := dibujo.sprite_frames.get_frame_texture(dibujo.animation, dibujo.frame) as AtlasTexture
			if cuadro:
				var total := cuadro.atlas.get_size()
				colores["nota"][k].set_shader_parameter(&"u_region", Vector4(cuadro.region.position.x / total.x, cuadro.region.position.y / total.y, cuadro.region.end.x / total.x, cuadro.region.end.y / total.y))
				alto_hoja_notas = total.y
				escala_nota = absf(dibujo.scale.y)
	note.hold_rect.material = colores["cola"][k]
	note.hold_tail.material = colores["cola"][k]
	# Pedido del usuario: en Spatial Power las notas de Silver van 50 % mas traslucidas.
	if cancion == "spatial_power" and strumline_key != &"player":
		note.modulate.a = 0.5


func _ready_post() -> void:
	_mundo_aparte()
	# Al perder sale la pantalla de derrota del mod.
	var puntos_juego: RatingManager = get_tree().get_first_node_in_group(&"RatingManager")
	racha = puntos_juego
	SilverMenus.ultimo_fallo = &""
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--racha="):
			racha_prueba = int(argumento.trim_prefix("--racha="))
	if puntos_juego:
		puntos_juego.gameover_file_path = "res://mods/vs_silver/menus/derrota.tscn"
	_pintar_receptores()
	# Estudio: si hay eventos o un escenario guardados para esta cancion, van encima de los de fabrica.
	SilverEstudio.aplicar_eventos(game.chart, String(Game.load_settings[&"song_name"]))
	if is_instance_valid(stage):
		var movidos := SilverEstudio.aplicar_escenario(stage, stage.scene_file_path.get_base_dir().get_file())
		for par: Array in [["PlayerSpawn", player], ["OpponentSpawn", opponent], ["SpectatorSpawn", spectator]]:
			if movidos.has(par[0]) and is_instance_valid(par[1]):
				(par[1] as Node2D).position += movidos[par[0]]
	_leer_eventos()
	linea_tiempo.guion = self
	linea_tiempo.cargar(String(Game.load_settings[&"song_name"]))
	abajo = SaveData.get_save_value(&"core", "downscroll", false)
	linea_y = 620.0 if abajo else 100.0
	baja_puesta = abajo
	_preparar_giros()
	_armar_luz()
	fondos = load("res://mods/vs_silver/scripts/fondos.gd").new()
	add_child(fondos)
	fondos.armar(self)
	entrada = load("res://mods/vs_silver/scripts/entrada.gd").new()
	add_child(entrada)
	entrada.armar(self)
	espacial = load("res://mods/vs_silver/scripts/espacial.gd").new()
	add_child(espacial)
	espacial.armar(self)
	gravedad = load("res://mods/vs_silver/scripts/gravedad.gd").new()
	add_child(gravedad)
	gravedad.armar(self)
	_buscar_silencios()
	_armar_camara_galaxia()
	_cargar_pulso()
	if canales.has("blanco") or cancion == CANCION_RECUERDO:
		var capa_gris := CanvasLayer.new()
		capa_gris.layer = game.hud_layer.layer + 5
		game.add_child(capa_gris)
		sin_color = ColorRect.new()
		sin_color.size = Vector2(1280.0, 720.0)
		sin_color.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mg := ShaderMaterial.new()
		mg.shader = load("res://mods/vs_silver/shaders/sin_color.gdshader")
		sin_color.material = mg
		sin_color.visible = false
		capa_gris.add_child(sin_color)
	cancion = String(Game.load_settings[&"song_name"])
	game.song_player.volume_db = SilverMezcla.ganancia(cancion)
	mezcla.armar(self, cancion)
	tree_exiting.connect(mezcla.soltar)
	_poner_imagenes()
	if LIQUIDO.has(cancion):
		_armar_liquido()
	_armar_titulo()
	_armar_fantasmas()
	# Al terminar la ultima cancion de la historia se abre el juego libre.
	if game.has_signal(&"song_finished"):
		game.song_finished.connect(func() -> void:
			if String(Game.load_settings.get(&"mode_name", "")) == "Story Mode" and (Game.load_settings[&"playlist"] as Array).is_empty():
				SilverMenus.guardar("progreso", "historia_terminada", true))
	# «Efectos ligeros» (por defecto en el telefono; se cambia en Configuracion > Video): no quita ningun
	# efecto, usa sus versiones economicas. El mar calcula dos olas en vez de cuatro, el resplandor de pantalla
	# toma cuatro muestras en vez de doce y el rocio suelta la mitad de gotas. Sombras, ventanas, lente y rayos
	# quedan igual.
	ligero = SilverMenus.efectos_ligeros()
	if ligero:
		if agua:
			agua.set_shader_parameter(&"uLigero", 1.0)
		for particulas: GPUParticles2D in agua_particulas:
			particulas.amount = maxi(1, particulas.amount / 2)
	# Para medir: --sin=filtro,costa,personaje,barandal,lente quita ese efecto y deja ver cuanto pesa.
	for argumento: String in SilverMenus.args():
		if not argumento.begins_with("--sin="):
			continue
		var fuera := argumento.trim_prefix("--sin=").split(",")
		if "filtro" in fuera and filtro:
			filtro.visible = false
			filtro_quitado = true
		if "costa" in fuera:
			if mar:
				mar.material = null
			var edificios: Sprite2D = stage.get_node_or_null(^"Edificios/Sprite")
			if edificios:
				edificios.material = null
		if "personaje" in fuera:
			for p: Dictionary in bordes:
				p["c"].sprite.material = null
		if "barandal" in fuera and madera:
			madera.material = null
		if "lente" in fuera and lente:
			lente.get_parent().visible = false
			rayos.get_parent().visible = false
		if "haces" in fuera and haces:
			haces.get_parent().visible = false
		if "mar" in fuera and mar:
			mar.material = null
		if "particulas" in fuera:
			get_tree().create_timer(1.0).timeout.connect(func() -> void:
				for n: Node in get_tree().root.find_children("*", "GPUParticles2D", true, false):
					n.emitting = false
					n.visible = false
				for n: Node in get_tree().root.find_children("*", "CPUParticles2D", true, false):
					n.emitting = false)
		if "lienzos" in fuera:
			get_tree().create_timer(1.0).timeout.connect(func() -> void:
				for n: Node in get_tree().root.find_children("*", "SubViewport", true, false):
					if n != mundo:
						n.render_target_update_mode = SubViewport.UPDATE_DISABLED)
		if "gotas" in fuera:
			for particulas: GPUParticles2D in agua_particulas:
				particulas.queue_free()
			agua_particulas.clear()
	if canales.has("negro") and is_instance_valid(opponent):
		for p: Dictionary in bordes:
			if p["q"] == "dad":
				p["m"].set_shader_parameter(&"u_ojos", load("res://mods/vs_silver/fondos/ojos_silver_galaxia.png"))
	capa = CanvasLayer.new()
	capa.layer = game.hud_layer.layer - 1
	game.add_child(capa)
	# El filtro de la escena va primero: lee el juego ya dibujado; barras y destellos quedan encima.
	filtro = _liso(Color.WHITE)
	filtro.size = Vector2(1280.0, 720.0)
	material_filtro = ShaderMaterial.new()
	material_filtro.shader = load("res://mods/vs_silver/shaders/luz.gdshader")
	filtro.material = material_filtro
	material_filtro.set_shader_parameter(&"u_ligero", 1.0 if ligero else 0.0)
	var color_filtro := COLOR_FILTRO
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--color="):
			color_filtro = float(argumento.trim_prefix("--color="))
	material_filtro.set_shader_parameter(&"u_color", color_filtro)
	filtro_fijo = ligero and not SilverMenus.args().has("--sin-fijos") and not SilverMenus.args().has("--sin-filtro-fijo")
	if filtro_fijo:
		_armar_filtro_fijo()
	for lado: int in 2:
		var linea := _linea(lado)
		if linea == null:
			continue
		base_velocidad[lado] = linea.scroll_speed
		casa_x[lado] = linea.position.x
		if lado == 1:
			al_centro = 640.0 - linea.position.x
		for receptor: Receptor2D in linea.receptors:
			base_receptor[lado].push_back([receptor.position, receptor.sprite.scale if receptor.sprite else Vector2.ONE])
	barra_arriba = _liso(Color.BLACK)
	barra_abajo = _liso(Color.BLACK)
	filo_arriba = _liso(Color.WHITE)
	filo_abajo = _liso(Color.WHITE)
	destello = _liso(Color.WHITE)
	destello.modulate.a = 0.0
	destello.size = Vector2(1280.0, 720.0)
	get_tree().create_timer(0.4).timeout.connect(_calentar)
	# Entre canciones de la semana tambien sale la pantalla de carga (antes se pasaba directo y habia fallos
	# visuales al cambiar): en PC y en el telefono.
	Game.next_song_loader = SilverCarga.ir
	SilverCanal.uno().cancion_empezo.emit(cancion)
	if game.has_signal(&"song_finished"):
		game.song_finished.connect(func() -> void: SilverCanal.uno().cancion_termino.emit(cancion))
	# Juego automatico (cinco toques al album del juego libre): las notas del jugador se tocan solas.
	if SilverMenus.juego_automatico() and game.strumlines.has(&"player"):
		game.strumlines[&"player"].cpu = true
	# Telefono: el escenario se dibuja con sus versiones reducidas (mipmaps). Los fondos miden 4000 px y en la
	# pantalla del telefono salen a menos de la mitad: sin mipmaps la tarjeta lee la imagen entera por cada
	# pixel (lento) y los bordes salen dentados; con ellos lee la version del tamano justo, mas rapido y suave.
	if Global.is_mobile or SilverMenus.args().has("--mip"):
		if is_instance_valid(stage):
			stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Global.is_mobile or SilverMenus.args().has("--recorte"):
		_recortar_capas()
	if ligero and not SilverMenus.args().has("--sin-fijos"):
		_fijar_efectos()
	filtro_sin_brillo = SilverMenus.args().has("--filtro=sinbrillo")
	# El fondo de carril del motor, cuando esta en transparente total, se esconde en vez de pintarse.
	for lado: int in 2:
		var linea_fondo := _linea(lado)
		if linea_fondo and linea_fondo.underlay and linea_fondo.underlay.modulate.a * linea_fondo.underlay.self_modulate.a <= 0.002:
			linea_fondo.underlay.visible = false


## Modo fijo: la vineta ya dibujada (misma curva que la del filtro) y los avisos de antes y despues del dibujo.
func _armar_filtro_fijo() -> void:
	material_filtro.set_shader_parameter(&"u_fijo", 1.0)
	var imagen := Image.create(160, 90, false, Image.FORMAT_RGBA8)
	for y: int in 90:
		for x: int in 160:
			var c := Vector2((x + 0.5) / 160.0 - 0.5, ((y + 0.5) / 90.0 - 0.5) * 0.92)
			imagen.set_pixel(x, y, Color(0.0, 0.0, 0.0, smoothstep(0.28, 0.78, c.length())))
	vineta_fija = TextureRect.new()
	vineta_fija.texture = ImageTexture.create_from_image(imagen)
	vineta_fija.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vineta_fija.stretch_mode = TextureRect.STRETCH_SCALE
	vineta_fija.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	vineta_fija.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(vineta_fija)
	capa.move_child(vineta_fija, 0)
	_armar_partida_fija()
	RenderingServer.frame_pre_draw.connect(_fijo_antes)
	RenderingServer.frame_post_draw.connect(_fijo_despues)


## Modo fijo: en la gravedad de Spatial Power el filtro calculaba la grieta entera en cada cuadro (8 ms en el
## telefono). Aqui su forma se dibuja una vez en una imagen y un filtro minimo la usa. Prueba: --grieta-viva.
func _armar_partida_fija() -> void:
	if not canales.has("gravedad") or SilverMenus.args().has("--grieta-viva"):
		return
	horno_grieta = SubViewport.new()
	horno_grieta.disable_3d = true
	horno_grieta.transparent_bg = true
	horno_grieta.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(horno_grieta)
	var blanco := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	blanco.fill(Color.WHITE)
	var molde := Sprite2D.new()
	molde.texture = ImageTexture.create_from_image(blanco)
	molde.centered = false
	var m := ShaderMaterial.new()
	m.shader = load("res://mods/vs_silver/shaders/grieta_horno.gdshader")
	molde.material = m
	horno_grieta.add_child(molde)
	material_partida = ShaderMaterial.new()
	material_partida.shader = load("res://mods/vs_silver/shaders/partida_fija.gdshader")
	material_partida.set_shader_parameter(&"u_grieta", horno_grieta.get_texture())
	_cuidar_grieta()


## La imagen de la grieta se vuelve a dibujar solo si cambia la medida de la ventana.
func _cuidar_grieta() -> void:
	if horno_grieta == null:
		return
	var ventana := Vector2(get_window().size)
	var aspecto: float = get_viewport().get_visible_rect().size.x / 720.0
	var clave := Vector3(ventana.x, ventana.y, aspecto)
	if clave.is_equal_approx(grieta_horneada) or ventana.x < 8.0 or ventana.y < 8.0:
		return
	grieta_horneada = clave
	# La grieta, sus ramas y su halo caben en esta franja del centro.
	var medio: float = minf(0.5, 0.095 + 0.25 / aspecto)
	var franja := Vector2(0.5 - medio, 2.0 * medio)
	var medida := Vector2i(roundi(ventana.x * franja.y), roundi(ventana.y))
	horno_grieta.size = medida
	var molde := horno_grieta.get_child(0) as Sprite2D
	molde.scale = Vector2(medida)
	var m := molde.material as ShaderMaterial
	m.set_shader_parameter(&"u_aspecto", aspecto)
	m.set_shader_parameter(&"u_franja", franja)
	material_partida.set_shader_parameter(&"u_franja", franja)
	horno_grieta.render_target_update_mode = SubViewport.UPDATE_ONCE


## Justo antes de dibujar: lo que el filtro iba a girar, acercar y oscurecer en las orillas se pasa a la camara y
## a la vineta fija; el filtro queda encendido solo si en este cuadro hay un efecto especial que lo necesite.
func _fijo_antes() -> void:
	if not is_instance_valid(camera) or material_filtro == null or not is_instance_valid(filtro):
		return
	var m := material_filtro
	var giro: float = _valor(m, &"u_giro", 0.0)
	var acerca: float = _valor(m, &"u_acerca", 1.0)
	var vineta: float = _valor(m, &"u_vineta", 0.0)
	filtro_prestado = {&"u_giro": giro, &"u_acerca": acerca, &"u_vineta": vineta}
	m.set_shader_parameter(&"u_giro", 0.0)
	m.set_shader_parameter(&"u_acerca", 1.0)
	m.set_shader_parameter(&"u_vineta", 0.0)
	m.set_shader_parameter(&"u_brillo", 0.0)
	# Sin el filtro siempre encendido no hay prisma constante ni calor alrededor del aura.
	m.set_shader_parameter(&"u_prisma", 0.0)
	m.set_shader_parameter(&"u_deforma", 0.0)
	var impacto: Color = _valor(m, &"u_impacto", Color(0.0, 0.0, 0.0, 0.0))
	var onda: Vector3 = _valor(m, &"u_onda_entrada", Vector3.ZERO)
	# En el recuerdo en blanco y negro (sin tunel) la pieza de grises de encima ya quita el color de todo: el
	# filtro no hace falta ahi, y se ahorra su pase de pantalla.
	var mono: float = _valor(m, &"u_monocromo", 0.0)
	# Tambien en el viaje en blanco: ahi el filtro solo agregaba el estirado de tunel, y con el la pantalla se
	# leia y se pintaba entera dos veces por cuadro (medido en el telefono: 21 cuadros por segundo). Prueba: --con-tunel.
	var solo_grises: bool = mono > 0.0 and sin_color != null and sin_color.visible \
			and (_valor(m, &"u_tunel", 1.0) <= 0.0 or not SilverMenus.args().has("--con-tunel"))
	var especial: bool = _valor(m, &"u_glitch", 0.0) > 0.0 or _valor(m, &"u_choque", -1.0) >= 0.0 or impacto.a > 0.0 \
			or _valor(m, &"u_negro", 0.0) > 0.0 or (not solo_grises and (mono > 0.0 or _valor(m, &"u_enfoque", 0.0) > 0.0)) \
			or _valor(m, &"u_flash_entrada", 0.0) > 0.0 or onda.x > 0.0 or _valor(m, &"u_oscuro", 0.0) > 0.0 or _valor(m, &"u_peso", 0.0) > 0.0
	if not filtro_quitado:
		filtro.visible = especial
	# Pantalla partida: si en este cuadro no hay otro efecto de pantalla, la pinta el filtro minimo.
	var partida: float = _valor(m, &"u_partida", 0.0)
	var minimo: bool = material_partida != null and partida > 0.0 and mono <= 0.0 and onda.x <= 0.0 \
			and _valor(m, &"u_glitch", 0.0) <= 0.0 and _valor(m, &"u_choque", -1.0) < 0.0 and _valor(m, &"u_enfoque", 0.0) <= 0.0 \
			and _valor(m, &"u_oscuro", 0.0) <= 0.0 and _valor(m, &"u_vuelta", 0.0) <= 0.001
	if minimo:
		for clave: StringName in [&"u_tiempo", &"u_impacto", &"u_flash_entrada", &"u_negro", &"u_peso", &"u_peso_golpe", &"u_partida", &"u_lado_silver", &"u_lado_bf", &"u_tiembla_bf"]:
			var dato: Variant = m.get_shader_parameter(clave)
			if dato != null:
				material_partida.set_shader_parameter(clave, dato)
	var el_filtro: ShaderMaterial = material_partida if minimo else m
	if filtro.material != el_filtro:
		filtro.material = el_filtro
	vineta_fija.position = filtro.position
	vineta_fija.size = filtro.size
	# Con el fondo plano la vineta va dentro de las capas del escenario (una capa de pantalla menos); si otro fondo
	# tapa el escenario, vuelve la de encima. Prueba: --vineta-encima.
	var en_capas: bool = fondo_plano != null and material_madera != null and material_liso != null \
			and not (fondos != null and fondos.get(&"tapado") == true) and not SilverMenus.args().has("--vineta-encima")
	for m_capa: ShaderMaterial in [fondo_plano.material if fondo_plano else null, fondo_plano.material_madera if fondo_plano else null, material_liso, material_madera]:
		if m_capa:
			m_capa.set_shader_parameter(&"u_vineta", minf(1.0, vineta) if en_capas else 0.0)
	vineta_fija.visible = vineta > 0.01 and not en_capas
	vineta_fija.modulate.a = minf(1.0, vineta)
	var vista := camera.get_viewport()
	lienzo_base = vista.canvas_transform
	lienzo_tocado = true
	var centro := vista.get_visible_rect().size / 2.0
	var x := Transform2D(-giro, Vector2(acerca, acerca), 0.0, Vector2.ZERO)
	vista.canvas_transform = Transform2D(x.x, x.y, centro - x.basis_xform(centro)) * lienzo_base


## Ya dibujado: la camara vuelve a quedar como la dejo el juego, para que nada mas se entere del cambio.
func _fijo_despues() -> void:
	if lienzo_tocado and is_instance_valid(camera):
		lienzo_tocado = false
		camera.get_viewport().canvas_transform = lienzo_base
		# Se devuelven al filtro: en pausa nadie los calcula otra vez, y sin ellos la imagen perdia su acercamiento
		# y se asomaba la orilla del escenario.
		for clave: StringName in filtro_prestado:
			material_filtro.set_shader_parameter(clave, filtro_prestado[clave])


static func _valor(m: ShaderMaterial, nombre: StringName, si_falta: Variant) -> Variant:
	var v: Variant = m.get_shader_parameter(nombre)
	return si_falta if v == null else v


func _liso(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(r)
	return r


# ---------- Canales de eventos (igual que canal/rampa/ultimo del mod) ----------

static func curva(f: String, k: float) -> float:
	if k <= 0.0:
		return 0.0
	if k >= 1.0:
		return 1.0
	match f:
		"quadOut": return 1.0 - (1.0 - k) * (1.0 - k)
		"quadIn": return k * k
		"quadInOut": return 2.0 * k * k if k < 0.5 else 1.0 - 2.0 * (1.0 - k) * (1.0 - k)
		"sineInOut": return 0.5 - cos(k * PI) / 2.0
		"circOut": return sqrt(1.0 - (k - 1.0) * (k - 1.0))
		"circInOut": return (1.0 - sqrt(1.0 - 4.0 * k * k)) / 2.0 if k < 0.5 else (1.0 + sqrt(1.0 - (2.0 * k - 2.0) * (2.0 * k - 2.0))) / 2.0
		"expoOut": return 1.0 - pow(2.0, -10.0 * k)
	return k


func _leer_eventos() -> void:
	canales.clear()
	if not game.chart:
		return
	for e: EventData in game.chart.events:
		if e.name != &"Silver":
			continue
		var v: Dictionary = e.data.get(&"values", {})
		var nombre: String = v.get("n", "")
		if not canales.has(nombre):
			canales[nombre] = []
		var t := e.time * 1000.0
		var s: float = v.get("s", 0.0) if v.get("s") != null else 0.0
		# Lo que arranca puesto ya se ve desde el conteo.
		if t <= 1.0 and s <= 0.02 and nombre in ["barras", "eclipse", "sol", "acerca", "angulo"]:
			t = -60000.0
		canales[nombre].push_back({"t": t, "a": v.get("a"), "b": v.get("b"), "s": s, "f": v.get("f", "lineal"), "de": 0.0})


## Estudio de eventos: vuelve a leer los eventos del chart despues de un cambio hecho en vivo.
func recargar_eventos() -> void:
	_leer_eventos()
	_preparar_giros()
	_poner_imagenes()


func _poner_imagenes() -> void:
	if imagenes == null and (canales.has("imagen") or canales.has("imagen2") or canales.has("imagen3")):
		imagenes = load("res://mods/vs_silver/scripts/imagenes.gd").new()
		imagenes.guion = self
		add_child(imagenes)
	if imagenes:
		imagenes.cargar()


## Cada giro manda las flechas al otro lado; a media vuelta cambia el sentido de las notas y frena su caida.
func _preparar_giros() -> void:
	if not canales.has("gira"):
		return
	var lado := 0
	var freno: Array = []
	var sentido: Array = []
	var validos: Array = []
	for e: Dictionary in canales["gira"]:
		if e["b"] is String and e["b"] == "baja" and abajo:
			continue
		lado = 1 - lado
		e["a"] = lado
		e["f"] = "quadInOut"
		validos.push_back(e)
		freno.push_back({"t": e["t"], "a": 0.1, "b": null, "s": e["s"] / 2.0, "f": "lineal", "de": 0.0})
		freno.push_back({"t": e["t"] + e["s"] * 500.0, "a": 1.0, "b": null, "s": e["s"] / 2.0, "f": "lineal", "de": 0.0})
		sentido.push_back({"t": e["t"] + e["s"] * 500.0, "a": lado, "b": null, "s": 0.0, "f": "lineal", "de": 0.0})
	canales["gira"] = validos
	canales["freno"] = freno
	canales["sentido"] = sentido


func _en_curso(e: Dictionary, t: float) -> float:
	var k: float = (t - e["t"]) / (e["s"] * 1000.0) if e["s"] > 0.0 else 1.0
	return float(e["a"]) if k >= 1.0 else e["de"] + (float(e["a"]) - e["de"]) * curva(e["f"], k)


## Valor en el tiempo t (ms) de un canal numerico que va cambiando de destino.
func rampa(nombre: String, t: float, inicial: float) -> float:
	var lista: Array = canales.get(nombre, [])
	var valor := inicial
	var actual: Dictionary = {}
	for e: Dictionary in lista:
		if e["t"] > t:
			break
		if not actual.is_empty():
			valor = _en_curso(actual, e["t"])
		e["de"] = valor
		actual = e
	return inicial if actual.is_empty() else _en_curso(actual, t)


# ---------- Eventos de un solo golpe ----------

func _on_event_hit(event: EventData) -> void:
	if String(event.name).to_lower() == "camera pan":
		quien = 0 if event.data.get(&"side") == &"player" else 1
		return
	if event.name != &"Silver":
		return
	var v: Dictionary = event.data.get(&"values", {})
	# Tuberia: cada efecto del chart se avisa por el canal (el monitor lo anota para el registro de bajones).
	SilverCanal.uno().efecto.emit(String(v.get("n", "")), v.get("a", null))
	match v.get("n", ""):
		"golpe":
			if camera and camera.zoom.x < 1.35:
				camera.zoom += Vector2.ONE * float(v.get("a", 0.0))
				if hud is Control:
					hud.scale += Vector2.ONE * float(v.get("b", 0.0))
		"flash":
			flash = 1.0
		"impacto":
			# Silver descarga su poder: Boyfriend lo esquiva, cada vez hacia un lado distinto.
			if cancion == "spatial_power":
				esquiva = (esquiva + 1) % ESQUIVAS.size()
				_gesto(player, ESQUIVAS[esquiva])
			tiembla = 0.5
			fuerza_temblor = 0.016


func _process(delta: float) -> void:
	if not is_instance_valid(game) or capa == null or not is_instance_valid(conductor):
		return
	var t := conductor.time * 1000.0
	trance = smoothstep(TRANCE_DESDE, TRANCE_DESDE + 450.0, t) * (1.0 - smoothstep(TRANCE_HASTA, TRANCE_HASTA + 350.0, t)) if cancion == "spatial_power" else 0.0
	_llevar_ritmo(t)
	_cuidar_grieta()
	if en_reposo:
		_mover_reposo(t, delta)
		return
	centrado = maxf(0.0, centrado - delta * 3.0)

	# En la galaxia siempre hay unas franjas delgadas.
	var franja := maxf(rampa("barras", t, 0.0), 38.0 * (rampa("negro", t, 0.0) * (1.0 - rampa("blanco", t, 0.0)) if ultimo("luz", t).is_empty() else 0.0))
	# Nota del usuario (1:25): en la aurora de Chaotic Zone no hay franjas negras cortando la escena.
	if cancion == "chaotic_zone":
		var aurora := ultimo("luz", t)
		if not aurora.is_empty() and int(aurora["a"]) >= 0:
			franja = 0.0
	# «borde»: las franjas pegan un rebote y se van.
	var eb := ultimo("borde", t)
	if not eb.is_empty() and eb["s"] > 0.0:
		franja = maxf(franja, float(eb["a"]) * (1.0 - curva("expoOut", (t - eb["t"]) / (eb["s"] * 1000.0))))
	# «destello»: un blanco que se apaga solo; «flash» es el mismo blanco, de golpe.
	var ed := ultimo("destello", t)
	var blanco: float = 0.0 if ed.is_empty() or ed["s"] <= 0.0 else float(ed["a"]) * maxf(0.0, 1.0 - (t - ed["t"]) / (ed["s"] * 1000.0))
	flash = maxf(0.0, flash - delta * 2.0)
	destello.modulate.a = maxf(blanco, flash)
	# Intro de Chaotic Zone: manda sobre las franjas, apaga el destello de pantalla y pone la linea blanca de cine.
	entrada.mover(t)
	var cine := 0.0
	if entrada.activa:
		franja = entrada.franja
		cine = entrada.cine
		destello.modulate.a = 0.0
		# Pedido de Damon: en la intro la camara enfoca a Boyfriend mientras aparece (el chart la mandaba con Silver).
		if entrada.foco >= 0:
			quien = entrada.foco
	# Pedido de Damon: al terminar de irse las franjas la camara se deforma un poco. No cuenta la intro (arranque)
	# ni cuando se quitan de golpe (aurora de Chaotic Zone): solo cuando se van retirando hasta cerrarse.
	if entrada.activa:
		hubo_franjas = false
	elif franja > 2.0:
		hubo_franjas = true
	elif franja <= 0.0 and hubo_franjas:
		hubo_franjas = false
		if franja_antes < 15.0:
			fin_franjas = t
	franja_antes = franja
	# Lo invisible no se dibuja: un blanco transparente a pantalla completa tambien le cuesta a la tarjeta.
	destello.visible = destello.modulate.a > 0.002
	filo_arriba.visible = cine > 0.0
	filo_abajo.visible = cine > 0.0
	filo_arriba.modulate.a = cine
	filo_abajo.modulate.a = cine
	filo_arriba.size = Vector2(1280.0, 3.0)
	filo_abajo.size = Vector2(1280.0, 3.0)
	filo_arriba.position.y = franja
	filo_abajo.position.y = 720.0 - franja - 3.0
	barra_arriba.size = Vector2(1280.0, franja)
	barra_abajo.size = Vector2(1280.0, franja)
	barra_abajo.position.y = 720.0 - franja
	# Pantalla ancha (telefono): la capa va centrada; filtro, franjas y destello se alargan hasta las orillas.
	var lados := maxf(0.0, (get_viewport().get_visible_rect().size.x - 1280.0) / 2.0)
	for r: ColorRect in [filtro, destello, barra_arriba, barra_abajo, filo_arriba, filo_abajo]:
		r.position.x = -lados
		r.size.x = 1280.0 + 2.0 * lados
	# Con barras de cine el marcador (vida, fallos, puntos y tiempo) se esconde, como en el mod.
	var marcador: Node = hud.get_node_or_null(^"Silver") if hud else null
	if marcador:
		marcador.cine_meta = 0.0 if franja > 2.0 else 1.0

	if camera:
		if tiembla > 0.0:
			tiembla -= delta
			camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * fuerza_temblor * 1280.0 / camera.zoom.x
		else:
			camera.offset = Vector2.ZERO
	# El degradado de las notas respira y cada dos pulsos un destello recorre los receptores.
	for m: ShaderMaterial in colores["nota"]:
		m.set_shader_parameter(&"u_tiempo", t / 1000.0)
	var pulso := fmod(conductor.beat, 2.0) if t >= 0.0 else -1.0
	for c: int in 8:
		var va := (pulso - (c % 4) * 0.14) / 0.7 if pulso >= 0.0 else -1.0
		colores["receptor"][c].set_shader_parameter(&"u_destello", va)
	kn = rampa("negro", t, 0.0)
	kb = rampa("blanco", t, 0.0)
	# Pedido del usuario: un tramo callado, con la voz encajonada, no es el viaje en blanco sino
	# el mismo escenario en blanco y negro con vineta de foco sobre quien canta.
	recuerdo = 0.0
	if cancion == CANCION_RECUERDO:
		recuerdo = curva("sineInOut", (t - RECUERDO_DESDE) / 800.0) * (1.0 - curva("sineInOut", (t - RECUERDO_HASTA) / 1000.0))
	var el := ultimo("luz", t)
	luz_color = -1 if el.is_empty() or el["a"] == null else int(el["a"])
	_mover_luz(t, delta)
	if fondos:
		fondos.mover(t, delta, kn, kb, luz_color)
	_pintar_personajes(t)
	_pintar_flechas(delta)
	espacial.mover(t, delta)
	_mover_presencia(t)
	_mover_filtro(t, delta)
	gravedad.mover(t, delta)
	_mover_animos(t)
	_leer_pulso(t, delta)
	_mover_flechas(t)
	_efecto_de_cancion(t)
	_mover_carriles(t, delta)
	_mover_titulo(t)
	_seguir_cantante(t)
	_mover_foco(t, delta)
	gravedad.partir(t)
	if ritmo_espacial:
		ritmo_espacial.mover(t, delta)
	_acercar_trance(t)
	_acercar_ojos(t)
	_brillar_receptores(t, delta)
	for lado: int in 2:
		if por_cantar[lado]:
			_dejar_fantasma(lado)
	_mover_final(t)
	if hud is CanvasItem and (canales.has("telonHud") or entrada.hay):
		hud.modulate.a = rampa("telonHud", t, 1.0) * (entrada.hud_alfa if entrada.hay else 1.0)
	elif hud is CanvasItem and espacial.hay:
		hud.modulate.a = espacial.interfaz
	linea_tiempo.mover(t / 1000.0)
	mezcla.mover(t / 1000.0, delta)
	if imagenes:
		imagenes.mover(t / 1000.0)
	_mover_tapas()


# ---------- Tapas de las notas largas ----------

## La pausa lo enciende al abrirse y lo apaga al cerrarse. Las notas y la interfaz siguen detenidas.
func reposar(si: bool) -> void:
	if si == en_reposo or not is_instance_valid(stage) or camera == null:
		return
	en_reposo = si
	centrado_meta = 1.0 if si else 0.0
	baile_calma = 0.0
	var modo := Node.PROCESS_MODE_ALWAYS if si else Node.PROCESS_MODE_INHERIT
	for n: Node in [self, stage, camera, opponent, player, spectator]:
		if is_instance_valid(n):
			n.process_mode = modo
	# Las flechas de Silver pueden estar dentro del escenario (detras de su cabeza): esas si se detienen.
	var rival := _linea(0)
	if rival:
		rival.process_mode = Node.PROCESS_MODE_DISABLED if si else Node.PROCESS_MODE_INHERIT
	if si:
		camara_antes = [camera.position_target, camera.zoom_target]
		_bailar_calma(true)
		_antes_de_dibujar()
	elif not camara_antes.is_empty():
		_soltar_camara()


## La cuenta de regreso empezo: la camara vuelve a donde estaba antes de la pausa.
func soltar_reposo() -> void:
	centrado_meta = 0.0
	if not camara_antes.is_empty():
		_soltar_camara()


func _soltar_camara() -> void:
	camera.position_target = camara_antes[0]
	camera.zoom_target = camara_antes[1]
	camara_antes = []


func _bailar_calma(de_golpe: bool) -> void:
	for c: Character in [opponent, player, spectator]:
		if is_instance_valid(c) and not c.dance_steps.is_empty():
			c.play_anim(c.dance_steps[int(baile_calma) % c.dance_steps.size()], de_golpe, true)
			c.in_special_anim = false
			# La pose nueva se aplica ya, para que la luz y las sombras de este mismo cuadro se calculen con ella.
			if is_instance_valid(c.animation_player):
				c.animation_player.advance(0.0)


func _mover_reposo(t: float, delta: float) -> void:
	calma += delta * 1000.0
	centrado = move_toward(centrado, centrado_meta, delta * 2.2)
	if not camara_antes.is_empty() and is_instance_valid(opponent) and is_instance_valid(player):
		# Los tres caben en lo que deja libre el panel de la pausa (la parte izquierda de la pantalla).
		var ancho := get_viewport().get_visible_rect().size.x
		var libre := ancho * 0.5 + 200.0
		var cerca := minf(0.62, libre / (absf(player.global_position.x - opponent.global_position.x) + 540.0))
		camera.zoom_target = Vector2.ONE * cerca
		var medio := (player.global_position + opponent.global_position) / 2.0
		camera.position_target = medio + Vector2((ancho - libre) / 2.0 / cerca, -190.0)
	if fondos:
		fondos.mover(t, delta, kn, kb, luz_color)
	_mover_luz(t, delta)
	_pintar_personajes(t)
	espacial.mover(t, delta)
	_mover_filtro(t, delta)
	material_filtro.set_shader_parameter(&"u_giro", lerpf(material_filtro.get_shader_parameter(&"u_giro"), 0.0, centrado))
	acerca_base = lerpf(acerca_base, 1.03, centrado)
	material_filtro.set_shader_parameter(&"u_acerca", acerca_base)
	gravedad.mover(t, delta)
	gravedad.partir(t)
	_acercar_trance(t)
	_acercar_ojos(t)


func _on_note_hit(note: NoteData, strumline_key: StringName) -> void:
	# En las notas del jugador (tambien con el juego automatico, pedido del usuario) y solo en el golpe, no al
	# terminar la larga. El motor de su telefono no regula la fuerza: lo que cuenta es cuanto dura.
	if vibra and strumline_key == &"player" and note.state == NoteData.NoteState.ALIVE:
		_vibrar(40)
	por_cantar[0 if strumline_key == &"player" else 1] = true
	rumbo[0 if strumline_key == &"player" else 1] = note.direction % 4
	if strumline_key != &"player" and cancion == "spatial_power":
		toque[note.direction % 4] = 1.0
	if strumline_key != &"player" and not drenadas.has(note.get_instance_id()):
		if drenadas.size() > 64:
			drenadas.clear()
		drenadas[note.get_instance_id()] = true
		_drenar()
	if strumline_key == &"player" and espacial:
		espacial.golpe(note.direction % 4)
		espacial.canta_bf(note.direction)
	elif strumline_key != &"player" and espacial and espacial.hay:
		espacial.canta(note.direction)
	if note.length <= 0.0 or hud == null:
		return
	var renderer: Strumline2D = hud.player_renderer if strumline_key == &"player" else hud.opponent_renderer
	if renderer == null or note.direction >= renderer.receptors.size():
		return
	var clave := "%s:%d" % [strumline_key, note.direction]
	var tapa: Dictionary = tapas.get(clave, {})
	if tapa.is_empty():
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = load("%s/hold_cover_%s.res" % [ESTILO, DIRECCIONES[note.direction]])
		sprite.centered = false
		# El dibujo va dentro de un marco de 300x400 y su centro cae en (158, 150): ese punto va sobre el receptor.
		sprite.position = Vector2(-158.0, -150.0)
		sprite.z_index = 2
		sprite.material = colores["tapa"][(1 if strumline_key == &"player" else 0) * 4 + note.direction]
		renderer.receptors[note.direction].add_child(sprite)
		tapa = {"sprite": sprite, "fin": 0.0, "lado": strumline_key, "viva": false}
		tapas[clave] = tapa
	var fin := note.time + note.length
	# El motor avisa del golpe mas de una vez mientras se sostiene: la animacion solo arranca con una nota nueva.
	if tapa["viva"] and is_equal_approx(tapa["fin"], fin):
		return
	tapa["fin"] = fin
	tapa["viva"] = true
	var s: AnimatedSprite2D = tapa["sprite"]
	s.show()
	s.play(&"start")
	if not s.animation_finished.is_connected(_tapa_termino):
		s.animation_finished.connect(_tapa_termino.bind(s))


func _tapa_termino(s: AnimatedSprite2D) -> void:
	if s.animation == &"start":
		s.play(&"hold")
	elif s.animation == &"end":
		s.hide()


func _mover_tapas() -> void:
	for clave: String in tapas:
		var tapa: Dictionary = tapas[clave]
		if not tapa["viva"]:
			continue
		var s: AnimatedSprite2D = tapa["sprite"]
		var soltada := false
		if tapa["lado"] == &"player" and game.strumlines.has(&"player") and not game.strumlines[&"player"].cpu:
			var estados: Array = game.strumlines[&"player"].receptor_states
			var d := int(clave.get_slice(":", 1))
			soltada = d < estados.size() and estados[d] == StrumlineManager.ReceptorState.RELEASED
		if vibra and tapa["lado"] == &"player" and not soltada and conductor.time < tapa["fin"] \
				and Time.get_ticks_msec() >= vibra_otra_vez:
			# Zumbido a pulsos que se renueva mientras siga sostenida; al soltar se apaga solo.
			vibra_otra_vez = Time.get_ticks_msec() + 100
			_vibrar(55)
		if soltada:
			tapa["viva"] = false
			s.hide()
		elif conductor.time >= tapa["fin"]:
			tapa["viva"] = false
			_fin_de_cola(tapa["lado"], int(clave.get_slice(":", 1)))
			# El destello de cierre solo lo tiene el jugador, igual que en el juego original.
			if tapa["lado"] == &"player":
				s.play(&"end")
			else:
				s.hide()


## Cada nota de Silver (y cada paso que sostiene una larga) le quita 1% de vida al jugador, sin bajar de 5%.
func _drenar() -> void:
	if cancion not in DRENA:
		return
	var puntuacion: RatingManager = get_tree().get_first_node_in_group(&"RatingManager")
	if puntuacion == null or puntuacion.health <= 5.0:
		return
	puntuacion.health -= 1.0
	var marcador: Node = hud.get_node_or_null(^"Silver") if hud else null
	if marcador and marcador.has_method(&"drenado"):
		marcador.drenado()


func _on_step_hit(_step: int) -> void:
	for clave: String in tapas:
		var tapa: Dictionary = tapas[clave]
		if tapa["viva"] and tapa["lado"] != &"player":
			_drenar()


func _on_note_missed(note: NoteData, strumline_key: StringName) -> void:
	if strumline_key == &"player":
		SilverMenus.ultimo_fallo = StringName("sing_%s_miss" % LADOS_CANTO[note.direction % 4])
	# Como en el juego base: uno de los tres missnote al azar, a volumen 0.5-0.6.
	if strumline_key == &"player":
		if sonido_fallo == null:
			sonido_fallo = AudioStreamPlayer.new()
			add_child(sonido_fallo)
		sonido_fallo.stream = load("res://mods/vs_silver/sonidos/missnote%d.ogg" % randi_range(1, 3))
		sonido_fallo.volume_db = linear_to_db(randf_range(0.5, 0.6))
		sonido_fallo.play()
	var clave := "%s:%d" % [strumline_key, note.direction]
	if tapas.has(clave):
		tapas[clave]["viva"] = false
		tapas[clave]["sprite"].hide()


# ---------- Letrero del titulo y letra en pantalla ----------

func _rotulo(dice: String, medida: int, borde: int) -> Label:
	var l := Label.new()
	l.text = dice
	l.add_theme_font_override(&"font", load("res://mods/vs_silver/fonts/silver.ttf"))
	l.add_theme_font_size_override(&"font_size", medida)
	l.add_theme_color_override(&"font_outline_color", Color.BLACK)
	l.add_theme_constant_override(&"outline_size", borde)
	capa_titulo.add_child(l)
	return l


func _armar_titulo() -> void:
	capa_titulo = CanvasLayer.new()
	capa_titulo.layer = game.hud_layer.layer + 1
	game.add_child(capa_titulo)
	var b := Sprite2D.new()
	b.texture = load("res://mods/vs_silver/hud/disco.png")
	b.centered = false
	b.position = Vector2(1400.0, 500.0)
	capa_titulo.add_child(b)
	var nombre := _rotulo(String(game.metadata.display_name) if game.metadata else cancion, 40, 6)
	nombre.position.y = 520.0
	nombre.size.x = 450.0
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var artista := _rotulo(String(ARTISTAS.get(cancion, "")) + " -", 26, 5)
	artista.position.y = 527.0
	disco = [b, nombre, artista]
	for s: CanvasItem in disco:
		s.visible = false
	letra = _rotulo("", 36, 6)
	letra.position = Vector2(0.0, 540.0)
	letra.size.x = 1280.0
	letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letra.pivot_offset = Vector2(640.0, 30.0)


func _mover_titulo(t: float) -> void:
	# El letrero entra al empezar, espera 5 s y se va.
	var pasa: bool = not entrada.activa and t > 0.0 and t < 6600.0
	if pasa:
		# En pantallas mas anchas que 16:9 (telefono) el letrero se pega a la orilla real, no a la de 1280.
		var orilla := maxf(0.0, (get_viewport().get_visible_rect().size.x - 1280.0) / 2.0)
		var dx := 1400.0 + orilla - 900.0 * (curva("circInOut", t / 1000.0) - curva("circInOut", (t - 5000.0) / 1500.0))
		disco[0].position.x = dx
		disco[1].position.x = dx + float(SANGRIA.get(cancion, 150.0))
		disco[2].position.x = dx + 85.0
	for s: CanvasItem in disco:
		s.visible = pasa
	if not canales.has("letra"):
		return
	var e := ultimo("letra", t)
	var dice: String = "" if e.is_empty() or e["a"] == null else str(e["a"])
	if dice != letra_dicha:
		letra_dicha = dice
		letra.text = dice
		if cancion == "spatial_power":
			letra.add_theme_font_size_override(&"font_size", 64)
			letra.position.y = 300.0
			letra.scale = Vector2(1.5, 1.5)
			create_tween().tween_property(letra, ^"scale", Vector2.ONE, 0.25)
		if not e.is_empty() and e["b"] is String:
			letra.add_theme_color_override(&"font_color", Color(String(e["b"])))


# ---------- Camara: latigazos («foco») y final de Sunset ----------

func _punto_de(c: Character) -> Vector2:
	return c.camera_offset.global_position if c.camera_offset else c.global_position


## Como en el original (seguir): la camara sigue al que canta y se corre 50 px hacia la direccion de su nota;
## en reposo vuelve a su centro. Sin esto la camara se quedaba quieta entre evento y evento.
var corre_camara := Vector2.ZERO


func _seguir_cantante(t: float) -> void:
	if camera == null or t < 0.0 or galaxia_activa or (cancion == "sunset" and t >= GRITO - 50.0):
		return
	if canales.has("foco"):
		var e := ultimo("foco", t)
		if not e.is_empty() and e["a"] != null and float(e["a"]) >= 0.0:
			return
	var c: Character = player if quien == 0 else opponent
	if not is_instance_valid(c) or not (c.sprite is AnimatedSprite2D):
		return
	var anim := String((c.sprite as AnimatedSprite2D).animation).to_lower()
	if anim.begins_with("idle") or anim.begins_with("dance"):
		corre_camara = Vector2.ZERO
	elif anim.begins_with("sing") and not anim.contains("miss"):
		if anim.contains("left"):
			corre_camara = Vector2(-50.0, 0.0)
		elif anim.contains("right"):
			corre_camara = Vector2(50.0, 0.0)
		elif anim.contains("up"):
			corre_camara = Vector2(0.0, -50.0)
		elif anim.contains("down"):
			corre_camara = Vector2(0.0, 50.0)
	camera.position_target = _punto_de(c) + corre_camara


## Latigazos: la camara salta de uno a otro aunque no sea su turno (0 Boyfriend, 1 Silver, 2 Girlfriend).
func _mover_foco(t: float, delta: float) -> void:
	if not canales.has("foco") or camera == null:
		return
	var e := ultimo("foco", t)
	if e.is_empty() or e["a"] == null or float(e["a"]) < 0.0:
		return
	var a := int(e["a"])
	var p: Character = player if a == 0 else (opponent if a == 1 else spectator)
	if not is_instance_valid(p):
		return
	var meta := _punto_de(p) + Vector2(0.0 if a == 2 else (130.0 if a == 0 else -130.0), 0.0)
	camera.position_target = meta
	camera.position = camera.position.lerp(meta, minf(1.0, delta * 13.0))


func _mover_final(t: float) -> void:
	if cancion != "sunset" or t < GRITO - 50.0 or material_filtro == null:
		return
	var acerca := curva("sineInOut", (t - GRITO) / 2200.0)
	# Pedido de Damon: con el grito se oscurece rapido hasta negro total. Lo lejano se apaga primero y Silver al final.
	var oscuro := curva("sineInOut", (t - GRITO - 250.0) / 1300.0)
	if is_instance_valid(opponent):
		camera.position_target = _punto_de(opponent)
		var dibujo: AnimatedSprite2D = opponent.sprite
		var cuadro := dibujo.sprite_frames.get_frame_texture(dibujo.animation, dibujo.frame)
		var alto: float = cuadro.get_height() * absf(dibujo.global_scale.y) if cuadro else 490.0
		var punto := _en_pantalla(opponent.global_position + Vector2(0.0, -alto * 0.55))
		material_filtro.set_shader_parameter(&"u_hoyo", punto)
		material_filtro.set_shader_parameter(&"u_centro_nitido", punto)
		material_filtro.set_shader_parameter(&"u_hoyo_ancho", 480.0 * camera.zoom.x / 720.0)
	material_filtro.set_shader_parameter(&"u_acerca", acerca_base * (1.0 + 0.45 * acerca))
	if hud is CanvasItem:
		hud.modulate.a = minf(hud.modulate.a, maxf(0.0, 1.0 - acerca * 1.8))
	material_filtro.set_shader_parameter(&"u_vineta", maxf(vineta_base, 0.35 + 0.65 * curva("sineInOut", (t - GRITO) / 1200.0)))
	material_filtro.set_shader_parameter(&"u_enfoque", acerca)
	material_filtro.set_shader_parameter(&"u_oscuro", oscuro * 2.3)
	material_filtro.set_shader_parameter(&"u_negro", curva("sineInOut", (t - GRITO - 700.0) / 900.0))


# ---------- Fantasmas ----------

func _armar_fantasmas() -> void:
	if cancion == "spatial_power" and is_instance_valid(opponent) and stage:
		ritmo_espacial = load("res://mods/vs_silver/scripts/ritmo_espacial.gd").new()
		add_child(ritmo_espacial)
		ritmo_espacial.armar(self)
	if not (cancion in ["chaotic_zone", "spatial_power"] or canales.has("blanco") or canales.has("negro")):
		return
	var codigo := "shader_type canvas_item;\n%s\nuniform vec3 u_color = vec3(1.0);\nvarying vec4 tinte;\nvoid vertex() { tinte = COLOR; }\nvoid fragment() { float a = texture(TEXTURE, UV).a * tinte.a; COLOR = vec4(u_color, a); }\n"
	silueta_normal = Shader.new()
	silueta_normal.code = codigo % ""
	silueta_suma = Shader.new()
	silueta_suma.code = codigo % "render_mode blend_add;"
	var lista: Array = [player, opponent]
	for lado: int in 2:
		var c: Character = lista[lado]
		if not is_instance_valid(c):
			continue
		# Doce copias por personaje: con cuatro, en los tramos rapidos la quinta nota reusaba una copia que
		# aun se estaba desvaneciendo y el fantasma se cortaba de golpe.
		for j: int in 16:
			var s := Sprite2D.new()
			s.centered = false
			s.visible = false
			s.z_index = -1
			c.add_child(s)
			fantasmas[lado].push_back(s)


## Cuanto dura cada fantasma. El original: 0.5 s normal y 0.7 s sobre fondo liso; el usuario los pidio mas largos.
const FANTASMA_NORMAL := 1.0
const FANTASMA_LISO := 1.2
## Cuanto se separan del personaje los ecos del trance de Spatial Power, en pixeles del escenario.
const ECO_CORRE := 85.0
const ECO_ENERGIA := preload("res://mods/vs_silver/shaders/eco_energia.gdshader")


## Al cantar, el personaje deja una copia que se desvanece; sobre los fondos lisos son ecos de color que se abren hacia afuera.
func _dejar_fantasma(lado: int) -> void:
	por_cantar[lado] = false
	if entrada.activa or fantasmas[lado].is_empty():
		return
	var en_blanco := kb > 0.5
	var en_negro := (kn > 0.5 and luz_color < 0) or trance > 0.5
	if cancion != "chaotic_zone" and not en_blanco and not en_negro:
		return
	if trance > 0.5:
		# Ahi las notas van muy seguidas: un eco cada 0.13 s, para que no se junten en una mancha.
		if Time.get_ticks_msec() - ultimo_eco[lado] < 130:
			return
		ultimo_eco[lado] = Time.get_ticks_msec()
	var c: Character = player if lado == 0 else opponent
	var dibujo: AnimatedSprite2D = c.sprite
	var s: Sprite2D = fantasmas[lado][fantasma_de[lado]]
	fantasma_de[lado] = (fantasma_de[lado] + 1) % fantasmas[lado].size()
	s.texture = dibujo.sprite_frames.get_frame_texture(dibujo.animation, dibujo.frame)
	s.position = dibujo.position
	s.scale = dibujo.scale
	s.offset = dibujo.offset
	s.flip_h = dibujo.flip_h
	s.visible = true
	# La animacion anterior de esta misma copia se corta: si no, al terminar la escondia a media vida.
	var vieja: Tween = s.get_meta(&"animacion") if s.has_meta(&"animacion") else null
	if vieja and vieja.is_valid():
		vieja.kill()
	var tw := s.create_tween().set_parallel()
	s.set_meta(&"animacion", tw)
	if SilverMenus.args().has("--fantasmas"):
		print("FANTASMA lado=%d anim=%s" % [lado, dibujo.animation])
	if en_blanco or en_negro:
		var m := ShaderMaterial.new()
		# Como en el video del mod: ecos bien visibles,
		# tambien en la galaxia (la ultima version los dejaba grises y casi no se veian).
		m.shader = silueta_normal
		# Indicado por el usuario: el de Boyfriend es azulado y el de Silver blanco grisaceo; en blanco y negro, grises.
		var tono_eco := Vector3(0.30, 0.55, 0.95) if lado == 0 else Vector3(0.84, 0.86, 0.90)
		if en_blanco:
			tono_eco = Vector3(0.42, 0.42, 0.42) if lado == 0 else Vector3(0.60, 0.60, 0.60)
		m.set_shader_parameter(&"u_color", tono_eco)
		s.material = m
		s.modulate = Color(1.0, 1.0, 1.0, 0.85 if en_blanco else 0.62)
		var corre := Vector2(330.0 if lado == 0 else -330.0, -70.0) * 0.7 / dibujo.global_scale.abs()
		if trance > 0.5:
			# Trance de Spatial Power: ecos translucidos que salen hacia la flecha que toco.
			m.set_shader_parameter(&"u_color", Vector3(0.14, 0.38, 0.95) if lado == 0 else Vector3(0.42, 0.55, 0.78))
			s.modulate.a = 1.0
			# Se deshace en energia que sube, no es un recorte plano.
			m.shader = ECO_ENERGIA
			m.set_shader_parameter(&"u_semilla", randf() * 40.0)
			tw.tween_method(func(v: float) -> void: m.set_shader_parameter(&"u_vida", v), 0.0, 1.0, FANTASMA_LISO * 0.85)
			corre = Vector2([Vector2(-1.0, -0.1), Vector2(0.0, 0.45), Vector2(0.0, -0.8), Vector2(1.0, -0.1)][rumbo[lado]]) * ECO_CORRE / dibujo.global_scale.abs()
		# Pedido del usuario: duran mas que en el original (0.7 s) y se apagan al final, no desde el principio.
		if trance > 0.5:
			# Un solo paso corto y ahi se queda mientras se desvanece (pedido del usuario: antes salia despedido).
			tw.tween_property(s, ^"position", dibujo.position + corre, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			tw.tween_property(s, ^"position", dibujo.position + corre * (FANTASMA_LISO / 0.7), FANTASMA_LISO)
		tw.tween_property(s, ^"modulate:a", 0.0, FANTASMA_LISO).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		var suma := CanvasItemMaterial.new()
		suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = suma
		s.modulate = Color.WHITE
		tw.tween_property(s, ^"modulate:a", 0.0, FANTASMA_NORMAL).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(s.hide)


func _buscar_silencios() -> void:
	silencios.clear()
	if not game.chart:
		return
	var todas: Array[NoteData] = []
	for clave: Variant in game.chart.strumlines:
		todas.append_array(game.chart.strumlines[clave].notes)
	todas.sort_custom(func(x: NoteData, y: NoteData) -> bool: return x.time < y.time)
	var fin := -99999.0
	for n: NoteData in todas:
		var inicio := n.time * 1000.0
		if inicio - fin > 7000.0:
			silencios.push_back([fin, inicio])
		fin = maxf(fin, (n.time + n.length) * 1000.0)
	silencios.push_back([fin, 9999999.0])


## Esconde flechas y barra de vida mientras nadie canta; la barra tambien se va con el fondo blanco.
func _mover_presencia(t: float) -> void:
	var ve := 1.0
	for s: Array in silencios:
		if t >= s[0] and t < s[1]:
			ve = maxf(1.0 - curva("sineInOut", (t - s[0] - 400.0) / 900.0), curva("sineInOut", (t - s[1] + 1700.0) / 900.0))
			break
	for lado: int in 2:
		var linea := _linea(lado)
		if linea:
			linea.modulate.a = ve
	var marcador: Node = hud.get_node_or_null(^"Silver") if hud else null
	if marcador:
		marcador.presencia = ve
		marcador.viaje = kb
		marcador.ritmo_cancion = cancion
		marcador.ritmo_golpe = m_golpe
		marcador.ritmo_graves = m_graves
		marcador.ritmo_todo = m_todo


## Las flechas cambian con la escena: descoloridas en la galaxia, blanco y negro en el viaje en el tiempo,
## y su luz toma el tono del fondo de color.
func _pintar_flechas(delta: float) -> void:
	var galaxia := kn * (1.0 - kb) if luz_color < 0 else 0.0
	var meta := Vector3(1.10, 0.80, 1.08) if noche else Vector3(1.16, 0.97, 0.76)
	if galaxia > 0.5:
		meta = Vector3(1.12, 1.12, 1.12)
	elif luz_color >= 0:
		var c: Color = fondos.LUCES[luz_color % 5]
		meta = Vector3(0.76 + 0.36 * c.r, 0.76 + 0.36 * c.g, 0.76 + 0.36 * c.b)
	var paleta := 1 if maxf(kb, recuerdo) > 0.5 else (2 if galaxia > 0.5 else 0)
	var cambia := paleta != paleta_flechas
	paleta_flechas = paleta
	if luz_notas.distance_to(meta) > 0.004:
		luz_notas = luz_notas.lerp(meta, minf(1.0, delta * 6.0))
		cambia = true
	if not cambia:
		return
	for hoja: String in colores:
		for m: ShaderMaterial in colores[hoja]:
			m.set_shader_parameter(&"u_paleta_escena", float(paleta))
			m.set_shader_parameter(&"u_luz", luz_notas)


## Sobre los fondos lisos los personajes cambian: en la galaxia quedan plateados (y a Silver le brillan las manos,
## los ojos y le salen llamas celestes); en el viaje en blanco son siluetas negras; con luces, del color de la luz.
func _pintar_personajes(t: float) -> void:
	var galaxia := kn * (1.0 - kb) if luz_color < 0 else 0.0
	var color: Color = Color.WHITE if luz_color < 0 else fondos.LUCES[luz_color % 5]
	var m := 1.0 - kb
	for p: Dictionary in bordes:
		var dibujo: AnimatedSprite2D = p["c"].sprite
		# El tinte de la luz de color tampoco se quita de golpe: se funde a blanco en una fraccion de segundo.
		var meta_tinte := Color(color.r * m, color.g * m, color.b * m)
		var tinte_ahora: Color = p.get("tinte", meta_tinte)
		tinte_ahora = tinte_ahora.lerp(meta_tinte, minf(1.0, get_process_delta_time() * (4.0 if luz_color < 0 else 30.0)))
		p["tinte"] = tinte_ahora
		dibujo.modulate = Color(tinte_ahora.r, tinte_ahora.g, tinte_ahora.b, entrada.alfa[p["q"]] if entrada.activa else 1.0)
		p["m"].set_shader_parameter(&"u_entrada_caotica", entrada.linea if entrada.activa else 0.0)
		p["m"].set_shader_parameter(&"u_galaxia", galaxia)
		if p["q"] != "dad":
			continue
		p["m"].set_shader_parameter(&"u_celeste", minf(1.0, galaxia))
		if galaxia > 0.0:
			var cuadro: Texture2D = dibujo.sprite_frames.get_frame_texture(dibujo.animation, dibujo.frame)
			if cuadro is AtlasTexture:
				p["m"].set_shader_parameter(&"u_recorte_galaxia", Vector4(cuadro.region.position.x, cuadro.region.position.y, cuadro.region.size.x, cuadro.region.size.y))
			p["m"].set_shader_parameter(&"u_reloj", t / 1000.0)


## Ultimo evento del canal que ya empezo; vacio si no hay.
func ultimo(nombre: String, t: float) -> Dictionary:
	var hallado: Dictionary = {}
	for e: Dictionary in canales.get(nombre, []):
		if e["t"] > t:
			break
		hallado = e
	return hallado


## Ola corta de un canal (onda/ebrio): el ultimo evento con fuerza sube en su tiempo «s», se queda OLA_DURA
## segundos y se apaga en uno. Los eventos en 0 (los que antes la apagaban) no cuentan.
const OLA_DURA := 4.0
func _ola_corta(nombre: String, t: float) -> float:
	var hallado: Dictionary = {}
	for e: Dictionary in canales.get(nombre, []):
		if e["t"] > t:
			break
		if float(e["a"]) > 0.0:
			hallado = e
	if hallado.is_empty():
		return 0.0
	var pasa: float = (t - hallado["t"]) / 1000.0
	var sube := curva("sineInOut", pasa / maxf(float(hallado["s"]), 0.3))
	var baja := 1.0 - curva("sineInOut", pasa - OLA_DURA)
	return float(hallado["a"]) * minf(sube, baja)


func _en_pantalla(mundo: Vector2) -> Vector2:
	# Con pantalla ancha (telefono) se mide sobre el ancho que de verdad se ve.
	var medida := get_viewport().get_visible_rect().size
	return (medida / 2.0 + (mundo - camera.get_screen_center_position()) * camera.zoom) / medida


## Sombras del barandal y de los personajes sobre la madera (barandal.gdshader).
func _mover_sombras(plano: float) -> void:
	if material_madera == null:
		return
	var inverso := madera.get_global_transform().affine_inverse()
	var medida := madera.texture.get_size()
	var escala_madera := madera.global_scale.abs()
	for s: Dictionary in sombras:
		var q: String = s["q"]
		var c: Character = s["c"]
		var dibujo: AnimatedSprite2D = c.sprite
		var cuadro: Texture2D = dibujo.sprite_frames.get_frame_texture(dibujo.animation, dibujo.frame)
		if plano >= 0.5 or not c.visible or cuadro == null:
			material_madera.set_shader_parameter("u_area_" + q, Vector4.ZERO)
			continue
		var hoja: Texture2D = cuadro
		var recorte := Rect2(Vector2.ZERO, cuadro.get_size())
		var margen := Vector2.ZERO
		if cuadro is AtlasTexture:
			hoja = cuadro.atlas
			recorte = cuadro.region
			margen = cuadro.margin.position
		var tg := dibujo.get_global_transform()
		var escala := Vector2(tg.x.length(), tg.y.length())
		var volteado: bool = (tg.x.x < 0.0) != dibujo.flip_h
		var p0: Vector2 = tg * dibujo.offset
		var p1: Vector2 = tg * (dibujo.offset + cuadro.get_size())
		var sy: float = (s["d"]["s"] - 0.3) / s["d"]["k"]
		var ajuste := (cuadro.get_width() - margen.x - recorte.size.x) if volteado else margen.x
		var x := minf(p0.x, p1.x) + ajuste * escala.x
		var y: float = minf(p0.y, p1.y) + cuadro.get_height() * escala.y + s["d"]["baja"] + (cuadro.get_height() - margen.y - recorte.size.y) * sy - 9.0
		var uv: Vector2 = (inverso * Vector2(x, y)) / medida
		material_madera.set_shader_parameter("u_area_" + q, Vector4(uv.x, uv.y,
				recorte.size.x * escala.x / (medida.x * escala_madera.x), recorte.size.y * sy / (medida.y * escala_madera.y)))
		var total := hoja.get_size()
		var izq := recorte.position.x / total.x
		var der := recorte.end.x / total.x
		material_madera.set_shader_parameter("u_marco_" + q, Vector4(der if volteado else izq, recorte.end.y / total.y, izq if volteado else der, recorte.position.y / total.y))
		material_madera.set_shader_parameter("u_atlas_" + q, hoja)


## Va encima de la interfaz para deformar tambien las notas; el ruido lo genera Godot al cargar la cancion.
func _armar_liquido() -> void:
	var olas := FastNoiseLite.new()
	olas.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	olas.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	olas.fractal_octaves = 3
	olas.frequency = 0.012
	var hoja := NoiseTexture2D.new()
	hoja.width = 512
	hoja.height = 512
	hoja.seamless = true
	hoja.noise = olas
	var m := ShaderMaterial.new()
	m.shader = load("res://mods/vs_silver/shaders/liquido.gdshader")
	m.set_shader_parameter(&"u_ligero", 1.0 if Global.is_mobile else 0.0)
	m.set_shader_parameter(&"ruido", hoja)
	liquido = ColorRect.new()
	liquido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	liquido.material = m
	liquido.visible = false
	var capa := CanvasLayer.new()
	capa.layer = game.hud_layer.layer + (-1 if cancion == "spatial_power" else 4)
	game.add_child(capa)
	capa.add_child(liquido)


func _mover_liquido(t: float) -> void:
	# Modo fijo: en Spatial Power la distorsion de pantalla completa del trance no se pinta (7 ms en el telefono);
	# el trance conserva su velo, sus auras y el acercamiento de camara. En Absolution el liquido si sale.
	if ligero and cancion == "spatial_power" and not SilverMenus.args().has("--con-liquido"):
		liquido.visible = false
		return
	var fuerza := 0.0
	for tramo: Vector4 in LIQUIDO[cancion]:
		if t > tramo.x and t < tramo.y:
			fuerza = tramo.z * curva("sineInOut", (t - tramo.x) / tramo.w) * (1.0 - curva("sineInOut", (t - tramo.y + 1200.0) / 1200.0))
	liquido.visible = fuerza > 0.0
	if not liquido.visible:
		return
	var lados := SilverMenus.lados()
	liquido.position.x = -lados
	liquido.size = Vector2(1280.0 + 2.0 * lados, 720.0)
	var m := liquido.material as ShaderMaterial
	if trance > 0.0:
		# Al flotar la imagen se mece despacio con cada compas; en la subida crece y con el bajo se sacude.
		fuerza *= lerpf(0.75, 0.70 + 0.55 * respira, flota) + 0.55 * sube + 0.85 * bum
	m.set_shader_parameter(&"u_fuerza", fuerza * (0.85 + 0.15 * m_golpe))
	m.set_shader_parameter(&"u_tiempo", t / 1000.0)
	m.set_shader_parameter(&"u_ancho", liquido.size.x)
	var marcador: Node2D = hud.get_node_or_null(^"Silver") if hud else null
	if marcador and marcador.marco:
		m.set_shader_parameter(&"u_barra_y", marcador.marco.position.y + 56.0)
		m.set_shader_parameter(&"u_barra_fin", lados + 80.0 + marcador.mitades[0].position.x + 485.0)
		m.set_shader_parameter(&"u_fijo", 0.0 if cancion == "spatial_power" else marcador.modulate.a)


## Animos (skins de Jey, pedido del usuario: aprovechar todas sus animaciones y repartirlas en las canciones).
## Por cancion: [desde, hasta (s), modo]. «miedo» tambien se activa solo en el vuelo por la galaxia y mientras
## Silver usa su gravedad (Spatial Power). Modos de Boyfriend: miedo = reposo nervioso; calma = reposo relajado;
## alt = pose y canto alternos; beat = canta haciendo beatbox. Girlfriend: miedo = asustada; viento = pelo al
## viento. Melosa (pedido del usuario): con racha de 30, y en los tramos de calma, baila sonrojada; al empezar y al
## llegar a 50 y a cada 100 festeja con corazones; en 25, 75, 125... guina el ojo. Si la racha se rompe pasando de
## 70 se entristece.
const ANIMOS := {
	"sunset": [[90.0, 102.0, "calma"], [162.0, 9999.0, "miedo"]],
	"absolution": [[55.0, 82.0, "beat"], [110.0, 126.0, "alt"], [126.0, 150.0, "miedo"]],
	"chaotic_zone": [[79.0, 104.5, "alt"], [132.0, 143.0, "viento"]],
	"spatial_power": [[56.0, 79.0, "beat"]],
	"timeless_duel": [[110.0, 118.8, "alt"], [118.8, 131.0, "calma"], [162.0, 165.5, "viento"], [168.0, 180.0, "alt"]],
	"endless_encore_remix": [[38.0, 62.0, "beat"], [74.0, 102.0, "alt"]],
}
## Canciones que acaban con luz: al final Boyfriend celebra. (Las otras terminan a oscuras o con el grito.)
const CON_VICTORIA: Array[String] = ["timeless_duel", "absolution", "endless_encore_remix"]
const ESQUIVAS: Array[StringName] = [&"dodge_left", &"dodge_down", &"dodge_right", &"dodge_up"]
const LADOS_CANTO: Array[String] = ["left", "down", "up", "right"]
var racha: RatingManager
var racha_antes: int = 0
## Prueba: --racha=<n> hace como si el jugador llevara esa racha (el juego automatico no cuenta racha).
var racha_prueba: int = -1
var esquiva: int = -1
var animo_bf: String = "-"
var animo_gf: String = "-"
var gestos: Dictionary = {}
var entrada_hecha: bool = false
var victoria_hecha: bool = false


## Animacion suelta (festejo, esquiva...): el personaje deja de bailar mientras dura; si le toca cantar, canta.
func _gesto(c: Character, anim: StringName) -> void:
	if not is_instance_valid(c) or not c.has_anim(anim) or c.singing:
		return
	c.dances = false
	c.play_anim(anim, true)
	gestos[c] = anim


func _mover_animos(t: float) -> void:
	for c: Character in gestos.keys():
		if not is_instance_valid(c):
			gestos.erase(c)
		elif c.animation != gestos[c] or not c.animation_player.is_playing():
			c.dances = true
			gestos.erase(c)
			if not c.singing:
				c.dance(true)
	var seg := t / 1000.0
	var modo := ""
	for tramo: Array in ANIMOS.get(cancion, []):
		if seg >= tramo[0] and seg < tramo[1]:
			modo = tramo[2]
	if vuelo_galaxia > 0.05 or (gravedad.hay and gravedad.gravedad > 0.05):
		modo = "miedo"
	var combo: int = racha.combo if racha else 0
	if racha_prueba >= 0:
		combo = racha_prueba if seg > 29.0 else 0

	# Aplastado (pedido del usuario): canta normal, y en cuanto deja de cantar regresa a la pose de miedo.
	if gravedad.hay and gravedad.gravedad > 0.05 and is_instance_valid(player) and player.singing and not player.animation.ends_with("_miss") and player.sing_timer > 0.9:
		var sostiene := false
		for d: int in 4:
			var larga: Dictionary = tapas.get("player:%d" % d, {})
			sostiene = sostiene or (not larga.is_empty() and larga["viva"] and t < float(larga["fin"]) * 1000.0)
		if not sostiene:
			player.dance(true)

	if is_instance_valid(player):
		# Entrada: en la cuenta regresiva (la intro a oscuras de Chaotic Zone no la lleva).
		if not entrada_hecha and seg < 0.0:
			entrada_hecha = true
			if not entrada.hay:
				_gesto(player, &"intro")
				_gesto(spectator, &"cheer")
		if modo != animo_bf:
			animo_bf = modo
			var reposo: StringName = {"miedo": &"idle_nervioso", "calma": &"idle_chill", "alt": &"idle_alt"}.get(modo, &"idle")
			if not player.has_anim(reposo):
				reposo = &"idle"
			player.dance_steps = [reposo] as Array[StringName]
			var sufijo: String = {"alt": "_alt", "beat": "_beat"}.get(modo, "")
			var canta: Array[String] = []
			for d: String in LADOS_CANTO:
				canta.push_back(d + sufijo if player.has_anim(StringName("sing_" + d + sufijo)) else d)
			player.sing_directions = canta
			if not player.singing and not gestos.has(player):
				player.dance(true)
		# Racha de 100 en 100: festejo corto. Al acabar la cancion, victoria.
		if combo >= 100 and combo / 100 > racha_antes / 100 and modo != "miedo":
			_gesto(player, &"yeah")
		var largo: float = game.song_player.stream.get_length() if game.song_player and game.song_player.stream else 0.0
		if not victoria_hecha and largo > 0.0 and seg > largo - 3.0 and CON_VICTORIA.has(cancion):
			victoria_hecha = true
			_gesto(player, &"victory")
			_gesto(spectator, &"cheer")

	if is_instance_valid(spectator):
		var modo_gf := "miedo" if modo == "miedo" else ("viento" if modo == "viento" else ("contenta" if combo >= 30 or modo == "calma" else ""))
		if modo_gf != animo_gf:
			var antes := animo_gf
			animo_gf = modo_gf
			var pasos: Array[StringName] = [&"dance_left", &"dance_right"]
			match modo_gf:
				"miedo":
					pasos = [&"scared"]
				"viento":
					pasos = [&"hair_blow"]
				"contenta":
					pasos = [&"dance_left_happy", &"dance_right_happy"]
			var completos := true
			for a: StringName in pasos:
				completos = completos and spectator.has_anim(a)
			if not completos:
				pasos = [&"dance_left", &"dance_right"]
			spectator.dance_steps = pasos
			if antes == "viento":
				_gesto(spectator, &"hair_fall")
			elif not gestos.has(spectator):
				spectator.dance(true)
		if combo != racha_antes and modo_gf != "miedo" and modo_gf != "viento":
			if combo == 50 or (combo >= 100 and combo % 100 == 0):
				_gesto(spectator, &"combo50")
			elif combo >= 25 and (combo - 25) % 50 == 0:
				_gesto(spectator, &"sing_right")
		if racha_antes >= 70 and combo == 0 and modo_gf == "":
			_gesto(spectator, &"drop70")
	racha_antes = combo


## Filtro de la escena: giro y acercamiento, glitch, ondas de choque, brillo y vineta.
func _mover_filtro(t: float, delta: float) -> void:
	if material_filtro == null or camera == null:
		return
	var eclipse := rampa("eclipse", t, 0.0)
	var plano := maxf(rampa("blanco", t, 0.0), rampa("negro", t, 0.0))
	material_filtro.set_shader_parameter(&"u_tiempo", (t + calma) / 1000.0)
	material_filtro.set_shader_parameter(&"u_brillo", 0.0 if plano > 0.5 or filtro_sin_brillo else 0.45)
	vineta_base = (0.32 + 0.22 * eclipse) * (1.0 - plano)
	material_filtro.set_shader_parameter(&"u_vineta", vineta_base)

	var eg := ultimo("glitch", t)
	var glitch: float = 0.0
	if not eg.is_empty() and eg["s"] > 0.0 and t - eg["t"] <= eg["s"] * 1000.0:
		glitch = float(eg["a"]) * (1.0 - (t - eg["t"]) / (eg["s"] * 1000.0))
	if entrada.activa:
		glitch = 0.0
	material_filtro.set_shader_parameter(&"u_glitch", glitch)
	# Nota del usuario (1:19): la distorsion tambien sacude las notas y los receptores.
	glitch_notas = glitch
	if liquido:
		_mover_liquido(t)
	material_filtro.set_shader_parameter(&"u_flash_entrada", entrada.flash if entrada.hay else 0.0)
	material_filtro.set_shader_parameter(&"u_onda_entrada", entrada.onda if entrada.hay else Vector3.ZERO)

	# Las ondas nacen de quien canta; las de tipo 2 barren en diagonal desde su lado.
	var ec := ultimo("choque", t)
	var choque: float = -1.0 if ec.is_empty() or t - ec["t"] > 1800.0 or entrada.activa or (entrada.hay and ec["t"] <= entrada.golpe) else (t - ec["t"]) / 1000.0
	# Pedido de Damon: al irse las franjas, la misma onda de choque a un tercio de su fuerza y solo 0.3 s.
	var suelta := (t - fin_franjas) / 300.0
	var onda_franjas := choque < 0.0 and suelta >= 0.0 and suelta < 1.0
	material_filtro.set_shader_parameter(&"u_choque", suelta * 0.3 if onda_franjas else choque)
	material_filtro.set_shader_parameter(&"u_choque_fuerza", 0.33 * (1.0 - curva("sineInOut", (suelta - 0.4) / 0.6)) if onda_franjas else 1.0)
	# Pedido de Damon: al cambiar al hoyo negro la escena se vuelve blanca y enseguida roja, un instante (0.16 s,
	# una sola vez por cambio, sin parpadeo). Va antes del blanco y negro del filtro: ahi nunca sale color.
	var en := ultimo("negro", t)
	var pega := (t - float(en["t"])) / 160.0 if not en.is_empty() and float(en["a"]) >= 1.0 else 2.0
	# En la calma de Sunset (1:30) no hay golpe: Damon pidio ese tramo tranquilo.
	if pega >= 0.0 and pega < 1.0 and not _calma_sin_bombeo(t):
		var rojo := curva("sineInOut", (pega - 0.25) / 0.3)
		var tono := Color(1.0, 1.0, 1.0).lerp(Color(1.0, 0.16, 0.24), rojo * (1.0 - maxf(kb, recuerdo)))
		material_filtro.set_shader_parameter(&"u_impacto", Color(tono.r, tono.g, tono.b, lerpf(0.65, 0.5, rojo) * (1.0 - curva("sineInOut", (pega - 0.55) / 0.45))))
		impacto_puesto = true
	elif impacto_puesto:
		impacto_puesto = false
		material_filtro.set_shader_parameter(&"u_impacto", Color(0.0, 0.0, 0.0, 0.0))
	# El prisma crece con cada echada de particulas y se calma solo.
	var ech := ultimo("chispa", t)
	material_filtro.set_shader_parameter(&"u_prisma", 0.0 if luz_color < 0 or entrada.activa else 0.45 + 0.4 * (0.0 if ech.is_empty() else exp(-(t - ech["t"]) / 420.0)))
	# «telonJuego» (final de Chaotic Zone): la escena se oscurece hasta negro mientras la cancion termina.
	if canales.has("telonJuego"):
		material_filtro.set_shader_parameter(&"u_negro", 1.0 - rampa("telonJuego", t, 1.0))
	material_filtro.set_shader_parameter(&"u_monocromo", maxf(kb, recuerdo))
	# Pedido de Damon: la ondulacion del piso del viaje en blanco, menos exagerada (a la mitad).
	material_filtro.set_shader_parameter(&"u_tunel", 0.0 if recuerdo > 0.0 else 0.5)
	# Blanco y negro total: una pieza encima de la interfaz deja en grises tambien notas, receptores y colas.
	var gris_total := maxf(kb, recuerdo)
	if sin_color:
		sin_color.visible = gris_total > 0.01
		(sin_color.material as ShaderMaterial).set_shader_parameter(&"u_fuerza", gris_total)
	if recuerdo > 0.0:
		var quien_canta: Character = player if quien == 0 else opponent
		if is_instance_valid(quien_canta):
			var punto_foco := _en_pantalla(quien_canta.global_position + Vector2(0.0, -260.0))
			material_filtro.set_shader_parameter(&"u_centro_nitido", punto_foco)
		material_filtro.set_shader_parameter(&"u_enfoque", recuerdo * 0.55)
		material_filtro.set_shader_parameter(&"u_vineta", maxf(vineta_base, 0.35 + 0.50 * recuerdo))
		recuerdo_puesto = true
	elif recuerdo_puesto:
		recuerdo_puesto = false
		material_filtro.set_shader_parameter(&"u_enfoque", 0.0)
	material_filtro.set_shader_parameter(&"u_fase_viaje", conductor.beat)
	var lado := -1.0 if quien == 0 else 1.0
	material_filtro.set_shader_parameter(&"u_tipo", lado if choque >= 0.0 and float(ec["a"] if ec["a"] != null else 0.0) == 2.0 else 0.0)
	var cantante: Character = player if quien == 0 else opponent
	if is_instance_valid(cantante):
		var meta_centro := _en_pantalla(cantante.global_position + Vector2(0.0, -230.0))
		centro = centro.lerp(meta_centro, minf(1.0, delta * 7.0))
		material_filtro.set_shader_parameter(&"u_centro", centro)

	# La camara se inclina un poco hacia quien canta; las canciones le suman giros y acercamientos.
	var meta := (0.55 if quien == 0 else -0.55) + 0.35 * sin(t / 2600.0)
	ladeo += (meta - ladeo) * minf(1.0, delta * 1.6)
	var grados := ladeo + rampa("angulo", t, 0.0)
	# «ladea» (Kaboom): la imagen se ladea a un lado y al otro en cada pulso.
	var el := ultimo("ladea", t)
	var kaboom: float = 0.0
	if not el.is_empty():
		var par := 1.0 if int(floor(conductor.beat)) % 2 == 0 else -1.0
		kaboom = par * float(el["a"]) if float(el["a"]) > 0.0 else 1.0 - curva("sineInOut", (t - el["t"]) / 1000.0)
	if hud is Control:
		hud.pivot_offset = Vector2(640.0, 360.0)
		hud.rotation_degrees = kaboom
	grados += _girar_vuelta(t)
	if ritmo_espacial:
		grados += ritmo_espacial.inclinacion(t)
	var giro := deg_to_rad(grados + kaboom)
	material_filtro.set_shader_parameter(&"u_giro", giro)
	# Lo justo para que al girar no asomen las esquinas.
	# Pantalla ancha (telefono): la imagen se acerca un poco para que el escenario no se corte en las orillas.
	var ancho_real := get_viewport().get_visible_rect().size.x
	var ancha := 1.0 + 0.6 * maxf(0.0, ancho_real / 1280.0 - 1.0)
	material_filtro.set_shader_parameter(&"u_aspecto", ancho_real / 720.0)
	acerca_base = maxf(lerpf(rampa("acerca", t, 1.03), 1.03, ojos_solos) * ancha + vuelta, 1.005 * (absf(cos(giro)) + ancho_real / 720.0 * absf(sin(giro))))
	if canales.has("negro"):
		var zoom_galaxia := ACERCA + (1.075 - ACERCA) * (kn * (1.0 - kb) if luz_color < 0 else 0.0)
		acercado += (zoom_galaxia - acercado) * minf(1.0, delta * 2.5)
		acerca_base *= acercado
	# Pedido de Damon: la intro de Chaotic Zone acerca la camara a quien aparece; fuera de la intro vale 1.
	acerca_base *= entrada.zoom
	material_filtro.set_shader_parameter(&"u_acerca", acerca_base)


static func _azar(n: float) -> float:
	var x := sin(n * 12.9898) * 43758.5453
	return x - floor(x)


## Movimientos de las flechas: vaiven, inclinacion, latido, remolino, brincos, locura y serpiente.
func _mover_flechas(t: float) -> void:
	var espacial: bool = String(Game.load_settings[&"song_name"]) == "spatial_power"
	var vivo := t >= 0.0
	# La ondulacion no dura toda la cancion: cada evento «onda»/«ebrio» del chart da una ola corta que se apaga sola,
	# y en Spatial Power se sostiene mientras Silver usa su poder (evento «gravedad»).
	var onda := maxf(_ola_corta("onda", t), 7.0 * rampa("gravedad", t, 0.0)) if vivo else 0.0
	var ebrio := _ola_corta("ebrio", t) if vivo else 0.0
	var vaiven := rampa("vaiven", t, 0.0) if vivo else 0.0
	var inclina := rampa("inclina", t, 0.0) if vivo else 0.0
	var late := rampa("late", t, 0.0) if vivo else 0.0
	var loco := rampa("loco", t, 0.0) if vivo else 0.0
	var remolino := rampa("remolino", t, 0.0) if vivo else 0.0
	# Pedido del usuario: ondulacion menos exagerada (60 % de la anterior).
	serpiente = (onda * 2.2 + ebrio * 0.8) * 0.6
	_correr_ola(get_process_delta_time())
	var b := conductor.beat
	var entero := int(floor(b))
	var pulso := exp(-4.5 * (b - entero)) * late
	var velocidad := rampa("velocidad", t, 1.0) * rampa("freno", t, 1.0)
	# «gira»: las lineas cruzan la pantalla y a media vuelta las notas cambian de sentido.
	var lado_giro := rampa("gira", t, 0.0) if vivo else 0.0
	var baja: bool = (not abajo) if (vivo and rampa("sentido", t, 0.0) > 0.5) else abajo
	if baja != baja_puesta:
		baja_puesta = baja
		if t > 0.0:
			salto_sentido = t
	var eg := ultimo("gira", t)
	if not eg.is_empty() and t >= eg["t"] + eg["s"] * 1000.0 and t - (eg["t"] + eg["s"] * 1000.0) < 300.0 and salto_sentido < eg["t"]:
		salto_sentido = eg["t"] + eg["s"] * 1000.0
	var tau := t - salto_sentido
	var abajo_de_todo: bool = (not abajo) if lado_giro > 0.5 else abajo
	if lado_giro != lado_puesto and hud:
		lado_puesto = lado_giro
		var marcador: Node = hud.get_node_or_null(^"Silver")
		if marcador:
			marcador.poner_lado(lado_giro)
	var eb := ultimo("brinca", t)
	var cae: float = 0.0
	if not eb.is_empty() and t - eb["t"] < 500.0:
		cae = 1.0 - curva("circOut", (t - eb["t"]) / 500.0)
	for lado: int in 2:
		var linea := _linea(lado)
		if linea == null or base_receptor[lado].size() < 4:
			continue
		if canales.has("velocidad") or canales.has("gira") or canales.has("negro"):
			var impulso := 1.0 + vuelo_galaxia * (0.23 if String(Game.load_settings[&"song_difficulty"]) == "hard" else 0.12) + gal_impulso if lado == 1 else 1.0
			if not (lado == 0 and en_cabeza):
				linea.scroll_speed = base_velocidad[lado] * velocidad * impulso
		if canales.has("gira") and not (lado == 0 and _cabeza_mueve(t)):
			linea.position.y = linea_y + (720.0 - linea_y - linea_y) * lado_giro
			if linea.downscroll != baja:
				linea.downscroll = baja
		var hacia := 1.0 if baja else -1.0
		for c: int in 4:
			var receptor: Receptor2D = linea.receptors[c]
			var base: Array = base_receptor[lado][c]
			# Cada lado se mece al reves del otro: se acercan y se alejan.
			var dx := vaiven * sin(b * PI / 4.0) * (1.0 if lado == 0 else -1.0)
			if serpiente != 0.0:
				dx += serpiente * sin(receptor.global_position.y * OLA_K - fase_ola[lado] + c * 0.6)
			var sube := 9.0 * pulso * hacia if (c + entero) % 2 == 0 else 0.0
			if tau >= 0.0 and tau < 1400.0:
				# Al aterrizar saltan hacia el centro de la pantalla y caen rebotando, una tras otra.
				var sr := maxf(0.0, tau / 1000.0 - c * 0.05)
				var salto := 90.0 * absf(sin(PI * sr * 2.6)) * exp(-2.6 * sr) if sr > 0.0 else 0.0
				sube += -salto if abajo_de_todo else salto
			if cae > 0.0 and eb["a"] is Array and eb["a"].size() > c:
				sube += float(eb["a"][c]) * cae
			var gira := inclina * sin(b * PI / 2.0 + c * 1.57) + remolino * fmod(b * 90.0 + c * 22.0, 360.0)
			if loco > 0.01 and lado == 1:
				# Tiemblan siempre; cada cuatro pulsos dan una vuelta y cada ocho pegan un brinco doble.
				sube += loco * 2.5 * sin(b * 21.0 + c * 2.0)
				gira += loco * 5.0 * sin(b * 17.0 + c * 1.3)
				var v := fposmod(b - c * 0.12, 4.0)
				if v < 0.95:
					gira += 360.0 * curva("quadInOut", v / 0.95) * loco
				var h := fposmod(b, 8.0)
				if h >= 6.0:
					sube -= hacia * 42.0 * loco * absf(sin(PI * (h - 6.0)))
			if lado == 1 and gal_abre != 0.0:
				dx += gal_abre * (c - 1.5) * 95.0
			if lado == 1 and vuelo_galaxia > 0.0:
				# Despegues alternados; si el carril gira de lado, cada flecha gira al reves y sigue apuntando a donde debe.
				var salto_g := fposmod(b - c * 0.13, 2.0)
				if salto_g < 0.83:
					sube -= hacia * sin(PI * salto_g / 0.83) * ((34.0 if String(Game.load_settings[&"song_difficulty"]) == "hard" else 24.0) * vuelo_galaxia + 19.0 * gal_dificultad)
				gira += 7.0 * sin(b * PI + c * 0.7) * vuelo_galaxia - gal_giro
			if lado == 0 and vuelo_galaxia > 0.0 and not canales.has("cabeza") and cancion == "timeless_duel":
				# Las de Silver salen volando del escenario, cada una por su lado y dando vueltas.
				sube += (-1.0 if c % 2 == 0 else 1.0) * (110.0 + 55.0 * c) * vuelo_galaxia
				gira += (c - 1.5) * 170.0 * vuelo_galaxia
			if espacial and lado == 1 and vivo:
				# Silver las controla con telequinesis: tiemblan sin orden, con sacudidas sueltas.
				var medio := b * 2.0
				var sacudida := exp(-6.0 * (medio - floor(medio))) * (_azar(floor(medio) * 4.0 + c) - 0.5) * 2.0
				# Pedido del usuario: el temblor va a menos de la mitad del original, para que se aprecien el fuego y las particulas.
				temblor[c] = Vector2(3.2 * sin(b * 19.0 + c * 2.4) + 1.6 * sin(b * 37.0 + c * 5.1) + 9.0 * sacudida,
						4.5 * sin(b * 23.0 + c * 1.9) + 2.5 * sin(b * 41.0 + c * 3.3) + 14.0 * sacudida) * SUAVE_TEMBLOR
				sube += temblor[c].x
				gira += temblor[c].y
			# Movimiento propio de cada cancion, al compas de su musica.
			var ritmo := _ritmo_flecha(lado, c, b)
			dx += ritmo.x
			sube += ritmo.y
			gira += ritmo.z
			# Distorsion de la escena: cada flecha da tirones de lado a destiempo, como la imagen.
			if glitch_notas > 0.0:
				var tiron := sin(t * 0.071 + c * 12.9898 + lado * 78.233)
				dx += glitch_notas * 26.0 * signf(tiron) * (1.0 if absf(tiron) > 0.35 else 0.0)
				sube += glitch_notas * 6.0 * sin(t * 0.053 + c * 4.1)
			var escala_peso := Vector2.ONE
			if gravedad and gravedad.hay and lado == 1 and vivo:
				# La gravedad hunde las flechas del jugador en cada golpe y las hace vibrar mas.
				var peso: Dictionary = gravedad.ajuste_flecha(lado, c, b, loco, hacia)
				dx += float(peso["dx"])
				sube += float(peso["sube"]) * SUAVE_TEMBLOR
				gira += float(peso["gira"]) * SUAVE_TEMBLOR
				escala_peso = peso["escala"]
			if ritmo_espacial:
				sube += hacia * 58.0 * ritmo_espacial.salto(t, b, c)
			receptor.position = base[0] + Vector2(dx, sube)
			if receptor.sprite:
				receptor.sprite.rotation_degrees = gira
				receptor.sprite.scale = base[1] * (1.0 + 0.0714 * pulso) * escala_peso


## Textura del cuerpo de la cola de un carril, girada para que corra a lo largo de una Line2D.
func _hoja_cola(nota: Note2D) -> Texture2D:
	var clave := String(nota.direction)
	if hojas_cola.has(clave):
		return hojas_cola[clave]
	var hoja: Texture2D = nota.hold_rect.texture
	var resultado: Texture2D = null
	if hoja:
		var imagen := hoja.get_image()
		if imagen:
			if imagen.is_compressed():
				imagen.decompress()
			imagen.rotate_90(CLOCKWISE)
			resultado = ImageTexture.create_from_image(imagen)
	hojas_cola[clave] = resultado
	return resultado


## Dibuja la cola de una nota larga como una linea que sigue la ola de su carril; al terminar la serpiente vuelve la cola normal.
## Cada personaje se estira un poco al empezar una nota y rebota con un resorte, se ladea hacia la direccion
## que canta y respira despacio en reposo. Todo sobre sus pies (el origen de cada personaje).
func _mover_cuerpos(t: float, delta: float) -> void:
	for c: Character in [player, opponent, spectator]:
		if not is_instance_valid(c) or not (c.sprite is AnimatedSprite2D):
			continue
		if not cuerpos.has(c):
			cuerpos[c] = {"base": c.scale, "anim": &"", "frame": -1, "x": 0.0, "v": 0.0, "lado": 0.0, "ladeo": 0.0,
					"offset": (c.sprite as AnimatedSprite2D).offset, "pos": (c.sprite as AnimatedSprite2D).position, "desfase": Vector2.ZERO}
		var e: Dictionary = cuerpos[c]
		var dibujo := c.sprite as AnimatedSprite2D
		var anim := String(dibujo.animation).to_lower()
		var canta := anim.begins_with("sing") and not anim.contains("miss")
		# Nota nueva: la animacion cambia o vuelve a empezar.
		if canta and (dibujo.animation != e["anim"] or dibujo.frame < e["frame"]):
			e["v"] = float(e["v"]) + 5.5
			e["lado"] = -1.0 if anim.contains("left") else (1.0 if anim.contains("right") else 0.0)
		e["anim"] = dibujo.animation
		e["frame"] = dibujo.frame
		# Interpolacion entre poses (pedido del usuario): cada pose trae su propio desfase y el dibujo brincaba de
		# lugar al cambiar; ahora el brinco se reparte en unos 70 ms y el dibujo sigue nitido.
		var corre: Vector2 = dibujo.offset - (e["offset"] as Vector2)
		e["offset"] = dibujo.offset
		var desfase: Vector2 = e["desfase"]
		if corre.length() > 0.5 and corre.length() < 160.0:
			desfase -= corre
		desfase = desfase.lerp(Vector2.ZERO, minf(1.0, delta * 30.0))
		if desfase.length() < 0.2:
			desfase = Vector2.ZERO
		e["desfase"] = desfase
		dibujo.position = (e["pos"] as Vector2) + desfase
		if not canta:
			e["lado"] = 0.0
		# Resorte amortiguado: x es cuanto se estira, v su velocidad.
		var x: float = e["x"]
		var v: float = e["v"]
		v += (-180.0 * x - 14.0 * v) * delta
		x += v * delta
		e["x"] = x
		e["v"] = v
		e["ladeo"] = lerpf(float(e["ladeo"]), float(e["lado"]), minf(1.0, delta * 9.0))
		var respira := 0.0 if canta else 0.006 * sin(t / 1000.0 * 2.2 + float(c.get_instance_id() % 7))
		var estira := clampf(x * 0.06, -0.05, 0.06)
		var base: Vector2 = e["base"]
		c.scale = Vector2(base.x * (1.0 - estira * 0.6), base.y * (1.0 + estira + respira))
		c.rotation_degrees = 1.6 * float(e["ladeo"])


## Cuanto avanza cada linea de notas en un cuadro; eso se vuelve el largo del desenfoque, en la hoja.
func _estela_notas(delta: float) -> void:
	if alto_hoja_notas <= 0.0:
		return
	for lado: int in 2:
		var linea := _linea(lado)
		if linea == null:
			continue
		var px := linea.get_distance_from_time(delta, linea.get_scroll_speed()) * absf(linea.global_scale.y)
		var en_hoja := px / maxf(escala_nota, 0.01) / alto_hoja_notas * FUERZA_ESTELA
		for c: int in 4:
			colores["nota"][lado * 4 + c].set_shader_parameter(&"u_estela", minf(en_hoja, 0.08))


func _cargar_pulso() -> void:
	var ruta := "res://mods/vs_silver/songs/%s/pulso.json" % cancion
	if not ResourceLoader.exists(ruta):
		return
	var datos: JSON = load(ruta)
	if datos == null or not (datos.data is Dictionary):
		return
	pulso_hz = float(datos.data.get("hz", 30.0))
	pulso_graves = datos.data.get("graves", [])
	pulso_golpes = datos.data.get("golpes", [])
	pulso_todo = datos.data.get("todo", [])


static func _muestra(lista: Array, lugar: float) -> float:
	if lista.is_empty() or lugar < 0.0:
		return 0.0
	var i := int(lugar)
	if i >= lista.size() - 1:
		return 0.0
	return lerpf(float(lista[i]), float(lista[i + 1]), lugar - float(i))


func _leer_pulso(t: float, delta: float) -> void:
	var lugar := t / 1000.0 * pulso_hz
	m_graves = lerpf(m_graves, _muestra(pulso_graves, lugar), minf(1.0, delta * 14.0))
	m_todo = lerpf(m_todo, _muestra(pulso_todo, lugar), minf(1.0, delta * 6.0))
	var g := _muestra(pulso_golpes, lugar)
	if g > 0.45 and m_golpe < 0.35:
		# Golpe nuevo: alterna de lado, para los movimientos que van y vienen.
		m_lado = -m_lado
		m_cuenta += 1
	m_golpe = maxf(g, m_golpe - delta * 5.0)
	# Pedido de Damon: en la calma de Sunset con fondo negro y luego blanco (1:30 a 1:42) no hay bombeo.
	if _calma_sin_bombeo(t):
		m_graves = 0.0
		m_todo = 0.0
		m_golpe = 0.0


func _calma_sin_bombeo(t: float) -> bool:
	return cancion == "sunset" and t >= 90000.0 and t < 102000.0


## Cada cancion tiene su movimiento de flechas, guiado por su propia musica (pedido del usuario).
## Devuelve (corrimiento x, corrimiento y, giro en grados).
func _ritmo_flecha(lado: int, carril: int, compas: float) -> Vector3:
	if pulso_golpes.is_empty() or (lado == 0 and en_cabeza):
		return Vector3.ZERO
	var centro := float(carril) - 1.5
	match cancion:
		"sunset":
			# La primera, la tranquila: las flechas flotan como sobre el agua, mas cuando la musica crece.
			return Vector3(0.0, 4.0 * m_todo * sin(compas * PI * 0.5 + carril * 0.9), 0.0)
		"chaotic_zone":
			# Nota del usuario (0:52): de 0:52 a la aurora las notas brincan freneticas de arriba abajo con cada golpe,
			# cada carril a su altura; antes y despues solo las sacude de lado.
			var t_ms := conductor.time * 1000.0
			if t_ms >= 52600.0 and t_ms < 79300.0:
				var brinco := -38.0 * m_golpe * (0.65 + 0.35 * sin(carril * 2.1 + m_cuenta * 1.7))
				return Vector3(6.0 * m_golpe * m_lado * (1.0 if carril % 2 == 0 else -1.0), brinco, 7.0 * m_golpe * m_lado)
			return Vector3(9.0 * m_golpe * m_lado, 0.0, 5.0 * m_golpe * m_lado)
		"spatial_power":
			# Telequinesis: cada bombo las separa del centro y vuelven.
			return Vector3(centro * 7.0 * m_golpe, -5.0 * m_golpe, 0.0)
		"timeless_duel":
			# Reloj: con cada bombo giran un tic, alternando de sentido.
			return Vector3(0.0, 0.0, 9.0 * m_golpe * m_lado * (1.0 if carril % 2 == 0 else -1.0))
		"absolution":
			# Una ola recorre los cuatro carriles con cada bombo.
			return Vector3(0.0, -11.0 * m_golpe * maxf(0.0, sin(PI * clampf(1.0 - m_golpe + carril * 0.18, 0.0, 1.0))), 0.0)
		"endless_encore_remix":
			# Ecualizador: cada carril sube con los graves a su propia altura.
			return Vector3(0.0, -10.0 * m_graves * (0.55 + 0.45 * sin(carril * 1.7 + m_cuenta * 0.9)), 0.0)
	return Vector3.ZERO


## Y cada cancion tiene un efecto de escena que late con su musica.
func _efecto_de_cancion(_t: float) -> void:
	if pulso_golpes.is_empty() or material_filtro == null:
		return
	match cancion:
		"sunset":
			# El sol respira con la musica: sus rayos se abren cuando crece y se recogen cuando baja.
			if material_haces and haces and haces.visible:
				var base_sol: float = rayos.modulate.a / 0.34
				material_haces.set_shader_parameter(&"u_fuerza", base_sol * (0.80 + 0.55 * m_todo + 0.25 * m_golpe))
		"chaotic_zone":
			# Cada bombo abre los colores de la imagen un instante.
			var prisma: float = material_filtro.get_shader_parameter(&"u_prisma")
			material_filtro.set_shader_parameter(&"u_prisma", maxf(prisma, 0.55 * m_golpe))
		"spatial_power":
			# El aura de Silver late con los graves.
			if espacial and espacial.hay:
				espacial.golpe_aura = maxf(espacial.golpe_aura, 0.8 * m_golpe)
		"timeless_duel":
			# La franja de luz y sus motas (escenario de particulas) saltan con cada bombo.
			if fondos and fondos.banda and fondos.banda.visible:
				fondos.banda.scale.y *= 1.0 + 0.6 * m_golpe
				fondos.motas_banda.speed_scale += 1.5 * m_golpe
		"absolution":
			# La luz de la escena late: la vineta se abre en cada bombo y se cierra despacio.
			material_filtro.set_shader_parameter(&"u_vineta", maxf(0.0, vineta_base + 0.16 - 0.30 * m_golpe))
		"endless_encore_remix":
			# La ciudad es un ecualizador: sus ventanas se encienden con los graves.
			if ciudad_luz:
				var base_ciudad: float = ciudad_luz.get_shader_parameter(&"uFuerza")
				ciudad_luz.set_shader_parameter(&"uFuerza", base_ciudad * (0.65 + 0.9 * m_graves))
			if lampara:
				lampara.modulate.a = minf(1.0, lampara.modulate.a * (0.75 + 0.6 * m_graves))


## Guarda el corrimiento de cada receptor respecto de su lugar, para que las notas lo repitan con retraso.
func _guardar_historia(t: float, rival: Strumline2D, jugador: Strumline2D) -> void:
	var se_mueve := false
	for lado: int in 2:
		var linea: Strumline2D = rival if lado == 0 else jugador
		if base_receptor[lado].size() < 4:
			continue
		for c: int in mini(4, linea.receptors.size()):
			var lista: Array = historia[lado][c]
			var dx: float = linea.receptors[c].position.x - (base_receptor[lado][c][0] as Vector2).x
			if not lista.is_empty() and t < (lista[lista.size() - 1] as Vector2).x:
				lista.clear()
			lista.push_back(Vector2(t, dx))
			while lista.size() > 2 and t - (lista[0] as Vector2).x > 1400.0:
				lista.pop_front()
			for v: Vector2 in lista:
				if absf(v.y - dx) > 0.5:
					se_mueve = true
					break
	cuerda_activa = se_mueve


## Cuanto se corre lo que esta a «distancia» pixeles del receptor: lo que el receptor hizo hace un rato, menos lo de ahora.
func _cuerda(lado: int, carril: int, t: float, distancia: float) -> float:
	var lista: Array = historia[lado][carril]
	if lista.size() < 2:
		return 0.0
	var ahora: float = (lista[lista.size() - 1] as Vector2).y
	var cuando := t - distancia * RETRASO_CUERDA
	var antes: float = (lista[0] as Vector2).y
	# Busqueda binaria (la lista va ordenada por tiempo): antes se recorria entera por cada punto de cada cola.
	var lo := 0
	var hi := lista.size() - 1
	if (lista[0] as Vector2).x <= cuando:
		while hi - lo > 1:
			var m := (lo + hi) >> 1
			if (lista[m] as Vector2).x <= cuando:
				lo = m
			else:
				hi = m
		var a: Vector2 = lista[lo]
		var b: Vector2 = lista[hi]
		antes = lerpf(a.y, b.y, clampf((cuando - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0))
	return antes - ahora


func _ondular_cola(nota: Note2D, lado: int, carril: int, fase: float, base: float, activa: bool, t: float = 0.0, distancia: float = 0.0) -> void:
	var linea: Line2D = nota.get_node_or_null(^"ColaOndulada")
	if SilverMenus.args().has("--sin=colas"):
		activa = false
	if not activa or not is_instance_valid(nota.data) or nota.data.length <= 0.0:
		if linea:
			linea.queue_free()
			nota.hold_clip.visible = true
		return
	var hoja := _hoja_cola(nota)
	if hoja == null:
		return
	if linea == null:
		linea = Line2D.new()
		linea.name = "ColaOndulada"
		linea.texture = hoja
		linea.texture_mode = Line2D.LINE_TEXTURE_TILE
		linea.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		linea.width = nota.hold_clip.size.x
		linea.joint_mode = Line2D.LINE_JOINT_ROUND
		linea.end_cap_mode = Line2D.LINE_CAP_ROUND
		linea.material = colores["cola"][lado * 4 + carril]
		linea.show_behind_parent = true
		nota.add_child(linea)
		nota.move_child(linea, 0)
		# La punta de la cola, la misma pieza que usa la cola normal, va al final de la linea.
		var punta := Sprite2D.new()
		punta.name = "Punta"
		punta.texture = nota.hold_tail.texture
		punta.centered = false
		punta.material = linea.material
		linea.add_child(punta)
	nota.hold_clip.visible = false
	# Lo que queda de cola: entera mientras viene; mientras se sostiene, lo que aun no pasa por el receptor.
	var largo: float = nota.hold_clip.size.y + minf(0.0, nota.hold_rect.position.y)
	var sentido: float = nota.hold_clip.scale.y
	var propio := sin(nota.global_position.y * OLA_K - fase + carril * 0.6)
	var puntos := PackedVector2Array()
	var paso := 14.0
	var n := maxi(1, int(ceil(maxf(0.0, largo) / paso)))
	# La cola se mueve sola: una ondita corre por ella desde la nota hacia la punta, como un latigo.
	var vibra := Time.get_ticks_msec() * 0.001 * COLA_VIBRA
	for k: int in n + 1:
		var y := minf(largo, k * paso) * sentido
		var ola := sin((nota.global_position.y + y) * OLA_K - fase + carril * 0.6)
		# Mientras se sostiene, la nota esta clavada en el receptor: la curva se mide desde el.
		var origen := base if nota.data.state == NoteData.NoteState.HELD else propio
		var lejos := absf(y)
		var latigo := COLA_LATIGO * (sin(lejos * 0.03 - vibra) - sin(-vibra)) * smoothstep(0.0, 120.0, lejos)
		# La cola tambien sigue al receptor como cuerda: lo de la nota ya se aplico, aqui solo lo que falta por punto.
		var cuerda := 0.0
		if cuerda_activa:
			var de_nota := 0.0 if nota.data.state == NoteData.NoteState.HELD else _cuerda(lado, carril, t, absf(distancia))
			cuerda = _cuerda(lado, carril, t, absf(distancia + y)) - de_nota
		puntos.push_back(Vector2(serpiente * (ola - origen + latigo) + cuerda, y))
	linea.points = puntos
	linea.end_cap_mode = Line2D.LINE_CAP_NONE
	var punta: Sprite2D = linea.get_node_or_null(^"Punta")
	if punta and punta.texture and puntos.size() >= 2:
		var fin := puntos[puntos.size() - 1]
		var rumbo := (fin - puntos[puntos.size() - 2]).normalized()
		var medida := punta.texture.get_size()
		var alto: float = nota.hold_tail.size.y
		punta.scale = Vector2(linea.width / medida.x, alto / medida.y)
		# La pieza apunta hacia abajo en su dibujo: se gira para seguir el rumbo del final de la cola.
		punta.rotation = rumbo.angle() - PI / 2.0
		# Se mete 3 px en la cola para que no quede una rayita entre la cola y su punta.
		punta.position = fin - rumbo * 3.0 - Vector2(linea.width / 2.0, 0.0).rotated(punta.rotation)
	linea.visible = largo > 1.0
	linea.modulate.a = nota.hold_clip.modulate.a


## Verdadero desde que las flechas de Silver saltan hasta que vuelven a su lugar.
func _cabeza_mueve(t: float) -> bool:
	if not canales.has("cabeza") or t < 0.0:
		return false
	var e := ultimo("cabeza", t)
	return not e.is_empty() and (float(e["a"]) == 1.0 or t - e["t"] < 1000.0)


## Pasa la linea de Silver del frente de la pantalla al escenario, detras de el, o de regreso.
func _mudar(al_escenario: bool) -> void:
	if en_cabeza == al_escenario:
		return
	var linea := _linea(0)
	en_cabeza = al_escenario
	if al_escenario:
		padre_linea = linea.get_parent()
		indice_linea = linea.get_index()
		linea.reparent(stage, false)
		linea.z_index = opponent.z_index - 3
		linea.scale = Vector2(0.78, 0.78)
	else:
		linea.reparent(padre_linea, false)
		padre_linea.move_child(linea, indice_linea)
		linea.z_index = 0
		linea.scale = Vector2.ONE


## La ola de cada lado avanza a la misma velocidad que sus notas (en su sentido de caida), y un poco menos,
## para que las notas se vean viajar montadas en la onda y la onda llegue a los receptores.
func _correr_ola(delta: float) -> void:
	for lado: int in 2:
		var linea := _linea(lado)
		if linea == null:
			continue
		var cae := -linea.scroll_speed * Strumline2D.FNF_SCROLL_DISTANCE_MULT * (-1.0 if linea.downscroll else 1.0) * linea.global_scale.y
		fase_ola[lado] = fmod(fase_ola[lado] + OLA_K * cae * OLA_ACOMPANA * delta, TAU * 1000.0)


## Carriles: la serpiente que ondula las notas, las flechas del jugador al centro, el vuelo de la galaxia
## y el salto de las flechas de Silver detras de su cabeza.
func _mover_carriles(t: float, delta: float) -> void:
	var galaxia := kn * (1.0 - kb) if luz_color < 0 else 0.0
	vuelo_galaxia = 0.0 if t < 0.0 else lerpf(vuelo_galaxia, galaxia, minf(1.0, delta * 10.0))
	if absf(galaxia - vuelo_galaxia) < 0.005:
		vuelo_galaxia = galaxia
	_preparar_vuelo(t, delta)
	_mover_camara_galaxia()
	var jugador := _linea(1)
	var rival := _linea(0)
	if jugador == null or rival == null:
		return
	# Serpiente: cada nota se corre segun su altura, medido desde su receptor (ahi no se mueve),
	# y la cola de las notas largas se curva siguiendo la misma ola.
	_guardar_historia(t, rival, jugador)
	var ondula := (serpiente > 0.01 or cuerda_activa) and t >= 0.0
	if ondula or colas_onduladas:
		colas_onduladas = ondula
		for linea: Strumline2D in [rival, jugador]:
			var lado := 0 if linea == rival else 1
			var fase := fase_ola[lado]
			for c: int in mini(4, linea.receptors.size()):
				var receptor: Receptor2D = linea.receptors[c]
				var base := sin(receptor.global_position.y * OLA_K - fase + c * 0.6)
				for nota: Note2D in receptor.notes:
					if not is_instance_valid(nota):
						continue
					var activa := ondula and not (lado == 0 and en_cabeza) and not (lado == 1 and galaxia_activa)
					if activa:
						nota.position.x += serpiente * (sin(nota.global_position.y * OLA_K - fase + c * 0.6) - base)
						nota.position.x += _cuerda(lado, c, t, absf(nota.global_position.y - receptor.global_position.y))
					_ondular_cola(nota, lado, c, fase, base, activa, t, nota.global_position.y - receptor.global_position.y)
	# 1:23 de Spatial Power: las notas saltan con sus receptores y ademas por su cuenta mientras vienen lejos.
	if ritmo_espacial and t >= ritmo_espacial.SALTAN.x and t < ritmo_espacial.SALTAN.y:
		for linea: Strumline2D in [rival, jugador]:
			for c: int in mini(4, linea.receptors.size()):
				var receptor: Receptor2D = linea.receptors[c]
				var brinco: float = 34.0 * ritmo_espacial.salto(t, conductor.beat, c + 1) * (1.0 if linea.downscroll else -1.0)
				for nota: Note2D in receptor.notes:
					if is_instance_valid(nota):
						nota.position.y += brinco * smoothstep(90.0, 260.0, absf(nota.position.y - receptor.position.y))
	# En Spatial Power las notas del jugador vienen bamboleandose y se calman al llegar a su receptor.
	if gravedad and cancion == "spatial_power" and t >= 0.0 and not galaxia_activa:
		for c: int in mini(4, jugador.receptors.size()):
			var receptor: Receptor2D = jugador.receptors[c]
			for nota: Note2D in receptor.notes:
				if not is_instance_valid(nota) or not (nota.animated_node is Node2D):
					continue
				var aj: Dictionary = gravedad.ajuste_nota(t, c, nota.global_position.y, receptor.global_position.y)
				nota.animated_node.rotation_degrees = float(aj["gira"]) * SUAVE_TEMBLOR
				nota.position.y += float(aj["sube"]) * SUAVE_TEMBLOR
	# Todo el grupo del jugador se corre junto al centro.
	var sale := maxf(rampa("centro", t, 0.0) if t >= 0.0 else 0.0, vuelo_galaxia)
	jugador.position.x = casa_x[1] + sale * al_centro
	if not canales.has("cabeza"):
		# En la galaxia las flechas de Silver se van de la pantalla.
		if canales.has("negro"):
			rival.position.x = casa_x[0] - 690.0 * vuelo_galaxia
			rival.visible = vuelo_galaxia < 0.97
		return
	if not _cabeza_mueve(t):
		if espalda_puesta or en_cabeza:
			espalda_puesta = false
			_mudar(false)
			rival.position = Vector2(casa_x[0], linea_y)
			rival.downscroll = abajo
			rival.scroll_speed = base_velocidad[0]
			for receptor: Receptor2D in rival.receptors:
				receptor.scale = Vector2.ONE
				receptor.modulate.a = 1.0
				for nota: Note2D in receptor.notes:
					if is_instance_valid(nota):
						nota.modulate.a = NOTA_SILVER
		return
	espalda_puesta = true
	_a_la_espalda(t, rival)


## Notas a la espalda de Silver (pedido del usuario: mejor transicion, receptores vivos y notas que solo aparecen ya cerca).
## Ida: las flechas se van de la pantalla una tras otra haciendose chicas y brotan de su espalda en abanico.
## Vuelta: se recogen en su espalda y caen rebotando a su lugar.
const NOTA_SILVER := 0.5
const SE_VA := 600.0
const RECOGE := 430.0
func _a_la_espalda(t: float, rival: Strumline2D) -> void:
	var e := ultimo("cabeza", t)
	var pasa: float = t - e["t"]
	var va: bool = float(e["a"]) == 1.0
	var en_pantalla := pasa < SE_VA if va else pasa >= RECOGE
	_mudar(not en_pantalla)
	if en_pantalla:
		rival.position = Vector2(casa_x[0], linea_y)
		rival.downscroll = abajo
		rival.scroll_speed = base_velocidad[0]
		var notas := 1.0 - smoothstep(0.0, 0.35, pasa / SE_VA) if va else smoothstep(0.80, 1.0, pasa / 1000.0)
		for c: int in mini(4, rival.receptors.size()):
			var receptor: Receptor2D = rival.receptors[c]
			var k := clampf((pasa - c * 70.0) / 380.0, 0.0, 1.0) if va else clampf((pasa - RECOGE - c * 60.0) / 380.0, 0.0, 1.0)
			var lejos := k * k if va else 1.0 - _rebota(k)
			receptor.position += Vector2(-(c - 1.5) * 46.0 * lejos, -(linea_y + 240.0) * lejos)
			receptor.scale = Vector2.ONE * lerpf(1.0, 0.35 if va else 0.70, lejos)
			receptor.modulate.a = 1.0 - smoothstep(0.55, 1.0, k) if va else smoothstep(0.0, 0.25, k)
			if receptor.sprite:
				receptor.sprite.rotation_degrees += 360.0 * lejos
			for nota: Note2D in receptor.notes:
				if is_instance_valid(nota):
					nota.modulate.a = NOTA_SILVER * notas
		return
	# Siempre en up scroll: las notas suben por detras de el.
	var dibujo: AnimatedSprite2D = opponent.sprite
	var cuadro := dibujo.sprite_frames.get_frame_texture(dibujo.animation, dibujo.frame)
	var alto: float = cuadro.get_height() * absf(dibujo.global_scale.y) if cuadro else 490.0
	# El alto cambia con cada pose: se sigue despacio para que las flechas no brinquen.
	alto_espalda = alto if alto_espalda <= 0.0 or pasa < SE_VA + 40.0 else lerpf(alto_espalda, alto, 0.06)
	rival.position = Vector2(opponent.global_position.x + 28.0, opponent.global_position.y - alto_espalda - 94.0)
	rival.downscroll = false
	rival.scroll_speed = base_velocidad[0] * 0.8
	var b := conductor.beat
	for c: int in mini(4, rival.receptors.size()):
		var receptor: Receptor2D = rival.receptors[c]
		var lado := c - 1.5
		var turno := absf(lado) - 0.5
		var k := clampf((pasa - SE_VA - turno * 90.0) / 560.0, 0.0, 1.0) if va else 1.0 - clampf((pasa - turno * 60.0) / 340.0, 0.0, 1.0)
		var abre := 1.0 + 2.3 * pow(k - 1.0, 3.0) + 1.3 * pow(k - 1.0, 2.0) if va else k * k * (3.0 - 2.0 * k)
		# Vivas: en abanico, cada una flota por su cuenta y el abanico se abre y se cierra cada cuatro pulsos.
		var flota := Vector2(lado * (9.0 + 11.0 * sin(b * PI / 4.0)) + 5.0 * sin(t * 0.0019 + c * 1.7),
				lado * lado * 15.0 - 17.0 + 13.0 * sin(t * 0.0027 + c * 1.1))
		var casa := receptor.position + flota
		var origen := Vector2(casa.x - lado * 105.0, casa.y + 330.0)
		receptor.position = origen.lerp(casa, abre)
		receptor.scale = Vector2.ONE * lerpf(0.15, 1.0, abre)
		receptor.modulate.a = smoothstep(0.0, 0.35, k)
		if receptor.sprite:
			receptor.sprite.rotation_degrees += lado * 7.0 + 6.0 * sin(t * 0.0023 + c * 1.3) + lado * 150.0 * (1.0 - k)
		for nota: Note2D in receptor.notes:
			if is_instance_valid(nota):
				nota.modulate.a = 0.85 * (1.0 - smoothstep(130.0, 300.0, absf(nota.position.y - receptor.position.y))) * smoothstep(0.75, 1.0, k)


var alto_espalda: float = 0.0


## Caida con rebote: 0 arriba, 1 en su lugar.
static func _rebota(k: float) -> float:
	if k < 0.55:
		return pow(k / 0.55, 2.0)
	if k < 0.82:
		return 1.0 - 0.13 * sin(PI * (k - 0.55) / 0.27)
	return 1.0 - 0.035 * sin(PI * (k - 0.82) / 0.18)


func _armar_camara_galaxia() -> void:
	if not canales.has("negro") or hud == null:
		return
	lienzo_galaxia = SubViewport.new()
	lienzo_galaxia.size = Vector2i(1280, 720)
	lienzo_galaxia.transparent_bg = true
	lienzo_galaxia.render_target_update_mode = SubViewport.UPDATE_DISABLED
	lienzo_galaxia.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(lienzo_galaxia)
	salida_galaxia = TextureRect.new()
	salida_galaxia.texture = lienzo_galaxia.get_texture()
	salida_galaxia.size = Vector2(1280.0, 720.0)
	salida_galaxia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	salida_galaxia.visible = false
	perspectiva = ShaderMaterial.new()
	perspectiva.shader = load("res://mods/vs_silver/shaders/notas_galaxia.gdshader")
	perspectiva.set_shader_parameter(&"bitmap", lienzo_galaxia.get_texture())
	perspectiva.set_shader_parameter(&"uTransforma", Vector4(1.0, 0.0, 0.0, 0.0))
	perspectiva.set_shader_parameter(&"uDireccion", 1.0)
	perspectiva.set_shader_parameter(&"uCerca", 60.0)
	salida_galaxia.material = perspectiva
	hud.add_child(salida_galaxia)


## El cambio de figura sigue el tiempo del evento, para que reintentar o saltar al tramo de el mismo patron.
func _preparar_vuelo(t: float, delta: float) -> void:
	if vuelo_galaxia <= 0.0:
		gal_giro = 0.0
		gal_zoom = 1.0
		gal_oculta = 0.0
		gal_abre = 0.0
		gal_prof = 0.0
		gal_desvio = 0.0
		gal_dificultad = 0.0
		gal_impulso = 0.0
		return
	var fuerza := 0.0
	if cancion == "timeless_duel":
		fuerza = 1.0 if String(Game.load_settings[&"song_difficulty"]) == "hard" else 0.65
	var fase := 0
	if fuerza > 0.0:
		var e := ultimo("negro", t)
		if not e.is_empty() and float(e["a"]) == 1.0:
			var pulsos: float = (t - e["t"]) / 1000.0 * conductor.tempo / 60.0
			fase = int(floor(maxf(0.0, pulsos) / 2.5)) % 6
	gal_dificultad = vuelo_galaxia * fuerza
	var k := minf(1.0, delta * 10.0)
	gal_giro += (GAL_GIRO[fase] * gal_dificultad - gal_giro) * k
	gal_zoom += (1.0 + (GAL_ZOOM[fase] - 1.0) * gal_dificultad - gal_zoom) * k
	gal_oculta += (GAL_OCULTA[fase] * gal_dificultad - gal_oculta) * k
	gal_abre += (GAL_ABRE[fase] * gal_dificultad - gal_abre) * k
	gal_prof += (vuelo_galaxia + (GAL_PROF[fase] - 1.0) * gal_dificultad - gal_prof) * k
	gal_desvio += (54.0 * vuelo_galaxia + (GAL_DESVIO[fase] - 54.0) * gal_dificultad - gal_desvio) * k
	gal_impulso += (GAL_IMPULSO[fase] * gal_dificultad - gal_impulso) * k
	# Boyfriend tiembla de nervios mientras dura la galaxia.
	for p: Dictionary in bordes:
		if p["q"] == "bf":
			p["m"].set_shader_parameter(&"u_ola", 1.75 * vuelo_galaxia + 1.30 * gal_dificultad)
			p["m"].set_shader_parameter(&"u_tiempo", t / 500.0)


## En la galaxia las notas del jugador se dibujan en su propio lienzo y se proyectan sobre un plano que se aleja.
func _mover_camara_galaxia() -> void:
	if lienzo_galaxia == null:
		return
	var linea := _linea(1)
	if linea == null:
		return
	var activa := vuelo_galaxia > 0.0
	if activa != galaxia_activa:
		galaxia_activa = activa
		salida_galaxia.visible = activa
		lienzo_galaxia.render_target_update_mode = SubViewport.UPDATE_ALWAYS if activa else SubViewport.UPDATE_DISABLED
		if activa:
			padre_jugador = linea.get_parent()
			indice_jugador = linea.get_index()
			linea.reparent(lienzo_galaxia, false)
		else:
			linea.reparent(padre_jugador, false)
			padre_jugador.move_child(linea, indice_jugador)
			for receptor: Receptor2D in linea.receptors:
				receptor.modulate.a = 1.0
			for p: Dictionary in bordes:
				if p["q"] == "bf":
					p["m"].set_shader_parameter(&"u_ola", 0.0)
	if not activa:
		return
	for receptor: Receptor2D in linea.receptors:
		receptor.modulate.a = 1.0 - 0.67 * gal_oculta
	var centro := linea.position.x
	var altura := linea.position.y
	var sentido := -1.0 if linea.downscroll else 1.0
	var crece := minf(1.0, (gal_zoom - 1.0) / 0.48)
	# El giro y el zoom viajan en el mismo sombreador.
	var rad := deg_to_rad(gal_giro)
	perspectiva.set_shader_parameter(&"uTransforma", Vector4(cos(rad) / gal_zoom, sin(rad) / gal_zoom,
			(centro - 640.0) * crece, ((altura - 360.0) + sentido * 155.0 / gal_zoom) * crece))
	perspectiva.set_shader_parameter(&"uReceptor", Vector2(centro, altura))
	var margen := 58.0
	for receptor: Receptor2D in linea.receptors:
		margen = maxf(margen, sentido * (receptor.position.y) + 65.0)
	perspectiva.set_shader_parameter(&"uCerca", margen)
	perspectiva.set_shader_parameter(&"uProfundidad", gal_prof)
	perspectiva.set_shader_parameter(&"uDesvio", gal_desvio)
	perspectiva.set_shader_parameter(&"uDireccion", sentido)
	perspectiva.set_shader_parameter(&"uPulso", conductor.beat * 1.6)


## «late» da un golpe de camara por pulso; «latido» (Sunset) lo prende, lo apaga o lo deja uno si y uno no.
func _on_beat_hit(_beat: int) -> void:
	if not is_instance_valid(conductor):
		return
	var t := conductor.time * 1000.0
	var fuerza := Vector2.ZERO
	if not canales.has("latido"):
		if rampa("late", t, 0.0) > 0.5:
			fuerza = Vector2(0.016, 0.015)
	else:
		var anda := true
		var pares := false
		for e: Dictionary in canales["latido"]:
			if e["t"] > t:
				break
			if e["a"] is String and e["a"] == "on":
				anda = true
			elif e["a"] is String and e["a"] == "off":
				anda = false
			else:
				pares = e["a"] is String and e["a"] == "pares"
		latidos += 1
		if anda and (not pares or latidos % 2 == 0):
			fuerza = Vector2(0.05, 0.06)
	if _calma_sin_bombeo(t):
		fuerza = Vector2.ZERO
	if fuerza != Vector2.ZERO and camera and camera.zoom.x < 1.35:
		camera.zoom += Vector2.ONE * fuerza.x
		if hud is Control:
			hud.scale += Vector2.ONE * fuerza.y


## Cuando una nota larga termina sale el rombo de la salpicadura y suelta estrellitas de su color.
func _fin_de_cola(lado_clave: StringName, carril: int) -> void:
	var lado := 1 if lado_clave == &"player" else 0
	var linea := _linea(lado)
	if linea == null or carril >= linea.receptors.size():
		return
	var receptor: Receptor2D = linea.receptors[carril]
	receptor.play_splash()
	var color := Color((PALETA_BF if lado == 1 else PALETA_SILVER)[carril][1])
	# Mejora con particulas de Godot: un anillo de chispas finas ademas de las estrellitas.
	var chispas := CPUParticles2D.new()
	chispas.amount = 16
	chispas.lifetime = 0.5
	chispas.one_shot = true
	chispas.explosiveness = 1.0
	chispas.direction = Vector2(0.0, -1.0)
	chispas.spread = 180.0
	chispas.initial_velocity_min = 140.0
	chispas.initial_velocity_max = 320.0
	chispas.gravity = Vector2(0.0, 420.0)
	chispas.damping_min = 120.0
	chispas.damping_max = 220.0
	chispas.scale_amount_min = 2.0
	chispas.scale_amount_max = 4.5
	chispas.color = color.lerp(Color.WHITE, 0.4)
	var apaga := Gradient.new()
	apaga.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	chispas.color_ramp = apaga
	var suma_chispas := CanvasItemMaterial.new()
	suma_chispas.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	chispas.material = suma_chispas
	chispas.z_index = 3
	receptor.add_child(chispas)
	chispas.emitting = true
	chispas.finished.connect(chispas.queue_free)
	var extra := CanvasItemMaterial.new()
	extra.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for j: int in 6:
		var s := Sprite2D.new()
		s.texture = estrellita
		s.material = extra
		s.modulate = color
		s.z_index = 2
		receptor.add_child(s)
		var angulo := TAU * (j / 6.0) + randf() * 0.6
		var velocidad := 260.0 + randf() * 220.0
		# Frena con curva expoOut en 0.625 s: recorre mas o menos velocidad * 0.09.
		var destino := Vector2(cos(angulo), sin(angulo)) * velocidad * 0.09 + Vector2(0.0, 20.0)
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, ^"position", destino, 0.625).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, ^"scale", Vector2(0.4, 0.4), 0.625)
		tw.tween_property(s, ^"rotation_degrees", 137.0, 0.625)
		tw.tween_property(s, ^"modulate:a", 0.0, 0.625)
		tw.chain().tween_callback(s.queue_free)


# ---------- Luz del sol: contraluz, sombras, rayos y destello de lente ----------

func _armar_luz() -> void:
	if not is_instance_valid(stage):
		return
	bordes.clear()
	sombras.clear()
	var lista := {"gf": spectator, "dad": opponent, "bf": player}
	for q: String in lista:
		var c: Character = lista[q]
		if not is_instance_valid(c) or not (c.sprite is AnimatedSprite2D):
			continue
		var m := ShaderMaterial.new()
		m.shader = load("res://mods/vs_silver/shaders/personaje.gdshader")
		m.set_shader_parameter(&"u_borde", Vector3(1.0, 0.45, 0.66) if noche else Vector3(1.0, 0.84, 0.50))
		m.set_shader_parameter(&"u_sombra", Vector3(0.40, 0.33, 0.56) if noche else Vector3(0.47, 0.38, 0.47))
		# El sol esta al centro y atras: a cada quien le pega del lado de adentro.
		var lado := 17.0 if q == "dad" else (-11.0 if q == "bf" else 0.0)
		m.set_shader_parameter(&"u_hacia", Vector2(lado, -9.0 if q == "bf" else -14.0))
		c.sprite.material = m
		bordes.push_back({"q": q, "c": c, "m": m, "f": -9.0})

		# La sombra es el mismo dibujo, de cabeza, negro y aplastado sobre el piso.
		var s := AnimatedSprite2D.new()
		s.sprite_frames = c.sprite.sprite_frames
		s.centered = false
		s.flip_v = true
		s.modulate = Color(0.0, 0.0, 0.0, 0.4)
		s.z_index = 40
		stage.add_child(s)
		s.visible = false
		sombras.push_back({"s": s, "c": c, "d": SOMBRAS[q], "q": "silver" if q == "dad" else q})

	_compensar_texturas()
	mar = stage.get_node_or_null(^"Mar/Sprite")
	if mar == null:
		return
	# El mar se mece con olas y refleja el cielo; las ventanas de los edificios se encienden (costa.gdshader).
	agua = ShaderMaterial.new()
	agua.shader = load("res://mods/vs_silver/shaders/mar.gdshader")
	agua.set_shader_parameter(&"uNoche", 1.0 if noche else 0.0)
	mar.material = agua
	cielo = stage.get_node_or_null(^"Cielo/Sprite")
	if cielo:
		# Pedido de Damon: unas pocas estrellas tranquilas que titilan en lo alto y oscuro del cielo.
		estrellas = ShaderMaterial.new()
		estrellas.shader = load("res://mods/vs_silver/shaders/estrellas_cielo.gdshader")
		cielo.material = estrellas
		agua.set_shader_parameter(&"uCielo", cielo.texture)
		agua.set_shader_parameter(&"uConCielo", 1.0)
	var edificios: Sprite2D = stage.get_node_or_null(^"Edificios/Sprite")
	if edificios:
		ciudad_luz = ShaderMaterial.new()
		ciudad_luz.shader = load("res://mods/vs_silver/shaders/costa.gdshader")
		ciudad_luz.set_shader_parameter(&"uNoche", 1.0 if noche else 0.0)
		ciudad_luz.set_shader_parameter(&"uCiudad", 1.0)
		edificios.material = ciudad_luz
	nubes = stage.get_node_or_null(^"Nubes/Sprite")
	if nubes:
		nubes_base = nubes.position
	madera = stage.get_node_or_null(^"Madera/Sprite")
	if madera:
		material_madera = ShaderMaterial.new()
		material_madera.shader = load("res://mods/vs_silver/shaders/barandal.gdshader")
		var ancho_mar := mar.texture.get_width() * mar.scale.x
		var ancho_madera := madera.texture.get_width() * madera.scale.x
		material_madera.set_shader_parameter(&"u_sol", (mar.position.x + ancho_mar * 0.5 - madera.position.x) / ancho_madera)
		madera.material = material_madera
		if stage.scene_file_path.contains("nightfall"):
			# De noche una tira de luces LED corre a lo largo del barandal y parpadea como con corriente.
			lampara = Sprite2D.new()
			lampara.texture = load("res://mods/vs_silver/stages/lampara_led.png")
			lampara.centered = false
			var ancho := madera.texture.get_width() * madera.scale.x
			var alto := madera.texture.get_height() * madera.scale.y
			lampara.scale = Vector2(ancho / lampara.texture.get_width(), alto * 0.1238 / lampara.texture.get_height())
			lampara.position = madera.position + Vector2(0.0, alto * 0.332 - alto * 0.1238 * 0.5)
			var suma_led := CanvasItemMaterial.new()
			suma_led.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			lampara.material = suma_led
			lampara.z_index = 2
			madera.get_parent().add_child(lampara)
	var capa_rayos := Parallax2D.new()
	capa_rayos.scroll_scale = mar.get_parent().scroll_scale
	capa_rayos.z_index = 35
	stage.add_child(capa_rayos)
	# «rayos» ya no dibuja nada: solo marca donde esta el sol. La luz la hace rayos_sol.gdshader.
	rayos = Sprite2D.new()
	var medida_mar := mar.texture.get_size() * mar.scale
	rayos.position = mar.position + Vector2(medida_mar.x * 0.5, medida_mar.y * (0.31 if noche else 0.236))
	capa_rayos.add_child(rayos)
	_armar_haces(capa_rayos.z_index)
	_armar_agua(medida_mar)

	# El reflejo optico se mueve en sentido opuesto al sol cuando la camara panea.
	var capa_lente := Parallax2D.new()
	capa_lente.scroll_scale = -capa_rayos.scroll_scale
	capa_lente.z_index = 38
	stage.add_child(capa_lente)
	lente = ColorRect.new()
	lente.size = Vector2(3200.0, 1800.0)
	lente.position = Vector2(1280.0, 720.0) - rayos.position - lente.size * 0.5
	lente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	material_lente = ShaderMaterial.new()
	material_lente.shader = load("res://mods/vs_silver/shaders/destello_lente.gdshader")
	lente.material = material_lente
	capa_lente.add_child(lente)


## Modo fijo: un cuadrito por cada luz del destello de lente (cinco reflejos, el aro y la raya), en el mismo lugar
## donde el sombreador las pinta. Los numeros son los de destello_lente.gdshader.
func _acomodar_lente(centro: Vector2, zoom: float) -> void:
	var puntos := PackedVector2Array()
	var lugares := PackedVector2Array()
	var caras: Array = []
	# Centro (en pixeles del sombreador, desde el punto espejo del sol) y media medida de cada cuadrito.
	var cajas: Array[Array] = []
	var donde: Array[float] = [0.34, 0.58, 0.80, 1.04, 1.22]
	var radio: Array[float] = [10.0, 6.0, 24.0, 36.0, 15.0]
	for i: int in donde.size():
		cajas.push_back([-2.0 * centro * (1.0 - donde[i]), Vector2.ONE * radio[i] * 1.25])
	cajas.push_back([Vector2.ZERO, Vector2.ONE * 100.0])
	cajas.push_back([-centro, Vector2(900.0, 18.0)])
	for caja: Array in cajas:
		var c: Vector2 = caja[0]
		var m: Vector2 = caja[1]
		var n := puntos.size()
		for esquina: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
			var q: Vector2 = c + m * esquina
			var uv: Vector2 = q / (LENTE_MEDIDA * zoom) + Vector2(0.5, 0.5)
			lugares.push_back(uv)
			puntos.push_back(uv * LENTE_MEDIDA)
		caras.push_back(PackedInt32Array([n, n + 1, n + 2, n + 3]))
	lente_piezas.polygon = puntos
	lente_piezas.uv = lugares
	lente_piezas.polygons = caras


## Rayos de sol: una pieza del tamano de la pantalla, sobre el escenario y detras de los personajes,
## que lee lo ya dibujado y saca de ahi los haces de luz.
func _armar_haces(z: int) -> void:
	# Mejora de rendimiento: la luz se calcula en un lienzo de 640x360 (un cuarto de los pixeles) y se agranda;
	# como es un resplandor suave no se nota la diferencia. Lee la pantalla del cuadro anterior.
	lienzo_haces = SubViewport.new()
	lienzo_haces.size = Vector2i(640, 360)
	lienzo_haces.transparent_bg = true
	lienzo_haces.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(lienzo_haces)
	var dentro := ColorRect.new()
	dentro.size = Vector2(640.0, 360.0)
	material_haces = ShaderMaterial.new()
	material_haces.shader = load("res://mods/vs_silver/shaders/rayos_sol.gdshader")
	material_haces.set_shader_parameter(&"u_color", Vector3(1.0, 0.44, 0.66) if noche else Vector3(1.0, 0.84, 0.54))
	material_haces.set_shader_parameter(&"pantalla", get_viewport().get_texture())
	dentro.material = material_haces
	lienzo_haces.add_child(dentro)
	var fija := Parallax2D.new()
	fija.scroll_scale = Vector2.ZERO
	fija.z_index = z
	stage.add_child(fija)
	haces = TextureRect.new()
	haces.texture = lienzo_haces.get_texture()
	haces.mouse_filter = Control.MOUSE_FILTER_IGNORE
	haces.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	haces.stretch_mode = TextureRect.STRETCH_SCALE
	haces.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	haces.material = suma
	haces.visible = false
	fija.add_child(haces)


static func _curva_de(puntos: Array) -> CurveTexture:
	var c := Curve.new()
	for p: Vector2 in puntos:
		c.add_point(p)
	var t := CurveTexture.new()
	t.curve = c
	return t


static func _rampa_de(colores: Array, lugares: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.colors = PackedColorArray(colores)
	g.offsets = PackedFloat32Array(lugares)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


## Particulas de agua: destellos que titilan en el camino de luz del sol, gotas de rocio que saltan donde
## las olas llegan a la arena, y una bruma baja que cruza despacio sobre el mar.
func _armar_agua(medida_mar: Vector2) -> void:
	var capa_mar: Node = mar.get_parent()
	var horizonte := mar.position.y + medida_mar.y * (0.26 if noche else 0.235)
	var sol_x := mar.position.x + medida_mar.x * 0.5
	var tinte := Color(1.0, 0.72, 0.86) if noche else Color(1.0, 0.92, 0.72)
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var degradado := Gradient.new()
	degradado.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	degradado.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	var gota := GradientTexture2D.new()
	gota.gradient = degradado
	gota.fill = GradientTexture2D.FILL_RADIAL
	gota.fill_from = Vector2(0.5, 0.5)
	gota.fill_to = Vector2(0.5, 0.0)
	gota.width = 32
	gota.height = 32

	# Destellos: estrellitas que se encienden y se apagan sobre el camino de luz.
	var md := ParticleProcessMaterial.new()
	md.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	md.emission_box_extents = Vector3(330.0, 62.0, 0.0)
	md.gravity = Vector3.ZERO
	md.initial_velocity_min = 0.0
	md.initial_velocity_max = 6.0
	md.scale_min = 0.10
	md.scale_max = 0.34
	md.scale_curve = _curva_de([Vector2(0.0, 0.0), Vector2(0.35, 1.0), Vector2(1.0, 0.0)])
	md.color_ramp = _rampa_de([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)], [0.0, 0.3, 1.0])
	var destellos := GPUParticles2D.new()
	destellos.amount = 36
	destellos.lifetime = 0.9
	destellos.preprocess = 0.9
	destellos.texture = load("res://mods/vs_silver/styles/silver/estrellita.png")
	destellos.process_material = md
	destellos.material = suma
	destellos.modulate = tinte
	destellos.position = Vector2(sol_x, horizonte + 78.0)
	destellos.visibility_rect = Rect2(-420.0, -120.0, 840.0, 240.0)
	destellos.z_index = 1
	capa_mar.add_child(destellos)
	agua_particulas.push_back(destellos)

	# Bruma: velos grandes y tenues que cruzan sobre el agua.
	var mb := ParticleProcessMaterial.new()
	mb.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mb.emission_box_extents = Vector3(2100.0, 26.0, 0.0)
	mb.direction = Vector3(1.0, 0.0, 0.0)
	mb.spread = 6.0
	mb.gravity = Vector3.ZERO
	mb.initial_velocity_min = 10.0
	mb.initial_velocity_max = 30.0
	mb.scale_min = 7.0
	mb.scale_max = 13.0
	mb.color_ramp = _rampa_de([Color(1, 1, 1, 0), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0.10), Color(1, 1, 1, 0)], [0.0, 0.25, 0.7, 1.0])
	var bruma := GPUParticles2D.new()
	bruma.amount = 12
	bruma.lifetime = 14.0
	bruma.preprocess = 14.0
	bruma.texture = gota
	bruma.process_material = mb
	bruma.material = suma
	bruma.modulate = tinte
	bruma.position = Vector2(sol_x, horizonte + 30.0)
	bruma.visibility_rect = Rect2(-2600.0, -300.0, 5200.0, 600.0)
	bruma.z_index = 1
	capa_mar.add_child(bruma)
	agua_particulas.push_back(bruma)

	# Rocio: gotas que saltan donde rompe la ola contra la arena, suben un poco y caen.
	var arena: Sprite2D = stage.get_node_or_null(^"Arena/Sprite")
	if arena == null:
		return
	var mr := ParticleProcessMaterial.new()
	mr.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mr.emission_box_extents = Vector3(2200.0, 5.0, 0.0)
	mr.direction = Vector3(0.0, -1.0, 0.0)
	mr.spread = 38.0
	mr.initial_velocity_min = 45.0
	mr.initial_velocity_max = 150.0
	mr.gravity = Vector3(0.0, 260.0, 0.0)
	mr.scale_min = 0.10
	mr.scale_max = 0.30
	mr.scale_curve = _curva_de([Vector2(0.0, 0.6), Vector2(0.3, 1.0), Vector2(1.0, 0.2)])
	mr.color_ramp = _rampa_de([Color(1, 1, 1, 0), Color(1, 1, 1, 0.75), Color(0.8, 0.95, 1.0, 0.45), Color(0.8, 0.95, 1.0, 0)], [0.0, 0.12, 0.6, 1.0])
	var rocio := GPUParticles2D.new()
	rocio.amount = 60
	rocio.lifetime = 1.1
	rocio.preprocess = 1.1
	rocio.randomness = 0.6
	rocio.texture = gota
	rocio.process_material = mr
	rocio.material = suma
	rocio.modulate = tinte.lerp(Color.WHITE, 0.5)
	rocio.position = Vector2(arena.position.x + arena.texture.get_width() * arena.scale.x * 0.5, arena.position.y + 100.0 * arena.scale.y + 4.0)
	rocio.visibility_rect = Rect2(-2400.0, -160.0, 4800.0, 220.0)
	# Detras de la arena: las gotas asoman por encima de su orilla.
	rocio.show_behind_parent = true
	arena.get_parent().add_child(rocio)
	arena.get_parent().move_child(rocio, 0)
	agua_particulas.push_back(rocio)


func _mover_luz(t: float, delta: float) -> void:
	var eclipse := rampa("eclipse", t, 0.0)
	var plano := maxf(rampa("blanco", t, 0.0), rampa("negro", t, 0.0))
	var sol := 0.0 if luz_color >= 0 else 1.0 - plano

	for p: Dictionary in bordes:
		var q: String = p["q"]
		# Como en el original: el contraluz no aparece de golpe. Al acabar una luz de color sube despacio
		# (antes saltaba y el personaje pasaba de brillar a quedar en sombra en un cuadro); se apaga rapido.
		var meta_luz := 0.0 if luz_color >= 0 or entrada.activa else 1.0 - minf(1.0, plano * 4.0)
		var l: float = p.get("l", -9.0)
		l = meta_luz if l < -5.0 or entrada.activa else l + (meta_luz - l) * minf(1.0, delta * (1.5 if meta_luz > l else 8.0))
		p["l"] = l
		p["m"].set_shader_parameter(&"u_fuerza", l)
		var f := 0.24 if (q == "bf" and quien == 0) or (q == "dad" and quien == 1) else (0.3 if q == "gf" else 0.0)
		p["f"] = f if p["f"] < -5.0 else lerpf(p["f"], f, minf(1.0, delta * 4.0))
		var frente: float = 0.8 if p["q"] == "dad" and espacial and espacial.hay else p["f"]
		# En el trance los personajes no se quedan en sombra: resaltan sobre el fondo oscuro.
		var sombra := eclipse * (1.0 - trance)
		if q == "bf":
			frente = lerpf(frente, 0.8, trance)
		p["m"].set_shader_parameter(&"u_frente", frente * (1.0 - sombra) - 0.75 * sombra)

	plano_actual = plano
	var segundos := maxf(0.0, (t + calma) / 1000.0)
	segundos_actual = segundos
	if agua:
		if fondo_plano:
			fondo_plano.mover(segundos, sol)
		elif mar_mezcla:
			# Olas ya dibujadas: se funden dos imagenes seguidas. Si cambia la luz (eclipse, noche) se vuelven a
			# dibujar con la luz nueva, una por cuadro para no dar un tiron.
			if absf(sol - sol_fijo) > 0.04:
				sol_fijo = sol
				mar_cola.assign(range(MAR_FASES))
			if not mar_cola.is_empty():
				var cual: int = mar_cola.pop_front()
				mar_materiales[cual].set_shader_parameter(&"uFuerza", sol)
				var mapa: Variant = agua.get_shader_parameter(&"uMapaCielo")
				if mapa != null:
					mar_materiales[cual].set_shader_parameter(&"uMapaCielo", mapa)
				mar_cuadros[cual].render_target_update_mode = SubViewport.UPDATE_ONCE
			var fase_mar := fposmod(segundos, MAR_CICLO) / MAR_CICLO * MAR_FASES
			mar_mezcla.set_shader_parameter(&"u_a", mar_cuadros[int(fase_mar) % MAR_FASES].get_texture())
			mar_mezcla.set_shader_parameter(&"u_b", mar_cuadros[(int(fase_mar) + 1) % MAR_FASES].get_texture())
			mar_mezcla.set_shader_parameter(&"u_mezcla", fase_mar - floorf(fase_mar))
		else:
			agua.set_shader_parameter(&"uTiempo", segundos)
			agua.set_shader_parameter(&"uFuerza", sol)
		if estrellas:
			estrellas.set_shader_parameter(&"u_tiempo", segundos)
		if cielo:
			# Donde cae el espejo del cielo: el cielo se mueve mas lento que el mar con la camara.
			var medida_mar := mar.texture.get_size() * mar.global_scale.abs()
			var medida_cielo := cielo.texture.get_size() * cielo.global_scale.abs()
			var corre := mar.global_position - cielo.global_position
			agua.set_shader_parameter(&"uMapaCielo", Vector4(corre.x / medida_cielo.x, medida_mar.x / medida_cielo.x, corre.y / medida_cielo.y, medida_mar.y / medida_cielo.y))
	if ciudad_luz:
		ciudad_luz.set_shader_parameter(&"uTiempo", segundos)
		ciudad_luz.set_shader_parameter(&"uFuerza", sol * (0.9 if noche else 1.0))
	if nubes:
		nubes.position = nubes_base + Vector2(42.0 * sin(segundos * 0.085), 7.0 * sin(segundos * 0.16))
	if rayos == null or camera == null:
		return
	rayos.modulate.a = 0.34 * sol * (rampa("sol", t, 0.75) + 0.35 * eclipse)
	rayos.visible = rayos.modulate.a > 0.01
	for particulas: GPUParticles2D in agua_particulas:
		particulas.visible = sol > 0.5
	var brillo := maxf(0.0, rayos.modulate.a / 0.34) * (0.72 if noche else 1.15)
	lente.visible = brillo > 0.0
	if lente.visible:
		# El eje del reflejo une el centro del sol con el centro de la camara (en pantalla sin zoom).
		var desplazamiento := camera.get_screen_center_position() - Vector2(640.0, 360.0)
		var sol_en_pantalla: Vector2 = rayos.position - desplazamiento * rayos.get_parent().scroll_scale
		var eje := Vector2(640.0, 360.0) - sol_en_pantalla
		material_lente.set_shader_parameter(&"u_centro", eje * camera.zoom.x)
		material_lente.set_shader_parameter(&"u_zoom", camera.zoom.x)
		material_lente.set_shader_parameter(&"u_fuerza", brillo)
		material_lente.set_shader_parameter(&"u_tiempo", segundos)
		if lente_piezas:
			_acomodar_lente(eje * camera.zoom.x, camera.zoom.x)
	if haces:
		haces.visible = rayos.visible
		if ligero:
			# Modo fijo: los rayos de sol se calculan uno de cada cuatro cuadros (son un resplandor suave).
			cuadro_haces += 1
			lienzo_haces.render_target_update_mode = SubViewport.UPDATE_ONCE if haces.visible and cuadro_haces % 4 == 0 else SubViewport.UPDATE_DISABLED
		else:
			lienzo_haces.render_target_update_mode = SubViewport.UPDATE_ALWAYS if haces.visible else SubViewport.UPDATE_DISABLED
		# Con el fondo plano los rayos se suman dentro de las capas del escenario (una capa de pantalla menos); si
		# otro fondo tapa el escenario se pintan encima, como siempre. Prueba: --rayos-encima.
		var rayos_en_capas: bool = fondo_plano != null and material_liso != null and not SilverMenus.args().has("--rayos-encima") \
				and not (fondos != null and fondos.get(&"tapado") == true)
		for m_capa: ShaderMaterial in [fondo_plano.material if fondo_plano else null, fondo_plano.material_madera if fondo_plano else null, material_liso, material_madera]:
			if m_capa:
				m_capa.set_shader_parameter(&"u_rayos", lienzo_haces.get_texture())
				m_capa.set_shader_parameter(&"u_rayos_fuerza", 1.0 if rayos_en_capas and haces.visible else 0.0)
		if haces.visible:
			# La pieza cubre exactamente lo que se ve, este donde este la camara.
			var vista := get_viewport().get_visible_rect().size / camera.zoom
			haces.size = vista
			haces.global_position = camera.get_screen_center_position() - vista / 2.0
			if rayos_en_capas:
				# La pieza de encima no pinta nada: su luz ya va dentro de las capas.
				haces.size = Vector2.ZERO
			var medida := get_viewport().get_visible_rect().size
			var corre_sol := camera.get_screen_center_position() - Vector2(640.0, 360.0)
			var sol_px: Vector2 = rayos.position - corre_sol * rayos.get_parent().scroll_scale
			material_haces.set_shader_parameter(&"u_sol", (medida / 2.0 + (sol_px - Vector2(640.0, 360.0)) * camera.zoom.x) / medida)
			material_haces.set_shader_parameter(&"u_fuerza", rayos.modulate.a / 0.34)
			material_haces.set_shader_parameter(&"u_tiempo", segundos)
			material_haces.set_shader_parameter(&"u_aspecto", medida.x / medida.y)


## De noche la tira de luces parpadea como con corriente y alumbra a los personajes desde abajo.
func _luz_de_lampara(segundos: float) -> void:
	if lampara == null:
		return
	lampara.modulate.a = 0.78 + 0.16 * sin(segundos * 2.25) + 0.06 * sin(segundos * 4.1)
	# A los personajes les llega desde abajo una luz pareja que apenas respira.
	for p: Dictionary in bordes:
		var dibujo: AnimatedSprite2D = p["c"].sprite
		var cuadro: Texture2D = dibujo.sprite_frames.get_frame_texture(dibujo.animation, dibujo.frame)
		if not (cuadro is AtlasTexture):
			p["m"].set_shader_parameter(&"u_luz_piso", Vector3(0.0, 0.0, 0.0))
			continue
		var total: Vector2 = cuadro.atlas.get_size()
		var altura: float = cuadro.get_height() / total.y
		var arriba: float = (cuadro.region.position.y - cuadro.margin.position.y) / total.y
		var inicio := 0.40 if p["q"] == "gf" else 0.58
		var fuerza := (0.86 + 0.05 * sin(segundos * 1.2)) * (1.25 if p["q"] == "gf" else 1.0)
		p["m"].set_shader_parameter(&"u_luz_piso", Vector3(arriba + altura * inicio, 1.0 / maxf(0.0001, altura * (1.0 - inicio)), fuerza))
		_usado[p["q"]] = "%s:%d" % [dibujo.animation, dibujo.frame]


# ------------------------------------------------------------------------------------------------
#  ISRA Y ALE
#
#  Para Alejandra Fulguera, mi amor:
#
#  Este es el corazón del juego, por eso aquí va tu carta. Cada línea la hice pensando en ti.
#  Extraño tu risa, esa que me arregla el día aunque todo salga mal. Extraño tus ojos, tu voz,
#  tus abrazos, tu cuerpo junto al mío y hasta el silencio cuando estamos juntos.
#  Aquí hay miles de instrucciones que le dicen a la máquina qué hacer; a mí nadie tuvo que
#  decirme que te amara. Si algún día alguien abre este archivo y no entiende nada del códig{{{{o,
#  que entienda por lo menos esto: te amo, Ale, hoy y en todas las versiones que vengan.
#
#  Con todo mi amor, Isra.
# ------------------------------------------------------------------------------------------------
