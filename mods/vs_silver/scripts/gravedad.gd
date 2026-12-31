extends Node
## Spatial Power, la gravedad de Silver (evento «gravedad», con «impacto»). Pedido del usuario: la pantalla se parte
## como un comic, con una grieta en medio, Silver a la izquierda y Boyfriend a la derecha, los dos de cerca. El peso
## cae solo sobre Boyfriend: su lado tiembla, el piso se agrieta bajo sus pies y unas rayas negras lo aplastan desde
## arriba, sin deformarlo. Las grietas de su piso son negras; la que parte la pantalla brilla en azul. Sus flechas pesan y vibran.

const S := "res://mods/vs_silver/shaders/"
const SEGUNDO_VAMOS := 134474.0
const FIN_GRAVEDAD := 171900.0
## Cuanto se acerca la camara con la pantalla partida (lo mas que caben los dos) y cuanto mas amplia cada mitad.
const CERCA_CAMARA := 1.5
const CERCA_MITAD := 1.4

var guion: FunkinScript
var hay: bool = false
## Valor actual del canal, de 0 a 1.
var gravedad: float = 0.0
## Presion sobre las flechas del jugador (gravedad mas el arranque del segundo «Let's go!») y cuanto las sacude.
var presion: float = 0.0
var violencia: float = 1.0
## Segundos desde el ultimo «impacto» (9 si no ha habido).
var hace: float = 9.0
## Cuanto esta partida la pantalla (0 a 1) y el temblor del lado de Boyfriend, en partes de la pantalla.
var partida: float = 0.0
var temblor := Vector2.ZERO

var rotura: ShaderMaterial
var plomo: ShaderMaterial
var suelo: Sprite2D
var lluvia: Sprite2D
## Modo fijo (telefono y «Efectos ligeros»): la lluvia de luz se dibuja en un lienzo aparte, con todo su detalle
## a lo ancho (las rayas son delgadas) y la cuarta parte a lo alto (las rayas son largas), y se agranda.
var lienzo_lluvia: SubViewport
var con_peso: bool = false
var medida_bf := Vector2(300.0, 400.0)
var alto_silver: float = 490.0
## Lo que la gravedad le aclara el frente a Boyfriend, y el temblor que ya lleva puesto.
var claro: float = 0.0
var ola_puesta: float = 0.0
## Sacudida de camara: segundos que le quedan y su fuerza (en partes de la pantalla).
var sacude: float = 0.0
var fuerza_sacude: float = 0.0
var pulso_visto: int = -99999
var golpe_visto: float = -1.0
var grito_visto: float = -1.0
var destellos: bool = true
var ahora: float = 0.0
## Para medir: --sin=hechizo,suelo,lluvia,partida apaga esa pieza de la gravedad.
var sin_piezas: PackedStringArray = []


