@tool
extends Node
## Menus de clic derecho y ficha de los clips de la linea de tiempo (pedido del usuario): ver los nodos de una pista y
## meterle mas, crear un clip eligiendo su tipo, y ponerle nombre, color y ajustes.

const GRUPOS: Array[String] = ["Pantalla", "Escenario", "Cámara", "Flechas y notas", "Texto e imagen"]
const COLORES: Array[String] = ["c0706c", "d98a4b", "e0bd4a", "74a868", "4d9f9a", "5d86b8", "8f74b5", "c778a8", "98a2ad", "ececec"]
const CURVAS := [["Pareja", "lineal"], ["Frena al llegar", "expoOut"], ["Suave", "sineInOut"], ["Suave fuerte", "quadInOut"], ["Frena poco", "quadOut"], ["Arranca lento", "expoIn"]]
const IMAGENES := "res://mods/vs_silver/imagenes/"

## La linea de tiempo (linea_panel.gd).
var p: Control
var abierto: PopupMenu
var ficha: PopupPanel


# ---------- Menus ----------

## Renglones: "-" es una raya; si no {t: texto, h: que hace, sub: otros renglones, no: apagado, i: icono}.
func abrir(renglones: Array, donde: Vector2) -> void:
	if is_instance_valid(abierto):
		abierto.queue_free()
	abierto = _armar(renglones)
	p.add_child(abierto)
	abierto.popup_hide.connect(abierto.queue_free)
	abierto.reset_size()
	abierto.position = Vector2i(p.get_screen_position() + donde)
	abierto.popup()


func _armar(renglones: Array) -> PopupMenu:
	var m := PopupMenu.new()
	m.theme = p.barra.theme
	m.max_size = Vector2i(4000, int(560.0 * p.e))
	for r: Variant in renglones:
		if r is String:
			m.add_separator()
			continue
		if r.has("sub"):
			m.add_submenu_node_item(r["t"], _armar(r["sub"]))
		else:
			m.add_item(r["t"])
		var i := m.item_count - 1
		m.set_item_disabled(i, r.get("no", false))
		if r.has("i"):
			m.set_item_icon(i, r["i"])
			m.set_item_icon_max_width(i, int(16.0 * p.e))
		if r.has("h"):
			m.set_item_metadata(i, r["h"])
	m.index_pressed.connect(func(i: int) -> void:
		var hace: Variant = m.get_item_metadata(i)
		if hace is Callable:
			(hace as Callable).call())
	return m


## «Crear clip»: los tipos, por grupo.
func tipos(segundo: float) -> Array:
	var r: Array = []
	for g: int in GRUPOS.size():
		var suyos: Array = []
		for clave: String in p.EFECTOS:
			if p.EFECTOS[clave][1] == g and not clave.begins_with("imagen"):
				suyos.push_back({"t": p.EFECTOS[clave][0], "h": crear.bind(clave, segundo)})
		if g == 4:
			suyos.push_back({"t": "Imagen o escena...", "h": elegir_imagen.bind(crear_imagen.bind(segundo))})
		r.push_back({"t": GRUPOS[g], "sub": suyos})
	return r


func crear(clave: String, segundo: float) -> void:
	p.agregar_efecto(clave, segundo)
	abrir_ficha(true)


## Los nodos de una pista, uno dentro de otro, como estan en la cancion que corre al centro.
func nodos(papeles: Array) -> Array:
	var r: Array = []
	for papel: String in papeles:
		for i: int in p.nodos.size():
			if p.nodos[i][7] == p.papeles.get(papel, 0):
				r.push_back({"t": _nombre(p.nodos[i]), "i": _icono(p.nodos[i][2]), "sub": _nodo(i, 0)})
	if r.is_empty():
		r.push_back({"t": "Enciende el juego para ver sus nodos" if not p.vivo else "Esta pista no tiene nodos propios", "no": true})
	return r


