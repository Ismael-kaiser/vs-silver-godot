extends Node
## Fondos que tapan el escenario (port de armarEtapa/moverEtapa del mod):
## «negro» = otra galaxia con su piso lunar; «blanco» = viaje en el tiempo; «luz» = fondo de color con particulas.

const F := "res://mods/vs_silver/fondos/"
const S := "res://mods/vs_silver/shaders/"
const LUCES: Array[Color] = [Color("31a2fd"), Color("31fd8c"), Color("fb33f5"), Color("fd4531"), Color("fba633")]
const CAPAS_ESCENARIO: Array[String] = ["Cielo", "Nubes", "Mar", "Edificios", "Arena", "Madera"]

var guion: FunkinScript
var etapa: Node
var camara: Camera2D
## Pegado a la pantalla (scrollFactor 0), pegado solo en horizontal (0, 0.75) y con el piso (0.97).
var fija: Parallax2D
var media: Parallax2D
var suelo_capa: Parallax2D
var blanco_hoja: Texture2D

var negro: Sprite2D
var cielo_cosmico: ShaderMaterial
var piso: Sprite2D
var cono: Sprite2D
var anillos: Sprite2D
var luz_anillos: ShaderMaterial
var blanco: Sprite2D
var viaje_luz: ShaderMaterial
var piso_tiempo: Sprite2D
var tiempo_piso: ShaderMaterial
var degradado: Sprite2D
var fondo_particulas: Sprite2D
var franja: Sprite2D
var estrellas_finas: Sprite2D
var estrellas_cerca: Sprite2D
var piso_estrellas: Sprite2D
var flotantes: Array[Dictionary] = []
## Mejoras con particulas de Godot: polvo de luz que flota todo el tiempo y un estallido en cada golpe.
var polvo: GPUParticles2D
var estallido: GPUParticles2D
var material_estallido: ParticleProcessMaterial
## Como el GIF de referencia de Damon: una franja de luz en el horizonte con motas brillantes que nacen en ella
## y se abren hacia arriba y hacia abajo; abajo es su reflejo en el piso, que brilla.
var banda: Sprite2D
var brillo_piso: Sprite2D
var motas_banda: GPUParticles2D
## Reflejos de los personajes en el piso: {c, s, m}.
var reflejos: Array[Dictionary] = []
var fuerza_reflejo: float = 0.0
var color_reflejo := Vector3(1.0, 1.0, 1.0)
var segundos_reflejo: float = 0.0
var cursor: int = 0
var por_flotar: int = 0
var ultimo_golpe: float = -1.0
var centro_galaxia: float = 640.0
var aurora_ve: float = 0.0
var tapado: bool = false
var hay_negro: bool = false
var hay_chispa: bool = false
## Modo fijo (telefono y «Efectos ligeros»): el cielo de auroras, que son luces suaves, se dibuja en un lienzo
## chico (800 x 480) y se agranda; medido en el telefono, a pantalla completa costaba 29 ms por cuadro.
## Ademas el escenario de siempre no se pinta mientras ese cielo lo tapa entero.
var fijo: bool = false
var lienzo_aurora: SubViewport
var foto_negro: Texture2D
var aurora_en_bajo: bool = false
## Cielos ya dibujados en la Mac (pedido del usuario: que el telefono solo muestre imagenes). Las auroras del
## escenario de particulas y el cielo de la galaxia vienen en fases que se funden (shaders/fases.gdshader); las
## dibuja `--hornear-fondos` (herramientas/hornear_planos.sh) y quedan en mods/vs_silver/horneado/.
## El agujero negro (sus anillos) sigue en vivo. Prueba: --sin-fases usa lo de antes.
const HORNEADO := "res://mods/vs_silver/horneado/"
const FASES_CIELO := 16
const CICLO_CIELO := 8.0
## Fuerza con que se dibujaron las auroras: la de cada momento se pone con el brillo de la pieza.
const AURORA_HORNEADA := 0.612
## Cuanto cielo de galaxia se dibuja, en pantallas: de ancho alcanza para telefonos anchos y para lo que la
## camara lo corre a los lados.
const VENTANA_GALAXIA := Vector2(1.7, 1.1)
var fases_aurora: Array[Texture2D] = []
var fases_galaxia: Array[Texture2D] = []
var material_fases: ShaderMaterial
var salto_visto: float = 0.0
## Viaje a la velocidad de la luz (fondo blanco): va mucho mas rapido, asi que lleva mas fases y una vuelta corta.
const FASES_VIAJE := 48
const CICLO_VIAJE := 4.0
var fases_viaje: Array[Texture2D] = []
var material_viaje: ShaderMaterial


