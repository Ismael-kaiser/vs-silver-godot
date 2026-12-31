@tool
extends EditorDebuggerPlugin
## Pasa los avisos entre la linea de tiempo del editor y el juego que corre al centro.

signal empezo

var linea: Control


func _has_capture(cual: String) -> bool:
	return cual == "silver"


func _capture(mensaje: String, datos: Array, sesion: int) -> bool:
	linea.llega(mensaje.trim_prefix("silver:"), datos, get_session(sesion))
	return true


func _setup_session(sesion: int) -> void:
	var s := get_session(sesion)
	s.started.connect(func() -> void: empezo.emit())
	s.stopped.connect(linea.se_apago)
