extends Node2D
## Juego libre de VS Silver, con la disposicion del Free Play de V-Slice y el aspecto del mod (port de pintarLibre):
## mural de Silver, panel con la ciudad, un panel por tema (con el icono de la barra de vida en pixeles), dificultad,
## record y album. El panel elegido se distingue con un aro que gira, una luz que lo recorre y el letrero JUGAR.

const L := "res://mods/vs_silver/menus/libre/"
## En el orden oficial del mod (el de la semana, y al final la exclusiva del juego libre); cada una lleva su numero.
const TEMAS: Array[String] = ["timeless-duel", "absolution", "sunset", "chaotic-zone", "spatial-power", "endless-encore-remix"]
const DIFICULTADES: Array[String] = ["easy", "normal", "hard"]
const BPM: Array[int] = [130, 140, 160, 146, 160, 158]
const NIVEL: Array = [[2, 4, 7], [2, 5, 7], [3, 7, 9], [2, 5, 6], [3, 7, 10], [3, 7, 11]]

## Cuanto se achica el panel de cada cancion (mide 612 x 132) y cuanto crece el elegido.
const ESCALA := 0.76
const CRECE := 1.06
## Centro del aro del icono dentro del panel.
const ARO := Vector2(72.0, 66.0)
## Donde va la forma de onda de la cancion dentro de su panel.
const ONDA := Rect2(236.0, 86.0, 198.0, 22.0)
## Zona del letrero de dificultad (para tocarlo).
const DIF_MEDIDA := Vector2(244.0, 72.0)
const TONOS_DIF: Array[Color] = [Color("7dff9a"), Color("ffd84a"), Color("ff5a6e")]
const NOMBRES_DIF := [["EASY", "NORMAL", "HARD"], ["FÁCIL", "NORMAL", "DIFÍCIL"]]

static var elegido: int = 0
static var cual: int = 2

var t: float = 0.0
var ocupado: bool = false
var espanol: bool = true
var capsulas: Array[Dictionary] = []
var dificultad: Node2D
var dif_dice: Label
var dif_trazo: Control
var record: Node2D
var precision: ColorRect
var precision_vista: float = 0.0
## Forma de onda de cada cancion: 72 alturas de 0 a 1 (herramientas/ondas_libre.py).
var ondas: Dictionary = {}
var reflejo: float = 1.0
var flechas: Array[Sprite2D] = []
var cifras: Array[Label] = []
var puntos_vistos: float = 0.0
var panel: ShaderMaterial
var ciudad: Sprite2D
var brillo: ShaderMaterial
var confirmar: CanvasLayer
var detalle: Label
var album: Sprite2D
## Tablero de dificultad: diez estrellas que se encienden segun el nivel, con fuego que sale de ellas.
var tablero: Node2D
var lienzo_estrellas: Control
var fuego: ShaderMaterial
var nivel_visto: float = 0.0
## El DJ (Boyfriend en su mesa) se dibuja aparte y pasa entero por el sombreador de luces de neon.
## Centro del panel inclinado de la izquierda a la altura del DJ.
const DJ_CENTRO := 218.0
## Medio ancho de la franja donde la ciudad se funde con el mural.
const FUNDE := 90.0
## El album: cuanto mide de lado en pantalla y donde va su centro.
const ALBUM := 216.0
const ALBUM_EN := Vector2(1105.0, 356.0)
## Esquina de su marco; debajo del album, dentro del mismo marco, van las estrellas.
const MARCO_EN := Vector2(981.0, 232.0)
var dj: AnimateSymbol2D
## DJ de la skin de Jey (hoja de cuadros): entra festejando, baila con cada pulso y al elegir hace su gesto.
var dj_jey: AnimatedSprite2D
var luces_dj: ShaderMaterial
## Ojos de Boyfriend: donde estan en cada cuadro (herramientas/ojos_dj.py) y las dos luces azules que se les
## encienden al elegir una cancion (pedido del usuario).
const ANIMA_DJ := {&"baile": "BF DanceBeat", &"festejo": "BF Cheer", &"elige": "BF Select"}
var ojos_dj: Dictionary = {}
var ojos_luz: Array[ColorRect] = []
var cejas_luz: Array[ColorRect] = []
var brillo_ojos: float = 0.0
var cuadro_dj: float = 0.0
## Efectos: pulso con la musica, piezas que entran animadas y motas de neon que suben por el panel.
var pulso: float = 0.0
var mural_ref: Sprite2D
var entrada_capsulas: float = 0.0
var confirma_dj: bool = false
## Arrastre con el dedo o el raton: donde empezo, cuanto lleva acumulado y si ya cuenta como arrastre (no como toque).
var arrastre_desde: float = 0.0
var arrastre_suma: float = 0.0
var arrastrando: bool = false
var apretado: bool = false
const PASO_ARRASTRE := 70.0
## Lo que marca al panel elegido como listo para presionarlo: aro que gira, luz que lo recorre y el letrero JUGAR.
var efecto: Control
var jugar_dice: Label
var salto: float = 0.0


## Orilla negra para las letras que van directo sobre el mural.
func _orilla(l: Label) -> Label:
	l.add_theme_constant_override(&"outline_size", 7)
	l.add_theme_color_override(&"font_outline_color", Color(0.0, 0.01, 0.03, 0.9))
	return l


func _hoja(nombre: String) -> Texture2D:
	return load(L + nombre + ".png")


## Dibuja una sola vez una imagen con un sombreador de horno y devuelve el resultado como imagen (modo fijo).
func _hornear(hoja: Texture2D, sombreador: String, que: float) -> Texture2D:
	var horno := SubViewport.new()
	horno.size = Vector2i(hoja.get_size())
	horno.transparent_bg = true
	horno.disable_3d = true
	horno.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(horno)
	var molde := _sprite(horno, hoja, Vector2.ZERO)
	molde.material = SilverMenus.material(sombreador, hoja)
	(molde.material as ShaderMaterial).set_shader_parameter(&"u_que", que)
	return horno.get_texture()


