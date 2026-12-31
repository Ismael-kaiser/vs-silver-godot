extends Node2D
## Free Play oculto (pedido del usuario): se abre con la tecla 9 desde el Free Play (en telefono, tocando al DJ).
## Tiene las tres canciones de «Vs Var Overhaul» (covers/canciones), su musica de muestra y sus records; al salir de una cancion se vuelve aqui.

const C := "res://mods/vs_silver/covers"
const LISTA: Array[Dictionary] = [
	{"id": "greetings", "nombre": "GREETINGS", "rival": "var", "bpm": 100.0, "dificultad": "NORMAL", "muestra": 69.0, "color": Color("6f6a8c"), "alto": 570.0, "x": 985.0},
	{"id": "karmic", "nombre": "KARMIC", "rival": "neu", "bpm": 155.0, "dificultad": "NORMAL", "muestra": 59.0, "color": Color("c95c71"), "alto": 470.0, "x": 960.0},
	{"id": "black_humor", "nombre": "BLACK HUMOR", "rival": "varelt", "bpm": 125.0, "dificultad": "NORMAL", "muestra": 69.4, "color": Color("8e0533"), "alto": 570.0, "x": 985.0},
]
const FONDOS := {"greetings": "castillo/bg.png", "karmic": "castillo/bg.png", "black_humor": "castillo_rojo/vareltBG.png"}
const PASO := 112.0
const ALTO_FILA := 96.0

static var elegido := 0

var t := 0.0
var ocupado := false
var latido := 0.0
var fondos: Array[Node2D] = []
var retratos: Array[AnimatedSprite2D] = []
var sombras: Array[AnimatedSprite2D] = []
var filas: Array[Node2D] = []
var tiras: Array[Polygon2D] = []
var nombres: Array[Label] = []
var datos: Label
var record: Label
var velo: Polygon2D
var filo: Line2D
var muestra: AudioStreamPlayer
var cambio: Tween
var numero := 0


func _ready() -> void:
	get_tree().paused = false
	var lados := SilverMenus.lados()
	SilverMenus.musica_menu()
	MenuSounds.music.stop()
	muestra = AudioStreamPlayer.new()
	muestra.bus = MenuSounds.music.bus
	add_child(muestra)

	var negro := ColorRect.new()
	negro.color = Color("08050a")
	negro.position = Vector2(-lados, 0.0)
	negro.size = Vector2(1280.0 + lados * 2.0, 720.0)
	negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(negro)
	for c: Dictionary in LISTA:
		_armar_fondo(c)
	# Franja inclinada oscura de la izquierda, donde va la lista.
	velo = Polygon2D.new()
	velo.polygon = PackedVector2Array([Vector2(-lados, 0.0), Vector2(690.0, 0.0), Vector2(520.0, 720.0), Vector2(-lados, 720.0)])
	velo.color = Color(0.03, 0.02, 0.04, 0.90)
	add_child(velo)
	filo = Line2D.new()
	filo.points = PackedVector2Array([Vector2(690.0, 0.0), Vector2(520.0, 720.0)])
	filo.width = 5.0
	add_child(filo)

	for c: Dictionary in LISTA:
		_armar_retrato(c)
	SilverMenus.texto(self, "CANCIONES OCULTAS" if SilverMenus.es() else "HIDDEN SONGS", Vector2(56.0 - lados, 48.0), 40, Color.WHITE)
	for i: int in LISTA.size():
		_armar_fila(i)
	record = SilverMenus.texto(self, "", Vector2(56.0 - lados, 528.0), 30, Color.WHITE)
	datos = SilverMenus.texto(self, "", Vector2(56.0 - lados, 574.0), 18, Color(0.78, 0.74, 0.80))
	SilverMenus.texto(self, "ENTER  jugar      ESC  volver" if SilverMenus.es() else "ENTER  play      ESC  back", Vector2(56.0 - lados, 660.0), 16, Color(0.62, 0.58, 0.66))
	_elegir(elegido, false)


func _armar_fondo(c: Dictionary) -> void:
	var s := Sprite2D.new()
	s.texture = load("%s/escenarios/%s" % [C, FONDOS[c["id"]]])
	s.position = Vector2(820.0, 360.0)
	s.scale = Vector2.ONE * (1280.0 + 2.0 * SilverMenus.lados() + 260.0) / s.texture.get_width()
	s.modulate = Color(0.62, 0.58, 0.62, 0.0)
	add_child(s)
	fondos.push_back(s)


func _armar_retrato(c: Dictionary) -> void:
	var hoja: SpriteFrames = load("%s/personajes/%s/sprites.res" % [C, c["rival"]])
	var alto: float = hoja.get_frame_texture(&"idle", 0).get_height()
	for k: int in 2:
		var s := AnimatedSprite2D.new()
		s.sprite_frames = hoja
		s.animation = &"idle"
		s.scale = Vector2.ONE * float(c["alto"]) / alto
		s.position = Vector2(float(c["x"]) + (26.0 if k == 0 else 0.0), 400.0 + (14.0 if k == 0 else 0.0))
		s.modulate = Color(c["color"], 0.0) if k == 0 else Color(1.0, 1.0, 1.0, 0.0)
		add_child(s)
		if k == 0:
			# Silueta de color detras del personaje.
			var m := ShaderMaterial.new()
			m.shader = Shader.new()
			m.shader.code = "shader_type canvas_item;\nvarying vec4 v_tinte;\nvoid vertex() { v_tinte = COLOR; }\nvoid fragment() { COLOR = vec4(v_tinte.rgb, texture(TEXTURE, UV).a * v_tinte.a); }\n"
			s.material = m
			sombras.push_back(s)
		else:
			retratos.push_back(s)


