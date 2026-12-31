@tool
extends EditorPlugin
## Boton «Compilar y abrir» (pedido del usuario): guarda lo que este abierto, compila la app de Mac de verdad
## (la misma que se entrega) y la abre en su propia ventana, aparte del Play de Godot, que sigue igual.
## «Abrir app» abre la ultima compilada sin volver a compilar. Mientras compila el editor se puede seguir usando.

const PLANTILLA := "macOS"
const SALIDA := "../VS Silver.app"
const LINEAS := "res://mods/vs_silver/vista/"

var caja: HBoxContainer
## Linea de tiempo de vidrio (linea_panel.gd), en la parte de abajo del editor.
var linea: Control
## La linea solo esta abajo en las escenas de las canciones.
var linea_puesta := true
var puente: EditorDebuggerPlugin
var boton: Button
var boton_abrir: Button
var compilador: int = -1
var juego: int = -1
var inicio: int = 0
var marca_antes: int = 0


func _enter_tree() -> void:
	# Al importar o compilar no hay ventana: el panel no tiene nada que hacer (y encendia el juego).
	if DisplayServer.get_name() == "headless":
		return
	caja = HBoxContainer.new()
	# Siempre a la mano: abre la linea de tiempo de una cancion aunque se hayan cerrado todas las pestanas.
	var canciones := MenuButton.new()
	canciones.text = "Compositor"
	canciones.flat = false
	canciones.tooltip_text = "Abre una canción en el Compositor: su línea de tiempo, sus efectos, su mezcla y su chart."
	for archivo: String in DirAccess.get_files_at(LINEAS):
		if archivo.begins_with("linea_") and archivo.get_extension() == "tscn":
			canciones.get_popup().add_item(archivo.get_basename().trim_prefix("linea_").capitalize())
			canciones.get_popup().set_item_metadata(-1, LINEAS + archivo)
	canciones.get_popup().index_pressed.connect(func(i: int) -> void:
		_abrir_linea(canciones.get_popup().get_item_metadata(i)))
	caja.add_child(canciones)
	boton = Button.new()
	boton.text = "Compilar y abrir"
	boton.tooltip_text = "Guarda, compila la app de Mac y la abre en su propia ventana (tarda uno o dos minutos)."
	boton.pressed.connect(_compilar)
	caja.add_child(boton)
	boton_abrir = Button.new()
	boton_abrir.text = "Abrir app"
	boton_abrir.tooltip_text = "Abre la ultima app compilada, sin volver a compilar."
	boton_abrir.pressed.connect(_abrir)
	caja.add_child(boton_abrir)
	add_control_to_container(EditorPlugin.CONTAINER_TOOLBAR, caja)
	linea = load("res://addons/silver_app/linea_panel.gd").new()
	linea.plugin = self
	add_control_to_bottom_panel(linea, "Compositor")
	# El juego corre fijo al centro del editor, no en una ventana flotante (Godot lo lee al abrir el proyecto).
	EditorInterface.get_editor_settings().set_project_metadata("game_view", "make_floating_on_play", false)
	puente = load("res://addons/silver_app/puente.gd").new()
	puente.linea = linea
	puente.empezo.connect(_empezo_juego)
	add_debugger_plugin(puente)
	scene_changed.connect(_cambio_escena)
	_cambio_escena.call_deferred(EditorInterface.get_edited_scene_root())
	set_process(false)


## Cmd+S guarda tambien los efectos cambiados en la linea de tiempo.
func _save_external_data() -> void:
	linea.guardar()


## El editor abre «Salida» al jugar: se regresa a la linea de tiempo.
func _empezo_juego() -> void:
	if linea.es_linea(EditorInterface.get_edited_scene_root()):
		make_bottom_panel_item_visible(linea)
		for i: int in 5:
			await get_tree().process_frame
		make_bottom_panel_item_visible(linea)


func _abrir_linea(ruta: String) -> void:
	var raiz := EditorInterface.get_edited_scene_root()
	if raiz and raiz.scene_file_path == ruta:
		_cambio_escena(raiz)
	else:
		EditorInterface.open_scene_from_path(ruta)


