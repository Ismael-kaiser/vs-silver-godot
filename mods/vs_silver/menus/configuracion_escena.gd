extends Node2D
## La parte viva de Configuracion: el cielo, quien esta en el escenario y la prueba de lo que se cambia.
## Juego: las flechas corren de verdad (direccion, fondo de carril, destellos) y Boyfriend las canta.
## Video: Silver mueve esferas a los cuadros que se eligieron. Sonido: Girlfriend baila frente a la musica.
## Controles: las cuatro flechas se prenden con tus teclas. Sistema y Volver: Silver hace girar los ajustes. Idioma: saluda.

const COLORES := {"juego": Color("4fdcff"), "video": Color("a58bff"), "sonido": Color("ff62b0"), "controles": Color("ffc545"), "sistema": Color("5dffb4"), "idioma": Color("ff8c52"), "volver": Color("bfeaff")}
const QUIEN := {"juego": "bf", "video": "silver", "sonido": "gf", "controles": "bf", "sistema": "silver", "idioma": "gf", "volver": "silver"}
## Quien es, donde se para, cuanto se agranda y hacia donde mira.
const ELENCO := {
	"silver": ["silver/silver", 1078.0, 1.0, -1.0], "bf": ["silver_bf/silver_bf", 1176.0, 0.88, 1.0], "gf": ["silver_gf/silver_gf", 1080.0, 0.74, 1.0],
}
const PISO := 640.0
## Un pulso de la musica del menu (136 por minuto).
const PULSO := 60.0 / 136.0
const LADOS: Array[String] = ["left", "down", "up", "right"]
const NOTAS: Array[StringName] = [&"note_left", &"note_down", &"note_up", &"note_right"]
const PALETA := [["ff6bff", "b45cff", "3f7bff"], ["5cfff4", "35a8ff", "3d3dff"], ["ffe05c", "ff4a8a", "9a45ff"], ["ffb35c", "ff4a5e", "b0103f"]]
## Lo que cantan las flechas de prueba.
const MELODIA: Array[int] = [0, 2, 1, 3, 0, 1, 3, 2, 0, 0, 3, 2, 1, 2, 3, 1]
const BARRAS := 22
const ESFERAS := 7
const ICONOS: Array[String] = ["cfg-icono-juego", "cfg-icono-video", "cfg-icono-sonido", "cfg-icono-controles", "cfg-icono-idioma"]

var pestana := "juego"
var color: Color = COLORES["juego"]
var t := 0.0
var pulso := 0.0
var compas := 0.0
var golpe_antes := -1
var paso_antes := -1
var abajo := 0.0
var fondo_carril := 0.0
var volumen := 1.0
var saludo := 0.0
var idioma_antes := false
var cielo: ShaderMaterial
var auroras: ShaderMaterial
var lienzo: SubViewport
var atras := Control.new()
var frente := Control.new()
var elenco: Dictionary = {}
var receptores: Array[AnimatedSprite2D] = []
var notas: Array[AnimatedSprite2D] = []
var suelta: Array[float] = [0.0, 0.0, 0.0, 0.0]
var alfa: Dictionary = {}
var halo: GradientTexture2D
var analiza: AudioEffectSpectrumAnalyzer
var espectro: AudioEffectSpectrumAnalyzerInstance
var niveles := PackedFloat32Array()
var cartel: Label
var cuelga := Node2D.new()


func _ready() -> void:
	niveles.resize(BARRAS)
	for clave: String in COLORES:
		alfa[clave] = 0.0
	halo = GradientTexture2D.new()
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.32), Color(1, 1, 1, 0.0)])
	halo.gradient = g
	_armar_cielo()
	for lona: Control in [atras, frente]:
		lona.size = Vector2(1280.0, 720.0)
		lona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atras.draw.connect(_dibujar_atras)
	add_child(atras)
	for quien: String in ELENCO:
		_traer(quien)
	_armar_flechas()
	frente.draw.connect(_dibujar_frente)
	add_child(frente)
	cuelga.skew = 0.24
	add_child(cuelga)
	cartel = SilverMenus.texto(cuelga, "", Vector2(-200.0, -40.0), 58, Color.WHITE)
	cartel.size = Vector2(400.0, 80.0)
	cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel.add_theme_color_override(&"font_shadow_color", Color.BLACK)
	cartel.add_theme_constant_override(&"shadow_offset_x", 4)
	cartel.add_theme_constant_override(&"shadow_offset_y", 4)
	idioma_antes = SilverMenus.es()
	# Oye la musica del menu; se quita al salir para no estorbarle a la mezcla de las canciones.
	analiza = AudioEffectSpectrumAnalyzer.new()
	var canal := AudioServer.get_bus_index(MenuSounds.music.bus)
	AudioServer.add_bus_effect(canal, analiza)
	espectro = AudioServer.get_bus_effect_instance(canal, AudioServer.get_bus_effect_count(canal) - 1)


