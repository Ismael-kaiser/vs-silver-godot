extends Node
## Spatial Power (port de moverAura, moverAuraReceptores y de ojos-silver.hxc): Silver brilla con su aura,
## deja una estela, el espacio se deforma a su alrededor, sus accesorios se encienden, los receptores del jugador
## arden con fuego azul y al final todo se apaga y quedan los ojos brillando.

const S := "res://mods/vs_silver/shaders/"

var guion: FunkinScript
var hay: bool = false
var aura: float = 0.0
var halo: Sprite2D
var energia: ShaderMaterial
## Golpe de la llama de Ultra Instinto con cada nota de Silver, y brillo del fuego de cada receptor al acertar.
var golpe_aura: float = 0.0
var brillo_fuego: Array[float] = [0.0, 0.0, 0.0, 0.0]
## Agarre (pedido de Damon): al acertar, el receptor brilla azul, su llama crece y el marco se deforma como
## si atrapara la nota. 1 en el instante del acierto; baja a 0 en un tercio de segundo.
var agarre: Array[float] = [0.0, 0.0, 0.0, 0.0]
var agarre_puesto: Array[float] = [0.0, 0.0, 0.0, 0.0]
## La luz azul del aura cae sobre el piso: un charco de luz bajo Silver que tambien tine su sombra.
var luz_piso: Sprite2D
## El aura anterior (pedido del usuario: le gustaba): resplandor, hilos ondulantes que se quedan atras y particulas.
var halo_antiguo: Sprite2D
var energia_antigua: ShaderMaterial
## Particulas de Ultra Instinto: chispas azules y blancas que se desprenden de todo su cuerpo y suben.
var chispas_aura: GPUParticles2D
## Trance del 1:24 (nota del usuario): velo casi negro detras de los tres, y Boyfriend con su propia aura.
var velo: Sprite2D
var halo_bf: Sprite2D
var energia_bf: ShaderMaterial
## Modo fijo: el resplandor del aura funde sus dos fases en una sola pieza.
var material_halo: ShaderMaterial
var luz_piso_bf: Sprite2D
var chispas_bf: GPUParticles2D
var motas: GPUParticles2D
var golpe_bf: float = 0.0
var aros: Array[Sprite2D] = []
## El aura de cada quien (0 = Boyfriend, 1 = Silver) se va hacia la flecha que toca y regresa sola (pedido del usuario).
const RUMBOS: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(0.0, 0.7), Vector2(0.0, -1.0), Vector2(1.0, 0.0)]
const ALCANCE := 70.0
var jala: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var hacia: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var accesorios: AnimatedSprite2D
var material_accesorios: ShaderMaterial
var fuegos: Array[AnimatedSprite2D] = []
var fuego: ShaderMaterial
## Particulas de verdad sobre cada receptor: lenguas de fuego que suben y chispas que saltan al acertar.
var llamas: Array[GPUParticles2D] = []
var chispas: Array[GPUParticles2D] = []
var telon: Sprite2D
var ojos: Array[Dictionary] = []
## Lo que el final le quita a la interfaz (1 = entera).
var interfaz: float = 1.0
## Modo fijo (telefono y «Efectos ligeros»): el resplandor del aura es una imagen ya dibujada, la llama de
## Silver usa su version economica y los marcos de los receptores no calculan fuego (quedan sus lenguas de particulas).
var fijo: bool = false
## Llamas ya dibujadas de cada receptor en reposo: FASES cuadros que se repiten, como una hoja de sprites.
const FASES := 8
## Resplandor del aura ya dibujado: una vuelta completa de la ondulacion de sus hilos (2 pi / 4.2 s) en 12
## imagenes; se muestran dos a la vez fundiendose, asi ondula suave sin calcular nada.
const FASES_AURA := 12
const CICLO_AURA := 1.496
var cuadros_aura: Array[Texture2D] = []
var halo_cruce: Sprite2D
const ESCALA_BRASA := 0.7
var brasas: Array[Sprite2D] = []
var cuadros_brasa: Array[Array] = [[], [], [], []]
var margen_brasa: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var medida_brasa: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]


