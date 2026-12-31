extends CanvasLayer
## Estudio de eventos de VS Silver (pedido del usuario). Se abre desde el menu Estudio: la cancion corre con el
## juego automatico y abajo sale un panel con la linea de tiempo y todos los eventos «Silver» del chart.
## Se puede pausar, moverse, agregar un evento en el momento actual, cambiarlo, moverlo o borrarlo, y el efecto
## se ve al instante. «Guardar» escribe Documentos/VS Silver estudio/eventos/<cancion>.json, que el juego usa
## en lugar de los eventos de fabrica; «Original» borra ese archivo.

## Canal: [para que sirve, valores de ejemplo].
const CANALES := {
	"golpe": ["Golpe de camara (a: juego, b: interfaz)", {"a": 0.05, "b": 0.05}],
	"acerca": ["Acercamiento de la imagen (a: 1 normal, 1.2 cerca)", {"a": 1.18, "s": 0.5, "f": "expoOut"}],
	"angulo": ["Giro de la imagen en grados", {"a": 1.4, "s": 2.0, "f": "sineInOut"}],
	"barras": ["Barras de cine (a: alto en pixeles, 0 las quita)", {"a": 90, "s": 0.4, "f": "expoOut"}],
	"flash": ["Destello blanco de pantalla", {"s": 0.15}],
	"destello": ["Destello suave (a: fuerza)", {"a": 0.225, "s": 0.8, "f": "sineInOut"}],
	"glitch": ["Distorsion glitch (a: fuerza, s: cuanto dura)", {"a": 1, "s": 0.35, "f": "expoOut"}],
	"choque": ["Onda de choque (a: 1 normal, 2 diagonal)", {"a": 1, "s": 0, "f": "expoOut"}],
	"impacto": ["Temblor fuerte de pantalla", {"a": 1, "s": 0, "f": "expoOut"}],
	"foco": ["A quien sigue la camara (a: 0 jugador, 1 rival)", {"a": 1, "s": 0, "f": "expoOut"}],
	"centro": ["Camara al centro (a: 1 si, 0 no)", {"a": 1, "s": 0.8, "f": "sineInOut"}],
	"cabeza": ["Camara a la cabeza de quien canta", {"a": 1, "s": 0, "f": "expoOut"}],
	"onda": ["Las notas ondulan (a: fuerza)", {"a": 7, "s": 2.0, "f": "sineInOut"}],
	"ebrio": ["Las notas se mecen como mareadas (a: fuerza)", {"a": 30, "s": 2.0, "f": "sineInOut"}],
	"vaiven": ["Las flechas van y vienen de lado (a: pixeles)", {"a": 18, "s": 2.0, "f": "sineInOut"}],
	"inclina": ["Las flechas se inclinan (a: grados)", {"a": 5, "s": 2.0, "f": "sineInOut"}],
	"late": ["Las flechas laten con el pulso (a: fuerza)", {"a": 1, "s": 0.2, "f": "expoOut"}],
	"latido": ["Latido de la interfaz (a: numero o off)", {"a": "off"}],
	"brinca": ["Las flechas brincan (a: lista de alturas)", {"a": [1, -21, 10, -34]}],
	"remolino": ["Las flechas giran en remolino", {"a": 1, "s": 0.5, "f": "expoOut"}],
	"loco": ["Las flechas se mueven como locas", {"a": 1, "s": 0.5, "f": "expoOut"}],
	"gira": ["Las lineas cruzan al otro lado (s: cuanto tarda)", {"s": 1.0}],
	"ladea": ["La imagen se ladea con cada pulso (a: grados)", {"a": 1.0}],
	"velocidad": ["Velocidad de las notas (a: 1 normal)", {"a": 0.8, "s": 2.0}],
	"borde": ["Borde de color en la pantalla (a: tamano)", {"a": 90.0, "s": 0.35}],
	"letra": ["Letra en pantalla (a: texto, b: color)", {"a": "Sorry...", "b": "00ffff"}],
	"sol": ["Fuerza de la luz del sol", {"a": 1.2, "s": 0.5, "f": "expoOut"}],
	"eclipse": ["Eclipse: oscurece el escenario (a: 0 a 1)", {"a": 1, "s": 0.5, "f": "expoOut"}],
	"luz": ["Luces de colores y escenario de particulas (a: color, -1 lo quita)", {"a": 0, "s": 0, "f": "expoOut"}],
	"chispa": ["Echada de particulas", {"a": 1, "s": 0, "f": "expoOut"}],
	"negro": ["Escenario de galaxia (a: 1 entra, 0 sale)", {"a": 1, "s": 0.08, "f": "expoOut"}],
	"blanco": ["Viaje en blanco (a: 1 entra, 0 sale)", {"a": 1, "s": 0.08, "f": "expoOut"}],
	"gravedad": ["Gravedad de Silver (solo Spatial Power)", {"a": 1, "s": 0.12, "f": "expoOut"}],
	"telonJuego": ["La escena se oscurece hasta negro (a: 0)", {"a": 0, "s": 2.3}],
	"telonHud": ["La interfaz se desvanece (a: 0)", {"a": 0, "s": 2.3}],
}
const CURVAS: Array[String] = ["lineal", "expoOut", "sineInOut", "quadInOut", "quadOut", "expoIn"]
const SALTO := 2.0

