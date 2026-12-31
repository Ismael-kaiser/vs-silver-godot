extends Node
## Arma personajes, escenarios y canciones de VS Silver a partir de datos.json
## (lo escribe herramientas/portar.py). Se corre asi:
##   godot --headless --path . res://mods/vs_silver/herramientas/generar.tscn

const MOD := "res://mods/vs_silver"

var alto_personaje: Dictionary = {}


func _ready() -> void:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MOD + "/herramientas/datos.json"))
	for c: Dictionary in datos["characters"]:
		_personaje(c)
	_estilo()
	_titulo()
	for s: Dictionary in datos["stages"]:
		_escenario(s)
	for s: Dictionary in datos["songs"]:
		_cancion(s)
	print("GENERADO")
	get_tree().quit()


func _leer_xml(ruta: String) -> Array[Dictionary]:
	var cuadros: Array[Dictionary] = []
	var xml := XMLParser.new()
	xml.open(ruta)
	while xml.read() == OK:
		if xml.get_node_type() != XMLParser.NODE_ELEMENT or xml.get_node_name() != "SubTexture":
			continue
		var w := float(xml.get_named_attribute_value("width"))
		var h := float(xml.get_named_attribute_value("height"))
		var con_marco := xml.has_attribute("frameWidth")
		cuadros.push_back({
			"rot": xml.has_attribute("rotated") and xml.get_named_attribute_value("rotated") == "true",
			"name": xml.get_named_attribute_value("name"),
			"region": Rect2(float(xml.get_named_attribute_value("x")), float(xml.get_named_attribute_value("y")), w, h),
			"fx": float(xml.get_named_attribute_value("frameX")) if con_marco else 0.0,
			"fy": float(xml.get_named_attribute_value("frameY")) if con_marco else 0.0,
			"fw": float(xml.get_named_attribute_value("frameWidth")) if con_marco else w,
			"fh": float(xml.get_named_attribute_value("frameHeight")) if con_marco else h,
		})
	return cuadros


func _pista(a: Animation, ruta: String, valor: Variant, discreta: bool) -> void:
	var t := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t, ruta)
	if discreta:
		a.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE)
	a.track_insert_key(t, 0.0, valor)


func _animacion(nombre: StringName, largo: float, desfase: Vector2, reproducir: bool) -> Animation:
	var a := Animation.new()
	a.length = maxf(largo, 0.001)
	_pista(a, "Sprite:animation", nombre, true)
	_pista(a, "Sprite:frame", 0, true)
	_pista(a, "Sprite:offset", desfase, false)
	var t := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(t, "Sprite")
	if reproducir:
		a.track_insert_key(t, 0.0, {"method": &"play", "args": [&"", 1.0, false]})
	else:
		a.track_insert_key(t, 0.0, {"method": &"pause", "args": []})
	return a


