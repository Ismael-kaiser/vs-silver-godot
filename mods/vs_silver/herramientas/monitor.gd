extends CanvasLayer
## Monitor de rendimiento de VS Silver. F3 lo muestra u oculta. F4 cambia la resolucion interna (completa, 1080 o 720).
## Ensena cuadros por segundo, tiempo por cuadro (promedio y peor del ultimo segundo), cuadros lentos,
## llamadas de dibujo y memoria de video. Cada cuadro de mas de 25 ms queda anotado, con la cancion y el segundo,
## en rendimiento.log (carpeta de datos del juego: user://).
## Ademas, cada bajon (una racha de cuadros lentos) queda explicado en palabras, con su causa probable, en
## Documentos/VS Silver registro de rendimiento/rendimiento.log.

const LENTO_MS := 25.0
const Medidor := preload("res://mods/vs_silver/herramientas/medidor.gd")

## El panel de estadisticas: una pastilla abajo a la izquierda (se dibuja en _pintar_panel).
var etiqueta: Control
var ver_fps := 0.0
var ver_ms := 0.0
var ver_peor := 0.0
var ver_dibujos := 0
var ver_video := 0
## Los ultimos tiempos por cuadro (ms), para la grafica.
var grafica: PackedFloat32Array = []
var rotulos: Array[Label] = []
var peor: float = 0.0
var suma: float = 0.0
var cuadros: int = 0
var lentos: int = 0
var reloj: float = 0.0
var registro: FileAccess
var modo: String = ""


## --- Registro de bajones ---
## Efectos disparados hace poco: [milisegundos del reloj del sistema, texto]. Lo llena silver.gd.
static var recientes: Array = []
var bajon_cuadros := 0
var bajon_peor := 0.0
var bajon_guiones := 0.0
var bajon_inicio := 0.0
var bajon_cancion := ""
var bajon_segundo := 0.0
var bajon_efectos := ""
var bajon_sin_foco := false
var bajon_cargando := false
var bajon_ultimo := 0.0
var escena_cambio := 0.0
var reloj_real := 0.0


static func anotar(texto: String) -> void:
	recientes.push_back([Time.get_ticks_msec(), texto])
	if recientes.size() > 24:
		recientes.pop_front()


## Tuberia: los efectos llegan por el canal. Los golpes de camara de cada pulso no cuentan como causa.
func _al_efecto(nombre: String, valor: Variant) -> void:
	if not (nombre in ["golpe", "brinca", "angulo", "acerca", "ladea", "vaiven", "inclina", "letra"]):
		anotar("%s=%s" % [nombre, valor])


func _al_cambiar_pantalla(_escena: Node) -> void:
	escena_cambio = reloj_real


func _cuadro_lento(ms: float, cancion: String, segundo: float) -> void:
	if bajon_cuadros == 0:
		bajon_inicio = reloj_real
		bajon_cancion = cancion
		bajon_segundo = segundo
		bajon_peor = 0.0
		bajon_guiones = 0.0
		bajon_sin_foco = false
		bajon_cargando = reloj_real - escena_cambio < 2.5
		# Lo que se disparo en el medio segundo anterior al primer cuadro lento.
		var ahora := Time.get_ticks_msec()
		var lista: PackedStringArray = []
		for e: Array in recientes:
			if ahora - int(e[0]) <= 500 + int(ms):
				lista.push_back(String(e[1]))
		bajon_efectos = ", ".join(lista)
	bajon_cuadros += 1
	if ms > bajon_peor:
		bajon_peor = ms
		bajon_guiones = minf(Medidor.ultimo_ms, ms)
	bajon_sin_foco = bajon_sin_foco or not get_window().has_focus()
	bajon_ultimo = reloj_real


