extends Node
## Arma las canciones ocultas (tecla 9) a partir de covers/datos.json: personajes, escenarios y recursos de cada
## cancion. Se corre despues de herramientas/covers/convertir.py y de --import. Imprime COVERS LISTO.

const C := "res://mods/vs_silver/covers"
const MOD := "res://mods/vs_silver"

const GF := C + "/personajes/gf_var/gf_var.tscn"

var lugar_de: Dictionary = {}
var foco_de: Dictionary = {}


func _ready() -> void:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(C + "/datos.json"))
	for p: Dictionary in datos["personajes"]:
		_personaje(p)
		lugar_de[p["id"]] = _v(p["pos"])
		foco_de[p["id"]] = _v(p["foco"])
	_nadie()
	_estilo(datos["estilo"])
	for e: Dictionary in datos["escenarios"]:
		for s: Dictionary in datos["canciones"]:
			if s["escenario"] == e["id"]:
				_escenario(e, s)
	for s: Dictionary in datos["canciones"]:
		_cancion(s)
	print("COVERS LISTO")
	get_tree().quit()


static func _v(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


func _cuadros(sf: SpriteFrames, hoja: Texture2D, nombre: StringName, lista: Array, fps: float, bucle: bool, hechos: Dictionary) -> void:
	sf.add_animation(nombre)
	sf.set_animation_speed(nombre, fps)
	sf.set_animation_loop(nombre, bucle)
	for q: Array in lista:
		var clave := str(q)
		if not hechos.has(clave):
			var t := AtlasTexture.new()
			t.atlas = hoja
			t.region = Rect2(q[0], q[1], q[2], q[3])
			t.margin = Rect2(q[4], q[5], q[6] - q[2], q[7] - q[3])
			t.filter_clip = true
			hechos[clave] = t
		sf.add_frame(nombre, hechos[clave])


func _pista(a: Animation, ruta: String, valor: Variant, discreta: bool) -> void:
	var t := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t, ruta)
	if discreta:
		a.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE)
	a.track_insert_key(t, 0.0, valor)


func _animacion(nombre: StringName, largo: float, desfase: Vector2, corre: bool) -> Animation:
	var a := Animation.new()
	a.length = maxf(largo, 0.001)
	_pista(a, "Sprite:animation", nombre, true)
	_pista(a, "Sprite:frame", 0, true)
	_pista(a, "Sprite:offset", desfase, false)
	var t := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(t, "Sprite")
	a.track_insert_key(t, 0.0, {"method": &"play", "args": [&"", 1.0, false]} if corre else {"method": &"pause", "args": []})
	return a


## La raiz del personaje es su posicion de Psych (esquina, no pies): el dibujo se acomoda dentro.
func _armar(ident: String, sf: SpriteFrames, biblioteca: AnimationLibrary, escala: float, origen: Vector2, inicial: Vector2) -> Character:
	var raiz := Node2D.new()
	raiz.name = ident.to_pascal_case()
	raiz.set_script(load("res://engine/gameplay/characters/character.gd"))
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = sf
	sprite.animation = &"idle"
	sprite.centered = false
	sprite.scale = Vector2(escala, escala)
	sprite.position = -origen * (escala - 1.0)
	sprite.offset = inicial
	raiz.add_child(sprite)
	sprite.owner = raiz
	var reproductor := AnimationPlayer.new()
	reproductor.name = "AnimationPlayer"
	reproductor.add_animation_library(&"", biblioteca)
	raiz.add_child(reproductor)
	reproductor.owner = raiz
	var foco := Marker2D.new()
	foco.name = "CameraOffset"
	raiz.add_child(foco)
	foco.owner = raiz
	raiz.sprite = sprite
	raiz.animation_player = reproductor
	raiz.camera_offset = foco
	return raiz as Character


