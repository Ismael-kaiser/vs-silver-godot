extends Node
## Solo cuando la cancion corre desde el editor (--linea-viva): la linea de tiempo del editor
## (addons/silver_app/linea_panel.gd) maneja este juego por el depurador. Aqui se salta de segundo, se toca, se
## pausa y se cambian al vuelo los puntos y los efectos, para ver la cancion de verdad mientras se edita.

var listo: bool = false
var tocando: bool = false
var sonido: bool = true
var destino: float = -1.0
var ocupado: bool = false
var guion: Node
var gestor: EventManager
## Ayudas para el oido (se prenden en el Compositor): lo que ha de sonar, [segundo, sonido], en orden.
var golpes: bool = false
var metronomo: Array = []
var suenan: Array = []
var sigue: int = 0
var bocinas: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.set_bus_mute(0, true)
	EngineDebugger.register_message_capture(&"silver", _recibe)
	# El motor pausa al perder el foco: aqui el foco lo tiene la linea de tiempo.
	for s: Signal in [get_window().focus_entered, get_window().focus_exited]:
		for c: Dictionary in s.get_connections():
			if (c["callable"] as Callable).get_object() == Global:
				s.disconnect(c["callable"])
	# Si el editor se cierra o truena, este juego no se queda vivo (ni sonando) por su cuenta.
	var args := OS.get_cmdline_args()
	var editor := int(args[args.find("--editor-pid") + 1]) if args.has("--editor-pid") else 0
	if editor > 0:
		var vigia := Timer.new()
		vigia.wait_time = 1.0
		vigia.autostart = true
		vigia.timeout.connect(func() -> void:
			if not OS.is_process_running(editor):
				get_tree().quit())
		add_child(vigia)
	print("VISTA pantalla=%s ventana=%s" % [DisplayServer.get_name(), get_window().size])


func _exit_tree() -> void:
	EngineDebugger.unregister_message_capture(&"silver")


func _recibe(que: String, datos: Array) -> bool:
	match que:
		"ir":
			destino = datos[0]
		"tocar":
			destino = datos[0]
			tocando = true
		"pausa":
			tocando = false
			destino = datos[0]
		"sonido":
			sonido = datos[0]
			AudioServer.set_bus_mute(0, not (sonido and tocando))
		"linea":
			_poner_linea(datos[0])
		"eventos":
			_poner_eventos(datos[0])
		"notas":
			_poner_notas(datos[0], datos[1])
		"mezcla":
			if guion:
				guion.mezcla.usar(datos[0])
		"oido":
			golpes = datos[0]
			metronomo = []
			for i: int in datos[1].size():
				metronomo.push_back([datos[1][i], "metronome-1" if datos[2][i] else "metronome-2"])
			_armar_oido()
		"arbol":
			var lista: Array = []
			if is_instance_valid(Game.instance):
				_anotar(Game.instance, 0, lista)
			EngineDebugger.send_message("silver:arbol", [lista, _papeles()])
		_:
			return false
	return true


func _process(_delta: float) -> void:
	if not is_instance_valid(Game.instance) or not is_instance_valid(Conductor.instance) or ocupado:
		return
	if not listo:
		for n: Node in Game.instance.find_children("*", "", true, false):
			if n is EventManager:
				gestor = n
			elif n.has_method(&"recargar_eventos"):
				guion = n
		if guion == null or gestor == null or not is_instance_valid(guion.camera) or Game.instance.chart == null:
			return
		listo = true
		get_tree().paused = true
		EngineDebugger.send_message("silver:listo", [])
		return
	if destino >= 0.0:
		_ir()
	elif tocando:
		_ayudar_oido()
		var ahora: float = Conductor.instance.time
		# Al final se detiene en vez de salir a los menus.
		if ahora >= Conductor.instance.target_length - 0.4:
			tocando = false
			get_tree().paused = true
			EngineDebugger.send_message("silver:fin", [])
		else:
			var bus := AudioServer.get_bus_index(&"Music")
			EngineDebugger.send_message("silver:ahora", [ahora, AudioServer.get_bus_peak_volume_left_db(bus, 0), AudioServer.get_bus_peak_volume_right_db(bus, 0)])


