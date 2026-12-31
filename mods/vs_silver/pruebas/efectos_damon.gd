extends Node2D
## Sala de pruebas de los efectos que pidio Damon el 30-dic (referencia: opening «ONOGAMI» de Dragon Ball Super:
## Beerus). NO estan en ninguna cancion: aqui se dejan listos para que el los vea y diga donde y cuando van.
## Segunda version: la primera «parecia de IA» (personajes chiquitos de frente sobre manchas suaves). Ahora se
## filma como el opening: primeros planos, camara inclinada, cortes al pulso, fondos de bordes duros que se
## mueven a doces, resplandor, grano y barras de cine.
## Abrir: en el editor, esta escena y F6.
## Teclas: 1-8 o flechas cambian de efecto, C cambia el color (lineart), ESPACIO lanza el golpe, H esconde el texto.
## Con --demo los recorre solos al ritmo de la musica y cierra (para grabar el video); --mudo lo deja sin sonido.
## Con --graba=<carpeta> todo se dibuja en un lienzo aparte de 1280x720 y cada cuadro se guarda como imagen: asi la
## ventana puede ser minima (Godot deja de dibujar si su ventana queda tapada; se abre con --always-on-top).

const P := "res://mods/vs_silver/pruebas/"
const PERSONAJES := "res://mods/vs_silver/characters/"
const MUSICA := "res://mods/vs_silver/songs/spatial_power/tracks/Inst.ogg"
const DESDE := 96.0
const PULSO := 0.375
## Lineart: [trazo A, trazo B, sombra del relleno, fondo].
const CROMAS: Array[Array] = [
	[Color(1.0, 0.10, 0.10), Color(1.0, 0.50, 0.0), Color(1.0, 0.72, 0.76), Color(0.95, 0.06, 0.08)],
	[Color(0.10, 0.45, 1.0), Color(0.0, 0.90, 1.0), Color(0.70, 0.90, 1.0), Color(0.05, 0.42, 0.95)],
	[Color(0.75, 0.15, 1.0), Color(1.0, 0.30, 0.80), Color(0.90, 0.74, 1.0), Color(0.56, 0.12, 0.92)],
]
## Tomas: [punto que queda al centro, acercamiento, inclinacion, pose de Silver, pose de Boyfriend].
const ABIERTA := [Vector2(640.0, 400.0), 1.0, 0.0, &"idle", &"idle"]
const SILVER := [Vector2(408.0, 268.0), 2.05, -0.07, &"sing_up", &"idle"]
const SILVER_MEDIO := [Vector2(430.0, 380.0), 1.45, 0.05, &"sing_left", &"idle"]
const BF := [Vector2(905.0, 505.0), 2.5, 0.08, &"idle", &"sing_up"]
const BF_MEDIO := [Vector2(880.0, 520.0), 1.8, -0.05, &"idle", &"sing_right"]
const DUELO := [Vector2(650.0, 430.0), 1.25, -0.04, &"sing_right", &"sing_left"]
const EFECTOS: Array[Dictionary] = [
	{"nombre": "GLITCH DESTRUCTOR", "pide": "La mitad de la pantalla en blanco y la otra rota, con escombros y fallas.", "fondo": 2, "personaje": 1, "ojos": 0.0, "tomas": [SILVER_MEDIO, SILVER, ABIERTA]},
	{"nombre": "LINEART DE COLOR", "pide": "Personajes quemados de luz con el trazo de colores (C cambia: rojo, azul, morado).", "fondo": 3, "personaje": 2, "ojos": 0.0, "tomas": [SILVER, BF, DUELO]},
	{"nombre": "GLITCH DE FRAMES", "pide": "La imagen se estira en tiras y se rompe por un instante.", "fondo": 4, "personaje": 3, "ojos": 0.0, "tomas": [SILVER_MEDIO, BF_MEDIO, SILVER]},
	{"nombre": "DORADO CON RAYOS", "pide": "Todo brillante con rayos y el piso encendido; los personajes en sombra fria.", "fondo": 5, "personaje": 4, "ojos": 0.0, "tomas": [ABIERTA, SILVER_MEDIO, BF_MEDIO]},
	{"nombre": "PUPILAS ENCENDIDAS", "pide": "Fondo blanco, personajes en sombra, los ojos normales y solo el iris con luz.", "fondo": 1, "personaje": 5, "ojos": 0.8, "tomas": [SILVER, BF, DUELO]},
	{"nombre": "CONTRALUZ DE FUEGO", "pide": "Fondo en llamas muy intenso y los personajes oscuros con filo de luz y ojos encendidos.", "fondo": 6, "personaje": 6, "ojos": 1.0, "tomas": [SILVER, DUELO, BF]},
	{"nombre": "IMPACT FRAMES", "pide": "Cuadros de impacto: remolino blanco, lineas, silueta invertida y barrido (ESPACIO).", "fondo": 0, "personaje": 0, "ojos": 0.0, "tomas": [DUELO, SILVER_MEDIO, DUELO]},
	{"nombre": "AGUJERO NEGRO", "pide": "Fondo de espacio con agujero negro, para una escena en concreto.", "fondo": 7, "personaje": 9, "ojos": 0.5, "tomas": [ABIERTA, SILVER_MEDIO, ABIERTA]},
]

