extends Node2D
## Estudio de escenarios de VS Silver (pedido del usuario). Carga un escenario del mod con sus tres personajes
## de referencia y deja mover, escalar y esconder cada capa, cambiar su paralaje y su orden, agregar imagenes
## propias (de Documentos/VS Silver estudio/imagenes) y cambiar de lugar a los personajes.
## «Guardar» escribe Documentos/VS Silver estudio/escenarios/<escenario>.json, que el juego aplica al cargar
## cualquier cancion de ese escenario; «Original» borra ese archivo.
##
## Raton: arrastrar mueve la capa elegida; boton derecho (o «Mover camara») mueve la vista; la rueda acerca.

const PERSONAJES := {"OpponentSpawn": "silver", "PlayerSpawn": "silver_bf", "SpectatorSpawn": "silver_gf"}
const NOMBRES_PUNTO := {"OpponentSpawn": "Lugar de Silver", "PlayerSpawn": "Lugar de Boyfriend", "SpectatorSpawn": "Lugar de Girlfriend"}

var nombre: String = "silver_sunset"
var escena: Node2D
var camara: Camera2D
## Por capa: {n (nombre), nodo (Parallax2D o Marker2D), sprite (o null)}
var capas: Array[Dictionary] = []
var elegida: int = -1
var lista: ItemList
var campos: Dictionary = {}
var visible_si: CheckBox
var estado: Label
var boton_camara: Button
var menu_imagenes: PopupMenu
var marco: Node2D
var llenando := false
var arrastra := false
var paneo := false
var cambios := 0
var cuenta_nuevas := 0


func _ready() -> void:
	nombre = SilverEstudio.escenario_elegido
	get_tree().paused = false
	var fondo := CanvasLayer.new()
	fondo.layer = -10
	add_child(fondo)
	var color := ColorRect.new()
	color.color = Color("10131c")
	color.set_anchors_preset(Control.PRESET_FULL_RECT)
	color.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.add_child(color)

	var paquete: PackedScene = load("res://mods/vs_silver/stages/%s/stage.tscn" % nombre)
	escena = paquete.instantiate()
	var zoom: float = float(escena.get(&"default_zoom")) if escena.get(&"default_zoom") != null else 0.42
	# Sin su guion: aqui el escenario es solo sus capas y sus puntos.
	escena.set_script(null)
	SilverEstudio.aplicar_escenario(escena, nombre)
	add_child(escena)
	for clave: String in PERSONAJES:
		var punto: Node2D = escena.get_node_or_null(NodePath(clave)) as Node2D
		var ruta := "res://mods/vs_silver/characters/%s/%s.tscn" % [PERSONAJES[clave], PERSONAJES[clave]]
		if punto and ResourceLoader.exists(ruta):
			var p: Node2D = (load(ruta) as PackedScene).instantiate()
			p.name = "Referencia"
			p.z_index = 45
			punto.add_child(p)

	camara = Camera2D.new()
	camara.zoom = Vector2(zoom, zoom)
	var a: Node2D = escena.get_node_or_null(^"OpponentSpawn") as Node2D
	var b: Node2D = escena.get_node_or_null(^"PlayerSpawn") as Node2D
	camara.position = (a.position + b.position) / 2.0 + Vector2(0.0, -260.0) if a and b else Vector2(640.0, 360.0)
	add_child(camara)
	camara.make_current()

	marco = Node2D.new()
	marco.z_index = 4000
	marco.draw.connect(_dibujar_marco)
	add_child(marco)

	_juntar_capas()
	_armar_panel()
	_llenar_lista()
	if not capas.is_empty():
		lista.select(0)
		_elegir(0)
	var guardado := FileAccess.file_exists(SilverEstudio.ruta_escenario(nombre))
	_avisar("Arrastra para mover la capa elegida. Boton derecho o «Mover camara» mueve la vista; la rueda acerca.%s" % (" Tiene cambios guardados." if guardado else ""))


