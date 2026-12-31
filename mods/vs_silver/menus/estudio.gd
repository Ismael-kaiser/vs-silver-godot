extends Node2D
## Menu del Estudio (pedido del usuario): se abre tocando cinco veces el logo del menu principal.
## Dos herramientas: eventos del chart (elige una cancion) y escenarios (elige un escenario).

const NOMBRES := {
	"timeless_duel": "Timeless Duel", "absolution": "Absolution", "sunset": "Sunset",
	"chaotic_zone": "Chaotic Zone", "spatial_power": "Spatial Power", "endless_encore_remix": "Endless Encore Remix",
}
const ESCENARIOS := {"silver_sunset": "Atardecer", "silver_nightfall": "Anochecer"}

var ocupado := false


func _ready() -> void:
	SilverMenus.estudio_eventos = false
	get_tree().paused = false
	SilverMenus.musica_menu()
	var capa := CanvasLayer.new()
	add_child(capa)
	var fondo := ColorRect.new()
	fondo.color = Color("070b14")
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(fondo)
	var raiz := VBoxContainer.new()
	raiz.theme = SilverEstudio.tema()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.offset_left = 60.0
	raiz.offset_right = -60.0
	raiz.offset_top = 40.0
	raiz.offset_bottom = -30.0
	raiz.add_theme_constant_override(&"separation", 14)
	capa.add_child(raiz)
	var titulo := Label.new()
	titulo.text = "ESTUDIO"
	titulo.add_theme_font_size_override(&"font_size", 44)
	titulo.add_theme_color_override(&"font_color", Color("5fe3ff"))
	raiz.add_child(titulo)
	var nota := Label.new()
	nota.text = "Lo que guardes aqui queda en: %s" % SilverEstudio.carpeta("")
	nota.add_theme_color_override(&"font_color", Color(0.7, 0.8, 0.9))
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	raiz.add_child(nota)
	var columnas := HBoxContainer.new()
	columnas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columnas.add_theme_constant_override(&"separation", 40)
	raiz.add_child(columnas)

	var primero: Button = null
	var eventos := _columna(columnas, "EVENTOS DEL CHART", "Elige una cancion: corre sola y abajo sale el panel para poner, mover y borrar eventos.")
	for clave: String in NOMBRES:
		var marca := "  *" if FileAccess.file_exists(SilverEstudio.ruta_eventos(clave)) else ""
		var b := _boton(eventos, NOMBRES[clave] + marca, _abrir_eventos.bind(clave))
		if primero == null:
			primero = b
	var escenarios := _columna(columnas, "ESCENARIOS", "Mueve, escala y esconde las capas del escenario, agrega imagenes y cambia de lugar a los personajes.")
	for clave: String in ESCENARIOS:
		var marca := "  *" if FileAccess.file_exists(SilverEstudio.ruta_escenario(clave)) else ""
		_boton(escenarios, ESCENARIOS[clave] + marca, _abrir_escenario.bind(clave))
	var pie := Label.new()
	pie.text = "*  tiene cambios guardados"
	pie.add_theme_color_override(&"font_color", Color(1.0, 0.86, 0.35))
	raiz.add_child(pie)
	_boton(raiz, "Volver al menu", _volver).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	primero.grab_focus.call_deferred()


func _columna(padre: Control, titulo: String, explica: String) -> VBoxContainer:
	var marco := PanelContainer.new()
	marco.add_theme_stylebox_override(&"panel", SilverEstudio.caja(Color(0.35, 0.85, 1.0, 0.7)))
	marco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	padre.add_child(marco)
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 8)
	marco.add_child(c)
	var t := Label.new()
	t.text = titulo
	t.add_theme_font_size_override(&"font_size", 24)
	c.add_child(t)
	var e := Label.new()
	e.text = explica
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.add_theme_color_override(&"font_color", Color(0.7, 0.8, 0.9))
	c.add_child(e)
	return c


func _boton(padre: Control, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0.0, 46.0)
	b.add_theme_font_size_override(&"font_size", 20)
	b.pressed.connect(accion)
	padre.add_child(b)
	return b


func _abrir_eventos(cancion: String) -> void:
	if ocupado:
		return
	ocupado = true
	MenuSounds.confirm.play()
	SilverMenus.estudio_eventos = true
	Game.load_settings[&"songs_folder"] = SilverMenus.CANCIONES
	Game.load_settings[&"song_name"] = cancion
	Game.load_settings[&"song_difficulty"] = "hard"
	Game.load_settings[&"mode_name"] = "Freeplay"
	Game.load_settings[&"exit_scene_path"] = SilverMenus.ESTUDIO
	Game.load_settings[&"playlist"].clear()
	MenuSounds.music.stop()
	SilverCarga.ir(SongLoader.get_scene_path(cancion, SilverMenus.CANCIONES))


func _abrir_escenario(nombre: String) -> void:
	if ocupado:
		return
	ocupado = true
	MenuSounds.confirm.play()
	SilverEstudio.escenario_elegido = nombre
	SceneManager.swap_to_file(SilverMenus.ESTUDIO_ESCENARIO)


func _volver() -> void:
	if ocupado:
		return
	ocupado = true
	MenuSounds.cancel.play()
	SceneManager.transition_to_file(SilverMenus.PRINCIPAL)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"menu_cancel"):
		_volver()


# Para Ale: con esto se puede crear lo que sea, pero a ti no te cambiaría nada. Isra.