func _material(nombre: String, hoja: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(S + nombre + ".gdshader")
	m.set_shader_parameter(&"bitmap", hoja)
	return m


static func suave(t: float, inicio: float, final: float) -> float:
	var k := clampf((t - inicio) / (final - inicio), 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func armar(script: FunkinScript) -> void:
	SilverCanal.uno().pose_lista.connect(alinear)
	guion = script
	if String(Game.load_settings[&"song_name"]) != "spatial_power" or not is_instance_valid(guion.opponent):
		return
	hay = true
	fijo = SilverMenus.efectos_ligeros() and not SilverMenus.args().has("--sin-fijos")
	var etapa: Node = guion.stage
	var imagen := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	imagen.fill(Color.WHITE)
	var blanco := ImageTexture.create_from_image(imagen)
	var silver: Character = guion.opponent

	halo = Sprite2D.new()
	halo.texture = blanco
	halo.scale = Vector2(900.0, 1000.0)
	halo.z_index = silver.z_index - 1
	# Rediseno: la llama de Ultra Instinto sigue la silueta de Silver (ultra_instinto.gdshader).
	energia = ShaderMaterial.new()
	energia.shader = load(S + "ultra_instinto.gdshader")
	halo.material = energia
	etapa.add_child(halo)
	halo_antiguo = Sprite2D.new()
	halo_antiguo.texture = blanco
	halo_antiguo.scale = Vector2(1500.0, 1070.0)
	halo_antiguo.z_index = silver.z_index - 2
	energia_antigua = _material("aura", blanco)
	halo_antiguo.material = energia_antigua
	etapa.add_child(halo_antiguo)
	if fijo:
		energia.set_shader_parameter(&"u_ligero", 1.0)
		# El resplandor con su estela se dibuja una vez (a toda su fuerza) y queda como imagen que se suma;
		# la fuerza de cada momento la pone su brillo.
		for k: int in FASES_AURA:
			var m_fase: ShaderMaterial = energia_antigua.duplicate()
			m_fase.set_shader_parameter(&"uTiempo", CICLO_AURA * k / FASES_AURA)
			m_fase.set_shader_parameter(&"uFuerza", 1.0)
			cuadros_aura.push_back(SilverFijo.pieza(m_fase, Vector2i(480, 342), self))
		var suma_halo := CanvasItemMaterial.new()
		suma_halo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		halo_cruce = Sprite2D.new()
		halo_cruce.z_index = halo_antiguo.z_index
		etapa.add_child(halo_cruce)
		for pieza: Sprite2D in [halo_antiguo, halo_cruce]:
			pieza.texture = cuadros_aura[0]
			pieza.scale = Vector2(1500.0, 1070.0) / Vector2(480.0, 342.0)
			pieza.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			pieza.material = suma_halo
		# Prueba: --halo-doble deja las dos piezas de antes.
		if not SilverMenus.args().has("--halo-doble"):
			material_halo = ShaderMaterial.new()
			material_halo.shader = load(S + "fases_suma.gdshader")
			halo_antiguo.material = material_halo

	# Pedido del usuario: la luz del aura alumbra el piso y la sombra de Silver.
	var degradado := Gradient.new()
	degradado.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	degradado.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var charco := GradientTexture2D.new()
	charco.gradient = degradado
	charco.fill = GradientTexture2D.FILL_RADIAL
	charco.fill_from = Vector2(0.5, 0.5)
	charco.fill_to = Vector2(0.5, 0.0)
	charco.width = 256
	charco.height = 256
	luz_piso = Sprite2D.new()
	luz_piso.texture = charco
	luz_piso.scale = Vector2(760.0, 190.0) / 256.0
	var suma_piso := CanvasItemMaterial.new()
	suma_piso.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	luz_piso.material = suma_piso
	# Encima del piso y de las sombras (z 40), debajo de los personajes.
	luz_piso.z_index = 41
	etapa.add_child(luz_piso)

	# Como antes (pedido del usuario): Silver brilla y suelta particulas, al estilo del Ultra Instinto.
	var mp := ParticleProcessMaterial.new()
	mp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mp.emission_box_extents = Vector3(130.0, 230.0, 0.0)
	mp.direction = Vector3(0.0, -1.0, 0.0)
	mp.spread = 20.0
	mp.initial_velocity_min = 40.0
	mp.initial_velocity_max = 150.0
	mp.gravity = Vector3(0.0, -60.0, 0.0)
	mp.damping_min = 10.0
	mp.damping_max = 30.0
	mp.scale_min = 0.03
	mp.scale_max = 0.11
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.0))
	curva.add_point(Vector2(0.2, 1.0))
	curva.add_point(Vector2(1.0, 0.0))
	var tc := CurveTexture.new()
	tc.curve = curva
	mp.scale_curve = tc
	var colores := Gradient.new()
	colores.colors = PackedColorArray([Color(0.85, 0.97, 1.0, 1.0), Color(0.30, 0.75, 1.0, 0.9), Color(0.15, 0.35, 1.0, 0.0)])
	colores.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	var rampa := GradientTexture1D.new()
	rampa.gradient = colores
	mp.color_ramp = rampa
	mp.turbulence_enabled = true
	mp.turbulence_noise_strength = 1.4
	mp.turbulence_noise_scale = 2.0
	mp.turbulence_influence_min = 0.04
	mp.turbulence_influence_max = 0.14
	chispas_aura = GPUParticles2D.new()
	chispas_aura.amount = 70
	chispas_aura.lifetime = 1.3
	chispas_aura.preprocess = 1.3
	chispas_aura.texture = charco
	chispas_aura.process_material = mp
	var suma_chispas := CanvasItemMaterial.new()
	suma_chispas.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	chispas_aura.material = suma_chispas
	chispas_aura.z_index = silver.z_index + 2
	chispas_aura.visibility_rect = Rect2(-500.0, -800.0, 1000.0, 1000.0)
	etapa.add_child(chispas_aura)

	_armar_trance(etapa, blanco)

	# Accesorios (guantes, botas, lineas de poder): la misma hoja de Silver, pero solo la luz que emiten.
	var dibujo: AnimatedSprite2D = silver.sprite
	var hoja_accesorios: Texture2D = load("res://mods/vs_silver/characters/silver/accesorios.png")
	if silver.scene_file_path.contains("/silver/") and hoja_accesorios:
		var cuadros := SpriteFrames.new()
		cuadros.remove_animation(&"default")
		for animacion: StringName in dibujo.sprite_frames.get_animation_names():
			cuadros.add_animation(animacion)
			for i: int in dibujo.sprite_frames.get_frame_count(animacion):
				var original: AtlasTexture = dibujo.sprite_frames.get_frame_texture(animacion, i)
				var copia := AtlasTexture.new()
				copia.atlas = hoja_accesorios
				copia.region = original.region
				copia.margin = original.margin
				copia.filter_clip = true
				cuadros.add_frame(animacion, copia)
		accesorios = AnimatedSprite2D.new()
		accesorios.sprite_frames = cuadros
		accesorios.centered = false
		accesorios.z_as_relative = false
		accesorios.z_index = silver.z_index + 1
		material_accesorios = _material("accesorios_power", hoja_accesorios)
		accesorios.material = material_accesorios
		silver.add_child(accesorios)

	# Los marcos azules de los receptores del jugador arden: un solo sombreador para los cuatro.
	var linea: Strumline2D = guion.hud.player_renderer if guion.hud else null
	if linea and ResourceLoader.exists("res://mods/vs_silver/styles/silver/aura_receptor.res"):
		var marcos: SpriteFrames = load("res://mods/vs_silver/styles/silver/aura_receptor.res")
		var hoja_fuego: Texture2D = (marcos.get_frame_texture(marcos.get_animation_names()[0], 0) as AtlasTexture).atlas
		fuego = _material("fuego_receptor", hoja_fuego)
		for i: int in mini(4, linea.receptors.size()):
			var receptor: Receptor2D = linea.receptors[i]
			var s := AnimatedSprite2D.new()
			s.sprite_frames = marcos
			if fijo:
				# Marco de fuego fijo: su imagen tal cual, sumada para que brille; el movimiento lo ponen las lenguas.
				var suma_marco := CanvasItemMaterial.new()
				suma_marco.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
				s.material = suma_marco
			else:
				s.material = fuego
			s.z_index = 3
			receptor.add_child(s)
			fuegos.push_back(s)
			if fijo:
				var brasa := Sprite2D.new()
				brasa.centered = false
				brasa.material = s.material
				brasa.z_index = 3
				brasa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				brasa.visible = false
				receptor.add_child(brasa)
				brasas.push_back(brasa)
			_armar_particulas(receptor)
			guion.colores["receptor"][4 + i].set_shader_parameter(&"u_aura_azul", 1.0)

	# Final: telon negro encima de todo el escenario y los ojos de cada quien.
	var fija := Parallax2D.new()
	fija.scroll_scale = Vector2.ZERO
	etapa.add_child(fija)
	telon = Sprite2D.new()
	telon.texture = blanco
	telon.centered = false
	telon.modulate = Color.BLACK
	telon.scale = Vector2(6400.0, 4000.0)
	telon.position = Vector2(-2560.0, -1640.0)
	telon.z_index = 900
	telon.visible = false
	fija.add_child(telon)
	for c: Character in [guion.spectator, guion.opponent, guion.player]:
		if not is_instance_valid(c):
			continue
		var ruta := c.scene_file_path.get_base_dir() + "/ojos.res"
		if not ResourceLoader.exists(ruta):
			continue
		var s := AnimatedSprite2D.new()
		s.sprite_frames = load(ruta)
		s.centered = false
		s.z_as_relative = false
		s.z_index = 901
		s.visible = false
		c.add_child(s)
		ojos.push_back({"c": c, "s": s})