func _sprite(padre: Node, hoja: Texture2D, lugar: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = hoja
	s.centered = false
	s.position = lugar
	padre.add_child(s)
	return s


func _ready() -> void:
	# Prueba: --probar-album simula los cinco toques al album al segundo de abrir.
	if SilverMenus.args().has("--probar-album"):
		get_tree().create_timer(1.2).timeout.connect(func() -> void:
			for n: int in 5:
				_clic(album.position))
	SilverMenus.musica_menu()
	espanol = SilverMenus.es()
	var fondo := ColorRect.new()
	fondo.color = Color("03070c")
	# Las piezas de interfaz no deben comerse los clics ni los toques: los lee _unhandled_input.
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.size = Vector2(1280.0, 720.0)
	add_child(fondo)
	SilverMenus.alargar(fondo)

	# Mural de Silver: encuadre abierto para que se vean la cara y el microfono.
	var mural := _sprite(self, _hoja("mural"), Vector2.ZERO)
	var escala := 748.0 / mural.texture.get_height()
	mural.scale = Vector2(escala, escala)
	# Como en V-Slice: empieza al 74 % del ancho del panel (524 px) y el mod lo corre 112 px mas.
	mural.position = Vector2(524.0 * 0.74 + 112.0, -18.0)
	mural.material = SilverMenus.material("libre_mural", mural.texture)
	# Modo fijo (telefono y efectos ligeros): el brillo, el halo y la malla del mural se calculan una vez aqui
	# (era lo mas pesado del menu: leia la imagen 34 veces por pixel en cada cuadro). Prueba: --libre-vivo.
	var ligero := SilverMenus.efectos_ligeros() and not SilverMenus.args().has("--libre-vivo")
	if ligero:
		mural.material = SilverMenus.material("libre_mural_fijo", mural.texture)
		(mural.material as ShaderMaterial).set_shader_parameter(&"u_luces", _hornear(mural.texture, "libre_mural_horno", 0.0))
		(mural.material as ShaderMaterial).set_shader_parameter(&"u_malla", _hornear(mural.texture, "libre_mural_horno", 1.0))
	mural_ref = mural
	# El mural entra desde la derecha.
	var destino_mural := mural.position.x
	mural.position.x = 1500.0
	create_tween().tween_property(mural, ^"position:x", destino_mural, 0.7).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)

	# Panel inclinado de la izquierda, con el paisaje de la ciudad detras.
	var recorte := Polygon2D.new()
	# En pantalla ancha el panel llega hasta la orilla izquierda.
	var orilla := -SilverMenus.lados()
	# Pedido del usuario: sin linea entre la ciudad y el mural; se funden en una franja difuminada.
	# La franja va de FUNDE px antes de la orilla inclinada a FUNDE px despues, y ahi el panel se desvanece.
	recorte.polygon = PackedVector2Array([Vector2(orilla, 0), Vector2(528 - FUNDE, 0), Vector2(528 + FUNDE, 0), Vector2(394 + FUNDE, 720), Vector2(394 - FUNDE, 720), Vector2(orilla, 720)])
	recorte.polygons = [PackedInt32Array([0, 1, 4, 5]), PackedInt32Array([1, 2, 3, 4])]
	recorte.vertex_colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color.WHITE, Color.WHITE])
	recorte.color = Color("061019")
	recorte.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	add_child(recorte)
	ciudad = _sprite(recorte, SilverMenus.img("ciudad-dj"), Vector2(-10.0, 44.0))
	ciudad.scale = Vector2(740.0, 700.0) / ciudad.texture.get_size()
	# En pantalla ancha la ciudad se agranda parejo para llegar a la orilla izquierda.
	ciudad.scale *= (740.0 + SilverMenus.lados()) / 740.0
	ciudad.material = SilverMenus.material("libre_ciudad", ciudad.texture)
	if ligero:
		ciudad.material = SilverMenus.material("libre_ciudad_fijo", ciudad.texture)
		(ciudad.material as ShaderMaterial).set_shader_parameter(&"u_suave", _hornear(ciudad.texture, "libre_ciudad_horno", 0.0))
		(ciudad.material as ShaderMaterial).set_shader_parameter(&"u_halo", _hornear(ciudad.texture, "libre_ciudad_horno", 1.0))
	_armar_motas(recorte)

	_armar_dj()

	# Capsulas: una por tema, con su nombre dibujado.
	brillo = ShaderMaterial.new()
	brillo.shader = load(SilverMenus.S + "pulido.gdshader")
	brillo.set_shader_parameter(&"uFuerza", 0.75)
	brillo.set_shader_parameter(&"uFilo", 0.0)
	brillo.set_shader_parameter(&"uPaso", 2.6)
	brillo.set_shader_parameter(&"uColor", Vector3(0.55, 0.95, 1.0))
	var leidas: Variant = JSON.parse_string(FileAccess.get_file_as_string(L + "ondas.json"))
	if leidas is Dictionary:
		ondas = leidas
	var hoja_panel := _hoja("panel")
	# El mismo icono de la barra de vida de Silver, en pixeles gordos (herramientas/dibujar_libre.py).
	var hoja_icono := _hoja("icono_vida")
	for i: int in TEMAS.size():
		var grupo := Node2D.new()
		grupo.scale = Vector2.ONE * ESCALA
		add_child(grupo)
		# Su panel (herramientas/dibujar_libre.py): arriba en la hoja el elegido y abajo el normal.
		var caja := _sprite(grupo, hoja_panel, Vector2.ZERO)
		caja.region_enabled = true
		caja.region_rect = Rect2(0.0, 134.0, 612.0, 132.0)
		var icono := _sprite(grupo, hoja_icono, ARO + Vector2(4.0, -2.0))
		icono.centered = true
		icono.region_enabled = true
		icono.region_rect = Rect2(0.0, 0.0, 42.0, 36.0)
		# Sin suavizar y a un tamano entero en pantalla (2 x), para que los pixeles salgan nitidos.
		icono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icono.scale = Vector2.ONE * 2.0 / ESCALA
		# El nombre cabe entero en su campo (va de 26 a 82 de alto).
		# El nombre cabe entero en su campo (va de 26 a 82 de alto).
		var titulo := _sprite(grupo, SilverMenus.img("tema-" + TEMAS[i]), Vector2(146.0, 54.0 - 22.0 * 0.9 / ESCALA))
		titulo.scale = Vector2.ONE * 0.9 / ESCALA
		var onda := Control.new()
		onda.position = ONDA.position
		onda.size = ONDA.size
		onda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		onda.draw.connect(_dibujar_onda.bind(i, onda))
		grupo.add_child(onda)
		var datos := _orilla(SilverMenus.texto(grupo, "", Vector2(146.0, 85.0), 16, Color("8fd8e8")))
		var nivel := _orilla(SilverMenus.texto(grupo, "", Vector2(474.0, 44.0), 40, Color("eafbff")))
		nivel.size.x = 104.0
		nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grupo.position = _lugar(i - elegido + 1)
		capsulas.push_back({"g": grupo, "caja": caja, "titulo": titulo, "datos": datos, "nivel": nivel, "icono": icono, "onda": onda})

	# Barra de arriba con el letrero.
	var barra := ColorRect.new()
	barra.color = Color.BLACK
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.size = Vector2(1280.0, 64.0)
	add_child(barra)
	SilverMenus.alargar(barra)
	var pestana := _sprite(barra, _hoja("titulo_placa"), Vector2.ZERO)
	pestana.scale.x = (400.0 + SilverMenus.lados()) / 400.0
	SilverMenus.texto(self, "JUEGO LIBRE" if espanol else "FREE PLAY", Vector2(16.0, 11.0), 36, Color("eafbff"))
	var ost := SilverMenus.texto(self, "VS SILVER OST", Vector2(0.0, 22.0), 22, Color("acdbe6"))
	ost.position.x = 1268.0 + SilverMenus.lados() - ost.get_minimum_size().x

	# Dificultad con sus flechas.
	var inclinada := FontVariation.new()
	inclinada.base_font = load(SilverMenus.FUENTE)
	inclinada.variation_transform = Transform2D(Vector2(1.0, 0.22), Vector2(0.0, 1.0), Vector2.ZERO)
	dificultad = Node2D.new()
	dificultad.position = Vector2(82.0, 78.0)
	add_child(dificultad)
	_orilla(SilverMenus.texto(dificultad, "DIFICULTAD" if espanol else "DIFFICULTY", Vector2(18.0, -8.0), 14, Color("9fd6e8"))).size.x = 208.0
	(dificultad.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Debajo del nombre: una linea fina y tres rombos que dicen en cual de las tres vas.
	dif_trazo = Control.new()
	dif_trazo.size = DIF_MEDIDA
	dif_trazo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dif_trazo.draw.connect(_dibujar_dif)
	dificultad.add_child(dif_trazo)
	dif_dice = _orilla(SilverMenus.texto(dificultad, "", Vector2(18.0, 8.0), 38, Color.WHITE))
	dif_dice.add_theme_font_override(&"font", inclinada)
	dif_dice.size = Vector2(208.0, 42.0)
	dif_dice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dif_dice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for k: int in 2:
		var f := _sprite(self, _hoja("dif_flecha"), Vector2(46.0 if k == 0 else 362.0, 70.0))
		if k == 1:
			f.scale.x = -1.0
		flechas.push_back(f)

	# Record y puntuacion.
	# Sin placa y del mismo ancho que el marco del album, para que queden alineados: el letrero, el numero
	# grande a la derecha, una linea fina que se llena con tu precision y, debajo, fallos y precision.
	record = Node2D.new()
	record.position = Vector2(MARCO_EN.x, 74.0)
	add_child(record)
	_orilla(SilverMenus.texto(record, "RÉCORD" if espanol else "HIGH SCORE", Vector2(2.0, 0.0), 17, Color("9fd6e8")))
	var total := _orilla(SilverMenus.texto(record, "0000000", Vector2(0.0, 20.0), 46, Color("eafbff")))
	total.size = Vector2(248.0, 56.0)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cifras.push_back(total)
	var riel := ColorRect.new()
	riel.position = Vector2(0.0, 84.0)
	riel.size = Vector2(248.0, 3.0)
	riel.color = Color(1.0, 1.0, 1.0, 0.20)
	riel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	record.add_child(riel)
	precision = ColorRect.new()
	precision.position = Vector2(0.0, 84.0)
	precision.size = Vector2(0.0, 3.0)
	precision.color = Color("5ee6ff")
	precision.mouse_filter = Control.MOUSE_FILTER_IGNORE
	record.add_child(precision)
	detalle = _orilla(SilverMenus.texto(record, "", Vector2(0.0, 94.0), 13, Color("acdbe6")))
	detalle.size.x = 248.0
	detalle.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	detalle.clip_text = true

	# Album.
	var album_marco := _sprite(self, _hoja("album_marco"), MARCO_EN)
	album = _sprite(self, _hoja("album"), Vector2.ZERO)
	album.centered = true
	album.scale = Vector2.ONE * ALBUM / album.texture.get_width()
	album.position = ALBUM_EN
	var album_titulo := _sprite(self, _hoja("album_placa"), MARCO_EN + Vector2(6.0, 306.0))
	var dice_album := SilverMenus.texto(album_titulo, "SILVER OST", Vector2(50.0, 10.0), 24, Color("eafbff"))
	dice_album.size.x = 172.0
	dice_album.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_armar_efecto()
	_armar_estrellas()
	# Cada pieza entra animada, como en V-Slice.
	barra.position.y = -100.0
	create_tween().tween_property(barra, ^"position:y", 0.0, 0.4).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	for pieza: Node2D in [dificultad, flechas[0], flechas[1]]:
		var x := pieza.position.x
		pieza.position.x = x - 420.0
		create_tween().tween_property(pieza, ^"position:x", x, 0.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT).set_delay(0.15)
	for pieza: Node2D in [album, album_marco, album_titulo, record, tablero]:
		var x := pieza.position.x
		pieza.position.x = x + 520.0
		create_tween().tween_property(pieza, ^"position:x", x, 0.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT).set_delay(0.25)
	if not Conductor.beat_hit.is_connected(_al_pulso):
		Conductor.beat_hit.connect(_al_pulso)

	confirmar = load("res://mods/vs_silver/menus/confirmar.gd").new()
	add_child(confirmar)
	_poner_dificultad(false)
	_elegir(elegido, false)


## Estrellas de dificultad (rediseno pedido por el usuario): diez casillas y se encienden tantas como el
## nivel de la cancion en la dificultad elegida. Su color sube con el nivel (verde, amarillo, naranja, rojo) y de
## las encendidas sale fuego, mas alto mientras mas dificil.
func _armar_estrellas() -> void:
	# Van dentro del marco del album, en su tira de abajo (224 x 44), del mismo ancho que el.
	tablero = Node2D.new()
	tablero.position = MARCO_EN + Vector2(12.0, 244.0)
	add_child(tablero)
	fuego = ShaderMaterial.new()
	fuego.shader = load(SilverMenus.S + "libre_llamas.gdshader")
	var llamas := ColorRect.new()
	llamas.position = Vector2(0.0, -22.0)
	llamas.size = Vector2(224.0, 56.0)
	llamas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	llamas.material = fuego
	tablero.add_child(llamas)
	lienzo_estrellas = Control.new()
	lienzo_estrellas.size = Vector2(224.0, 44.0)
	lienzo_estrellas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo_estrellas.draw.connect(_dibujar_estrellas)
	tablero.add_child(lienzo_estrellas)


static func _tono_nivel(nivel: float) -> Color:
	if nivel <= 3.0:
		return Color("5dffb4")
	if nivel <= 6.0:
		return Color("ffd84a")
	if nivel <= 9.0:
		return Color("ff8c3a")
	return Color("ff3d6e")


func _estrella(centro: Vector2, radio: float, giro: float) -> PackedVector2Array:
	var puntos := PackedVector2Array()
	for k: int in 10:
		var r := radio if k % 2 == 0 else radio * 0.46
		puntos.push_back(centro + Vector2(0.0, -r).rotated(giro + k * PI / 5.0))
	return puntos


func _dibujar_estrellas() -> void:
	var tono := _tono_nivel(nivel_visto)
	for i: int in 10:
		var centro := Vector2(13.0 + 22.0 * i, 22.0)
		# Casilla vacia.
		var hueco := _estrella(centro, 8.0, 0.0)
		lienzo_estrellas.draw_colored_polygon(hueco, Color(0.10, 0.17, 0.25))
		hueco.push_back(hueco[0])
		lienzo_estrellas.draw_polyline(hueco, Color(0.27, 0.42, 0.54), 1.5, true)
		# Encendida: crece al prenderse y late un poco con la musica.
		var prende := clampf(nivel_visto - i, 0.0, 1.0)
		if prende <= 0.0:
			continue
		var radio := 10.5 * (0.4 + 0.6 * prende) * (1.0 + 0.5 * (1.0 - prende)) * (1.0 + 0.06 * pulso)
		var puntos := _estrella(centro, radio, 0.12 * sin(t * 2.0 + i))
		var orilla := _estrella(centro, radio + 2.5, 0.12 * sin(t * 2.0 + i))
		lienzo_estrellas.draw_colored_polygon(orilla, Color(0.02, 0.03, 0.06))
		lienzo_estrellas.draw_colored_polygon(puntos, tono)
		lienzo_estrellas.draw_colored_polygon(_estrella(centro + Vector2(-1.5, -2.0), radio * 0.45, 0.12 * sin(t * 2.0 + i)), tono.lerp(Color.WHITE, 0.7))


func _mover_estrellas(delta: float) -> void:
	var nivel := float(clampi(int(NIVEL[elegido][cual]), 0, 10))
	# Entran despues de que el album termina de llegar, y se van prendiendo de una en una.
	var entra := clampf((t - 0.85) / 0.35, 0.0, 1.0)
	nivel_visto = move_toward(nivel_visto, nivel * entra, delta * 22.0)
	var tono := _tono_nivel(nivel_visto)
	# El fuego empieza a salir del nivel 4 y arde mas alto mientras mas dificil.
	var fuerza := clampf((nivel_visto - 3.0) / 7.0, 0.0, 1.0)
	fuego.set_shader_parameter(&"u_tiempo", t)
	fuego.set_shader_parameter(&"u_lleno", (13.0 + 22.0 * (nivel_visto - 1.0) + 11.0) / 224.0)
	fuego.set_shader_parameter(&"u_fuerza", fuerza)
	fuego.set_shader_parameter(&"u_color", Vector3(tono.r, tono.g, tono.b))
	lienzo_estrellas.queue_redraw()
	# La luz del fuego cae sobre el album y el record.
	var parpadeo := 0.72 + 0.16 * sin(t * 11.0) + 0.08 * sin(t * 23.7 + 1.3)
	var calido := Color.WHITE.lerp(tono.lerp(Color.WHITE, 0.55), 0.35 * fuerza * parpadeo)
	album.modulate = calido
	for c: Label in cifras:
		c.modulate = calido


func _armar_dj() -> void:
	var carpeta := L + "dj"
	var nuevo := L + "dj_jey/dj.res"
	if not ResourceLoader.exists(nuevo) and not FileAccess.file_exists(carpeta + "/Animation.json"):
		return
	var lienzo := SubViewport.new()
	lienzo.size = Vector2i(900, 720)
	lienzo.transparent_bg = true
	lienzo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(lienzo)
	if ResourceLoader.exists(nuevo):
		dj_jey = AnimatedSprite2D.new()
		dj_jey.sprite_frames = load(nuevo)
		dj_jey.centered = false
		# Pedido del usuario: centrado en su panel (antes quedaba muy a la derecha). El dibujo (mesa y bocinas)
		# ocupa de (150, 75) a (762, 583) dentro de su cuadro de 907 x 600; aqui mide 420 de ancho y se apoya abajo.
		var escala := 420.0 / 612.0
		dj_jey.scale = Vector2(escala, escala)
		dj_jey.position = Vector2(DJ_CENTRO - (150.0 + 306.0) * escala, 668.0 - 583.0 * escala)
		dj_jey.animation_finished.connect(func() -> void:
			if not confirma_dj:
				dj_jey.play(&"baile"))
		dj_jey.play(&"festejo")
		lienzo.add_child(dj_jey)
	else:
		var atlas := TextureAtlas.new()
		atlas.folder = carpeta
		atlas.parse()
		dj = AnimateSymbol2D.new()
		dj.symbol_libraries = [atlas]
		dj.centered = false
		# El atlas trae su propio origen: se coloca por su caja, sentado abajo a la izquierda como en V-Slice.
		var caja: Rect2 = atlas.get_symbol_rect(atlas.stage_symbol)
		dj.position = Vector2(48.0, 648.0 - caja.size.y)
		dj.playing = false
		lienzo.add_child(dj)
	var salida := Sprite2D.new()
	salida.texture = lienzo.get_texture()
	salida.centered = false
	luces_dj = SilverMenus.material("libre_dj", salida.texture)
	salida.material = luces_dj
	add_child(salida)
	if dj_jey and FileAccess.file_exists(L + "dj_jey/ojos.json"):
		var leidos: Variant = JSON.parse_string(FileAccess.get_file_as_string(L + "dj_jey/ojos.json"))
		if leidos is Dictionary:
			ojos_dj = leidos
		for k: int in 2:
			var luz := ColorRect.new()
			luz.size = Vector2(150.0, 150.0)
			luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var m := ShaderMaterial.new()
			m.shader = load(SilverMenus.S + "ojo_dj.gdshader")
			luz.material = m
			luz.visible = false
			add_child(luz)
			ojos_luz.push_back(luz)
		# Sus cejas brillan tambien: una barra de luz sobre cada una.
		for k: int in 2:
			var ceja := ColorRect.new()
			ceja.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var m := ShaderMaterial.new()
			m.shader = load(SilverMenus.S + "ojo_dj.gdshader")
			m.set_shader_parameter(&"u_ceja", 1.0)
			ceja.material = m
			ceja.visible = false
			add_child(ceja)
			cejas_luz.push_back(ceja)


func _exit_tree() -> void:
	if Conductor.beat_hit.is_connected(_al_pulso):
		Conductor.beat_hit.disconnect(_al_pulso)


func _al_pulso(_compas: int) -> void:
	pulso = 1.0
	if dj_jey and not confirma_dj and dj_jey.animation == &"baile":
		dj_jey.play(&"baile")
		dj_jey.frame = 0


## Los ojos de Boyfriend brillan en azul: un destello cada vez que eliges una cancion y fijo al darle jugar.
func _mover_ojos(delta: float) -> void:
	brillo_ojos = 1.0 if confirma_dj else maxf(0.0, brillo_ojos - delta * 1.6)
	var cuadros: Array = ojos_dj.get(ANIMA_DJ.get(dj_jey.animation, ""), [])
	var ojos: Array = cuadros[mini(dj_jey.frame, cuadros.size() - 1)] if not cuadros.is_empty() else []
	for k: int in ojos_luz.size():
		var luz := ojos_luz[k]
		var ceja := cejas_luz[k]
		luz.visible = brillo_ojos > 0.01 and k < ojos.size()
		ceja.visible = luz.visible and (ojos[k] as Array).size() > 3
		if not luz.visible:
			continue
		var ojo: Array = ojos[k]
		if ceja.visible:
			ceja.size = Vector2((float(ojo[6]) * 2.0 + 14.0) * dj_jey.scale.x, 20.0)
			ceja.pivot_offset = ceja.size * 0.5
			ceja.position = dj_jey.position + Vector2(ojo[3], ojo[4]) * dj_jey.scale - ceja.size * 0.5
			ceja.rotation = float(ojo[5])
			(ceja.material as ShaderMaterial).set_shader_parameter(&"u_fuerza", brillo_ojos)
			(ceja.material as ShaderMaterial).set_shader_parameter(&"u_tiempo", t)
		var centro := dj_jey.position + Vector2(ojo[0], ojo[1]) * dj_jey.scale
		var medida := (34.0 + 5.0 * float(ojo[2])) * (1.0 + 0.10 * pulso)
		luz.size = Vector2.ONE * medida
		luz.position = centro - luz.size * 0.5
		(luz.material as ShaderMaterial).set_shader_parameter(&"u_fuerza", brillo_ojos)
		(luz.material as ShaderMaterial).set_shader_parameter(&"u_tiempo", t)


## Motas de neon que suben despacio por la ciudad del panel (particulas de Godot).
func _armar_motas(padre: Node) -> void:
	var degradado := Gradient.new()
	degradado.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var mota := GradientTexture2D.new()
	mota.gradient = degradado
	mota.fill = GradientTexture2D.FILL_RADIAL
	mota.fill_from = Vector2(0.5, 0.5)
	mota.fill_to = Vector2(0.5, 0.0)
	mota.width = 24
	mota.height = 24
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(260.0, 20.0, 0.0)
	m.direction = Vector3(0.1, -1.0, 0.0)
	m.spread = 12.0
	m.initial_velocity_min = 18.0
	m.initial_velocity_max = 55.0
	m.gravity = Vector3.ZERO
	m.scale_min = 0.15
	m.scale_max = 0.6
	var colores := Gradient.new()
	colores.colors = PackedColorArray([Color(0.3, 0.9, 1.0, 0.0), Color(0.4, 0.95, 1.0, 0.8), Color(1.0, 0.3, 0.75, 0.5), Color(0.4, 0.6, 1.0, 0.0)])
	colores.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	var rampa := GradientTexture1D.new()
	rampa.gradient = colores
	m.color_ramp = rampa
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.2
	m.turbulence_noise_scale = 2.5
	var motas := GPUParticles2D.new()
	motas.amount = 46
	motas.lifetime = 9.0
	motas.preprocess = 9.0
	motas.texture = mota
	motas.process_material = m
	motas.position = Vector2(230.0, 740.0)
	motas.visibility_rect = Rect2(-300.0, -800.0, 600.0, 860.0)
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	motas.material = suma
	padre.add_child(motas)


## Donde va cada panel segun su lugar respecto del elegido: en fila, con el aro montado sobre la orilla inclinada
## del panel de la izquierda.
static func _lugar(indice: float) -> Vector2:
	var y := (indice - 1.0) * 110.0 + 150.0
	# El vaiven de V-Slice: al recorrer la lista los paneles ondulan de lado a lado.
	return Vector2(528.0 - 134.0 * (y + 50.0) / 720.0 + 4.0 - ARO.x * ESCALA + 24.0 * sin(indice), y)


## Zona de un panel en pantalla.
func _zona(k: int) -> Rect2:
	var g: Node2D = capsulas[k]["g"]
	return Rect2(g.position, Vector2(612.0, 132.0) * g.scale.x)


## Lo que distingue al panel elegido: un aro de luz que gira alrededor del icono, una luz que recorre el panel
## y, en su caja de la derecha, JUGAR con una punta que late. Va encima del panel y lo sigue.
func _armar_efecto() -> void:
	efecto = Control.new()
	efecto.size = Vector2(612.0, 132.0)
	efecto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	efecto.material = suma
	efecto.draw.connect(_dibujar_efecto)
	add_child(efecto)
	# Debajo del numero, centrados en la caja: la punta y el letrero, en un mismo renglon.
	jugar_dice = _orilla(SilverMenus.texto(efecto, "JUGAR" if espanol else "PLAY", Vector2(509.0, 74.0), 17, Color("ffe08a")))


func _dibujar_efecto() -> void:
	if ocupado:
		return
	var late := 0.5 + 0.5 * sin(t * 5.0)
	# Aro: dos arcos dorados y dos celestes que giran en sentidos contrarios alrededor del icono.
	for k: int in 2:
		var giro := t * 2.4 + k * PI
		efecto.draw_arc(ARO, 64.0, giro, giro + 1.5, 20, Color(1.0, 0.82, 0.35, 0.95), 4.0, true)
		efecto.draw_arc(ARO, 71.0, -giro * 0.7, -giro * 0.7 + 0.9, 14, Color(0.45, 0.95, 1.0, 0.8), 2.5, true)
	# Una luz corre por la linea de abajo del nombre.
	var x := lerpf(136.0, 590.0, fposmod(t * 0.6, 1.0))
	efecto.draw_line(Vector2(maxf(136.0, x - 70.0), 82.0), Vector2(x, 82.0), Color(0.6, 0.95, 1.0, 0.9), 3.0, true)
	# Punta de «dale» sobre JUGAR, que late.
	var ancho := jugar_dice.get_minimum_size().x
	jugar_dice.position.x = 527.0 - (ancho + 20.0) * 0.5 + 20.0
	var p := Vector2(jugar_dice.position.x - 12.0, 85.0)
	var m := 7.0 + 1.5 * late
	efecto.draw_colored_polygon(PackedVector2Array([p + Vector2(-m * 0.75, -m), p + Vector2(m * 0.95, 0.0), p + Vector2(-m * 0.75, m)]), Color(1.0, 0.85, 0.4, 0.6 + 0.4 * late))


func _elegir(i: int, sonido: bool) -> void:
	elegido = posmod(i, TEMAS.size())
	for k: int in capsulas.size():
		var c: Dictionary = capsulas[k]
		var mio := k == elegido
		c["caja"].region_rect = Rect2(0.0, 0.0 if mio else 134.0, 612.0, 132.0)
		# En la caja va el numero de la cancion; en la elegida se achica para dejarle lugar a JUGAR.
		c["nivel"].add_theme_font_size_override(&"font_size", 28 if mio else 40)
		c["nivel"].position.y = 30.0 if mio else 44.0
		c["icono"].region_rect = Rect2(0.0, 0.0, 42.0, 36.0)
		c["titulo"].modulate = Color.WHITE if mio else Color("accdda")
		c["titulo"].material = brillo if mio else null
		if mio:
			brillo.set_shader_parameter(&"bitmap", c["titulo"].texture)
		c["datos"].text = "BPM %d" % BPM[k]
		c["nivel"].text = "%02d" % (k + 1)
	if sonido:
		MenuSounds.scroll.play()
	salto = 1.0
	if sonido:
		brillo_ojos = 1.0
	for c: Dictionary in capsulas:
		c["onda"].queue_redraw()
	_refrescar()


func _poner_dificultad(con_reflejo: bool) -> void:
	dif_dice.text = str(NOMBRES_DIF[1 if espanol else 0][cual])
	dif_dice.add_theme_color_override(&"font_color", TONOS_DIF[cual])
	dif_trazo.queue_redraw()
	if con_reflejo:
		reflejo = 0.0
	_refrescar()


func _cancion() -> StringName:
	return StringName(TEMAS[elegido].replace("-", "_"))


func _refrescar() -> void:
	var marca: Dictionary = Highscores.get_score(_cancion(), DIFICULTADES[cual])
	if str(marca.get("score", "N/A")) == "N/A":
		detalle.text = ""
	else:
		detalle.text = ("FALLOS %d   PRECISION %.1f%%" if espanol else "MISSES %d   ACCURACY %.1f%%") % [marca.get("misses", 0), marca.get("accuracy", 0.0)]


func _dibujar_dif() -> void:
	var tono := TONOS_DIF[cual]
	dif_trazo.draw_polygon(PackedVector2Array([Vector2(30.0, 52.0), Vector2(122.0, 52.0), Vector2(122.0, 54.0), Vector2(30.0, 54.0)]),
		PackedColorArray([Color(tono, 0.0), tono, tono, Color(tono, 0.0)]))
	dif_trazo.draw_polygon(PackedVector2Array([Vector2(122.0, 52.0), Vector2(214.0, 52.0), Vector2(214.0, 54.0), Vector2(122.0, 54.0)]),
		PackedColorArray([tono, Color(tono, 0.0), Color(tono, 0.0), tono]))
	for k: int in 3:
		var c := Vector2(104.0 + 18.0 * k, 66.0)
		var puntos := PackedVector2Array([c + Vector2(0.0, -5.0), c + Vector2(5.0, 0.0), c + Vector2(0.0, 5.0), c + Vector2(-5.0, 0.0), c + Vector2(0.0, -5.0)])
		if k <= cual:
			dif_trazo.draw_colored_polygon(puntos, tono)
		dif_trazo.draw_polyline(puntos, tono if k <= cual else Color(1.0, 1.0, 1.0, 0.45), 1.5, true)


func _precision() -> float:
	var marca: Dictionary = Highscores.get_score(_cancion(), DIFICULTADES[cual])
	return 0.0 if str(marca.get("score", "N/A")) == "N/A" else clampf(float(marca.get("accuracy", 0.0)) / 100.0, 0.0, 1.0)


## La forma de onda de la cancion, sacada de su audio. En la elegida una luz la va recorriendo.
func _dibujar_onda(k: int, lienzo: Control) -> void:
	var alturas: Array = ondas.get(TEMAS[k].replace("-", "_"), [])
	if alturas.is_empty():
		return
	var mia := k == elegido
	var va := fposmod(t * 0.10, 1.0)
	var paso := ONDA.size.x / alturas.size()
	for i: int in alturas.size():
		var alto := maxf(2.0, float(alturas[i]) * ONDA.size.y)
		var donde := float(i) / alturas.size()
		var color := Color(0.42, 0.62, 0.74, 0.75)
		if mia:
			color = Color(0.45, 0.95, 1.0) if donde <= va else Color(0.30, 0.52, 0.66)
			# El pedazo que «suena» crece un poco.
			if absf(donde - va) < 0.03:
				color = Color.WHITE
				alto = minf(ONDA.size.y, alto * 1.25 + 2.0)
		lienzo.draw_rect(Rect2(i * paso, (ONDA.size.y - alto) * 0.5, maxf(1.5, paso - 1.0), alto), color)


func _puntos() -> int:
	var marca: Dictionary = Highscores.get_score(_cancion(), DIFICULTADES[cual])
	return 0 if str(marca.get("score", "N/A")) == "N/A" else int(marca.get("score", 0))


func _unhandled_input(event: InputEvent) -> void:
	if ocupado:
		return
	if event.is_action_pressed(&"menu_up"):
		_elegir(elegido - 1, true)
	elif event.is_action_pressed(&"menu_down"):
		_elegir(elegido + 1, true)
	elif event.is_action_pressed(&"menu_left") or event.is_action_pressed(&"menu_right"):
		cual = posmod(cual + (1 if event.is_action_pressed(&"menu_right") else -1), 3)
		MenuSounds.scroll.play()
		_poner_dificultad(true)
	elif event.is_action_pressed(&"menu_cancel"):
		ocupado = true
		MenuSounds.cancel.play()
		SceneManager.transition_to_file(SilverMenus.PRINCIPAL)
	elif event.is_action_pressed(&"menu_accept"):
		_jugar()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# Rueda del raton (o dos dedos en el panel tactil): sube y baja por la lista.
		_elegir(elegido + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), true)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# El toque del telefono llega como raton: al apretar se arma el arrastre y al soltar, si no se arrastro, es un clic.
		if event.pressed:
			apretado = true
			arrastrando = false
			arrastre_desde = event.position.y
			arrastre_suma = 0.0
		elif apretado:
			apretado = false
			if not arrastrando:
				_clic(make_input_local(event).position)
	elif event is InputEventMouseMotion and apretado:
		arrastre_suma += event.relative.y
		if absf(event.position.y - arrastre_desde) > 18.0:
			arrastrando = true
		# Deslizar hacia arriba baja por la lista, como en el telefono.
		while arrastre_suma <= -PASO_ARRASTRE:
			arrastre_suma += PASO_ARRASTRE
			_elegir(elegido + 1, true)
		while arrastre_suma >= PASO_ARRASTRE:
			arrastre_suma -= PASO_ARRASTRE
			_elegir(elegido - 1, true)