## Un segundo sin cuadros lentos cierra el bajon y lo escribe, con su causa probable.
func _cerrar_bajon() -> void:
	var dura := maxf(bajon_ultimo - bajon_inicio, bajon_peor / 1000.0)
	var causa := "la tarjeta de video no alcanzo a pintar (resolucion %s)" % ("completa" if modo.is_empty() else modo.strip_edges().to_lower())
	if bajon_sin_foco:
		causa = "la ventana del juego no estaba al frente: el sistema frena los juegos que no tienen el foco"
	elif bajon_cargando:
		causa = "carga: la cancion o el menu acababa de abrirse"
	elif bajon_guiones > bajon_peor * 0.5:
		causa = "calculo del juego (guiones): %.0f de los %.0f ms del peor cuadro" % [bajon_guiones, bajon_peor]
	elif not bajon_efectos.is_empty():
		causa = "arranque de efecto: " + bajon_efectos
	elif bajon_cuadros <= 2:
		causa = "parada suelta (un cuadro): suele ser el sistema u otro programa; no coincide con ningun efecto"
	var v := get_window()
	var texto := "[%s] %s  %d:%04.1f  bajon de %.1f s: %d cuadros lentos, el peor de %.0f ms (%d fps)\n    causa probable: %s\n    efectos recien disparados: %s\n    guiones %.1f ms · dibujos %d · nodos %d · video %d MB · ventana %dx%d%s · tope %d · sincronizacion %s\n" % [
		Time.get_datetime_string_from_system(false, true), bajon_cancion, int(bajon_segundo / 60.0), fposmod(bajon_segundo, 60.0),
		dura, bajon_cuadros, bajon_peor, int(1000.0 / maxf(bajon_peor, 1.0)), causa,
		"ninguno" if bajon_efectos.is_empty() else bajon_efectos, bajon_guiones,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), v.size.x, v.size.y, modo.to_lower(),
		Engine.max_fps, "apagada" if DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED else "prendida"]
	bajon_cuadros = 0
	_escribir(texto)


func _escribir(texto: String) -> void:
	if SilverMenus.args().has("--bot") and not SilverMenus.args().has("--registro"):
		return
	var carpeta := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join("VS Silver registro de rendimiento")
	DirAccess.make_dir_recursive_absolute(carpeta)
	var ruta := carpeta.path_join("rendimiento.log")
	var nuevo := not FileAccess.file_exists(ruta)
	var f := FileAccess.open(ruta, FileAccess.WRITE if nuevo else FileAccess.READ_WRITE)
	if f == null:
		return
	# Si pasa de 1 MB se empieza de nuevo, para que no crezca sin fin.
	if not nuevo and f.get_length() > 1048576:
		f.close()
		f = FileAccess.open(ruta, FileAccess.WRITE)
		nuevo = true
	if nuevo:
		f.store_string("VS Silver - registro de bajones de rendimiento. Cada entrada: fecha, cancion, minuto, cuanto duro y la causa probable.\n\n")
	f.seek_end()
	f.store_string(texto)
	f.close()


## Bajadas relativas: el juego iba rapido (por ejemplo 200) y cae a menos de dos tercios durante medio segundo
## o mas, aunque siga arriba de 40. Se compara con lo mejor de los ultimos 20 segundos.
var historial_fps: Array[float] = []
var en_bajada := false
var bajada_inicio := 0.0
var bajada_minimo := 0.0
var bajada_de := 0.0
var bajada_cancion := ""
var bajada_segundo := 0.0
var bajada_efectos := ""


func _vigilar_bajada(fps: float) -> void:
	var cancion := String(Game.load_settings.get(&"song_name", "")) if is_instance_valid(Game.instance) else "menu"
	var segundo := Conductor.instance.time if is_instance_valid(Conductor.instance) else 0.0
	var mejor := 0.0
	for v: float in historial_fps:
		mejor = maxf(mejor, v)
	var baja := historial_fps.size() >= 6 and mejor >= 50.0 and fps < mejor * 0.66 and reloj_real - escena_cambio > 4.0 and get_window().has_focus()
	if baja and not en_bajada:
		en_bajada = true
		bajada_inicio = reloj_real
		bajada_minimo = fps
		bajada_de = mejor
		bajada_cancion = cancion
		bajada_segundo = segundo
		var ahora := Time.get_ticks_msec()
		var lista: PackedStringArray = []
		for e: Array in recientes:
			if ahora - int(e[0]) <= 1500:
				lista.push_back(String(e[1]))
		bajada_efectos = ", ".join(lista)
	elif baja:
		bajada_minimo = minf(bajada_minimo, fps)
	elif en_bajada:
		en_bajada = false
		var causa := "la tarjeta de video: en ese tramo hay mas cosas que pintar (resolucion %s)" % ("completa" if modo.is_empty() else modo.strip_edges().to_lower())
		if not bajada_efectos.is_empty():
			causa = "coincide con estos efectos: " + bajada_efectos
		var v := get_window()
		_escribir("[%s] %s  %d:%04.1f  bajada de %d a %d fps durante %.1f s\n    causa probable: %s\n    guiones %.1f ms · dibujos %d · nodos %d · video %d MB · ventana %dx%d%s · tope %d · sincronizacion %s\n" % [
			Time.get_datetime_string_from_system(false, true), bajada_cancion, int(bajada_segundo / 60.0), fposmod(bajada_segundo, 60.0),
			int(bajada_de), int(bajada_minimo), reloj_real - bajada_inicio, causa, Medidor.ultimo_ms,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), v.size.x, v.size.y, modo.to_lower(),
			Engine.max_fps, "apagada" if DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED else "prendida"])
	# Mientras dura la bajada no se mete al historial: si no, lo lento se volveria lo normal.
	if not baja:
		historial_fps.push_back(fps)
		if historial_fps.size() > 40:
			historial_fps.pop_front()