func _exit_tree() -> void:
	var canal := AudioServer.get_bus_index(MenuSounds.music.bus)
	for i: int in range(AudioServer.get_bus_effect_count(canal) - 1, -1, -1):
		if AudioServer.get_bus_effect(canal, i) == analiza:
			AudioServer.remove_bus_effect(canal, i)


func _armar_cielo() -> void:
	var ligero := SilverMenus.efectos_ligeros()
	lienzo = SubViewport.new()
	lienzo.disable_3d = true
	lienzo.size = Vector2i(256, 128) if ligero else Vector2i(512, 256)
	lienzo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(lienzo)
	var hoja := ColorRect.new()
	hoja.size = lienzo.size
	auroras = ShaderMaterial.new()
	auroras.shader = load(SilverMenus.S + "auroras.gdshader")
	hoja.material = auroras
	lienzo.add_child(hoja)
	var fondo := ColorRect.new()
	fondo.size = Vector2(1280.0, 720.0)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SilverMenus.alargar(fondo)
	cielo = ShaderMaterial.new()
	cielo.shader = load(SilverMenus.S + "config_cielo.gdshader")
	cielo.set_shader_parameter(&"u_auroras", lienzo.get_texture())
	cielo.set_shader_parameter(&"u_aspecto", fondo.size.x / 720.0)
	fondo.material = cielo
	add_child(fondo)


## Un personaje del juego sin su guion (aqui no hay cancion): solo su dibujo y sus animaciones, con su reflejo.
func _traer(quien: String) -> void:
	var d: Array = ELENCO[quien]
	var n: Node2D = (load("res://mods/vs_silver/characters/%s.tscn" % d[0]) as PackedScene).instantiate()
	n.set_script(null)
	var pivote := Node2D.new()
	pivote.position = Vector2(d[1], PISO)
	pivote.scale = Vector2(d[2] * d[3], d[2])
	var dibujo: AnimatedSprite2D = n.get_node(^"Sprite")
	var espejo := AnimatedSprite2D.new()
	espejo.sprite_frames = dibujo.sprite_frames
	espejo.centered = false
	espejo.scale = dibujo.scale * Vector2(1.0, -1.0)
	espejo.modulate = Color(0.75, 0.85, 1.0, 0.16)
	pivote.add_child(espejo)
	pivote.add_child(n)
	add_child(pivote)
	elenco[quien] = {"pivote": pivote, "dibujo": dibujo, "espejo": espejo, "mueve": n.get_node(^"AnimationPlayer"), "k": 0.0, "x": d[1], "hasta": 0.0}


func _armar_flechas() -> void:
	var de_receptor: SpriteFrames = load("res://mods/vs_silver/styles/silver/receptors.res")
	var de_nota: SpriteFrames = load("res://mods/vs_silver/styles/silver/notes.res")
	for i: int in 4:
		receptores.push_back(_flecha(de_receptor, LADOS[i] + " static", i, Vector2(2019.0, 810.0), 1.0))
	for i: int in 12:
		notas.push_back(_flecha(de_nota, "left note", 0, Vector2(311.0, 311.0), 0.0))


func _flecha(hoja: SpriteFrames, anima: String, carril: int, medida: Vector2, modo: float) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = hoja
	s.animation = anima
	var m := ShaderMaterial.new()
	m.shader = load(SilverMenus.S + "nota.gdshader")
	m.set_shader_parameter(&"u_medida", medida)
	m.set_shader_parameter(&"u_modo", modo)
	s.material = m
	_pintar(s, carril)
	add_child(s)
	return s