func _armar_trance(etapa: Node, blanco: Texture2D) -> void:
	var bf: Character = guion.player
	if not is_instance_valid(bf):
		return
	var quieto := Parallax2D.new()
	quieto.scroll_scale = Vector2.ZERO
	etapa.add_child(quieto)
	velo = Sprite2D.new()
	velo.texture = blanco
	velo.centered = false
	velo.scale = Vector2(6400.0, 4000.0)
	velo.position = Vector2(-2560.0, -1640.0)
	# Tapa el escenario y las sombras, pero no a los personajes.
	velo.z_index = 98
	velo.visible = false
	quieto.add_child(velo)
	halo_bf = Sprite2D.new()
	halo_bf.texture = blanco
	halo_bf.scale = halo.scale
	halo_bf.z_index = bf.z_index - 1
	energia_bf = ShaderMaterial.new()
	energia_bf.shader = energia.shader
	energia_bf.set_shader_parameter(&"u_ligero", 1.0 if fijo else 0.0)
	halo_bf.material = energia_bf
	halo_bf.visible = false
	etapa.add_child(halo_bf)
	# Modo fijo: la llama pegada al cuerpo (la pieza mas cara del trance en el telefono: 14 ms entre las dos) se
	# calcula en un lienzo chico y se agranda; es luz suave y se ve igual. Prueba: --llama-entera.
	if fijo and not SilverMenus.args().has("--llama-entera"):
		for llama: Sprite2D in [halo, halo_bf]:
			SilverFijo.en_bajo(llama, Vector2i(300, 333), self)
	luz_piso_bf = luz_piso.duplicate()
	luz_piso_bf.z_index = 99
	luz_piso_bf.visible = false
	etapa.add_child(luz_piso_bf)
	chispas_bf = chispas_aura.duplicate()
	chispas_bf.z_index = bf.z_index + 2
	chispas_bf.process_material = chispas_aura.process_material.duplicate()
	chispas_bf.preprocess = 0.0
	chispas_bf.emitting = false
	etapa.add_child(chispas_bf)
	# Motas que suben por todo el escenario.
	motas = chispas_aura.duplicate()
	var m: ParticleProcessMaterial = chispas_aura.process_material.duplicate()
	m.emission_box_extents = Vector3(1100.0, 60.0, 0.0)
	m.initial_velocity_min = 120.0
	m.initial_velocity_max = 330.0
	motas.process_material = m
	motas.amount = 60 if fijo else 130
	motas.lifetime = 2.6
	motas.preprocess = 0.0
	motas.emitting = false
	motas.z_index = 99
	motas.visibility_rect = Rect2(-1400.0, -1300.0, 2800.0, 1500.0)
	etapa.add_child(motas)
	# Anillos de luz en el piso, bajo cada quien, con los golpes de bajo.
	var aro := GradientTexture2D.new()
	aro.gradient = Gradient.new()
	aro.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.22), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	aro.gradient.offsets = PackedFloat32Array([0.0, 0.62, 0.86, 1.0])
	aro.fill = GradientTexture2D.FILL_RADIAL
	aro.fill_from = Vector2(0.5, 0.5)
	aro.fill_to = Vector2(0.5, 0.0)
	aro.width = 256
	aro.height = 256
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i: int in 6:
		var s := Sprite2D.new()
		s.texture = aro
		s.material = suma
		s.z_index = 99
		s.visible = false
		etapa.add_child(s)
		aros.push_back(s)