var audio_ruta := ""
var grabadora: AudioEffectRecord


func _exit_tree() -> void:
	if grabadora:
		grabadora.set_recording_active(false)
		var sonido := grabadora.get_recording()
		if sonido:
			sonido.save_to_wav(audio_ruta)
			print("AUDIO_GUARDADO")


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	SilverCanal.uno().efecto.connect(_al_efecto)
	SilverCanal.uno().pantalla_cambio.connect(_al_cambiar_pantalla)
	SilverCanal.uno().cancion_empezo.connect(func(_n: String) -> void: escena_cambio = reloj_real)
	if SilverMenus.args().has("--mudo"):
		AudioServer.set_bus_mute(0, true)
	etiqueta = Control.new()
	etiqueta.position = Vector2(8.0, 690.0)
	etiqueta.size = Vector2(520.0, 26.0)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.draw.connect(_pintar_panel)
	add_child(etiqueta)
	# Se prende y apaga en Configuracion > Video (o con F3); apagado mientras no se pida.
	etiqueta.visible = SilverMenus.datos().get_value("opciones", "panel_estadisticas", false) == true or SilverMenus.args().has("--bot")
	# Pantalla completa guardada en Configuracion > Video.
	if not Global.is_mobile and SilverMenus.datos().get_value("opciones", "pantalla_completa", false) == true and not SilverMenus.args().has("--bot"):
		DisplayServer.window_set_mode.call_deferred(DisplayServer.WINDOW_MODE_FULLSCREEN)
	# Resolucion interna guardada (F4 la cambia): -1 = automatica (hasta 1440 lineas), 0 = completa, 1080 o 720.
	alto_interno = int(SilverMenus.datos().get_value("opciones", "alto_interno", -1))
	# En el telefono manda «Calidad de imagen»: rapida 720 lineas, media 900 (agrandadas suave, sin dientes) o HD.
	if Global.is_mobile or SilverMenus.args().has("--movil"):
		aplicar_calidad_movil.call_deferred()
	if SilverMenus.args().has("--ligero"):
		alto_interno = 720
	get_window().size_changed.connect(_poner_resolucion)
	_poner_resolucion.call_deferred()
	# Dos nodos que miden el tiempo de los guiones de cada cuadro (para el registro de bajones).
	for al_final: bool in [false, true]:
		var m: Node = Medidor.new()
		m.fin = al_final
		m.process_priority = 100000 if al_final else -100000
		m.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(m)
	# Prueba: --render-vuelve regresa a resolucion completa a los 6 s y avisa cuanto mide lo que se dibuja.
	if SilverMenus.args().has("--render-vuelve"):
		get_tree().create_timer(6.0).timeout.connect(func() -> void:
			print("RESOLUCION antes=", get_viewport().get_texture().get_size())
			alto_interno = 0
			_poner_resolucion()
			await get_tree().create_timer(1.0).timeout
			print("RESOLUCION despues=", get_viewport().get_texture().get_size(), " visible=", get_viewport().get_visible_rect().size))
	# Para pruebas: --foto=/ruta.jpg --espera=2 guarda una imagen de la pantalla tras unos segundos y cierra.
	var foto := ""
	var espera := 2.0
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--foto="):
			foto = argumento.trim_prefix("--foto=")
		elif argumento.begins_with("--espera="):
			espera = float(argumento.trim_prefix("--espera="))
	# Para pruebas: --teclas=1.5:menu_down,2.0:menu_accept pulsa esas acciones a esos segundos.
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--teclas="):
			for paso: String in argumento.trim_prefix("--teclas=").split(","):
				var cuando := float(paso.get_slice(":", 0))
				var accion := StringName(paso.get_slice(":", 1))
				get_tree().create_timer(cuando).timeout.connect(func() -> void:
					# «KEY9» manda la tecla de verdad, no una accion del juego.
					if String(accion).begins_with("KEY"):
						var fisica := InputEventKey.new()
						fisica.keycode = OS.find_keycode_from_string(String(accion).trim_prefix("KEY"))
						fisica.pressed = true
						Input.parse_input_event(fisica)
						return
					for pulsada: bool in [true, false]:
						var tecla := InputEventAction.new()
						tecla.action = accion
						tecla.pressed = pulsada
						Input.parse_input_event(tecla))
	if not foto.is_empty():
		get_tree().create_timer(espera).timeout.connect(func() -> void:
			get_viewport().get_texture().get_image().save_jpg(foto, 0.95 if SilverMenus.args().has("--grabar") else 0.85)
			get_tree().quit())
	# Para medir sin tocar la partida guardada: --tope=120 pone un tope de cuadros y --vsync prende la sincronizacion.
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--tope="):
			Engine.max_fps = int(argumento.trim_prefix("--tope="))
		if argumento == "--vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
		# --render=1080: prueba de resolucion interna sin tocar lo guardado.
		if argumento.begins_with("--render="):
			alto_interno = int(argumento.trim_prefix("--render="))
	if SilverMenus.args().has("--grabar"):
		# Grabando un video: sin letrero de rendimiento.
		etiqueta.visible = false
		# Ventana sin bordes en un lugar fijo, para capturarla desde fuera.
		var v := get_window()
		v.borderless = true
		# Al ritmo de la pantalla (60), para que la captura no se salte cuadros. Solo mientras se graba.
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
		Engine.max_fps = 0
		v.size = Vector2i(1920, 1080)
		v.position = DisplayServer.screen_get_position() + Vector2i(0, 120)
		await get_tree().process_frame
		print("VENTANA pos=%s tam=%s escala=%s pantalla=%s" % [v.position, v.size, DisplayServer.screen_get_scale(), DisplayServer.screen_get_size()])
		# Con --audio=<ruta.wav> guarda tambien todo lo que suena en el juego (la mezcla final).
		for argumento: String in SilverMenus.args():
			if argumento.begins_with("--audio="):
				audio_ruta = argumento.trim_prefix("--audio=")
		if not audio_ruta.is_empty():
			grabadora = AudioEffectRecord.new()
			AudioServer.add_bus_effect(0, grabadora)
			grabadora.set_recording_active(true)
			print("AUDIO_INICIO %d" % int(Time.get_unix_time_from_system() * 1000.0))
	if Global.is_mobile:
		# En telefono: sin letrero en pantalla. El tamano y la calidad los pone herramientas/pantalla.gd.
		etiqueta.visible = false
	registro = FileAccess.open("user://rendimiento.log", FileAccess.WRITE)
	if registro:
		registro.store_line("VS Silver - cuadros de mas de %d ms (%s)" % [int(LENTO_MS), Time.get_datetime_string_from_system()])


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_F3:
		mostrar_panel(not etiqueta.visible)
		SilverMenus.guardar("opciones", "panel_estadisticas", etiqueta.visible)
	# F4: cambia la resolucion interna (completa, 1080 o 720) y la guarda.
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_F4:
		alto_interno = {-1: 0, 0: 1080, 1080: 720}.get(alto_interno, -1)
		SilverMenus.guardar("opciones", "alto_interno", alto_interno)
		_poner_resolucion()
		etiqueta.visible = true


