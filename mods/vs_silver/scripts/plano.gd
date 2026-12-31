class_name SilverPlano
extends RefCounted
## Fondo plano (telefono y «Efectos ligeros»; pedido del usuario: todo predibujado en la computadora, para que el
## telefono solo muestre imagenes, como las consolas antiguas). Cielo, nubes, mar y edificios dejan de ser cuatro
## capas del tamano de la pantalla, cada una con su sombreador: se componen UNA vez en la Mac
## (`--hornear-plano`, lo corre herramientas/hornear_planos.sh) y se guardan en mods/vs_silver/horneado/.
## En el juego queda una sola capa. Las olas siguen moviendose (ocho imagenes de la franja del agua que se funden
## de dos en dos). Lo que se pierde: las nubes ya no se mecen solas, las ventanas quedan encendidas fijas y esas
## cuatro capas se mueven juntas con la camara. En la computadora, con los efectos normales, nada de esto se usa.

const CARPETA := "res://mods/vs_silver/horneado/"
const CAPAS: Array[String] = ["Cielo", "Nubes", "Mar", "Edificios"]
const FASES := 8
## Lado mas largo que puede medir la imagen (hay telefonos que no leen mas).
const TOPE := 4096.0

var fondo: Sprite2D
var material: ShaderMaterial
var bandas: Array[Texture2D] = []
var sol_visto := 1.0
## Barandal: su imagen con las sombras de los barrotes ya dibujada; encima, una pieza que solo pinta las sombras
## de los personajes en los cuadritos donde caen (antes el sombreador corria en todo el piso: 5.7 ms en el telefono).
var material_madera: ShaderMaterial
var sombras: Polygon2D
var guion_visto: Node
const PROYECCION := 1.65


## Nombre de los archivos de un escenario: su carpeta y si es de noche.
static func base(guion: Node) -> String:
	return "%s_%s" % [String(guion.stage.scene_file_path).get_base_dir().get_file(), "noche" if guion.noche else "dia"]


static func hay(guion: Node) -> bool:
	var b := base(guion)
	return ResourceLoader.exists(CARPETA + b + "_sol.png") and FileAccess.file_exists(CARPETA + b + ".json")


## En el juego: pone la imagen compuesta y esconde las cuatro capas que reemplaza.
func armar(guion: Node) -> bool:
	var b := base(guion)
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(CARPETA + b + ".json"))
	if not datos is Dictionary:
		return false
	var mar: Sprite2D = guion.mar
	material = ShaderMaterial.new()
	material.shader = load("res://mods/vs_silver/shaders/plano.gdshader")
	material.set_shader_parameter(&"u_nosol", load(CARPETA + b + "_nosol.png"))
	for k: int in FASES:
		bandas.push_back(load(CARPETA + "%s_banda_%d.png" % [b, k]))
	var alto: float = datos["medida"][1]
	material.set_shader_parameter(&"u_banda", Vector2(datos["banda"][0] / alto, (datos["banda"][0] + datos["banda"][1]) / alto))
	fondo = Sprite2D.new()
	fondo.texture = load(CARPETA + b + "_sol.png")
	fondo.centered = false
	fondo.position = Vector2(datos["origen"][0], datos["origen"][1])
	fondo.scale = Vector2.ONE / float(datos["densidad"])
	fondo.material = material
	# Va en la capa del mar: se mueve con la camara como el y se esconde cuando otro fondo tapa el escenario.
	mar.get_parent().add_child(fondo)
	mar.get_parent().move_child(fondo, 0)
	for capa: String in CAPAS:
		var s: Sprite2D = guion.stage.get_node_or_null(NodePath(capa + "/Sprite"))
		if s:
			s.visible = false
	guion_visto = guion
	var madera: Sprite2D = guion.madera
	if madera and guion.material_madera and ResourceLoader.exists(CARPETA + b + "_madera.png") and not SilverMenus.args().has("--sin-madera-plana"):
		sombras = Polygon2D.new()
		sombras.texture = madera.texture
		sombras.material = guion.material_madera
		sombras.position = madera.position
		sombras.scale = madera.scale
		sombras.z_index = 1
		(guion.material_madera as ShaderMaterial).set_shader_parameter(&"u_solo_sombras", 1.0)
		madera.get_parent().add_child(sombras)
		material_madera = ShaderMaterial.new()
		material_madera.shader = load("res://mods/vs_silver/shaders/horneado.gdshader")
		madera.texture = load(CARPETA + b + "_madera.png")
		madera.material = material_madera
	mover(0.0, 1.0)
	return true


func mover(segundos: float, sol: float) -> void:
	var fase := fposmod(segundos, guion_ciclo()) / guion_ciclo() * FASES
	material.set_shader_parameter(&"u_a", bandas[int(fase) % FASES])
	material.set_shader_parameter(&"u_b", bandas[(int(fase) + 1) % FASES])
	material.set_shader_parameter(&"u_mezcla", fase - floorf(fase))
	if absf(sol - sol_visto) > 0.004:
		sol_visto = sol
		material.set_shader_parameter(&"u_sol", sol)
	if sombras:
		_acomodar_sombras()


