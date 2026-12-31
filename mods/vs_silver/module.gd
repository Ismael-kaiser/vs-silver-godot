extends Node
## Entrada del mod VS Silver the Hedgehog para Funkin' Godot.
## Argumentos de prueba (van despues de "--"):
##   --cancion=sunset --dificultad=hard   entra directo a una cancion
##   --bot                                 el jugador toca solo
##   --menu=principal --foto=/ruta.jpg --espera=2   abre un menu, guarda una captura y cierra
##   --toques                              muestra los botones tactiles del telefono en la computadora
## F3 muestra u oculta el monitor de rendimiento (herramientas/monitor.gd).

const CANCIONES := "res://mods/vs_silver/songs"
const MENU := "res://mods/vs_silver/menus/aviso.tscn"
const LIBRE := "res://mods/vs_silver/menus/libre.tscn"


## Modo gama baja: `user://motor.cfg` (lo escribe Configuracion) hace que el juego arranque con OpenGL.
## Si un arranque con ese modo no llega a los menus, el siguiente vuelve solo al motor grafico normal.
func _vigilar_motor_grafico() -> void:
	if not FileAccess.file_exists("user://motor.cfg"):
		return
	if FileAccess.file_exists("user://motor.arrancando"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://motor.cfg"))
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://motor.arrancando"))
		return
	FileAccess.open("user://motor.arrancando", FileAccess.WRITE).close()
	await get_tree().create_timer(4.0).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://motor.arrancando"))


func _ready() -> void:
	get_window().title = "VS Silver the Hedgehog"
	ModSwitcher.current_module = "vs_silver"
	Game.load_settings[&"songs_folder"] = CANCIONES
	SilverMezcla.poner()
	poner_musica()
	TitleScreen.in_intro = true
	_vigilar_motor_grafico()
	if SilverMenus.args().has("--guardado"):
		add_child((load("res://mods/vs_silver/herramientas/prueba_guardado.gd") as GDScript).new())
		return
	SilverGama.aplicar(get_tree())

	var cancion := ""
	var dificultad := "hard"
	var bot := false
	var menu := MENU
	var foto := ""
	var espera := 2.0
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--cancion="):
			cancion = argumento.trim_prefix("--cancion=")
		elif argumento.begins_with("--dificultad="):
			dificultad = argumento.trim_prefix("--dificultad=")
		elif argumento == "--bot":
			bot = true
		elif argumento.begins_with("--menu="):
			menu = "res://mods/vs_silver/menus/%s.tscn" % argumento.trim_prefix("--menu=")
			TitleScreen.in_intro = false
		elif argumento.begins_with("--foto="):
			foto = argumento.trim_prefix("--foto=")
		elif argumento.begins_with("--espera="):
			espera = float(argumento.trim_prefix("--espera="))

	if not get_tree().root.has_node(^"MonitorSilver"):
		var monitor := CanvasLayer.new()
		monitor.name = "MonitorSilver"
		monitor.set_script(load("res://mods/vs_silver/herramientas/monitor.gd"))
		get_tree().root.add_child.call_deferred(monitor)

	if not get_tree().root.has_node(^"CursorSilver"):
		var cursor := Node.new()
		cursor.name = "CursorSilver"
		cursor.set_script(load("res://mods/vs_silver/herramientas/cursor.gd"))
		get_tree().root.add_child.call_deferred(cursor)

	if not get_tree().root.has_node(^"PantallaSilver"):
		var pantalla := Node.new()
		pantalla.name = "PantallaSilver"
		pantalla.set_script(load("res://mods/vs_silver/herramientas/pantalla.gd"))
		get_tree().root.add_child.call_deferred(pantalla)

	if not get_tree().root.has_node(^"ToquesSilver"):
		var toques := Node.new()
		toques.name = "ToquesSilver"
		toques.set_script(load("res://mods/vs_silver/herramientas/toques.gd"))
		get_tree().root.add_child.call_deferred(toques)

	# Herramienta de notas de efectos: la tecla 9 abre el panel durante una cancion (herramientas/notas.gd).
	if not get_tree().root.has_node(^"NotasSilver"):
		var notas := CanvasLayer.new()
		notas.name = "NotasSilver"
		notas.set_script(load("res://mods/vs_silver/herramientas/notas.gd"))
		get_tree().root.add_child.call_deferred(notas)

	# Estudio de eventos: su panel sale cuando la cancion se abre desde el menu Estudio.
	if not get_tree().root.has_node(^"EstudioEventos"):
		var estudio := CanvasLayer.new()
		estudio.name = "EstudioEventos"
		estudio.set_script(load("res://mods/vs_silver/herramientas/estudio_eventos.gd"))
		get_tree().root.add_child.call_deferred(estudio)

	_poner_volumen()

	# Desde el editor: la linea de tiempo maneja este juego (herramientas/vista_viva.gd).
	if SilverMenus.args().has("--linea-viva") and not get_tree().root.has_node(^"VistaViva"):
		var viva := Node.new()
		viva.name = "VistaViva"
		viva.set_script(load("res://mods/vs_silver/herramientas/vista_viva.gd"))
		get_tree().root.add_child.call_deferred(viva)

	if bot:
		var ayudante := Node.new()
		ayudante.name = "BotDePrueba"
		ayudante.set_script(load("res://mods/vs_silver/herramientas/bot.gd"))
		get_tree().root.add_child.call_deferred(ayudante)

	if cancion.is_empty():
		SceneManager.swap_to_file(menu)
		return

	# Prueba: --cover abre una de las canciones ocultas.
	var carpeta := SilverMenus.COVERS if SilverMenus.args().has("--cover") else CANCIONES
	Game.load_settings[&"songs_folder"] = carpeta
	Game.load_settings[&"song_name"] = StringName(cancion)
	Game.load_settings[&"song_difficulty"] = StringName(dificultad)
	Game.load_settings[&"mode_name"] = "Freeplay"
	Game.load_settings[&"exit_scene_path"] = LIBRE if carpeta == CANCIONES else SilverMenus.OCULTO
	Game.load_settings[&"playlist"].clear()
	# Prueba: --siguiente=chaotic_zone pone esa cancion despues, como en el modo historia.
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--siguiente="):
			Game.load_settings[&"playlist"].push_back({&"name": StringName(argumento.trim_prefix("--siguiente=")), &"difficulty": dificultad})
	# Con --carga pasa por la pantalla de carga, igual que desde los menus.
	if SilverMenus.args().has("--carga"):
		SilverCarga.ir(SongLoader.get_scene_path(cancion, carpeta))
	else:
		SceneManager.swap_to_file(SongLoader.get_scene_path(cancion, carpeta))


## Barra de volumen del motor: tambien responde a las teclas por su simbolo (+, -, 0), no solo por su
## posicion en un teclado en ingles, y queda encima de todas las capas del mod.
func _poner_volumen() -> void:
	# El motor traia el volumen general en 10 %. Las versiones compiladas arrancan en 80 %; quien se quedo
	# con aquel 10 % sin haberlo tocado sube una sola vez (lo que cada quien eligio despues no se cambia).
	if SilverMenus.datos().get_value("opciones", "volumen_alto_puesto", false) != true:
		SilverMenus.guardar("opciones", "volumen_alto_puesto", true)
		var buses: Dictionary = SaveData.get_save_value(&"core", "volume", {})
		if is_equal_approx(float(buses.get("Master", 0.8)), 0.1):
			buses["Master"] = 0.8
			SaveData.set_save_value(&"core", "volume", buses)
			AudioServer.set_bus_volume_db(0, linear_to_db(0.8))
	var teclas := {&"volume_up": [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD], &"volume_down": [KEY_MINUS, KEY_KP_SUBTRACT], &"volume_mute": [KEY_0, KEY_KP_0]}
	for accion: StringName in teclas:
		if not InputMap.has_action(accion):
			continue
		for codigo: int in teclas[accion]:
			var ya := false
			for e: InputEvent in InputMap.action_get_events(accion):
				if e is InputEventKey and (e as InputEventKey).keycode == codigo:
					ya = true
			if not ya:
				var tecla := InputEventKey.new()
				tecla.keycode = codigo
				InputMap.action_add_event(accion, tecla)
	var bandeja := get_tree().root.get_node_or_null(^"SoundTray")
	if bandeja is CanvasLayer:
		(bandeja as CanvasLayer).layer = 128


## Musica y sonidos de los menus del mod. La musica suena en bucle.
static func poner_musica() -> void:
	var carpeta := "res://mods/vs_silver/menus/musica"
	var musica: AudioStream = load(carpeta + "/menu.ogg")
	if musica is AudioStreamOggVorbis:
		musica.loop = true
	if MenuSounds.music.stream != musica:
		MenuSounds.music.stream = musica
	MenuSounds.scroll.stream = load(carpeta + "/mover.ogg")
	MenuSounds.confirm.stream = load(carpeta + "/confirmar.ogg")
	MenuSounds.cancel.stream = load(carpeta + "/cancelar.ogg")