var alto_interno := -1

## --- Calidad automatica del telefono: baja o sube las lineas para sostener 60 cuadros por segundo ---
const ESCALONES: Array[int] = [540, 630, 720, 810, 900]
var adaptable := false
## Lo mas alto que se permite en esta cancion: si al subir vuelve a trabarse, ya no se intenta de nuevo.
var techo := 900
var lentas := 0
var buenas := 0
var desde_cambio := 0.0
var subio_hace := 99.0
var aviso := 0.0


func aplicar_calidad_movil() -> void:
	var lineas := SilverMenus.lineas_movil()
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--render="):
			lineas = int(argumento.trim_prefix("--render="))
	adaptable = lineas == -2
	alto_interno = 900 if adaptable else lineas
	techo = 900
	_poner_resolucion()


func _adaptar(fps: float, paso: float) -> void:
	# Para leer el rendimiento real del telefono desde la computadora (adb logcat): una linea cada 5 segundos.
	if Global.is_mobile:
		aviso += paso
		if aviso >= 5.0:
			aviso = 0.0
			var cancion := String(Game.load_settings.get(&"song_name", "")) if is_instance_valid(Game.instance) else "menu"
			print("RENDIMIENTO %s t=%d fps=%d lineas=%d ms=%.1f peor=%.0f guiones=%.1f dibujos=%d" % [cancion, int(Conductor.instance.time) if is_instance_valid(Conductor.instance) else 0, int(fps), alto_interno, ver_ms, ver_peor, Medidor.ultimo_ms, ver_dibujos])
	if not adaptable:
		return
	desde_cambio += paso
	subio_hace += paso
	# Solo durante la cancion: en menus y cargas los cuadros lentos no dicen nada.
	var escena := get_tree().current_scene
	if not is_instance_valid(Game.instance) or get_tree().paused or reloj_real - escena_cambio < 5.0 or desde_cambio < 3.0:
		lentas = 0
		buenas = 0
		if escena == null or not is_instance_valid(Game.instance):
			techo = 900
		return
	var i := ESCALONES.find(alto_interno)
	if fps < 55.0:
		lentas += 1
		buenas = 0
	elif fps >= 58.5:
		buenas += 1
		lentas = 0
	else:
		lentas = 0
		buenas = 0
	# Un segundo seguido por debajo de 55: un escalon menos.
	if lentas >= 2 and i > 0:
		if subio_hace < 8.0:
			techo = ESCALONES[i - 1]
		alto_interno = ESCALONES[i - 1]
		_cambio_adaptable()
	# Doce segundos seguidos a tope: se prueba un escalon mas, hasta el techo.
	elif buenas >= 24 and i >= 0 and i < ESCALONES.size() - 1 and ESCALONES[i + 1] <= techo:
		alto_interno = ESCALONES[i + 1]
		subio_hace = 0.0
		_cambio_adaptable()