func _personaje(c: Dictionary) -> void:
	var carpeta := "%s/characters/%s" % [MOD, c["id"]]
	var textura: Texture2D = load(carpeta + "/sprites.png")
	var cuadros := _leer_xml(carpeta + "/sprites.xml")
	var escala: float = c["scale"]
	var cuadros_godot := SpriteFrames.new()
	cuadros_godot.remove_animation(&"default")
	var biblioteca := AnimationLibrary.new()
	var atlas: Dictionary = {}
	var marco_inicial := Vector2.ZERO

	for a: Dictionary in c["anims"]:
		var prefijo: String = a["prefix"]
		var lista: Array[Dictionary] = []
		for q: Dictionary in cuadros:
			if String(q["name"]).begins_with(prefijo):
				lista.push_back(q)
		lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return String(x["name"]).naturalnocasecmp_to(String(y["name"])) < 0)
		if not (a["indices"] as Array).is_empty():
			var elegidos: Array[Dictionary] = []
			for i: float in a["indices"]:
				if int(i) < lista.size():
					elegidos.push_back(lista[int(i)])
			lista = elegidos
		if lista.is_empty():
			push_warning("%s: sin cuadros para %s" % [c["id"], a["name"]])
			continue

		var nombre := StringName(a["name"])
		cuadros_godot.add_animation(nombre)
		cuadros_godot.set_animation_speed(nombre, a["fps"])
		cuadros_godot.set_animation_loop(nombre, a["loop"])
		for q: Dictionary in lista:
			var clave := "%s|%s|%s|%s|%s" % [q["region"], q["fx"], q["fy"], q["fw"], q["fh"]]
			if not atlas.has(clave):
				var t := AtlasTexture.new()
				t.atlas = textura
				t.region = q["region"]
				t.margin = Rect2(-q["fx"], -q["fy"], q["fw"] - q["region"].size.x, q["fh"] - q["region"].size.y)
				t.filter_clip = true
				atlas[clave] = t
			cuadros_godot.add_frame(nombre, atlas[clave])
		if a["name"] == c["start"]:
			marco_inicial = Vector2(lista[0]["fw"], lista[0]["fh"])
		# V-Slice multiplica el offset por la escala del personaje (Bopper.getScreenPosition):
		# en unidades del sprite queda tal cual, sin dividir.
		var desfase := Vector2(-a["offset"][0], -a["offset"][1])
		biblioteca.add_animation(nombre, _animacion(nombre, lista.size() / float(a["fps"]), desfase, true))

	# Ojos iluminados (intro de Chaotic Zone y final de Spatial Power): misma lista de cuadros, otra hoja.
	if FileAccess.file_exists(carpeta + "/ojos.xml"):
		var hoja_ojos: Texture2D = load(carpeta + "/ojos.png")
		var cuadros_ojos := _leer_xml(carpeta + "/ojos.xml")
		var ojos := SpriteFrames.new()
		ojos.remove_animation(&"default")
		for a: Dictionary in c["anims"]:
			var prefijo: String = a["prefix"]
			var lista: Array[Dictionary] = []
			for q: Dictionary in cuadros_ojos:
				if String(q["name"]).begins_with(prefijo):
					lista.push_back(q)
			lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return String(x["name"]).naturalnocasecmp_to(String(y["name"])) < 0)
			if not (a["indices"] as Array).is_empty():
				var elegidos: Array[Dictionary] = []
				for i: float in a["indices"]:
					if int(i) < lista.size():
						elegidos.push_back(lista[int(i)])
				lista = elegidos
			if lista.is_empty():
				continue
			var nombre := StringName(a["name"])
			ojos.add_animation(nombre)
			for q: Dictionary in lista:
				var t := AtlasTexture.new()
				t.atlas = hoja_ojos
				t.region = q["region"]
				t.margin = Rect2(-q["fx"], -q["fy"], q["fw"] - q["region"].size.x, q["fh"] - q["region"].size.y)
				t.filter_clip = true
				ojos.add_frame(nombre, t)
		ResourceSaver.save(ojos, carpeta + "/ojos.res", ResourceSaver.FLAG_COMPRESS)

	var inicial := StringName(c["start"])
	biblioteca.add_animation(&"RESET", _animacion(inicial, 0.001, Vector2.ZERO, false))
	ResourceSaver.save(cuadros_godot, carpeta + "/sprites.res", ResourceSaver.FLAG_COMPRESS)
	cuadros_godot = load(carpeta + "/sprites.res")
	alto_personaje[c["id"]] = marco_inicial.y * escala

	var icono := HealthIcon.new()
	icono.texture = load(carpeta + "/icon.png")
	icono.texture_frames = Vector2i(2, 1)
	icono.color = Color(c["color"])
	ResourceSaver.save(icono, carpeta + "/icon.tres")

	var raiz := Node2D.new()
	raiz.name = String(c["id"]).to_pascal_case()
	raiz.set_script(load("res://engine/gameplay/characters/character.gd"))
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = cuadros_godot
	sprite.animation = inicial
	sprite.centered = false
	sprite.scale = Vector2(escala, escala)
	# La posicion del personaje en V-Slice son los pies: centro abajo del primer cuadro.
	sprite.position = Vector2(-marco_inicial.x * escala / 2.0, -marco_inicial.y * escala)
	raiz.add_child(sprite)
	sprite.owner = raiz
	var reproductor := AnimationPlayer.new()
	reproductor.name = "AnimationPlayer"
	reproductor.add_animation_library(&"", biblioteca)
	raiz.add_child(reproductor)
	reproductor.owner = raiz
	var camara := Marker2D.new()
	camara.name = "CameraOffset"
	camara.position = Vector2(0, -marco_inicial.y * escala / 2.0)
	raiz.add_child(camara)
	camara.owner = raiz

	raiz.sprite = sprite
	raiz.animation_player = reproductor
	raiz.camera_offset = camara
	raiz.icon = load(carpeta + "/icon.tres")
	raiz.starts_as_player = c["is_player"]
	raiz.sing_steps = c["sing_steps"]
	if c["is_gf"]:
		raiz.dance_steps = [&"dance_left", &"dance_right"] as Array[StringName]
	_guardar_escena(raiz, "%s/%s.tscn" % [carpeta, c["id"]])


