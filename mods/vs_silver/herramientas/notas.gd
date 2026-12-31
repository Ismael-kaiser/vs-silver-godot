extends CanvasLayer
## Herramienta para anotar efectos durante una cancion (pedido del usuario).
## 9: abre o cierra el panel (pone el bot a jugar).
## Espacio: pausa o sigue.  N: escribir una nota en el momento actual.  Enter: guarda la nota y sigue.
## Esc: cancela la nota.  Flechas izquierda/derecha: atras o adelante 2 s.  Barra: moverse a cualquier punto.
## Finalizar: guarda el JSON en Documentos/VS Silver notas de efectos y cierra el panel.
## Cada nota tambien se guarda al momento, para no perder nada si el juego se cierra.

const SALTO := 2.0

var panel: PanelContainer
var barra: HSlider
var reloj: Label
var aviso: Label
var boton_pausa: Button
var marcas: Control
var caja_nota: HBoxContainer
var texto_nota: LineEdit
var etiqueta_nota: Label

var abierto := false
var escribiendo := false
var moviendo_barra := false
var bot_antes := false
var notas: Array[Dictionary] = []
var archivo := ""
var cancion_actual := ""
var momento_nota := 0.0


func _ready() -> void:
	layer = 126
	process_mode = Node.PROCESS_MODE_ALWAYS
	_armar()
	panel.visible = false
	if SilverMenus.args().has("--probar-notas"):
		_probar()


## Prueba automatica: abre el panel, escribe dos notas (una con numeros), se mueve por la barra y finaliza.
func _probar() -> void:
	while not (_hay_cancion() and Game.instance.song_started and Conductor.instance.time > 2.0):
		await get_tree().process_frame
	var pulsa := func(codigo: int) -> void:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.pressed = true
		Input.parse_input_event(e)
	pulsa.call(KEY_9)
	await get_tree().create_timer(0.5, true, false, true).timeout
	pulsa.call(KEY_N)
	await get_tree().create_timer(0.3, true, false, true).timeout
	texto_nota.text = "destello rojo y la camara tiembla 0.5 s"
	var vol_antes := AudioServer.is_bus_mute(0)
	pulsa.call(KEY_ENTER)
	await get_tree().create_timer(1.0, true, false, true).timeout
	pulsa.call(KEY_SPACE)
	await get_tree().create_timer(0.3, true, false, true).timeout
	print("PRUEBA_NOTAS pausado=", get_tree().paused)
	_ir_a(30.0)
	await get_tree().create_timer(0.5, true, false, true).timeout
	print("PRUEBA_NOTAS tiempo tras mover=", snappedf(Conductor.instance.time, 0.01))
	pulsa.call(KEY_N)
	await get_tree().create_timer(0.3, true, false, true).timeout
	texto_nota.text = "aqui que todo se ponga en blanco y negro"
	if SilverMenus.args().has("--foto-notas"):
		get_tree().paused = true
		await get_tree().create_timer(0.3, true, false, true).timeout
		get_viewport().get_texture().get_image().save_jpg("/private/tmp/claude-501/s/271811061407/scratchpad/panel.jpg", 0.85)
		get_tree().paused = false
	_guardar_nota()
	await get_tree().create_timer(0.5, true, false, true).timeout
	print("PRUEBA_NOTAS mute cambio=", AudioServer.is_bus_mute(0) != vol_antes)
	_finalizar()
	await get_tree().create_timer(0.5, true, false, true).timeout
	print("PRUEBA_NOTAS archivo=", archivo)
	print(FileAccess.get_file_as_string(archivo))
	get_tree().quit()