func _icono(clase: String) -> Texture2D:
	var tema := EditorInterface.get_editor_theme()
	return tema.get_icon(clase if tema.has_icon(clase, &"EditorIcons") else &"Node", &"EditorIcons")


## Los que crea el codigo se llaman «@Sprite2D@81»: mejor decir que son.
func _nombre(n: Array) -> String:
	return "%s (del código)" % n[2] if String(n[1]).begins_with("@") else String(n[1])


func _nodo(i: int, hondo: int) -> Array:
	var n: Array = p.nodos[i]
	var con_escena := not String(n[4]).is_empty()
	var r: Array = [
		{"t": "+ Meter un nodo dentro...", "no": not con_escena, "h": meter.bind(n)},
		{"t": "Abrir en el editor" if con_escena else "Lo crea el código al correr", "no": not con_escena, "h": func() -> void: p._elegir_en_editor(p._nodo_en_editor(n))},
	]
	if not String(n[3]).is_empty():
		r.push_back({"t": "Abrir su guion (%s)" % String(n[3]).get_file(), "h": func() -> void:
			EditorInterface.edit_script(load(n[3]))
			EditorInterface.set_main_screen_editor("Script")})
	var hijos: Array = []
	var j := i + 1
	while j < p.nodos.size() and p.nodos[j][0] > n[0]:
		if p.nodos[j][0] == n[0] + 1:
			hijos.push_back(j)
		j += 1
	if hondo < 4 and not hijos.is_empty():
		r.push_back("-")
		for k: int in mini(hijos.size(), 30):
			r.push_back({"t": _nombre(p.nodos[hijos[k]]), "i": _icono(p.nodos[hijos[k]][2]), "sub": _nodo(hijos[k], hondo + 1)})
		if hijos.size() > 30:
			r.push_back({"t": "y %d más (botón «Nodos»)" % (hijos.size() - 30), "no": true})
	return r


func meter(n: Array) -> void:
	EditorInterface.popup_create_dialog(func(tipo: String) -> void:
		if not tipo.is_empty():
			p.crear_dentro(n, tipo), &"Node", "Sprite2D", "Meter dentro de " + n[1])


# ---------- Imagenes ----------

## Se elige de cualquier carpeta; si es de fuera del proyecto se copia a mods/vs_silver/imagenes.
func elegir_imagen(luego: Callable) -> void:
	var d := EditorFileDialog.new()
	d.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
	d.access = EditorFileDialog.ACCESS_FILESYSTEM
	d.add_filter("*.png,*.jpg,*.jpeg,*.webp,*.svg", "Imágenes")
	d.add_filter("*.tscn", "Escenas de Godot")
	d.file_selected.connect(func(ruta: String) -> void: usar_imagen(ruta, luego))
	d.visibility_changed.connect(func() -> void:
		if not d.visible:
			d.queue_free())
	p.add_child(d)
	d.popup_centered_ratio(0.6)


func usar_imagen(ruta: String, luego: Callable) -> void:
	var adentro := ProjectSettings.localize_path(ruta)
	if not adentro.begins_with("res://"):
		if ruta.get_extension() == "tscn":
			push_warning("VS Silver: la escena tiene que estar dentro del proyecto.")
			return
		DirAccess.make_dir_recursive_absolute(IMAGENES)
		adentro = IMAGENES + ruta.get_file()
		var n := 2
		while FileAccess.file_exists(adentro) and FileAccess.get_md5(adentro) != FileAccess.get_md5(ruta):
			adentro = IMAGENES + "%s-%d.%s" % [ruta.get_file().get_basename(), n, ruta.get_extension()]
			n += 1
		if not FileAccess.file_exists(adentro):
			DirAccess.copy_absolute(ruta, adentro)
			var archivos := EditorInterface.get_resource_filesystem()
			archivos.scan()
			# Hasta que Godot la importe el juego no la puede abrir.
			var limite := Time.get_ticks_msec() + 15000
			while (archivos.is_scanning() or not FileAccess.file_exists(adentro + ".import")) and Time.get_ticks_msec() < limite:
				await get_tree().process_frame
	luego.call(adentro)