func _guardar_escena(raiz: Node, ruta: String) -> void:
	var escena := PackedScene.new()
	escena.pack(raiz)
	var error := ResourceSaver.save(escena, ruta)
	if error != OK:
		push_error("No se pudo guardar %s (%d)" % [ruta, error])
	raiz.free()


func _escenario(s: Dictionary) -> void:
	var carpeta := "%s/stages/%s" % [MOD, s["id"]]
	var raiz := Node2D.new()
	raiz.name = "Stage"
	raiz.set_script(load("res://engine/gameplay/stages/stage.gd"))
	raiz.default_zoom = s["zoom"]

	for p: Dictionary in s["props"]:
		var capa := Parallax2D.new()
		capa.name = String(p["name"]).to_pascal_case()
		capa.scroll_scale = Vector2(p["scroll"][0], p["scroll"][1])
		capa.z_index = p["z"]
		raiz.add_child(capa)
		capa.owner = raiz
		var imagen := Sprite2D.new()
		imagen.name = "Sprite"
		imagen.texture = load("%s/%s.png" % [carpeta, p["name"]])
		imagen.centered = false
		imagen.position = Vector2(p["position"][0], p["position"][1])
		imagen.scale = Vector2(p["scale"][0], p["scale"][1])
		capa.add_child(imagen)
		imagen.owner = raiz

	# Por ahora los dos escenarios usan a Silver, Boyfriend y GF del mod.
	var lugares := {"gf": ["SpectatorSpawn", "silver_gf"], "bf": ["PlayerSpawn", "silver_bf"], "dad": ["OpponentSpawn", "silver"]}
	var nodos: Dictionary = {}
	for clave: String in lugares:
		var d: Dictionary = s["characters"][clave]
		var personaje: String = lugares[clave][1]
		var lugar := Marker2D.new()
		lugar.name = lugares[clave][0]
		lugar.set_script(load("res://engine/gameplay/stages/character_preview.gd"))
		lugar.position = Vector2(d["position"][0], d["position"][1])
		lugar.z_index = d["zIndex"]
		lugar.character_path = "%s/characters/%s/%s.tscn" % [MOD, personaje, personaje]
		raiz.add_child(lugar)
		lugar.owner = raiz
		var foco := Marker2D.new()
		foco.name = "CameraOffset"
		foco.position = Vector2(d["cameraOffsets"][0], -alto_personaje[personaje] / 2.0 + d["cameraOffsets"][1])
		lugar.add_child(foco)
		foco.owner = raiz
		lugar.custom_camera_offset = foco
		nodos[clave] = lugar
	raiz.spawn_spectator = nodos["gf"]
	raiz.spawn_player = nodos["bf"]
	raiz.spawn_opponent = nodos["dad"]
	_guardar_escena(raiz, carpeta + "/stage.tscn")


func _cancion(s: Dictionary) -> void:
	var carpeta := "%s/songs/%s" % [MOD, s["id"]]
	var personaje := func(id: String) -> PackedScene: return load("%s/characters/%s/%s.tscn" % [MOD, id, id])
	var recursos := SongAssets.new()
	recursos.player = personaje.call(s["player"])
	recursos.opponent = personaje.call(s["opponent"])
	recursos.spectator = personaje.call(s["spectator"])
	recursos.stage = load("%s/stages/%s/stage.tscn" % [MOD, s["stage"]])
	recursos.scripts = [load(MOD + "/scripts/silver.tscn")] as Array[PackedScene]
	recursos.hud = load(MOD + "/hud/silver_hud.tscn")
	recursos.hud_skin = load(MOD + "/styles/silver/hud_skin.tres")
	recursos.player_note_skin = load(MOD + "/styles/silver/note_skin.tres")
	recursos.opponent_note_skin = recursos.player_note_skin
	ResourceSaver.save(recursos, carpeta + "/assets.tres")

	var meta := SongMetadata.new()
	meta.display_name = StringName(s["name"])
	meta.icon = load("%s/characters/%s/icon.tres" % [MOD, s["opponent"]])
	meta.difficulties = PackedStringArray(s["difficulties"])
	ResourceSaver.save(meta, carpeta + "/meta.tres")


