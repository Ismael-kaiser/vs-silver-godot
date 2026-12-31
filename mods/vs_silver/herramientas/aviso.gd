extends CanvasLayer
class_name SilverAviso
## Aviso del juego (como las notificaciones de logros): una placa que baja desde arriba a la derecha, se queda
## un momento y se va. Todo dibujado con figuras (sin imagenes): esquinas cortadas, franja de color, rayitas
## y un icono de rombo, al estilo de los menus del mod.
## Uso: SilverAviso.mostrar(get_tree(), "JUEGO AUTOMATICO", "Activado", true)

const TINTA := Color("eafbff")
const GRIS := Color("8fa6b8")
const CELESTE := Color("5ee6ff")
const APAGADO := Color("6d7f8f")
const ANCHO := 420.0
const ALTO := 92.0

var titulo := ""
var detalle := ""
var encendido := true
var t := 0.0
var lienzo: Control
var letras: Array[Label] = []


static func mostrar(arbol: SceneTree, que: String, como: String, prendido: bool) -> void:
	var viejo: Node = arbol.root.get_node_or_null(^"AvisoSilver")
	if viejo:
		viejo.queue_free()
	var aviso: CanvasLayer = load("res://mods/vs_silver/herramientas/aviso.gd").new()
	aviso.name = "AvisoSilver"
	aviso.titulo = que
	aviso.detalle = como
	aviso.encendido = prendido
	arbol.root.add_child(aviso)


func _ready() -> void:
	layer = 124
	process_mode = Node.PROCESS_MODE_ALWAYS
	lienzo = Control.new()
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo.size = Vector2(ANCHO + 20.0, ALTO + 20.0)
	lienzo.draw.connect(_dibujar)
	add_child(lienzo)
	var fuente: Font = load(SilverMenus.FUENTE)
	for i: int in 2:
		var l := Label.new()
		l.add_theme_font_override(&"font", fuente)
		l.add_theme_font_size_override(&"font_size", 22 if i == 0 else 17)
		l.add_theme_color_override(&"font_color", TINTA if i == 0 else (CELESTE if encendido else GRIS))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lienzo.add_child(l)
		letras.push_back(l)
	letras[0].text = titulo
	letras[0].position = Vector2(96.0, 18.0)
	letras[1].text = detalle
	letras[1].position = Vector2(96.0, 48.0)
	MenuSounds.confirm.play()


func _process(delta: float) -> void:
	t += delta
	# Entra en 0.35 s, se queda 2.2 s y sale en 0.35 s.
	var entra := _suave(t / 0.35)
	var sale := _suave((t - 2.55) / 0.35)
	var ancho_real: float = get_viewport().get_visible_rect().size.x
	lienzo.position = Vector2(ancho_real - ANCHO - 24.0 + 40.0 * sale, -ALTO - 20.0 + (ALTO + 44.0) * entra)
	lienzo.modulate.a = 1.0 - sale
	lienzo.queue_redraw()
	if t > 3.0:
		queue_free()


static func _suave(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return 1.0 - pow(1.0 - k, 3.0)


func _dibujar() -> void:
	var color := CELESTE if encendido else APAGADO
	var c := 18.0
	# Placa con dos esquinas cortadas.
	var placa := PackedVector2Array([Vector2(0, c), Vector2(c, 0), Vector2(ANCHO, 0), Vector2(ANCHO, ALTO - c), Vector2(ANCHO - c, ALTO), Vector2(0, ALTO)])
	lienzo.draw_colored_polygon(placa, Color(0.03, 0.09, 0.15, 0.94))
	var borde := placa.duplicate()
	borde.push_back(placa[0])
	lienzo.draw_polyline(borde, Color(color, 0.85), 2.0, true)
	# Franja de color a la izquierda.
	lienzo.draw_colored_polygon(PackedVector2Array([Vector2(0, c), Vector2(c, 0), Vector2(c + 8, 0), Vector2(8, c + 8), Vector2(8, ALTO), Vector2(0, ALTO)]), color)
	# Icono: rombo con otro rombo dentro y un brillo que gira mientras esta prendido.
	var centro := Vector2(54.0, ALTO / 2.0)
	var r := 24.0
	lienzo.draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -r), centro + Vector2(r, 0), centro + Vector2(0, r), centro + Vector2(-r, 0)]), Color(color, 0.22))
	var marco := PackedVector2Array([centro + Vector2(0, -r), centro + Vector2(r, 0), centro + Vector2(0, r), centro + Vector2(-r, 0), centro + Vector2(0, -r)])
	lienzo.draw_polyline(marco, color, 2.5, true)
	var r2 := 10.0
	lienzo.draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -r2), centro + Vector2(r2, 0), centro + Vector2(0, r2), centro + Vector2(-r2, 0)]), color if encendido else Color(color, 0.5))
	if encendido:
		var giro := t * 4.0
		lienzo.draw_circle(centro + Vector2(cos(giro), sin(giro)) * (r + 6.0), 2.5, TINTA)
	# Rayitas inclinadas en la esquina de abajo.
	for i: int in 6:
		var x := ANCHO - 110.0 + i * 9.0
		lienzo.draw_colored_polygon(PackedVector2Array([Vector2(x + 5, ALTO - 16), Vector2(x + 9, ALTO - 16), Vector2(x + 4, ALTO - 6), Vector2(x, ALTO - 6)]), Color(color, 0.55))
	# Barra que se vacia mientras el aviso esta en pantalla.
	var k := clampf(1.0 - (t - 0.35) / 2.2, 0.0, 1.0)
	lienzo.draw_rect(Rect2(96.0, ALTO - 12.0, (ANCHO - 230.0) * k, 3.0), Color(color, 0.8))
