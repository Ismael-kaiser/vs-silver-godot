extends Node
## Intro de Chaotic Zone (pedido de Damon, port de prepararEntrada/moverEntrada y de ojos-silver.hxc):
## todo negro; los tres un instante dibujados en lineas; luego a color BF, GF destella, Silver, vuelve GF, cada uno
## bajo una luz blanca de fondo de mar; con los golpes quedan otra vez en lineas con los ojos brillando;
## se apagan los cuerpos, quedan solo los ojos, y entra el escenario con una onda.
## ISRA Y ALE. Para Alejandra Fulguera.

const S := "res://mods/vs_silver/shaders/"

var guion: FunkinScript
var activa: bool = false
var hay: bool = false
var primer_destello: float = 0.0
var golpe: float = 0.0
var fin: float = 0.0
var fin_apertura: float = 0.0
var telon: Sprite2D
var ventanas: Sprite2D
var luz_ventanas: ShaderMaterial
## Por personaje: {q, s (pieza de luz), m (material)}
var lamparas: Array[Dictionary] = []
## Por personaje: {c (personaje), s (ojos)}
var ojos: Array[Dictionary] = []
var destello: AnimatedSprite2D
var material_destello: ShaderMaterial
## Opacidad de cada personaje durante la intro (la lee silver.gd al pintarlos).
var alfa: Dictionary = {"bf": 1.0, "gf": 1.0, "dad": 1.0}
var linea: float = 0.0
var franja: float = 0.0
var cine: float = 0.0
var hud_alfa: float = 1.0
var flash: float = 0.0
var onda := Vector3.ZERO
## Pedido de Damon: acercamiento de la camara que pone la intro (silver.gd lo multiplica en su «acerca»). 1 = normal.
const ZOOM_INTRO := 0.15
var zoom: float = 1.0
## Pedido de Damon: a quien enfoca la camara durante la intro (0 Boyfriend; -1 = lo que diga el chart).
var foco: int = -1