func _atlas(textura: Texture2D, q: Dictionary) -> Texture2D:
	if q["rot"]:
		# Cuadro guardado girado en el atlas: se endereza y se rellena hasta su marco completo.
		var recorte := textura.get_image().get_region(Rect2i(q["region"]))
		recorte.rotate_90(COUNTERCLOCKWISE)
		var lienzo := Image.create_empty(int(q["fw"]), int(q["fh"]), false, recorte.get_format())
		lienzo.blit_rect(recorte, Rect2i(Vector2i.ZERO, recorte.get_size()), Vector2i(int(-q["fx"]), int(-q["fy"])))
		return ImageTexture.create_from_image(lienzo)
	var t := AtlasTexture.new()
	t.atlas = textura
	t.region = q["region"]
	t.margin = Rect2(-q["fx"], -q["fy"], q["fw"] - q["region"].size.x, q["fh"] - q["region"].size.y)
	t.filter_clip = true
	return t


## Arma un SpriteFrames: animaciones es {nombre_godot: prefijo_del_xml}.
func _cuadros(base: String, animaciones: Dictionary, fps: float, repetir: bool) -> SpriteFrames:
	var textura: Texture2D = load(base + ".png")
	var cuadros := _leer_xml(base + ".xml")
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for nombre: String in animaciones:
		sf.add_animation(nombre)
		sf.set_animation_speed(nombre, fps)
		sf.set_animation_loop(nombre, repetir)
		for q: Dictionary in cuadros:
			# El prefijo debe ir seguido del numero de cuadro (confirmLeft no es confirmHoldLeft).
			var resto := String(q["name"]).trim_prefix(animaciones[nombre])
			if String(q["name"]).begins_with(animaciones[nombre]) and resto.is_valid_int():
				sf.add_frame(nombre, _atlas(textura, q))
	return sf


## Pantalla de titulo: Girlfriend bailando y el logo que late.
func _titulo() -> void:
	var carpeta := MOD + "/menus/titulo"
	if not FileAccess.file_exists(carpeta + "/gf.xml"):
		return
	ResourceSaver.save(_cuadros(carpeta + "/gf", {"gfDance": "gfDance"}, 24.0, false), carpeta + "/gf.res", ResourceSaver.FLAG_COMPRESS)
	ResourceSaver.save(_cuadros(carpeta + "/logo", {"bump": "logo bumpin"}, 24.0, false), carpeta + "/logo.res", ResourceSaver.FLAG_COMPRESS)
	# Llama de dificultad del Free Play.
	if FileAccess.file_exists(MOD + "/menus/libre/flama.xml"):
		ResourceSaver.save(_cuadros(MOD + "/menus/libre/flama", {"flame": "fire loop full instance 1"}, 24.0, false), MOD + "/menus/libre/flama.res", ResourceSaver.FLAG_COMPRESS)
	# DJ del Free Play (skin de Jey).
	if FileAccess.file_exists(MOD + "/menus/libre/dj_jey/dj.xml"):
		ResourceSaver.save(_cuadros(MOD + "/menus/libre/dj_jey/dj", {"baile": "BF DanceBeat", "festejo": "BF Cheer", "elige": "BF Select"}, 24.0, false), MOD + "/menus/libre/dj_jey/dj.res", ResourceSaver.FLAG_COMPRESS)