func _armar() -> void:
	panel = PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.04, 0.05, 0.09, 0.88)
	fondo.border_color = Color(0.35, 0.85, 1.0, 0.9)
	fondo.set_border_width_all(2)
	fondo.set_corner_radius_all(8)
	fondo.content_margin_left = 14.0
	fondo.content_margin_right = 14.0
	fondo.content_margin_top = 8.0
	fondo.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override(&"panel", fondo)
	panel.position = Vector2(40.0, 560.0)
	panel.size = Vector2(1200.0, 140.0)
	add_child(panel)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", 6)
	panel.add_child(columna)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", 10)
	columna.add_child(fila)
	var titulo := Label.new()
	titulo.text = "NOTAS DE EFECTOS"
	titulo.add_theme_color_override(&"font_color", Color(0.45, 0.9, 1.0))
	fila.add_child(titulo)
	reloj = Label.new()
	reloj.custom_minimum_size.x = 260.0
	fila.add_child(reloj)
	var hueco := Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(hueco)
	boton_pausa = _boton(fila, "Pausa (Espacio)", _alternar_pausa)
	_boton(fila, "Nota (N)", _empezar_nota)
	_boton(fila, "Finalizar", _finalizar)

	var linea := Control.new()
	linea.custom_minimum_size = Vector2(0.0, 26.0)
	columna.add_child(linea)
	barra = HSlider.new()
	barra.step = 0.01
	barra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	barra.focus_mode = Control.FOCUS_NONE
	barra.drag_started.connect(func() -> void: moviendo_barra = true)
	barra.drag_ended.connect(func(_cambio: bool) -> void:
		moviendo_barra = false
		_ir_a(barra.value))
	linea.add_child(barra)
	# Marcas de las notas ya escritas, encima de la barra.
	marcas = Control.new()
	marcas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marcas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marcas.draw.connect(_dibujar_marcas)
	linea.add_child(marcas)

	caja_nota = HBoxContainer.new()
	caja_nota.visible = false
	columna.add_child(caja_nota)
	etiqueta_nota = Label.new()
	caja_nota.add_child(etiqueta_nota)
	texto_nota = LineEdit.new()
	texto_nota.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto_nota.placeholder_text = "Que efecto quieres aqui? (Enter guarda y sigue, Esc cancela)"
	texto_nota.text_submitted.connect(func(_t: String) -> void: _guardar_nota())
	caja_nota.add_child(texto_nota)

	aviso = Label.new()
	aviso.add_theme_font_size_override(&"font_size", 12)
	aviso.add_theme_color_override(&"font_color", Color(0.75, 0.8, 0.9))
	aviso.text = "9 cierra   Espacio pausa   N nota   Flechas: 2 s atras/adelante   Arrastra la barra para moverte"
	columna.add_child(aviso)


