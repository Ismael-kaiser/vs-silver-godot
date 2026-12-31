class_name SilverEstudio
## Estudio de VS Silver (pedido del usuario): lo que comparten el estudio de eventos y el de escenarios.
## Lo que se guarda va a Documentos/VS Silver estudio (o a la carpeta del juego si ahi no se puede escribir)
## y el juego lo usa encima de lo que trae de fabrica; borrar el archivo devuelve lo original.

static var escenario_elegido: String = "silver_sunset"
static var _base: String = ""


static func carpeta(sub: String) -> String:
	if _base.is_empty():
		var documentos := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
		_base = "user://estudio"
		if not documentos.is_empty():
			var prueba := documentos.path_join("VS Silver estudio")
			DirAccess.make_dir_recursive_absolute(prueba)
			var f := FileAccess.open(prueba.path_join(".prueba"), FileAccess.WRITE)
			if f:
				f.close()
				DirAccess.remove_absolute(prueba.path_join(".prueba"))
				_base = prueba
	var c := _base.path_join(sub)
	DirAccess.make_dir_recursive_absolute(c)
	return c


static func ruta_eventos(cancion: String) -> String:
	return carpeta("eventos").path_join(cancion + ".json")


static func ruta_escenario(nombre: String) -> String:
	return carpeta("escenarios").path_join(nombre + ".json")


static func leer(ruta: String) -> Variant:
	if not FileAccess.file_exists(ruta):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(ruta))


static func escribir(ruta: String, datos: Variant) -> bool:
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(datos, "  "))
	return true


## Letra y tamanos de los paneles del estudio.
static func tema() -> Theme:
	var t := Theme.new()
	t.default_font = load(SilverMenus.FUENTE)
	t.default_font_size = 15
	return t


static func caja(color_borde: Color) -> StyleBoxFlat:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.04, 0.05, 0.09, 0.90)
	fondo.border_color = color_borde
	fondo.set_border_width_all(2)
	fondo.set_corner_radius_all(8)
	fondo.set_content_margin_all(10.0)
	return fondo


## Eventos guardados en el estudio para una cancion: reemplazan a los eventos «Silver» del chart.
static func aplicar_eventos(chart: Chart, cancion: String) -> bool:
	var datos: Variant = leer(ruta_eventos(cancion))
	# Los que se editaron en la linea de tiempo del editor van con el juego.
	if datos == null:
		datos = leer("res://mods/vs_silver/songs/%s/eventos.json" % cancion)
	if not (datos is Dictionary) or not (datos.get("eventos") is Array):
		return false
	poner_eventos(chart, datos["eventos"])
	print("ESTUDIO: %s usa los eventos guardados (%d)" % [cancion, (datos["eventos"] as Array).size()])
	return true


static func poner_eventos(chart: Chart, lista: Array) -> void:
	for i: int in range(chart.events.size() - 1, -1, -1):
		if chart.events[i].name == &"Silver":
			chart.events.remove_at(i)
	for e: Variant in lista:
		if e is Dictionary and e.get("v") is Dictionary:
			chart.events.push_back(DynamicEvent.new(&"Silver", float(e.get("t", 0.0)) / 1000.0, e["v"]))
	chart.events.sort_custom(Chart.sort_events)


static func _par(v: Variant, si_falta: Vector2) -> Vector2:
	return Vector2(float(v[0]), float(v[1])) if v is Array and v.size() >= 2 else si_falta


## Escenario guardado en el estudio: mueve, escala y esconde capas, agrega imagenes nuevas y cambia de lugar a
## los personajes. Devuelve cuanto se movio cada punto de aparicion (para correr a los personajes ya puestos).
static func aplicar_escenario(escena: Node, nombre: String) -> Dictionary:
	var movidos: Dictionary = {}
	var datos: Variant = leer(ruta_escenario(nombre))
	if not (datos is Dictionary):
		return movidos
	for n: Variant in datos.get("nuevas", []):
		if not (n is Dictionary) or escena.has_node(NodePath(String(n.get("nombre", "")))):
			continue
		var imagen := Image.load_from_file(carpeta("imagenes").path_join(String(n.get("imagen", ""))))
		if imagen == null:
			continue
		var capa := Parallax2D.new()
		capa.name = String(n["nombre"])
		capa.set_meta(&"imagen", String(n["imagen"]))
		var s := Sprite2D.new()
		s.name = "Sprite"
		s.centered = false
		s.texture = ImageTexture.create_from_image(imagen)
		capa.add_child(s)
		escena.add_child(capa)
	var capas: Dictionary = datos.get("capas", {})
	for clave: String in capas:
		var capa: Node2D = escena.get_node_or_null(NodePath(clave)) as Node2D
		var d: Dictionary = capas[clave]
		if capa == null:
			continue
		var s: Sprite2D = capa.get_node_or_null(^"Sprite") as Sprite2D
		if s:
			s.position = _par(d.get("pos"), s.position)
			s.scale = _par(d.get("escala"), s.scale)
		if capa is Parallax2D:
			(capa as Parallax2D).scroll_scale = _par(d.get("paralaje"), (capa as Parallax2D).scroll_scale)
		capa.z_index = int(d.get("orden", capa.z_index))
		capa.visible = bool(d.get("visible", true))
	print("ESTUDIO: el escenario %s usa lo guardado" % nombre)
	var puntos: Dictionary = datos.get("puntos", {})
	for clave: String in puntos:
		var punto: Node2D = escena.get_node_or_null(NodePath(clave)) as Node2D
		if punto:
			var nuevo := _par(puntos[clave], punto.position)
			movidos[clave] = nuevo - punto.position
			punto.position = nuevo
	return movidos