func _cambio_adaptable() -> void:
	lentas = 0
	buenas = 0
	desde_cambio = 0.0
	_poner_resolucion()
var aplicando := false


## Resolucion interna: el juego se dibuja a «alto_interno» lineas y la tarjeta de video lo agranda suave a la
## ventana. La ventana, la camara y el raton siguen creyendo que todo mide 1280x720; solo cambia cuantos
## pixeles se pintan. En pantalla Retina la ventana mide 2560x1440: a 1080 se pinta poco mas de la mitad.
func _poner_resolucion() -> void:
	if aplicando:
		return
	var v := get_window()
	var real := Vector2(v.size)
	var escala := minf(real.x / 1280.0, real.y / 720.0)
	var pantalla := (Vector2(1280.0, 720.0) * escala).floor()
	# Telefono (la imagen llena toda la pantalla, sin franjas): se conserva la forma de la pantalla.
	var llena := v.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_EXPAND
	if llena:
		pantalla = real
	# Automatica: nunca mas de 1440 lineas. Una ventana normal en pantalla Retina ya mide eso (no cambia nada);
	# en pantalla completa de 2100 lineas se pinta casi la mitad de pixeles y se ve igual, porque los dibujos
	# del juego estan hechos para 720.
	var alto := 1440 if alto_interno < 0 else alto_interno
	if alto <= 0 or pantalla.y <= alto:
		# Completa: la ventana vuelve a acomodar su tamano real.
		modo = ""
		aplicando = true
		var m := v.content_scale_mode
		v.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		v.content_scale_mode = m
		aplicando = false
		return
	var medida := Vector2i(int(round(alto * (real.x / real.y if llena else 16.0 / 9.0))), alto)
	var rid := v.get_viewport_rid()
	RenderingServer.viewport_set_size(rid, medida.x, medida.y)
	RenderingServer.viewport_set_global_canvas_transform(rid, Transform2D.IDENTITY.scaled(Vector2.ONE * (medida.y / 720.0)))
	RenderingServer.viewport_attach_to_screen(rid, Rect2(((real - pantalla) / 2.0).floor(), pantalla), v.get_window_id())
	modo = "  RESOLUCION %d" % alto