func crear_imagen(archivo: String, segundo: float) -> void:
	# En el primer renglon de imagen que este libre en ese momento.
	var cual := ""
	for clave: String in ["imagen3", "imagen2", "imagen"]:
		if not p.clips(clave).any(func(c: Array) -> bool: return c[0] <= segundo + 0.01 and c[1] > segundo):
			cual = clave
	if cual == "":
		push_warning("VS Silver: ya hay tres imágenes en ese momento; mueve o borra una.")
		return
	p.agregar_efecto(cual, segundo, {"a": archivo, "x": 0.0, "y": 0.0, "e": 1.0, "g": 0.0, "d": "frente", "s": 0.3, "f": "lineal"})
	p._decir("arbol", [])
	abrir_ficha(true)


# ---------- Ficha: nombre, color y ajustes ----------

func _caja_ficha(titulo: String) -> GridContainer:
	if is_instance_valid(ficha):
		ficha.queue_free()
	ficha = PopupPanel.new()
	ficha.theme = p.barra.theme
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", int(8.0 * p.e))
	ficha.add_child(columna)
	var l := Label.new()
	l.text = titulo
	l.add_theme_color_override(&"font_color", p.ORO)
	columna.add_child(l)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override(&"h_separation", int(10.0 * p.e))
	g.add_theme_constant_override(&"v_separation", int(6.0 * p.e))
	columna.add_child(g)
	var listo := Button.new()
	listo.text = "Listo"
	listo.pressed.connect(ficha.hide)
	columna.add_child(listo)
	ficha.popup_hide.connect(ficha.queue_free)
	return g


func _renglon(g: GridContainer, nombre: String, que: Control) -> void:
	var l := Label.new()
	l.text = nombre
	l.add_theme_color_override(&"font_color", p.TENUE)
	g.add_child(l)
	que.custom_minimum_size.x = 230.0 * p.e
	g.add_child(que)


func _nombre_y_color(g: GridContainer, nombre: String, color: Color, al_nombrar: Callable, al_pintar: Callable) -> LineEdit:
	var campo := LineEdit.new()
	campo.text = nombre
	campo.select_all_on_focus = true
	campo.text_changed.connect(al_nombrar)
	campo.text_submitted.connect(func(_t: String) -> void: ficha.hide())
	_renglon(g, "Nombre", campo)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", int(3.0 * p.e))
	var libre := ColorPickerButton.new()
	libre.color = color
	libre.edit_alpha = false
	libre.custom_minimum_size = Vector2(34.0, 20.0) * p.e
	libre.tooltip_text = "Otro color"
	libre.color_changed.connect(al_pintar)
	for c: String in COLORES:
		var b := ColorRect.new()
		b.color = Color(c)
		b.custom_minimum_size = Vector2(16.0, 20.0) * p.e
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				libre.color = b.color
				al_pintar.call(b.color))
		fila.add_child(b)
	fila.add_child(libre)
	_renglon(g, "Color", fila)
	return campo


func _numero(g: GridContainer, nombre: String, valor: float, de: float, a: float, paso: float, luego: Callable) -> void:
	var n := SpinBox.new()
	n.min_value = de
	n.max_value = a
	n.step = paso
	n.allow_greater = true
	n.allow_lesser = de < 0.0
	n.value = valor
	n.value_changed.connect(luego)
	_renglon(g, nombre, n)


func _lista(g: GridContainer, nombre: String, opciones: Array, actual: String, luego: Callable) -> void:
	var o := OptionButton.new()
	for i: int in opciones.size():
		o.add_item(opciones[i][0])
		if opciones[i][1] == actual:
			o.selected = i
	o.item_selected.connect(func(i: int) -> void: luego.call(opciones[i][1]))
	_renglon(g, nombre, o)