var actual := 0
var croma := 0
var t := 0.0
var en_efecto := 0.0
var toma := -1
var en_toma := 0.0
var golpe := -1.0
var rafaga := 0.0
var corte := 0.0
var demo := false
var mundo: Node2D
var fondo: ColorRect
var post: ColorRect
var figuras: Array[AnimatedSprite2D] = []
var ojos: Array[AnimatedSprite2D] = []
var titulo: Label
var detalle: Label
var textos: CanvasLayer
var musica: AudioStreamPlayer
## Cuantas veces mas grande es la hoja de cada personaje (Silver usa una copia nitida al doble, hecha con Real-ESRGAN).
var nitidez: Array[float] = [1.0, 1.0]
var lienzo: SubViewport
var carpeta_cuadros := ""
var cuadro_guardado := 0
## Donde se cuelga todo lo que se ve: esta escena, o el lienzo de grabacion.
var escenario: Node


func _material(nombre: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(P + nombre + ".gdshader")
	return m


func _ready() -> void:
	get_tree().paused = false
	# El juego se pausa solo cuando la ventana pierde el foco; la sala de pruebas sigue corriendo aunque pase eso.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	demo = args.has("--demo")
	escenario = self
	for a: String in args:
		if a.begins_with("--graba="):
			carpeta_cuadros = a.trim_prefix("--graba=")
			lienzo = SubViewport.new()
			lienzo.size = Vector2i(1280, 720)
			lienzo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(lienzo)
			escenario = lienzo
	if is_instance_valid(MenuSounds.music):
		MenuSounds.music.stop()
	var lados := 0.0 if lienzo else SilverMenus.lados()
	var galaxia := Sprite2D.new()
	galaxia.texture = load("res://mods/vs_silver/horneado/fondo_galaxia_0.png")
	galaxia.position = Vector2(640.0, 360.0)
	galaxia.scale = Vector2.ONE * maxf((1280.0 + lados * 2.0) / galaxia.texture.get_width(), 720.0 / galaxia.texture.get_height())
	escenario.add_child(galaxia)
	fondo = ColorRect.new()
	fondo.position = Vector2(-lados, 0.0)
	fondo.size = Vector2(1280.0 + lados * 2.0, 720.0)
	fondo.material = _material("fondo_damon")
	(fondo.material as ShaderMaterial).set_shader_parameter(&"u_proporcion", fondo.size.x / fondo.size.y)
	escenario.add_child(fondo)
	# Los personajes viven en «mundo»: moverlo, agrandarlo e inclinarlo es la camara.
	mundo = Node2D.new()
	escenario.add_child(mundo)
	for dato: Array in [["silver", Vector2(400.0, 655.0), 0.92], ["silver_bf", Vector2(905.0, 655.0), 1.25]]:
		var hoja: SpriteFrames = load("%s%s/sprites.res" % [PERSONAJES, dato[0]])
		var alto: float = hoja.get_frame_texture(&"idle", 0).get_height()
		var nitida := "%s%s_hd.png" % [P, dato[0]]
		if ResourceLoader.exists(nitida):
			hoja = _al_doble(hoja, load(nitida))
			nitidez[figuras.size()] = 2.0
		for k: int in 2:
			var s := AnimatedSprite2D.new()
			s.sprite_frames = hoja if k == 0 else load("%s%s/ojos.res" % [PERSONAJES, dato[0]])
			s.animation = &"idle"
			s.scale = Vector2.ONE * float(dato[2]) / (nitidez[figuras.size()] if k == 0 else 1.0)
			s.position = (dato[1] as Vector2) - Vector2(0.0, alto * float(dato[2]) * 0.5)
			s.material = _material("personaje_damon" if k == 0 else "ojos_damon")
			if k == 0:
				(s.material as ShaderMaterial).set_shader_parameter(&"u_ojos", load("%s%s/ojos.png" % [PERSONAJES, dato[0]]))
			mundo.add_child(s)
			if k == 0:
				figuras.push_back(s)
			else:
				ojos.push_back(s)
	post = ColorRect.new()
	post.position = fondo.position
	post.size = fondo.size
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post.material = _material("post_damon")
	(post.material as ShaderMaterial).set_shader_parameter(&"u_proporcion", fondo.size.x / fondo.size.y)
	escenario.add_child(post)
	textos = CanvasLayer.new()
	escenario.add_child(textos)
	var raiz := Node2D.new()
	textos.add_child(raiz)
	titulo = SilverMenus.texto(raiz, "", Vector2(40.0, 10.0), 20, Color.WHITE)
	detalle = SilverMenus.texto(raiz, "", Vector2(40.0, 36.0), 12, Color(1.0, 1.0, 1.0, 0.85))
	var ayuda := SilverMenus.texto(raiz, "1-8 / FLECHAS  efecto      C  color      ESPACIO  golpe      H  texto      ESC  salir", Vector2(40.0, 690.0), 12, Color(1.0, 1.0, 1.0, 0.7))
	ayuda.visible = not demo
	if not args.has("--mudo"):
		musica = AudioStreamPlayer.new()
		musica.stream = load(MUSICA)
		musica.volume_db = -5.0
		add_child(musica)
		musica.play(DESDE)
	_poner(0)


func _poner(i: int) -> void:
	actual = posmod(i, EFECTOS.size())
	en_efecto = 0.0
	golpe = -1.0
	rafaga = 0.0
	toma = -1
	var e: Dictionary = EFECTOS[actual]
	titulo.text = "%d  %s" % [actual + 1, e["nombre"]]
	detalle.text = e["pide"]


## Las mismas animaciones, pero recortadas de la hoja nitida (el doble de grande).
func _al_doble(hoja: SpriteFrames, grande: Texture2D) -> SpriteFrames:
	var nueva := SpriteFrames.new()
	nueva.remove_animation(&"default")
	for nombre: StringName in [&"idle", &"sing_left", &"sing_down", &"sing_up", &"sing_right"]:
		nueva.add_animation(nombre)
		nueva.set_animation_speed(nombre, hoja.get_animation_speed(nombre))
		nueva.set_animation_loop(nombre, hoja.get_animation_loop(nombre))
		for i: int in hoja.get_frame_count(nombre):
			var viejo := hoja.get_frame_texture(nombre, i) as AtlasTexture
			var cuadro := AtlasTexture.new()
			cuadro.atlas = grande
			cuadro.region = Rect2(viejo.region.position * 2.0, viejo.region.size * 2.0)
			cuadro.margin = Rect2(viejo.margin.position * 2.0, viejo.margin.size * 2.0)
			cuadro.filter_clip = true
			nueva.add_frame(nombre, cuadro, hoja.get_frame_duration(nombre, i))
	return nueva


## Corte a otra toma: cambia el encuadre de golpe (como en un opening) y los personajes cambian de pose.
func _cortar(cual: int) -> void:
	toma = cual
	en_toma = 0.0
	if OS.get_cmdline_user_args().has("--traza"):
		print("TOMA efecto=%d toma=%d t=%.2f" % [actual + 1, cual, t])
	corte = 1.0
	var datos: Array = EFECTOS[actual]["tomas"][toma]
	for i: int in 2:
		figuras[i].play(datos[3 + i])
		figuras[i].frame = 0
	if actual == 6:
		golpe = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var tecla: int = (event as InputEventKey).keycode
	if tecla >= KEY_1 and tecla <= KEY_8:
		_poner(tecla - KEY_1)
	elif tecla == KEY_RIGHT or tecla == KEY_DOWN:
		_poner(actual + 1)
	elif tecla == KEY_LEFT or tecla == KEY_UP:
		_poner(actual - 1)
	elif tecla == KEY_C:
		croma = (croma + 1) % CROMAS.size()
	elif tecla == KEY_SPACE:
		golpe = 0.0
	elif tecla == KEY_H:
		textos.visible = not textos.visible
	elif tecla == KEY_ESCAPE:
		if get_tree().current_scene == self:
			get_tree().quit()
		else:
			SceneManager.transition_to_file(SilverMenus.PRINCIPAL)


static func _v(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


func _process(delta: float) -> void:
	# Grabacion: se guarda el cuadro que ya quedo dibujado antes de mover nada.
	if lienzo and t > 0.0:
		lienzo.get_texture().get_image().save_png("%s/c%05d.png" % [carpeta_cuadros, cuadro_guardado])
		cuadro_guardado += 1
	t += delta
	en_efecto += delta
	en_toma += delta
	corte = maxf(0.0, corte - delta * 7.0)
	# Cada efecto dura 8 pulsos: una toma de 4 y dos de 2. Fuera de la grabacion se repite.
	var pulsos := en_efecto / PULSO
	if demo and pulsos >= 8.0:
		if actual == EFECTOS.size() - 1:
			get_tree().quit()
			return
		_poner(actual + 1)
		pulsos = 0.0
	var en_ciclo := fmod(pulsos, 8.0)
	var le_toca := 0 if en_ciclo < 4.0 else (1 if en_ciclo < 6.0 else 2)
	if le_toca != toma:
		_cortar(le_toca)
		if actual == 1:
			croma = le_toca
	var e: Dictionary = EFECTOS[actual]
	var datos: Array = e["tomas"][toma]

	# Camara: el punto elegido al centro, con un empujon lento hacia adelante y el golpe del corte.
	var zoom: float = float(datos[1]) * (1.0 + 0.05 * en_toma + 0.05 * corte)
	mundo.scale = Vector2.ONE * zoom
	mundo.rotation = float(datos[2]) * (1.0 + 0.3 * en_toma)
	mundo.position = Vector2(640.0, 360.0) - ((datos[0] as Vector2) * zoom).rotated(mundo.rotation)

	var modo_fondo: int = e["fondo"]
	var modo_personaje: int = e["personaje"]
	var fase := 0
	var falla := 0.0
	var destello := 0.35 * corte
	var aberracion := 0.006 * corte
	var sacude := Vector2.ZERO
	var fuerza_ojos: float = e["ojos"]
	match actual:
		2:
			# Glitch de frames: una rafaga corta al entrar a cada toma y otra a media toma.
			rafaga = fmod(en_toma, PULSO * 2.0)
			falla = clampf(1.0 - rafaga / 0.26, 0.0, 1.0)
			sacude = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.006 * falla
		4, 5:
			fuerza_ojos *= 0.75 + 0.25 * sin(t * 5.0)
		6:
			# Impact frames: cinco cuadros sostenidos dos doceavos cada uno, y vuelve con sacudida.
			if golpe >= 0.0:
				golpe += delta
				var cuadro := int(golpe / (2.0 / 24.0))
				if cuadro >= 5:
					var resto := golpe - 10.0 / 24.0
					aberracion = 0.03 * clampf(1.0 - resto / 0.5, 0.0, 1.0)
					sacude = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.012 * clampf(1.0 - resto / 0.35, 0.0, 1.0)
					if resto > 0.6:
						golpe = -1.0
				else:
					modo_fondo = 8
					fase = [0, 1, 2, 3, 2][cuadro]
					modo_personaje = [7, 8, 7, 8, 7][cuadro]
					destello = 0.0
		7:
			fuerza_ojos *= 0.7 + 0.3 * sin(t * 3.0)
	var doces := floorf(t * 12.0) / 12.0
	var c: Array = CROMAS[croma]
	var m := fondo.material as ShaderMaterial
	m.set_shader_parameter(&"u_modo", modo_fondo)
	m.set_shader_parameter(&"u_fase", fase)
	m.set_shader_parameter(&"u_tiempo", doces)
	m.set_shader_parameter(&"u_croma", _v(c[3]))
	# La mitad blanca y el piso encendido siguen a la camara: el borde pasa por Silver y el piso por sus pies.
	m.set_shader_parameter(&"u_mitad", (mundo.to_global(Vector2(400.0, 400.0)).x - fondo.position.x) / fondo.size.x)
	m.set_shader_parameter(&"u_piso", mundo.to_global(Vector2(640.0, 628.0)).y / 720.0)
	for i: int in figuras.size():
		var p := figuras[i].material as ShaderMaterial
		p.set_shader_parameter(&"u_modo", modo_personaje)
		p.set_shader_parameter(&"u_tiempo", doces)
		p.set_shader_parameter(&"u_linea_a", _v(c[0]))
		p.set_shader_parameter(&"u_linea_b", _v(c[1]))
		p.set_shader_parameter(&"u_sombra", _v(c[2]))
		# Los ojos van pegados al mismo cuadro del personaje; al sombreador se le dice donde cae su mascara.
		ojos[i].animation = figuras[i].animation
		ojos[i].frame = figuras[i].frame
		var cuadro_actual := figuras[i].sprite_frames.get_frame_texture(figuras[i].animation, figuras[i].frame) as AtlasTexture
		var mascara := ojos[i].sprite_frames.get_frame_texture(ojos[i].animation, ojos[i].frame) as AtlasTexture
		if cuadro_actual and mascara:
			p.set_shader_parameter(&"u_region", Vector4(cuadro_actual.region.position.x, cuadro_actual.region.position.y, cuadro_actual.region.size.x, cuadro_actual.region.size.y))
			p.set_shader_parameter(&"u_margen", cuadro_actual.margin.position)
			p.set_shader_parameter(&"u_ojos_region", Vector4(mascara.region.position.x, mascara.region.position.y, mascara.region.size.x, mascara.region.size.y))
			p.set_shader_parameter(&"u_ojos_margen", mascara.margin.position)
		p.set_shader_parameter(&"u_luz_ojos", Vector3(1.0, 0.85, 0.2) if i == 0 else Vector3(0.3, 0.8, 1.0))
		p.set_shader_parameter(&"u_filo", 6.0 if modo_personaje == 6 or modo_personaje == 9 else 3.0)
		p.set_shader_parameter(&"u_hd", nitidez[i])
		ojos[i].visible = fuerza_ojos > 0.01
		var o := ojos[i].material as ShaderMaterial
		o.set_shader_parameter(&"u_fuerza", fuerza_ojos)
		o.set_shader_parameter(&"u_color", Vector3(1.0, 0.95, 0.8) if actual == 5 else (Vector3(1.0, 0.95, 0.45) if i == 0 else Vector3(0.45, 0.85, 1.0)))
	var f := post.material as ShaderMaterial
	f.set_shader_parameter(&"u_falla", falla)
	f.set_shader_parameter(&"u_aberracion", aberracion)
	f.set_shader_parameter(&"u_destello", destello)
	f.set_shader_parameter(&"u_sacude", sacude)
	f.set_shader_parameter(&"u_resplandor", 0.5 if actual == 4 or actual == 0 else 1.0)
	f.set_shader_parameter(&"u_tiempo", t)

# Para Ale: de todos los efectos, el mejor sigue siendo el que tu me haces. Isra.