func _estilo() -> void:
	var carpeta := MOD + "/styles/silver"
	var dirs := {"left": "Left", "down": "Down", "up": "Up", "right": "Right"}

	var anims := {}
	for d: String in dirs:
		anims[d + " static"] = "static" + dirs[d]
		anims[d + " press"] = "press" + dirs[d]
		anims[d + " confirm"] = "confirm" + dirs[d]
	ResourceSaver.save(_cuadros(carpeta + "/receptors", anims, 24.0, false), carpeta + "/receptors.res", ResourceSaver.FLAG_COMPRESS)
	# Marcos azules que arden alrededor de los receptores en Spatial Power: mismos nombres de cuadro.
	if FileAccess.file_exists(carpeta + "/aura_receptor.xml"):
		ResourceSaver.save(_cuadros(carpeta + "/aura_receptor", anims, 24.0, false), carpeta + "/aura_receptor.res", ResourceSaver.FLAG_COMPRESS)

	anims = {}
	for d: String in dirs:
		anims[d + " note"] = "note" + dirs[d]
	var notas := _cuadros(carpeta + "/notes", anims, 24.0, false)
	# note-holds: 8 columnas, por direccion van el tramo y su punta.
	var colas: Texture2D = load(carpeta + "/holds.png")
	var ancho := colas.get_width() / 8.0
	var i := 0
	for d: String in dirs:
		for parte: String in [" sustain", " sustain end"]:
			var t := AtlasTexture.new()
			t.atlas = colas
			t.region = Rect2(ancho * i, 0, ancho, colas.get_height())
			notas.add_animation(d + parte)
			notas.add_frame(d + parte, t)
			i += 1
	ResourceSaver.save(notas, carpeta + "/notes.res", ResourceSaver.FLAG_COMPRESS)

	anims = {}
	for d: String in dirs:
		anims[d + "_1"] = "rombo"
		anims[d + "_2"] = "rombo"
	ResourceSaver.save(_cuadros(carpeta + "/splashes", anims, 24.0, false), carpeta + "/splashes.res", ResourceSaver.FLAG_COMPRESS)

	var colores := {"left": "Purple", "down": "Blue", "up": "Green", "right": "Red"}
	for d: String in colores:
		var tapa := _cuadros("%s/hold_cover_%s" % [carpeta, d], {"start": "holdCoverStart" + colores[d], "hold": "holdCover" + colores[d], "end": "holdCoverEnd" + colores[d]}, 24.0, false)
		tapa.set_animation_loop(&"hold", true)
		ResourceSaver.save(tapa, "%s/hold_cover_%s.res" % [carpeta, d], ResourceSaver.FLAG_COMPRESS)

	var piel := NoteSkin.new()
	piel.receptor_frames = load(carpeta + "/receptors.res")
	piel.note_frames = load(carpeta + "/notes.res")
	piel.splash_frames = load(carpeta + "/splashes.res")
	piel.splash_scale = Vector2(0.8, 0.8)
	# Como en V-Slice: la cola mide un octavo de la hoja por 0.7; la transparencia la pone el sombreador.
	piel.sustain_size = 73.0
	piel.sustain_tail_size = 73.0
	piel.sustain_alpha = 1.0
	ResourceSaver.save(piel, carpeta + "/note_skin.tres")

	var hud := HUDSkin.new()
	hud.sick = load(carpeta + "/ratings/sick.png")
	hud.marvelous = hud.sick
	hud.good = load(carpeta + "/ratings/good.png")
	hud.bad = load(carpeta + "/ratings/bad.png")
	hud.shit = load(carpeta + "/ratings/shit.png")
	hud.rating_scale = Vector2(0.65, 0.65)
	hud.combo_atlas = load(carpeta + "/combo.png")
	hud.combo_scale = Vector2(0.45, 0.45)
	hud.countdown_textures = [null, load(carpeta + "/countdown/ready.png"), load(carpeta + "/countdown/set.png"), load(carpeta + "/countdown/go.png")] as Array[Texture2D]
	hud.countdown_sounds = [load(carpeta + "/countdown/intro3.ogg"), load(carpeta + "/countdown/intro2.ogg"), load(carpeta + "/countdown/intro1.ogg"), load(carpeta + "/countdown/introGo.ogg")] as Array[AudioStream]
	hud.countdown_scale = Vector2.ONE
	hud.pause_music = load(MOD + "/menus/musica/pausa.ogg")
	hud.pause_menu = load(MOD + "/menus/pausa.tscn")
	ResourceSaver.save(hud, carpeta + "/hud_skin.tres")