## Modo fijo con los cielos ya dibujados: la pieza del cielo solo muestra dos fases fundidas. Con luces de colores
## son las auroras (la pieza entera, que sube y baja con el piso); en la galaxia es el cielo en blanco y negro,
## que siempre llena la pantalla aunque la camara se acerque o se aleje.
func _cielo_fijo(segundos: float, kn: float, luz: int, corre: float, sube: float) -> void:
	var fase := fposmod(segundos, CICLO_CIELO) / CICLO_CIELO * FASES_CIELO
	var lista := fases_aurora if luz >= 0 else fases_galaxia
	var a: Texture2D = lista[int(fase) % FASES_CIELO]
	negro.texture = a
	negro.material = material_fases
	negro.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	material_fases.set_shader_parameter(&"u_a", a)
	material_fases.set_shader_parameter(&"u_b", lista[(int(fase) + 1) % FASES_CIELO])
	material_fases.set_shader_parameter(&"u_mezcla", fase - floorf(fase))
	if luz >= 0:
		negro.scale = Vector2(4000.0, 2400.0) / a.get_size()
		negro.position = Vector2(-1360.0 - corre, -840.0 - sube * 0.75)
		var brillo := (aurora_ve * 0.68 if fondo_particulas != null else aurora_ve) / AURORA_HORNEADA
		negro.modulate = Color(brillo, brillo, brillo, 1.0)
		material_fases.set_shader_parameter(&"u_blanco", 0.0)
	else:
		var medida := VENTANA_GALAXIA * Vector2(1280.0, 720.0) / camara.zoom.x
		negro.scale = medida / a.get_size()
		negro.position = Vector2(640.0 - corre, 360.0) - medida / 2.0
		negro.modulate = Color(1.0, 1.0, 1.0, kn)
		material_fases.set_shader_parameter(&"u_blanco", pow(salto_visto, 5.0))


## En la computadora, con --hornear-fondos: dibuja las fases de los cielos con los mismos sombreadores de siempre
## (espacio.gdshader y viaje_luz.gdshader) y las guarda. Cada fase mezcla dos vueltas para que el ciclo cierre sin
## salto; el viaje, que va rapido, mezcla ademas dos instantes seguidos (un poco de barrido).
func _hornear_cielos() -> void:
	var carpeta := ProjectSettings.globalize_path(HORNEADO)
	DirAccess.make_dir_recursive_absolute(carpeta)
	var foto: Texture2D = load(F + "ton_618.png")
	for modo: String in ["aurora", "galaxia", "viaje"]:
		var medida := Vector2i(1000, 600)
		var fases := FASES_CIELO
		var ciclo := CICLO_CIELO
		var hoja := foto
		var base: ShaderMaterial = cielo_cosmico
		# Instantes que se mezclan en cada fase: esta vuelta y la anterior.
		var barrido: Array[float] = [0.0]
		if modo == "galaxia":
			medida = Vector2i(1958, 713)
		elif modo == "viaje":
			medida = Vector2i(960, 576)
			fases = FASES_VIAJE
			ciclo = CICLO_VIAJE
			hoja = load(F + "galaxia_cielo.png")
			base = viaje_luz
			barrido = [0.0, 1.0 / 24.0]
		var lienzo := SubViewport.new()
		lienzo.size = medida
		lienzo.transparent_bg = false
		lienzo.disable_3d = true
		lienzo.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(lienzo)
		var copias: Array[ShaderMaterial] = []
		var piezas: Array[Sprite2D] = []
		for i: int in 2 * barrido.size():
			var s := Sprite2D.new()
			s.texture = hoja
			s.centered = false
			if modo == "galaxia":
				# Solo la ventana del cielo que llega a verse.
				var parte := VENTANA_GALAXIA / Vector2(4000.0 / 1280.0, 2400.0 / 720.0)
				s.region_enabled = true
				s.region_rect = Rect2((Vector2(0.5, 0.5) - parte / 2.0) * hoja.get_size(), parte * hoja.get_size())
				s.scale = Vector2(medida) / s.region_rect.size
			else:
				s.scale = Vector2(medida) / hoja.get_size()
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			var m: ShaderMaterial = base.duplicate()
			if modo != "viaje":
				m.set_shader_parameter(&"uZoom", 1.0)
				m.set_shader_parameter(&"uSalto", 0.0)
				m.set_shader_parameter(&"uAurora", AURORA_HORNEADA if modo == "aurora" else 0.0)
				m.set_shader_parameter(&"uFuerza", 0.0 if modo == "aurora" else 1.0)
				m.set_shader_parameter(&"uPiso", (755.0 + 840.0) / 2400.0)
			s.material = m
			lienzo.add_child(s)
			copias.push_back(m)
			piezas.push_back(s)
		for k: int in fases:
			var peso := float(k) / fases
			var momento := 40.0 + ciclo * k / fases
			var n := barrido.size()
			for i: int in copias.size():
				var anterior := i >= n
				copias[i].set_shader_parameter(&"uTiempo", momento + barrido[i % n] - (ciclo if anterior else 0.0))
				# Cada pieza se pinta encima con la transparencia justa para que todas pesen parejo dentro de su
				# vuelta, y la vuelta anterior entre poco a poco.
				var parte_de := float(i % n + 1)
				var alfa := 1.0 / parte_de
				if anterior:
					alfa = peso / (1.0 + float(i - n) * peso)
				copias[i].set_shader_parameter(&"openfl_Alphav", alfa)
				piezas[i].visible = alfa > 0.0
			lienzo.render_target_update_mode = SubViewport.UPDATE_ONCE
			await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().process_frame
			var imagen: Image = lienzo.get_texture().get_image()
			imagen.convert(Image.FORMAT_RGB8)
			imagen.save_png(carpeta + "fondo_%s_%d.png" % [modo, k])
		lienzo.queue_free()
	print("HORNEADO fondos: %d fases de auroras, %d de galaxia y %d del viaje" % [FASES_CIELO, FASES_CIELO, FASES_VIAJE])
	get_tree().quit()