func _boton(padre: Control, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(accion)
	padre.add_child(b)
	return b


func _hay_cancion() -> bool:
	return is_instance_valid(Game.instance) and is_instance_valid(Conductor.instance)


func _input(evento: InputEvent) -> void:
	if not (evento is InputEventKey) or not evento.pressed or evento.echo:
		return
	var tecla: int = (evento as InputEventKey).keycode
	if escribiendo:
		if tecla == KEY_ENTER or tecla == KEY_KP_ENTER:
			_guardar_nota()
			get_viewport().set_input_as_handled()
		elif tecla == KEY_ESCAPE:
			_cerrar_nota()
			get_viewport().set_input_as_handled()
		return
	if tecla == KEY_9 or tecla == KEY_KP_9:
		# Escribiendo en un campo (Estudio), el 9 es solo un numero.
		if get_viewport().gui_get_focus_owner() is LineEdit:
			return
		if _hay_cancion():
			_alternar_panel()
		elif not _abrir_ocultas():
			return
		get_viewport().set_input_as_handled()
		return
	if not abierto:
		return
	match tecla:
		KEY_SPACE:
			_alternar_pausa()
		KEY_N:
			_empezar_nota()
		KEY_LEFT:
			_ir_a(maxf(0.0, Conductor.instance.time - SALTO))
		KEY_RIGHT:
			_ir_a(Conductor.instance.time + SALTO)
		KEY_ENTER, KEY_KP_ENTER:
			pass  # Con el panel abierto Enter no abre la pausa del juego.
		_:
			return
	get_viewport().set_input_as_handled()


func _alternar_panel() -> void:
	abierto = not abierto
	panel.visible = abierto
	var jugador = Game.instance.strumlines.get(&"player")
	if abierto:
		# Recibe las teclas antes que el juego.
		get_parent().move_child(self, -1)
		if cancion_actual != String(Game.load_settings[&"song_name"]):
			_nueva_sesion()
		if is_instance_valid(jugador):
			bot_antes = jugador.cpu
	else:
		_cerrar_nota()
		get_tree().paused = false
		if is_instance_valid(jugador):
			jugador.cpu = bot_antes


func _nueva_sesion() -> void:
	cancion_actual = String(Game.load_settings[&"song_name"])
	notas.clear()
	var carpeta := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join("VS Silver notas de efectos")
	DirAccess.make_dir_recursive_absolute(carpeta)
	var fecha := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	archivo = carpeta.path_join("%s_%s_%s.json" % [cancion_actual, Game.load_settings[&"song_difficulty"], fecha])


func _alternar_pausa() -> void:
	get_tree().paused = not get_tree().paused


func _ir_a(segundos: float) -> void:
	if not _hay_cancion():
		return
	var pausado := get_tree().paused
	Game.instance.skip_to(maxf(0.0, segundos))
	if pausado:
		# Deja correr dos cuadros para que la escena muestre el nuevo momento y vuelve a pausar.
		get_tree().paused = false
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().paused = true


func _empezar_nota() -> void:
	if not _hay_cancion() or escribiendo:
		return
	get_tree().paused = true
	momento_nota = Conductor.instance.time
	escribiendo = true
	_bandeja(false)
	caja_nota.visible = true
	etiqueta_nota.text = "Nota en %s:" % _formato(momento_nota)
	texto_nota.text = ""
	texto_nota.grab_focus()


func _guardar_nota() -> void:
	var texto := texto_nota.text.strip_edges()
	if not texto.is_empty():
		var nota := {
			"ms": roundi(momento_nota * 1000.0),
			"tiempo": _formato(momento_nota),
			"nota": texto,
		}
		var pulso = Conductor.instance.get(&"beat")
		if pulso != null:
			nota["pulso"] = snappedf(float(pulso), 0.01)
		notas.push_back(nota)
		notas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ms"] < b["ms"])
		_escribir()
		marcas.queue_redraw()
	_cerrar_nota()
	get_tree().paused = false


func _cerrar_nota() -> void:
	escribiendo = false
	_bandeja(true)
	caja_nota.visible = false
	texto_nota.release_focus()


## Mientras escribes una nota, la barra de volumen no escucha el 0, el + ni el -.
## En el Free Play, y solo ahi (pedido del usuario), la tecla 9 abre las canciones ocultas (menus/covers.gd).
func _abrir_ocultas() -> bool:
	var escena := get_tree().current_scene
	if escena == null or escena.scene_file_path != SilverMenus.LIBRE or escena.get(&"ocupado") == true:
		return false
	escena.set(&"ocupado", true)
	MenuSounds.confirm.play()
	SceneManager.transition_to_file(SilverMenus.OCULTO)
	return true


func _bandeja(escucha: bool) -> void:
	var bandeja := get_tree().root.get_node_or_null(^"SoundTray")
	if bandeja:
		bandeja.set_process_input(escucha)


func _finalizar() -> void:
	if not _hay_cancion():
		return
	_cerrar_nota()
	_escribir()
	aviso.text = "Guardado: %s (%d notas)" % [archivo, notas.size()]
	print("NOTAS guardadas en ", archivo)
	if abierto:
		_alternar_panel()
	panel.visible = true
	await get_tree().create_timer(3.0, true, false, true).timeout
	if not abierto:
		panel.visible = false


func _escribir() -> void:
	if archivo.is_empty():
		return
	var datos := {
		"cancion": cancion_actual,
		"dificultad": String(Game.load_settings[&"song_difficulty"]) if _hay_cancion() else "",
		"guardado": Time.get_datetime_string_from_system(),
		"notas": notas,
	}
	var f := FileAccess.open(archivo, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(datos, "  "))


func _formato(segundos: float) -> String:
	var s := maxf(0.0, segundos)
	return "%d:%06.3f" % [int(s / 60.0), fmod(s, 60.0)]


func _dibujar_marcas() -> void:
	if barra.max_value <= 0.0:
		return
	for n: Dictionary in notas:
		var x := marcas.size.x * (float(n["ms"]) / 1000.0) / barra.max_value
		marcas.draw_rect(Rect2(x - 1.5, 0.0, 3.0, marcas.size.y), Color(1.0, 0.75, 0.2))


func _process(_delta: float) -> void:
	if not abierto:
		return
	if not _hay_cancion():
		_alternar_panel()
		return
	var jugador = Game.instance.strumlines.get(&"player")
	if is_instance_valid(jugador):
		jugador.cpu = true
	var largo: float = Conductor.instance.target_length
	if largo > 0.0 and barra.max_value != largo:
		barra.max_value = largo
		marcas.queue_redraw()
	var ahora: float = Conductor.instance.time
	if not moviendo_barra:
		barra.set_value_no_signal(ahora)
	reloj.text = "%s / %s   %s   notas: %d" % [_formato(ahora), _formato(largo), "PAUSA" if get_tree().paused else "", notas.size()]
	boton_pausa.text = "Seguir (Espacio)" if get_tree().paused else "Pausa (Espacio)"
