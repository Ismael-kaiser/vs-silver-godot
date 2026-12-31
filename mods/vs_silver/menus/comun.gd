class_name SilverMenus
extends RefCounted
## Cosas que comparten los menus de VS Silver: idioma, progreso guardado, dibujos y rutas.

const IMG := "res://mods/vs_silver/menus/img/"
const S := "res://mods/vs_silver/shaders/"
const FUENTE := "res://mods/vs_silver/fonts/silver.ttf"
const CANCIONES := "res://mods/vs_silver/songs"
const TITULO := "res://mods/vs_silver/menus/titulo.tscn"
const PRINCIPAL := "res://mods/vs_silver/menus/principal.tscn"
const HISTORIA := "res://mods/vs_silver/menus/historia.tscn"
const LIBRE := "res://mods/vs_silver/menus/libre.tscn"
const CREDITOS := "res://mods/vs_silver/menus/creditos.tscn"
const OPCIONES := "res://mods/vs_silver/menus/opciones.tscn"
## Estudio (eventos del chart y escenarios): se abre tocando cinco veces el logo del menu principal.
const ESTUDIO := "res://mods/vs_silver/menus/estudio.tscn"
const ESTUDIO_ESCENARIO := "res://mods/vs_silver/menus/estudio_escenario.tscn"
## Canciones ocultas (tecla 9 en el Free Play): su Free Play y su carpeta.
const OCULTO := "res://mods/vs_silver/menus/covers.tscn"
const COVERS := "res://mods/vs_silver/covers/canciones"
const CREDITOS_MOTOR := "res://mods/funkin/menus/credits_menu/credits_menu.tscn"
const GUARDADO := "user://vs_silver.cfg"
## Orden oficial del servidor del mod (canal contenido-vs-silver-mod).
const SEMANA: Array[StringName] = [&"timeless_duel", &"absolution", &"sunset", &"chaotic_zone", &"spatial_power"]

static var _datos: ConfigFile


## Argumentos de prueba: los de la linea de comandos mas los de user://argumentos.txt (uno por linea).
## El archivo sirve para probar en el telefono, donde no hay linea de comandos: se pone con
## adb shell run-as com.vssilver.godot y se borra al terminar. Si no existe, no cambia nada.
static var _args: PackedStringArray = []
## Ultimo fallo del jugador en la cancion (animacion): la derrota empieza con esa pose (pedido del usuario).
static var ultimo_fallo: StringName = &""
## La cancion se abrio desde el estudio de eventos: sale su panel y el juego toca solo.
static var estudio_eventos := false
static var _args_listos := false


static func args() -> PackedStringArray:
	if not _args_listos:
		_args_listos = true
		_args = OS.get_cmdline_user_args()
		if FileAccess.file_exists("user://argumentos.txt"):
			for linea: String in FileAccess.get_file_as_string("user://argumentos.txt").split("\n", false):
				if not linea.strip_edges().is_empty():
					_args.push_back(linea.strip_edges())
	return _args


static func datos() -> ConfigFile:
	if _datos == null:
		_datos = ConfigFile.new()
		_datos.load(GUARDADO)
	return _datos


static func guardar(seccion: String, clave: String, valor: Variant) -> void:
	datos().set_value(seccion, clave, valor)
	datos().save(GUARDADO)


## Idioma: el que se eligio en las opciones del mod; si nunca se eligio, el del sistema
## (espanol si el sistema esta en espanol, ingles en cualquier otro caso).
static func es() -> bool:
	var elegido = datos().get_value("opciones", "idioma", "")
	if elegido is String and elegido != "":
		return elegido == "es"
	return OS.get_locale_language() == "es"


## Calidad de imagen en el telefono: cuantas lineas se pintan.
## 3 = automatica: empieza en 900 y baja o sube sola para sostener 60 cuadros por segundo.
## 0 = rapida (720), 1 = media (900), 2 = HD (todas las de la pantalla; por defecto).
static func calidad_movil() -> int:
	if args().has("--hd"):
		return 2
	# Prueba: --calidad=0..3 la fuerza sin tocar lo guardado.
	for argumento: String in args():
		if argumento.begins_with("--calidad="):
			return clampi(int(argumento.trim_prefix("--calidad=")), 0, 3)
	# Por defecto HD: todas las lineas de la pantalla (pedido del usuario: nada borroso). Automatica queda como opcion.
	var base := 2
	return clampi(int(datos().get_value("opciones", "calidad_movil", base)), 0, 3)


## Lineas que se pintan; -2 quiere decir automatica.
## Mundo aparte en el telefono (escenario y personajes a 720 lineas; notas e interfaz siempre completas).
## HD: todo a resolucion completa, sin lienzo aparte. Las demas calidades: el mundo a 720.
static func lineas_mundo_movil() -> int:
	return [720, 720, 0, 720][calidad_movil()]


