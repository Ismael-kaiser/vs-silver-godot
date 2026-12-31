extends Node2D
## Configuracion de VS Silver: pestanas a la izquierda, sus filas en medio y, a la derecha, un escenario vivo donde
## los personajes prueban lo que cambias (configuracion_escena.gd). Solo estan los ajustes que de verdad hacen algo.
## Teclado: arriba/abajo elige, izquierda/derecha cambia, aceptar entra o activa, cancelar regresa.
## Raton o dedo: clic en una pestana, en un interruptor, en una barra o en las flechas de una lista.

const AQUI := "res://mods/vs_silver/menus/opciones.tscn"
## Opciones del motor: ahi quedan el desfase y las demas teclas.
const MOTOR := "res://mods/funkin/menus/options_menu/funkin_options.tscn"
const NOTAS: Array[StringName] = [&"note_left", &"note_down", &"note_up", &"note_right"]
const TINTA := Color("eafbff")
const GRIS := Color("8fa6b8")
const PANEL := Rect2(322.0, 122.0, 552.0, 470.0)
## Ancho del control de cada fila y largo de sus barras.
const CONTROL := 232.0
const RIEL := 136.0
## Lo que se lee abajo mientras se elige pestana.
const FRASES := {
	"juego": ["How the arrows reach you", "Cómo te llegan las flechas"], "video": ["How smooth and sharp it looks", "Qué tan fluido y nítido se ve"],
	"sonido": ["How loud, and right on the beat", "Qué tan fuerte, y justo a tiempo"], "controles": ["Press your keys: the arrows light up", "Presiona tus teclas: las flechas se prenden"],
	"sistema": ["Windows, data and folders", "Ventanas, datos y carpetas"], "idioma": ["Say hello in your language", "Saluda en tu idioma"], "volver": ["Back to the main menu", "Regresar al menú principal"],
}
## Alto de cada fila y tamano de los controles: en el telefono todo es mas grande, para tocarlo con el dedo.
var alto_fila := 62.0
var tacto := 1.0

var pestanas: Array[Dictionary] = []
var cual := 0
var fila := 0
## 0: eligiendo pestana. 1: dentro de las filas.
var zona := 0
var lienzo: Control
var espera := 0.3
var luego := ""
## Controles: cual de las dos teclas de la flecha y si espera una tecla.
var casilla := 0
var captura := false
var arrastra := -1
var t := 0.0
var raton := Vector2(-1.0, -1.0)
var raton_antes := Vector2(-1.0, -1.0)
var toque := false
var suelta := false
var repite := 0.0
var puesta_izq := false
var puesta_der := false
var escena: Node2D
var inclinada: FontVariation
## Entrada de las filas al cambiar de pestana (0 a 1) y donde va la marca de lo elegido.
var entra := 0.0
var marca_pestana := -1.0
var marca_fila := -1.0
## Posicion animada de cada interruptor y barra, por pestana y fila.
var animado: Dictionary = {}


func _ready() -> void:
	SilverMenus.musica_menu()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	escena = (load("res://mods/vs_silver/menus/configuracion_escena.gd") as GDScript).new()
	add_child(escena)
	inclinada = FontVariation.new()
	inclinada.base_font = load(SilverMenus.FUENTE)
	inclinada.variation_transform = Transform2D(Vector2(1.0, 0.20), Vector2(0.0, 1.0), Vector2.ZERO)
	lienzo = Control.new()
	lienzo.size = Vector2(1280.0, 720.0)
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo.draw.connect(_dibujar)
	add_child(lienzo)
	# La linea que separa las pestanas brilla como la de la pausa.
	var linea := ColorRect.new()
	linea.position = Vector2(302.0, 118.0)
	linea.size = Vector2(3.0, 520.0)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linea.material = _acero(0.0, 520.0)
	(linea.material as ShaderMaterial).set_shader_parameter(&"u_rumbo", Vector2(0.0, 1.0))
	lienzo.add_child(linea)
	if _movil():
		alto_fila = 82.0
		tacto = 1.3
	_armar()
	# Para pruebas: --pestana=1 abre esa pestana con su primera fila elegida.
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--pestana="):
			cual = clampi(int(argumento.trim_prefix("--pestana=")), 0, pestanas.size() - 1)
			zona = 1
	escena.ir_a(pestanas[cual]["icono"])


func _t(en: String, esp: String) -> String:
	return esp if SilverMenus.es() else en


func _nucleo(clave: String) -> Variant:
	return SaveData.get_save_value(&"core", clave)


func _mio(clave: String, base: Variant) -> Variant:
	return SilverMenus.datos().get_value("opciones", clave, base)


func _monitor() -> Node:
	return get_tree().root.get_node_or_null(^"MonitorSilver")


# ---------------------------------------------------------------- filas

func _si(en: String, esp: String, den: String, desp: String, lee: Callable, pone: Callable) -> Dictionary:
	return {"tipo": "si", "n": [en, esp], "d": [den, desp], "lee": lee, "pone": pone}


func _si_nucleo(en: String, esp: String, den: String, desp: String, clave: String) -> Dictionary:
	return _si(en, esp, den, desp, func() -> bool: return _nucleo(clave) == true,
		func(v: bool) -> void: SaveData.set_save_value(&"core", clave, v))


func _barra(en: String, esp: String, den: String, desp: String, minimo: float, maximo: float, paso: float, unidad: String, lee: Callable, pone: Callable) -> Dictionary:
	return {"tipo": "barra", "n": [en, esp], "d": [den, desp], "min": minimo, "max": maximo, "paso": paso, "unidad": unidad, "lee": lee, "pone": pone}


