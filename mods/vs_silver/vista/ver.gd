extends Node
## Vista en vivo desde el editor: abre vista/ver.tscn, elige en el Inspector y pulsa «Ejecutar escena actual»
## (Cmd+R). Arma los mismos argumentos de prueba que usa module.gd; no cambia nada del juego.

@export_enum("sunset", "chaotic_zone", "spatial_power", "timeless_duel", "absolution", "endless_encore_remix", "menu") var que_ver: String = "sunset"
## Segundo de la cancion donde empieza (solo con «toca solo»).
@export_range(0.0, 300.0, 1.0) var desde_segundo: float = 0.0
@export var toca_solo: bool = true
@export var sin_sonido: bool = false
## Vista de telefono con botones tactiles.
@export var como_telefono: bool = false


func _ready() -> void:
	var lista := PackedStringArray()
	if que_ver != "menu":
		lista.push_back("--cancion=" + que_ver)
		if toca_solo:
			lista.push_back("--bot")
			if desde_segundo > 0.0:
				lista.push_back("--salta=%d" % int(desde_segundo))
	if sin_sonido:
		lista.push_back("--mudo")
	if como_telefono:
		lista.push_back("--movil")
		lista.push_back("--toques")
	lista.append_array(OS.get_cmdline_user_args())
	SilverMenus._args = lista
	SilverMenus._args_listos = true
	get_tree().change_scene_to_file.call_deferred("res://mods/vs_silver/module.tscn")
