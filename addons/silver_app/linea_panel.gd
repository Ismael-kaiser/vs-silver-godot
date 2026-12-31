@tool
extends Control
## Linea de tiempo de VS Silver, como un editor de video (pedido del usuario): el juego de verdad corre al centro
## del editor y aqui abajo, con el estilo de Beethoven Craft (placas de metal oscuro, dorado y brillo de vidrio), estan
## sus efectos y shaders como clips y las pistas para animar a mano. Letra: Cuprum (OFL, ver Cuprum-OFL.txt). Trabaja sobre la escena vista/linea_<cancion>.tscn abierta y usa el deshacer del editor.
## Al juego le habla por el depurador (herramientas/vista_viva.gd).

const CANCIONES := {"sunset": "Sunset", "chaotic_zone": "Chaotic Zone", "spatial_power": "Spatial Power", "timeless_duel": "Timeless Duel", "absolution": "Absolution", "endless_encore_remix": "Endless Encore"}
## Pista: [nombre a la vista, minimo, maximo, color].
const PISTAS := {
	"camara_x": ["Cámara lados", -600.0, 600.0, Color("5fb3bd")],
	"camara_y": ["Cámara alto", -400.0, 400.0, Color("5fb3bd")],
	"camara_acerca": ["Cámara acercar", 1.0, 2.0, Color("5fb3bd")],
	"camara_giro": ["Cámara girar", -30.0, 30.0, Color("5fb3bd")],
	"flechas_x": ["Flechas lados", -300.0, 300.0, Color("a487c9")],
	"flechas_y": ["Flechas alto", -200.0, 200.0, Color("a487c9")],
	"oscuro": ["Oscurecer", 0.0, 1.0, Color("d3b45a")],
	"orillas": ["Orillas oscuras", 0.0, 1.0, Color("d3b45a")],
	"gris": ["Blanco y negro", 0.0, 1.0, Color("d3b45a")],
	"distorsion": ["Distorsión", 0.0, 1.5, Color("d3b45a")],
	"interfaz": ["Interfaz visible", 0.0, 1.0, Color("d3b45a")],
	"vol_musica": ["Volumen música", -40.0, 6.0, Color("4d9f9a")],
	"vol_silver": ["Volumen Silver", -40.0, 6.0, Color("98a2ad")],
	"vol_bf": ["Volumen BF", -40.0, 6.0, Color("5d86b8")],
}
## Forma de ir de un punto al siguiente (la «transicion» de la llave en Godot).
const CURVAS := [["Suave", -2.0], ["Pareja", 1.0], ["Arranca lento", 2.0], ["Frena al llegar", 0.5], ["Golpe", 0.2]]
## Efecto del chart: [nombre a la vista, grupo, valor en que no hace nada (null: es de un solo golpe), cuanto dura].
const EFECTOS := {
	"glitch": ["Distorsión glitch", 0, null, 0.35], "choque": ["Onda de choque", 0, null, 0.7],
	"destello": ["Destello", 0, null, 0.8], "flash": ["Flash blanco", 0, null, 0.25],
	"borde": ["Borde de color", 0, null, 0.35], "barras": ["Barras de cine", 0, 0.0, 0.0],
	"impacto": ["Temblor fuerte", 0, null, 0.5], "telonJuego": ["Escena a negro", 0, 1.0, 0.0],
	"telonHud": ["Interfaz se va", 0, 1.0, 0.0],
	"negro": ["Galaxia", 1, 0.0, 0.0], "blanco": ["Viaje en blanco", 1, 0.0, 0.0],
	"eclipse": ["Eclipse", 1, 0.0, 0.0], "luz": ["Luces de color", 1, -1.0, 0.0],
	"chispa": ["Partículas", 1, null, 0.4], "sol": ["Luz del sol", 1, 0.75, 0.0],
	"gravedad": ["Gravedad", 1, 0.0, 0.0],
	"golpe": ["Golpe de cámara", 2, null, 0.12], "acerca": ["Acercamiento", 2, 1.03, 0.0],
	"angulo": ["Giro de imagen", 2, 0.0, 0.0], "ladea": ["Ladeo al pulso", 2, 0.0, 0.0],
	"foco": ["Foco de cámara", 2, -1.0, 0.0], "centro": ["Cámara al centro", 2, 0.0, 0.0],
	"cabeza": ["Cámara a la cara", 2, 0.0, 0.0],
	"onda": ["Notas ondulan", 3, null, 6.0], "ebrio": ["Notas mareadas", 3, null, 6.0],
	"vaiven": ["Flechas vaivén", 3, 0.0, 0.0], "inclina": ["Flechas inclinadas", 3, 0.0, 0.0],
	"late": ["Flechas laten", 3, 0.0, 0.0], "brinca": ["Flechas brincan", 3, null, 0.3],
	"remolino": ["Remolino", 3, 0.0, 0.0], "loco": ["Flechas locas", 3, 0.0, 0.0],
	"gira": ["Cruzan de lado", 3, null, 1.0], "velocidad": ["Velocidad notas", 3, 1.0, 0.0],
	"latido": ["Latido interfaz", 3, "off", 0.0],
	"letra": ["Letra", 4, "", 0.0],
	"imagen": ["Imagen 1", 4, "", 0.0], "imagen2": ["Imagen 2", 4, "", 0.0], "imagen3": ["Imagen 3", 4, "", 0.0],
}
const TONOS: Array[Color] = [Color("c0706c"), Color("c2a548"), Color("4d9f9a"), Color("8f74b5"), Color("74a868")]
const ORO := Color("ffe066")
const ORO_HONDO := Color("c9a92c")
const TINTA := Color("ececec")
const TENUE := Color("a3a3a3")
const NEGRO := Color("0b0c0e")
const REGLA := 24.0
## Pistas de audio: [clave en la mezcla, nombre, siglas, color]. Las dos voces salen de un mismo archivo.
const AUDIO := [["musica", "Música", "A1", Color("4d9f9a")], ["silver", "Voz Silver", "A2", Color("98a2ad")], ["bf", "Voz BF", "A3", Color("5d86b8")]]
const ONDA := 32.0
const CARRIL := 20.0
const MEZCLADOR := 240.0
const HERRAMIENTAS := 36.0
const NOMBRES := 184.0
const POR_SEGUNDO := 60.0

var plugin: EditorPlugin
var e: float = 1.0
var raiz: Node
var animacion: Animation
var largo: float = 1.0
var ahora: float = 0.0
var desde: float = 0.0
var ancho_s: float = 14.0
var pista: String = "camara_acerca"
## Segundo del punto elegido en su pista, o -1.
var elegido: float = -1.0
var arrastra: String = ""
## Renglones de abajo del chart: [clase ("titulo", "efecto" o "pista"), clave].
var filas: Array[Array] = []
var corre: float = 0.0
## Los efectos de la cancion, y el elegido por su numero en la lista (-1 ninguno).
var eventos: Array = []
var clip: int = -1
var eventos_antes: Array = []
var agarre_s: float = 0.0
var agarrado: Array = []
## El juego que corre al centro.
var sesion: EditorDebuggerSession
var vivo: bool = false
var tocando: bool = false
var tocar_al_estar: bool = false
var ultimo_ir: float = -1.0
var llaves_antes: Array = []

var fondo: ColorRect
var cabezas: Control
var nombres: Control
var vista: Control
var letra: FontFile
var chapas: Dictionary = {}
var alto_fila: float = 1.0
var acercar: HSlider
var bpm: Label
var que_es: Label
var arbol: Tree
var ver_nodos: Button
## Picos de la musica y de la voz de cada cancion ya leida: {cancion: [musica, voz]}.
var ondas: Dictionary = {}
## Lecturas que siguen corriendo, por cancion.
var tareas_onda: Dictionary = {}
var barra: HBoxContainer
var columna: VBoxContainer
var pie: HBoxContainer
var pistas: Control
var raya: Control
var boton_play: Button
var reloj: Label
var valor: HSlider
var numero: Label
var curva: OptionButton
var al_ritmo: Button
var con_sonido: Button
## Ayudas para el oido, solo en el editor: un golpe por cada nota y el metronomo.
var golpes: Button
var metronomo: Button
var cual: OptionButton
var boton_vivo: Button
var renglones: Control
var perla: Texture2D
var perla_oro: Texture2D
var colores_notas: Array = []
## Editor de chart (chart_linea.gd), en su propio panel a la derecha.
var chart: Control
var acople: EditorDock
var boton_chart: Button
var chart_por_mandar: bool = false
## Mezclador (mezclador.gd): lo que se guarda, y la pista que se oye sola mientras se edita.
var mezcla: Dictionary = {}
var solo: String = ""
var mezclador: Control
## Cuando canta cada quien: [Silver, Boyfriend].
var cantan: Array = [[], []]
## Pistas con el ojo cerrado: no se ven mientras se edita (no se guarda).
var apagadas: Dictionary = {}
## Menus y fichas (menus_linea.gd), y los nodos del juego que corre: lista y cual es cada parte.
var menus: Node
var nodos: Array = []
var papeles: Dictionary = {}
## Clip copiado: [evento, evento que lo cierra o null, cuanto dura].
var copiado: Array = []


func _ready() -> void:
	e = EditorInterface.get_editor_scale()
	custom_minimum_size = Vector2(700.0, 380.0) * e
	focus_mode = Control.FOCUS_ALL
	perla = _perla(Color(0.78, 0.86, 0.95))
	perla_oro = _perla(Color(1.0, 0.76, 0.22))
	var fijos: Dictionary = load("res://mods/vs_silver/scripts/silver.gd").get_script_constant_map()
	for paleta: String in ["PALETA_SILVER", "PALETA_BF"]:
		var tonos: Array = []
		for c: Array in fijos[paleta]:
			tonos.push_back(Color(String(c[1])))
		colores_notas.push_back(tonos)
	letra = FontFile.new()
	letra.load_dynamic_font("res://addons/silver_app/Cuprum.ttf")
	fondo = _placa("metal")
	cabezas = _lienzo(_dibujar_cabezas)
	nombres = _lienzo(_dibujar_nombres)
	vista = _lienzo(_dibujar_vista)
	vista.mouse_filter = Control.MOUSE_FILTER_STOP
	vista.gui_input.connect(_raton_vista)
	pistas = Control.new()
	pistas.clip_contents = true
	pistas.draw.connect(_dibujar_pistas)
	pistas.gui_input.connect(_raton)
	add_child(pistas)
	renglones = Control.new()
	renglones.clip_contents = true
	renglones.draw.connect(_dibujar_renglones)
	renglones.gui_input.connect(_raton_renglones)
	add_child(renglones)
	chart = (load("res://addons/silver_app/chart_linea.gd") as GDScript).new()
	chart.p = self
	acople = EditorDock.new()
	acople.title = "Chart"
	acople.default_slot = EditorDock.DOCK_SLOT_RIGHT_UL
	acople.add_child(chart)
	raya = Control.new()
	raya.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raya.draw.connect(_dibujar_raya)
	add_child(raya)
	mezclador = (load("res://addons/silver_app/mezclador.gd") as GDScript).new()
	mezclador.p = self
	mezclador.visible = false
	add_child(mezclador)
	menus = (load("res://addons/silver_app/menus_linea.gd") as GDScript).new()
	menus.p = self
	add_child(menus)
	_armar_barra()
	resized.connect(_acomodar)
	_acomodar()


## Hoja recortada para dibujar; el raton la atraviesa.
func _lienzo(dibuja: Callable) -> Control:
	var c := Control.new()
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(dibuja)
	add_child(c)
	return c


func _placa(cual_shader: String) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://addons/silver_app/%s.gdshader" % cual_shader)
	r.material = m
	add_child(r)
	return r


## Bolita de metal pulido, dibujada por codigo.
func _perla(tono: Color) -> Texture2D:
	var n := 48
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y: int in n:
		for x: int in n:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / n * 2.0 - Vector2.ONE
			var r := p.length()
			var luz := clampf(1.0 - p.distance_to(Vector2(-0.35, -0.42)) / 1.35, 0.0, 1.0)
			var c := Color(0.06, 0.08, 0.12).lerp(tono, luz)
			c = c.lerp(Color.WHITE, pow(luz, 7.0))
			c = c.lerp(tono, 0.55 * smoothstep(0.72, 0.95, p.dot(Vector2(0.55, 0.83))))
			c = c.lerp(Color(0.02, 0.03, 0.05), smoothstep(0.84, 0.94, r) * 0.85)
			c.a = 1.0 - smoothstep(0.93, 1.0, r)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Placa redondeada con degradado de arriba a abajo, filo claro y orilla. Se dibuja una vez y se estira.
func _chapa(arriba: Color, abajo: Color, orilla: Color, radio: float = 6.0) -> StyleBoxTexture:
	var clave := [arriba, abajo, orilla, radio]
	if chapas.has(clave):
		return chapas[clave]
	var rr := maxf(1.0, radio * e)
	var margen := ceili(rr) + 2
	var n := margen * 2 + 12
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y: int in n:
		for x: int in n:
			var q := (Vector2(x, y) + Vector2(0.5, 0.5) - Vector2(n, n) * 0.5).abs() - Vector2.ONE * (n * 0.5 - rr)
			var d := q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - rr
			var c := arriba.lerp(abajo, y / float(n - 1))
			if d > -1.4 * e - 1.0 and y < margen:
				c = c.lerp(Color.WHITE, 0.10)
			c = c.lerp(Color(orilla, 1.0), orilla.a * clampf(d + 0.8 * e + 0.5, 0.0, 1.0))
			c.a = lerpf(c.a, 1.0, orilla.a * clampf(d + 0.8 * e + 0.5, 0.0, 1.0)) * clampf(0.5 - d, 0.0, 1.0)
			img.set_pixel(x, y, c)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	s.set_texture_margin_all(margen)
	s.content_margin_left = 9.0 * e
	s.content_margin_right = 9.0 * e
	s.content_margin_top = 4.0 * e
	s.content_margin_bottom = 4.0 * e
	chapas[clave] = s
	return s


func _oro() -> StyleBoxTexture:
	return _chapa(Color("fff1b8"), Color("e0bd4a"), Color("6b5510"))


func _hundida() -> StyleBoxTexture:
	return _chapa(Color("08090b"), Color("111215"), Color("33353a"))