## Cinco toques seguidos al album prenden o apagan el juego automatico (las notas se tocan solas).
var toques_album := 0
var ultimo_toque_album := 0


func _clic(punto: Vector2) -> void:
	if punto.distance_to(album.position) < ALBUM * 0.55:
		var ahora := Time.get_ticks_msec()
		toques_album = toques_album + 1 if ahora - ultimo_toque_album < 600 else 1
		ultimo_toque_album = ahora
		if toques_album >= 5:
			toques_album = 0
			var prendido := not SilverMenus.juego_automatico()
			SilverMenus.guardar("opciones", "juego_automatico", prendido)
			SilverAviso.mostrar(get_tree(), "AUTOPLAY" if not SilverMenus.es() else "JUEGO AUTOMÁTICO",
				("On · no records saved" if prendido else "Off") if not SilverMenus.es() else
				("Activado · sin récords" if prendido else "Desactivado"), prendido)
		else:
			var golpe := create_tween()
			golpe.tween_property(album, ^"scale", album.scale * 0.94, 0.05)
			golpe.tween_property(album, ^"scale", album.scale, 0.08)
		return
	for k: int in capsulas.size():
		if _zona(k).has_point(punto):
			if k == elegido:
				_jugar()
			else:
				_elegir(k, true)
			return
	for k: int in 2:
		if _sobre_flecha(k, punto):
			cual = posmod(cual + (1 if k == 1 else -1), 3)
			MenuSounds.scroll.play()
			_poner_dificultad(true)
			return
	if Rect2(Vector2(82.0, 78.0), DIF_MEDIDA).has_point(punto):
		cual = (cual + 1) % 3
		MenuSounds.scroll.play()
		_poner_dificultad(true)
		return
	# En el telefono no hay tecla 9: tocar al DJ abre las canciones ocultas (pedido del usuario). Va al final para
	# que las capsulas que pasan por encima de el sigan ganando el toque.
	if (Global.is_mobile or SilverMenus.args().has("--movil")) and Rect2(30.0, 330.0, 380.0, 330.0).has_point(punto):
		ocupado = true
		MenuSounds.confirm.play()
		SceneManager.transition_to_file(SilverMenus.OCULTO)