func _personaje(p: Dictionary) -> void:
	var carpeta := "%s/personajes/%s" % [C, p["id"]]
	var hoja: Texture2D = load(carpeta + "/sprites.png")
	var escala: float = p["escala"]
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	var biblioteca := AnimationLibrary.new()
	var hechos: Dictionary = {}
	var inicial := Vector2.ZERO
	for a: Dictionary in p["anims"]:
		var nombre := StringName(a["n"])
		var desfase := -_v(a["off"]) / escala
		_cuadros(sf, hoja, nombre, a["c"], a["fps"], a["bucle"], hechos)
		biblioteca.add_animation(nombre, _animacion(nombre, (a["c"] as Array).size() / float(a["fps"]), desfase, true))
		if nombre == &"idle":
			inicial = desfase
	biblioteca.add_animation(&"RESET", _animacion(&"idle", 0.001, inicial, false))
	ResourceSaver.save(sf, carpeta + "/sprites.res", ResourceSaver.FLAG_COMPRESS)
	var icono := HealthIcon.new()
	icono.texture = load(carpeta + "/icono.png") if p["icono"] else load(MOD + "/characters/silver_bf/icon.png")
	icono.texture_frames = Vector2i(2, 1)
	icono.color = Color(String(p["color"]))
	ResourceSaver.save(icono, carpeta + "/icono.tres")
	var raiz := _armar(p["id"], load(carpeta + "/sprites.res"), biblioteca, escala, _v(p["origen"]), inicial)
	raiz.icon = load(carpeta + "/icono.tres")
	raiz.starts_as_player = p["jugador"]
	raiz.sing_steps = p["canto"]
	if p.has("baila"):
		var pasos: Array[StringName] = []
		for paso: String in p["baila"]:
			pasos.push_back(StringName(paso))
		raiz.dance_steps = pasos
	if p["jugador"]:
		raiz.death_character = "%s/%s.tscn" % [carpeta, p["id"]]
	_guardar(raiz, "%s/%s.tscn" % [carpeta, p["id"]])


## Lugar vacio para la cancion que no tiene tercer personaje.
func _nadie() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(C + "/personajes/nadie"))
	var imagen := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	sf.add_animation(&"idle")
	sf.add_frame(&"idle", ImageTexture.create_from_image(imagen))
	var biblioteca := AnimationLibrary.new()
	biblioteca.add_animation(&"idle", _animacion(&"idle", 0.1, Vector2.ZERO, false))
	_guardar(_armar("nadie", sf, biblioteca, 1.0, Vector2.ZERO, Vector2.ZERO), C + "/personajes/nadie/nadie.tscn")
	lugar_de["nadie"] = Vector2.ZERO


func _escenario(e: Dictionary, s: Dictionary) -> void:
	var carpeta := "%s/escenarios/%s" % [C, e["id"]]
	var raiz := Node2D.new()
	raiz.name = "Stage"
	raiz.set_script(load("res://engine/gameplay/stages/stage.gd"))
	raiz.default_zoom = e["zoom"]
	var negro := ColorRect.new()
	negro.name = "Negro"
	negro.color = Color.BLACK
	negro.position = Vector2(-4000.0, -4000.0)
	negro.size = Vector2(10000.0, 9000.0)
	negro.z_index = -20
	raiz.add_child(negro)
	negro.owner = raiz
	# Capas del escenario de Codename; «scroll» es cuanto siguen a la camara (lo mueve covers/cover.gd).
	var numero := 0
	for capa: Dictionary in e["capas"]:
		var fijo := Sprite2D.new()
		fijo.name = String(capa["nombre"]).to_pascal_case()
		fijo.texture = load("%s/%s.png" % [carpeta, capa["archivo"]])
		fijo.centered = false
		fijo.scale = Vector2.ONE * float(capa["escala"])
		# Codename agranda las capas desde su centro, no desde la esquina.
		fijo.position = _v(capa["pos"]) - fijo.texture.get_size() * (float(capa["escala"]) - 1.0) * 0.5
		fijo.z_index = -10 + numero
		fijo.set_meta(&"scroll", float(capa["scroll"]))
		fijo.set_meta(&"base", fijo.position)
		if capa["apagada"]:
			fijo.modulate.a = 0.0
		raiz.add_child(fijo)
		fijo.owner = raiz
		numero += 1
	# La amiga es la Girlfriend del mod de Var (horneada desde su atlas), puesta como en Codename.
	var con_amiga: bool = s["amiga"] != ""
	var lugar_amiga: Vector2 = (_v(e["amiga"]) + lugar_de["gf_var"] + _v(e.get("ajuste_amiga", [0, 0]))) if con_amiga else Vector2.ZERO
	var foco_rival: Vector2 = _v(e["rival"]) + foco_de[s["rival"]]
	var foco_jugador: Vector2 = _v(e["jugador"]) + foco_de[s["jugador"]]
	var puntos := [
		["SpectatorSpawn", GF if con_amiga else "%s/personajes/nadie/nadie.tscn" % C, lugar_amiga, (foco_rival + foco_jugador) / 2.0, 10],
		["OpponentSpawn", "%s/personajes/%s/%s.tscn" % [C, s["rival"], s["rival"]], _v(e["rival"]) + lugar_de[s["rival"]], foco_rival, 20],
		["PlayerSpawn", "%s/personajes/%s/%s.tscn" % [C, s["jugador"], s["jugador"]], _v(e["jugador"]) + lugar_de[s["jugador"]], foco_jugador, 30]]
	var nodos: Array[Node] = []
	for q: Array in puntos:
		var lugar := Marker2D.new()
		lugar.name = q[0]
		lugar.set_script(load("res://engine/gameplay/stages/character_preview.gd"))
		lugar.position = q[2]
		lugar.z_index = q[4]
		lugar.character_path = q[1]
		raiz.add_child(lugar)
		lugar.owner = raiz
		var foco := Marker2D.new()
		foco.name = "CameraOffset"
		foco.position = q[3] - lugar.position
		lugar.add_child(foco)
		foco.owner = raiz
		lugar.custom_camera_offset = foco
		nodos.push_back(lugar)
	raiz.spawn_spectator = nodos[0]
	raiz.spawn_opponent = nodos[1]
	raiz.spawn_player = nodos[2]
	_guardar(raiz, "%s/stage_%s.tscn" % [carpeta, s["id"]])