## Modo fijo: con luces de colores el cielo sale del lienzo chico; en la galaxia (estrellas finas) va directo.
func _aurora_en_bajo(si: bool) -> void:
	if si == aurora_en_bajo:
		return
	aurora_en_bajo = si
	lienzo_aurora.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED
	negro.texture = lienzo_aurora.get_texture() if si else foto_negro
	negro.material = null if si else cielo_cosmico
	negro.scale = Vector2(4000.0, 2400.0) / negro.texture.get_size()
	negro.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if si else CanvasItem.TEXTURE_FILTER_PARENT_NODE


func _material(nombre: String, hoja: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(S + nombre + ".gdshader")
	m.set_shader_parameter(&"bitmap", hoja)
	return m


func _capa(padre: Node, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.z_index = z
	s.visible = false
	padre.add_child(s)
	return s


## Pieza lisa de un tamano dado, como liso() del mod.
func _liso(padre: Node, lugar: Vector2, medida: Vector2, z: int) -> Sprite2D:
	var s := _capa(padre, z)
	s.texture = blanco_hoja
	s.scale = medida
	s.position = lugar
	return s


func _hoja(padre: Node, nombre: String, medida: Vector2, z: int) -> Sprite2D:
	var s := _capa(padre, z)
	s.texture = load(F + nombre + ".png")
	s.scale = medida / s.texture.get_size()
	s.position = Vector2(-1360.0, -840.0)
	return s


func _suma() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func armar(script: FunkinScript) -> void:
	SilverCanal.uno().pose_lista.connect(_al_posar)
	guion = script
	etapa = script.stage
	camara = script.camera
	hay_negro = guion.canales.has("negro")
	hay_chispa = guion.canales.has("chispa")
	if not (hay_negro or guion.canales.has("blanco") or guion.canales.has("luz")):
		return
	var imagen := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	imagen.fill(Color.WHITE)
	blanco_hoja = ImageTexture.create_from_image(imagen)
	fija = Parallax2D.new()
	fija.scroll_scale = Vector2.ZERO
	etapa.add_child(fija)
	media = Parallax2D.new()
	media.scroll_scale = Vector2(0.0, 0.75)
	etapa.add_child(media)
	suelo_capa = Parallax2D.new()
	suelo_capa.scroll_scale = Vector2(0.97, 0.97)
	etapa.add_child(suelo_capa)

	var dad: Node2D = guion.opponent
	var bf: Node2D = guion.player
	var x_silver := dad.global_position.x
	var x_bf := bf.global_position.x
	var centro_piso := (x_silver + x_bf) / 2.0
	centro_galaxia = centro_piso
	var pies := maxf(dad.global_position.y, bf.global_position.y)

	# Fondo negro: la foto de otra galaxia; su sombreador le pone estrellas, luna y auroras.
	negro = _hoja(fija, "ton_618", Vector2(4000.0, 2400.0), 60)
	cielo_cosmico = _material("espacio", negro.texture)
	cielo_cosmico.set_shader_parameter(&"uZoom", 1.0)
	negro.material = cielo_cosmico
	fijo = SilverMenus.efectos_ligeros() and not SilverMenus.args().has("--sin-fijos")
	if fijo:
		foto_negro = negro.texture
		lienzo_aurora = SubViewport.new()
		lienzo_aurora.size = Vector2i(800, 480)
		lienzo_aurora.transparent_bg = true
		lienzo_aurora.disable_3d = true
		lienzo_aurora.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(lienzo_aurora)
		var copia := Sprite2D.new()
		copia.texture = foto_negro
		copia.centered = false
		copia.scale = Vector2(800.0, 480.0) / foto_negro.get_size()
		copia.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		copia.material = cielo_cosmico
		lienzo_aurora.add_child(copia)
	if fijo and not SilverMenus.args().has("--sin-fases") and ResourceLoader.exists(HORNEADO + "fondo_aurora_0.png"):
		for k: int in FASES_CIELO:
			fases_aurora.push_back(load(HORNEADO + "fondo_aurora_%d.png" % k))
			fases_galaxia.push_back(load(HORNEADO + "fondo_galaxia_%d.png" % k))
		material_fases = ShaderMaterial.new()
		material_fases.shader = load(S + "fases.gdshader")
		if ResourceLoader.exists(HORNEADO + "fondo_viaje_0.png"):
			for k: int in FASES_VIAJE:
				fases_viaje.push_back(load(HORNEADO + "fondo_viaje_%d.png" % k))
			material_viaje = material_fases.duplicate()
	if SilverMenus.args().has("--hornear-fondos"):
		get_tree().create_timer(3.0).timeout.connect(_hornear_cielos)
	# Su piso lunar, bajo los pies de los personajes.
	piso = _capa(suelo_capa, 62)
	piso.texture = load(F + "terreno_lunar.png")
	var ancho_piso := ceilf(absf(x_bf - x_silver) + 980.0)
	piso.scale = Vector2(ancho_piso, 334.0) / piso.texture.get_size()
	piso.position = Vector2(centro_piso - ancho_piso / 2.0, pies - 154.0)
	piso.material = _material("suelo_galaxia", piso.texture)
	if hay_negro:
		# El disco de TON 618: un video guardado en una hoja de 10 x 8 celdas, tres cuadros por celda (uno por canal).
		anillos = _capa(fija, 61)
		anillos.texture = load(F + "ton_anillos.png")
		anillos.region_enabled = true
		anillos.region_rect = Rect2(0.0, 0.0, 736.0, 414.0)
		anillos.scale = Vector2(2080.0 / 736.0, 1170.0 / 414.0)
		anillos.position = Vector2(-960.0, -540.0)
		luz_anillos = _material("ton_anillos", anillos.texture)
		luz_anillos.set_shader_parameter(&"uDistorsion", 1.0)
		anillos.material = luz_anillos
		cono = _liso(etapa, Vector2(x_silver - 560.0, dad.global_position.y - 1610.0), Vector2(1120.0, 1750.0), 198)
		cono.material = _material("foco_galaxia", blanco_hoja)
	# Viaje en el tiempo: cielo blanco con estrellas que pasan y un piso de lineas en perspectiva.
	piso_tiempo = _liso(suelo_capa, Vector2(centro_piso - 3600.0, pies - 155.0), Vector2(7200.0, 1040.0), 61)
	tiempo_piso = _material("tiempo", blanco_hoja)
	piso_tiempo.material = tiempo_piso
	blanco = _hoja(fija, "galaxia_cielo", Vector2(4000.0, 2400.0), 60)
	viaje_luz = _material("viaje_luz", blanco.texture)
	blanco.material = viaje_luz
	degradado = _capa(media, 61)
	degradado.texture = load(F + "degradado.png")

	if hay_chispa:
		fondo_particulas = _hoja(fija, "particulas_franja", Vector2(4000.0, 2400.0), 59)
		franja = _capa(fija, 60)
		franja.texture = load(F + "particulas_franja_onda.png")
		franja.centered = true
		franja.region_enabled = true
		franja.region_rect = Rect2(0.0, 0.0, 800.0, 80.0)
		franja.material = _suma()
		estrellas_finas = _hoja(fija, "particulas_destellos_1", Vector2(4000.0, 2400.0), 60)
		estrellas_cerca = _hoja(fija, "particulas_destellos_2", Vector2(4000.0, 2400.0), 60)
		estrellas_finas.material = _suma()
		estrellas_cerca.material = _suma()
		piso_estrellas = _hoja(media, "particulas_piso_estrellado", Vector2(4000.0, 775.0), 61)
		piso_estrellas.position = Vector2(-1360.0, 755.0)
		piso_estrellas.material = _suma()
		_armar_banda()
		_armar_particulas()
		var hoja_particula: Texture2D = load(F + "particula.png")
		var suma := _suma()
		for i: int in 120:
			var s := Sprite2D.new()
			s.texture = hoja_particula
			s.material = suma
			s.z_index = 62
			s.visible = false
			etapa.add_child(s)
			flotantes.push_back({"s": s, "vivo": false, "inicio": 0.0, "espera": 0.0, "dura": 1.0, "alfa": 0.0, "escala": 1.0, "vel": Vector2.ZERO, "acel": Vector2.ZERO, "giro": 0.0})


static func _curva(puntos: Array) -> CurveTexture:
	var c := Curve.new()
	for p: Vector2 in puntos:
		c.add_point(p)
	var t := CurveTexture.new()
	t.curve = c
	return t


static func _rampa(colores: Array, lugares: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.colors = PackedColorArray(colores)
	g.offsets = PackedFloat32Array(lugares)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


func _armar_banda() -> void:
	# Franja: un degradado vertical, muy brillante al centro, que se estira a lo ancho.
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.45), Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.10), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.42, 0.5, 0.58, 0.75, 1.0])
	var tira := GradientTexture2D.new()
	tira.gradient = g
	tira.fill_from = Vector2(0.5, 0.0)
	tira.fill_to = Vector2(0.5, 1.0)
	tira.width = 4
	tira.height = 128
	banda = _capa(media, 62)
	banda.texture = tira
	banda.centered = true
	banda.material = _suma()
	banda.position = Vector2(640.0, 755.0)
	banda.scale = Vector2(1000.0, 2.6)
	# Brillo del piso: el reflejo de la franja, que se alarga hacia abajo.
	var gp := Gradient.new()
	gp.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
	gp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var caida := GradientTexture2D.new()
	caida.gradient = gp
	caida.fill_from = Vector2(0.5, 0.0)
	caida.fill_to = Vector2(0.5, 1.0)
	caida.width = 4
	caida.height = 128
	brillo_piso = _capa(media, 61)
	brillo_piso.texture = caida
	brillo_piso.material = _suma()
	brillo_piso.position = Vector2(-1360.0, 755.0)
	brillo_piso.scale = Vector2(1000.0, 4.2)

	# Motas: nacen sobre la franja y se van despacio hacia arriba y hacia abajo, titilando.
	var dg := Gradient.new()
	dg.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	dg.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	var mota := GradientTexture2D.new()
	mota.gradient = dg
	mota.fill = GradientTexture2D.FILL_RADIAL
	mota.fill_from = Vector2(0.5, 0.5)
	mota.fill_to = Vector2(0.5, 0.0)
	mota.width = 32
	mota.height = 32
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(1900.0, 14.0, 0.0)
	m.direction = Vector3(0.0, -1.0, 0.0)
	m.spread = 180.0
	m.flatness = 0.0
	m.gravity = Vector3.ZERO
	m.initial_velocity_min = 8.0
	m.initial_velocity_max = 120.0
	m.damping_min = 8.0
	m.damping_max = 26.0
	m.scale_min = 0.16
	m.scale_max = 0.85
	m.scale_curve = _curva([Vector2(0.0, 0.0), Vector2(0.12, 1.0), Vector2(0.7, 0.8), Vector2(1.0, 0.0)])
	m.color_ramp = _rampa([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)], [0.0, 0.1, 0.6, 1.0])
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.0
	m.turbulence_noise_scale = 3.0
	m.turbulence_influence_min = 0.03
	m.turbulence_influence_max = 0.10
	motas_banda = GPUParticles2D.new()
	motas_banda.amount = 300
	motas_banda.lifetime = 4.5
	motas_banda.preprocess = 4.5
	motas_banda.texture = mota
	motas_banda.process_material = m
	motas_banda.material = _suma()
	motas_banda.position = Vector2(640.0, 755.0)
	motas_banda.visibility_rect = Rect2(-2100.0, -700.0, 4200.0, 1400.0)
	motas_banda.z_index = 62
	motas_banda.visible = false
	motas_banda.emitting = true
	motas_banda.modulate.a = 0.0
	media.add_child(motas_banda)

	# Reflejo de cada personaje en el piso.
	for c: Character in [guion.spectator, guion.opponent, guion.player]:
		if not is_instance_valid(c) or not (c.sprite is AnimatedSprite2D):
			continue
		var s := AnimatedSprite2D.new()
		s.sprite_frames = (c.sprite as AnimatedSprite2D).sprite_frames
		s.centered = false
		s.visible = false
		var rm := ShaderMaterial.new()
		rm.shader = load(S + "reflejo_piso.gdshader")
		s.material = rm
		c.add_child(s)
		c.move_child(s, 0)
		reflejos.push_back({"c": c, "s": s, "m": rm})