## Salta a un segundo dejando todo como estaria si la cancion hubiera llegado sola hasta ahi.
func _ir() -> void:
	ocupado = true
	var a := clampf(destino, 0.0, maxf(1.0, Conductor.instance.target_length - 0.6) if Game.instance.song_started else 9999.0)
	destino = -1.0
	AudioServer.set_bus_mute(0, true)
	get_tree().paused = false
	# El reloj va callado mientras brinca: si no, todos los pulsos saltados laten juntos.
	Conductor.instance.set_block_signals(true)
	Game.instance.skip_to(a)
	# El audio tarda unos cuadros en brincar y mientras tanto el reloj lee el segundo viejo:
	# se espera a que lleve dos cuadros seguidos en el nuevo antes de acomodar lo demas.
	var bien := 0
	for i: int in 90:
		await get_tree().process_frame
		bien = bien + 1 if absf(Conductor.raw_time - a) < 0.3 else 0
		if bien >= 2:
			break
	Conductor.instance.set_block_signals(false)
	_reponer_notas(a)
	_reponer_eventos(a)
	for i: int in 3:
		await get_tree().process_frame
		_soltar_camara()
	if tocando:
		_acomodar_oido()
		AudioServer.set_bus_mute(0, not sonido)
	else:
		get_tree().paused = true
	ocupado = false


## Un golpe por nota (agudo Boyfriend, grave Silver) y el metronomo, con los sonidos del editor de charts del FNF base.
func _armar_oido() -> void:
	if bocinas.is_empty():
		for cual: String in ["hitsound-player", "hitsound-opponent", "metronome-1", "metronome-2"]:
			var s := AudioStreamPlayer.new()
			s.stream = load("res://addons/silver_app/sonidos/%s.ogg" % cual)
			s.volume_db = -6.0
			s.max_polyphony = 8
			add_child(s)
			bocinas[cual] = s
	suenan = metronomo.duplicate()
	if golpes and Game.instance.chart != null:
		for lado: StringName in [&"player", &"opponent"]:
			for n: NoteData in Game.instance.chart.strumlines[lado].notes:
				suenan.push_back([n.time, "hitsound-" + lado])
	suenan.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_acomodar_oido()


func _acomodar_oido() -> void:
	sigue = suenan.bsearch_custom(Conductor.raw_time - 0.03, func(a: Array, t: float) -> bool: return a[0] < t)


## Un sonido arranca con la siguiente tanda de audio, justo donde va la musica: se mandan los que caen mas cerca de esa
## tanda que de la que sigue. Se lee de la pista y no del reloj del motor, que va suavizado y se despega unos milisegundos.
func _ayudar_oido() -> void:
	var musica: AudioStreamPlayer = Conductor.target_audio
	if not is_instance_valid(musica) or not musica.playing:
		return
	var hasta := musica.get_playback_position() + (AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()) * 0.5
	while sigue < suenan.size() and suenan[sigue][0] <= hasta:
		bocinas[suenan[sigue][1]].play()
		sigue += 1


## Las notas de adelante vuelven a salir (tambien al regresar) y las que suenan justo ahi se cantan.
func _reponer_notas(a: float) -> void:
	for clave: StringName in Game.instance.strumlines:
		var m: StrumlineManager = Game.instance.strumlines[clave]
		if not is_instance_valid(m):
			continue
		m.cpu = true
		m.notes_index = m.notes.size()
		for i: int in range(m.notes.size() - 1, -1, -1):
			var n := m.notes[i]
			if n.time + n.length < a - 0.25:
				break
			n.state = NoteData.NoteState.ALIVE
			m.notes_index = i
	for n: Node in Game.instance.find_children("*", "", true, false):
		if n is Strumline2D and n.parent:
			var s := n as Strumline2D
			for r: Receptor2D in s.receptors:
				for nota: Note2D in r.notes:
					if is_instance_valid(nota):
						s._release(nota)
				r.notes.clear()
			s.notes_have_spawned.fill(false)
			s._spawning_index = s.parent.notes_index


## Los efectos salen solos del segundo; la camara y el acercamiento toman su ultimo aviso.
func _reponer_eventos(a: float) -> void:
	var ultimos: Dictionary = {}
	gestor.events_index = 0
	while gestor.events_index < gestor.events.size() and gestor.events[gestor.events_index].time < a - 0.02:
		var e := gestor.events[gestor.events_index]
		if String(e.name).to_lower().begins_with("camera"):
			ultimos[String(e.name).to_lower()] = e
		gestor.events_index += 1
	for e: EventData in ultimos.values():
		gestor.event_hit.emit(e)


func _soltar_camara() -> void:
	var c: FunkinCamera2D = guion.camera
	for t: Tween in [c.zoom_event_tween, c.pan_event_tween]:
		if t and t.is_valid():
			t.custom_step(60.0)
	c.position = c.position_target
	c.zoom = c.zoom_target
	if guion.hud is Control:
		guion.hud.scale = Vector2.ONE


