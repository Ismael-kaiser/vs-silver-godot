class_name SilverCursor
extends Node
## Cursor rombo de VS Silver (port de cursor-silver.hxc): el rombo normal en los menus, el rombo de boton al pasar
## sobre algo que se puede pulsar, y escondido durante las canciones.

const NORMAL := "res://mods/vs_silver/menus/cursor/rombo.png"
const BOTON := "res://mods/vs_silver/menus/cursor/rombo_boton.png"

## Los menus lo ponen en verdadero mientras el raton esta sobre algo que se puede pulsar.
static var sobre_boton: bool = false

var puesto: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.is_touchscreen_available() and OS.has_feature("mobile"):
		set_process(false)


func _process(_delta: float) -> void:
	# Dentro del editor de Godot el raton tambien maneja la linea de tiempo: ahi nunca se esconde.
	if Engine.is_embedded_in_editor():
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	var en_cancion := is_instance_valid(Game.instance) and Game.instance.process_mode != Node.PROCESS_MODE_DISABLED
	var modo := Input.MOUSE_MODE_HIDDEN if en_cancion else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != modo:
		Input.mouse_mode = modo
	if en_cancion:
		sobre_boton = false
		return
	var quiere := 1 if sobre_boton else 0
	if quiere != puesto:
		puesto = quiere
		Input.set_custom_mouse_cursor(load(BOTON if quiere == 1 else NORMAL), Input.CURSOR_ARROW, Vector2(8.0 if quiere == 1 else 0.0, 0.0))