func _al_posar(_t: float) -> void:
	alinear()


## Justo antes de dibujar: cada reflejo copia el cuadro exacto de su personaje, de cabeza bajo sus pies.
func alinear() -> void:
	for r: Dictionary in reflejos:
		var s: AnimatedSprite2D = r["s"]
		var c: Character = r["c"]
		s.visible = fuerza_reflejo > 0.01 and c.visible
		if not s.visible:
			continue
		var d := c.sprite as AnimatedSprite2D
		s.animation = d.animation
		s.frame = d.frame
		s.offset = d.offset
		s.flip_h = d.flip_h
		s.position = Vector2(d.position.x, -d.position.y)
		s.scale = Vector2(d.scale.x, -d.scale.y)
		var m: ShaderMaterial = r["m"]
		var cuadro := d.sprite_frames.get_frame_texture(d.animation, d.frame) as AtlasTexture
		if cuadro:
			var alto := cuadro.atlas.get_height()
			m.set_shader_parameter(&"u_v", Vector2(cuadro.region.position.y / alto, cuadro.region.end.y / alto))
			var ancho_hoja := float(cuadro.atlas.get_width())
			m.set_shader_parameter(&"u_u", Vector2(cuadro.region.position.x / ancho_hoja, cuadro.region.end.x / ancho_hoja))
		m.set_shader_parameter(&"u_fuerza", fuerza_reflejo * d.modulate.a)
		m.set_shader_parameter(&"u_color", color_reflejo)
		m.set_shader_parameter(&"u_tiempo", segundos_reflejo)