func _cambio_escena(raiz: Node) -> void:
	# El juego del centro es de la cancion que estaba abierta: se apaga y se enciende con la nueva.
	# Tambien si apenas estaba cargando: si no, la cancion vieja se quedaba al centro de la nueva.
	var otra: bool = not is_instance_valid(linea.raiz) or raiz != linea.raiz
	if otra and (linea.vivo or EditorInterface.get_playing_scene().begins_with(LINEAS + "linea_")):
		EditorInterface.stop_playing_scene()
	if linea.es_linea(raiz) and not linea_puesta:
		add_control_to_bottom_panel(linea, "Compositor")
		linea_puesta = true
	linea.abrir(raiz)
	if not linea.es_linea(raiz):
		linea.ver_chart(false)
		if linea_puesta:
			linea_puesta = false
			hide_bottom_panel()
			remove_control_from_bottom_panel(linea)
		return
	# Godot vuelve a elegir el nodo «Tiempo» y abre su panel de Animacion: se espera a que acabe.
	for i: int in 10:
		await get_tree().process_frame
	if not linea_puesta or EditorInterface.get_edited_scene_root() != raiz:
		return
	EditorInterface.get_selection().clear()
	EditorInterface.edit_node(raiz)
	make_bottom_panel_item_visible(linea)
	linea.encender()


func _exit_tree() -> void:
	if puente:
		remove_debugger_plugin(puente)
	if linea:
		linea.ver_chart(false)
		linea.acople.queue_free()
		if linea_puesta:
			remove_control_from_bottom_panel(linea)
		linea.queue_free()
	if caja:
		remove_control_from_container(EditorPlugin.CONTAINER_TOOLBAR, caja)
		caja.queue_free()


func _ruta_app() -> String:
	return ProjectSettings.globalize_path("res://").path_join(SALIDA).simplify_path()


## Fecha del paquete de la app (cambia cada vez que se compila bien).
func _marca() -> int:
	var recursos := _ruta_app().path_join("Contents/Resources")
	var dir := DirAccess.open(recursos)
	if dir == null:
		return 0
	for archivo: String in dir.get_files():
		if archivo.get_extension() == "pck":
			return FileAccess.get_modified_time(recursos.path_join(archivo))
	return 0


func _compilar() -> void:
	if compilador > 0:
		return
	if OS.get_name() != "macOS":
		push_warning("VS Silver: este boton compila la app de Mac; en este sistema usa Proyecto > Exportar.")
		return
	EditorInterface.save_all_scenes()
	marca_antes = _marca()
	inicio = Time.get_ticks_msec()
	compilador = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--export-release", PLANTILLA, _ruta_app()])
	if compilador <= 0:
		push_error("VS Silver: no se pudo empezar a compilar.")
		return
	boton.disabled = true
	print("VS Silver: compilando la app en ", _ruta_app())
	set_process(true)


func _process(_delta: float) -> void:
	if compilador <= 0:
		return
	var segundos := (Time.get_ticks_msec() - inicio) / 1000
	if OS.is_process_running(compilador):
		boton.text = "Compilando... %d s" % segundos
		return
	compilador = -1
	set_process(false)
	boton.text = "Compilar y abrir"
	boton.disabled = false
	if _marca() <= marca_antes:
		push_error("VS Silver: la compilacion no dejo una app nueva. Revisa Proyecto > Exportar > macOS.")
		return
	print("VS Silver: app lista en %d s." % segundos)
	_abrir()


func _abrir() -> void:
	var carpeta := _ruta_app().path_join("Contents/MacOS")
	var dir := DirAccess.open(carpeta)
	if dir == null or dir.get_files().is_empty():
		push_warning("VS Silver: todavia no hay app compilada. Usa «Compilar y abrir».")
		return
	# Si la app abierta desde aqui sigue viva, se cierra para no dejar dos.
	if juego > 0 and OS.is_process_running(juego):
		OS.kill(juego)
	juego = OS.create_process(carpeta.path_join(dir.get_files()[0]), [])