func _pintar(s: AnimatedSprite2D, carril: int) -> void:
	for i: int in 3:
		var c := Color(PALETA[carril][i])
		(s.material as ShaderMaterial).set_shader_parameter([&"u_arriba", &"u_medio", &"u_abajo"][i], Vector3(c.r, c.g, c.b))


func ir_a(cual: String) -> void:
	if cual == pestana and t > 0.0:
		return
	pestana = cual
	saludo = 0.0
	var quien: String = QUIEN[cual]
	_actua(quien, {"bf": "hey", "gf": "cheer", "silver": "sing_up"}[quien], 0.9)


## Una pose que se queda un momento; luego vuelve a su reposo con la musica.
func _actua(quien: String, anima: String, dura: float) -> void:
	var e: Dictionary = elenco[quien]
	var mueve: AnimationPlayer = e["mueve"]
	if mueve.has_animation(anima):
		mueve.stop()
		mueve.play(anima)
		e["hasta"] = t + dura


func _process(delta: float) -> void:
	t += delta
	compas = MenuSounds.music.get_playback_position() / PULSO if MenuSounds.music.playing else t / PULSO
	pulso *= exp(-delta * 4.5)
	var golpe := int(compas)
	if golpe != golpe_antes:
		golpe_antes = golpe
		pulso = 1.0 if golpe % 4 == 0 else 0.6
		_reposo(golpe)
	color = color.lerp(COLORES[pestana], minf(1.0, delta * 5.0))
	auroras.set_shader_parameter(&"u_tiempo", t * 1.4)
	auroras.set_shader_parameter(&"u_pulso", pulso)
	cielo.set_shader_parameter(&"u_tiempo", t)
	cielo.set_shader_parameter(&"u_pulso", pulso)
	cielo.set_shader_parameter(&"u_color", Vector3(color.r, color.g, color.b))
	for clave: String in alfa:
		alfa[clave] = move_toward(alfa[clave], 1.0 if clave == pestana else 0.0, delta * 4.0)
	_mover_elenco(delta)
	_oir(delta)
	_mover_flechas(delta)
	saludo = minf(1.0, saludo + delta * 1.8)
	if pestana == "idioma" and SilverMenus.es() != idioma_antes:
		idioma_antes = SilverMenus.es()
		saludo = 0.0
		_actua("gf", "cheer", 1.0)
	cartel.text = "¡HOLA!" if SilverMenus.es() else "HELLO!"
	cuelga.position = Vector2(1082.0, 172.0 + 5.0 * sin(t * 2.0))
	var brinca := 1.0 + 0.5 * exp(-saludo * 6.0) * sin(saludo * 16.0) + 0.04 * pulso
	cuelga.scale = Vector2.ONE * brinca * smoothstep(0.0, 0.18, saludo)
	cuelga.modulate.a = alfa["idioma"]
	atras.queue_redraw()
	frente.queue_redraw()


func _reposo(golpe: int) -> void:
	for quien: String in elenco:
		var e: Dictionary = elenco[quien]
		if e["k"] <= 0.0 or t < e["hasta"]:
			continue
		var mueve: AnimationPlayer = e["mueve"]
		if quien == "gf":
			mueve.play("dance_left_happy" if golpe % 2 == 0 else "dance_right_happy")
		elif golpe % 2 == 0:
			mueve.stop()
			mueve.play("idle")


func _mover_elenco(delta: float) -> void:
	for quien: String in elenco:
		var e: Dictionary = elenco[quien]
		var en_escena: bool = QUIEN[pestana] == quien
		e["k"] = move_toward(e["k"], 1.0 if en_escena else 0.0, delta * (2.6 if en_escena else 5.0))
		var pivote: Node2D = e["pivote"]
		pivote.visible = e["k"] > 0.0
		if not pivote.visible:
			continue
		var suave := 1.0 - pow(1.0 - float(e["k"]), 3.0)
		pivote.position.x = float(e["x"]) + 220.0 * (1.0 - suave)
		# Silver flota con sus poderes.
		pivote.position.y = PISO - ((14.0 + 7.0 * sin(t * 1.7)) if quien == "silver" else 0.0)
		pivote.modulate.a = minf(1.0, float(e["k"]) * 4.0)
		var dibujo: AnimatedSprite2D = e["dibujo"]
		var espejo: AnimatedSprite2D = e["espejo"]
		espejo.animation = dibujo.animation
		espejo.frame = dibujo.frame
		espejo.offset = dibujo.offset
		espejo.position = Vector2(dibujo.position.x, -dibujo.position.y + (28.0 if quien == "silver" else 0.0))