func _armar_particulas() -> void:
	var degradado := Gradient.new()
	degradado.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
	degradado.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var mota := GradientTexture2D.new()
	mota.gradient = degradado
	mota.fill = GradientTexture2D.FILL_RADIAL
	mota.fill_from = Vector2(0.5, 0.5)
	mota.fill_to = Vector2(0.5, 0.0)
	mota.width = 32
	mota.height = 32

	# Polvo: motas que suben despacio, titilan y se mecen con turbulencia por toda la pantalla.
	var mp := ParticleProcessMaterial.new()
	mp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mp.emission_box_extents = Vector3(1500.0, 620.0, 0.0)
	mp.direction = Vector3(0.15, -1.0, 0.0)
	mp.spread = 35.0
	mp.initial_velocity_min = 8.0
	mp.initial_velocity_max = 46.0
	mp.gravity = Vector3.ZERO
	mp.scale_min = 0.12
	mp.scale_max = 0.7
	mp.scale_curve = _curva([Vector2(0.0, 0.0), Vector2(0.2, 1.0), Vector2(0.8, 0.9), Vector2(1.0, 0.0)])
	mp.color_ramp = _rampa([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)], [0.0, 0.2, 0.75, 1.0])
	mp.turbulence_enabled = true
	mp.turbulence_noise_strength = 1.6
	mp.turbulence_noise_scale = 2.2
	mp.turbulence_influence_min = 0.05
	mp.turbulence_influence_max = 0.2
	polvo = GPUParticles2D.new()
	polvo.amount = 110
	polvo.lifetime = 6.0
	polvo.preprocess = 6.0
	polvo.texture = mota
	polvo.process_material = mp
	polvo.material = _suma()
	polvo.position = Vector2(640.0, 400.0)
	polvo.visibility_rect = Rect2(-1700.0, -900.0, 3400.0, 1800.0)
	polvo.z_index = 62
	polvo.emitting = true
	polvo.modulate.a = 0.0
	polvo.visible = false
	fija.add_child(polvo)

	# Estallido: en cada echada de particulas, chispas que salen del piso en abanico, frenan y caen.
	material_estallido = ParticleProcessMaterial.new()
	material_estallido.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material_estallido.emission_box_extents = Vector3(1300.0, 12.0, 0.0)
	material_estallido.direction = Vector3(0.0, -1.0, 0.0)
	material_estallido.spread = 55.0
	material_estallido.initial_velocity_min = 260.0
	material_estallido.initial_velocity_max = 760.0
	material_estallido.gravity = Vector3(0.0, 520.0, 0.0)
	material_estallido.damping_min = 40.0
	material_estallido.damping_max = 130.0
	material_estallido.scale_min = 0.2
	material_estallido.scale_max = 0.85
	material_estallido.scale_curve = _curva([Vector2(0.0, 1.0), Vector2(0.6, 0.7), Vector2(1.0, 0.0)])
	material_estallido.color_ramp = _rampa([Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)], [0.0, 0.45, 1.0])
	estallido = GPUParticles2D.new()
	estallido.amount = 90
	estallido.lifetime = 1.25
	estallido.one_shot = true
	estallido.explosiveness = 0.9
	estallido.emitting = false
	estallido.texture = mota
	estallido.process_material = material_estallido
	estallido.material = _suma()
	estallido.position = Vector2(640.0, 760.0)
	estallido.visibility_rect = Rect2(-1700.0, -1200.0, 3400.0, 1500.0)
	estallido.z_index = 63
	media.add_child(estallido)