## Para la vista «Nodos» del editor: [hondo, nombre, clase, guion, archivo de escena, ruta dentro de el, animaciones, su numero].
func _anotar(n: Node, hondo: int, lista: Array) -> void:
	if lista.size() >= 900 or n is Note2D or n == self:
		return
	var guion: Script = n.get_script()
	var archivo := n.scene_file_path
	var ruta := "."
	if archivo.is_empty() and n.owner != null:
		archivo = n.owner.scene_file_path
		ruta = String(n.owner.get_path_to(n))
	var animaciones := PackedStringArray()
	if n is AnimationPlayer:
		animaciones = (n as AnimationPlayer).get_animation_list()
	elif n is AnimatedSprite2D and (n as AnimatedSprite2D).sprite_frames:
		animaciones = (n as AnimatedSprite2D).sprite_frames.get_animation_names()
	lista.push_back([hondo, String(n.name), n.get_class(), guion.resource_path if guion else "", archivo, ruta, animaciones, n.get_instance_id()])
	if hondo < 9:
		var hijos := n.get_children()
		for i: int in mini(hijos.size(), 60):
			_anotar(hijos[i], hondo + 1, lista)


## Que nodo es cada parte de la cancion, para el clic derecho en una pista del editor.
func _papeles() -> Dictionary:
	var r: Dictionary = {}
	if guion == null:
		return r
	var partes := {
		"musica": Game.instance.song_player, "camara": guion.camera, "silver": guion.opponent, "bf": guion.player,
		"gf": guion.spectator, "escenario": guion.stage, "interfaz": guion.hud,
		"flechas_silver": guion._linea(0), "flechas_bf": guion._linea(1), "imagenes": guion.imagenes,
	}
	for n: Node in Game.instance.find_children("*", "CanvasItem", true, false):
		if guion.material_filtro != null and (n as CanvasItem).material == guion.material_filtro:
			partes["filtro"] = n
	for clave: String in partes:
		if is_instance_valid(partes[clave]):
			r[clave] = partes[clave].get_instance_id()
	return r


func _poner_linea(llaves: Dictionary) -> void:
	if guion == null:
		return
	var linea: SilverLinea = guion.linea_tiempo
	# Lo que la linea habia dejado puesto vuelve a como estaba.
	if linea.mio.has(&"oscuro"):
		guion.material_filtro.set_shader_parameter(&"u_negro", linea.mio[&"oscuro"][0])
	if linea.mio.has(&"interfaz"):
		guion.hud.modulate.a = linea.mio[&"interfaz"][0]
	linea.mio.clear()
	var a := Animation.new()
	a.length = 3600.0
	for nombre: String in llaves:
		if (llaves[nombre] as Array).is_empty():
			continue
		var i := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(i, NodePath(".:" + nombre))
		for l: Array in llaves[nombre]:
			a.track_insert_key(i, l[0], l[1], l[2])
	linea.animacion = a
	linea.numeros = SilverLinea.leer(a)


## El chart que se esta editando: [[milisegundo, carril, largo, tipo], ...].
func _poner_notas(lista: Array, velocidad: float) -> void:
	if guion == null:
		return
	var juego := Game.instance
	for lado: StringName in [&"player", &"opponent"]:
		var suyas: Array[NoteData] = []
		for n: Array in lista:
			if (n[1] < 4) == (lado == &"player"):
				var dato := NoteData.new()
				dato.time = n[0] / 1000.0
				dato.beat = Conductor.get_beat_at_time(dato.time, juego.chart.timing_changes)
				dato.direction = int(n[1]) % 4
				dato.length = n[2] / 1000.0
				dato.type = StringName(n[3]) if n[3] != "" else &"default"
				dato.strumline = lado
				suyas.push_back(dato)
		juego.chart.strumlines[lado].notes = suyas
		juego.strumlines[lado].clear_notes()
		juego.strumlines[lado].load_notes(suyas)
	var antes := juego.chart.scroll_speed
	if not is_equal_approx(antes, velocidad):
		juego.scroll_speed *= velocidad / antes
		juego.chart.scroll_speed = velocidad
		for i: int in 2:
			guion.base_velocidad[i] = juego.scroll_speed
	guion._buscar_silencios()
	guion.mezcla.turnar()
	_reponer_notas(Conductor.instance.time)
	_armar_oido()


func _poner_eventos(lista: Array) -> void:
	if guion == null:
		return
	SilverEstudio.poner_eventos(Game.instance.chart, lista)
	guion.recargar_eventos()