func _tema() -> Theme:
	var t := Theme.new()
	t.default_font = letra
	t.default_font_size = int(14.0 * e)
	var orilla := Color("101114")
	for tipo: String in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", tipo, _chapa(Color("505258"), Color("33353a"), orilla))
		t.set_stylebox("hover", tipo, _chapa(Color("63656c"), Color("424449"), orilla))
		t.set_stylebox("pressed", tipo, _oro())
		t.set_stylebox("hover_pressed", tipo, _oro())
		t.set_stylebox("disabled", tipo, _chapa(Color("2f3136"), Color("26282c"), orilla))
		t.set_stylebox("focus", tipo, StyleBoxEmpty.new())
		t.set_color("font_color", tipo, TINTA)
		t.set_color("font_hover_color", tipo, Color.WHITE)
		t.set_color("font_pressed_color", tipo, Color("2a2204"))
		t.set_color("font_hover_pressed_color", tipo, Color("2a2204"))
		t.set_color("font_disabled_color", tipo, Color(0.6, 0.6, 0.6, 0.5))
	var riel := _chapa(Color("0c0d0f"), Color("2a2c30"), Color(0, 0, 0, 0), 3.0).duplicate() as StyleBoxTexture
	riel.content_margin_top = 4.0 * e
	riel.content_margin_bottom = 4.0 * e
	t.set_stylebox("slider", "HSlider", riel)
	t.set_stylebox("grabber_area", "HSlider", StyleBoxEmpty.new())
	t.set_stylebox("grabber_area_highlight", "HSlider", StyleBoxEmpty.new())
	for tipo: String in ["PopupMenu", "PopupPanel"]:
		var placa := _chapa(Color("2b2d32"), Color("1b1d20"), Color("0e0f11"), 5.0).duplicate() as StyleBoxTexture
		placa.set_content_margin_all(8.0 * e)
		t.set_stylebox("panel", tipo, placa)
	t.set_stylebox("hover", "PopupMenu", _oro())
	t.set_color("font_color", "PopupMenu", TINTA)
	t.set_color("font_hover_color", "PopupMenu", Color("2a2204"))
	t.set_color("font_disabled_color", "PopupMenu", Color(TENUE, 0.6))
	t.set_constant("v_separation", "PopupMenu", int(5.0 * e))
	t.set_constant("item_start_padding", "PopupMenu", int(6.0 * e))
	t.set_constant("item_end_padding", "PopupMenu", int(6.0 * e))
	for caja: String in ["normal", "focus", "read_only"]:
		t.set_stylebox(caja, "LineEdit", _hundida())
	t.set_color("font_color", "LineEdit", TINTA)
	var img := _pastilla()
	for icono: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(icono, "HSlider", img)
	return t