## Ficha del clip elegido. Cada cambio se ve al momento y se puede deshacer.
func abrir_ficha(nuevo: bool = false) -> void:
	if p.clip < 0 or p.clip >= p.eventos.size():
		return
	var ev: Dictionary = p.eventos[p.clip]
	var v: Dictionary = ev["v"]
	var clave := String(v.get("n", ""))
	var dato: Array = p._dato(clave)
	var g := _caja_ficha(("Clip nuevo: " if nuevo else "") + dato[0])
	var campo := _nombre_y_color(g, ev.get("nombre", dato[0]), Color(String(ev["color"])) if ev.has("color") else p.TONOS[dato[1]],
		func(t: String) -> void: p.cambiar_clip("nombre", t if t.strip_edges() != "" else null),
		func(c: Color) -> void: p.cambiar_clip("color", c.to_html(false)))
	if clave.begins_with("imagen"):
		var archivo := Button.new()
		archivo.text = String(v["a"]).get_file()
		archivo.pressed.connect(func() -> void: elegir_imagen(func(ruta: String) -> void: p.cambiar_clip("a", ruta, true)))
		_renglon(g, "Archivo", archivo)
		_numero(g, "Lados", v.get("x", 0.0), -2000.0, 2000.0, 1.0, func(n: float) -> void: p.cambiar_clip("x", n, true))
		_numero(g, "Alto", v.get("y", 0.0), -2000.0, 2000.0, 1.0, func(n: float) -> void: p.cambiar_clip("y", n, true))
		_numero(g, "Tamaño", v.get("e", 1.0), 0.01, 10.0, 0.01, func(n: float) -> void: p.cambiar_clip("e", n, true))
		_numero(g, "Giro", v.get("g", 0.0), -360.0, 360.0, 1.0, func(n: float) -> void: p.cambiar_clip("g", n, true))
		_lista(g, "Dónde", [["Delante de los personajes", "frente"], ["Detrás de los personajes", "fondo"], ["Encima de todo, fija", "interfaz"]], v.get("d", "frente"), func(d: String) -> void: p.cambiar_clip("d", d, true))
	elif v.get("a") is float or v.get("a") is int:
		_numero(g, "Valor", v["a"], -1000.0, 1000.0, 0.01, func(n: float) -> void: p.cambiar_clip("a", n, true))
	elif clave == "letra":
		var texto := LineEdit.new()
		texto.text = str(v.get("a", ""))
		texto.text_changed.connect(func(t: String) -> void: p.cambiar_clip("a", t, true))
		_renglon(g, "Letra", texto)
	if v.get("s") != null:
		_numero(g, "Tarda (segundos)", v["s"], 0.0, 30.0, 0.01, func(n: float) -> void: p.cambiar_clip("s", n, true))
	if v.get("f") != null and not clave.begins_with("imagen"):
		_lista(g, "Cómo llega", CURVAS, v["f"], func(f: String) -> void: p.cambiar_clip("f", f, true))
	_mostrar(campo)


func abrir_marca(nombre: String) -> void:
	var g := _caja_ficha("Marca")
	var este := [nombre]
	var campo := _nombre_y_color(g, nombre, p.animacion.get_marker_color(nombre),
		func(t: String) -> void:
			if p.cambiar_marca(este[0], t, p.animacion.get_marker_color(este[0])):
				este[0] = t,
		func(c: Color) -> void: p.cambiar_marca(este[0], este[0], c))
	_mostrar(campo)


func _mostrar(campo: LineEdit) -> void:
	p.add_child(ficha)
	ficha.reset_size()
	var donde: Vector2 = p.get_screen_position() + p.get_local_mouse_position() + Vector2(8.0, 8.0) * p.e
	var pantalla := DisplayServer.screen_get_usable_rect(p.get_window().current_screen)
	donde = donde.min(Vector2(pantalla.end - ficha.size)).max(Vector2(pantalla.position))
	ficha.popup(Rect2i(Vector2i(donde), ficha.size))
	campo.grab_focus()

# Para Ale: de todos los clips de mi vida, los mejores son contigo. Isra.