## Tres anillos por personaje: los de los ultimos tres golpes.
func _mover_aros(t: float, k: float) -> void:
	for s: Sprite2D in aros:
		s.visible = false
	if k <= 0.0:
		return
	var libre: int = 0
	for g: Vector2 in guion.GOLPES_TRANCE:
		var edad: float = (t - g.x) / 750.0
		if edad < 0.0 or edad >= 1.0 or libre >= aros.size():
			continue
		for quien: Character in [guion.opponent, guion.player]:
			var s: Sprite2D = aros[libre]
			libre += 1
			s.visible = true
			s.global_position = quien.global_position + Vector2(0.0, -8.0)
			s.scale = Vector2(1.0, 0.26) * lerpf(0.6, 3.6, 1.0 - pow(1.0 - edad, 2.4)) * (0.6 + 0.4 * g.y)
			s.modulate = Color(0.50, 0.85, 1.0) * (1.5 * g.y * k * (1.0 - edad))


func _mover_trance(t: float, segundos: float, delta: float) -> void:
	if fijo:
		SilverFijo.seguir(halo)
		SilverFijo.seguir(halo_bf)
	if velo == null:
		return
	var k: float = guion.trance
	var hay_trance := k > 0.0
	golpe_bf = maxf(0.0, golpe_bf - delta * 3.0)
	velo.visible = hay_trance
	halo_bf.visible = hay_trance
	luz_piso_bf.visible = hay_trance
	chispas_bf.emitting = k > 0.3
	motas.emitting = k > 0.3
	luz_piso.z_index = 99 if hay_trance else 41
	_mover_aros(t, k)
	if not hay_trance:
		return
	var bf: Character = guion.player
	# Con la musica: mas negro mientras flota y sube; con cada golpe de bajo el fondo se asoma.
	var bum: float = guion.bum
	velo.modulate = Color(0.012, 0.004, 0.035, k * (0.74 + 0.10 * guion.flota + 0.10 * guion.sube - 0.26 * bum))
	golpe_bf = maxf(golpe_bf, bum)
	golpe_aura = maxf(golpe_aura, bum)
	motas.speed_scale = lerpf(1.0, 0.45, guion.flota) + 2.2 * guion.sube + 2.6 * bum
	luz_piso_bf.global_position = bf.global_position + Vector2(0.0, -6.0)
	luz_piso_bf.modulate = Color(0.10, 0.45, 1.0, k * (0.40 + 0.08 * sin(segundos * 3.1 + 1.5) + 0.35 * golpe_bf))
	chispas_bf.global_position = bf.global_position + Vector2(0.0, -170.0)
	chispas_bf.speed_scale = 1.0 + 0.9 * golpe_bf
	motas.global_position = (bf.global_position + guion.opponent.global_position) / 2.0 + Vector2(0.0, 60.0)
	energia_bf.set_shader_parameter(&"u_tiempo", segundos + 4.0)
	energia_bf.set_shader_parameter(&"u_fuerza", k)
	energia_bf.set_shader_parameter(&"u_golpe", golpe_bf)
	energia_bf.set_shader_parameter(&"u_hacia", hacia[0])
	(chispas_bf.process_material as ParticleProcessMaterial).gravity = Vector3(hacia[0].x * 2.0, -60.0 + hacia[0].y * 2.0, 0.0)