func _armar_fila(i: int) -> void:
	var fila := Node2D.new()
	fila.position = Vector2(-SilverMenus.lados(), 172.0 + PASO * i)
	add_child(fila)
	filas.push_back(fila)
	var tira := Polygon2D.new()
	tira.polygon = PackedVector2Array([Vector2(-20.0, 0.0), Vector2(560.0 - 22.0 * i, 0.0), Vector2(536.0 - 22.0 * i, ALTO_FILA), Vector2(-20.0, ALTO_FILA)])
	fila.add_child(tira)
	tiras.push_back(tira)
	nombres.push_back(SilverMenus.texto(fila, String(LISTA[i]["nombre"]), Vector2(56.0, 24.0), 44, Color.WHITE))


func _puntos() -> int:
	var marca: Dictionary = Highscores.get_score(StringName(LISTA[elegido]["id"]), &"hard")
	return 0 if str(marca.get("score", "N/A")) == "N/A" else int(marca.get("score", 0))


func _elegir(i: int, suena: bool) -> void:
	elegido = posmod(i, LISTA.size())
	if suena:
		MenuSounds.scroll.play()
	var c: Dictionary = LISTA[elegido]
	if cambio:
		cambio.kill()
	cambio = create_tween().set_parallel(true)
	for k: int in LISTA.size():
		var si := k == elegido
		cambio.tween_property(fondos[k], ^"modulate:a", 1.0 if si else 0.0, 0.35)
		cambio.tween_property(retratos[k], ^"modulate:a", 1.0 if si else 0.0, 0.22)
		cambio.tween_property(sombras[k], ^"modulate:a", 0.75 if si else 0.0, 0.22)
		if si:
			retratos[k].position.x = float(c["x"]) + 90.0
			cambio.tween_property(retratos[k], ^"position:x", float(c["x"]), 0.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tiras[k].color = c["color"] if si else Color(1.0, 1.0, 1.0, 0.06)
		nombres[k].modulate = Color.WHITE if si else Color(1.0, 1.0, 1.0, 0.45)
		cambio.tween_property(filas[k], ^"position:x", -SilverMenus.lados() + (24.0 if si else 0.0), 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	filo.default_color = c["color"]
	record.text = ("RECORD  %d" if SilverMenus.es() else "HIGH SCORE  %d") % _puntos()
	datos.text = "%d BPM     %s" % [int(c["bpm"]), c["dificultad"]]
	latido = 0.0
	# Muestra de la cancion, un momento despues de quedarse quieto en ella.
	numero += 1
	var mia := numero
	muestra.stop()
	await get_tree().create_timer(0.35).timeout
	if mia != numero or ocupado or not is_inside_tree():
		return
	muestra.stream = load("%s/canciones/%s/tracks/Inst.ogg" % [C, c["id"]])
	muestra.volume_db = -30.0
	muestra.play(float(c["muestra"]))
	create_tween().tween_property(muestra, ^"volume_db", -4.0, 0.7)


func _jugar() -> void:
	ocupado = true
	MenuSounds.confirm.play()
	create_tween().tween_property(muestra, ^"volume_db", -60.0, 0.7)
	var tw := create_tween().set_loops(6)
	tw.tween_property(tiras[elegido], ^"modulate:a", 0.25, 0.06)
	tw.tween_property(tiras[elegido], ^"modulate:a", 1.0, 0.06)
	Game.load_settings[&"songs_folder"] = SilverMenus.COVERS
	Game.load_settings[&"song_name"] = StringName(LISTA[elegido]["id"])
	Game.load_settings[&"song_difficulty"] = &"hard"
	Game.load_settings[&"mode_name"] = "Freeplay"
	Game.load_settings[&"exit_scene_path"] = SilverMenus.OCULTO
	Game.load_settings[&"playlist"].clear()
	await get_tree().create_timer(0.9).timeout
	SilverCarga.ir(SongLoader.get_scene_path(String(LISTA[elegido]["id"]), SilverMenus.COVERS))


func _volver() -> void:
	ocupado = true
	MenuSounds.cancel.play()
	muestra.stop()
	Game.load_settings[&"songs_folder"] = SilverMenus.CANCIONES
	SilverMenus.musica_menu()
	SceneManager.transition_to_file(SilverMenus.LIBRE)


func _unhandled_input(event: InputEvent) -> void:
	if ocupado or t < 0.3:
		return
	if event.is_action_pressed(&"menu_up"):
		_elegir(elegido - 1, true)
	elif event.is_action_pressed(&"menu_down"):
		_elegir(elegido + 1, true)
	elif event.is_action_pressed(&"menu_accept"):
		_jugar()
	elif event.is_action_pressed(&"menu_cancel"):
		_volver()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var punto: Vector2 = make_input_local(event).position
		for k: int in filas.size():
			if Rect2(filas[k].position, Vector2(560.0, ALTO_FILA)).has_point(punto):
				if k == elegido:
					_jugar()
				else:
					_elegir(k, true)
				return


func _process(delta: float) -> void:
	t += delta
	latido -= delta
	var c: Dictionary = LISTA[elegido]
	if latido <= 0.0:
		# Su reposo cada dos pulsos.
		latido = 120.0 / float(c["bpm"])
		for s: AnimatedSprite2D in [retratos[elegido], sombras[elegido]]:
			s.play(&"idle")
			s.frame = 0
	fondos[elegido].position = Vector2(820.0 + 26.0 * sin(t * 0.23), 360.0 + 10.0 * sin(t * 0.31))
	sombras[elegido].position.x = retratos[elegido].position.x + 26.0