func mostrar_panel(si: bool) -> void:
	etiqueta.visible = si


## La pastilla: punto de color segun los cuadros, cuadros por segundo, tiempo por cuadro, grafica y el resto.
func _pintar_panel() -> void:
	if rotulos.is_empty():
		for i: int in 4:
			var l := Label.new()
			l.add_theme_font_override(&"font", load(SilverMenus.FUENTE))
			l.add_theme_font_size_override(&"font_size", [17, 10, 12, 12][i])
			l.add_theme_color_override(&"font_color", [Color.WHITE, Color("8fa6b8"), Color("eafbff"), Color("8fa6b8")][i])
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			etiqueta.add_child(l)
			rotulos.push_back(l)
	rotulos[0].text = "%d" % int(round(ver_fps))
	rotulos[0].position = Vector2(27.0, 2.0)
	rotulos[1].text = "FPS"
	rotulos[1].position = Vector2(31.0 + rotulos[0].get_minimum_size().x, 9.0)
	rotulos[2].text = "%.1f ms  (peor %.0f)" % [ver_ms, ver_peor]
	rotulos[2].position = Vector2(98.0, 6.0)
	rotulos[3].text = "%d dibujos  ·  %d MB%s" % [ver_dibujos, ver_video, ("  ·  " + modo.strip_edges().to_lower()) if not modo.is_empty() else ""]
	rotulos[3].position = Vector2(292.0, 6.0)
	var ancho := 306.0 + rotulos[3].get_minimum_size().x
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.02, 0.06, 0.11, 0.80)
	fondo.border_color = Color(0.37, 0.90, 1.0, 0.45)
	fondo.set_border_width_all(1)
	fondo.set_corner_radius_all(13)
	fondo.anti_aliasing_size = 1.0
	etiqueta.draw_style_box(fondo, Rect2(0.0, 0.0, ancho, 26.0))
	var color := Color("59f08a") if ver_fps >= 55.0 else (Color("ffd24d") if ver_fps >= 40.0 else Color("ff5a5a"))
	etiqueta.draw_circle(Vector2(15.0, 13.0), 5.0, color)
	# Grafica de los ultimos cuadros: cada barrita es un cuadro; mas alta = mas lento. La raya marca 16.7 ms (60 fps).
	var gx := 218.0
	etiqueta.draw_rect(Rect2(gx, 5.0, 64.0, 16.0), Color(1.0, 1.0, 1.0, 0.06))
	for i: int in grafica.size():
		var alto := clampf(grafica[i] / 33.4, 0.05, 1.0) * 16.0
		var tono := Color("59f08a") if grafica[i] <= 18.0 else (Color("ffd24d") if grafica[i] <= 25.0 else Color("ff5a5a"))
		etiqueta.draw_rect(Rect2(gx + i, 21.0 - alto, 1.0, alto), tono)
	etiqueta.draw_line(Vector2(gx, 13.0), Vector2(gx + 64.0, 13.0), Color(1.0, 1.0, 1.0, 0.25), 1.0)


func _process(delta: float) -> void:
	var ms := delta * 1000.0
	grafica.push_back(ms)
	if grafica.size() > 64:
		grafica.remove_at(0)
	suma += ms
	cuadros += 1
	peor = maxf(peor, ms)
	reloj_real += delta
	if ms > LENTO_MS:
		lentos += 1
		var cancion := String(Game.load_settings.get(&"song_name", "")) if is_instance_valid(Game.instance) else "menu"
		var segundo := Conductor.instance.time if is_instance_valid(Conductor.instance) else 0.0
		if registro:
			registro.store_line("%s  t=%.2f s  cuadro de %.1f ms" % [cancion, segundo, ms])
			registro.flush()
		_cuadro_lento(ms, cancion, segundo)
	elif bajon_cuadros > 0 and reloj_real - bajon_ultimo > 1.0:
		_cerrar_bajon()
	reloj += delta
	if reloj < 0.5:
		return
	_vigilar_bajada(cuadros / reloj)
	ver_fps = cuadros / reloj
	_adaptar(ver_fps, reloj)
	ver_ms = suma / cuadros
	ver_peor = peor
	ver_dibujos = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	ver_video = int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)
	etiqueta.queue_redraw()
	reloj = 0.0
	suma = 0.0
	cuadros = 0
	peor = 0.0