func _lista(en: String, esp: String, den: String, desp: String, nombres: Array, nombres_es: Array, lee: Callable, pone: Callable) -> Dictionary:
	return {"tipo": "lista", "n": [en, esp], "d": [den, desp], "nombres": [nombres, nombres_es], "lee": lee, "pone": pone}


func _boton(en: String, esp: String, den: String, desp: String, hace: Callable) -> Dictionary:
	return {"tipo": "boton", "n": [en, esp], "d": [den, desp], "hace": hace}


func _movil() -> bool:
	return Global.is_mobile or SilverMenus.args().has("--movil")


func _armar() -> void:
	pestanas.clear()
	pestanas.push_back({"n": ["GAMEPLAY", "JUEGO"], "icono": "juego", "filas": [
		_si_nucleo("Downscroll", "Notas hacia abajo", "Arrows travel down instead of up", "Las flechas bajan en vez de subir", "downscroll"),
		_barra("Lane background", "Fondo de carril", "Dark strip behind your arrows", "Franja oscura detrás de tus flechas", 0.0, 100.0, 5.0, "%",
			func() -> int: return roundi(float(_nucleo("note_underlay_alpha")) * 100.0),
			func(v: int) -> void: SaveData.set_save_value(&"core", "note_underlay_alpha", v / 100.0)),
		_si_nucleo("Flashing lights", "Luces intermitentes", "Turn off if flashes bother you", "Apágalo si te molestan los destellos", "flashing_lights"),
	]})
	if _movil():
		(pestanas[-1]["filas"] as Array).push_back(_si("Vibration", "Vibración", "The phone buzzes when you hit a note and while you hold a long one", "El teléfono vibra al acertar una nota y mientras sostienes una larga",
			func() -> bool: return SilverMenus.vibracion(),
			func(v: bool) -> void: SilverMenus.guardar("opciones", "vibracion", v)))
	var video: Array = [
		_barra("Frame cap", "Tope de cuadros", "Highest frames per second", "Máximo de cuadros por segundo", 30.0, 500.0, 5.0, " fps", _fps, _poner_fps),
		_si("Unlimited", "Sin tope", "As many frames as the card can draw", "Todos los cuadros que la tarjeta alcance",
			func() -> bool: return float(_nucleo("max_fps")) <= 0.0,
			func(v: bool) -> void: SaveData.set_save_value(&"core", "max_fps", 0.0 if v else float(int(_mio("fps", 240))))),
		_lista("VSync", "Sincronización vertical", "Follows the screen: steadier, a bit more delay", "Sigue a la pantalla: más parejo, algo más de retraso",
			["OFF", "ON", "ADAPTIVE"], ["NO", "SÍ", "ADAPTABLE"], _vsync, _poner_vsync),
	]
	if _movil():
		video.push_back(_lista("Image quality", "Calidad de imagen", "Auto lowers the lines by itself to hold 60 frames per second", "Automática baja las líneas sola para sostener 60 cuadros por segundo",
			["AUTO", "FAST", "MEDIUM", "HD"], ["AUTOMÁTICA", "RÁPIDA", "MEDIA", "HD"],
			func() -> int: return [1, 2, 3, 0][SilverMenus.calidad_movil()], _poner_calidad_movil))
		video.push_back(_si("Low-end mode", "Modo gama baja", "Lighter graphics engine (OpenGL). Reopen the game to apply", "Motor gráfico más ligero (OpenGL). Reabre el juego para aplicarlo",
			func() -> bool: return FileAccess.file_exists("user://motor.cfg"), _poner_gama_baja))
	else:
		video.push_back(_si("Fullscreen", "Pantalla completa", "Use the whole screen", "Usa toda la pantalla",
			func() -> bool: return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, _poner_completa))
		video.push_back(_lista("Internal resolution", "Resolución interna", "Auto: up to 1440 lines. Lower draws fewer pixels: more frames", "Automática: hasta 1440 líneas. Más baja pinta menos pixeles: más cuadros",
			["AUTO", "FULL", "1080", "720"], ["AUTOMÁTICA", "COMPLETA", "1080", "720"], _resolucion, _poner_resolucion))
	video.push_back(_si("Light effects", "Efectos ligeros", "Same effects, cheaper versions (applies on the next song)", "Los mismos efectos en versión económica (desde la siguiente canción)",
		func() -> bool: return SilverMenus.efectos_ligeros(),
		func(v: bool) -> void: SilverMenus.guardar("opciones", "efectos_ligeros", v)))
	video.push_back(_si("Stats panel", "Panel de estadísticas", "Frames per second and frame time (also F3)", "Cuadros por segundo y tiempo por cuadro (también F3)",
		func() -> bool: return _mio("panel_estadisticas", false) == true, _poner_panel))
	pestanas.push_back({"n": ["VIDEO", "VIDEO"], "icono": "video", "filas": video})
	pestanas.push_back({"n": ["SOUND", "SONIDO"], "icono": "sonido", "filas": [
		_barra("Volume", "Volumen", "Also with + and -", "También con + y -", 0.0, 100.0, 5.0, "%", _volumen, _poner_volumen),
		_si("Mute", "Silencio", "Also with 0", "También con 0", func() -> bool: return AudioServer.is_bus_mute(0), _silencio),
		_barra("Audio offset", "Desfase de audio", "If notes feel early or late against the music", "Si las notas se sienten adelantadas o atrasadas con la música", -300.0, 300.0, 5.0, " ms",
			func() -> int: return roundi(float(_nucleo("note_offset"))),
			func(v: int) -> void: SaveData.set_save_value(&"core", "note_offset", float(v))),
	]})
	var controles: Array = []
	var flechas := [["Left", "Izquierda"], ["Down", "Abajo"], ["Up", "Arriba"], ["Right", "Derecha"]]
	for i: int in 4:
		controles.push_back({"tipo": "teclas", "n": flechas[i], "d": ["Enter: change  ·  Backspace: remove", "Aceptar: cambiar  ·  Retroceso: quitar"], "carril": i})
	controles.push_back(_boton("More controls and offset", "Más controles y desfase", "Opens the engine options", "Abre las opciones del motor",
		func() -> void:
			espera = 1.2
			luego = "motor"))
	# En el telefono no hay teclas que cambiar ni ventanas ni carpetas: esas filas no salen.
	if not _movil():
		pestanas.push_back({"n": ["CONTROLS", "CONTROLES"], "icono": "controles", "filas": controles})
	var sistema: Array = []
	if not _movil():
		sistema.push_back(_si_nucleo("Pause when unfocused", "Pausar al cambiar de ventana", "Stops the song if you switch windows", "Detiene la canción si cambias de ventana", "pause_when_unfocused"))
	sistema.push_back(
		_lista("Engine debug overlay", "Datos de depuración del motor", "The engine's own readout", "El letrero propio del motor",
			["OFF", "SIMPLE", "ADVANCED"], ["NO", "SIMPLE", "COMPLETO"], _depura, _poner_depura))
	if not _movil():
		sistema.push_back(_boton("Open save folder", "Abrir carpeta de guardado", "Scores, settings and logs", "Puntajes, ajustes y registros",
			func() -> void: OS.shell_open(ProjectSettings.globalize_path("user://"))))
	pestanas.push_back({"n": ["SYSTEM", "SISTEMA"], "icono": "sistema", "filas": sistema})
	pestanas.push_back({"n": ["LANGUAGE", "IDIOMA"], "icono": "idioma", "filas": [
		_lista("Language", "Idioma", "Menus and messages", "Menús y mensajes", ["ENGLISH", "ESPAÑOL"], ["ENGLISH", "ESPAÑOL"],
			func() -> int: return 1 if SilverMenus.es() else 0,
			func(v: int) -> void: SilverMenus.guardar("opciones", "idioma", "es" if v == 1 else "en")),
	]})
	pestanas.push_back({"n": ["BACK", "VOLVER"], "icono": "volver", "filas": []})