## Zona de cada flecha de la dificultad (la derecha esta volteada), con un poco de margen para el dedo.
func _sobre_flecha(k: int, punto: Vector2) -> bool:
	var f := flechas[k]
	var x := f.position.x - (50.0 if k == 1 else 0.0)
	return Rect2(x - 12.0, f.position.y - 8.0, 74.0, 100.0).has_point(punto)


func _jugar() -> void:
	ocupado = true
	MenuSounds.confirm.play()
	create_tween().tween_property(MenuSounds.music, ^"volume_db", -60.0, 0.6)
	confirmar.arrancar(Vector2(0.16, 0.56), true)
	confirma_dj = true
	cuadro_dj = 31.0
	if dj_jey:
		dj_jey.play(&"elige")
	# El icono del elegido cambia a su otro gesto, como en la barra de vida.
	capsulas[elegido]["icono"].region_rect = Rect2(42.0, 0.0, 42.0, 36.0)
	Game.load_settings[&"songs_folder"] = SilverMenus.CANCIONES
	Game.load_settings[&"song_name"] = _cancion()
	Game.load_settings[&"song_difficulty"] = DIFICULTADES[cual]
	Game.load_settings[&"mode_name"] = "Freeplay"
	Game.load_settings[&"exit_scene_path"] = SilverMenus.LIBRE
	Game.load_settings[&"playlist"].clear()
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		MenuSounds.music.stop()
		MenuSounds.music.volume_db = 0.0
		SilverCarga.ir(SongLoader.get_scene_path(_cancion(), SilverMenus.CANCIONES)))