## Cuando canta Boyfriend en el trance, su llama se aviva.
func canta_bf(carril: int) -> void:
	golpe_bf = 1.0
	jala[0] = RUMBOS[carril % 4]


func _curva(puntos: Array) -> CurveTexture:
	var c := Curve.new()
	for p: Vector2 in puntos:
		c.add_point(p)
	var t := CurveTexture.new()
	t.curve = c
	return t


func _rampa(colores: Array, lugares: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.colors = PackedColorArray(colores)
	g.offsets = PackedFloat32Array(lugares)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


func _armar_particulas(receptor: Receptor2D) -> void:
	# Mota suave: un degradado redondo, sin archivo de imagen.
	var degradado := Gradient.new()
	degradado.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	degradado.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var mota := GradientTexture2D.new()
	mota.gradient = degradado
	mota.fill = GradientTexture2D.FILL_RADIAL
	mota.fill_from = Vector2(0.5, 0.5)
	mota.fill_to = Vector2(0.5, 0.0)
	mota.width = 48
	mota.height = 48
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Lenguas de fuego: nacen en el contorno del receptor, suben meciendose, se estiran y se apagan.
	var fuego_m := ParticleProcessMaterial.new()
	fuego_m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	fuego_m.emission_ring_axis = Vector3(0, 0, 1)
	fuego_m.emission_ring_radius = 52.0
	fuego_m.emission_ring_inner_radius = 40.0
	fuego_m.emission_ring_height = 0.0
	fuego_m.direction = Vector3(0, -1, 0)
	fuego_m.spread = 16.0
	fuego_m.initial_velocity_min = 55.0
	fuego_m.initial_velocity_max = 130.0
	fuego_m.gravity = Vector3(0, -150.0, 0)
	fuego_m.scale_min = 0.55
	fuego_m.scale_max = 1.15
	fuego_m.scale_curve = _curva([Vector2(0.0, 0.35), Vector2(0.25, 1.0), Vector2(1.0, 0.0)])
	fuego_m.color_ramp = _rampa([Color(0.85, 0.97, 1.0, 0.0), Color(0.55, 0.9, 1.0, 0.85), Color(0.1, 0.5, 1.0, 0.6), Color(0.05, 0.15, 0.9, 0.0)], [0.0, 0.12, 0.55, 1.0])
	fuego_m.turbulence_enabled = true
	fuego_m.turbulence_noise_strength = 2.2
	fuego_m.turbulence_noise_scale = 3.0
	fuego_m.turbulence_noise_speed = Vector3(0.0, -0.7, 0.0)
	fuego_m.turbulence_influence_min = 0.05
	fuego_m.turbulence_influence_max = 0.18
	var lengua := GPUParticles2D.new()
	lengua.amount = 26
	lengua.lifetime = 0.62
	lengua.preprocess = 0.6
	lengua.texture = mota
	lengua.material = suma
	lengua.process_material = fuego_m
	lengua.z_index = 2
	lengua.visibility_rect = Rect2(-160.0, -260.0, 320.0, 400.0)
	receptor.add_child(lengua)
	llamas.push_back(lengua)

	# Chispas: un estallido corto cada vez que se acierta la nota.
	var chispa_m := ParticleProcessMaterial.new()
	chispa_m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	chispa_m.emission_sphere_radius = 34.0
	chispa_m.direction = Vector3(0, -1, 0)
	chispa_m.spread = 75.0
	chispa_m.initial_velocity_min = 180.0
	chispa_m.initial_velocity_max = 420.0
	chispa_m.gravity = Vector3(0, 380.0, 0)
	chispa_m.damping_min = 60.0
	chispa_m.damping_max = 120.0
	chispa_m.scale_min = 0.12
	chispa_m.scale_max = 0.32
	chispa_m.scale_curve = _curva([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
	chispa_m.color_ramp = _rampa([Color(1.0, 1.0, 1.0, 1.0), Color(0.5, 0.9, 1.0, 1.0), Color(0.1, 0.4, 1.0, 0.0)], [0.0, 0.3, 1.0])
	var salta := GPUParticles2D.new()
	salta.amount = 18
	salta.lifetime = 0.45
	salta.one_shot = true
	salta.explosiveness = 0.92
	salta.emitting = false
	salta.texture = mota
	salta.material = suma
	salta.process_material = chispa_m
	salta.z_index = 4
	salta.visibility_rect = Rect2(-260.0, -260.0, 520.0, 520.0)
	receptor.add_child(salta)
	chispas.push_back(salta)


## Al acertar una nota del jugador, su receptor suelta chispas.
func golpe(carril: int) -> void:
	if hay and carril >= 0 and carril < chispas.size():
		chispas[carril].restart()
		chispas[carril].emitting = true
		# Pedido del usuario: al acertar, el fuego de ese receptor brilla mas fuerte y se calma.
		brillo_fuego[carril] = 1.0
		agarre[carril] = 1.0


## Cuando canta Silver, la llama se aviva.
func canta(carril: int) -> void:
	golpe_aura = 1.0
	jala[1] = RUMBOS[carril % 4]


func mover(t: float, delta: float) -> void:
	if not hay:
		return
	var silver: Character = guion.opponent
	var dibujo: AnimatedSprite2D = silver.sprite
	# Pedido del usuario: brilla siempre, tambien callado; al cantar solo se aviva.
	var canta := String(dibujo.animation).begins_with("sing")
	aura += ((1.0 if canta else 0.85) - aura) * minf(1.0, delta * 4.0)
	var segundos: float = (t + guion.calma) / 1000.0
	golpe_aura = maxf(0.0, golpe_aura - delta * 3.0)
	for lado: int in 2:
		# Llega rapido y regresa despacio.
		hacia[lado] = hacia[lado].lerp(jala[lado] * ALCANCE, minf(1.0, delta * 14.0))
		jala[lado] = jala[lado].move_toward(Vector2.ZERO, delta * 2.0)
	energia.set_shader_parameter(&"u_hacia", hacia[1])
	(chispas_aura.process_material as ParticleProcessMaterial).gravity = Vector3(hacia[1].x * 2.0, -60.0 + hacia[1].y * 2.0, 0.0)
	_mover_trance(t, segundos, delta)
	# En el trance el eclipse no apaga las auras.
	var tapa: float = 0.8 * guion.rampa("eclipse", t, 0.0) * (1.0 - guion.trance)
	luz_piso.global_position = silver.global_position + Vector2(10.0, -6.0)
	var respira := 0.5 + 0.5 * sin(segundos * 3.1)
	luz_piso.modulate = Color(0.10, 0.45, 1.0, (0.0 if t < 0.0 else 1.0) * (0.42 + 0.10 * respira + 0.35 * golpe_aura) * (1.0 - tapa))
	luz_piso.scale = Vector2(760.0, 190.0) / 256.0 * (1.0 + 0.08 * golpe_aura)
	chispas_aura.emitting = t >= 0.0
	chispas_aura.global_position = silver.global_position + Vector2(0.0, -240.0)
	chispas_aura.speed_scale = 1.0 + 0.9 * golpe_aura
	chispas_aura.modulate.a = 1.0 - tapa
	energia.set_shader_parameter(&"u_tiempo", segundos)
	energia.set_shader_parameter(&"u_fuerza", 0.0 if t < 0.0 else minf(1.0, 0.55 + aura * 0.45))
	energia.set_shader_parameter(&"u_golpe", golpe_aura)
	if fijo:
		var brillo_halo := 0.0 if t < 0.0 else aura * (1.0 + 0.4 * golpe_aura)
		var fase := fposmod(segundos, CICLO_AURA) / CICLO_AURA * FASES_AURA
		var mezcla := fase - floorf(fase)
		halo_antiguo.texture = cuadros_aura[int(fase) % FASES_AURA]
		halo_cruce.texture = cuadros_aura[(int(fase) + 1) % FASES_AURA]
		if material_halo:
			# Una sola pieza funde las dos fases (antes eran dos piezas grandes encimadas).
			material_halo.set_shader_parameter(&"u_a", halo_antiguo.texture)
			material_halo.set_shader_parameter(&"u_b", halo_cruce.texture)
			material_halo.set_shader_parameter(&"u_mezcla", mezcla)
			halo_antiguo.modulate = Color(brillo_halo, brillo_halo, brillo_halo, 1.0)
			halo_cruce.visible = false
		else:
			halo_antiguo.modulate = Color(brillo_halo * (1.0 - mezcla), brillo_halo * (1.0 - mezcla), brillo_halo * (1.0 - mezcla), 1.0)
			halo_cruce.modulate = Color(brillo_halo * mezcla, brillo_halo * mezcla, brillo_halo * mezcla, 1.0)
	else:
		energia_antigua.set_shader_parameter(&"uTiempo", segundos)
		energia_antigua.set_shader_parameter(&"uFuerza", 0.0 if t < 0.0 else aura * (1.0 + 0.4 * golpe_aura))
	for i: int in brillo_fuego.size():
		brillo_fuego[i] = maxf(0.0, brillo_fuego[i] - delta * 4.0)
		agarre[i] = maxf(0.0, agarre[i] - delta * 2.8)
	var cuadro := dibujo.sprite_frames.get_frame_texture(dibujo.animation, dibujo.frame)
	var alto: float = cuadro.get_height() * absf(dibujo.global_scale.y) if cuadro else 490.0
	var centro := silver.global_position + Vector2(0.0, -alto / 2.0)
	halo_antiguo.global_position = centro
	if halo_cruce:
		halo_cruce.global_position = halo_antiguo.global_position
		halo_cruce.visible = halo_antiguo.visible
	halo.global_position = centro
	# Para medir: --sin=halo,haloviejo,luzpiso,chispasaura,accesorios,fuegos apaga esa pieza.
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--sin="):
			var fuera := argumento.trim_prefix("--sin=").split(",")
			if "halo" in fuera:
				halo.visible = false
			if "haloviejo" in fuera:
				halo_antiguo.visible = false
			if "luzpiso" in fuera:
				luz_piso.visible = false
			if "chispasaura" in fuera:
				chispas_aura.visible = false
			if "accesorios" in fuera and accesorios:
				accesorios.visible = false
			if "fuegos" in fuera:
				for f: AnimatedSprite2D in fuegos:
					f.visible = false
				for l: GPUParticles2D in llamas:
					l.visible = false
	for p: Dictionary in guion.bordes:
		if p["q"] == "dad":
			p["m"].set_shader_parameter(&"u_tiempo", segundos)
			p["m"].set_shader_parameter(&"u_ola", 1.0 + 2.0 * aura)
			p["m"].set_shader_parameter(&"u_aura", aura * (1.0 - tapa))
	var camara: Camera2D = guion.camera
	guion.material_filtro.set_shader_parameter(&"u_hoyo", guion._en_pantalla(centro))
	guion.material_filtro.set_shader_parameter(&"u_hoyo_ancho", 480.0 * camara.zoom.x / 720.0)
	guion.material_filtro.set_shader_parameter(&"u_deforma", aura)

	if fuego:
		var compas: float = guion.conductor.beat
		fuego.set_shader_parameter(&"uTiempo", segundos)
		fuego.set_shader_parameter(&"uPulso", 0.0 if t < 0.0 else exp(-3.4 * (compas - floor(compas))))

	# La ultima nota sostenida termina cerca de 186.07 s. El audio dura 191.25 s.
	var primer_negro := suave(t, 172700.0, 174500.0) * (1.0 - suave(t, 183350.0, 183980.0))
	var ultimo_negro := suave(t, 184430.0, 185130.0)
	var oscuridad := maxf(primer_negro, ultimo_negro)
	telon.modulate.a = oscuridad
	telon.visible = oscuridad > 0.0
	interfaz = 1.0 - minf(1.0, oscuridad * 1.6) if t >= 172700.0 else 1.0


## Justo antes de dibujar: accesorios, fuego de receptores y ojos siguen el cuadro exacto de cada animacion.
func alinear(t: float) -> void:
	if not hay:
		return
	if accesorios:
		_copiar(accesorios, guion.opponent)
		material_accesorios.set_shader_parameter(&"uPulso", 0.96 + 0.04 * sin(t * 0.004))
		material_accesorios.set_shader_parameter(&"openfl_Alphav", guion.opponent.sprite.modulate.a)
	_cuadro_para_llama(guion.opponent, energia, halo)
	if halo_bf and halo_bf.visible:
		_cuadro_para_llama(guion.player, energia_bf, halo_bf)
	if not fuegos.is_empty():
		var linea: Strumline2D = guion.hud.player_renderer
		for i: int in fuegos.size():
			var s := fuegos[i]
			var origen: AnimatedSprite2D = linea.receptors[i].sprite as AnimatedSprite2D
			if origen == null or not s.sprite_frames.has_animation(origen.animation):
				s.visible = false
				continue
			s.visible = true
			s.animation = origen.animation
			s.frame = mini(origen.frame, s.sprite_frames.get_frame_count(origen.animation) - 1)
			s.centered = origen.centered
			# El marco de fuego va pegado a la flecha, como en el original.
			s.position = origen.position
			# El marco se cierra de golpe sobre la nota, se estira hacia arriba y rebota hasta su tamano.
			var g := agarre[i]
			var cierra := 1.0 - 0.20 * g * cos((1.0 - g) * PI * 1.6)
			s.scale = origen.scale * Vector2(cierra, 1.0 + (1.0 - cierra) * 0.9)
			if g != agarre_puesto[i]:
				agarre_puesto[i] = g
				if not fijo:
					s.set_instance_shader_parameter(&"uAgarre", g)
				guion.colores["receptor"][4 + i].set_shader_parameter(&"u_aura_azul", 1.0 + g)
				if i < llamas.size():
					# Las lenguas de fuego salen mas rapidas y mas grandes: la llama crece y vuelve a calmarse.
					var m: ParticleProcessMaterial = llamas[i].process_material
					m.initial_velocity_min = 55.0 * (1.0 + 1.6 * g)
					m.initial_velocity_max = 130.0 * (1.0 + 1.6 * g)
					m.scale_min = 0.55 * (1.0 + 0.6 * g)
					m.scale_max = 1.15 * (1.0 + 0.6 * g)
			s.offset = origen.offset
			s.rotation = origen.rotation
			# Brillo extra al acertar: el marco de fuego se enciende y se calma.
			var b := brillo_fuego[i]
			# El brillo extra tira a azul (antes era blanco y con la llama crecida tapaba la flecha).
			s.modulate = Color(1.0 + 0.25 * b, 1.0 + 0.55 * b, 1.0 + 0.9 * b)
			if i < llamas.size():
				llamas[i].modulate = Color(1.0, 1.0 + 0.35 * b, 1.0 + 0.9 * b)
				llamas[i].speed_scale = 1.0 + 0.8 * b
			if fijo and i < brasas.size():
				# En reposo el receptor arde con su llama ya dibujada (8 cuadros, 10 por segundo); al apretar o
				# acertar, que dura un instante, queda el marco fijo.
				var en_reposo := String(origen.animation).contains("static")
				if en_reposo and cuadros_brasa[i].is_empty():
					_hornear_brasa(i, s, origen.animation)
				var brasa := brasas[i]
				brasa.visible = en_reposo and not cuadros_brasa[i].is_empty()
				if brasa.visible:
					s.visible = false
					brasa.texture = cuadros_brasa[i][posmod(int(t / 100.0), FASES)]
					brasa.position = origen.position
					brasa.rotation = origen.rotation
					brasa.scale = s.scale / ESCALA_BRASA
					brasa.offset = (origen.offset + (-medida_brasa[i] / 2.0 if origen.centered else Vector2.ZERO) + margen_brasa[i]) * ESCALA_BRASA
					brasa.modulate = s.modulate
	var primeros := suave(t, 172700.0, 173500.0) * (1.0 - suave(t, 183350.0, 183900.0))
	var ultimos := suave(t, 184480.0, 185080.0) * (1.0 - suave(t, 185550.0, 186750.0))
	var intensidad := maxf(primeros, ultimos)
	for p: Dictionary in ojos:
		var s: AnimatedSprite2D = p["s"]
		if intensidad > 0.0:
			_copiar(s, p["c"])
		else:
			s.visible = false
		s.modulate.a = intensidad


## Modo fijo: dibuja una sola vez la llama del marco en reposo de un receptor, en FASES momentos seguidos, con
## el mismo sombreador de siempre. Despues se muestra como una animacion de imagenes comunes.
func _hornear_brasa(i: int, s: AnimatedSprite2D, animacion: StringName) -> void:
	var cuadro := s.sprite_frames.get_frame_texture(animacion, 0) as AtlasTexture
	if cuadro == null or fuego == null:
		return
	margen_brasa[i] = cuadro.margin.position
	medida_brasa[i] = cuadro.get_size()
	for k: int in FASES:
		var lienzo := SubViewport.new()
		lienzo.size = Vector2i((cuadro.region.size * ESCALA_BRASA).ceil())
		lienzo.transparent_bg = true
		lienzo.disable_3d = true
		lienzo.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(lienzo)
		var m: ShaderMaterial = fuego.duplicate()
		m.set_shader_parameter(&"uTiempo", 20.0 + 0.11 * k)
		m.set_shader_parameter(&"uPulso", 0.0)
		var d := Sprite2D.new()
		d.texture = cuadro
		d.centered = false
		d.position = -cuadro.margin.position * ESCALA_BRASA
		d.scale = Vector2.ONE * ESCALA_BRASA
		d.material = m
		lienzo.add_child(d)
		cuadros_brasa[i].push_back(lienzo.get_texture())


## La llama necesita el cuadro exacto del personaje: su hoja, el recorte y donde cae en el mundo.
func _cuadro_para_llama(quien: Character, llama: ShaderMaterial, pieza: Sprite2D) -> void:
	var dibujo: AnimatedSprite2D = quien.sprite
	var cuadro: Texture2D = dibujo.sprite_frames.get_frame_texture(dibujo.animation, dibujo.frame)
	if not (cuadro is AtlasTexture):
		return
	var atlas: AtlasTexture = cuadro
	var tg := dibujo.get_global_transform()
	var esq: Vector2 = tg * (dibujo.offset + atlas.margin.position)
	var fin: Vector2 = tg * (dibujo.offset + atlas.margin.position + atlas.region.size)
	var total := atlas.atlas.get_size()
	var izq := atlas.region.position.x / total.x
	var der := atlas.region.end.x / total.x
	var volteado: bool = (tg.x.x < 0.0) != dibujo.flip_h
	llama.set_shader_parameter(&"u_atlas", atlas.atlas)
	llama.set_shader_parameter(&"u_marco", Vector4(der if volteado else izq, atlas.region.position.y / total.y, izq if volteado else der, atlas.region.end.y / total.y))
	var x0 := minf(esq.x, fin.x)
	var y0 := minf(esq.y, fin.y)
	llama.set_shader_parameter(&"u_cuadro", Vector4(x0, y0, absf(fin.x - esq.x), absf(fin.y - esq.y)))
	# Medida de la pieza en el mundo (en modo fijo su imagen es un lienzo chico agrandado).
	var medida: Vector2 = pieza.scale * pieza.texture.get_size()
	pieza.global_position = Vector2(x0 + absf(fin.x - esq.x) / 2.0, y0 + absf(fin.y - esq.y) / 2.0 - 60.0)
	llama.set_shader_parameter(&"u_pieza", Vector4(pieza.global_position.x - medida.x / 2.0, pieza.global_position.y - medida.y / 2.0, medida.x, medida.y))


func _copiar(s: AnimatedSprite2D, c: Character) -> void:
	var dibujo: AnimatedSprite2D = c.sprite
	if not s.sprite_frames.has_animation(dibujo.animation) or dibujo.frame >= s.sprite_frames.get_frame_count(dibujo.animation):
		s.visible = false
		return
	s.visible = c.visible
	s.animation = dibujo.animation
	s.frame = dibujo.frame
	s.position = dibujo.position
	s.scale = dibujo.scale
	s.offset = dibujo.offset
	s.flip_h = dibujo.flip_h


# Para Ale: Silver brilla con su aura; yo brillo cuando estoy contigo. Isra.