func _juntar_capas() -> void:
	capas.clear()
	for hijo: Node in escena.get_children():
		if hijo is Parallax2D and hijo.get_node_or_null(^"Sprite") is Sprite2D:
			capas.push_back({"n": String(hijo.name), "nodo": hijo, "sprite": hijo.get_node(^"Sprite")})
		elif NOMBRES_PUNTO.has(String(hijo.name)):
			capas.push_back({"n": String(hijo.name), "nodo": hijo, "sprite": null})


func _boton(padre: Control, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(accion)
	padre.add_child(b)
	return b


func _numero(rejilla: GridContainer, titulo: String, clave: String, minimo: float, maximo: float, paso: float) -> void:
	var l := Label.new()
	l.text = titulo
	rejilla.add_child(l)
	var s := SpinBox.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = paso
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(_v: float) -> void: _aplicar_campos())
	rejilla.add_child(s)
	campos[clave] = s


func _armar_panel() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 50
	add_child(capa)
	var panel := PanelContainer.new()
	panel.theme = SilverEstudio.tema()
	panel.add_theme_stylebox_override(&"panel", SilverEstudio.caja(Color(0.35, 0.85, 1.0, 0.9)))
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -350.0
	panel.offset_right = -10.0
	panel.offset_top = 10.0
	panel.offset_bottom = -10.0
	capa.add_child(panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", 6)
	panel.add_child(columna)
	var titulo := Label.new()
	titulo.text = "ESCENARIO: %s" % nombre
	titulo.add_theme_color_override(&"font_color", Color("5fe3ff"))
	columna.add_child(titulo)
	lista = ItemList.new()
	lista.custom_minimum_size = Vector2(0.0, 210.0)
	lista.focus_mode = Control.FOCUS_NONE
	lista.item_selected.connect(_elegir)
	columna.add_child(lista)
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	columna.add_child(rejilla)
	_numero(rejilla, "X", "x", -30000.0, 30000.0, 1.0)
	_numero(rejilla, "Y", "y", -30000.0, 30000.0, 1.0)
	_numero(rejilla, "Tamano", "escala", 0.01, 30.0, 0.01)
	_numero(rejilla, "Paralaje X", "px", -2.0, 3.0, 0.01)
	_numero(rejilla, "Paralaje Y", "py", -2.0, 3.0, 0.01)
	_numero(rejilla, "Orden", "orden", -200.0, 2000.0, 1.0)
	visible_si = CheckBox.new()
	visible_si.text = "Se ve"
	visible_si.focus_mode = Control.FOCUS_NONE
	visible_si.toggled.connect(func(_v: bool) -> void: _aplicar_campos())
	columna.add_child(visible_si)
	var f1 := HBoxContainer.new()
	columna.add_child(f1)
	_boton(f1, "Agregar imagen", _abrir_imagenes)
	_boton(f1, "Borrar capa", _borrar_capa)
	var f2 := HBoxContainer.new()
	columna.add_child(f2)
	boton_camara = _boton(f2, "Mover camara", func() -> void: pass)
	boton_camara.toggle_mode = true
	_boton(f2, "-", func() -> void: _acercar(1.0 / 1.15))
	_boton(f2, "+", func() -> void: _acercar(1.15))
	var f3 := HBoxContainer.new()
	columna.add_child(f3)
	_boton(f3, "Guardar", _guardar)
	_boton(f3, "Original", _restaurar)
	_boton(f3, "Salir", _salir)
	estado = Label.new()
	estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	estado.size_flags_vertical = Control.SIZE_EXPAND_FILL
	estado.add_theme_color_override(&"font_color", Color(1.0, 0.86, 0.35))
	columna.add_child(estado)
	menu_imagenes = PopupMenu.new()
	menu_imagenes.theme = panel.theme
	menu_imagenes.index_pressed.connect(_agregar_imagen)
	capa.add_child(menu_imagenes)


func _llenar_lista() -> void:
	lista.clear()
	for c: Dictionary in capas:
		var nodo: Node2D = c["nodo"]
		var texto: String = NOMBRES_PUNTO.get(c["n"], c["n"])
		if nodo.has_meta(&"imagen"):
			texto += "  (nueva)"
		lista.add_item(texto)


func _elegir(i: int) -> void:
	elegida = i
	var c: Dictionary = capas[i]
	var nodo: Node2D = c["nodo"]
	var s: Sprite2D = c["sprite"]
	llenando = true
	var lugar: Vector2 = s.position if s else nodo.position
	campos["x"].value = lugar.x
	campos["y"].value = lugar.y
	campos["escala"].editable = s != null
	campos["px"].editable = nodo is Parallax2D
	campos["py"].editable = nodo is Parallax2D
	campos["orden"].editable = s != null
	visible_si.disabled = s == null
	if s:
		campos["escala"].value = s.scale.x
		campos["orden"].value = nodo.z_index
		visible_si.button_pressed = nodo.visible
	if nodo is Parallax2D:
		campos["px"].value = (nodo as Parallax2D).scroll_scale.x
		campos["py"].value = (nodo as Parallax2D).scroll_scale.y
	llenando = false


## Lo escrito en los campos pasa a la capa elegida.
func _aplicar_campos() -> void:
	if llenando or elegida < 0:
		return
	var c: Dictionary = capas[elegida]
	var nodo: Node2D = c["nodo"]
	var s: Sprite2D = c["sprite"]
	var lugar := Vector2(campos["x"].value, campos["y"].value)
	if s:
		s.position = lugar
		# El tamano conserva la proporcion que ya tenia la capa.
		var proporcion: float = s.scale.y / s.scale.x if s.scale.x != 0.0 else 1.0
		s.scale = Vector2(campos["escala"].value, campos["escala"].value * proporcion)
		nodo.z_index = int(campos["orden"].value)
		nodo.visible = visible_si.button_pressed
	else:
		nodo.position = lugar
	if nodo is Parallax2D:
		(nodo as Parallax2D).scroll_scale = Vector2(campos["px"].value, campos["py"].value)
	cambios += 1


func _acercar(factor: float) -> void:
	camara.zoom = (camara.zoom * factor).clamp(Vector2(0.08, 0.08), Vector2(3.0, 3.0))


func _abrir_imagenes() -> void:
	var carpeta := SilverEstudio.carpeta("imagenes")
	menu_imagenes.clear()
	var dir := DirAccess.open(carpeta)
	if dir:
		for archivo: String in dir.get_files():
			if archivo.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"]:
				menu_imagenes.add_item(archivo)
	if menu_imagenes.item_count == 0:
		_avisar("No hay imagenes. Pon tus PNG en esta carpeta y vuelve a tocar «Agregar imagen»:\n%s" % carpeta)
		if not Global.is_mobile:
			OS.shell_open(carpeta)
		return
	menu_imagenes.popup(Rect2i(Vector2i(get_viewport().get_mouse_position()) - Vector2i(260, 0), Vector2i(250, 0)))


func _agregar_imagen(i: int) -> void:
	var archivo := menu_imagenes.get_item_text(i)
	var imagen := Image.load_from_file(SilverEstudio.carpeta("imagenes").path_join(archivo))
	if imagen == null:
		_avisar("No se pudo leer %s" % archivo)
		return
	cuenta_nuevas += 1
	var capa := Parallax2D.new()
	var base := "Nueva_" + archivo.get_basename().validate_node_name()
	capa.name = base
	while escena.has_node(NodePath(String(capa.name))):
		cuenta_nuevas += 1
		capa.name = "%s_%d" % [base, cuenta_nuevas]
	capa.set_meta(&"imagen", archivo)
	capa.z_index = 30
	var s := Sprite2D.new()
	s.name = "Sprite"
	s.centered = false
	s.texture = ImageTexture.create_from_image(imagen)
	s.position = (camara.position - Vector2(imagen.get_size()) / 2.0).round()
	capa.add_child(s)
	escena.add_child(capa)
	_juntar_capas()
	_llenar_lista()
	for k: int in capas.size():
		if capas[k]["nodo"] == capa:
			lista.select(k)
			_elegir(k)
	cambios += 1
	_avisar("Agregada %s. Arrastrala a su lugar; con «Orden» va delante o detras." % archivo)


func _borrar_capa() -> void:
	if elegida < 0:
		return
	var nodo: Node2D = capas[elegida]["nodo"]
	if not nodo.has_meta(&"imagen"):
		_avisar("Las capas de fabrica no se borran: quitales «Se ve» para esconderlas.")
		return
	escena.remove_child(nodo)
	nodo.queue_free()
	elegida = -1
	_juntar_capas()
	_llenar_lista()
	cambios += 1


static func _lista(v: Vector2) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001)]