## Un cuadrito por cada sombra de personaje sobre el piso (los que se enciman se juntan en uno).
func _acomodar_sombras() -> void:
	var m: ShaderMaterial = guion_visto.material_madera
	var sol: float = m.get_shader_parameter(&"u_sol")
	var cajas: Array[Rect2] = []
	for q: String in ["gf", "silver", "bf"]:
		var area: Variant = m.get_shader_parameter("u_area_" + q)
		if not (area is Vector4) or area.z < 0.0001:
			continue
		var y1: float = minf(1.0, area.y + area.w)
		var corre: float = (y1 - area.y) * PROYECCION * (area.x + area.z * 0.5 - sol)
		var caja := Rect2(minf(area.x, area.x + corre), area.y, area.z + absf(corre), y1 - area.y).grow(0.004)
		caja = caja.intersection(Rect2(0.0, 0.0, 1.0, 1.0))
		if caja.size.x <= 0.0 or caja.size.y <= 0.0:
			continue
		var junta := true
		while junta:
			junta = false
			for k: int in cajas.size():
				if cajas[k].intersects(caja):
					caja = caja.merge(cajas[k])
					cajas.remove_at(k)
					junta = true
					break
		cajas.push_back(caja)
	var medida: Vector2 = sombras.texture.get_size()
	var puntos := PackedVector2Array()
	var caras: Array = []
	for caja: Rect2 in cajas:
		var n := puntos.size()
		puntos.append_array(PackedVector2Array([caja.position * medida, Vector2(caja.end.x, caja.position.y) * medida, caja.end * medida, Vector2(caja.position.x, caja.end.y) * medida]))
		caras.push_back(PackedInt32Array([n, n + 1, n + 2, n + 3]))
	sombras.visible = not cajas.is_empty()
	sombras.polygon = puntos
	sombras.uv = puntos
	sombras.polygons = caras


## Lo que dura una vuelta de olas: el mismo ciclo con que se dibujaron (MAR_CICLO en silver.gd).
static func guion_ciclo() -> float:
	return 5.0265