var panel: PanelContainer
var barra: HSlider
var marcas: Control
var reloj: Label
var estado: Label
var boton_pausa: Button
var lista_canales: OptionButton
var ayuda: Label
var campo_a: LineEdit
var campo_b: LineEdit
var campo_s: LineEdit
var lista_curvas: OptionButton
var guion: Node
var gestor: EventManager
var elegido: EventData
var cambios: int = 0
var cancion: String = ""
var aviso_hasta: float = 0.0


func _ready() -> void:
	layer = 125
	process_mode = Node.PROCESS_MODE_ALWAYS
	_armar()
	panel.visible = false
	# Pruebas: --estudio abre el panel con cualquier cancion; --probar-estudio hace un recorrido y lo informa.
	if SilverMenus.args().has("--estudio"):
		SilverMenus.estudio_eventos = true
	if SilverMenus.args().has("--probar-estudio"):
		_probar()


func _probar() -> void:
	while not panel.visible or Conductor.instance.time < 1.5:
		await get_tree().process_frame
	var antes := _eventos().size()
	var ruta := SilverEstudio.ruta_eventos(cancion)
	var habia := FileAccess.file_exists(ruta)
	lista_canales.select(CANALES.keys().find("glitch"))
	_canal_cambio()
	_agregar()
	var con_uno := _eventos().size()
	var en_canal: int = guion.canales.get("glitch", []).size() if is_instance_valid(guion) else -1
	_saltar_evento(-1)
	_alternar_pausa()
	await get_tree().create_timer(0.4, true, false, true).timeout
	_alternar_pausa()
	_guardar()
	var leido: Variant = SilverEstudio.leer(ruta)
	var guardados: int = (leido["eventos"] as Array).size() if leido is Dictionary else -1
	elegido = _eventos().filter(func(e: EventData) -> bool: return String(_valores(e).get("n", "")) == "glitch").back()
	_borrar()
	if not habia:
		DirAccess.remove_absolute(ruta)
	print("ESTUDIO PRUEBA antes=%d agregado=%d canal_glitch=%d guardados=%d despues=%d gestor=%s guion=%s" % [antes, con_uno, en_canal, guardados, _eventos().size(), is_instance_valid(gestor), is_instance_valid(guion)])