func _guardar() -> void:
	var datos := {"escenario": nombre, "guardado": Time.get_datetime_string_from_system(), "capas": {}, "nuevas": [], "puntos": {}}
	for c: Dictionary in capas:
		var nodo: Node2D = c["nodo"]
		var s: Sprite2D = c["sprite"]
		if s == null:
			datos["puntos"][c["n"]] = _lista(nodo.position)
			continue
		datos["capas"][c["n"]] = {
			"pos": _lista(s.position), "escala": _lista(s.scale), "paralaje": _lista((nodo as Parallax2D).scroll_scale),
			"orden": nodo.z_index, "visible": nodo.visible,
		}
		if nodo.has_meta(&"imagen"):
			datos["nuevas"].push_back({"nombre": c["n"], "imagen": nodo.get_meta(&"imagen")})
	var ruta := SilverEstudio.ruta_escenario(nombre)
	if SilverEstudio.escribir(ruta, datos):
		cambios = 0
		_avisar("Guardado:\n%s\nEl juego ya lo usa en las canciones de este escenario." % ruta)
		print("ESTUDIO escenario guardado en ", ruta)
	else:
		_avisar("No se pudo escribir %s" % ruta)


func _restaurar() -> void:
	var ruta := SilverEstudio.ruta_escenario(nombre)
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ruta)
	SceneManager.swap_to_file(SilverMenus.ESTUDIO_ESCENARIO)