static func lineas_movil() -> int:
	return [720, 900, 0, -2][calidad_movil()]


## Juego automatico (se prende o apaga con cinco toques al album del juego libre).
static func juego_automatico() -> bool:
	return datos().get_value("opciones", "juego_automatico", false) == true


## Vibracion del telefono al acertar una nota y al sostener una larga (se apaga en Configuracion > Juego).
static func vibracion() -> bool:
	return datos().get_value("opciones", "vibracion", true) == true


## Efectos ligeros: prendidos por defecto en el telefono, apagados en la computadora.
static func efectos_ligeros() -> bool:
	var movil := Global.is_mobile or args().has("--movil")
	# Prueba: --fijos los prende sin tocar lo guardado.
	if args().has("--fijos"):
		return true
	return datos().get_value("opciones", "efectos_ligeros", movil) == true


## El juego libre se abre al terminar la historia... pero por ahora va SIN candado (pedido del usuario, 24-dic).
## Para volver a ponerlo: return datos().get_value("progreso", "historia_terminada", false)
static func libre() -> bool:
	return true


static func img(nombre: String) -> Texture2D:
	return load(IMG + nombre.replace("-", "_") + ".png")


static func pieza(padre: Node, nombre: String, lugar: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = img(nombre)
	s.centered = false
	s.position = lugar
	padre.add_child(s)
	return s


static func material(nombre: String, hoja: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(S + nombre + ".gdshader")
	m.set_shader_parameter(&"bitmap", hoja)
	return m


static func texto(padre: Node, dice: String, lugar: Vector2, medida: int, color: Color) -> Label:
	var l := Label.new()
	l.text = dice
	l.position = lugar
	l.add_theme_font_override(&"font", load(FUENTE))
	l.add_theme_font_size_override(&"font_size", medida)
	l.add_theme_color_override(&"font_color", color)
	padre.add_child(l)
	return l


## Pantalla ancha (telefono): cuanto sobra a cada lado del menu de 1280 (0 en la computadora).
static func lados() -> float:
	var arbol := Engine.get_main_loop() as SceneTree
	if arbol == null:
		return 0.0
	return maxf(0.0, (arbol.root.get_visible_rect().size.x - 1280.0) / 2.0)


## Un fondo de pantalla entera se agranda parejo (sin estirarse) hasta cubrir los lados; recorta un poco arriba y abajo.
## Con «arriba» el borde de arriba no se mueve y solo se recorta abajo (para fondos que traen el titulo dibujado).
static func cubrir(s: Node2D, arriba: bool = false) -> void:
	var l := lados()
	if l <= 0.0:
		return
	var k := (1280.0 + 2.0 * l) / 1280.0
	s.scale *= k
	var y := s.position.y
	s.position = Vector2(640.0, 360.0) + (s.position - Vector2(640.0, 360.0)) * k
	if arriba:
		s.position.y = y


## Un color liso o una barra de lado a lado se alarga hasta las orillas.
static func alargar(c: CanvasItem) -> void:
	var l := lados()
	if l <= 0.0:
		return
	if c is Control:
		c.position.x -= l
		c.size.x += 2.0 * l
	elif c is Sprite2D:
		var ancho: float = c.texture.get_width() * c.scale.x
		c.position.x -= l
		c.scale.x *= (ancho + 2.0 * l) / ancho


static func dentro(s: Sprite2D, punto: Vector2) -> bool:
	return Rect2(s.global_position, s.texture.get_size() * s.global_scale).has_point(punto)


## Vuelve a poner la musica y los sonidos de los menus del mod (las opciones del motor ponen los suyos).
static func musica_menu() -> void:
	var carpeta := "res://mods/vs_silver/menus/musica"
	var musica: AudioStream = load(carpeta + "/menu.ogg")
	if MenuSounds.music.stream != musica:
		MenuSounds.music.stream = musica
		MenuSounds.music.volume_db = 0.0
		MenuSounds.music.play()
	elif not MenuSounds.music.playing:
		MenuSounds.music.volume_db = 0.0
		MenuSounds.music.play()
	MenuSounds.scroll.stream = load(carpeta + "/mover.ogg")
	MenuSounds.confirm.stream = load(carpeta + "/confirmar.ogg")
	MenuSounds.cancel.stream = load(carpeta + "/cancelar.ogg")
	Conductor.target_audio = MenuSounds.music
	Conductor.tempo = 102.0


## Abre las opciones del motor de modo que al salir vuelvan al menu del mod y no al del motor.
static func abrir_opciones() -> void:
	SceneManager.scene_changed.connect(func(_anterior: Variant = null) -> void:
		var escena: Node = SceneManager.current_scene
		if escena and "target_scene" in escena:
			escena.target_scene = PRINCIPAL, CONNECT_ONE_SHOT)
	SceneManager.swap_to_file(OPCIONES)