# ---------------------------------------------------------------- ajustes

func _fps() -> int:
	var tope: float = _nucleo("max_fps")
	return int(tope) if tope > 0.0 else int(_mio("fps", 240))


func _poner_fps(v: int) -> void:
	SilverMenus.guardar("opciones", "fps", v)
	if float(_nucleo("max_fps")) > 0.0:
		SaveData.set_save_value(&"core", "max_fps", float(v))


func _vsync() -> int:
	return int(_mio("vsync", 2)) if _nucleo("vsync_enabled") == true else 0


func _poner_vsync(v: int) -> void:
	if v != 0:
		SilverMenus.guardar("opciones", "vsync", v)
	# El motor solo conoce apagado o adaptable; el modo fijo se aplica aqui.
	SaveData.set_save_value(&"core", "vsync_enabled", v != 0)
	if v == 1:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)


func _poner_gama_baja(v: bool) -> void:
	SilverGama.poner_opengl(v)
	var es := SilverMenus.es()
	SilverAviso.mostrar(get_tree(), ("MODO GAMA BAJA" if es else "LOW-END MODE"), ("Cierra y abre el juego para aplicarlo" if es else "Close and reopen the game to apply"), v)


func _poner_calidad_movil(v: int) -> void:
	SilverMenus.guardar("opciones", "calidad_movil", [3, 0, 1, 2][v])
	var pantalla: Node = get_tree().root.get_node_or_null(^"PantallaSilver")
	if pantalla:
		pantalla.poner_calidad()


func _poner_completa(v: bool) -> void:
	SilverMenus.guardar("opciones", "pantalla_completa", v)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v else DisplayServer.WINDOW_MODE_WINDOWED)


func _resolucion() -> int:
	return {0: 1, 1080: 2, 720: 3}.get(int(_mio("alto_interno", -1)), 0)


func _poner_resolucion(v: int) -> void:
	var alto: int = [-1, 0, 1080, 720][v]
	SilverMenus.guardar("opciones", "alto_interno", alto)
	var m := _monitor()
	if m:
		m.alto_interno = alto
		m._poner_resolucion()


func _poner_panel(v: bool) -> void:
	SilverMenus.guardar("opciones", "panel_estadisticas", v)
	var m := _monitor()
	if m:
		m.mostrar_panel(v)


func _volumen() -> int:
	var buses: Dictionary = _nucleo("volume")
	var nivel: float = buses["Master"]
	return roundi(nivel * 100.0)


func _poner_volumen(v: int) -> void:
	var buses: Dictionary = _nucleo("volume")
	buses["Master"] = v / 100.0
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Master"), linear_to_db(v / 100.0))
	SaveData.set_save_value(&"core", "volume", buses)


func _silencio(v: bool) -> void:
	AudioServer.set_bus_mute(0, v)
	SilverMenus.guardar("opciones", "silencio", v)


func _depura() -> int:
	if _nucleo("overlay_visible") != true:
		return 0
	return 2 if _nucleo("overlay_mode") == "full" else 1