func _oir(delta: float) -> void:
	var buses: Dictionary = SaveData.get_save_value(&"core", "volume")
	var meta := 0.0 if AudioServer.is_bus_mute(0) and not SilverMenus.args().has("--mudo") else float(buses["Master"])
	volumen = lerpf(volumen, meta, minf(1.0, delta * 8.0))
	for i: int in BARRAS:
		var de := 45.0 * pow(2.0, 7.6 * i / BARRAS)
		var a := 45.0 * pow(2.0, 7.6 * (i + 1) / BARRAS)
		var fuerza := 0.0
		if espectro:
			fuerza = clampf((linear_to_db(maxf(0.00001, espectro.get_magnitude_for_frequency_range(de, a).length())) + 62.0 + i * 0.7) / 46.0, 0.0, 1.0)
		niveles[i] = maxf(fuerza, niveles[i] - delta * 2.2)


func _mover_flechas(delta: float) -> void:
	var juega: float = alfa["juego"]
	var prueba: float = alfa["controles"]
	abajo = lerpf(abajo, 1.0 if SaveData.get_save_value(&"core", "downscroll") == true else 0.0, minf(1.0, delta * 7.0))
	fondo_carril = lerpf(fondo_carril, float(SaveData.get_save_value(&"core", "note_underlay_alpha")), minf(1.0, delta * 10.0))
	var medio := compas * 2.0
	var paso := int(medio)
	if paso != paso_antes:
		paso_antes = paso
		if pestana == "juego" and juega > 0.5:
			var toca := MELODIA[posmod(paso, MELODIA.size())]
			suelta[toca] = 0.20
			_actua("bf", "sing_" + LADOS[toca], 0.45)
	for i: int in 4:
		if pestana == "controles":
			if Input.is_action_just_pressed(NOTAS[i]):
				_actua("bf", "sing_" + LADOS[i], 0.5)
			if Input.is_action_pressed(NOTAS[i]):
				suelta[i] = 0.12
		suelta[i] = maxf(0.0, suelta[i] - delta)
		var r := receptores[i]
		var prendida := suelta[i] > 0.0
		var anima := LADOS[i] + (" confirm" if prendida else " static")
		if r.animation != anima:
			r.play(anima)
		r.visible = juega + prueba > 0.0
		r.modulate.a = maxf(juega, prueba)
		if pestana == "controles" or prueba > juega:
			r.position = Vector2(948.0 + i * 88.0, 196.0 + 4.0 * sin(t * 2.0 + i))
			r.scale = Vector2.ONE * (0.40 + (0.06 if prendida else 0.0))
		else:
			r.position = Vector2(_carril(i), lerpf(176.0, 574.0, abajo))
			r.scale = Vector2.ONE * (0.23 + (0.03 if prendida else 0.0))
	for i: int in notas.size():
		var n := notas[i]
		var k := paso + 1 + i
		n.visible = juega > 0.0
		if not n.visible:
			continue
		var carril := MELODIA[posmod(k, MELODIA.size())]
		var anima := LADOS[carril] + " note"
		if n.animation != anima:
			n.animation = anima
			_pintar(n, carril)
		var lejos := (k - medio) * 74.0
		n.position = Vector2(_carril(carril), lerpf(176.0 + lejos, 574.0 - lejos, abajo))
		n.scale = Vector2.ONE * 0.30
		n.modulate.a = juega * smoothstep(400.0, 330.0, lejos)


func _carril(i: int) -> float:
	return 918.0 + i * 48.0