func _process(delta: float) -> void:
	t += delta
	salto = maxf(0.0, salto - delta * 5.0)
	var raton_en := get_global_mouse_position()
	for k: int in capsulas.size():
		var g: Node2D = capsulas[k]["g"]
		var mio := k == elegido
		var meta := _lugar(k - elegido + 1)
		# El elegido se sale un poco de la fila; al que le pasas el cursor encima tambien se asoma.
		var asoma := not mio and not ocupado and _zona(k).has_point(raton_en)
		meta.x += 12.0 if mio else (6.0 if asoma else 0.0)
		# Al entrar llegan desde la derecha, una tras otra.
		var falta := 1.0 - clampf((entrada_capsulas - 0.25 - 0.07 * k) / 0.45, 0.0, 1.0)
		meta.x += falta * falta * falta * 1100.0
		g.position = g.position.lerp(meta, minf(1.0, delta * 24.0 * 0.4)) if entrada_capsulas > 1.2 else meta
		# El elegido es mas grande, late con la musica y da un brinco al elegirlo.
		var medida := ESCALA * (CRECE + 0.018 * pulso + 0.05 * salto) if mio else ESCALA
		g.scale = g.scale.lerp(Vector2.ONE * medida, minf(1.0, delta * 18.0))
		g.modulate = Color.WHITE if mio else (Color(1.0, 1.0, 1.0, 1.0) if asoma else Color(0.78, 0.84, 0.90, 1.0))
		g.z_index = 1 if mio else 0
		if ocupado and mio:
			g.visible = int(t * 14.0) % 2 == 0
	brillo.set_shader_parameter(&"uTiempo", t)
	var raton := get_global_mouse_position()
	var encima := Rect2(Vector2(82.0, 78.0), DIF_MEDIDA).has_point(raton) or _sobre_flecha(0, raton) or _sobre_flecha(1, raton)
	for k: int in 2:
		var meta_flecha := 1.18 if _sobre_flecha(k, raton) and not ocupado else 1.0
		flechas[k].scale = Vector2(absf(flechas[k].scale.x) + (meta_flecha - absf(flechas[k].scale.x)) * minf(1.0, delta * 14.0), 0.0)
		flechas[k].scale.y = absf(flechas[k].scale.x)
		if k == 1:
			flechas[k].scale.x = -flechas[k].scale.x
	for k: int in capsulas.size():
		if _zona(k).has_point(raton):
			encima = true
	# El album tambien se enciende cuando le pasas el cursor.
	var sobre_album := raton.distance_to(album.position) < ALBUM * 0.55 and not ocupado
	encima = encima or sobre_album
	SilverCursor.sobre_boton = encima and not ocupado
	entrada_capsulas += delta
	pulso = maxf(0.0, pulso - delta * 2.8)
	# Todo late con la musica: el mural se aclara y el album da un brinco.
	# Sin placas, el mural va mas oscuro para que las letras se lean; con la musica se aclara un poco.
	(mural_ref.material as ShaderMaterial).set_shader_parameter(&"uOscuro", 0.42 + 0.10 * pulso)
	(mural_ref.material as ShaderMaterial).set_shader_parameter(&"uTiempo", t)
	(mural_ref.material as ShaderMaterial).set_shader_parameter(&"uPulso", pulso)
	album.scale = Vector2.ONE * (ALBUM / album.texture.get_width()) * (1.0 + 0.035 * pulso + (0.05 if sobre_album else 0.0))
	var elegida: Node2D = capsulas[elegido]["g"]
	efecto.position = elegida.position
	efecto.scale = elegida.scale
	efecto.z_index = 2
	efecto.visible = elegida.visible and not ocupado
	efecto.queue_redraw()
	if dj:
		# La linea de tiempo del atlas: entrada (0 a 16), reposo en bucle (17 a 30) y confirmar (31 a 58).
		cuadro_dj += delta * 24.0
		if confirma_dj:
			cuadro_dj = minf(cuadro_dj, 58.0)
		elif cuadro_dj >= 31.0:
			cuadro_dj = 17.0 + fmod(cuadro_dj - 17.0, 14.0)
		dj.frame = int(cuadro_dj)
		luces_dj.set_shader_parameter(&"uTiempo", t)
	elif dj_jey:
		luces_dj.set_shader_parameter(&"uTiempo", t)
		_mover_ojos(delta)
	# Desplazamiento discreto del paisaje.
	ciudad.position = Vector2(-10.0 - SilverMenus.lados() + 8.0 * sin(t * 0.22), 44.0 + 4.0 * sin(t * 0.17))
	ciudad.material.set_shader_parameter(&"uTiempo", t)
	# El letrero de dificultad da un brinco al cambiar (desde su centro).
	if reflejo < 1.0:
		reflejo = minf(1.0, reflejo + delta / 0.25)
	if t > 1.0:
		dificultad.scale = Vector2.ONE * (1.0 + 0.12 * (1.0 - reflejo))
		dificultad.position = Vector2(82.0, 78.0) - DIF_MEDIDA * (dificultad.scale.x - 1.0) * 0.5
	precision_vista = lerpf(precision_vista, _precision(), minf(1.0, delta * 8.0))
	precision.size.x = 248.0 * precision_vista
	capsulas[elegido]["onda"].queue_redraw()
	for k: int in 2:
		flechas[k].position.y = 70.0 + 2.0 * sin(t * 6.0)
	album.position.y = ALBUM_EN.y + 2.0 * sin(t * 1.2)
	_mover_estrellas(delta)
	puntos_vistos = lerpf(puntos_vistos, float(_puntos()), minf(1.0, delta * 12.0))
	var numero := str(roundi(puntos_vistos)).pad_zeros(7)
	if cifras[0].text != numero:
		cifras[0].text = numero