func _poner_depura(v: int) -> void:
	if v > 0:
		SaveData.set_save_value(&"core", "overlay_mode", "full" if v == 2 else "minimal")
	SaveData.set_save_value(&"core", "overlay_visible", v > 0)


# ---------------------------------------------------------------- teclas de las flechas

## Las dos teclas de una flecha, leidas del InputMap (0 = vacia).
func _teclas_de(carril: int) -> Array[int]:
	var hay: Array[int] = []
	for e: InputEvent in InputMap.action_get_events(NOTAS[carril]):
		var tecla := e as InputEventKey
		if tecla == null:
			continue
		var k: int = tecla.keycode if tecla.keycode != KEY_NONE else tecla.physical_keycode
		hay.push_back(0 if k == KEY_UNKNOWN else k)
	while hay.size() < 2:
		hay.push_back(0)
	return hay


## Igual que el menu del juego: si otra flecha ya usaba esa tecla, se las intercambian.
func _asignar(carril: int, cual_tecla: int, tecla: int) -> void:
	var todas: Array = []
	for i: int in 4:
		todas.push_back(_teclas_de(i))
	var mia: int = todas[carril][cual_tecla]
	var otra: int = todas[carril][1 - cual_tecla]
	if tecla == mia or (tecla != 0 and tecla == otra):
		return
	# Cada flecha conserva al menos una tecla.
	if tecla == 0 and otra == 0:
		return
	for i: int in 4:
		for k: int in 2:
			if tecla == 0 or (i == carril and k == cual_tecla) or todas[i][k] != tecla:
				continue
			# Si mi casilla esta vacia, el intercambio no puede dejar a la otra flecha sin teclas.
			if mia == 0 and todas[i][1 - k] == 0:
				return
			todas[i][k] = mia
	todas[carril][cual_tecla] = tecla
	var guardadas: Dictionary = _nucleo("controls_keybinds")
	for i: int in 4:
		var par: Array[int] = []
		for k: int in 2:
			par.push_back(todas[i][k] if todas[i][k] != 0 else KEY_UNKNOWN)
		guardadas[String(NOTAS[i])] = par
	SaveData.set_save_value(&"core", "controls_keybinds", guardadas)


# ---------------------------------------------------------------- dibujo

## Las letras van en etiquetas reutilizadas (una por texto de la pantalla), encima de lo dibujado.
var letras: Array[Label] = []
var letra_n := 0


func _acero(medio: float, hasta: float, alto: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SilverMenus.S + "acero.gdshader")
	m.set_shader_parameter(&"u_medio", medio)
	m.set_shader_parameter(&"u_alto", alto)
	m.set_shader_parameter(&"u_hasta", hasta)
	return m


## Con «ancho» la letra se achica hasta caber. «Metal» la hace brillar como lo elegido en la pausa.
func _letra(dice: String, lugar: Vector2, medida: int, color: Color, ancho: float = -1.0, donde: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, metal: bool = false) -> void:
	# El metal pinta tambien la sombra: la suya es otra letra, negra, debajo.
	if metal:
		_letra(dice, lugar + Vector2(2.0, 3.0), medida, Color(0.0, 0.0, 0.0, color.a), ancho, donde)
	if letra_n >= letras.size():
		var nueva := Label.new()
		nueva.add_theme_font_override(&"font", inclinada)
		nueva.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		nueva.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nueva.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lienzo.add_child(nueva)
		letras.push_back(nueva)
	var l := letras[letra_n]
	letra_n += 1
	while ancho > 0.0 and medida > 9 and inclinada.get_string_size(dice, HORIZONTAL_ALIGNMENT_LEFT, -1, medida).x > ancho:
		medida -= 1
	l.visible = true
	l.text = dice
	l.add_theme_font_size_override(&"font_size", medida)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.0 if metal else 0.85))
	l.horizontal_alignment = donde
	l.size = Vector2(maxf(ancho, 0.0), 40.0)
	# «lugar» es la media altura de las letras.
	l.position = lugar - Vector2(0.0, 20.0)
	if metal:
		if l.material == null:
			l.material = _acero(20.0, 400.0)
		(l.material as ShaderMaterial).set_shader_parameter(&"u_alto", medida * 0.36 if medida > 40 else 0.0)
	else:
		l.material = null
	l.modulate.a = color.a


func _rect_pestana(i: int) -> Rect2:
	var alto := 54.0 * (1.14 if tacto > 1.0 else 1.0)
	# «Volver» va aparte, abajo.
	if i == pestanas.size() - 1:
		return Rect2(48.0, 638.0 - alto, 246.0, alto)
	return Rect2(48.0, 118.0 + i * (alto + 10.0), 246.0, alto)


func _rect_fila(i: int) -> Rect2:
	# Si la pestana trae mas filas de las que caben, se aprietan para que ninguna se salga del panel.
	var alto := minf(alto_fila, PANEL.size.y / maxi(1, (pestanas[cual]["filas"] as Array).size()))
	return Rect2(PANEL.position.x, PANEL.position.y + i * alto, PANEL.size.x, alto - 8.0)


## Donde va el control de la fila (a la derecha).
func _rect_control(i: int) -> Rect2:
	var r := _rect_fila(i)
	return Rect2(r.end.x - CONTROL - 14.0, r.position.y, CONTROL, r.size.y)


## Los iconos se guardan aqui mientras dure el menu: si nadie los sostiene, se liberan antes de pintarse.
var imagenes: Dictionary = {}