func _material(nombre: String, hoja: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(S + nombre + ".gdshader")
	m.set_shader_parameter(&"bitmap", hoja)
	return m


static func sube_baja(t: float, a: float, b: float, c: float, d: float) -> float:
	if t <= a or t >= d:
		return 0.0
	if t < b:
		return (t - a) / (b - a)
	if t <= c:
		return 1.0
	return 1.0 - (t - c) / (d - c)


static func suave(t: float, inicio: float, final: float) -> float:
	var k := clampf((t - inicio) / (final - inicio), 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func armar(script: FunkinScript) -> void:
	SilverCanal.uno().pose_lista.connect(alinear_ojos)
	guion = script
	var cancion := String(Game.load_settings[&"song_name"])
	if cancion != "chaotic_zone" or not guion.canales.has("glitch") or not guion.canales.has("destello"):
		return
	primer_destello = guion.canales["destello"][0]["t"]
	golpe = guion.canales["glitch"][0]["t"]
	if golpe <= primer_destello:
		return
	fin_apertura = primer_destello
	for e: Dictionary in guion.canales.get("barras", []):
		if float(e["a"]) == 0.0 and e["t"] < primer_destello:
			fin_apertura = minf(fin_apertura, e["t"] + e["s"] * 1000.0)
	fin = golpe + 940.0
	hay = true
	var etapa: Node = guion.stage
	var imagen := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	imagen.fill(Color.WHITE)
	var blanco := ImageTexture.create_from_image(imagen)

	var fija := Parallax2D.new()
	fija.scroll_scale = Vector2.ZERO
	etapa.add_child(fija)
	telon = Sprite2D.new()
	telon.texture = blanco
	telon.centered = false
	telon.modulate = Color.BLACK
	telon.scale = Vector2(7680.0, 4320.0)
	telon.position = Vector2(-3200.0, -1800.0)
	telon.z_index = 70
	fija.add_child(telon)

	# Ventanas de los edificios: cada una se prende y destella a su ritmo sobre el negro.
	var edificios: Sprite2D = etapa.get_node_or_null(^"Edificios/Sprite")
	if edificios:
		ventanas = Sprite2D.new()
		ventanas.texture = load("res://mods/vs_silver/stages/ventanas_sunset.png")
		ventanas.centered = false
		ventanas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ventanas.scale = edificios.scale * 2.0
		ventanas.position = edificios.position
		ventanas.z_as_relative = false
		ventanas.z_index = 71
		luz_ventanas = _material("ventanas", ventanas.texture)
		ventanas.material = luz_ventanas
		ventanas.visible = false
		edificios.get_parent().add_child(ventanas)

	var lista := {"gf": guion.spectator, "dad": guion.opponent, "bf": guion.player}
	for q: String in lista:
		var c: Character = lista[q]
		if not is_instance_valid(c) or not (c.sprite is AnimatedSprite2D):
			continue
		var dibujo: AnimatedSprite2D = c.sprite
		var cuadro := dibujo.sprite_frames.get_frame_texture(dibujo.animation, dibujo.frame)
		var ancho_c: float = cuadro.get_width() * absf(dibujo.global_scale.x)
		# Luz de fondo de mar: rayos blancos que bajan desde arriba y dejan su red de luz en el piso.
		var ancho := maxf(1100.0, ancho_c * 2.6)
		var alto := 1900.0
		var foco := Sprite2D.new()
		foco.texture = blanco
		foco.centered = false
		foco.scale = Vector2(ancho, alto)
		# La lampara va sobre el centro del dibujo, no sobre el punto del personaje (los sprites nuevos no estan centrados).
		var centro_x := c.global_position.x
		if cuadro:
			var local := dibujo.offset + cuadro.get_size() / 2.0
			centro_x = (dibujo.get_global_transform() * local).x
		foco.position = Vector2(centro_x - ancho / 2.0, c.global_position.y - alto * 0.93)
		foco.z_index = maxi(72, c.z_index - 1)
		var haz := _material("lampara", blanco)
		foco.material = haz
		foco.visible = false
		etapa.add_child(foco)
		lamparas.push_back({"q": q, "s": foco, "m": haz, "c": c, "ancho": ancho})

		var ruta := c.scene_file_path.get_base_dir() + "/ojos.res"
		if not ResourceLoader.exists(ruta):
			continue
		var par: Array[AnimatedSprite2D] = []
		for i: int in (2 if q == "dad" else 1):
			var s := AnimatedSprite2D.new()
			s.sprite_frames = load(ruta)
			s.centered = false
			s.z_as_relative = false
			s.z_index = 901 + i
			s.visible = false
			c.add_child(s)
			par.push_back(s)
		ojos.push_back({"c": c, "s": par[0]})
		if q == "dad":
			# Copia de los ojos de Silver que solo suma luz (halo) durante el destello.
			destello = par[1]
			material_destello = _material("destello_ojos", (destello.sprite_frames.get_frame_texture(destello.sprite_frames.get_animation_names()[0], 0) as AtlasTexture).atlas)
			destello.material = material_destello


## Pone los ojos sobre el personaje, en el mismo cuadro de su animacion.
func _alinear(s: AnimatedSprite2D, c: Character) -> bool:
	var dibujo: AnimatedSprite2D = c.sprite
	if not s.sprite_frames.has_animation(dibujo.animation) or dibujo.frame >= s.sprite_frames.get_frame_count(dibujo.animation):
		s.visible = false
		return false
	s.visible = c.visible
	s.animation = dibujo.animation
	s.frame = dibujo.frame
	s.position = dibujo.position
	s.scale = dibujo.scale
	s.offset = dibujo.offset
	s.flip_h = dibujo.flip_h
	return true


## Se llama justo antes de dibujar, con el cuadro final de cada animacion.
func alinear_ojos(t: float) -> void:
	if not hay:
		return
	# Los ojos brillan con los golpes y siguen solos en la oscuridad hasta que entra el escenario.
	var brillo := suave(t, 11350.0, 11650.0) * (1.0 - suave(t, 13150.0, 13450.0))
	for p: Dictionary in ojos:
		var s: AnimatedSprite2D = p["s"]
		if brillo > 0.0:
			_alinear(s, p["c"])
		else:
			s.visible = false
		s.modulate.a = brillo
	if destello:
		# El destello sube rapido, llega a su punto justo antes de que entre el escenario y se apaga con el.
		var fuerza := suave(t, 12650.0, 12950.0) * (1.0 - suave(t, 12950.0, 13350.0))
		if fuerza <= 0.0:
			destello.visible = false
		elif _alinear(destello, guion.opponent):
			material_destello.set_shader_parameter(&"uFuerza", fuerza)


func mover(t: float) -> void:
	if not hay:
		return
	var dentro := t < fin
	if not dentro and not activa and not telon.visible:
		return
	if not dentro and activa:
		_terminar()
	activa = dentro
	if dentro:
		_patron(t)
	var transicion := maxf(0.0, (t - golpe) / 1000.0)
	var mezcla := 1.0 - _curva("sineInOut", transicion / 0.38)
	telon.modulate.a = mezcla
	telon.visible = mezcla > 0.0
	# Las notas y el resto de la interfaz vuelven con la escena.
	hud_alfa = 1.0 if t < 0.0 else _curva("sineInOut", (transicion - 0.20) / 0.34)
	# Las franjas se abren en el primer segundo y llevan una linea blanca en su orilla.
	franja = 360.0 * (1.0 - _curva("quadOut", t / minf(fin_apertura, 1100.0))) if dentro else 0.0
	cine = _curva("quadInOut", (360.0 - franja) / 18.0) * _curva("quadInOut", franja / 22.0) if dentro else 0.0
	# Nota del usuario (0:00): al empezar todo esta completamente oscuro, sin la linea blanca de las franjas.
	cine *= _curva("sineInOut", (t - 900.0) / 300.0)

	flash = 0.0
	if t >= primer_destello and t < golpe + 70.0:
		var e: Dictionary = guion.ultimo("destello", t)
		var resta := maxf(0.0, 1.0 - (t - e["t"]) / 215.0)
		# Destello de pantalla suave: el fondo sigue negro y lucen los destellos blancos.
		flash = resta * resta * 0.24
	# Pedido de Damon: al principio se ve lejos; cuando aparece Boyfriend la camara lo enfoca y se acerca, igual con
	# Silver (se abre un poco en el paneo y vuelve a cerrar), y se aleja con los destellos: al entrar el escenario ya es 1.
	var cerca := suave(t, 3290.0, 4490.0) - 0.5 * suave(t, 9860.0, 10210.0) * (1.0 - suave(t, 10210.0, 11000.0))
	zoom = 1.0 + ZOOM_INTRO * cerca * (1.0 - suave(t, primer_destello, golpe)) if dentro else 1.0
	foco = 0 if dentro and t >= 3200.0 and t < 9860.0 else -1
	onda = Vector3.ZERO
	if t >= golpe and dentro:
		var pega := _curva("quadOut", transicion / 0.13) * (1.0 - _curva("sineInOut", (transicion - 0.13) / 0.72))
		onda = Vector3(1.0 - _curva("sineInOut", transicion / 0.94), transicion, pega * 0.34)


func _curva(f: String, k: float) -> float:
	return guion.curva(f, k)


func _patron(t: float) -> void:
	var g := golpe
	var todos := sube_baja(t, 1000.0, 1250.0, 1700.0, 2000.0)
	var apaga := g - 850.0
	# Dibujo en lineas (cuerpo negro con su contorno claro): al principio y mientras brillan los ojos.
	linea = 1.0 if (t >= 1000.0 and t < 2000.0) or (t >= 11510.0 and t < apaga + 250.0) else 0.0
	if ventanas:
		var ve := sube_baja(t, 300.0, 1500.0, g - 150.0, g + 150.0)
		ventanas.visible = ve > 0.0
		if ve > 0.0:
			# Nota del usuario (0:03): en estas escenas el fondo va opaco, las ventanas apenas se ven.
			luz_ventanas.set_shader_parameter(&"uFuerza", ve * 0.35)
			luz_ventanas.set_shader_parameter(&"uTiempo", t / 1000.0)
	for q: String in alfa:
		var a := 1.0
		if t < g:
			if q == "bf":
				a = maxf(todos, sube_baja(t, 3290.0, 3640.0, apaga, apaga + 250.0))
			elif q == "gf":
				a = maxf(todos, maxf(sube_baja(t, 6580.0, 6830.0, 7100.0, 7400.0), sube_baja(t, 11510.0, 11810.0, apaga, apaga + 250.0)))
			else:
				a = maxf(todos, sube_baja(t, 9860.0, 10210.0, apaga, apaga + 250.0))
		alfa[q] = a
		# La luz se prende con el personaje a color; en el dibujo en lineas queda apagada.
		for l: Dictionary in lamparas:
			if l["q"] != q:
				continue
			var fuerza := a if t < g and linea < 0.5 else 0.0
			# Pedido de Damon: el piso iluminado tambien parpadea un poco con el parpadeo. En los destellos la luz ya esta
			# apagada (dibujo en lineas), asi que titila una vez justo antes del primero: baja ~20 % y vuelve en 0.15 s.
			fuerza *= 1.0 - 0.30 * sube_baja(t, primer_destello - 185.0, primer_destello - 110.0, primer_destello - 110.0, primer_destello - 35.0)
			l["s"].visible = fuerza > 0.0
			if fuerza > 0.0:
				# Sigue el centro del dibujo tal como se ve ahora (con el desfase de su animacion).
				var pc: Character = l["c"]
				if is_instance_valid(pc) and pc.sprite is AnimatedSprite2D:
					var dib: AnimatedSprite2D = pc.sprite
					var cq := dib.sprite_frames.get_frame_texture(dib.animation, dib.frame)
					if cq:
						var cx: float = (dib.get_global_transform() * (dib.offset + cq.get_size() / 2.0)).x
						l["s"].position.x = cx - float(l["ancho"]) / 2.0
				l["m"].set_shader_parameter(&"uTiempo", t / 1000.0)
				l["m"].set_shader_parameter(&"uFuerza", fuerza)


func _terminar() -> void:
	if ventanas:
		ventanas.visible = false
	for l: Dictionary in lamparas:
		l["s"].visible = false
	for q: String in alfa:
		alfa[q] = 1.0
	linea = 0.0
	zoom = 1.0
	foco = -1


# Para Ale: aunque todo empiece a oscuras, tus ojos son lo primero que busco. Te amo. Isra.
