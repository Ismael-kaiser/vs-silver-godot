extends Node2D
## Creditos de VS Silver en cuadricula (port de creditos-silver.hxc): tres columnas con retrato, nombre y lo que hizo;
## la elegida lleva un marco celeste y abajo se lee todo lo que hizo. La ultima casilla es The Funkin' Crew:
## con ENTER (o tocandola otra vez) salen los creditos originales del motor.

const D := "res://mods/vs_silver/menus/creditos/"
const TOTAL := 16
## Dibujo de cada casilla: Hanako (15) va con los artistas; Jeyzel Arts (12), cherrythecool (13) y Godot (14)
## van antes de The Funkin' Crew (11).
const ORDEN: Array[int] = [0, 1, 2, 3, 15, 4, 5, 6, 7, 8, 9, 10, 12, 13, 14, 11]
const COLUMNAS := 3

var celdas: Array[Sprite2D] = []
var marco: Sprite2D
var barra: Sprite2D
var sufijo: String = ""
var elegido: int = 0
var t: float = 0.0
var saliendo: bool = false


func _pieza(nombre: String, lugar: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(D + nombre.replace("-", "_") + ".png")
	s.centered = false
	s.position = lugar
	add_child(s)
	return s


static func _lugar(k: int) -> Vector2:
	return Vector2(94.0 + (k % COLUMNAS) * 370.0, 126.0 + (k / COLUMNAS) * 84.0)


func _ready() -> void:
	SilverMenus.musica_menu()
	sufijo = "-es" if SilverMenus.es() else ""
	SilverMenus.cubrir(_pieza("fondo" + sufijo, Vector2.ZERO), true)
	marco = _pieza("marco", Vector2.ZERO)
	for k: int in TOTAL:
		var c := _pieza("celda-%d%s" % [ORDEN[k], sufijo], _lugar(k) + Vector2(0.0, 30.0))
		c.modulate.a = 0.0
		var tw := create_tween().set_parallel()
		tw.tween_property(c, ^"modulate:a", 1.0, 0.35).set_delay(0.05 + 0.035 * k)
		tw.tween_property(c, ^"position:y", _lugar(k).y, 0.35).set_delay(0.05 + 0.035 * k).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		celdas.push_back(c)
	barra = _pieza("largo-0" + sufijo, Vector2(170.0, 642.0))
	_elegir(0, false)


func _elegir(k: int, sonido: bool) -> void:
	elegido = posmod(k, TOTAL)
	marco.position = _lugar(elegido) - Vector2(28.0, 20.0)
	barra.texture = load(D + ("largo-%d%s" % [ORDEN[elegido], sufijo]).replace("-", "_") + ".png")
	if sonido:
		MenuSounds.scroll.play()


func _originales() -> void:
	saliendo = true
	MenuSounds.confirm.play()
	SceneManager.transition_to_file(SilverMenus.CREDITOS_MOTOR)


func _unhandled_input(event: InputEvent) -> void:
	if saliendo:
		return
	if event.is_action_pressed(&"menu_left"):
		_elegir(elegido - 1, true)
	elif event.is_action_pressed(&"menu_right"):
		_elegir(elegido + 1, true)
	elif event.is_action_pressed(&"menu_up"):
		_elegir(elegido - COLUMNAS, true)
	elif event.is_action_pressed(&"menu_down"):
		_elegir(elegido + COLUMNAS, true)
	elif event.is_action_pressed(&"menu_cancel"):
		saliendo = true
		MenuSounds.cancel.play()
		SceneManager.transition_to_file(SilverMenus.PRINCIPAL)
	elif event.is_action_pressed(&"menu_accept") and elegido == TOTAL - 1:
		_originales()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var punto: Vector2 = make_input_local(event).position
		for k: int in TOTAL:
			if SilverMenus.dentro(celdas[k], punto):
				if k == elegido and k == TOTAL - 1:
					_originales()
				elif k != elegido:
					_elegir(k, true)
				return


func _process(delta: float) -> void:
	t += delta
	# El marco respira un poco.
	marco.modulate.a = 0.85 + 0.15 * sin(t * 3.0)


# Para Ale: aquí van los créditos de todos. El de mi felicidad es tuyo. Isra.