func mover(t: float, delta: float, kn: float, kb: float, luz: int) -> void:
	if fija == null:
		return
	var segundos: float = (t + guion.calma) / 1000.0
	var lleno := kn >= 1.0 or kb >= 1.0 or (fijo and luz >= 0)
	if lleno != tapado:
		tapado = lleno
		for nombre: String in CAPAS_ESCENARIO:
			var capa: CanvasItem = etapa.get_node_or_null(nombre)
			if capa:
				capa.visible = not lleno
	var scroll := camara.get_screen_center_position() - Vector2(640.0, 360.0)
	var corre := clampf((scroll.x + 640.0 - centro_galaxia) * 0.25, -350.0, 350.0)
	var chispa: Dictionary = guion.ultimo("chispa", t) if luz >= 0 else {}

	blanco.visible = kb > 0.0
	piso_tiempo.visible = kb > 0.0
	if kb > 0.0:
		viaje_luz.set_shader_parameter(&"openfl_Alphav", kb)
		viaje_luz.set_shader_parameter(&"uTiempo", segundos)
		tiempo_piso.set_shader_parameter(&"openfl_Alphav", kb)
		tiempo_piso.set_shader_parameter(&"uTiempo", segundos)
		if not fases_viaje.is_empty():
			# Ya dibujado: la pieza muestra dos fases fundidas.
			var fase_v := fposmod(segundos, CICLO_VIAJE) / CICLO_VIAJE * FASES_VIAJE
			var cuadro_v: Texture2D = fases_viaje[int(fase_v) % FASES_VIAJE]
			blanco.texture = cuadro_v
			blanco.material = material_viaje
			blanco.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			blanco.scale = Vector2(4000.0, 2400.0) / cuadro_v.get_size()
			blanco.modulate = Color(1.0, 1.0, 1.0, kb)
			material_viaje.set_shader_parameter(&"u_a", cuadro_v)
			material_viaje.set_shader_parameter(&"u_b", fases_viaje[(int(fase_v) + 1) % FASES_VIAJE])
			material_viaje.set_shader_parameter(&"u_mezcla", fase_v - floorf(fase_v))

	var con_particulas := luz >= 0 and fondo_particulas != null
	if fondo_particulas:
		for s: Sprite2D in [fondo_particulas, franja, piso_estrellas, banda, brillo_piso]:
			s.visible = con_particulas
		# Las dos capas de destellos pintados (pantalla completa cada una) dejan su lugar a las motas de la franja:
		# se ve como el GIF de Damon y pesa menos.
		estrellas_finas.visible = false
		estrellas_cerca.visible = false
		# Las motas siempre corren (encenderlas adelantaba 4.5 s de golpe y daba un tiron): solo se transparentan.
		motas_banda.visible = true
		if not con_particulas:
			motas_banda.modulate.a = 0.0
		if con_particulas:
			var pulso: float = 0.0 if chispa.is_empty() else exp(-(t - chispa["t"]) / 260.0)
			var base := Vector2(-1360.0 - corre, 755.0 - scroll.y * 0.75 - 1540.0)
			fondo_particulas.position = base
			# Un ciclo de la linea por pulso musical, con mas amplitud al golpe de particulas.
			var compas: float = guion.conductor.beat
			var cuadro := int((compas - floor(compas)) * 24.0)
			franja.region_rect = Rect2(0.0, 80.0 * cuadro, 800.0, 80.0)
			franja.position = base + Vector2(2000.0, 1200.0)
			franja.scale = Vector2(5.0, 2.5 * (0.78 + 0.30 * pulso))
			franja.modulate.a = 0.74 + 0.14 * pulso
			estrellas_finas.position = base + Vector2(160.0 * sin(segundos * 0.22), 24.0 * sin(segundos * 0.71))
			estrellas_cerca.position = base + Vector2(-205.0 * sin(segundos * 0.19), 50.0 * sin(segundos * 0.63 + 1.0))
			estrellas_finas.modulate.a = 0.62 + 0.12 * sin(segundos * 3.1) + 0.19 * pulso
			estrellas_cerca.modulate.a = 0.63 + 0.16 * sin(segundos * 4.6 + 1.4) + 0.17 * pulso
			piso_estrellas.modulate.a = 0.72 + 0.07 * sin(segundos * 2.3) + 0.16 * pulso
			# La franja y su reflejo toman el color de la luz y laten con cada golpe de particulas.
			var tono: Color = LUCES[luz % LUCES.size()]
			var claro := tono.lerp(Color.WHITE, 0.55)
			banda.modulate = Color(claro.r, claro.g, claro.b, 0.80 + 0.20 * pulso)
			banda.scale.y = 2.6 * (1.0 + 0.45 * pulso)
			brillo_piso.modulate = Color(tono.r, tono.g, tono.b, 0.55 + 0.25 * pulso)
			motas_banda.modulate = tono.lerp(Color.WHITE, 0.6)
			motas_banda.speed_scale = 1.0 + 1.2 * pulso
			# El tinte del reflejo cambia suave: de golpe con cada luz parecia que parpadeaba.
			color_reflejo = color_reflejo.lerp(Vector3(tono.r, tono.g, tono.b) * 0.85, minf(1.0, delta * 6.0))
	segundos_reflejo = segundos
	fuerza_reflejo = move_toward(fuerza_reflejo, 0.62 if con_particulas else 0.0, delta * 2.5)
	_mover_flotantes(t, delta, luz, chispa)
	if polvo:
		polvo.visible = true
		if not con_particulas:
			polvo.modulate.a = 0.0
		if con_particulas:
			polvo.modulate = LUCES[luz % LUCES.size()].lerp(Color.WHITE, 0.45)

	negro.visible = luz >= 0 or kn > 0.0
	if lienzo_aurora and fases_aurora.is_empty():
		_aurora_en_bajo(luz >= 0)
	if anillos and not negro.visible:
		anillos.visible = false
	piso.visible = kn > 0.0 and luz < 0
	piso.material.set_shader_parameter(&"openfl_Alphav", kn)
	if cono:
		var galaxia := kn * (1.0 - kb) if luz < 0 else 0.0
		cono.visible = galaxia > 0.0
		cono.material.set_shader_parameter(&"openfl_Alphav", galaxia)
	if negro.visible:
		negro.position.x = -1360.0 - corre
		cielo_cosmico.set_shader_parameter(&"openfl_Alphav", 1.0 if luz >= 0 else kn)
		aurora_ve = 0.0 if luz < 0 else minf(0.9, aurora_ve + delta * 1.5)
		cielo_cosmico.set_shader_parameter(&"uAurora", aurora_ve * 0.68 if con_particulas else aurora_ve)
		if luz >= 0:
			cielo_cosmico.set_shader_parameter(&"uPiso", (755.0 - scroll.y * 0.75 - negro.position.y) / 2400.0)
		cielo_cosmico.set_shader_parameter(&"uFuerza", 1.0 if kn > 0.0 and luz < 0 else 0.0)
		# Si viene el fondo blanco, el espacio se acelera como a la velocidad de la luz.
		var salto := 0.0
		for b: Dictionary in guion.canales.get("blanco", []):
			if b["a"] != null and float(b["a"]) == 1.0 and b["t"] >= t - 50.0:
				salto = clampf(1.0 - (b["t"] - t) / 1600.0, 0.0, 1.0)
				break
		cielo_cosmico.set_shader_parameter(&"uSalto", salto)
		salto_visto = salto
		if anillos:
			anillos.visible = piso.visible
			if piso.visible:
				# El reloj de la cancion elige el cuadro.
				var cuadro := int(floor(t * 0.03)) % 225
				var celda := cuadro / 3
				anillos.region_rect = Rect2(736.0 * (celda % 10), 414.0 * (celda / 10), 736.0, 414.0)
				luz_anillos.set_shader_parameter(&"uCanal", float(cuadro % 3))
				luz_anillos.set_shader_parameter(&"uTiempo", segundos)
				luz_anillos.set_shader_parameter(&"uZoom", camara.zoom.x)
				luz_anillos.set_shader_parameter(&"openfl_Alphav", kn * (1.0 - salto * salto))
		cielo_cosmico.set_shader_parameter(&"uZoom", camara.zoom.x)
		cielo_cosmico.set_shader_parameter(&"uTiempo", segundos)

	if negro.visible and not fases_aurora.is_empty():
		_cielo_fijo(segundos, kn, luz, corre, scroll.y)

	# Degradado de color del piso: sube de golpe con cada echada de particulas y se va bajando.
	var alto: float = 0.0 if luz < 0 else (530.0 if chispa.is_empty() else 530.0 - (t - chispa["t"]))
	degradado.visible = alto > 1.0
	if alto > 1.0:
		degradado.scale = Vector2(4000.0, alto) / degradado.texture.get_size()
		degradado.position = Vector2(-1360.0, 225.0 + 530.0 - alto)
		degradado.modulate = LUCES[luz % LUCES.size()]