## En la computadora, con `--hornear-plano`: compone las capas tal como se ven en modo fijo y las guarda.
static func hornear(guion: Node) -> void:
	var arbol: SceneTree = guion.get_tree()
	var escenario: Node = guion.stage
	var mar: Sprite2D = guion.mar
	var capa_mar: Parallax2D = mar.get_parent()
	# Donde queda cada capa respecto a la del mar depende de la camara. Se compone con la camara a medio camino
	# entre los dos cantantes: ahi el encaje es exacto y hacia los lados se corre apenas.
	var camara: Camera2D = guion.camera
	var k_ahora: Vector2 = capa_mar.position / (Vector2.ONE - capa_mar.scroll_scale)
	var corrimiento: Vector2 = k_ahora - camara.get_screen_center_position()
	# Centro de la camara a medio camino entre los dos cantantes (medido en el juego: rival -50, 600; jugador 931, 578).
	var medio := Vector2(440.0, 589.0)
	var k: Vector2 = medio + corrimiento
	var piezas: Array[Dictionary] = []
	var zona := Rect2()
	for capa: String in CAPAS:
		var s: Sprite2D = escenario.get_node_or_null(NodePath(capa + "/Sprite"))
		if s == null or s.texture == null:
			continue
		var padre: Parallax2D = s.get_parent()
		var lugar: Vector2 = (guion.nubes_base if s == guion.nubes else s.position) + k * (capa_mar.scroll_scale - padre.scroll_scale)
		var medida: Vector2 = (s.region_rect.size if s.region_enabled else s.texture.get_size()) * s.scale
		var r := Rect2(lugar, medida)
		zona = r if piezas.is_empty() else zona.merge(r)
		piezas.push_back({"s": s, "lugar": lugar})
	var densidad: float = minf(1.0 / mar.scale.x, TOPE / maxf(zona.size.x, zona.size.y))
	var medida_px := Vector2i(ceili(zona.size.x * densidad), ceili(zona.size.y * densidad))
	var lienzo := SubViewport.new()
	lienzo.size = medida_px
	lienzo.transparent_bg = false
	lienzo.disable_3d = true
	lienzo.render_target_update_mode = SubViewport.UPDATE_DISABLED
	guion.add_child(lienzo)
	var raiz := Node2D.new()
	raiz.scale = Vector2(densidad, densidad)
	raiz.position = -zona.position * densidad
	lienzo.add_child(raiz)
	var copia_mar: Sprite2D = null
	var luz_ciudad: ShaderMaterial = null
	for p: Dictionary in piezas:
		var s: Sprite2D = p["s"]
		var c := Sprite2D.new()
		c.texture = s.texture
		c.centered = s.centered
		c.region_enabled = s.region_enabled
		c.region_rect = s.region_rect
		c.scale = s.scale
		c.position = p["lugar"]
		c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		c.material = s.material.duplicate() if s.material else null
		raiz.add_child(c)
		if s == mar:
			copia_mar = c
		if s.material == guion.ciudad_luz and c.material:
			luz_ciudad = c.material
			# Ventanas y reflejos quedan fijos: se dibujan en un momento cualquiera.
			luz_ciudad.set_shader_parameter(&"uTiempo", 1.0)
			luz_ciudad.set_shader_parameter(&"uFuerza", 0.9 if guion.noche else 1.0)
	var m_mar: ShaderMaterial = copia_mar.material
	# Franja del agua dentro de la imagen compuesta.
	var franja: Vector2 = guion.mar_mezcla.get_shader_parameter(&"u_franja")
	var alto_mar: float = mar.texture.get_height()
	var y0 := (copia_mar.position.y + franja.x * alto_mar * mar.scale.y - zona.position.y) * densidad
	var y1 := (copia_mar.position.y + minf(franja.y * alto_mar, mar.region_rect.size.y if mar.region_enabled else alto_mar) * mar.scale.y - zona.position.y) * densidad
	var banda := Rect2i(0, floori(y0), medida_px.x, ceili(y1) - floori(y0))
	var carpeta := ProjectSettings.globalize_path(CARPETA)
	DirAccess.make_dir_recursive_absolute(carpeta)
	var b := base(guion)
	for fase: int in FASES:
		var textura: Texture2D = (guion.mar_cuadros[fase] as SubViewport).get_texture()
		m_mar.set_shader_parameter(&"u_a", textura)
		m_mar.set_shader_parameter(&"u_b", textura)
		m_mar.set_shader_parameter(&"u_mezcla", 0.0)
		lienzo.render_target_update_mode = SubViewport.UPDATE_ONCE
		await arbol.process_frame
		await arbol.process_frame
		await arbol.process_frame
		var imagen: Image = lienzo.get_texture().get_image()
		imagen.convert(Image.FORMAT_RGB8)
		if fase == 0:
			imagen.save_png(carpeta + b + "_sol.png")
		imagen.get_region(banda).save_png(carpeta + "%s_banda_%d.png" % [b, fase])
	# Sin luz del sol: el mar sin olas ni reflejos y las ventanas apagadas.
	if luz_ciudad:
		luz_ciudad.set_shader_parameter(&"uFuerza", 0.0)
	(guion.mar_materiales[0] as ShaderMaterial).set_shader_parameter(&"uFuerza", 0.0)
	(guion.mar_cuadros[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	await arbol.process_frame
	await arbol.process_frame
	await arbol.process_frame
	var apagada: Texture2D = (guion.mar_cuadros[0] as SubViewport).get_texture()
	m_mar.set_shader_parameter(&"u_a", apagada)
	m_mar.set_shader_parameter(&"u_b", apagada)
	lienzo.render_target_update_mode = SubViewport.UPDATE_ONCE
	await arbol.process_frame
	await arbol.process_frame
	await arbol.process_frame
	var sin_sol: Image = lienzo.get_texture().get_image()
	sin_sol.convert(Image.FORMAT_RGB8)
	sin_sol.save_png(carpeta + b + "_nosol.png")
	# El barandal con las sombras de sus barrotes (sin personajes), a su medida.
	var madera: Sprite2D = guion.madera
	if madera and guion.material_madera:
		var lienzo_m := SubViewport.new()
		lienzo_m.size = Vector2i(madera.texture.get_size())
		lienzo_m.transparent_bg = true
		lienzo_m.disable_3d = true
		lienzo_m.render_target_update_mode = SubViewport.UPDATE_ONCE
		guion.add_child(lienzo_m)
		var copia_m := Sprite2D.new()
		copia_m.texture = madera.texture
		copia_m.centered = false
		copia_m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var m_madera: ShaderMaterial = guion.material_madera.duplicate()
		for q: String in ["gf", "silver", "bf"]:
			m_madera.set_shader_parameter("u_area_" + q, Vector4.ZERO)
		m_madera.set_shader_parameter(&"u_vineta", 0.0)
		m_madera.set_shader_parameter(&"u_solo_sombras", 0.0)
		copia_m.material = m_madera
		lienzo_m.add_child(copia_m)
		await arbol.process_frame
		await arbol.process_frame
		await arbol.process_frame
		lienzo_m.get_texture().get_image().save_png(carpeta + b + "_madera.png")
	var datos := {"origen": [zona.position.x, zona.position.y], "medida": [medida_px.x, medida_px.y], "densidad": densidad,
		"banda": [banda.position.y, banda.size.y], "fases": FASES}
	var archivo := FileAccess.open(carpeta + b + ".json", FileAccess.WRITE)
	archivo.store_string(JSON.stringify(datos, "\t"))
	archivo.close()
	print("HORNEADO %s %sx%s banda=%s densidad=%.4f" % [b, medida_px.x, medida_px.y, banda, densidad])
	arbol.quit()


# Para Ale: mi cielo, mi mar y mi ciudad caben en una sola imagen: la tuya. Isra.
