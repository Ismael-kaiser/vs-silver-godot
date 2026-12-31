extends "res://engine/gameplay/huds/default_hud/default_hud.gd"
## Interfaz de las canciones ocultas (Vs Var Overhaul): la del motor, vestida al estilo del castillo de Var.
## Pedido del usuario: su propia barra de tiempo, calificaciones y notas, no las de Silver.

const HUESO := Color("f3e6ea")
const VINO := Color("16060b")
const CARMIN := Color("c2143f")
const ROSA := Color("ff5f86")
const FUENTE := "res://mods/vs_silver/covers/estilo/vcr.ttf"

var dibujo: Control
var pulso := 0.0


func _ready() -> void:
	super()
	if not is_instance_valid(game):
		return
	_vestir_tiempo()
	_vestir_vida()
	# Sick, Good, Bad y el combo van arriba al centro, entre las dos filas de flechas, para no tapar la escena.
	if rating_container:
		rating_container.position = Vector2(640.0, 150.0)
		rating_container.scale = Vector2(0.72, 0.72)


func _letra(medida: int) -> LabelSettings:
	var l := LabelSettings.new()
	l.font = load(FUENTE)
	l.font_size = medida
	l.font_color = HUESO
	l.outline_size = 5
	l.outline_color = VINO
	return l


## Barra de tiempo: un riel fino con rombos en las puntas y uno que viaja con la cancion.
func _vestir_tiempo() -> void:
	if time_bar == null:
		return
	time_bar.visible = true
	time_bar.offset_left = -240.0
	time_bar.offset_right = 240.0
	for estilo: String in ["background", "fill"]:
		time_bar.add_theme_stylebox_override(estilo, StyleBoxEmpty.new())
	var marco := time_bar.get_node_or_null(^"Outline") as CanvasItem
	if marco:
		marco.visible = false
	dibujo = Control.new()
	dibujo.set_anchors_preset(Control.PRESET_FULL_RECT)
	dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dibujo.draw.connect(_pintar_tiempo)
	time_bar.add_child(dibujo)
	time_bar.move_child(dibujo, 0)
	var reloj: Label = time_bar.time_label
	var titulo := Label.new()
	titulo.text = String(Game.load_settings[&"song_name"]).replace("_", " ").to_upper()
	time_bar.add_child(titulo)
	for l: Label in [reloj, titulo]:
		l.label_settings = _letra(15)
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.offset_top = 15.0
		l.offset_bottom = 37.0
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reloj.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _vestir_vida() -> void:
	var vida := health_bar as Node2D
	if vida == null:
		return
	var marco := vida.get_node_or_null(^"Bar/Outline") as Panel
	if marco:
		var caja := (marco.get_theme_stylebox(&"panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		caja.border_color = VINO
		caja.set_corner_radius_all(3)
		marco.add_theme_stylebox_override(&"panel", caja)
	for lado: float in [-1.0, 1.0]:
		for capa: Array in [[13.0, VINO], [9.0, HUESO], [4.5, CARMIN]]:
			var rombo := Polygon2D.new()
			var r: float = capa[0]
			rombo.polygon = PackedVector2Array([Vector2(0.0, -r), Vector2(r * 0.72, 0.0), Vector2(0.0, r), Vector2(-r * 0.72, 0.0)])
			rombo.color = capa[1]
			rombo.position = Vector2(lado * 330.0, 0.0)
			vida.add_child(rombo)
	# Dientes: una fila de colmillos arriba y otra abajo de la barra, como el dobladillo del vestido de Var.
	var dientes := Node2D.new()
	dientes.draw.connect(func() -> void:
		var cuantos := 20
		var paso := 640.0 / cuantos
		for i: int in cuantos:
			var x := -320.0 + i * paso
			for dato: Array in [[10.0, 25.0, 20.0], [-10.0, -20.0, -16.0]]:
				dientes.draw_colored_polygon(PackedVector2Array([Vector2(x, dato[0]), Vector2(x + paso, dato[0]), Vector2(x + paso * 0.5, dato[1])]), VINO)
				dientes.draw_colored_polygon(PackedVector2Array([Vector2(x + 3.5, dato[0]), Vector2(x + paso - 3.5, dato[0]), Vector2(x + paso * 0.5, dato[2])]), HUESO))
	vida.add_child(dientes)
	vida.move_child(dientes, 0)
	var puntos := vida.get_node_or_null(^"ScoreLabel") as Label
	if puntos:
		puntos.label_settings = _letra(19)


func _rombo(centro: Vector2, radio: float, color: Color) -> void:
	dibujo.draw_colored_polygon(PackedVector2Array([centro + Vector2(0.0, -radio), centro + Vector2(radio * 0.72, 0.0),
			centro + Vector2(0.0, radio), centro + Vector2(-radio * 0.72, 0.0)]), color)


func _pintar_tiempo() -> void:
	var ancho := dibujo.size.x
	var medio := dibujo.size.y * 0.5
	var avance := clampf(time_bar.value / maxf(time_bar.max_value, 0.001), 0.0, 1.0)
	dibujo.draw_rect(Rect2(0.0, medio - 4.5, ancho, 9.0), VINO)
	dibujo.draw_rect(Rect2(0.0, medio - 4.5, ancho, 9.0), Color(HUESO, 0.6), false, 1.5)
	dibujo.draw_rect(Rect2(2.0, medio - 2.5, (ancho - 4.0) * avance, 5.0), CARMIN.lerp(ROSA, pulso * 0.7))
	for x: float in [0.0, ancho]:
		_rombo(Vector2(x, medio), 10.0, VINO)
		_rombo(Vector2(x, medio), 7.0, HUESO)
	var punta := Vector2(2.0 + (ancho - 4.0) * avance, medio)
	_rombo(punta, 9.5 + 2.5 * pulso, VINO)
	_rombo(punta, 7.0 + 2.5 * pulso, ROSA)
	_rombo(punta, 3.0, HUESO)


func _on_beat_hit(beat: int) -> void:
	super(beat)
	pulso = 1.0


func _process(delta: float) -> void:
	super(delta)
	pulso = maxf(0.0, pulso - delta * 3.5)
	if dibujo:
		dibujo.queue_redraw()

# Para Ale: el tiempo contigo es la unica barra que no quiero que se llene. Isra.