func _salir() -> void:
	SceneManager.transition_to_file(SilverMenus.ESTUDIO)


func _avisar(texto: String) -> void:
	estado.text = texto


func _dibujar_marco() -> void:
	if elegida < 0 or elegida >= capas.size():
		return
	var c: Dictionary = capas[elegida]
	var s: Sprite2D = c["sprite"]
	var grueso := 3.0 / camara.zoom.x
	if s and s.texture:
		var t := s.get_global_transform()
		var caja := s.get_rect()
		var puntos := PackedVector2Array([t * caja.position, t * Vector2(caja.end.x, caja.position.y), t * caja.end, t * Vector2(caja.position.x, caja.end.y), t * caja.position])
		marco.draw_polyline(puntos, Color(1.0, 0.85, 0.2), grueso)
	else:
		var p: Vector2 = (c["nodo"] as Node2D).global_position
		marco.draw_arc(p, 26.0 / camara.zoom.x, 0.0, TAU, 32, Color(1.0, 0.85, 0.2), grueso)
		marco.draw_line(p + Vector2(-40.0, 0.0) / camara.zoom.x, p + Vector2(40.0, 0.0) / camara.zoom.x, Color(1.0, 0.85, 0.2), grueso)


func _process(_delta: float) -> void:
	marco.queue_redraw()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"menu_cancel"):
		_salir()
	elif evento is InputEventMouseButton:
		var boton := evento as InputEventMouseButton
		if boton.button_index == MOUSE_BUTTON_WHEEL_UP and boton.pressed:
			_acercar(1.1)
		elif boton.button_index == MOUSE_BUTTON_WHEEL_DOWN and boton.pressed:
			_acercar(1.0 / 1.1)
		elif boton.button_index == MOUSE_BUTTON_LEFT:
			arrastra = boton.pressed
			paneo = boton_camara.button_pressed
		elif boton.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			arrastra = boton.pressed
			paneo = true
	elif evento is InputEventMouseMotion and arrastra:
		var paso: Vector2 = (evento as InputEventMouseMotion).relative / camara.zoom
		if paneo:
			camara.position -= paso
		elif elegida >= 0:
			var c: Dictionary = capas[elegida]
			var s: Sprite2D = c["sprite"]
			if s:
				s.position += paso
			else:
				(c["nodo"] as Node2D).position += paso
			cambios += 1
			_elegir(elegida)
