@tool
extends HSlider
## Perilla giratoria: es un deslizador de Godot (mismos valores y avisos) con otro dibujo.
## Se arrastra hacia arriba o abajo; con Mayusculas va mas fino.

var e: float = 1.0
var agarrada: bool = false
## Por donde va el arrastre sin redondear: si no, con Mayusculas nunca juntaba un paso completo.
var justo: float = 0.0


func _ready() -> void:
	var nada := ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))
	for caja: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		add_theme_stylebox_override(caja, StyleBoxEmpty.new())
	for icono: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		add_theme_icon_override(icono, nada)
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_VSIZE


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton:
		if evento.button_index == MOUSE_BUTTON_LEFT:
			agarrada = evento.pressed and editable
			justo = value
		accept_event()
	elif evento is InputEventMouseMotion and agarrada:
		var fino := 0.2 if evento.shift_pressed else 1.0
		justo = clampf(justo + (evento.relative.x - evento.relative.y) / (150.0 * e) * (max_value - min_value) * fino, min_value, max_value)
		value = justo
		accept_event()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 1.0 * e
	var vivo := 1.0 if editable else 0.35
	var de := deg_to_rad(135.0)
	var barrido := deg_to_rad(270.0)
	draw_arc(c, r - 1.0 * e, de, de + barrido, 40, Color(0.04, 0.04, 0.05), 2.5 * e, true)
	var cero := clampf(inverse_lerp(min_value, max_value, 0.0), 0.0, 1.0)
	var va := inverse_lerp(min_value, max_value, value) if max_value > min_value else 0.0
	if absf(va - cero) > 0.002:
		draw_arc(c, r - 1.0 * e, de + barrido * minf(cero, va), de + barrido * maxf(cero, va), 40, Color("ffe066", vivo), 2.5 * e, true)
	for i: int in 6:
		var k := i / 5.0
		draw_circle(c + Vector2(0.0, -0.6 * e * k), (r - 4.0 * e) * (1.0 - 0.05 * i), Color("17181b").lerp(Color("55575d"), k * 0.75), true, -1.0, true)
	var hacia := Vector2.from_angle(de + barrido * va)
	draw_line(c + hacia * r * 0.18, c + hacia * r * 0.62, Color("ffe066", vivo) if editable else Color(0.6, 0.6, 0.6, 0.5), 2.0 * e, true)
