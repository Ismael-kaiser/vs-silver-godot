extends Node2D
## Pantalla de derrota de VS Silver (port de GameOverSubState de V-Slice con musicSuffix = '-silver').
## Fondo negro, Boyfriend cae (firstDeath) con el sonido de derrota; al acabar la caida queda en bucle
## (deathLoop) y entra la musica. Aceptar: deathConfirm + musica final, a los (largo / 7) s funde a negro
## en 2 s y reinicia la cancion; aceptar otra vez reinicia de inmediato. Cancelar: vuelve al menu.
## Lee FunkinGameOver.character_path / character_position, que RatingManager llena al morir.

const CARPETA := "res://mods/vs_silver/menus/derrota/"
const BF := "res://mods/vs_silver/characters/silver_bf/silver_bf.tscn"
const CAMARA := "res://engine/gameplay/funkin_camera_2d.gd"

## Zoom del escenario (camZoom). Los dos escenarios del mod usan 0.42.
static var zoom_escenario: float = 0.42

var personaje: Character
## Con que pose cae: la del ultimo fallo si la hubo; si no, la del golpe.
var caida: StringName = &"first_death"
var camara: Camera2D
var musica: AudioStreamPlayer
var sonido: AudioStreamPlayer
var negro: ColorRect
var espera: Timer
var empezando: bool = true
var terminando: bool = false
var saliendo: bool = false


func _ready() -> void:
	# Para que los controles tactiles sepan que esta es la derrota (ahi si va el boton de regreso).
	add_to_group(&"derrota_silver")
	# Fondo negro fijo a la pantalla (scrollFactor 0), detras del personaje.
	var atras := CanvasLayer.new()
	atras.layer = -1
	add_child(atras)
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.size = Vector2(1280.0, 720.0)
	atras.add_child(fondo)

	# Velo del fundido final, delante de todo.
	var delante := CanvasLayer.new()
	delante.layer = 10
	add_child(delante)
	negro = ColorRect.new()
	negro.color = Color(0.0, 0.0, 0.0, 0.0)
	negro.size = Vector2(1280.0, 720.0)
	negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	delante.add_child(negro)

	musica = _bocina(&"Music")
	sonido = _bocina(&"SFX")
	espera = Timer.new()
	espera.one_shot = true
	add_child(espera)

	Conductor.reset()
	Conductor.target_audio = musica

	# Como en V-Slice, muere el propio personaje del jugador (first_death / death_loop / death_confirm).
	# Si la ruta recibida no trae esas animaciones (p. ej. el bf_dead del motor), se usa Boyfriend del mod.
	var ruta: String = FunkinGameOver.character_path
	if ResourceLoader.exists(ruta):
		var candidato: Node = load(ruta).instantiate()
		if candidato is Character and candidato.has_anim(&"first_death"):
			personaje = candidato
		else:
			candidato.free()
	if personaje == null:
		personaje = load(BF).instantiate() as Character
	personaje.position = FunkinGameOver.character_position
	personaje.dances = false
	add_child(personaje)

	# La camara sigue al personaje (followLerp 0.02 = 1.2 por segundo) y vuelve al zoom del escenario en 0.5 s.
	var foco: Vector2 = personaje.get_camera_position()
	var sin_partida: bool = FunkinCamera2D.camera_position == Vector2.INF
	camara = Camera2D.new()
	camara.set_script(load(CAMARA))
	camara.bumps = false
	camara.position = foco
	camara.zoom = Vector2.ONE * zoom_escenario
	camara.position_target = foco
	camara.position_lerp_speed = 0.4
	camara.zoom_target = Vector2.ONE * zoom_escenario
	camara.zoom_lerp_speed = 3.07
	if sin_partida:
		camara.persistent_position = false
		camara.persistent_zoom = false
	add_child(camara)
	camara.make_current()

	sonido.stream = load(CARPETA + "loss_sfx.ogg")
	sonido.play()
	personaje.animation_finished.connect(_al_acabar)
	# Sin baile: si no, al acabar la pose de fallo volveria a su reposo normal.
	personaje.dances = false
	if SilverMenus.ultimo_fallo != &"" and personaje.has_anim(SilverMenus.ultimo_fallo):
		caida = SilverMenus.ultimo_fallo
	personaje.play_anim(caida, true)


func _bocina(canal: StringName) -> AudioStreamPlayer:
	var b := AudioStreamPlayer.new()
	b.bus = canal
	add_child(b)
	return b


func _al_acabar(nombre: StringName) -> void:
	if not empezando or terminando or saliendo:
		return
	if nombre != caida:
		return
	empezando = false
	var pista: AudioStream = load(CARPETA + "game_over_silver.ogg")
	if pista is AudioStreamOggVorbis:
		pista.loop = true
	musica.stream = pista
	musica.play()
	personaje.play_anim(&"death_loop", true)


func _unhandled_input(event: InputEvent) -> void:
	if saliendo:
		return
	# Toque o clic en cualquier parte: reintentar (menos sobre el boton de regreso, abajo a la derecha).
	var toque := event as InputEventMouseButton
	var sobre_regreso := toque != null and toque.position.x > get_viewport().get_visible_rect().size.x - 240.0 and toque.position.y > 510.0
	if event.is_action_pressed(&"menu_accept") or (toque != null and toque.pressed and toque.button_index == MOUSE_BUTTON_LEFT and not sobre_regreso):
		_confirmar()
	elif event.is_action_pressed(&"menu_cancel") and not terminando:
		saliendo = true
		musica.stop()
		sonido.stop()
		FunkinCamera2D.reset_persistent_values()
		var salida: String = Game.load_settings[&"exit_scene_path"]
		SceneManager.transition_to_file(SilverMenus.LIBRE if salida.is_empty() else salida)


func _confirmar() -> void:
	if terminando:
		# Aceptar por segunda vez salta el fundido.
		_reiniciar()
		return
	terminando = true
	empezando = false
	sonido.stop()
	var pista: AudioStream = load(CARPETA + "game_over_silver_end.ogg")
	if pista is AudioStreamOggVorbis:
		pista.loop = false
	musica.stream = pista
	musica.play()
	personaje.play_anim(&"death_confirm", true)
	# FADE_TIMER = largo en ms / 7000; luego fundido de 2 s y reinicio.
	espera.timeout.connect(_fundir, CONNECT_ONE_SHOT)
	espera.start(maxf(pista.get_length() / 7.0, 0.01))


func _fundir() -> void:
	var t := create_tween()
	t.tween_property(negro, ^"color:a", 1.0, 2.0)
	t.tween_callback(_reiniciar)


func _reiniciar() -> void:
	if saliendo:
		return
	saliendo = true
	musica.stop()
	var cancion: String = String(Game.load_settings[&"song_name"])
	var carpeta: String = Game.load_settings[&"songs_folder"]
	if cancion.is_empty():
		SceneManager.transition_to_file(SilverMenus.LIBRE)
		return
	SceneManager.transition_to_file(SongLoader.get_scene_path(cancion, carpeta))


# Para Ale: aunque pierda, por ti siempre vuelvo a intentarlo. Isra.