func _mover_flotantes(t: float, delta: float, luz: int, golpe: Dictionary) -> void:
	if flotantes.is_empty():
		return
	if t < 0.0 or luz < 0:
		for p: Dictionary in flotantes:
			if p["vivo"]:
				p["vivo"] = false
				p["s"].visible = false
		ultimo_golpe = -1.0
		por_flotar = 0
		return
	if not golpe.is_empty() and golpe["t"] != ultimo_golpe:
		ultimo_golpe = golpe["t"]
		if t - golpe["t"] < 300.0:
			por_flotar = 56
			if estallido:
				estallido.modulate = LUCES[luz % LUCES.size()].lerp(Color.WHITE, 0.25)
				estallido.restart()
				estallido.emitting = true
	var scroll := camara.get_screen_center_position() - Vector2(640.0, 360.0)
	# Reutiliza los sprites y reparte el nacimiento de cada tanda entre cuadros.
	var cantidad := mini(4, por_flotar)
	for j: int in cantidad:
		var i := ((por_flotar - j) * 23) % 56
		var p: Dictionary = flotantes[cursor]
		cursor = (cursor + 1) % flotantes.size()
		var lado := (i + randf()) / 28.0 - 1.0
		p["inicio"] = t
		p["espera"] = randf_range(300.0, 800.0)
		p["dura"] = randf_range(800.0, 1300.0)
		p["alfa"] = randf_range(0.75, 1.0)
		p["escala"] = randf_range(0.55, 1.7)
		p["vel"] = Vector2(lado * 260.0 + randf_range(-130.0, 130.0), randf_range(-720.0, -260.0))
		p["acel"] = Vector2(randf_range(-60.0, 60.0), randf_range(90.0, 220.0))
		p["giro"] = randf_range(-160.0, 160.0)
		p["vivo"] = true
		var s: Sprite2D = p["s"]
		s.visible = true
		s.rotation = 0.0
		s.modulate = LUCES[luz % LUCES.size()]
		# Nacen en pantalla (con su propia profundidad) y despues se mueven con el escenario.
		s.position = Vector2(640.0 + lado * 1750.0, randf_range(330.0, 900.0)) + scroll * Vector2(randf_range(0.0, 0.6), randf_range(0.0, 0.35))
	por_flotar -= cantidad
	for p: Dictionary in flotantes:
		if not p["vivo"]:
			continue
		var s: Sprite2D = p["s"]
		var edad: float = t - p["inicio"]
		if edad < 0.0 or edad >= p["espera"] + p["dura"]:
			p["vivo"] = false
			s.visible = false
			continue
		p["vel"] += p["acel"] * delta
		s.position += p["vel"] * delta
		s.rotation_degrees += p["giro"] * delta
		var queda: float = 1.0 if edad <= p["espera"] else 1.0 - (edad - p["espera"]) / p["dura"]
		s.modulate.a = queda * p["alfa"]
		s.scale = Vector2.ONE * queda * p["escala"]


# Para Ale: puse galaxias, auroras y estrellas, y ninguna es tan bonita como tú. Isra.