func _dibujar_atras() -> void:
	# Resplandor detras de quien este en el escenario.
	var ancho := 560.0 + 50.0 * pulso
	atras.draw_texture_rect(halo, Rect2(1085.0 - ancho / 2.0, 400.0 - ancho / 2.0, ancho, ancho), false, Color(color, 0.30))
	var a: float = alfa["juego"]
	if a > 0.0:
		var tira := Rect2(_carril(0) - 28.0, 134.0, 200.0, 482.0)
		atras.draw_rect(tira, Color(0.0, 0.0, 0.0, fondo_carril * a))
		for x: float in [tira.position.x, tira.end.x]:
			atras.draw_line(Vector2(x, tira.position.y), Vector2(x, tira.end.y), Color(color, 0.35 * a), 1.5, true)
	a = alfa["sonido"]
	if a > 0.0:
		for i: int in BARRAS:
			var alto := 8.0 + 380.0 * niveles[i] * volumen
			var x := 906.0 + i * 16.4
			var tono := color.lerp(Color("ffd36b"), float(i) / BARRAS)
			atras.draw_rect(Rect2(x, PISO - 22.0 - alto, 11.0, alto), Color(tono, 0.85 * a))
			atras.draw_rect(Rect2(x, PISO - 18.0, 11.0, alto * 0.22), Color(tono, 0.16 * a))
			atras.draw_rect(Rect2(x, PISO - 28.0 - alto, 11.0, 3.0), Color(1, 1, 1, 0.9 * a))
	_orbitar(atras, true)


func _dibujar_frente() -> void:
	if SaveData.get_save_value(&"core", "flashing_lights") == true:
		for i: int in 4:
			if suelta[i] > 0.0 and alfa[pestana] > 0.5 and pestana in ["juego", "controles"]:
				var medida: float = (150.0 if pestana == "juego" else 230.0) * (0.7 + 2.0 * suelta[i])
				frente.draw_texture_rect(halo, Rect2(receptores[i].position - Vector2.ONE * medida / 2.0, Vector2.ONE * medida), false, Color(Color(PALETA[i][0]).lerp(Color.WHITE, 0.4), minf(1.0, suelta[i] * 5.0)))
	_orbitar(frente, false)


## Lo que Silver hace flotar: esferas en Video (avanzan al tope de cuadros elegido, asi se nota) e iconos en Sistema.
func _orbitar(lona: Control, detras: bool) -> void:
	var video: float = alfa["video"]
	var cosas: float = maxf(alfa["sistema"], alfa["volver"])
	if video > 0.0:
		var tope := float(SaveData.get_save_value(&"core", "max_fps"))
		var cuando := t if tope <= 0.0 else floorf(t * tope) / tope
		for i: int in ESFERAS:
			for cola: int in 7:
				var giro := cuando * 1.7 + i * TAU / ESFERAS - cola * 0.055
				if (sin(giro) < 0.0) != detras:
					continue
				var cerca := 0.75 + 0.35 * sin(giro)
				var medida := (56.0 - cola * 5.0) * cerca
				lona.draw_texture_rect(halo, Rect2(_orbita(giro, i) - Vector2.ONE * medida / 2.0, Vector2.ONE * medida), false, Color(color.lerp(Color.WHITE, 0.55 if cola == 0 else 0.0), video * (1.0 if cola == 0 else 0.42 - cola * 0.05)))
	if cosas > 0.0:
		for i: int in ICONOS.size():
			var giro := t * 0.9 + i * TAU / ICONOS.size()
			if (sin(giro) < 0.0) != detras:
				continue
			var cerca := 0.80 + 0.30 * sin(giro)
			var en := _orbita(giro, i)
			lona.draw_texture_rect(halo, Rect2(en - Vector2.ONE * 48.0 * cerca, Vector2.ONE * 96.0 * cerca), false, Color(color, 0.55 * cosas))
			lona.draw_texture_rect(SilverMenus.img(ICONOS[i]), Rect2(en - Vector2.ONE * 21.0 * cerca, Vector2.ONE * 42.0 * cerca), false, Color(1, 1, 1, cosas))


func _orbita(giro: float, i: int) -> Vector2:
	return Vector2(1078.0 + cos(giro) * 172.0, 392.0 + sin(giro) * 48.0 + cos(giro) * 40.0 + 8.0 * sin(t * 2.0 + i))


# Para Ale: contigo hasta lo aburrido se vuelve bonito. Isra.