## Agarre de los deslizadores: pastilla parada, oscura con orilla clara.
func _pastilla() -> Texture2D:
	var w := int(10.0 * e)
	var h := int(17.0 * e)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		for x: int in w:
			var q := (Vector2(x, y) + Vector2(0.5, 0.5) - Vector2(w, h) * 0.5).abs() - Vector2(0.0, (h - w) * 0.5)
			var d := q.max(Vector2.ZERO).length() - w * 0.5
			var c := Color("3a3c41").lerp(TINTA, clampf(d + 1.6 * e, 0.0, 1.0))
			c.a = clampf(0.5 - d, 0.0, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Iconos propios en una rejilla de 24.
func _icono(en: CanvasItem, cual_icono: String, centro: Vector2, lado: float, tono: Color) -> void:
	var k := lado / 24.0
	var g := 2.0 * k
	var q := func(pts: Array) -> PackedVector2Array:
		var salida: PackedVector2Array = []
		for i: int in range(0, pts.size(), 2):
			salida.push_back(centro + Vector2(pts[i] - 12.0, pts[i + 1] - 12.0) * k)
		return salida
	match cual_icono:
		"tocar": en.draw_colored_polygon(q.call([7, 4, 20, 12, 7, 20]), tono)
		"pausa":
			en.draw_colored_polygon(q.call([6, 5, 10, 5, 10, 19, 6, 19]), tono)
			en.draw_colored_polygon(q.call([14, 5, 18, 5, 18, 19, 14, 19]), tono)
		"inicio":
			en.draw_colored_polygon(q.call([19, 5, 19, 19, 9, 12]), tono)
			en.draw_polyline(q.call([6, 5, 6, 19]), tono, g * 1.3, true)
		"iman":
			en.draw_polyline(q.call([6, 4, 6, 13, 7.5, 17, 12, 19, 16.5, 17, 18, 13, 18, 4]), tono, g * 1.9, true)
			en.draw_polyline(q.call([3.5, 8, 8.5, 8]), tono, g, true)
			en.draw_polyline(q.call([15.5, 8, 20.5, 8]), tono, g, true)
		"sonido":
			en.draw_colored_polygon(q.call([3, 9, 7, 9, 12, 5, 12, 19, 7, 15, 3, 15]), tono)
			en.draw_polyline(q.call([15, 9, 16.5, 12, 15, 15]), tono, g, true)
			en.draw_polyline(q.call([18, 6, 20.5, 12, 18, 18]), tono, g, true)
		"punto":
			en.draw_polyline(q.call([10, 6, 17, 13, 10, 20, 3, 13, 10, 6, 11, 7]), tono, g, true)
			en.draw_polyline(q.call([18, 2, 18, 8]), tono, g, true)
			en.draw_polyline(q.call([15, 5, 21, 5]), tono, g, true)
		"borrar":
			en.draw_polyline(q.call([4, 7, 20, 7]), tono, g, true)
			en.draw_polyline(q.call([6, 7, 7, 20, 17, 20, 18, 7]), tono, g, true)
			en.draw_polyline(q.call([9, 7, 9, 4, 15, 4, 15, 7]), tono, g, true)
		"cortar":
			en.draw_polyline(q.call([8, 15, 17, 3]), tono, g, true)
			en.draw_polyline(q.call([16, 15, 7, 3]), tono, g, true)
			en.draw_arc(q.call([6, 18])[0], 3.0 * k, 0.0, TAU, 20, tono, g, true)
			en.draw_arc(q.call([18, 18])[0], 3.0 * k, 0.0, TAU, 20, tono, g, true)
		"duplicar":
			en.draw_polyline(q.call([8, 8, 20, 8, 20, 20, 8, 20, 8, 8]), tono, g, true)
			en.draw_polyline(q.call([5, 16, 4, 16, 4, 4, 16, 4, 16, 5]), tono, g, true)
		"marca":
			en.draw_polyline(q.call([6, 3, 6, 21]), tono, g, true)
			en.draw_colored_polygon(q.call([7, 4, 19, 8, 7, 13]), tono)
		"ojo", "ojo_no":
			en.draw_polyline(q.call([2, 12, 6, 8, 12, 6, 18, 8, 22, 12, 18, 16, 12, 18, 6, 16, 2, 12]), tono, g, true)
			if cual_icono == "ojo":
				en.draw_circle(centro, 3.0 * k, tono, true, -1.0, true)
			else:
				en.draw_polyline(q.call([4, 20, 20, 4]), tono, g, true)
		"lapiz":
			en.draw_polyline(q.call([4, 20, 5, 15, 16, 4, 20, 8, 9, 19, 4, 20]), tono, g, true)
			en.draw_polyline(q.call([13.5, 6.5, 17.5, 10.5]), tono, g, true)
		"marco":
			for esquina: Array in [[4, 9, 4, 4, 9, 4], [15, 4, 20, 4, 20, 9], [20, 15, 20, 20, 15, 20], [9, 20, 4, 20, 4, 15]]:
				en.draw_polyline(q.call(esquina), tono, g, true)
			en.draw_colored_polygon(q.call([9, 9, 15, 9, 15, 15, 9, 15]), tono)
		"golpe":
			# Una flecha que cae y sus chispas.
			en.draw_colored_polygon(q.call([12, 21, 4, 13, 9, 13, 9, 7, 15, 7, 15, 13, 20, 13]), tono)
			en.draw_polyline(q.call([12, 1.5, 12, 4.5]), tono, g, true)
			en.draw_polyline(q.call([4.5, 4, 6.5, 6.5]), tono, g, true)
			en.draw_polyline(q.call([19.5, 4, 17.5, 6.5]), tono, g, true)
		"tic":
			en.draw_polyline(q.call([8, 4, 16, 4, 20, 20, 4, 20, 8, 4]), tono, g, true)
			en.draw_polyline(q.call([12, 16, 17, 7]), tono, g, true)
			en.draw_polyline(q.call([6, 16, 18, 16]), tono, g, true)
		"espejo":
			en.draw_polyline(q.call([12, 3, 12, 21]), tono, g, true)
			en.draw_colored_polygon(q.call([9, 7, 9, 17, 2, 12]), tono)
			en.draw_polyline(q.call([15, 7, 15, 17, 22, 12, 15, 7]), tono, g, true)
		"lados":
			en.draw_polyline(q.call([4, 8, 19, 8]), tono, g, true)
			en.draw_polyline(q.call([15, 4, 19, 8, 15, 12]), tono, g, true)
			en.draw_polyline(q.call([20, 16, 5, 16]), tono, g, true)
			en.draw_polyline(q.call([9, 12, 5, 16, 9, 20]), tono, g, true)
		"mas", "menos":
			en.draw_arc(q.call([10, 10])[0], 7.0 * k, 0.0, TAU, 32, tono, g, true)
			en.draw_polyline(q.call([15, 15, 21, 21]), tono, g * 1.4, true)
			en.draw_polyline(q.call([7, 10, 13, 10]), tono, g, true)
			if cual_icono == "mas":
				en.draw_polyline(q.call([10, 7, 10, 13]), tono, g, true)
		"seguir":
			en.draw_polyline(q.call([19, 4, 19, 20]), tono, g, true)
			en.draw_polyline(q.call([4, 12, 14, 12]), tono, g, true)
			en.draw_polyline(q.call([10, 8, 14, 12, 10, 16]), tono, g, true)


## Boton de puro icono. Con «prende» se queda dorado al activarlo.
func _boton_icono(cual_icono: String, ayuda: String, prende: bool = false) -> Button:
	var b := Button.new()
	b.theme = barra.theme
	b.custom_minimum_size = Vector2(28.0, 28.0) * e
	b.tooltip_text = ayuda
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = prende
	b.set_meta(&"icono", cual_icono)
	b.draw.connect(func() -> void:
		_icono(b, b.get_meta(&"icono"), b.size * 0.5, 17.0 * e, Color("2a2204") if b.button_pressed else (Color(TENUE, 0.4) if b.disabled else TINTA)))
	return b


func _boton(texto: String, ayuda: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.tooltip_text = ayuda
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(accion)
	barra.add_child(b)
	return b


func _pantallita(ancho: float, tam: float, tono: Color) -> Label:
	var l := Label.new()
	l.custom_minimum_size = Vector2(ancho, 30.0) * e
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_stylebox_override(&"normal", _hundida())
	l.add_theme_font_size_override(&"font_size", int(tam * e))
	l.add_theme_color_override(&"font_color", tono)
	barra.add_child(l)
	return l


func _armar_barra() -> void:
	barra = HBoxContainer.new()
	barra.theme = _tema()
	barra.add_theme_constant_override(&"separation", int(6.0 * e))
	add_child(barra)
	cual = OptionButton.new()
	cual.focus_mode = Control.FOCUS_NONE
	cual.fit_to_longest_item = false
	cual.clip_text = true
	cual.custom_minimum_size.x = 132.0 * e
	cual.tooltip_text = "Canción que se está animando"
	for c: String in CANCIONES:
		cual.add_item(CANCIONES[c])
	cual.selected = -1
	cual.item_selected.connect(func(i: int) -> void:
		EditorInterface.open_scene_from_path("res://mods/vs_silver/vista/linea_%s.tscn" % CANCIONES.keys()[i]))
	barra.add_child(cual)
	var principio := _boton_icono("inicio", "Al principio (Inicio)")
	principio.pressed.connect(func() -> void: ir_a(0.0))
	barra.add_child(principio)
	boton_play = _boton_icono("tocar", "Toca o pausa la canción en el escenario (Espacio)")
	boton_play.pressed.connect(tocar)
	barra.add_child(boton_play)
	reloj = _pantallita(104.0, 21.0, ORO)
	bpm = _pantallita(66.0, 14.0, TINTA)
	var mas := Button.new()
	mas.focus_mode = Control.FOCUS_NONE
	mas.text = "+ Crear clip"
	mas.tooltip_text = "Crea un clip donde está la raya: eliges el tipo, su nombre y su color"
	mas.add_theme_color_override(&"font_color", ORO)
	mas.pressed.connect(func() -> void:
		if _hay():
			menus.abrir(menus.tipos(ahora), barra.position + mas.position + Vector2(0.0, mas.size.y)))
	barra.add_child(mas)
	ver_nodos = Button.new()
	ver_nodos.text = "Nodos"
	ver_nodos.toggle_mode = true
	ver_nodos.focus_mode = Control.FOCUS_NONE
	ver_nodos.tooltip_text = "Los nodos de la canción que está corriendo (escenario, personajes, interfaz): qué guion tiene cada uno, sus animaciones, y crear nodos nuevos dentro"
	ver_nodos.toggled.connect(_ver_nodos)
	barra.add_child(ver_nodos)
	boton_chart = Button.new()
	boton_chart.text = "Chart"
	boton_chart.toggle_mode = true
	boton_chart.focus_mode = Control.FOCUS_NONE
	boton_chart.tooltip_text = "Editor de chart: poner, mover, alargar y borrar las notas de Silver y de Boyfriend. También con doble clic en su clip."
	boton_chart.toggled.connect(ver_chart)
	barra.add_child(boton_chart)
	var ver_mezcla := Button.new()
	ver_mezcla.text = "Mezclador"
	ver_mezcla.toggle_mode = true
	ver_mezcla.focus_mode = Control.FOCUS_NONE
	ver_mezcla.tooltip_text = "Volumen de la música y de cada voz, tono de la canción y volumen general"
	ver_mezcla.toggled.connect(func(si: bool) -> void:
		mezclador.visible = si
		_acomodar())
	barra.add_child(ver_mezcla)
	var hueco := Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_child(hueco)
	valor = (load("res://addons/silver_app/perilla.gd") as GDScript).new()
	valor.e = e
	valor.custom_minimum_size = Vector2(32.0, 32.0) * e
	valor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	valor.tooltip_text = "Valor del clip o de la pista elegida: arrastra arriba o abajo. Con Mayúsculas va más fino."
	valor.value_changed.connect(cambiar_valor)
	barra.add_child(valor)
	var letrero := VBoxContainer.new()
	letrero.custom_minimum_size.x = 104.0 * e
	letrero.alignment = BoxContainer.ALIGNMENT_CENTER
	letrero.add_theme_constant_override(&"separation", int(-3.0 * e))
	barra.add_child(letrero)
	que_es = Label.new()
	que_es.clip_text = true
	que_es.add_theme_font_size_override(&"font_size", int(11.0 * e))
	que_es.add_theme_color_override(&"font_color", TENUE)
	letrero.add_child(que_es)
	numero = Label.new()
	numero.add_theme_font_size_override(&"font_size", int(15.0 * e))
	numero.add_theme_color_override(&"font_color", TINTA)
	letrero.add_child(numero)
	curva = OptionButton.new()
	curva.focus_mode = Control.FOCUS_NONE
	curva.fit_to_longest_item = false
	curva.clip_text = true
	curva.custom_minimum_size.x = 118.0 * e
	curva.tooltip_text = "Cómo va de este punto al siguiente"
	for c: Array in CURVAS:
		curva.add_item(c[0])
	curva.item_selected.connect(_cambiar_curva)
	barra.add_child(curva)
	boton_vivo = _boton("Encender", "Enciende o apaga el juego del centro", func() -> void:
		if EditorInterface.is_playing_scene():
			EditorInterface.stop_playing_scene()
		else:
			encender())
	# Columna de herramientas.
	columna = VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", int(4.0 * e))
	add_child(columna)
	al_ritmo = _boton_icono("iman", "Imán: clips y puntos se pegan al ritmo de la canción", true)
	al_ritmo.button_pressed = true
	con_sonido = _boton_icono("sonido", "Sonido del juego", true)
	con_sonido.button_pressed = true
	con_sonido.toggled.connect(func(si: bool) -> void: _decir("sonido", [si]))
	golpes = _boton_icono("golpe", "Sonido al tocar cada nota: agudo las de Boyfriend, grave las de Silver", true)
	metronomo = _boton_icono("tic", "Metrónomo: un golpe por pulso, más fuerte al empezar cada compás", true)
	for b: Button in [golpes, metronomo]:
		b.toggled.connect(func(_si: bool) -> void: _mandar_oido())
	var punto := _boton_icono("punto", "Punto en la pista elegida, donde está la raya (K)")
	punto.pressed.connect(poner_punto)
	var tira := _boton_icono("borrar", "Borra el clip o el punto elegido (Supr)")
	tira.pressed.connect(borrar)
	var corta := _boton_icono("cortar", "Corta el clip elegido donde está la raya (C)")
	corta.pressed.connect(func() -> void: cortar(ahora))
	var otro := _boton_icono("duplicar", "Duplica el clip elegido (Cmd+D). También Cmd+C y Cmd+V")
	otro.pressed.connect(duplicar)
	var bandera := _boton_icono("marca", "Pone una marca con nombre y color donde está la raya (M)")
	bandera.pressed.connect(func() -> void: poner_marca(ahora))
	var seguir := _boton_icono("seguir", "Lleva la vista a donde está la raya")
	seguir.pressed.connect(func() -> void: _ver(ahora - ancho_s * 0.3, ancho_s))
	for b: Button in [al_ritmo, con_sonido, golpes, metronomo, corta, otro, punto, bandera, tira, seguir]:
		columna.add_child(b)
	# Abajo a la derecha: cuanto se ve y que tan altos van los renglones.
	pie = HBoxContainer.new()
	pie.theme = barra.theme
	pie.add_theme_constant_override(&"separation", int(6.0 * e))
	add_child(pie)
	var todo := Button.new()
	todo.text = "Todo"
	todo.tooltip_text = "Ver la canción completa"
	todo.focus_mode = Control.FOCUS_NONE
	todo.add_theme_font_size_override(&"font_size", int(12.0 * e))
	todo.pressed.connect(func() -> void: _ver(0.0, largo))
	pie.add_child(todo)
	acercar = _deslizador("Zoom", 0.0, 1.0)
	acercar.value_changed.connect(func(v: float) -> void:
		var nuevo := largo * pow(2.0 / largo, v)
		var fijo := clampf(ahora, desde, desde + ancho_s)
		_ver(fijo - (fijo - desde) * nuevo / ancho_s, nuevo))
	var altos := _deslizador("Alto", 0.8, 2.0)
	altos.value = alto_fila
	altos.value_changed.connect(func(v: float) -> void:
		alto_fila = v
		_mover_vista(0.0))
	_armar_arbol()


# ---------- Vista «Nodos»: lo que hay dentro de la cancion que esta corriendo ----------

func _armar_arbol() -> void:
	arbol = Tree.new()
	arbol.theme = barra.theme
	arbol.visible = false
	arbol.columns = 2
	arbol.hide_root = true
	arbol.column_titles_visible = true
	arbol.set_column_title(0, "Nodo")
	arbol.set_column_title(1, "Guion (script)")
	arbol.set_column_expand_ratio(0, 3)
	arbol.set_column_expand_ratio(1, 2)
	arbol.add_theme_stylebox_override(&"panel", _chapa(Color("17191c"), Color("17191c"), Color("0e0f11"), 4.0))
	arbol.add_theme_color_override(&"font_color", TINTA)
	arbol.button_clicked.connect(_boton_arbol)
	arbol.item_activated.connect(func() -> void:
		var n: Variant = arbol.get_selected().get_metadata(0)
		if n is Array and not String(n[3]).is_empty():
			_boton_arbol(arbol.get_selected(), 1, 0, MOUSE_BUTTON_LEFT))
	add_child(arbol)


func _ver_nodos(si: bool) -> void:
	arbol.visible = si
	if si and vivo:
		_decir("arbol", [])
	elif si:
		arbol.clear()
		arbol.create_item(arbol.create_item()).set_text(0, "Encendiendo el juego para leer sus nodos...")
		encender()


func _llenar_arbol(lista: Array) -> void:
	arbol.clear()
	var tema := EditorInterface.get_editor_theme()
	var pila: Array[TreeItem] = [arbol.create_item()]
	for n: Array in lista:
		pila.resize(n[0] + 1)
		var it := arbol.create_item(pila[n[0]])
		pila.push_back(it)
		it.set_text(0, n[1])
		it.set_icon(0, tema.get_icon(n[2] if tema.has_icon(n[2], &"EditorIcons") else &"Node", &"EditorIcons"))
		it.set_metadata(0, n)
		it.collapsed = n[0] >= 2
		if String(n[4]).is_empty():
			it.set_custom_color(0, TENUE)
			it.set_tooltip_text(0, "%s · lo crea el código al correr: para cambiarlo abre su guion" % n[2])
		else:
			it.set_tooltip_text(0, "%s · de %s" % [n[2], String(n[4]).get_file()])
			it.add_button(0, tema.get_icon(&"Add", &"EditorIcons"), 1, false, "Crear un nodo nuevo dentro de este (abre su escena)")
			it.add_button(0, tema.get_icon(&"PackedScene", &"EditorIcons"), 2, false, "Abrir su escena con este nodo elegido")
		if not String(n[3]).is_empty():
			it.set_text(1, String(n[3]).get_file())
			it.set_custom_color(1, ORO)
			it.set_tooltip_text(1, n[3])
			it.add_button(1, tema.get_icon(&"Script", &"EditorIcons"), 0, false, "Abrir este guion")
		if not (n[6] as PackedStringArray).is_empty():
			var carpeta := arbol.create_item(it)
			carpeta.set_text(0, "Animaciones (%d)" % n[6].size())
			carpeta.set_icon(0, tema.get_icon(&"Animation", &"EditorIcons"))
			carpeta.set_custom_color(0, ORO_HONDO)
			carpeta.collapsed = true
			for nombre: String in n[6]:
				arbol.create_item(carpeta).set_text(0, nombre)


func _boton_arbol(item: TreeItem, _columna: int, cual_boton: int, _raton_boton: int) -> void:
	var n: Array = item.get_metadata(0)
	match cual_boton:
		0:
			EditorInterface.edit_script(load(n[3]))
			EditorInterface.set_main_screen_editor("Script")
		1:
			EditorInterface.popup_create_dialog(func(tipo: String) -> void:
				if not tipo.is_empty():
					crear_dentro(n, tipo), &"Node", "Sprite2D", "Crear dentro de " + n[1])
		2:
			_elegir_en_editor(_nodo_en_editor(n))


## Abre la escena de donde sale el nodo y lo devuelve ya dentro del editor.
func _nodo_en_editor(n: Array) -> Node:
	EditorInterface.open_scene_from_path(n[4])
	var r := EditorInterface.get_edited_scene_root()
	return r.get_node_or_null(n[5]) if r != null and r.scene_file_path == n[4] else null


func _elegir_en_editor(nodo: Node) -> void:
	if nodo == null:
		return
	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(nodo)
	EditorInterface.edit_node(nodo)
	EditorInterface.set_main_screen_editor("2D")


## El nodo nuevo queda en su escena, elegido y con deshacer; se guarda con Cmd+S, como cualquier cambio.
func crear_dentro(n: Array, tipo: String) -> void:
	var papa := _nodo_en_editor(n)
	if papa == null:
		return
	var nuevo: Node
	if ClassDB.class_exists(tipo):
		nuevo = ClassDB.instantiate(tipo)
	else:
		# Clase hecha con guion (class_name) o guion suelto.
		var ruta := tipo
		for c: Dictionary in ProjectSettings.get_global_class_list():
			if c["class"] == tipo:
				ruta = c["path"]
		var guion := load(ruta) as Script
		if guion == null:
			return
		nuevo = ClassDB.instantiate(guion.get_instance_base_type())
		nuevo.set_script(guion)
	nuevo.name = tipo.get_file().get_basename()
	var u := plugin.get_undo_redo()
	u.create_action("Crear %s dentro de %s" % [nuevo.name, papa.name], UndoRedo.MERGE_DISABLE, papa)
	u.add_do_method(papa, &"add_child", nuevo, true)
	u.add_do_property(nuevo, &"owner", EditorInterface.get_edited_scene_root())
	u.add_do_reference(nuevo)
	u.add_undo_method(papa, &"remove_child", nuevo)
	u.commit_action()
	_elegir_en_editor(nuevo)


func _deslizador(nombre: String, de: float, a: float) -> HSlider:
	var l := Label.new()
	l.text = nombre
	l.add_theme_font_size_override(&"font_size", int(12.0 * e))
	l.add_theme_color_override(&"font_color", TENUE)
	pie.add_child(l)
	var d := HSlider.new()
	d.focus_mode = Control.FOCUS_NONE
	d.custom_minimum_size.x = 62.0 * e
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.min_value = de
	d.max_value = a
	d.step = 0.001
	pie.add_child(d)
	return d


func _acomodar() -> void:
	var m := 6.0 * e
	fondo.size = size
	(fondo.material as ShaderMaterial).set_shader_parameter(&"u_panel", size)
	barra.position = Vector2(m, m)
	barra.size = Vector2(size.x - 2.0 * m, 32.0 * e)
	var techo := 44.0 * e
	var piso := size.y - 28.0 * e
	columna.position = Vector2(4.0 * e, techo + 2.0 * e)
	var x := (HERRAMIENTAS + NOMBRES) * e
	cabezas.position = Vector2(HERRAMIENTAS * e, techo)
	cabezas.size = Vector2(NOMBRES * e, _arriba())
	nombres.position = cabezas.position + Vector2(0.0, _arriba())
	nombres.size = Vector2(NOMBRES * e, maxf(10.0, piso - techo - _arriba()))
	pistas.position = Vector2(x, techo)
	var lado := MEZCLADOR * e + m if mezclador.visible else 0.0
	pistas.size = Vector2(maxf(10.0, size.x - x - m - lado), _arriba())
	mezclador.position = Vector2(size.x - m - MEZCLADOR * e, techo)
	mezclador.size = Vector2(MEZCLADOR * e, piso - techo)
	renglones.position = pistas.position + Vector2(0.0, _arriba())
	renglones.size = Vector2(pistas.size.x, nombres.size.y)
	pie.size = Vector2(pie.get_combined_minimum_size().x, 22.0 * e)
	pie.position = Vector2(size.x - m - pie.size.x, piso + 3.0 * e)
	vista.position = Vector2(x, piso + 3.0 * e)
	vista.size = Vector2(maxf(10.0, pie.position.x - x - 10.0 * e), 21.0 * e)
	raya.size = size
	arbol.position = cabezas.position
	arbol.size = Vector2(size.x - m - lado - arbol.position.x, piso - techo)
	_mover_vista(0.0)


# ---------- La escena abierta ----------

func es_linea(nodo: Node) -> bool:
	return nodo != null and nodo.get_script() != null and (nodo.get_script() as Script).resource_path == "res://mods/vs_silver/vista/linea.gd"


func abrir(nodo: Node) -> void:
	raiz = nodo if es_linea(nodo) else null
	animacion = null
	elegido = -1.0
	arrastra = ""
	tocando = false
	if raiz:
		animacion = (raiz.get_node(^"Tiempo") as AnimationPlayer).get_animation(&"cancion")
		largo = animacion.length
		ahora = clampf(raiz.segundo, 0.0, largo)
		desde = maxf(0.0, ahora - ancho_s * 0.1)
		cual.selected = CANCIONES.keys().find(raiz.cancion)
		eventos = raiz.eventos
		mezcla = raiz.mezcla
		mezclador.poner(mezcla)
		cantan = [SilverMezcla.turnos(raiz.notas[0]), SilverMezcla.turnos(raiz.notas[1])]
		solo = ""
		apagadas.clear()
		nodos = []
		papeles = {}
		clip = -1
		corre = 0.0
		_armar_filas()
		_leer_onda()
		chart_por_mandar = false
		chart.elegidas.clear()
		chart.al_dia()
	_todo()


## Lee la musica y la voz aparte, para no congelar el editor, y guarda el pico de cada pedacito.
func _leer_onda() -> void:
	var cancion: String = raiz.cancion
	if ondas.has(cancion):
		return
	ondas[cancion] = []
	var carpeta := "res://mods/vs_silver/songs/%s/tracks/" % cancion
	var sonidos: Array = [null, null]
	for archivo: String in ResourceLoader.list_directory(carpeta):
		sonidos[1 if archivo.begins_with("Voices") else 0] = load(carpeta + archivo)
	tareas_onda[cancion] = WorkerThreadPool.add_task(func() -> void:
		var r: Array = []
		var topes: Array = []
		for sonido: AudioStream in sonidos:
			r.push_back(_picos(sonido, topes))
		_onda_lista.call_deferred(cancion, r + topes))


func _exit_tree() -> void:
	# Que el editor no cierre con la lectura a medias.
	for tarea: int in tareas_onda.values():
		WorkerThreadPool.wait_for_task_completion(tarea)
	tareas_onda.clear()


func _onda_lista(cancion: String, r: Array) -> void:
	# Hay que recoger la tarea aunque ya acabo: si no, Godot truena al cerrarse.
	if tareas_onda.has(cancion):
		WorkerThreadPool.wait_for_task_completion(tareas_onda[cancion])
		tareas_onda.erase(cancion)
	ondas[cancion] = r
	_todo()


static func _picos(sonido: AudioStream, topes: Array) -> PackedFloat32Array:
	var r: PackedFloat32Array = []
	if sonido == null:
		topes.push_back(0.0)
		return r
	var lector := sonido.instantiate_playback()
	lector.start()
	var trozo := int(AudioServer.get_mix_rate() / POR_SEGUNDO)
	var tope := 0.01
	for i: int in int(sonido.get_length() * POR_SEGUNDO):
		var pico := 0.0
		var muestras := lector.mix_audio(1.0, trozo)
		for k: int in range(0, muestras.size(), 9):
			pico = maxf(pico, absf(muestras[k].x))
		r.push_back(pico)
		tope = maxf(tope, pico)
	for i: int in r.size():
		r[i] /= tope
	topes.push_back(tope)
	return r


func _hay() -> bool:
	return is_instance_valid(raiz) and animacion != null


func _numero_pista(nombre: String) -> int:
	return animacion.find_track(NodePath(".:" + nombre), Animation.TYPE_VALUE)


## Puntos de una pista: [[segundo, valor, transicion], ...]
func llaves(nombre: String) -> Array:
	var r: Array = []
	if _hay():
		var i := _numero_pista(nombre)
		if i >= 0:
			for k: int in animacion.track_get_key_count(i):
				r.push_back([animacion.track_get_key_time(i, k), float(animacion.track_get_key_value(i, k)), animacion.track_get_key_transition(i, k)])
	return r


func valor_en(nombre: String, segundo: float) -> float:
	var i := _numero_pista(nombre)
	if i < 0 or animacion.track_get_key_count(i) == 0:
		return SilverLinea.PISTAS[nombre]
	return float(animacion.value_track_interpolate(i, segundo))


## La usa tambien el deshacer del editor.
func poner_llaves(a: Animation, nombre: String, lista: Array) -> void:
	var i := a.find_track(NodePath(".:" + nombre), Animation.TYPE_VALUE)
	if i < 0:
		i = a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(i, NodePath(".:" + nombre))
	for k: int in range(a.track_get_key_count(i) - 1, -1, -1):
		a.track_remove_key(i, k)
	for l: Array in lista:
		a.track_insert_key(i, l[0], l[1], l[2])
	if a == animacion:
		_mandar_linea()
		_todo()


func _guardar_cambio(que: String, antes: Array, luego: Array, junta: bool = false) -> void:
	var u := plugin.get_undo_redo()
	u.create_action(que, UndoRedo.MERGE_ENDS if junta else UndoRedo.MERGE_DISABLE, raiz)
	u.add_do_method(self, &"poner_llaves", animacion, pista, luego)
	u.add_undo_method(self, &"poner_llaves", animacion, pista, antes)
	u.commit_action()


# ---------- El juego del centro ----------

func _decir(que: String, datos: Array) -> void:
	if vivo and sesion and sesion.is_active():
		sesion.send_message("silver:" + que, datos)


## Abre la cancion de verdad en la pestana «Juego» del editor, detenida en la raya.
func encender() -> void:
	if _hay() and not EditorInterface.is_playing_scene():
		boton_vivo.text = "Cargando..."
		EditorInterface.play_current_scene()


## Lo que contesta el juego (lo pasa plugin.gd).
func llega(que: String, datos: Array, de: EditorDebuggerSession) -> void:
	# Avisos atrasados de una cancion que ya se cerro.
	if not _hay():
		return
	match que:
		"listo":
			sesion = de
			vivo = true
			boton_vivo.text = "Apagar"
			_dorado(true)
			_decir("sonido", [con_sonido.button_pressed])
			_mandar_oido()
			_mandar_linea()
			_mandar_eventos()
			_mandar_mezcla()
			if raiz.cambiado.has("chart") or raiz.dificultad != "hard":
				_mandar_chart()
			_mandar_ir()
			_decir("arbol", [])
			if tocar_al_estar:
				tocar_al_estar = false
				tocar()
		"ahora":
			if tocando:
				ahora = datos[0]
				if ahora > desde + ancho_s * 0.93 or ahora < desde:
					desde = maxf(0.0, ahora - ancho_s * 0.07)
					pistas.queue_redraw()
					renglones.queue_redraw()
					chart.ver()
				_mostrar_valor()
				_medir(datos)
				raya.queue_redraw()
				nombres.queue_redraw()
				vista.queue_redraw()
		"fin":
			_pausado()
		"arbol":
			nodos = datos[0]
			papeles = datos[1]
			if ver_nodos.button_pressed:
				_llenar_arbol(nodos)


func se_apago() -> void:
	vivo = false
	sesion = null
	tocar_al_estar = false
	boton_vivo.text = "Encender"
	_dorado(false)
	_pausado()


## El boton de encender se queda dorado mientras el juego corre.
func _dorado(si: bool) -> void:
	for caja: String in ["normal", "hover"]:
		if si:
			boton_vivo.add_theme_stylebox_override(caja, _oro())
		else:
			boton_vivo.remove_theme_stylebox_override(caja)
	for tono: String in ["font_color", "font_hover_color"]:
		if si:
			boton_vivo.add_theme_color_override(tono, Color("2a2204"))
		else:
			boton_vivo.remove_theme_color_override(tono)


func _pausado() -> void:
	tocando = false
	mezclador.apagar()
	boton_play.set_meta(&"icono", "tocar")
	boton_play.queue_redraw()
	if chart_por_mandar and _hay():
		_mandar_chart()
	_todo()


func _mandar_linea() -> void:
	var todas: Dictionary = {}
	for nombre: String in PISTAS:
		todas[nombre] = [] if apagadas.has(nombre) else llaves(nombre)
	_decir("linea", [todas])
	_mandar_ir()


func _mandar_eventos() -> void:
	_decir("eventos", [eventos.filter(func(ev: Dictionary) -> bool: return not apagadas.has(String(ev["v"].get("n", ""))))])


## Los medidores: cada pista por su onda y su nivel; el general, por lo que de verdad suena.
func _medir(datos: Array) -> void:
	if not mezclador.visible:
		return
	var onda: Array = ondas.get(raiz.cancion, [])
	var r: Array = [0.0, 0.0, 0.0, 0.0]
	if onda.size() == 4:
		for i: int in 3:
			var clave: String = AUDIO[i][0]
			var cual_onda: int = mini(i, 1)
			var k := int(ahora * POR_SEGUNDO)
			if k < onda[cual_onda].size() and not callada(clave) and (i == 0 or SilverMezcla.canta(cantan[i - 1], ahora)):
				r[i] = _a_medidor(linear_to_db(maxf(0.0001, onda[cual_onda][k] * onda[cual_onda + 2])) + float(mezcla[clave]) + valor_en("vol_" + clave, ahora))
	r[3] = _a_medidor(maxf(datos[1], datos[2]))
	mezclador.marcar(r)


## Los golpes y el metronomo los toca el juego del centro, pegados a su musica: desde aqui llegarian tarde y disparejos.
func _mandar_oido() -> void:
	if not _hay():
		return
	var pulsos: PackedFloat64Array = raiz.pulsos(0.0, largo) if metronomo.button_pressed else PackedFloat64Array()
	var fuertes: Array = []
	for t: float in pulsos:
		fuertes.push_back(raiz.es_compas(t))
	_decir("oido", [golpes.button_pressed, pulsos, fuertes])


func _a_medidor(db: float) -> float:
	return clampf((db + 42.0) / 42.0, 0.0, 1.0)


# ---------- Chart ----------

func ver_chart(si: bool) -> void:
	boton_chart.set_pressed_no_signal(si)
	if si == chart.abierto:
		return
	chart.abierto = si
	if si:
		plugin.add_dock(acople)
		acople.make_visible()
		chart.grab_focus()
	else:
		plugin.remove_dock(acople)
	chart.al_dia()


## La usa tambien el deshacer del editor.
func poner_chart(de: Node, dif: String, lista: Array) -> void:
	if not is_instance_valid(de):
		return
	de.chart[dif] = lista
	de.cambiado["chart"] = true
	de.poner_dificultad(dif)
	if de == raiz:
		chart_cambio()


func poner_velocidad(de: Node, dif: String, v: float) -> void:
	if not is_instance_valid(de):
		return
	de.velocidades[dif] = v
	de.cambiado["chart"] = true
	if de == raiz:
		chart_cambio()


func chart_cambio() -> void:
	cantan = [SilverMezcla.turnos(raiz.notas[0]), SilverMezcla.turnos(raiz.notas[1])]
	chart.al_dia()
	# Mientras toca no se interrumpe la cancion: se manda al pausar.
	if tocando:
		chart_por_mandar = true
	else:
		_mandar_chart()
	_todo()


func _mandar_chart() -> void:
	chart_por_mandar = false
	_decir("notas", [raiz.chart[raiz.dificultad], raiz.velocidades.get(raiz.dificultad, 1.0)])


# ---------- Mezcla ----------

func callada(clave: String) -> bool:
	return clave != "general" and (clave in mezcla.get("mudos", []) or (solo != "" and solo != clave))


func _mandar_mezcla() -> void:
	var d := mezcla.duplicate(true)
	if solo != "":
		d["mudos"] = ["musica", "silver", "bf"].filter(func(c: String) -> bool: return callada(c))
	_decir("mezcla", [d])


## La usa tambien el deshacer del editor.
func poner_mezcla(de: Node, nueva: Dictionary) -> void:
	if is_instance_valid(de):
		de.mezcla = nueva
		de.cambiado["mezcla"] = true
	if de == raiz:
		mezcla = nueva
		mezclador.poner(mezcla)
		_mandar_mezcla()
		_todo()


func _guardar_mezcla(que: String, luego: Dictionary, junta: bool) -> void:
	var u := plugin.get_undo_redo()
	u.create_action(que, UndoRedo.MERGE_ENDS if junta else UndoRedo.MERGE_DISABLE, raiz)
	u.add_do_method(self, &"poner_mezcla", raiz, luego)
	u.add_undo_method(self, &"poner_mezcla", raiz, mezcla.duplicate(true))
	u.commit_action()


func cambiar_mezcla(clave: String, db: float) -> void:
	if not _hay() or is_equal_approx(float(mezcla[clave]), db):
		return
	var luego := mezcla.duplicate(true)
	luego[clave] = db
	_guardar_mezcla("Volumen de " + clave, luego, true)


func silenciar(clave: String) -> void:
	var luego := mezcla.duplicate(true)
	if clave in luego["mudos"]:
		luego["mudos"].erase(clave)
	else:
		luego["mudos"].push_back(clave)
	_guardar_mezcla("Silenciar " + clave, luego, false)


## Solo se oye esa pista mientras se edita; no se guarda.
func poner_solo(clave: String) -> void:
	solo = "" if solo == clave else clave
	_mandar_mezcla()
	mezclador.queue_redraw()
	_todo()


func boton_ms(en: CanvasItem, donde: Rect2, dice: String, si: bool) -> void:
	en.draw_style_box(_chapa(Color("505258"), Color("33353a"), Color("101114"), 3.0) if not si else (_oro() if dice == "S" else _chapa(Color("d9655d"), Color("a83a33"), Color("4a120e"), 3.0)), donde)
	_texto(en, donde.position.x, donde.get_center().y, dice, 11.0, TINTA if not si or dice == "M" else Color("2a2204"), donde.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _mandar_ir() -> void:
	if not tocando:
		_decir("ir", [ahora])


func ir_a(segundo: float) -> void:
	if not _hay():
		return
	ahora = clampf(segundo, 0.0, largo)
	raiz.segundo = ahora
	_decir("tocar" if tocando else "ir", [ahora])
	if ahora < desde or ahora > desde + ancho_s:
		desde = maxf(0.0, ahora - ancho_s * 0.1)
	if absf(elegido - ahora) > 0.002:
		elegido = -1.0
	_todo()


func tocar() -> void:
	if not _hay():
		return
	if not vivo:
		tocar_al_estar = true
		encender()
	elif tocando:
		_pausado()
		_decir("pausa", [ahora])
	else:
		if ahora >= largo - 0.7:
			ahora = 0.0
		tocando = true
		boton_play.set_meta(&"icono", "pausa")
		boton_play.queue_redraw()
		_decir("tocar", [ahora])


# ---------- Efectos de la cancion, como clips ----------

func _armar_filas() -> void:
	filas = [["titulo", "EFECTOS Y SHADERS"]]
	var usados: Dictionary = {}
	for ev: Dictionary in eventos:
		usados[String(ev["v"].get("n", ""))] = true
	for clave: String in EFECTOS:
		if usados.has(clave):
			filas.push_back(["efecto", clave])
	if not raiz.acercamientos.is_empty():
		filas.push_back(["efecto", "zoom"])
	filas.push_back(["titulo", "ANIMAR A MANO"])
	for nombre: String in PISTAS:
		filas.push_back(["pista", nombre])


func _dato(clave: String) -> Array:
	return EFECTOS.get(clave, ["Zoom de cámara", 2, null, 1.0])


func _nada(clave: String, v: Variant) -> bool:
	var reposo: Variant = _dato(clave)[2]
	if reposo == null:
		return false
	if reposo is String or v is String or v == null:
		return str(v if v != null else "") == str(reposo)
	return absf(float(v) - float(reposo)) < (0.031 if clave == "acerca" else 0.001)


## Los clips de un efecto: [inicio, fin, numero del evento, numero del que lo cierra o -1, texto].
func clips(clave: String) -> Array:
	var r: Array = []
	if clave == "zoom":
		for z: Vector3 in raiz.acercamientos:
			r.push_back([z.x, z.x + maxf(z.z, 0.15), -1, -1, String.num(z.y, 2)])
		return r
	var suyos: Array[int] = []
	for i: int in eventos.size():
		if String(eventos[i]["v"].get("n", "")) == clave:
			suyos.push_back(i)
	for k: int in suyos.size():
		var v: Dictionary = eventos[suyos[k]]["v"]
		var a: float = maxf(0.0, float(eventos[suyos[k]]["t"]) / 1000.0)
		var tarda: float = float(v["s"]) if v.get("s") != null else 0.0
		var sigue: int = suyos[k + 1] if k + 1 < suyos.size() else -1
		var valor_v: Variant = v.get("a")
		var texto: String = "" if valor_v == null or valor_v is Array else (String.num(valor_v, 2) if valor_v is float or valor_v is int else str(valor_v))
		if clave.begins_with("imagen"):
			texto = texto.get_file().get_basename()
		if _dato(clave)[2] == null:
			# Un cero en «onda» y «ebrio» solo las apagaba antes: ya no hace nada.
			if clave in ["onda", "ebrio"]:
				if float(valor_v) == 0.0:
					continue
				tarda += 5.0
			r.push_back([a, a + (tarda if tarda > 0.05 else float(_dato(clave)[3])), suyos[k], -1, texto])
		elif not _nada(clave, valor_v):
			var fin := largo
			var cierra := -1
			if sigue >= 0:
				var w: Dictionary = eventos[sigue]["v"]
				fin = float(eventos[sigue]["t"]) / 1000.0
				if _nada(clave, w.get("a")):
					cierra = sigue
					fin += float(w["s"]) if w.get("s") != null else 0.0
			r.push_back([a, fin, suyos[k], cierra, texto])
	return r


## La usa tambien el deshacer del editor.
func poner_eventos(de: Node, lista: Array) -> void:
	if de != raiz:
		if is_instance_valid(de):
			de.eventos = lista
			de.cambiado["eventos"] = true
		return
	var cual_era: Variant = eventos[clip] if clip >= 0 and clip < eventos.size() else null
	eventos = lista.duplicate(true)
	raiz.eventos = eventos
	raiz.cambiado["eventos"] = true
	# Si se deshace algo a medio arrastre, el arrastre se suelta.
	if arrastra in ["clip", "ini", "fin"]:
		arrastra = ""
	clip = eventos.find(cual_era) if cual_era != null else -1
	_armar_filas()
	_mandar_eventos()
	_mandar_ir()
	_todo()


func _guardar_eventos(que: String, antes: Array, luego: Array, elige: Variant = null, junta: bool = false) -> void:
	luego.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["t"] < b["t"])
	var u := plugin.get_undo_redo()
	u.create_action(que, UndoRedo.MERGE_ENDS if junta else UndoRedo.MERGE_DISABLE, raiz)
	u.add_do_method(self, &"poner_eventos", raiz, luego)
	u.add_undo_method(self, &"poner_eventos", raiz, antes)
	u.commit_action()
	clip = eventos.find(elige) if elige != null else -1
	_todo()


func agregar_efecto(clave: String, segundo: float, valores: Dictionary = {}) -> void:
	if not _hay() or not EFECTOS.has(clave):
		return
	var v := valores.duplicate(true)
	if v.is_empty():
		var ejemplos: Dictionary = load("res://mods/vs_silver/herramientas/estudio_eventos.gd").get_script_constant_map()["CANALES"]
		v = (ejemplos[clave][1] as Dictionary).duplicate(true)
	v["n"] = clave
	if clave == "latido":
		v["a"] = "on"
	var t := _pegar(segundo)
	var nuevo := {"t": t * 1000.0, "v": v}
	var luego := eventos.duplicate(true)
	luego.push_back(nuevo)
	# Los que se quedan puestos llevan su final, dos compases despues, si no viene otro antes.
	var reposo: Variant = EFECTOS[clave][2]
	if reposo != null:
		var fin: float = minf(largo, _pegar(t + 8.0 * raiz.pulso))
		var libre := true
		for ev: Dictionary in eventos:
			libre = libre and not (ev["v"].get("n") == clave and ev["t"] > t * 1000.0 and ev["t"] <= fin * 1000.0)
		if libre:
			var w := {"n": clave, "a": reposo}
			if v.has("s"):
				w["s"] = v["s"]
				w["f"] = v.get("f", "sineInOut")
			luego.push_back({"t": fin * 1000.0, "v": w})
	_guardar_eventos("Agregar " + EFECTOS[clave][0], eventos.duplicate(true), luego, nuevo)
	for i: int in filas.size():
		if filas[i][1] == clave:
			corre = clampf(corre, _tope(i) + _alto(i) - renglones.size.y, _tope(i))
	_mover_vista(0.0)


## El clip elegido, o vacio.
func _clip_elegido() -> Array:
	if clip >= 0 and clip < eventos.size():
		for c: Array in clips(String(eventos[clip]["v"].get("n", ""))):
			if c[2] == clip:
				return c
	return []


## Cambia algo del clip elegido: su nombre o color, o (en_v) un valor del efecto. null lo quita.
func cambiar_clip(que: String, valor_nuevo: Variant, en_v: bool = false) -> void:
	if clip < 0 or clip >= eventos.size():
		return
	var luego := eventos.duplicate(true)
	var este: Dictionary = luego[clip]
	var donde: Dictionary = este["v"] if en_v else este
	if valor_nuevo == null:
		donde.erase(que)
	else:
		donde[que] = valor_nuevo
	_guardar_eventos("Cambiar %s del clip" % que, eventos.duplicate(true), luego, este.duplicate(true), true)


## Parte el clip elegido en dos.
func cortar(segundo: float) -> void:
	var c := _clip_elegido()
	if c.is_empty():
		return
	var t := _pegar(segundo)
	var v: Dictionary = eventos[clip]["v"]
	var de_golpe: bool = _dato(String(v["n"]))[2] == null
	if t <= c[0] + 0.02 or t >= c[1] - 0.02 or (de_golpe and (v.get("s") == null or v["n"] in ["onda", "ebrio"])):
		push_warning("VS Silver: pon la raya dentro del clip para cortarlo (los de un solo golpe no se cortan).")
		return
	var luego := eventos.duplicate(true)
	var mitad: Dictionary = eventos[clip].duplicate(true)
	mitad["t"] = t * 1000.0
	if de_golpe:
		luego[clip]["v"]["s"] = snappedf(t - c[0], 0.001)
		mitad["v"]["s"] = snappedf(c[1] - t, 0.001)
	elif v.get("s") != null:
		mitad["v"]["s"] = 0.0
	luego.push_back(mitad)
	_guardar_eventos("Cortar clip", eventos.duplicate(true), luego, mitad)


func copiar() -> void:
	var c := _clip_elegido()
	if not c.is_empty():
		copiado = [eventos[c[2]].duplicate(true), eventos[c[3]].duplicate(true) if c[3] >= 0 else null, c[1] - c[0]]


func pegar(segundo: float) -> void:
	if copiado.is_empty() or not _hay():
		return
	var luego := eventos.duplicate(true)
	var corrido: float = _pegar(segundo) * 1000.0 - float(copiado[0]["t"])
	var nuevo: Dictionary = copiado[0].duplicate(true)
	nuevo["t"] = float(nuevo["t"]) + corrido
	luego.push_back(nuevo)
	if copiado[1] != null:
		var cierre: Dictionary = copiado[1].duplicate(true)
		cierre["t"] = minf(float(cierre["t"]) + corrido, largo * 1000.0)
		luego.push_back(cierre)
	_guardar_eventos("Pegar clip", eventos.duplicate(true), luego, nuevo)


func duplicar() -> void:
	var c := _clip_elegido()
	if c.is_empty():
		return
	var antes := copiado
	copiar()
	pegar(c[1] + 0.02)
	copiado = antes


# ---------- Marcas de la regla (viven en la animacion de la escena) ----------

## Las de los turnos («1 Silver») ya se ven en las pistas de voz.
func marcas() -> Array:
	var r: Array = []
	if _hay():
		for nombre: String in animacion.get_marker_names():
			if not nombre.get_slice(" ", 0).is_valid_int():
				r.push_back(nombre)
	return r


func _marca_en(x: float) -> String:
	for nombre: String in marcas():
		if x >= _x(animacion.get_marker_time(nombre)) - 5.0 * e and x <= _x(animacion.get_marker_time(nombre)) + 14.0 * e:
			return nombre
	return ""


## La usa tambien el deshacer: quita una y pone otra ("" es ninguna).
func poner_marcas(a: Animation, quita: String, pone: String, segundo: float, color: Color) -> void:
	if quita != "" and a.has_marker(quita):
		a.remove_marker(quita)
	if pone != "":
		a.add_marker(pone, segundo)
		a.set_marker_color(pone, color)
	if a == animacion:
		_todo()


func _guardar_marca(que: String, vieja: String, nueva: String, segundo: float, color: Color, junta: bool = false) -> void:
	var antes_s := animacion.get_marker_time(vieja) if vieja != "" else 0.0
	var antes_c := animacion.get_marker_color(vieja) if vieja != "" else Color.WHITE
	var u := plugin.get_undo_redo()
	u.create_action(que, UndoRedo.MERGE_DISABLE, raiz)
	u.add_do_method(self, &"poner_marcas", animacion, vieja, nueva, segundo, color)
	u.add_undo_method(self, &"poner_marcas", animacion, nueva, vieja, antes_s, antes_c)
	u.commit_action()


func poner_marca(segundo: float) -> void:
	if not _hay():
		return
	var t := _pegar(segundo)
	# Godot solo guarda una marca por instante: si ya hay una ahi se abre esa, y las de los turnos se respetan.
	for nombre: String in animacion.get_marker_names():
		if absf(animacion.get_marker_time(nombre) - t) < 0.002:
			if nombre in marcas():
				menus.abrir_marca(nombre)
				return
			t += 0.004
	var n := 1
	while animacion.has_marker("Marca %d" % n):
		n += 1
	_guardar_marca("Poner marca", "", "Marca %d" % n, t, ORO)
	menus.abrir_marca("Marca %d" % n)


func cambiar_marca(nombre: String, nuevo: String, color: Color) -> bool:
	if nuevo.strip_edges() == "" or nuevo.get_slice(" ", 0).is_valid_int() or (nuevo != nombre and animacion.has_marker(nuevo)):
		return false
	_guardar_marca("Cambiar marca", nombre, nuevo, animacion.get_marker_time(nombre), color)
	return true


# ---------- Clic derecho ----------

## Que nodos del juego son de cada pista.
func _papeles_de(clase: String, clave: String) -> Array:
	match clase:
		"audio": return {"musica": ["musica"], "silver": ["silver"], "bf": ["bf"]}[clave]
		"notas": return ["flechas_silver", "silver"] if clave == "0" else ["flechas_bf", "bf"]
		"pista":
			if clave.begins_with("camara"): return ["camara"]
			if clave.begins_with("flechas"): return ["flechas_silver", "flechas_bf"]
			if clave.begins_with("vol_"): return ["musica"]
			return ["interfaz"] if clave == "interfaz" else ["filtro"]
	if clave.begins_with("imagen"):
		return ["imagenes", "escenario"]
	if clave in ["telonHud", "latido", "letra"]:
		return ["interfaz"]
	if clave == "gravedad":
		return ["bf", "escenario"]
	return [["filtro"], ["escenario"], ["camara", "filtro"], ["flechas_silver", "flechas_bf"], ["interfaz"]][_dato(clave)[1]]


## Menu de una pista (su nombre o un lugar vacio de ella).
func menu_pista(clase: String, clave: String, segundo: float, donde: Vector2) -> void:
	var r: Array = []
	if clase == "audio":
		r = [{"t": "Quitar silencio" if clave in mezcla["mudos"] else "Silenciar", "h": silenciar.bind(clave)},
			{"t": "Oír todas" if solo == clave else "Oír solo esta", "h": poner_solo.bind(clave)},
			{"t": "Animar su volumen", "h": ver_pista.bind("vol_" + clave)}]
	elif clase == "notas":
		r = [{"t": "Abrir el editor de chart", "h": ver_chart.bind(true)}, "-"]
	elif clase == "pista":
		pista = clave
		clip = -1
		r = [{"t": "Poner punto aquí", "h": func() -> void: _crear(_pegar(segundo), valor_en(clave, _pegar(segundo)))},
			{"t": "Borrar todos sus puntos", "no": llaves(clave).is_empty(), "h": func() -> void: _guardar_cambio("Borrar puntos de " + PISTAS[clave][0], llaves(clave), [])}]
	elif clase == "efecto" and EFECTOS.has(clave) and not clave.begins_with("imagen"):
		r = [{"t": "Crear «%s» aquí" % EFECTOS[clave][0], "h": menus.crear.bind(clave, segundo)}]
	r += [{"t": "Crear clip aquí", "sub": menus.tipos(segundo)}, {"t": "Pegar clip aquí", "no": copiado.is_empty(), "h": pegar.bind(segundo)}]
	if clase != "":
		r += ["-", {"t": "Nodos internos", "sub": menus.nodos(_papeles_de(clase, clave))}]
	if clase in ["efecto", "pista"] and clave != "zoom":
		r += ["-", {"t": "Volver a ver esta pista" if apagadas.has(clave) else "Esconder esta pista mientras edito", "h": apagar.bind(clave)}]
	menus.abrir(r, donde)
	_todo()


func menu_clip(segundo: float, donde: Vector2) -> void:
	var clave := String(eventos[clip]["v"].get("n", ""))
	menus.abrir([
		{"t": "Nombre, color y ajustes...", "h": menus.abrir_ficha},
		"-",
		{"t": "Cortar aquí", "h": cortar.bind(segundo)}, {"t": "Duplicar", "h": duplicar}, {"t": "Copiar", "h": copiar},
		{"t": "Borrar", "h": borrar},
		"-",
		{"t": "Crear otro clip aquí", "sub": menus.tipos(segundo)},
		{"t": "Nodos internos", "sub": menus.nodos(_papeles_de("efecto", clave))},
	], donde)


func apagar(clave: String) -> void:
	if apagadas.has(clave):
		apagadas.erase(clave)
	else:
		apagadas[clave] = true
	_mandar_eventos()
	_mandar_linea()
	_todo()


func ver_pista(nombre: String) -> void:
	_elegir_pista(nombre)
	var i := filas.find(["pista", nombre])
	corre = clampf(corre, _tope(i) + _alto(i) - renglones.size.y, _tope(i))
	_mover_vista(0.0)


## Boton del ojo, al final del nombre de cada pista.
func _ojo(i: int) -> Rect2:
	return Rect2(nombres.size.x - 24.0 * e, _tope(i) - corre + minf(_alto(i), 34.0 * e) * 0.5 - 8.0 * e, 16.0 * e, 16.0 * e)


func _caja_ms(i: int, cual_boton: int) -> Rect2:
	return Rect2(cabezas.size.x - (50.0 - 22.0 * cual_boton) * e, (REGLA + ONDA * (i + 0.5) - 8.0) * e, 19.0 * e, 16.0 * e)


func borrar() -> void:
	var c := _clip_elegido()
	if c.is_empty():
		borrar_punto()
		return
	var luego := eventos.duplicate(true)
	for i: int in [maxi(c[2], c[3]), mini(c[2], c[3])]:
		if i >= 0:
			luego.remove_at(i)
	_guardar_eventos("Borrar " + _dato(String(eventos[clip]["v"]["n"]))[0], eventos.duplicate(true), luego)


## Mueve un clip con todo y su final, o solo su final si se jala de la orilla derecha.
func _arrastrar_clip(s: float) -> void:
	var viejo: Dictionary = eventos_antes[agarrado[2]]
	var luego := eventos_antes.duplicate(true)
	if arrastra == "clip":
		var t := _pegar(maxf(0.0, float(viejo["t"]) / 1000.0 + s - agarre_s)) * 1000.0
		luego[agarrado[2]]["t"] = t
		if agarrado[3] >= 0:
			luego[agarrado[3]]["t"] = float(eventos_antes[agarrado[3]]["t"]) + t - float(viejo["t"])
	elif arrastra == "ini":
		var t := minf(_pegar(s), agarrado[1] - 0.05)
		if _dato(String(viejo["v"]["n"]))[2] == null:
			luego[agarrado[2]]["v"]["s"] = snappedf(agarrado[1] - t, 0.01)
		luego[agarrado[2]]["t"] = t * 1000.0
	elif agarrado[3] >= 0:
		luego[agarrado[3]]["t"] = maxf(float(viejo["t"]) + 50.0, _pegar(s) * 1000.0)
	elif _dato(String(viejo["v"]["n"]))[2] == null and viejo["v"].get("s") != null and not viejo["v"]["n"] in ["onda", "ebrio"]:
		luego[agarrado[2]]["v"]["s"] = snappedf(maxf(0.05, s - float(viejo["t"]) / 1000.0), 0.01)
	var este: Dictionary = luego[agarrado[2]]
	eventos = luego
	eventos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["t"] < b["t"])
	clip = eventos.find(este)
	_todo()


## Al guardar la escena: los efectos editados van a songs/<cancion>/eventos.json, que usa el juego.
func guardar() -> void:
	if not _hay():
		return
	if raiz.cambiado.erase("chart"):
		raiz.escribir_notas()
	if raiz.cambiado.erase("mezcla"):
		if mezcla != SilverMezcla.NEUTRA or FileAccess.file_exists(SilverMezcla.ruta(raiz.cancion)):
			SilverEstudio.escribir(SilverMezcla.ruta(raiz.cancion), mezcla)
			print("VS Silver: mezcla de %s guardada" % raiz.cancion)
	if not raiz.cambiado.erase("eventos"):
		return
	var datos := {"cancion": raiz.cancion, "eventos": eventos}
	SilverEstudio.escribir(raiz.ruta_eventos(), datos)
	# Si el Estudio del juego habia guardado los suyos, mandan esos: se ponen al dia.
	if FileAccess.file_exists(SilverEstudio.ruta_eventos(raiz.cancion)):
		SilverEstudio.escribir(SilverEstudio.ruta_eventos(raiz.cancion), datos)
	print("VS Silver: efectos de %s guardados (%d)" % [raiz.cancion, eventos.size()])


# ---------- Cambiar puntos ----------

func _pulso() -> float:
	return raiz.pulso


func _pegar(segundo: float) -> float:
	var s := clampf(segundo, 0.0, largo)
	return clampf(raiz.al_ritmo(s), 0.0, largo) if al_ritmo.button_pressed else s


func _indice(lista: Array, segundo: float) -> int:
	for i: int in lista.size():
		if absf(lista[i][0] - segundo) < 0.004:
			return i
	return -1


func poner_punto() -> void:
	if _hay():
		_crear(_pegar(ahora), valor_en(pista, _pegar(ahora)))


func _crear(segundo: float, v: float) -> void:
	var antes := llaves(pista)
	elegido = segundo
	if _indice(antes, segundo) < 0:
		var luego := antes.duplicate(true)
		luego.push_back([segundo, v, -2.0])
		_guardar_cambio("Poner punto en " + PISTAS[pista][0], antes, luego)
	ir_a(segundo)
	elegido = segundo
	_todo()


func borrar_punto() -> void:
	var antes := llaves(pista)
	var i := _indice(antes, elegido)
	if i < 0:
		return
	var luego := antes.duplicate(true)
	luego.remove_at(i)
	elegido = -1.0
	_guardar_cambio("Borrar punto de " + PISTAS[pista][0], antes, luego)


func cambiar_valor(v: float) -> void:
	if not _hay():
		return
	if clip >= 0:
		var luegos := eventos.duplicate(true)
		luegos[clip]["v"]["a"] = v
		_guardar_eventos("Cambiar " + _dato(String(eventos[clip]["v"]["n"]))[0], eventos.duplicate(true), luegos, luegos[clip].duplicate(true), true)
		return
	var antes := llaves(pista)
	var i := _indice(antes, elegido if elegido >= 0.0 else ahora)
	if i < 0:
		_crear(_pegar(ahora), v)
		antes = llaves(pista)
		i = _indice(antes, elegido)
	var luego := antes.duplicate(true)
	luego[i][1] = v
	elegido = luego[i][0]
	_guardar_cambio("Cambiar " + PISTAS[pista][0], antes, luego, true)


func _cambiar_curva(cual_curva: int) -> void:
	var antes := llaves(pista)
	var i := _indice(antes, elegido)
	if i < 0:
		return
	var luego := antes.duplicate(true)
	luego[i][2] = CURVAS[cual_curva][1]
	_guardar_cambio("Cambiar curva", antes, luego)


func _elegir_pista(nombre: String) -> void:
	pista = nombre
	elegido = -1.0
	clip = -1
	_todo()


# ---------- Dibujo ----------

func _todo() -> void:
	if pistas == null or raya == null or valor == null:
		return
	_mostrar_valor()
	pistas.queue_redraw()
	renglones.queue_redraw()
	raya.queue_redraw()
	for hoja: Control in [cabezas, nombres, vista]:
		hoja.queue_redraw()
	chart.ver()


func _mostrar_valor() -> void:
	reloj.text = "%d:%05.2f" % [int(ahora / 60.0), fmod(ahora, 60.0)]
	valor.editable = _hay()
	if not _hay():
		numero.text = ""
		que_es.text = ""
		bpm.text = ""
		return
	var paso: float = raiz.tempos[0][1]
	for c: Array in raiz.tempos:
		if c[0] <= ahora + 0.001:
			paso = c[1]
	bpm.text = "%d bpm" % roundi(60.0 / paso)
	acercar.set_value_no_signal(log(ancho_s / largo) / log(2.0 / largo))
	que_es.text = _dato(String(eventos[clip]["v"].get("n", "")))[0] if clip >= 0 else PISTAS[pista][0]
	if clip >= 0:
		var suyo: Variant = eventos[clip]["v"].get("a")
		var es_numero: bool = suyo is float or suyo is int
		curva.disabled = true
		valor.editable = es_numero
		numero.text = String.num(suyo, 2) if es_numero else ""
		if es_numero:
			var tope := maxf(1.0, absf(suyo) * 2.0) if arrastra.is_empty() and not valor.has_meta(&"clip") else valor.max_value
			if valor.get_meta(&"clip", -1) != clip:
				valor.set_meta(&"clip", clip)
				tope = maxf(1.0, absf(suyo) * 2.0)
			valor.set_block_signals(true)
			valor.min_value = -tope if suyo < 0.0 or String(eventos[clip]["v"]["n"]) in ["angulo", "inclina", "vaiven", "luz", "foco"] else 0.0
			valor.max_value = tope
			valor.step = 1.0 if tope > 50.0 or String(eventos[clip]["v"]["n"]) in ["luz", "foco"] else 0.01
			valor.value = suyo
			valor.set_block_signals(false)
			valor.queue_redraw()
		return
	valor.remove_meta(&"clip")
	var dato: Array = PISTAS[pista]
	var v := valor_en(pista, elegido if elegido >= 0.0 else ahora)
	valor.set_block_signals(true)
	valor.min_value = dato[1]
	valor.max_value = dato[2]
	valor.step = 1.0 if dato[2] > 50.0 else 0.01
	valor.value = v
	valor.set_block_signals(false)
	valor.queue_redraw()
	numero.text = String.num(v, 0 if dato[2] > 50.0 else 2)
	var i := _indice(llaves(pista), elegido)
	curva.disabled = i < 0
	if i >= 0:
		var t: float = llaves(pista)[i][2]
		for c: int in CURVAS.size():
			if is_equal_approx(CURVAS[c][1], t):
				curva.selected = c


func _x(segundo: float) -> float:
	return (segundo - desde) / ancho_s * pistas.size.x


func _segundo(x: float) -> float:
	return desde + x / pistas.size.x * ancho_s


func _arriba() -> float:
	return (REGLA + ONDA * 3.0 + CARRIL * 2.0) * e


## Alto de cada renglon; la pista elegida es mas alta, para ver bien su curva.
func _alto(renglon: int) -> float:
	if filas[renglon][0] == "pista":
		return (84.0 * maxf(1.0, alto_fila) if filas[renglon][1] == pista and clip < 0 else 26.0 * alto_fila) * e
	return (18.0 if filas[renglon][0] == "titulo" else 23.0 * alto_fila) * e


func _tope(renglon: int) -> float:
	var y := 0.0
	for i: int in renglon:
		y += _alto(i)
	return y


func _y(nombre: String, v: float, y: float, alto: float) -> float:
	var dato: Array = PISTAS[nombre]
	return y + alto - 6.0 * e - (alto - 12.0 * e) * clampf(inverse_lerp(dato[1], dato[2], v), 0.0, 1.0)


## Texto centrado a lo alto en «y», recortado a su ancho.
func _texto(en: CanvasItem, x: float, y: float, dice: String, tam: float, tono: Color, ancho: float = -1.0, alinea: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var t := int(tam * e)
	if ancho < 0.0 or ancho > 8.0 * e:
		en.draw_string(letra, Vector2(x, y + (letra.get_ascent(t) - letra.get_descent(t)) * 0.5), dice, alinea, ancho, t, tono)


## Un clip: placa de color con brillo de vidrio en diagonal; el elegido lleva orilla dorada.
func _clip(en: Control, donde: Rect2, tono: Color, elegida: bool = false) -> void:
	if donde.size.x < 15.0 * e:
		en.draw_rect(donde, ORO if elegida else tono)
		en.draw_rect(Rect2(donde.position, Vector2(donde.size.x, 1.0 * e)), Color(1.0, 1.0, 1.0, 0.45))
		return
	if elegida:
		en.draw_style_box(_chapa(Color(ORO, 0.30), Color(ORO, 0.30), Color(0, 0, 0, 0), 7.0), donde.grow(2.5 * e))
	en.draw_style_box(_chapa(tono.lerp(Color.WHITE, 0.10), tono.darkened(0.42), ORO if elegida else tono.lerp(Color.WHITE, 0.22), 5.0), donde)
	var alto := donde.size.y - 3.0 * e
	var x := donde.position.x + 26.0 * e
	while x + alto + 16.0 * e < donde.end.x:
		var y := donde.position.y + 1.5 * e
		en.draw_colored_polygon(PackedVector2Array([Vector2(x + alto * 0.6, y), Vector2(x + alto * 0.6 + 12.0 * e, y), Vector2(x + 12.0 * e, y + alto), Vector2(x, y + alto)]), Color(1.0, 1.0, 1.0, 0.055))
		x += 210.0 * e


## Rejilla del ritmo: un compas claro y uno oscuro.
func _rejilla(en: Control, desde_y: float) -> void:
	var w := en.size.x
	var h := en.size.y
	en.draw_rect(Rect2(0.0, desde_y, w, h - desde_y), Color("17191c"))
	var fino := ancho_s < 30.0
	var claro := false
	var antes := -1.0
	for t: float in raiz.pulsos(maxf(0.0, desde - 8.0 * raiz.pulso), desde + ancho_s + 8.0 * raiz.pulso):
		var x := _x(t)
		if raiz.es_compas(t):
			if claro and antes > -INF:
				en.draw_rect(Rect2(antes, desde_y, x - antes, h - desde_y), Color("1c1e22"))
			claro = int(roundf(t / (raiz.pulso * 4.0))) % 2 == 0
			antes = x
	for t: float in raiz.pulsos(desde, desde + ancho_s):
		var fuerte: bool = raiz.es_compas(t)
		if fuerte or fino:
			en.draw_line(Vector2(_x(t), desde_y), Vector2(_x(t), h), Color(NEGRO, 0.9 if fuerte else 0.45), 1.0 * e)


func _dibujar_pistas() -> void:
	var w := pistas.size.x
	if not _hay():
		pistas.draw_rect(Rect2(Vector2.ZERO, pistas.size), Color("17191c"))
		_texto(pistas, 20.0 * e, pistas.size.y * 0.5, "Elige una canción arriba a la izquierda para abrir su línea de tiempo.", 17.0, TENUE)
		return
	var fin := desde + ancho_s
	_rejilla(pistas, REGLA * e)
	# Regla.
	pistas.draw_rect(Rect2(0.0, 0.0, w, REGLA * e), Color("16151a"))
	var salto := 60.0
	for s: float in [1.0, 2.0, 5.0, 10.0, 15.0, 30.0]:
		if ancho_s / s <= 14.0:
			salto = s
			break
	var i := int(ceilf(desde / salto * 5.0))
	while i * salto / 5.0 < fin:
		var x := _x(i * salto / 5.0)
		if i % 5 == 0:
			pistas.draw_rect(Rect2(x - 1.0 * e, (REGLA - 10.0) * e, 2.0 * e, 10.0 * e), TINTA)
			var marca := int(roundf(i * salto / 5.0))
			_texto(pistas, x + 5.0 * e, 8.5 * e, "%d:%02d" % [marca / 60, marca % 60], 13.0, TENUE)
		else:
			pistas.draw_rect(Rect2(x, (REGLA - 5.0) * e, 1.0 * e, 5.0 * e), Color(TINTA, 0.55))
		i += 1
	# Marcas con nombre.
	for nombre: String in marcas():
		var x := _x(animacion.get_marker_time(nombre))
		if x < -200.0 * e or x > w:
			continue
		var tono := animacion.get_marker_color(nombre)
		pistas.draw_line(Vector2(x, 0.0), Vector2(x, pistas.size.y), Color(tono, 0.5), 1.0 * e)
		var ancho := letra.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(11.0 * e)).x + 8.0 * e
		pistas.draw_colored_polygon(PackedVector2Array([Vector2(x, 0.0), Vector2(x + ancho, 0.0), Vector2(x + ancho + 5.0 * e, 6.5 * e), Vector2(x + ancho, 13.0 * e), Vector2(x, 13.0 * e)]), tono)
		_texto(pistas, x + 4.0 * e, 6.5 * e, nombre, 11.0, Color("16151a") if tono.get_luminance() > 0.4 else Color.WHITE)
	# Audio: la musica de corrido, y cada voz en los pedazos en que canta.
	var onda: Array = ondas.get(raiz.cancion, [])
	for i_audio: int in 3:
		var y0 := (REGLA + ONDA * i_audio) * e
		pistas.draw_line(Vector2(0.0, y0), Vector2(w, y0), NEGRO, 1.0 * e)
		var tono: Color = AUDIO[i_audio][3]
		if callada(AUDIO[i_audio][0]):
			tono = Color("55575d")
		for turno: Array in ([[0.0, largo]] if i_audio == 0 else cantan[i_audio - 1]):
			if turno[1] < desde or turno[0] > fin:
				continue
			var caja := Rect2(maxf(-20.0 * e, _x(maxf(0.0, turno[0]))), y0 + 2.0 * e, 0.0, (ONDA - 4.0) * e)
			caja.size.x = maxf(3.0, minf(w + 20.0 * e, _x(turno[1])) - caja.position.x)
			pistas.draw_style_box(_chapa(tono.darkened(0.25), tono.darkened(0.5), tono.lerp(Color.WHITE, 0.2), 4.0), caja)
			if onda.size() == 4:
				_dibujar_onda(onda[mini(i_audio, 1)], maxf(0.0, caja.position.x + 2.0 * e), minf(w, caja.end.x - 2.0 * e), caja.get_center().y, (ONDA * 0.5 - 4.0) * e, tono.lerp(Color.WHITE, 0.55))
	# El clip del chart de cada quien, con sus notas: doble clic abre su editor.
	for lado: int in 2:
		var y := (REGLA + ONDA * 3.0 + CARRIL * lado) * e
		pistas.draw_line(Vector2(0.0, y), Vector2(w, y), NEGRO, 1.0 * e)
		if not raiz.notas[lado].is_empty():
			var ultima: Array = raiz.notas[lado][-1]
			var caja := Rect2(maxf(-20.0 * e, _x(raiz.notas[lado][0][0] - 0.1)), y + 1.5 * e, 0.0, (CARRIL - 3.0) * e)
			caja.size.x = minf(w + 20.0 * e, _x(ultima[0] + ultima[2] + 0.1)) - caja.position.x
			if caja.size.x > 0.0:
				var fondo_clip := ([Color("4d545c"), Color("33496a")][lado] as Color)
				pistas.draw_style_box(_chapa(fondo_clip, fondo_clip.darkened(0.45), fondo_clip.lerp(Color.WHITE, 0.25), 4.0), caja)
		var paso := (CARRIL * e - 6.0 * e) / 4.0
		for n: Array in raiz.notas[lado]:
			if n[0] > fin:
				break
			if n[0] + n[2] < desde:
				continue
			var tono: Color = colores_notas[lado][n[1]]
			var yn: float = y + 3.0 * e + paso * (n[1] + 0.5)
			var x := _x(n[0])
			if n[2] > 0.0:
				pistas.draw_line(Vector2(x, yn), Vector2(_x(n[0] + n[2]), yn), Color(tono, 0.45), 2.5 * e)
			pistas.draw_rect(Rect2(x - 1.5 * e, yn - paso * 0.45, 4.0 * e, paso * 0.9), tono)
			pistas.draw_rect(Rect2(x - 1.5 * e, yn - paso * 0.45, 4.0 * e, 1.0 * e), Color(1.0, 1.0, 1.0, 0.75))


func _dibujar_onda(picos: PackedFloat32Array, de: float, a: float, medio: float, alto: float, tono: Color) -> void:
	var rayas: PackedVector2Array = []
	var x := ceilf(de / 2.0) * 2.0
	while x < a:
		var i := int(_segundo(x) * POR_SEGUNDO)
		var j := maxi(i + 1, int(_segundo(x + 2.0) * POR_SEGUNDO))
		var pico := 0.0
		for k: int in range(maxi(i, 0), mini(j, picos.size())):
			pico = maxf(pico, picos[k])
		var h := maxf(0.5 * e, pico * alto)
		rayas.push_back(Vector2(x, medio - h))
		rayas.push_back(Vector2(x, medio + h))
		x += 2.0
	if not rayas.is_empty():
		pistas.draw_multiline(rayas, tono, 2.0)


func _dibujar_renglones() -> void:
	if not _hay():
		renglones.draw_rect(Rect2(Vector2.ZERO, renglones.size), Color("17191c"))
		return
	var w := renglones.size.x
	var h := renglones.size.y
	var fin := desde + ancho_s
	_rejilla(renglones, 0.0)
	var arriba := -corre
	for i: int in filas.size():
		var y := arriba
		var alto := _alto(i)
		arriba += alto
		if y > h or y + alto < 0.0:
			continue
		var clave: String = filas[i][1]
		renglones.draw_line(Vector2(0.0, y), Vector2(w, y), NEGRO, 1.0 * e)
		match filas[i][0]:
			"titulo":
				renglones.draw_rect(Rect2(0.0, y, w, alto), Color("121316"))
			"efecto":
				var tono := TONOS[_dato(clave)[1]]
				for c: Array in clips(clave):
					if c[1] < desde or c[0] > fin:
						continue
					var a := maxf(-20.0 * e, _x(c[0]))
					var caja := Rect2(a, y + 2.0 * e, maxf(5.0 * e, minf(w + 20.0 * e, _x(c[1])) - a), alto - 3.0 * e)
					var ev: Dictionary = eventos[c[2]] if c[2] >= 0 else {}
					var suyo := Color(String(ev["color"])) if ev.has("color") else tono
					if apagadas.has(clave):
						suyo = Color("44464c")
					_clip(renglones, caja, suyo, c[2] >= 0 and c[2] == clip)
					if caja.size.x > 34.0 * e:
						var nombre: String = ev.get("nombre", _dato(clave)[0])
						_texto(renglones, maxf(a, 0.0) + 8.0 * e, caja.get_center().y, nombre if String(c[4]).is_empty() else nombre + " · " + c[4], 12.0, Color("fbfbf4") if suyo.get_luminance() < 0.62 else Color("16151a"), caja.end.x - maxf(a, 0.0) - 12.0 * e)
			"pista":
				_dibujar_curva(clave, y, alto, w)


func _dibujar_curva(nombre: String, y: float, alto: float, w: float) -> void:
	var tono: Color = PISTAS[nombre][3]
	if nombre == pista and clip < 0:
		renglones.draw_rect(Rect2(0.0, y, w, alto), Color(tono, 0.10))
	var lista := llaves(nombre)
	if lista.is_empty():
		return
	var piso := _y(nombre, SilverLinea.PISTAS[nombre], y, alto)
	var trazo: PackedVector2Array = []
	var relleno: PackedVector2Array = []
	var x := 0.0
	while x <= w:
		var yv := _y(nombre, valor_en(nombre, _segundo(x)), y, alto)
		trazo.push_back(Vector2(x, yv))
		relleno.push_back(Vector2(x, yv))
		relleno.push_back(Vector2(x, piso))
		x += 3.0
	renglones.draw_multiline(relleno, Color(tono, 0.16), 3.0)
	renglones.draw_polyline(trazo, Color(tono, 0.28), 5.0 * e, true)
	renglones.draw_polyline(trazo, tono.lerp(Color.WHITE, 0.35), 1.6 * e, true)
	for k: Array in lista:
		if k[0] < desde - 1.0 or k[0] > desde + ancho_s + 1.0:
			continue
		var suyo: bool = nombre == pista and absf(k[0] - elegido) < 0.004
		var r := (9.0 if suyo else 7.0) * e
		var c := Vector2(_x(k[0]), _y(nombre, k[1], y, alto))
		renglones.draw_texture_rect(perla_oro if suyo else perla, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false)


## Encabezado de una pista: placa de metal con su franja de color; la elegida lleva orilla dorada.
func _cabeza(en: Control, donde: Rect2, tono: Color, esta: bool) -> void:
	en.draw_style_box(_chapa(Color("4b4d51"), Color("26282c"), ORO if esta else Color("0e0f11"), 5.0), donde)
	en.draw_rect(Rect2(donde.position + Vector2(2.0, 3.0) * e, Vector2(3.5 * e, donde.size.y - 6.0 * e)), tono)


## Plaquita negra atornillada con las siglas de la pista.
func _plaquita(en: Control, donde: Rect2, dice: String, tornillos: bool) -> void:
	en.draw_style_box(_hundida(), donde)
	if tornillos:
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var c := donde.position + Vector2(5.0, 5.0) * e + (donde.size - Vector2(10.0, 10.0) * e) * q
			en.draw_circle(c, 2.0 * e, Color("2d4a78"), true, -1.0, true)
			en.draw_line(c - Vector2(1.2, 1.2) * e, c + Vector2(1.2, 1.2) * e, Color("8fb2e6"), 0.8 * e, true)
	_texto(en, donde.position.x, donde.get_center().y, dice, 16.0 if tornillos else 12.0, ORO, donde.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _dibujar_cabezas() -> void:
	var w := cabezas.size.x - 4.0 * e
	cabezas.draw_rect(Rect2(Vector2.ZERO, cabezas.size), Color("121316"))
	_texto(cabezas, 8.0 * e, REGLA * e * 0.5, "COMPOSITOR", 12.0, ORO)
	if not _hay():
		return
	var y := 0.0
	for i: int in 3:
		y = (REGLA + ONDA * i) * e
		_cabeza(cabezas, Rect2(0.0, y + 1.0 * e, w, (ONDA - 2.0) * e), AUDIO[i][3], false)
		_plaquita(cabezas, Rect2(8.0 * e, y + 3.0 * e, 30.0 * e, (ONDA - 6.0) * e), AUDIO[i][2], ONDA > 24.0)
		_texto(cabezas, 44.0 * e, y + ONDA * e * 0.5, AUDIO[i][1], 13.5, TENUE if callada(AUDIO[i][0]) else TINTA, w - 98.0 * e)
		boton_ms(cabezas, _caja_ms(i, 0), "M", AUDIO[i][0] in mezcla["mudos"])
		boton_ms(cabezas, _caja_ms(i, 1), "S", solo == AUDIO[i][0])
	for lado: int in 2:
		y = (REGLA + ONDA * 3.0 + CARRIL * lado) * e
		_cabeza(cabezas, Rect2(0.0, y + 1.0 * e, w, (CARRIL - 2.0) * e), [Color("98a2ad"), Color("5d86b8")][lado], false)
		_plaquita(cabezas, Rect2(8.0 * e, y + 3.0 * e, 30.0 * e, (CARRIL - 6.0) * e), ["N1", "N2"][lado], false)
		_texto(cabezas, 44.0 * e, y + CARRIL * e * 0.5, ["Chart de Silver", "Chart de Boyfriend"][lado], 13.0, TINTA)


func _dibujar_nombres() -> void:
	nombres.draw_rect(Rect2(Vector2.ZERO, nombres.size), Color("121316"))
	if not _hay():
		return
	var w := nombres.size.x - 4.0 * e
	var arriba := -corre
	for i: int in filas.size():
		var y := arriba
		var alto := _alto(i)
		arriba += alto
		if y > nombres.size.y or y + alto < 0.0:
			continue
		var clave: String = filas[i][1]
		var medio := y + minf(alto, 34.0 * e) * 0.5
		var caja := Rect2(0.0, y + 1.0 * e, w, alto - 2.0 * e)
		match filas[i][0]:
			"titulo": _texto(nombres, 8.0 * e, medio, clave, 11.0, ORO_HONDO)
			"efecto":
				_cabeza(nombres, caja, TONOS[_dato(clave)[1]], clip >= 0 and String(eventos[clip]["v"].get("n", "")) == clave)
				_texto(nombres, 14.0 * e, medio, _dato(clave)[0], 13.5, TENUE if apagadas.has(clave) else TINTA, w - 40.0 * e)
				if clave != "zoom":
					_icono(nombres, "ojo_no" if apagadas.has(clave) else "ojo", _ojo(i).get_center(), 14.0 * e, Color(TENUE, 0.8))
			"pista":
				var usada := not llaves(clave).is_empty()
				var esta: bool = clave == pista and clip < 0
				_cabeza(nombres, caja, PISTAS[clave][3], esta)
				_texto(nombres, 14.0 * e, medio, PISTAS[clave][0], 13.5, TINTA if (esta or usada) and not apagadas.has(clave) else TENUE, 108.0 * e)
				if usada:
					_texto(nombres, w - 70.0 * e, medio, String.num(valor_en(clave, ahora), 0 if PISTAS[clave][2] > 50.0 else 2), 12.5, ORO, 46.0 * e, HORIZONTAL_ALIGNMENT_RIGHT)
					_icono(nombres, "ojo_no" if apagadas.has(clave) else "ojo", _ojo(i).get_center(), 14.0 * e, Color(TENUE, 0.8))


## La cancion entera: arriba los turnos, abajo los efectos, y el marco dorado de lo que se esta viendo.
func _dibujar_vista() -> void:
	vista.draw_style_box(_hundida(), Rect2(Vector2.ZERO, vista.size))
	if not _hay():
		return
	var k := (vista.size.x - 4.0 * e) / largo
	var o := 2.0 * e
	var alto := vista.size.y - 6.0 * e
	var focos: Array = raiz.focos
	for i: int in focos.size():
		var b: float = focos[i + 1].x if i + 1 < focos.size() else largo
		vista.draw_rect(Rect2(o + focos[i].x * k, 3.0 * e, maxf(1.0, (b - focos[i].x) * k - 1.0), alto * 0.45), [Color("5d86b8"), Color("98a2ad"), Color("b06a66")][clampi(int(focos[i].y), 0, 2)].darkened(0.15))
	for ev: Dictionary in eventos:
		var clave := String(ev["v"].get("n", ""))
		if EFECTOS.has(clave):
			vista.draw_rect(Rect2(o + float(ev["t"]) / 1000.0 * k, 3.0 * e + alto * (0.52 + 0.1 * EFECTOS[clave][1]), 1.5 * e, alto * 0.1), TONOS[EFECTOS[clave][1]])
	var marco := _marco()
	vista.draw_rect(marco, Color(ORO, 0.13))
	vista.draw_rect(marco, ORO, false, 1.5 * e)
	for x: float in [marco.position.x, marco.end.x]:
		vista.draw_rect(Rect2(x - 2.0 * e, marco.get_center().y - 5.0 * e, 4.0 * e, 10.0 * e), TINTA)
	vista.draw_rect(Rect2(o + ahora * k - 0.75 * e, 1.0 * e, 1.5 * e, vista.size.y - 2.0 * e), Color("ff6159"))


func _marco() -> Rect2:
	var k := (vista.size.x - 4.0 * e) / largo
	return Rect2(2.0 * e + desde * k, 1.0 * e, maxf(6.0 * e, minf(ancho_s, largo - desde) * k), vista.size.y - 2.0 * e)


## Lo que cambia a cada rato: la raya. Va aparte para no redibujar todo mientras toca.
func _dibujar_raya() -> void:
	# Barrita: por donde va lo que no cabe.
	var total := _tope(filas.size())
	if total > renglones.size.y:
		var trozo := renglones.size.y / total
		raya.draw_style_box(_chapa(Color("6a6c73"), Color("4b4d51"), Color(0, 0, 0, 0), 2.0), Rect2(renglones.position.x + renglones.size.x - 7.0 * e, renglones.position.y + corre * trozo, 6.0 * e, renglones.size.y * trozo))
	if _hay() and ahora >= desde and ahora <= desde + ancho_s:
		var p := pistas.position
		var x := p.x + _x(ahora)
		var piso := renglones.position.y + renglones.size.y
		raya.draw_line(Vector2(x, p.y), Vector2(x, piso), Color(ORO, 0.16), 7.0 * e)
		raya.draw_line(Vector2(x, p.y), Vector2(x, piso), ORO, 1.5 * e)
		raya.draw_colored_polygon(PackedVector2Array([Vector2(x - 6.0 * e, p.y + 1.0 * e), Vector2(x + 6.0 * e, p.y + 1.0 * e), Vector2(x + 6.0 * e, p.y + 11.0 * e), Vector2(x, p.y + 18.0 * e), Vector2(x - 6.0 * e, p.y + 11.0 * e)]), ORO)
		raya.draw_circle(Vector2(x, p.y + 7.0 * e), 2.2 * e, Color("d8433b"), true, -1.0, true)


# ---------- Raton y teclas ----------

func _input(evento: InputEvent) -> void:
	# El brillo del metal sigue al raton.
	if evento is InputEventMouseMotion and is_visible_in_tree():
		var p := get_local_mouse_position()
		if Rect2(Vector2.ZERO, size).has_point(p):
			(fondo.material as ShaderMaterial).set_shader_parameter(&"u_luz", p)


func _renglon(y: float) -> int:
	var arriba := -corre
	for i: int in filas.size():
		arriba += _alto(i)
		if y < arriba:
			return i
	return -1


func _mover_vista(cuanto: float) -> void:
	corre = clampf(corre + cuanto, 0.0, maxf(0.0, _tope(filas.size()) - renglones.size.y))
	_todo()


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed:
		grab_focus()
		if not _hay():
			return
		if Rect2(cabezas.position, cabezas.size).has_point(evento.position):
			_clic_cabeza(evento, evento.position - cabezas.position)
			return
		if not Rect2(nombres.position, nombres.size).has_point(evento.position):
			return
		match evento.button_index:
			MOUSE_BUTTON_WHEEL_UP: _mover_vista(-24.0 * e)
			MOUSE_BUTTON_WHEEL_DOWN: _mover_vista(24.0 * e)
			MOUSE_BUTTON_RIGHT:
				var i := _renglon(evento.position.y - renglones.position.y)
				if i >= 0 and filas[i][0] != "titulo":
					menu_pista(filas[i][0], filas[i][1], ahora, evento.position)
			MOUSE_BUTTON_LEFT:
				# Clic en un nombre: elige la pista, o el primer clip del efecto que siga a la raya.
				var y: float = evento.position.y - renglones.position.y
				var i := _renglon(y) if y >= 0.0 else -1
				if i >= 0 and filas[i][0] != "titulo" and filas[i][1] != "zoom" and _ojo(i).grow(3.0 * e).has_point(evento.position - nombres.position):
					apagar(filas[i][1])
				elif i >= 0 and filas[i][0] == "pista":
					_elegir_pista(filas[i][1])
				elif i >= 0 and filas[i][0] == "efecto":
					for c: Array in clips(filas[i][1]):
						if c[0] > ahora + 0.02:
							ir_a(c[0])
							clip = c[2]
							_todo()
							break
	elif evento is InputEventPanGesture:
		_mover_vista((evento as InputEventPanGesture).delta.y * 12.0 * e)
	elif evento is InputEventKey and _hay() and chart.abierto and evento.keycode >= KEY_1 and evento.keycode <= KEY_8 and chart.tecla(evento):
		accept_event()
	elif evento is InputEventKey and evento.pressed and _hay():
		# Dejar apretada una tecla no repite cortes, marcas ni pegados.
		if evento.echo and not evento.keycode in [KEY_LEFT, KEY_RIGHT]:
			accept_event()
			return
		match (evento as InputEventKey).keycode:
			KEY_SPACE:
				tocar()
			KEY_K: poner_punto()
			KEY_M: poner_marca(ahora)
			KEY_C:
				if evento.is_command_or_control_pressed(): copiar()
				else: cortar(ahora)
			KEY_V:
				if not evento.is_command_or_control_pressed(): return
				pegar(ahora)
			KEY_D:
				if not evento.is_command_or_control_pressed(): return
				duplicar()
			KEY_DELETE, KEY_BACKSPACE: borrar()
			KEY_LEFT: ir_a(ahora - _pulso())
			KEY_RIGHT: ir_a(ahora + _pulso())
			KEY_HOME: ir_a(0.0)
			_: return
		accept_event()


## Que pista fija hay a esa altura: [clase, clave]; la regla es ["", ""].
func _fija(y: float) -> Array:
	var k := y / e - REGLA
	if k < 0.0:
		return ["", ""]
	if k < ONDA * 3.0:
		return ["audio", AUDIO[int(k / ONDA)][0]]
	return ["notas", str(clampi(int((k - ONDA * 3.0) / CARRIL), 0, 1))]


func _clic_cabeza(b: InputEventMouseButton, donde: Vector2) -> void:
	var cual_pista := _fija(donde.y)
	if b.button_index == MOUSE_BUTTON_RIGHT and cual_pista[0] != "":
		menu_pista(cual_pista[0], cual_pista[1], ahora, b.position)
	elif b.button_index == MOUSE_BUTTON_LEFT:
		for i: int in 3:
			if _caja_ms(i, 0).has_point(donde):
				silenciar(AUDIO[i][0])
			elif _caja_ms(i, 1).has_point(donde):
				poner_solo(AUDIO[i][0])


## Rueda, dos dedos y pellizco: igual en toda la linea. Devuelve si ya lo atendio.
func _navegar(evento: InputEvent) -> bool:
	if evento is InputEventMouseButton and evento.pressed:
		var b := evento as InputEventMouseButton
		if b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var acerca := b.button_index == MOUSE_BUTTON_WHEEL_UP
			if b.is_command_or_control_pressed():
				_acercar(b.position.x, 0.88 if acerca else 1.14)
			elif b.shift_pressed:
				_ver(desde + ancho_s * (-0.08 if acerca else 0.08), ancho_s)
			else:
				_mover_vista((-24.0 if acerca else 24.0) * e)
			return true
		if b.button_index in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			_ver(desde + ancho_s * (-0.05 if b.button_index == MOUSE_BUTTON_WHEEL_LEFT else 0.05), ancho_s)
			return true
	elif evento is InputEventPanGesture:
		var g := evento as InputEventPanGesture
		if absf(g.delta.x) > absf(g.delta.y):
			_ver(desde + ancho_s * 0.02 * g.delta.x, ancho_s)
		else:
			_mover_vista(g.delta.y * 12.0 * e)
		return true
	elif evento is InputEventMagnifyGesture:
		_acercar((evento as InputEventMagnifyGesture).position.x, 1.0 / maxf(0.1, (evento as InputEventMagnifyGesture).factor))
		return true
	return false


func _acercar(x: float, cuanto: float) -> void:
	var fijo := _segundo(x)
	var nuevo := clampf(ancho_s * cuanto, 2.0, largo)
	_ver(fijo - (fijo - desde) * nuevo / ancho_s, nuevo)


## Vista general: arrastrar el marco recorre la cancion; sus orillas lo agrandan o achican.
func _raton_vista(evento: InputEvent) -> void:
	if not _hay() or not evento is InputEventMouse:
		return
	var s: float = (evento.position.x - 2.0 * e) / (vista.size.x - 4.0 * e) * largo
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		arrastra = ""
		if evento.pressed:
			var marco := _marco()
			if absf(evento.position.x - marco.position.x) < 5.0 * e:
				arrastra = "marco_ini"
			elif absf(evento.position.x - marco.end.x) < 5.0 * e:
				arrastra = "marco_fin"
			else:
				arrastra = "marco"
				if not marco.has_point(evento.position):
					_ver(s - ancho_s * 0.5, ancho_s)
				agarre_s = s - desde
	elif evento is InputEventMouseMotion:
		match arrastra:
			"marco": _ver(s - agarre_s, ancho_s)
			"marco_ini":
				var fin := desde + ancho_s
				_ver(clampf(s, 0.0, fin - 2.0), fin - clampf(s, 0.0, fin - 2.0))
			"marco_fin": _ver(desde, clampf(s - desde, 2.0, largo - desde))


## Regla, turnos y notas: solo mueven la raya.
func _raton(evento: InputEvent) -> void:
	if not _hay() or _navegar(evento):
		return
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		if evento.double_click and _fija(evento.position.y)[0] == "notas":
			ver_chart(true)
			return
		arrastra = "raya" if evento.pressed else ""
	elif evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_RIGHT and evento.pressed:
		grab_focus()
		var s := _segundo(evento.position.x)
		var cual_pista := _fija(evento.position.y)
		var marca := _marca_en(evento.position.x) if cual_pista[0] == "" else ""
		if marca != "":
			menus.abrir([{"t": "Nombre y color...", "h": menus.abrir_marca.bind(marca)}, {"t": "Borrar marca", "h": _guardar_marca.bind("Borrar marca", marca, "", 0.0, ORO)}], pistas.position + evento.position)
		elif cual_pista[0] == "":
			menus.abrir([{"t": "Poner marca aquí", "h": poner_marca.bind(s)}, {"t": "Crear clip aquí", "sub": menus.tipos(s)}], pistas.position + evento.position)
		else:
			menu_pista(cual_pista[0], cual_pista[1], s, pistas.position + evento.position)
	if arrastra == "raya" and evento is InputEventMouse:
		ir_a(_segundo(clampf(evento.position.x, 0.0, pistas.size.x)))


func _raton_renglones(evento: InputEvent) -> void:
	if not _hay() or _navegar(evento):
		return
	if evento is InputEventMouseButton:
		var b := evento as InputEventMouseButton
		grab_focus()
		if b.button_index == MOUSE_BUTTON_LEFT and not b.pressed:
			_soltar()
		elif b.pressed and b.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			var i := _renglon(b.position.y)
			if i < 0 or filas[i][0] == "titulo":
				if b.button_index == MOUSE_BUTTON_RIGHT or b.double_click:
					menu_pista("", "", _segundo(b.position.x), renglones.position + b.position)
				else:
					arrastra = "raya"
					ir_a(_segundo(b.position.x))
			elif filas[i][0] == "efecto":
				_clic_efecto(b, filas[i][1])
			else:
				_clic_pista(b, filas[i][1])
	elif evento is InputEventMouseMotion:
		var x: float = clampf((evento as InputEventMouseMotion).position.x, 0.0, pistas.size.x)
		match arrastra:
			"raya": ir_a(_segundo(x))
			"punto": _arrastrar_punto(_segundo(x))
			"clip", "ini", "fin": _arrastrar_clip(_segundo(x))
			"":
				# La flecha avisa donde se estira un clip.
				var i := _renglon(evento.position.y)
				var orilla := false
				if i >= 0 and filas[i][0] == "efecto":
					for c: Array in clips(filas[i][1]):
						orilla = orilla or (c[2] >= 0 and minf(absf(_x(c[1]) - x), absf(_x(c[0]) - x)) < 5.0 * e)
				renglones.mouse_default_cursor_shape = Control.CURSOR_HSIZE if orilla else Control.CURSOR_ARROW


func _clic_efecto(b: InputEventMouseButton, clave: String) -> void:
	var tocado: Array = []
	for c: Array in clips(clave):
		if b.position.x >= _x(c[0]) - 3.0 * e and b.position.x <= maxf(_x(c[1]), _x(c[0]) + 5.0 * e) + 3.0 * e:
			tocado = c
	clip = tocado[2] if not tocado.is_empty() else -1
	elegido = -1.0
	if b.button_index == MOUSE_BUTTON_RIGHT:
		if clip >= 0:
			menu_clip(_segundo(b.position.x), renglones.position + b.position)
		else:
			menu_pista("efecto", clave, _segundo(b.position.x), renglones.position + b.position)
	elif clip >= 0 and b.double_click:
		menus.abrir_ficha()
	elif clip >= 0:
		var ancho := maxf(_x(tocado[1]), _x(tocado[0]) + 5.0 * e) - _x(tocado[0])
		var v: Dictionary = eventos[clip]["v"]
		var recorta: bool = _dato(clave)[2] != null or (v.get("s") != null and not clave in ["onda", "ebrio"])
		arrastra = "clip"
		if ancho > 16.0 * e and absf(_x(tocado[1]) - b.position.x) < 6.0 * e:
			arrastra = "fin"
		elif ancho > 24.0 * e and recorta and absf(_x(tocado[0]) - b.position.x) < 6.0 * e:
			arrastra = "ini"
		agarrado = tocado
		agarre_s = _segundo(b.position.x)
		eventos_antes = eventos.duplicate(true)
	elif b.double_click:
		menu_pista("efecto", clave, _segundo(b.position.x), renglones.position + b.position)
	else:
		arrastra = "raya"
		ir_a(_segundo(b.position.x))
	_todo()


func _clic_pista(b: InputEventMouseButton, nombre: String) -> void:
	pista = nombre
	clip = -1
	elegido = -1.0
	var cerca := 10.0 * e
	for k: Array in llaves(pista):
		if absf(_x(k[0]) - b.position.x) < cerca:
			cerca = absf(_x(k[0]) - b.position.x)
			elegido = k[0]
	if b.button_index == MOUSE_BUTTON_RIGHT:
		if elegido >= 0.0:
			menus.abrir([{"t": "Borrar punto", "h": borrar_punto}, {"t": "Nodos internos", "sub": menus.nodos(_papeles_de("pista", nombre))}], renglones.position + b.position)
		else:
			menu_pista("pista", nombre, _segundo(b.position.x), renglones.position + b.position)
	elif elegido >= 0.0:
		var este := elegido
		ir_a(este)
		elegido = este
		llaves_antes = llaves(pista)
		arrastra = "punto"
	elif b.double_click:
		var t := _pegar(_segundo(b.position.x))
		_crear(t, valor_en(pista, t))
	else:
		arrastra = "raya"
		ir_a(_segundo(b.position.x))
	_todo()


func _arrastrar_punto(s: float) -> void:
	var t := _pegar(s)
	var lista := llaves(pista)
	var i := _indice(lista, elegido)
	if i >= 0 and absf(t - elegido) > 0.002 and _indice(lista, t) < 0:
		lista[i][0] = t
		elegido = t
		ahora = t
		poner_llaves(animacion, pista, lista)


func _soltar() -> void:
	var era := arrastra
	arrastra = ""
	if era == "punto":
		var luego := llaves(pista)
		if luego != llaves_antes:
			_guardar_cambio("Mover punto de " + PISTAS[pista][0], llaves_antes, luego)
	elif era in ["clip", "ini", "fin"]:
		var luego := eventos.duplicate(true)
		if luego != eventos_antes and clip >= 0:
			var este: Dictionary = luego[clip]
			_guardar_eventos(("Mover " if era == "clip" else "Estirar ") + _dato(String(este["v"]["n"]))[0], eventos_antes, luego, este)
		elif clip >= 0:
			# Solo se toco: la raya va a su inicio para verlo.
			var c := clip
			ir_a(float(eventos[c]["t"]) / 1000.0)
			clip = c
			_todo()


func _ver(inicio: float, ancho_nuevo: float) -> void:
	ancho_s = clampf(ancho_nuevo, minf(2.0, largo), largo)
	desde = clampf(inicio, 0.0, maxf(0.0, largo - ancho_s))
	_todo()