func _boton(padre: Control, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(accion)
	padre.add_child(b)
	return b


func _campo(padre: Control, titulo: String, ancho: float) -> LineEdit:
	var l := Label.new()
	l.text = titulo
	padre.add_child(l)
	var c := LineEdit.new()
	c.custom_minimum_size = Vector2(ancho, 0.0)
	padre.add_child(c)
	return c


func _armar() -> void:
	panel = PanelContainer.new()
	panel.theme = SilverEstudio.tema()
	panel.add_theme_stylebox_override(&"panel", SilverEstudio.caja(Color(0.35, 0.85, 1.0, 0.9)))
	panel.position = Vector2(20.0, 500.0)
	panel.size = Vector2(1240.0, 210.0)
	add_child(panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", 6)
	panel.add_child(columna)

	var arriba := HBoxContainer.new()
	columna.add_child(arriba)
	boton_pausa = _boton(arriba, "Pausa", _alternar_pausa)
	_boton(arriba, "<< 2 s", func() -> void: _ir_a(Conductor.instance.time - SALTO))
	_boton(arriba, "2 s >>", func() -> void: _ir_a(Conductor.instance.time + SALTO))
	_boton(arriba, "< Evento", func() -> void: _saltar_evento(-1))
	_boton(arriba, "Evento >", func() -> void: _saltar_evento(1))
	reloj = Label.new()
	reloj.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reloj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arriba.add_child(reloj)
	_boton(arriba, "Guardar", _guardar)
	_boton(arriba, "Original", _restaurar)
	_boton(arriba, "Salir", _salir)

	# Linea de tiempo: la barra y, encima, una rayita por evento.
	var pista := Control.new()
	pista.custom_minimum_size = Vector2(0.0, 34.0)
	columna.add_child(pista)
	barra = HSlider.new()
	barra.set_anchors_preset(Control.PRESET_FULL_RECT)
	barra.step = 0.01
	barra.focus_mode = Control.FOCUS_NONE
	barra.value_changed.connect(func(v: float) -> void: _ir_a(v))
	pista.add_child(barra)
	marcas = Control.new()
	marcas.set_anchors_preset(Control.PRESET_FULL_RECT)
	marcas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marcas.draw.connect(_dibujar_marcas)
	pista.add_child(marcas)

	var medio := HBoxContainer.new()
	columna.add_child(medio)
	var titulo := Label.new()
	titulo.text = "Canal"
	medio.add_child(titulo)
	lista_canales = OptionButton.new()
	lista_canales.focus_mode = Control.FOCUS_NONE
	for nombre: String in CANALES:
		lista_canales.add_item(nombre)
	lista_canales.item_selected.connect(func(_i: int) -> void: _canal_cambio())
	medio.add_child(lista_canales)
	campo_a = _campo(medio, "  a", 150.0)
	campo_b = _campo(medio, "  b", 90.0)
	campo_s = _campo(medio, "  dura (s)", 70.0)
	var lc := Label.new()
	lc.text = "  curva"
	medio.add_child(lc)
	lista_curvas = OptionButton.new()
	lista_curvas.focus_mode = Control.FOCUS_NONE
	for c: String in CURVAS:
		lista_curvas.add_item(c)
	medio.add_child(lista_curvas)

	var abajo := HBoxContainer.new()
	columna.add_child(abajo)
	_boton(abajo, "Agregar aqui", _agregar)
	_boton(abajo, "Cambiar el elegido", _cambiar)
	_boton(abajo, "Traerlo aqui", _mover)
	_boton(abajo, "Borrar", _borrar)
	ayuda = Label.new()
	ayuda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ayuda.add_theme_color_override(&"font_color", Color(0.75, 0.95, 1.0))
	ayuda.clip_text = true
	abajo.add_child(ayuda)

	estado = Label.new()
	estado.add_theme_color_override(&"font_color", Color(1.0, 0.86, 0.35))
	estado.clip_text = true
	columna.add_child(estado)
	_canal_cambio()


func _hay_cancion() -> bool:
	return is_instance_valid(Game.instance) and is_instance_valid(Conductor.instance) and Game.instance.chart != null


func _eventos() -> Array[EventData]:
	var lista: Array[EventData] = []
	for e: EventData in Game.instance.chart.events:
		if e.name == &"Silver":
			lista.push_back(e)
	return lista


static func _valores(e: EventData) -> Dictionary:
	var v: Variant = e.data.get(&"values", {})
	return v if v is Dictionary else {}


func _canal() -> String:
	return lista_canales.get_item_text(lista_canales.selected)


## Al elegir un canal se llenan los campos con sus valores de ejemplo.
func _canal_cambio() -> void:
	var dato: Array = CANALES[_canal()]
	ayuda.text = "  " + String(dato[0])
	_llenar(dato[1])
	if marcas:
		marcas.queue_redraw()


func _llenar(v: Dictionary) -> void:
	campo_a.text = "" if not v.has("a") or v["a"] == null else (String(v["a"]) if v["a"] is String else JSON.stringify(v["a"]))
	campo_b.text = "" if not v.has("b") or v["b"] == null else (String(v["b"]) if v["b"] is String else JSON.stringify(v["b"]))
	campo_s.text = "" if not v.has("s") or v["s"] == null else String.num(float(v["s"]), 3)
	lista_curvas.selected = maxi(0, CURVAS.find(String(v.get("f", "lineal"))))


## Lo escrito en un campo: numero o lista si se puede leer asi; si no, texto.
static func _leer_campo(texto: String) -> Variant:
	var limpio := texto.strip_edges()
	if limpio.is_empty():
		return null
	var json := JSON.new()
	if json.parse(limpio) == OK and (json.data is float or json.data is int or json.data is Array):
		return json.data
	return limpio


func _de_campos() -> Dictionary:
	var v := {"n": _canal()}
	var a: Variant = _leer_campo(campo_a.text)
	var b: Variant = _leer_campo(campo_b.text)
	if a != null:
		v["a"] = a
	if b != null:
		v["b"] = b
	if campo_s.text.strip_edges().is_valid_float():
		v["s"] = campo_s.text.strip_edges().to_float()
		v["f"] = CURVAS[lista_curvas.selected]
	return v


func _avisar(texto: String) -> void:
	estado.text = texto
	aviso_hasta = Time.get_ticks_msec() / 1000.0 + 4.0


## Despues de cualquier cambio: orden, indice del motor y canales del guion, para verlo al instante.
func _refrescar() -> void:
	cambios += 1
	Game.instance.chart.events.sort_custom(Chart.sort_events)
	_poner_indice(Conductor.instance.time)
	if is_instance_valid(guion):
		guion.recargar_eventos()
	marcas.queue_redraw()


func _poner_indice(segundos: float) -> void:
	if not is_instance_valid(gestor):
		return
	var i := 0
	while i < gestor.events.size() and gestor.events[i].time < segundos:
		i += 1
	gestor.events_index = i


func _agregar() -> void:
	if not _hay_cancion():
		return
	var e := DynamicEvent.new(&"Silver", maxf(0.0, Conductor.instance.time), _de_campos())
	Game.instance.chart.events.push_back(e)
	elegido = e
	_refrescar()
	_avisar("Agregado «%s» en %s" % [_canal(), _formato(e.time)])


func _cambiar() -> void:
	if elegido == null:
		_avisar("Primero elige un evento con «< Evento» o «Evento >».")
		return
	elegido.data[&"values"] = _de_campos()
	_refrescar()
	_avisar("Cambiado el evento de %s" % _formato(elegido.time))


func _mover() -> void:
	if elegido == null:
		_avisar("Primero elige un evento con «< Evento» o «Evento >».")
		return
	elegido.time = maxf(0.0, Conductor.instance.time)
	_refrescar()
	_avisar("El evento ahora esta en %s" % _formato(elegido.time))


func _borrar() -> void:
	if elegido == null:
		_avisar("Primero elige un evento con «< Evento» o «Evento >».")
		return
	Game.instance.chart.events.erase(elegido)
	elegido = null
	_refrescar()
	_avisar("Evento borrado.")


## Va al evento anterior o siguiente del canal elegido y lo deja seleccionado, con sus valores en los campos.
func _saltar_evento(hacia: int) -> void:
	if not _hay_cancion():
		return
	var ahora: float = Conductor.instance.time
	var mejor: EventData = null
	for e: EventData in _eventos():
		if String(_valores(e).get("n", "")) != _canal():
			continue
		if hacia > 0 and e.time > ahora + 0.02 and (mejor == null or e.time < mejor.time):
			mejor = e
		elif hacia < 0 and e.time < ahora - 0.02 and (mejor == null or e.time > mejor.time):
			mejor = e
	if mejor == null:
		_avisar("No hay mas eventos de «%s» hacia ese lado." % _canal())
		return
	elegido = mejor
	_llenar(_valores(mejor))
	_ir_a(mejor.time)
	_avisar("Elegido «%s» de %s" % [_canal(), _formato(mejor.time)])


func _alternar_pausa() -> void:
	get_tree().paused = not get_tree().paused


func _ir_a(segundos: float) -> void:
	if not _hay_cancion():
		return
	var destino := clampf(segundos, 0.0, maxf(0.0, Conductor.instance.target_length - 1.0))
	var pausado := get_tree().paused
	Game.instance.skip_to(destino)
	_poner_indice(destino)
	if pausado:
		# Deja correr dos cuadros para que la escena muestre el nuevo momento y vuelve a pausar.
		get_tree().paused = false
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().paused = true


func _guardar() -> void:
	if not _hay_cancion():
		return
	var lista: Array = []
	for e: EventData in _eventos():
		lista.push_back({"t": snappedf(e.time * 1000.0, 0.001), "v": _valores(e)})
	var ruta := SilverEstudio.ruta_eventos(cancion)
	if SilverEstudio.escribir(ruta, {"cancion": cancion, "guardado": Time.get_datetime_string_from_system(), "eventos": lista}):
		cambios = 0
		_avisar("Guardado: %s (%d eventos)" % [ruta, lista.size()])
		print("ESTUDIO eventos guardados en ", ruta)
	else:
		_avisar("No se pudo escribir %s" % ruta)


func _recargar_cancion() -> void:
	get_tree().paused = false
	SilverCarga.ir(SongLoader.get_scene_path(cancion, SilverMenus.CANCIONES))


func _restaurar() -> void:
	var ruta := SilverEstudio.ruta_eventos(cancion)
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ruta)
	_recargar_cancion()


func _salir() -> void:
	get_tree().paused = false
	SilverMenus.estudio_eventos = false
	panel.visible = false
	SceneManager.transition_to_file(SilverMenus.ESTUDIO)


static func _formato(segundos: float) -> String:
	var s := maxf(0.0, segundos)
	return "%d:%06.3f" % [int(s / 60.0), fmod(s, 60.0)]


func _dibujar_marcas() -> void:
	if not _hay_cancion() or barra.max_value <= 0.0:
		return
	var canal := _canal()
	for e: EventData in _eventos():
		var x := marcas.size.x * e.time / barra.max_value
		if e == elegido:
			marcas.draw_rect(Rect2(x - 2.0, 0.0, 4.0, marcas.size.y), Color(1.0, 0.85, 0.2))
		elif String(_valores(e).get("n", "")) == canal:
			marcas.draw_rect(Rect2(x - 1.0, 0.0, 2.0, marcas.size.y), Color(0.3, 0.95, 1.0))
		else:
			marcas.draw_rect(Rect2(x - 0.5, marcas.size.y * 0.55, 1.0, marcas.size.y * 0.45), Color(1.0, 1.0, 1.0, 0.30))


func _input(evento: InputEvent) -> void:
	if not panel.visible or not (evento is InputEventKey) or not evento.pressed or evento.echo:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		# Escribiendo en un campo: Enter o Escape lo sueltan; lo demas es texto.
		if (evento as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			get_viewport().gui_release_focus()
			get_viewport().set_input_as_handled()
		return
	match (evento as InputEventKey).keycode:
		KEY_SPACE:
			_alternar_pausa()
		KEY_LEFT:
			_ir_a(Conductor.instance.time - SALTO)
		KEY_RIGHT:
			_ir_a(Conductor.instance.time + SALTO)
		KEY_DELETE, KEY_BACKSPACE:
			_borrar()
		KEY_ENTER, KEY_KP_ENTER:
			pass  # Con el estudio abierto Enter no abre la pausa del juego.
		_:
			return
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	var activo := SilverMenus.estudio_eventos and _hay_cancion()
	if activo != panel.visible:
		panel.visible = activo
		if activo:
			# Cancion nueva: se buscan el guion del mod y el gestor de eventos del motor.
			get_parent().move_child(self, -1)
			cancion = String(Game.load_settings[&"song_name"])
			elegido = null
			cambios = 0
			guion = null
			gestor = null
			for n: Node in Game.instance.find_children("*", "", true, false):
				if n is EventManager:
					gestor = n
				elif n.has_method(&"recargar_eventos"):
					guion = n
			var hay_guardado := FileAccess.file_exists(SilverEstudio.ruta_eventos(cancion))
			_avisar("Estudio de eventos: %s%s. Espacio pausa, flechas mueven 2 s." % [cancion, " (con cambios guardados)" if hay_guardado else ""])
	if not activo:
		return
	var jugador: Variant = Game.instance.strumlines.get(&"player")
	if is_instance_valid(jugador):
		jugador.cpu = true
	var largo: float = Conductor.instance.target_length
	if largo > 0.0 and barra.max_value != largo:
		barra.max_value = largo
		marcas.queue_redraw()
	var ahora: float = Conductor.instance.time
	barra.set_value_no_signal(ahora)
	reloj.text = "%s / %s   %s   eventos: %d%s" % [_formato(ahora), _formato(largo), "PAUSA" if get_tree().paused else "", _eventos().size(), ("   sin guardar: %d" % cambios) if cambios > 0 else ""]
	boton_pausa.text = "Seguir" if get_tree().paused else "Pausa"
	if aviso_hasta > 0.0 and Time.get_ticks_msec() / 1000.0 > aviso_hasta:
		aviso_hasta = 0.0
		estado.text = "Elegido: %s  %s" % [_formato(elegido.time), JSON.stringify(_valores(elegido))] if elegido else ""