func _cancion(s: Dictionary) -> void:
	var carpeta := "%s/canciones/%s" % [C, s["id"]]
	var quien := func(id: String) -> PackedScene: return load("%s/personajes/%s/%s.tscn" % [C, id, id])
	var r := SongAssets.new()
	r.player = quien.call(s["jugador"])
	r.opponent = quien.call(s["rival"])
	r.spectator = load(GF) if s["amiga"] != "" else quien.call("nadie")
	r.stage = load("%s/escenarios/%s/stage_%s.tscn" % [C, s["escenario"], s["id"]])
	r.scripts = [load(C + "/cover.tscn")] as Array[PackedScene]
	# Interfaz y notas propias del mod de Var (pedido del usuario), no las de Silver.
	r.hud = load(C + "/hud_var.tscn")
	r.hud_skin = load(C + "/estilo/hud_skin.tres")
	r.player_note_skin = load(C + "/estilo/note_skin.tres")
	r.opponent_note_skin = r.player_note_skin
	ResourceSaver.save(r, carpeta + "/assets.tres")
	var meta := SongMetadata.new()
	meta.display_name = StringName(s["nombre"])
	meta.icon = load("%s/personajes/%s/icono.tres" % [C, s["rival"]])
	meta.difficulties = PackedStringArray(["hard"])
	ResourceSaver.save(meta, carpeta + "/meta.tres")


## Notas, salpicaduras, calificaciones y cuenta regresiva de «Vs Var Overhaul».
func _estilo(e: Dictionary) -> void:
	var carpeta := C + "/estilo"
	var hojas := {"receptores": ["notas.png", "receptors.res"], "notas": ["notas.png", "notes.res"], "salpicaduras": ["salpicaduras.png", "splashes.res"]}
	for clave: String in hojas:
		var sf := SpriteFrames.new()
		sf.remove_animation(&"default")
		var hechos: Dictionary = {}
		for nombre: String in e[clave]:
			_cuadros(sf, load("%s/%s" % [carpeta, hojas[clave][0]]), StringName(nombre), e[clave][nombre], 24.0, false, hechos)
		ResourceSaver.save(sf, "%s/%s" % [carpeta, hojas[clave][1]], ResourceSaver.FLAG_COMPRESS)
	var notas := NoteSkin.new()
	notas.receptor_frames = load(carpeta + "/receptors.res")
	notas.note_frames = load(carpeta + "/notes.res")
	notas.splash_frames = load(carpeta + "/splashes.res")
	notas.sustain_alpha = 0.9
	notas.sustain_size = 50.0
	notas.sustain_tail_size = 50.0
	notas.sustain_tile_texture = true
	ResourceSaver.save(notas, carpeta + "/note_skin.tres")
	var hud := HUDSkin.new()
	hud.marvelous = load(carpeta + "/sick.png")
	hud.sick = load(carpeta + "/sick.png")
	hud.good = load(carpeta + "/good.png")
	hud.bad = load(carpeta + "/bad.png")
	hud.shit = load(carpeta + "/shit.png")
	hud.combo_atlas = load(carpeta + "/combo.png")
	var texturas: Array[Texture2D] = [null, load(carpeta + "/ready.png"), load(carpeta + "/set.png"), load(carpeta + "/go.png")]
	hud.countdown_textures = texturas
	var sonidos: Array[AudioStream] = [load(carpeta + "/intro3.ogg"), load(carpeta + "/intro2.ogg"), load(carpeta + "/intro1.ogg"), load(carpeta + "/introGo.ogg")]
	hud.countdown_sounds = sonidos
	hud.pause_menu = load(MOD + "/menus/pausa.tscn")
	ResourceSaver.save(hud, carpeta + "/hud_skin.tres")


func _guardar(raiz: Node, ruta: String) -> void:
	var escena := PackedScene.new()
	escena.pack(raiz)
	var error := ResourceSaver.save(escena, ruta)
	if error != OK:
		push_error("No se pudo guardar %s (%d)" % [ruta, error])
	raiz.free()