func _imagen(nombre: String) -> Texture2D:
	if not imagenes.has(nombre):
		imagenes[nombre] = SilverMenus.img(nombre)
	return imagenes[nombre]


## Cinta inclinada que se desvanece de izquierda a derecha.
func _cinta(r: Rect2, de: Color, a: Color) -> void:
	var ladea := r.size.y * 0.20
	lienzo.draw_polygon(PackedVector2Array([r.position + Vector2(ladea, 0.0), Vector2(r.end.x + ladea, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([de, a, a, de]))


func _rombo(centro: Vector2, medida: float, color: Color) -> void:
	var puntos := PackedVector2Array([centro + Vector2(0.0, -medida), centro + Vector2(medida, 0.0), centro + Vector2(0.0, medida), centro + Vector2(-medida, 0.0)])
	lienzo.draw_colored_polygon(puntos, color)
	puntos.push_back(puntos[0])
	lienzo.draw_polyline(puntos, color, 1.0, true)


func _brillo(centro: Vector2, medida: float, color: Color) -> void:
	lienzo.draw_texture_rect(escena.halo, Rect2(centro - Vector2.ONE * medida / 2.0, Vector2.ONE * medida), false, color)


## Lleva un control a su valor con un movimiento corto en vez de brincar.
func _suave(i: int, meta: float) -> float:
	var clave := cual * 100 + i
	animado[clave] = lerpf(animado.get(clave, meta), meta, 1.0 - exp(-get_process_delta_time() * 18.0))
	return animado[clave]


func _punta(x: float, y: float, lado: float, color: Color) -> void:
	var h := 11.0 * tacto
	lienzo.draw_polyline(PackedVector2Array([Vector2(x - lado * h * 0.35, y - h), Vector2(x + lado * h * 0.35, y), Vector2(x - lado * h * 0.35, y + h)]), color, 4.0, true)


func _dibujar() -> void:
	var idioma := 1 if SilverMenus.es() else 0
	var tono: Color = escena.color
	var pulso: float = escena.pulso
	var claro := tono.lerp(Color.WHITE, 0.45)
	for l: Label in letras:
		l.visible = false
	letra_n = 0
	_letra(_t("SETTINGS", "CONFIGURACIÓN"), Vector2(56.0, 62.0), 50, Color.WHITE, 640.0, HORIZONTAL_ALIGNMENT_LEFT, true)
	_cinta(Rect2(50.0, 94.0, 300.0 + 40.0 * pulso, 4.0), tono, Color(tono, 0.0))
	# Pestanas: sin cajas; una cinta de luz corre a la elegida.
	var en := _rect_pestana(cual)
	marca_pestana = en.position.y if marca_pestana < 0.0 else lerpf(marca_pestana, en.position.y, 1.0 - exp(-get_process_delta_time() * 16.0))
	_cinta(Rect2(en.position.x - 14.0, marca_pestana, en.size.x + 6.0, en.size.y), Color(tono, (0.62 if zona == 0 else 0.34) + 0.12 * pulso), Color(tono, 0.0))
	_cinta(Rect2(en.position.x - 14.0, marca_pestana, 5.0, en.size.y), Color.WHITE, Color.WHITE)
	for i: int in pestanas.size():
		var r := _rect_pestana(i)
		var elegida := i == cual
		var medio := r.position.y + r.size.y * 0.5
		var crece := (1.0 + 0.10 * pulso) if elegida else 0.86
		if elegida:
			_brillo(Vector2(r.position.x + 28.0, medio), 90.0 * crece, Color(tono, 0.7))
		lienzo.draw_texture_rect(_imagen("cfg-icono-" + str(pestanas[i]["icono"])), Rect2(Vector2(r.position.x + 28.0, medio) - Vector2.ONE * 17.0 * crece, Vector2.ONE * 34.0 * crece), false, Color.WHITE if elegida else GRIS)
		_letra(pestanas[i]["n"][idioma], Vector2(r.position.x + 58.0, medio), 27 if elegida else 22, Color.WHITE if elegida else GRIS, 180.0, HORIZONTAL_ALIGNMENT_LEFT, elegida and zona == 0)
	# Filas: entran una tras otra.
	var filas: Array = pestanas[cual]["filas"]
	if zona == 1 and not filas.is_empty():
		var f_en := _rect_fila(fila)
		marca_fila = f_en.position.y if marca_fila < 0.0 else lerpf(marca_fila, f_en.position.y, 1.0 - exp(-get_process_delta_time() * 18.0))
		var cinta := Rect2(f_en.position.x, marca_fila, f_en.size.x, f_en.size.y)
		_cinta(cinta, Color(0.0, 0.0, 0.0, 0.78), Color(0.0, 0.0, 0.0, 0.50))
		_cinta(cinta, Color(tono, 0.30 + 0.10 * pulso), Color(tono, 0.02))
		_cinta(Rect2(cinta.position, Vector2(4.0, cinta.size.y)), claro, claro)
		_cinta(Rect2(cinta.position.x, cinta.end.y - 2.0, cinta.size.x, 2.0), claro, Color(tono, 0.0))
	else:
		marca_fila = -1.0
	for i: int in filas.size():
		var f: Dictionary = filas[i]
		var activa := zona == 1 and i == fila
		var llega := clampf(entra * 2.2 - i * 0.16, 0.0, 1.0)
		llega = 1.0 - pow(1.0 - llega, 3.0)
		var corre := Vector2(46.0 * (1.0 - llega), 0.0)
		var r := _rect_fila(i)
		r.position += corre
		var c := _rect_control(i)
		c.position += corre
		var medio := c.position.y + c.size.y * 0.5
		var blanco := Color(1.0, 1.0, 1.0, llega) if activa else Color(TINTA, 0.86 * llega)
		var apagado := Color(GRIS, llega)
		var suyo := Color(tono, llega)
		_letra(f["n"][idioma], Vector2(r.position.x + 24.0, medio), int((26 if activa else 23) * minf(tacto, 1.15)), blanco, r.size.x - CONTROL - 54.0, HORIZONTAL_ALIGNMENT_LEFT, activa)
		match f["tipo"]:
			"si":
				var puesto: bool = f["lee"].call()
				var k := _suave(i, 1.0 if puesto else 0.0)
				var caja := Rect2(c.end.x - 74.0 * tacto, medio - 14.0 * tacto, 68.0 * tacto, 28.0 * tacto)
				_brillo(caja.get_center(), 130.0 * tacto, Color(suyo, 0.35 * k * llega))
				_cinta(caja, Color(0.0, 0.0, 0.0, 0.7 * llega), Color(0.0, 0.0, 0.0, 0.7 * llega))
				_cinta(caja, Color(suyo, k * llega), Color(claro, k * llega))
				var ladea := caja.size.y * 0.20
				lienzo.draw_polyline(PackedVector2Array([caja.position + Vector2(ladea, 0.0), Vector2(caja.end.x + ladea, caja.position.y), caja.end, Vector2(caja.position.x, caja.end.y), caja.position + Vector2(ladea, 0.0)]), apagado.lerp(Color(claro, llega), k), 2.0, true)
				_rombo(Vector2(lerpf(caja.position.x + 18.0 * tacto, caja.end.x - 14.0 * tacto, k), medio), 10.0 * tacto, apagado.lerp(Color(1.0, 1.0, 1.0, llega), k))
				_letra(_t("ON", "SÍ") if puesto else _t("OFF", "NO"), Vector2(caja.position.x - 76.0, medio), 20, blanco if puesto else apagado, 64.0, HORIZONTAL_ALIGNMENT_RIGHT)
			"barra":
				var valor := float(f["lee"].call())
				var k := _suave(i, clampf((valor - float(f["min"])) / (float(f["max"]) - float(f["min"])), 0.0, 1.0))
				# Riel de vidrio oscuro; lo lleno es energia del color de la pestana, con un destello que lo recorre.
				# Si el cero va en medio (desfase), se llena desde ahi.
				var cero := clampf(-float(f["min"]) / (float(f["max"]) - float(f["min"])), 0.0, 1.0)
				var alto := 12.0 * minf(tacto, 1.2)
				var riel := Rect2(c.position.x, medio - alto * 0.5, RIEL, alto)
				_cinta(riel.grow(2.0), Color(GRIS, 0.75 * llega), Color(GRIS, 0.30 * llega))
				_cinta(riel, Color(0.02, 0.03, 0.05, llega), Color(0.04, 0.05, 0.08, llega))
				var desde := riel.position.x + RIEL * minf(k, cero)
				var hasta := riel.position.x + RIEL * maxf(k, cero)
				if hasta - desde > 0.5:
					_cinta(Rect2(desde, riel.position.y, hasta - desde, alto), Color(tono.darkened(0.30), llega), Color(tono.lerp(Color.WHITE, 0.18), llega))
					_cinta(Rect2(desde + alto * 0.12, riel.position.y, hasta - desde, alto * 0.40), Color(1.0, 1.0, 1.0, 0.10 * llega), Color(1.0, 1.0, 1.0, 0.30 * llega))
					var luz := riel.position.x - 20.0 + (RIEL + 40.0) * fmod(t * 0.55 + i * 0.31, 1.0)
					var luz_de := maxf(luz, desde)
					var luz_a := minf(luz + 18.0, hasta)
					if luz_a > luz_de:
						_cinta(Rect2(luz_de, riel.position.y, luz_a - luz_de, alto), Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.75 * llega))
				# Marcas de cuarto en cuarto; la del cero se nota mas.
				for n: int in 5:
					var x := riel.position.x + RIEL * n / 4.0
					var es_cero := absf(n / 4.0 - cero) < 0.01
					lienzo.draw_line(Vector2(x - 1.0, riel.end.y + 5.0), Vector2(x - 2.2, riel.end.y + (11.0 if es_cero else 8.0)), Color(TINTA if es_cero else GRIS, (0.9 if es_cero else 0.5) * llega), 2.0, true)
				# Perilla: placa blanca inclinada con el color adentro; crece al agarrarla y late si su fila esta elegida.
				var crece := tacto * (1.22 if arrastra == i else 1.0) * (1.0 + (0.10 * pulso if activa else 0.0))
				var placa := Rect2(riel.position.x + RIEL * k - 6.5 * crece - 2.6 * crece, medio - 13.0 * crece, 13.0 * crece, 26.0 * crece)
				_brillo(placa.get_center() + Vector2(2.6 * crece, 0.0), 70.0 * crece, Color(suyo, (0.95 if activa else 0.55) * llega))
				_cinta(placa.grow(2.5), Color(0.0, 0.0, 0.0, 0.9 * llega), Color(0.0, 0.0, 0.0, 0.9 * llega))
				_cinta(placa, Color(1.0, 1.0, 1.0, llega), Color(0.86, 0.92, 1.0, llega))
				_cinta(Rect2(placa.position + Vector2(4.2, 6.0) * crece, Vector2(4.6, 14.0) * crece), suyo, suyo)
				_letra("%d%s" % [int(valor), f["unidad"]], Vector2(c.end.x - 80.0, medio), 20, blanco, 76.0, HORIZONTAL_ALIGNMENT_RIGHT)
			"lista":
				var nombres: Array = f["nombres"][idioma]
				var n := clampi(int(f["lee"].call()), 0, nombres.size() - 1)
				var empuja := 3.0 * pulso if activa else 0.0
				_punta(c.position.x + 14.0 - empuja, medio, -1.0, Color(claro, llega * (1.0 if n > 0 else 0.18)))
				_letra(str(nombres[n]), Vector2(c.position.x + 32.0, medio), 21, blanco, c.size.x - 64.0, HORIZONTAL_ALIGNMENT_CENTER)
				_punta(c.end.x - 14.0 + empuja, medio, 1.0, Color(claro, llega * (1.0 if n < nombres.size() - 1 else 0.18)))
			"teclas":
				var teclas := _teclas_de(int(f["carril"]))
				for k: int in 2:
					var caja := Rect2(c.position.x + k * (c.size.x * 0.5 + 3.0), medio - 19.0, c.size.x * 0.5 - 7.0, 38.0)
					var mia := activa and casilla == k
					# Se hunde y se prende si esa tecla esta puesta.
					var puesta := teclas[k] != 0 and not captura and Input.is_key_pressed(teclas[k] as Key)
					if puesta:
						caja.position.y += 3.0
					else:
						_cinta(Rect2(caja.position + Vector2(-1.0, 5.0), caja.size), Color(suyo.darkened(0.55), llega), Color(suyo.darkened(0.55), llega))
					var cara := suyo if puesta or (mia and captura and fmod(t, 0.8) < 0.5) else Color(0.05, 0.06, 0.09, llega)
					_cinta(caja, cara, cara)
					var ladea := caja.size.y * 0.20
					lienzo.draw_polyline(PackedVector2Array([caja.position + Vector2(ladea, 0.0), Vector2(caja.end.x + ladea, caja.position.y), caja.end, Vector2(caja.position.x, caja.end.y), caja.position + Vector2(ladea, 0.0)]), Color(1.0, 1.0, 1.0, llega) if mia else Color(GRIS, 0.6 * llega), 2.5 if mia else 1.5, true)
					var dice := "---" if teclas[k] == 0 else OS.get_keycode_string(teclas[k]).to_upper()
					if mia and captura:
						dice = _t("PRESS A KEY", "PULSA UNA TECLA")
					_letra(dice, Vector2(caja.position.x + 8.0, caja.get_center().y), 20, blanco, caja.size.x - 10.0, HORIZONTAL_ALIGNMENT_CENTER)
			"boton":
				var caja := Rect2(c.end.x - 136.0, medio - 18.0, 130.0, 36.0)
				_cinta(caja, Color(suyo, (0.9 if activa else 0.35) * llega), Color(suyo, (0.5 if activa else 0.12) * llega))
				_letra(_t("OPEN", "ABRIR"), Vector2(caja.position.x + 4.0, medio), 20, blanco, caja.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# Abajo, que hace lo elegido; y la ayuda.
	var explica: Array = filas[fila]["d"] if zona == 1 and not filas.is_empty() else FRASES[pestanas[cual]["icono"]]
	_rombo(Vector2(PANEL.position.x + 10.0, 622.0), 5.0 + 2.0 * pulso, claro)
	_letra(explica[idioma], Vector2(PANEL.position.x + 26.0, 622.0), 20, Color.WHITE, PANEL.size.x - 30.0)
	var ayuda := _t("Up/Down: choose   Left/Right: change   Accept: enter   Cancel: back", "Arriba/Abajo: elegir   Izquierda/Derecha: cambiar   Aceptar: entrar   Cancelar: regresar")
	if _movil():
		ayuda = _t("Tap a tab, then tap a switch or drag a bar", "Toca una pestaña y luego un interruptor, o arrastra una barra")
	_letra(ayuda, Vector2(56.0, 682.0), 15, GRIS, 800.0)


# ---------------------------------------------------------------- acciones

func _mover(f: Dictionary, lado: int) -> void:
	match f["tipo"]:
		"si":
			f["pone"].call(not f["lee"].call())
			MenuSounds.scroll.play()
		"barra":
			var valor := clampf(float(f["lee"].call()) + lado * float(f["paso"]), float(f["min"]), float(f["max"]))
			f["pone"].call(int(valor))
			MenuSounds.scroll.play()
		"lista":
			var nombres: Array = f["nombres"][0]
			var n := clampi(int(f["lee"].call()) + lado, 0, nombres.size() - 1)
			if n != int(f["lee"].call()):
				f["pone"].call(n)
				MenuSounds.scroll.play()
		"teclas":
			casilla = clampi(casilla + lado, 0, 1)
			MenuSounds.scroll.play()


func _aceptar(f: Dictionary) -> void:
	match f["tipo"]:
		"si":
			_mover(f, 1)
		"lista":
			var nombres: Array = f["nombres"][0]
			f["pone"].call((int(f["lee"].call()) + 1) % nombres.size())
			MenuSounds.scroll.play()
		"teclas":
			captura = true
			espera = 0.15
			MenuSounds.scroll.play()
		"boton":
			MenuSounds.confirm.play()
			f["hace"].call()


func _salir() -> void:
	MenuSounds.cancel.play()
	espera = 99.0
	SceneManager.transition_to_file(SilverMenus.PRINCIPAL)


## Estatica: para entonces este menu ya no existe.
static func _volver_aqui() -> void:
	var escena: Node = SceneManager.current_scene
	if escena and "target_scene" in escena:
		escena.target_scene = AQUI


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		puesta_izq = false
		puesta_der = false


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		raton = make_input_local(event).position
	if event.is_action_pressed(&"menu_left"):
		puesta_izq = true
	elif event.is_action_released(&"menu_left"):
		puesta_izq = false
	if event.is_action_pressed(&"menu_right"):
		puesta_der = true
	elif event.is_action_released(&"menu_right"):
		puesta_der = false
	var clic := event as InputEventMouseButton
	if clic != null and clic.button_index == MOUSE_BUTTON_LEFT:
		if clic.pressed:
			toque = true
		else:
			suelta = true
	if not captura or espera > 0.0:
		return
	# Esperando una tecla: la que llegue se queda (Escape o un clic cancelan, Retroceso la quita).
	var tecla := event as InputEventKey
	if tecla != null and (tecla.echo or not tecla.pressed):
		return
	if tecla == null and (clic == null or not clic.pressed):
		return
	get_viewport().set_input_as_handled()
	captura = false
	espera = 0.2
	toque = false
	if tecla == null or tecla.keycode == KEY_ESCAPE:
		MenuSounds.cancel.play()
		return
	var f: Dictionary = pestanas[cual]["filas"][fila]
	_asignar(int(f["carril"]), casilla, 0 if tecla.keycode == KEY_BACKSPACE else int(tecla.keycode))
	MenuSounds.confirm.play()


func _raton_toca() -> void:
	for i: int in pestanas.size():
		if _rect_pestana(i).has_point(raton):
			if i == pestanas.size() - 1:
				_salir()
				return
			cual = i
			zona = 0
			fila = 0
			MenuSounds.scroll.play()
			return
	var filas: Array = pestanas[cual]["filas"]
	for i: int in filas.size():
		if not _rect_fila(i).has_point(raton):
			continue
		zona = 1
		fila = i
		var f: Dictionary = filas[i]
		var c := _rect_control(i)
		match f["tipo"]:
			"barra":
				if raton.x >= c.position.x - 14.0 and raton.x <= c.position.x + RIEL + 14.0:
					arrastra = i
					_arrastrar()
			"lista":
				_mover(f, -1 if raton.x < c.position.x + c.size.x * 0.5 and raton.x >= c.position.x else 1)
			"teclas":
				if raton.x >= c.position.x:
					casilla = 0 if raton.x < c.position.x + c.size.x * 0.5 else 1
					_aceptar(f)
			_:
				_aceptar(f)
		return


func _arrastrar() -> void:
	var f: Dictionary = pestanas[cual]["filas"][arrastra]
	var c := _rect_control(arrastra)
	var k := clampf((raton.x - c.position.x) / RIEL, 0.0, 1.0)
	var valor := float(f["min"]) + k * (float(f["max"]) - float(f["min"]))
	valor = snappedf(valor, float(f["paso"]))
	if int(valor) != int(f["lee"].call()):
		f["pone"].call(int(valor))


func _process(delta: float) -> void:
	t += delta
	entra = minf(1.0, entra + delta * 1.7)
	if escena.pestana != pestanas[cual]["icono"]:
		escena.ir_a(pestanas[cual]["icono"])
		entra = 0.0
	lienzo.queue_redraw()
	if espera > 0.0:
		espera -= delta
		if espera <= 0.0 and luego == "motor":
			luego = ""
			espera = 99.0
			SceneManager.scene_changed.connect(_volver_aqui, CONNECT_ONE_SHOT)
			SceneManager.swap_to_file(MOTOR)
		toque = false
		suelta = false
		return
	if captura:
		return
	# Raton o dedo.
	if arrastra >= 0:
		if suelta or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			arrastra = -1
			MenuSounds.scroll.play()
		else:
			_arrastrar()
	elif toque:
		_raton_toca()
	toque = false
	suelta = false
	if espera > 0.0:
		return
	# Teclado.
	var sube: int = int(Input.is_action_just_pressed(&"menu_down")) - int(Input.is_action_just_pressed(&"menu_up"))
	var lado: int = int(Input.is_action_just_pressed(&"menu_right")) - int(Input.is_action_just_pressed(&"menu_left"))
	var filas: Array = pestanas[cual]["filas"]
	if Input.is_action_just_pressed(&"menu_cancel"):
		if zona == 1:
			zona = 0
			MenuSounds.cancel.play()
		else:
			_salir()
		return
	if zona == 0:
		if sube != 0:
			cual = posmod(cual + sube, pestanas.size())
			fila = 0
			MenuSounds.scroll.play()
		elif Input.is_action_just_pressed(&"menu_accept") or lado > 0:
			if cual == pestanas.size() - 1:
				if lado == 0:
					_salir()
			elif not filas.is_empty():
				zona = 1
				fila = 0
				casilla = 0
				MenuSounds.confirm.play()
		return
	if sube != 0:
		fila = posmod(fila + sube, filas.size())
		MenuSounds.scroll.play()
		return
	var f: Dictionary = filas[fila]
	if Input.is_action_just_pressed(&"menu_accept"):
		_aceptar(f)
		return
	# Las barras se repiten mientras la tecla sigue abajo.
	var puesta := int(puesta_der) - int(puesta_izq)
	if lado != 0:
		_mover(f, lado)
		repite = 0.35
	elif puesta != 0 and f["tipo"] == "barra":
		repite -= delta
		if repite <= 0.0:
			_mover(f, puesta)
			repite = 0.05


# Para Ale: contigo todo queda bien ajustado. Isra.