func _material(nombre: String, hoja: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(S + nombre + ".gdshader")
	m.set_shader_parameter(&"bitmap", hoja)
	return m


func _medida(c: Character) -> Vector2:
	var dibujo: AnimatedSprite2D = c.sprite as AnimatedSprite2D
	if dibujo == null or dibujo.sprite_frames == null:
		return Vector2(300.0, 400.0)
	var cuadro: Texture2D = dibujo.sprite_frames.get_frame_texture(dibujo.animation, dibujo.frame)
	if cuadro == null:
		return Vector2(300.0, 400.0)
	return cuadro.get_size() * dibujo.global_scale.abs()


func armar(script: FunkinScript) -> void:
	guion = script
	var canales: Dictionary = guion.canales
	if not canales.has("gravedad") or not is_instance_valid(guion.opponent) or not is_instance_valid(guion.player):
		return
	hay = true
	destellos = bool(SaveData.get_save_value(&"core", "flashing_lights", true))
	var imagen := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	imagen.fill(Color.WHITE)
	var blanco := ImageTexture.create_from_image(imagen)
	var etapa: Node = guion.stage
	var silver: Character = guion.opponent
	var novio: Character = guion.player
	medida_bf = _medida(novio)
	alto_silver = _medida(silver).y
	var pies: Vector2 = silver.global_position

	# El filtro de pantalla de la gravedad vive dentro del filtro de luz del guion principal (luz.gdshader,
	# uniforms u_peso...): antes era un segundo filtro que copiaba y pintaba la pantalla completa otra vez.
	# Piso roto: encima de la madera (30) y debajo de las sombras (40).
	rotura = _material("piso", blanco)
	rotura.set_shader_parameter(&"uTiempo", 0.0)
	rotura.set_shader_parameter(&"uFuerza", 0.0)
	rotura.set_shader_parameter(&"uGolpe", 9.0)
	suelo = Sprite2D.new()
	suelo.texture = blanco
	suelo.centered = false
	suelo.scale = Vector2(2800.0, 620.0)
	suelo.z_index = 37
	suelo.material = rotura
	etapa.add_child(suelo)
	suelo.global_position = Vector2(novio.global_position.x - 1400.0, pies.y - 211.0)

	# Modo fijo (telefono y «Efectos ligeros»): las grietas se dibujan una sola vez en una imagen (eran la pieza mas
	# cara de la gravedad: 8 ms por cuadro en el telefono) y el cuadro se recorta a donde hay algo que ver. Los fallos,
	# el golpe y los escombros siguen vivos. Prueba: --piso-vivo.
	if SilverMenus.efectos_ligeros() and not SilverMenus.args().has("--sin-fijos") and not SilverMenus.args().has("--piso-vivo"):
		var zona := Rect2(0.31, 0.14, 0.38, 0.46)
		var region := Rect2(0.25, 0.10, 0.50, 0.90)
		var horno := SubViewport.new()
		horno.size = Vector2i(roundi(zona.size.x * 2800.0 * 2.0), roundi(zona.size.y * 620.0 * 2.0))
		horno.disable_3d = true
		horno.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(horno)
		var molde := Sprite2D.new()
		molde.texture = blanco
		molde.centered = false
		molde.scale = Vector2(5600.0, 1240.0)
		molde.position = -zona.position * molde.scale
		molde.material = _material("piso_horno", blanco)
		horno.add_child(molde)
		rotura = _material("piso_fijo", blanco)
		rotura.set_shader_parameter(&"u_grietas", horno.get_texture())
		rotura.set_shader_parameter(&"u_zona", Vector4(zona.position.x, zona.position.y, zona.size.x, zona.size.y))
		rotura.set_shader_parameter(&"u_region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
		rotura.set_shader_parameter(&"uFuerza", 0.0)
		rotura.set_shader_parameter(&"uGolpe", 9.0)
		suelo.material = rotura
		suelo.position += region.position * Vector2(2800.0, 620.0)
		suelo.scale = region.size * Vector2(2800.0, 620.0)

	# Rayas negras sobre Boyfriend: delante de los personajes.
	plomo = _material("caida", blanco)
	plomo.set_shader_parameter(&"uTiempo", 0.0)
	plomo.set_shader_parameter(&"uFuerza", 0.0)
	plomo.set_shader_parameter(&"uGolpe", 9.0)
	plomo.set_shader_parameter(&"uPies", 1700.0)
	plomo.set_shader_parameter(&"uCabeza", 1700.0 - medida_bf.y)
	lluvia = Sprite2D.new()
	lluvia.texture = blanco
	lluvia.centered = false
	lluvia.scale = Vector2(1100.0, 1800.0)
	lluvia.z_index = 600
	lluvia.material = plomo
	etapa.add_child(lluvia)
	if SilverMenus.efectos_ligeros() and not SilverMenus.args().has("--sin-fijos"):
		lienzo_lluvia = SubViewport.new()
		lienzo_lluvia.size = Vector2i(550, 450)
		lienzo_lluvia.transparent_bg = true
		lienzo_lluvia.disable_3d = true
		# Se dibuja una vez desde el principio (vacio): en el telefono, un lienzo que nunca se ha dibujado trae
		# basura, y la pieza que lo muestra ya esta encendida en el conteo (salia un cuadro de colores sobre Boyfriend).
		lienzo_lluvia.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(lienzo_lluvia)
		var copia := Sprite2D.new()
		copia.texture = blanco
		copia.centered = false
		copia.scale = Vector2(550.0, 450.0)
		copia.material = plomo
		lienzo_lluvia.add_child(copia)
		lluvia.texture = lienzo_lluvia.get_texture()
		lluvia.scale = Vector2(2.0, 4.0)
		lluvia.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var mezcla := CanvasItemMaterial.new()
		mezcla.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		lluvia.material = mezcla
	lluvia.global_position = Vector2(novio.global_position.x - 550.0, novio.global_position.y - 1700.0)

	# Nadie camina: sus lugares se mandan una sola vez. Bajo Silver el piso no se rompe (queda fuera de la pieza).
	rotura.set_shader_parameter(&"uSilver", -9.0)
	rotura.set_shader_parameter(&"uFalla", 1.0 if destellos else 0.2)
	rotura.set_shader_parameter(&"uNovio", 0.5)
	# Encendido desde el conteo (con fuerza 0) para que la tarjeta lo prepare antes de empezar.
	con_peso = true
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--sin="):
			sin_piezas = argumento.trim_prefix("--sin=").split(",")


func mover(t: float, delta: float) -> void:
	if not hay:
		return
	ahora = t
	# En la pausa el peso se retira para ver a todos en reposo.
	var valor: float = guion.rampa("gravedad", t, 0.0) * (1.0 - float(guion.centrado))
	gravedad = 0.0 if t < 0.0 else valor
	var arranque: float = exp(-(t - SEGUNDO_VAMOS) / 1000.0) if t >= SEGUNDO_VAMOS else 0.0
	presion = minf(1.0, gravedad * 0.76 + arranque) if t >= 0.0 else 0.0
	violencia = 1.0 + 1.45 * presion
	var hay_peso: bool = gravedad > 0.01 or t < 0.0
	if hay_peso != con_peso:
		con_peso = hay_peso
		suelo.visible = hay_peso
		lluvia.visible = hay_peso
	var filtro_luz: ShaderMaterial = guion.material_filtro
	if not hay_peso and filtro_luz:
		filtro_luz.set_shader_parameter(&"u_peso", 0.0)
	var compas: float = guion.conductor.beat
	if hay_peso:
		if filtro_luz:
			filtro_luz.set_shader_parameter(&"u_peso", 0.0 if "hechizo" in sin_piezas else gravedad)
		var golpeo: Dictionary = guion.ultimo("impacto", t)
		hace = 9.0 if golpeo.is_empty() else (t - float(golpeo["t"])) / 1000.0
		if filtro_luz:
			filtro_luz.set_shader_parameter(&"u_peso_golpe", hace if destellos else 9.0)
		suelo.visible = gravedad > 0.01 or t < 0.0
		lluvia.visible = suelo.visible
		rotura.set_shader_parameter(&"uFuerza", gravedad)
		rotura.set_shader_parameter(&"uGolpe", hace)
		rotura.set_shader_parameter(&"uTiempo", (t + guion.calma) / 1000.0)
		plomo.set_shader_parameter(&"uTiempo", (t + guion.calma) / 1000.0)
		plomo.set_shader_parameter(&"uFuerza", gravedad)
		plomo.set_shader_parameter(&"uGolpe", hace)
		if not sin_piezas.is_empty():
			if "suelo" in sin_piezas:
				suelo.visible = false
			if "lluvia" in sin_piezas:
				lluvia.visible = false

	if lienzo_lluvia:
		# Mientras la pieza se vea, su lienzo se dibuja (tambien en el conteo, donde sale vacio).
		lienzo_lluvia.render_target_update_mode = SubViewport.UPDATE_ALWAYS if lluvia.visible else SubViewport.UPDATE_DISABLED
	_mover_novio(t, delta)
	_mover_camara(t, delta, compas)


## Boyfriend se aclara de frente y tiembla bajo el peso.
func _mover_novio(t: float, delta: float) -> void:
	claro += (0.60 * gravedad - claro) * minf(1.0, delta * 4.0)
	var ola: float = 3.2 * gravedad
	var eclipse: float = guion.rampa("eclipse", t, 0.0)
	var bordes: Array = guion.bordes
	for p: Dictionary in bordes:
		if p["q"] != "bf":
			continue
		var m: ShaderMaterial = p["m"]
		var frente: float = p["f"]
		if claro > frente:
			m.set_shader_parameter(&"u_frente", claro * (1.0 - eclipse) - 0.75 * eclipse)
		if ola != ola_puesta:
			ola_puesta = ola
			m.set_shader_parameter(&"u_ola", ola)
		if ola > 0.0:
			m.set_shader_parameter(&"u_tiempo", t / 500.0)


## Sacudidas: el segundo «Let's go!» (y el primero, mas suave), cada «impacto» y cada pulso mientras dura el peso.
## Con la pantalla partida solo tiembla el lado de Boyfriend; sin partir, la camara (camera.offset).
func _mover_camara(t: float, delta: float, compas: float) -> void:
	var camara: Camera2D = guion.camera
	if camara == null:
		return
	# Al empezar a la mitad llegan juntos los eventos viejos: esos ya no golpean.
	var golpeo: Dictionary = guion.ultimo("impacto", t)
	if not golpeo.is_empty() and float(golpeo["t"]) != golpe_visto:
		golpe_visto = float(golpeo["t"])
		if t - golpe_visto <= 300.0:
			sacude = 0.5
			fuerza_sacude = 0.024
	var grito: Dictionary = guion.ultimo("letra", t)
	if not grito.is_empty() and float(grito["t"]) != grito_visto:
		grito_visto = float(grito["t"])
		if t - grito_visto <= 300.0 and grito["a"] is String and grito["a"] == "Let's go!":
			var segundo: bool = grito_visto >= SEGUNDO_VAMOS
			sacude = 0.62 if segundo else 0.40
			fuerza_sacude = 0.020 if segundo else 0.010
	var pulso := int(floor(compas))
	if pulso != pulso_visto:
		pulso_visto = pulso
		# El del pulso no pisa una sacudida que siga en curso.
		if sacude <= 0.0 and t > SEGUNDO_VAMOS + 700.0 and t < FIN_GRAVEDAD and gravedad > 0.05:
			sacude = 0.23
			fuerza_sacude = gravedad * 0.009
	temblor = Vector2.ZERO
	if gravedad > 0.01:
		# Bajo el peso nunca se queda quieto del todo.
		temblor = Vector2(sin(t * 0.083) + sin(t * 0.137), sin(t * 0.101) + sin(t * 0.153)) * 0.0011 * gravedad
	if sacude > 0.0:
		sacude -= delta
		var golpe := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * fuerza_sacude
		if gravedad > 0.01:
			temblor += golpe * 0.6
		else:
			camara.offset = Vector2(golpe.x * 1280.0, golpe.y * 720.0) / camara.zoom.x


## Pantalla partida: la camara se queda en medio de los dos y se acerca lo que cabe; el filtro toma de esa imagen el
## pedazo de cada quien y lo amplia en su mitad. Se llama al final, cuando ya nadie mas mueve la camara.
func partir(t: float) -> void:
	if not hay:
		return
	var antes: float = partida
	partida = 0.0 if t < 0.0 or "partida" in sin_piezas else smoothstep(0.0, 0.55, gravedad)
	var filtro_luz: ShaderMaterial = guion.material_filtro
	var camara: Camera2D = guion.camera
	if filtro_luz == null or camara == null or (partida <= 0.0 and antes <= 0.0):
		return
	filtro_luz.set_shader_parameter(&"u_partida", partida)
	if partida <= 0.0:
		return
	var silver: Vector2 = guion.opponent.global_position
	var novio: Vector2 = guion.player.global_position
	camara.set(&"position_target", Vector2((silver.x + novio.x) / 2.0, novio.y - 270.0))
	camara.position = camara.get(&"position_target")
	camara.offset = Vector2.ZERO
	var acercada: Vector2 = camara.get(&"zoom_target")
	camara.zoom = acercada * lerpf(1.0, CERCA_CAMARA, partida)
	camara.force_update_scroll()
	# Los acercamientos de la cancion («acerca») se sienten dentro de cada mitad, sin girar la grieta.
	var golpe_zoom: float = float(guion.acerca_base) / 1.03
	filtro_luz.set_shader_parameter(&"u_giro", lerpf(filtro_luz.get_shader_parameter(&"u_giro"), 0.0, partida))
	filtro_luz.set_shader_parameter(&"u_acerca", lerpf(guion.acerca_base, 1.0, partida))
	var cerca: float = CERCA_MITAD * golpe_zoom
	var de_silver: Vector2 = _dentro(guion._en_pantalla(silver + Vector2(0.0, -alto_silver * 0.60)), cerca)
	var de_novio: Vector2 = _dentro(guion._en_pantalla(novio + Vector2(0.0, -medida_bf.y * 0.60)), cerca)
	filtro_luz.set_shader_parameter(&"u_lado_silver", Vector3(de_silver.x, de_silver.y, cerca))
	filtro_luz.set_shader_parameter(&"u_lado_bf", Vector3(de_novio.x, de_novio.y, cerca))
	filtro_luz.set_shader_parameter(&"u_tiembla_bf", temblor)


## El pedazo que se amplia no se sale de la imagen (deja un margen para el temblor).
func _dentro(centro: Vector2, cerca: float) -> Vector2:
	var medio := Vector2(0.25, 0.5) / cerca + Vector2(0.012, 0.012)
	return centro.clamp(medio, Vector2.ONE - medio)


## Lo que el peso le suma a cada receptor del jugador en _mover_flechas del guion principal, que ya trae el temblor
## de telequinesis sin peso: corrimiento a lo ancho (dx), hundimiento (sube), giro en grados (gira) y escala.
## compas es conductor.beat, loco el valor del canal «loco» y hacia es 1 si las notas bajan y -1 si suben.
func ajuste_flecha(lado: int, carril: int, compas: float, loco: float, hacia: float) -> Dictionary:
	var r := {"dx": 0.0, "sube": 0.0, "gira": 0.0, "escala": Vector2.ONE}
	if not hay or lado != 1 or ahora < 0.0:
		return r
	var c := float(carril)
	var b := compas
	var parte: float = b - floor(b)
	var dx: float = 0.0
	if presion > 0.0:
		dx += presion * (11.0 * sin(b * 12.0 + c * 1.8) + 6.0 * sin(b * 24.0 - c * 2.3))
	if gravedad > 0.01 and loco > 0.01:
		dx += (c - 1.5) * 20.0 * gravedad * sin(b * PI / 2.0)
	# Cuando Silver canta, y con el peso encima, el temblor crece.
	var aura: float = 0.0
	var espacial: Node = guion.espacial
	if espacial:
		aura = espacial.aura
	var fuerte: float = violencia * (1.0 + 0.8 * aura)
	var medio: float = b * 2.0
	var azar: float = guion._azar(floor(medio) * 4.0 + c)
	var sacudida: float = exp(-6.0 * (medio - floor(medio))) * (azar - 0.5) * 2.0
	var sube: float = (fuerte - 1.0) * (3.2 * sin(b * 19.0 + c * 2.4) + 1.6 * sin(b * 37.0 + c * 5.1) + 9.0 * sacudida)
	var gira: float = (fuerte - 1.0) * (4.5 * sin(b * 23.0 + c * 1.9) + 2.5 * sin(b * 41.0 + c * 3.3)) + 14.0 * sacudida * (violencia - 1.0)
	if loco > 0.01 and gravedad > 0.01:
		# Con la gravedad encima se hunden en cada golpe, se separan y se juntan, y serpentean por carril.
		sube += hacia * 26.0 * gravedad * exp(-3.2 * parte) + 12.0 * gravedad * sin(b * PI + c * 1.57)
	r["dx"] = dx
	r["sube"] = sube
	r["gira"] = gira
	if gravedad > 0.01:
		var hunde: float = gravedad * (0.35 + 0.65 * exp(-3.2 * parte))
		r["escala"] = Vector2(1.0 + 0.04 * hunde, 1.0 - 0.07 * hunde)
	return r


## Lo que el peso le suma a cada nota del jugador que viene en camino: giro en grados y corrimiento a lo alto.
## y es la altura de la nota y y_receptor la de su receptor: al acercarse se calma para que el golpe se lea.
func ajuste_nota(t: float, carril: int, y: float, y_receptor: float) -> Dictionary:
	var c := float(carril)
	var lejos: float = minf(1.0, absf(y - y_receptor) / 120.0)
	var fuerza: float = 1.0 + (violencia - 1.0) * lejos
	return {
		"gira": fuerza * (9.0 * sin(t * 0.07 + c * 1.7 + y * 0.05) + 4.0 * sin(t * 0.13 + y * 0.11)),
		"sube": fuerza * (6.0 * sin(t * 0.09 + y * 0.13) + 4.0 * sin(t * 0.21 + c) + 3.0 * sin(t * 0.37 + y * 0.07)),
	}


## Nada depende del cuadro exacto de animacion.
func alinear(_t: float) -> void:
	pass


# Para Ale: no hay gravedad más fuerte que la tuya. Siempre caigo hacia ti. Isra.
