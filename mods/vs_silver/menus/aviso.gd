extends Control
## Aviso al abrir el juego (pedido del usuario): recomienda audifonos con su icono y sigue solo a la pantalla de inicio.
## Enter, clic o toque lo saltan.

const DURA := 3.6

var reloj := 0.0
var saliendo := false
var icono: ColorRect
var letras: Label
var abajo: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.size = Vector2(1280.0, 720.0)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	SilverMenus.alargar(fondo)
	icono = ColorRect.new()
	icono.size = Vector2(300.0, 300.0)
	icono.pivot_offset = icono.size / 2.0
	icono.position = Vector2(640.0, 285.0) - icono.size / 2.0
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icono.material = ShaderMaterial.new()
	icono.material.shader = load(SilverMenus.S + "audifonos.gdshader")
	add_child(icono)
	var es := SilverMenus.es()
	letras = _renglon("Se recomienda usar audífonos" if es else "Headphones recommended", 478.0, 38, Color.WHITE)
	abajo = _renglon("Para escuchar toda la mezcla" if es else "To hear the full mix", 534.0, 20, Color("a6a6a6"))
	_pintar()
	# Mientras se lee, se va cargando la presentacion.
	load("res://mods/vs_silver/menus/presentacion.gd").pedir()


func _renglon(dice: String, y: float, medida: int, color: Color) -> Label:
	var l := SilverMenus.texto(self, dice, Vector2(0.0, y), medida, color)
	l.size = Vector2(1280.0, 50.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _process(delta: float) -> void:
	reloj += delta
	_pintar()
	if reloj >= DURA and not saliendo:
		saliendo = true
		SceneManager.swap_to_file(SilverMenus.TITULO)


## Entra con un pequeno crecimiento y se va a negro.
func _pintar() -> void:
	var entra := smoothstep(0.1, 0.6, reloj)
	var sale := 1.0 - smoothstep(DURA - 0.5, DURA - 0.05, reloj)
	icono.modulate.a = entra * sale
	icono.scale = Vector2.ONE * (0.92 + 0.08 * entra)
	letras.modulate.a = smoothstep(0.35, 0.85, reloj) * sale
	abajo.modulate.a = smoothstep(0.6, 1.1, reloj) * sale


func _unhandled_input(event: InputEvent) -> void:
	var toque: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if toque or (event.is_action_pressed(&"menu_accept") and not event.is_echo()):
		get_viewport().set_input_as_handled()
		reloj = maxf(reloj, DURA - 0.5)
