extends Node2D
## Marcador de VS Silver: barra de vida doble con marco, iconos, y placas de
## fallos, puntos y tiempo. Reemplaza la barra, el reloj y el texto del motor.

const CARPETA := "res://mods/vs_silver/hud"
const LETRA := preload("res://mods/vs_silver/fonts/silver.ttf")
const TINTA := Color("e8faff")

## La barra va partida en dos (pedido del usuario): cada mitad de marco.png en su esquina.
var marco: Node2D
var mitades: Array[Sprite2D] = []
var material_vida: ShaderMaterial
var icono_rival: Sprite2D
var icono_jugador: Sprite2D
var fallos: Label
var puntos: Label
var titulo: Label
var reloj: Label
var lleno: ColorRect
## Musica de la cancion (lo pone scripts/silver.gd): cada cancion mueve la interfaz a su manera.
var ritmo_cancion: String = ""
var ritmo_golpe: float = 0.0
var ritmo_graves: float = 0.0
var ritmo_todo: float = 0.0
var puntuacion: RatingManager
var vida: float = 0.5
var visibilidad: float = 0.0
## Lo pone scripts/silver.gd: 0 mientras hay barras de cine. Se va rapido y vuelve despacio.
var cine_meta: float = 1.0
var cine: float = 1.0
var base_abajo: bool = false
## Lo pone scripts/silver.gd: 0 en los silencios largos y con el fondo blanco.
var presencia: float = 1.0
## Viaje en blanco: la barra y los iconos se van a negro (lo pone scripts/silver.gd).
var viaje: float = 0.0
## Efectos: brillo al acertar, golpe rojo al fallar, brillo del rival al drenar, sacudida y rebote de las placas.
var brillo: float = 0.0
var rojo: float = 0.0
var drena: float = 0.0
var sacude: float = 0.0
var pop_puntos: float = 0.0
## Vida de hace un momento (lo perdido se ve caer) y carga completa: x del rival, y del jugador.
var vida_antes: float = 0.5
var llena := Vector2.ZERO
## Para pruebas: --vida=100 deja la barra en ese porcentaje.
var vida_fija: float = -1.0
var pop_fallos: float = 0.0
var reloj_efectos: float = 0.0
var tween_aviso: Tween
## Color del destello de cada calificacion.
const COLOR_AVISO := {&"sick": Color(0.55, 1.6, 1.8), &"good": Color(1.5, 1.5, 0.8), &"bad": Color(1.6, 0.9, 0.5), &"shit": Color(1.5, 0.5, 0.5)}


func _ready() -> void:
	# Despues de scripts/silver.gd (1000), que es quien agranda la interfaz con cada golpe.
	process_priority = 1100
	var hud := get_parent()
	for nombre: String in ["HealthBar", "TimeBar"]:
		var viejo := hud.get_node_or_null(nombre)
		if viejo:
			viejo.queue_free()
	hud.health_bar = null
	hud.time_bar = null
	if not is_instance_valid(Game.instance):
		return
	puntuacion = get_tree().get_first_node_in_group(&"RatingManager")
	if puntuacion:
		puntuacion.applied_rating.connect(_al_calificar)

	marco = Node2D.new()
	material_vida = ShaderMaterial.new()
	material_vida.shader = load(CARPETA + "/vida.gdshader")
	add_child(marco)
	for i: int in 2:
		var mitad := Sprite2D.new()
		mitad.texture = load(CARPETA + "/marco.png")
		mitad.centered = false
		mitad.region_enabled = true
		mitad.region_rect = Rect2(560.0 * i, 0.0, 560.0, 112.0)
		mitad.material = material_vida
		marco.add_child(mitad)
		mitades.push_back(mitad)

	icono_rival = Sprite2D.new()
	icono_jugador = Sprite2D.new()
	icono_jugador.flip_h = true
	for icono: Sprite2D in [icono_rival, icono_jugador]:
		icono.hframes = 2
		icono.scale = Vector2(0.56, 0.56)
		add_child(icono)

	_placa("hud_fallos", 0.0)
	_placa("hud_puntos", 1129.0)
	_placa("hud_tiempo", 549.0)
	fallos = _texto(4.0, 2.0, 142.0, 12)
	puntos = _texto(1133.0, 2.0, 142.0, 12)
	titulo = _texto(555.0, 3.0, 170.0, 13)
	reloj = _texto(555.0, 17.0, 170.0, 17)
	var pista := ColorRect.new()
	pista.color = Color("244455")
	pista.position = Vector2(564.0, 37.0)
	pista.size = Vector2(152.0, 2.0)
	add_child(pista)
	lleno = ColorRect.new()
	lleno.color = Color("72f1e7")
	lleno.position = pista.position
	lleno.size = Vector2(0.0, 2.0)
	add_child(lleno)

	modulate.a = 0.0
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--vida="):
			vida_fija = float(argumento.trim_prefix("--vida=")) / 100.0
	Game.instance.ready_post.connect(_al_cargar)
	if hud.has_signal(&"downscroll_changed"):
		hud.downscroll_changed.connect(_acomodar)
	_acomodar(SaveData.get_save_value(&"core", "downscroll", false))
	_apartar_avisos()


func _placa(nombre: String, x: float) -> void:
	var placa := Sprite2D.new()
	placa.texture = load("%s/%s.png" % [CARPETA, nombre])
	placa.centered = false
	placa.position = Vector2(x, 0.0)
	add_child(placa)


func _texto(x: float, y: float, ancho: float, tam: int) -> Label:
	var texto := Label.new()
	texto.position = Vector2(x, y)
	texto.size = Vector2(ancho, tam + 4.0)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.pivot_offset = texto.size / 2.0
	texto.add_theme_font_override(&"font", LETRA)
	texto.add_theme_font_size_override(&"font_size", tam)
	texto.add_theme_color_override(&"font_color", TINTA)
	add_child(texto)
	return texto


func _al_cargar() -> void:
	var juego := Game.instance
	if juego.opponent and juego.opponent.icon and juego.opponent.icon.texture:
		icono_rival.texture = juego.opponent.icon.texture
	if juego.player and juego.player.icon and juego.player.icon.texture:
		icono_jugador.texture = juego.player.icon.texture
	if juego.metadata:
		titulo.text = String(juego.metadata.display_name)
		if titulo.text.length() > 20:
			titulo.add_theme_font_size_override(&"font_size", 11)


## Con las notas abajo la barra sube, igual que en el mod original.
## Pedido del usuario: «SICK», «GOOD» y el combo estorbaban la vista; van chicos, arriba al centro y translucidos.
func _apartar_avisos() -> void:
	var hud_juego: Node = get_parent()
	var avisos: Node2D = hud_juego.get(&"rating_container") if hud_juego else null
	if avisos == null:
		return
	avisos.position = Vector2(640.0, 118.0)
	avisos.scale = Vector2(0.55, 0.55)
	for hijo: Node in avisos.get_children():
		if hijo is CanvasItem:
			hijo.modulate.a = 0.45


## Cada calificacion: al acertar la barra brilla, los puntos rebotan y el aviso («SICK», «GOOD»...) entra girando
## con un destello de su color; al fallar la barra del jugador se pone roja, tiembla y la placa de fallos rebota.
func _al_calificar(calificacion: Rating, _nota: NoteData, _mult: float) -> void:
	if calificacion == puntuacion.miss_rating:
		rojo = 1.0
		sacude = 1.0
		pop_fallos = 1.0
		return
	brillo = maxf(brillo, 0.55 if calificacion.name == &"sick" else 0.3)
	pop_puntos = 1.0
	var hud_juego: Node = get_parent()
	var avisos: Node2D = hud_juego.get(&"rating_container") if hud_juego else null
	if avisos == null:
		return
	var letrero: Sprite2D = avisos.get(&"rating_sprite")
	if letrero == null:
		return
	letrero.rotation = randf_range(-0.18, 0.18)
	# Se respeta la transparencia que le puso _apartar_avisos.
	var alfa := letrero.modulate.a
	var destello: Color = COLOR_AVISO.get(calificacion.name, Color(1.4, 1.4, 1.4))
	destello.a = alfa
	letrero.modulate = destello
	if not letrero.has_meta(&"y0"):
		letrero.set_meta(&"y0", letrero.position.y)
	var base_y: float = letrero.get_meta(&"y0")
	letrero.position.y = base_y - 14.0
	if tween_aviso:
		tween_aviso.kill()
	tween_aviso = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween_aviso.tween_property(letrero, ^"rotation", 0.0, 0.35)
	tween_aviso.tween_property(letrero, ^"position:y", base_y, 0.35)
	tween_aviso.tween_property(letrero, ^"modulate", Color(1.0, 1.0, 1.0, alfa), 0.4).set_trans(Tween.TRANS_SINE)


## Silver le quita vida al jugador: su lado de la barra brilla y el del jugador se tine de rojo.
func drenado() -> void:
	drena = 1.0
	rojo = maxf(rojo, 0.35)


func _acomodar(abajo: bool) -> void:
	base_abajo = abajo
	poner_lado(0.0)


## «gira»: cuando las flechas cruzan al otro lado, la barra cruza con ellas (k de 0 a 1).
func poner_lado(k: float) -> void:
	if marco == null:
		return
	var base := 79.0 if base_abajo else 641.0
	var barra_y := base + (720.0 - base - base) * k
	var centro_y := barra_y + 5.0 + (360.0 - barra_y) * 0.045
	marco.position = Vector2(80.0, centro_y - 56.0)
	var abre := _apertura()
	mitades[0].position.x = -abre
	mitades[1].position.x = 560.0 + abre
	icono_rival.position = Vector2(150.0 - abre, centro_y)
	icono_jugador.position = Vector2(1130.0 + abre, centro_y)


## Cuanto se corre cada mitad hacia su orilla. En telefonos anchos llega hasta la orilla real; con las notas
## abajo la barra va arriba y en pantallas tactiles deja libre el boton de pausa.
func _apertura() -> float:
	var tactil := Global.is_mobile or SilverMenus.args().has("--toques")
	var libre := 130.0 if tactil and base_abajo else 8.0
	return 94.0 + SilverMenus.lados() - libre


func _process(delta: float) -> void:
	var juego := Game.instance
	if not is_instance_valid(juego) or marco == null:
		return
	visibilidad = move_toward(visibilidad, 1.0 if juego.song_started else 0.0, delta * 2.0)
	cine = move_toward(cine, cine_meta, delta * (2.2 if cine_meta > cine else 7.0))
	modulate.a = visibilidad * cine * presencia
	var tinta := 1.0 - viaje
	marco.modulate = Color(tinta, tinta, tinta)
	icono_rival.modulate = Color(tinta, tinta, tinta)
	icono_jugador.modulate = Color(tinta, tinta, tinta)

	if puntuacion:
		vida = lerpf(vida, clampf(puntuacion.get_health_percent() / 100.0, 0.0, 1.0), minf(1.0, delta * 9.0))
		if vida_fija >= 0.0:
			vida = vida_fija
		var automatico: bool = juego.strumlines.has(&"player") and juego.strumlines[&"player"].cpu
		fallos.text = "JUEGO AUTOMÁTICO" if automatico else "FALLOS  %d" % puntuacion.misses
		puntos.text = "PUNTOS  %d" % puntuacion.score
	material_vida.set_shader_parameter(&"u_novio", vida)
	vida_antes = vida if vida > vida_antes else maxf(vida, lerpf(vida_antes, vida, minf(1.0, delta * 2.6)))
	# La otra barra sube al llegar al tope y se va al perder un poco.
	llena.y = move_toward(llena.y, 1.0 if vida > (0.94 if llena.y > 0.0 else 0.985) else 0.0, delta * 2.4)
	llena.x = move_toward(llena.x, 1.0 if vida < (0.06 if llena.x > 0.0 else 0.015) else 0.0, delta * 2.4)
	material_vida.set_shader_parameter(&"u_antes", vida_antes)
	material_vida.set_shader_parameter(&"u_llena", llena)
	material_vida.set_shader_parameter(&"u_golpe", ritmo_golpe)
	reloj_efectos += delta
	brillo = move_toward(brillo, 0.0, delta * 2.5)
	rojo = move_toward(rojo, 0.0, delta * 2.2)
	drena = move_toward(drena, 0.0, delta * 3.0)
	sacude = move_toward(sacude, 0.0, delta * 4.0)
	pop_puntos = move_toward(pop_puntos, 0.0, delta * 5.0)
	pop_fallos = move_toward(pop_fallos, 0.0, delta * 4.0)
	material_vida.set_shader_parameter(&"u_tiempo", reloj_efectos)
	material_vida.set_shader_parameter(&"u_brillo", brillo)
	material_vida.set_shader_parameter(&"u_rojo", rojo)
	material_vida.set_shader_parameter(&"u_drena", drena)
	material_vida.set_shader_parameter(&"u_peligro", clampf((0.25 - vida) / 0.15, 0.0, 1.0))
	var sacudida := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 6.0 * sacude * sacude
	# El zoom y el ladeo agrandan y giran toda la interfaz; aqui se deshacen para que la vida y las
	# estadisticas queden fijas (pedido del usuario). Las notas si los siguen.
	var padre := get_parent() as Control
	if padre:
		transform = padre.get_transform().affine_inverse() * Transform2D(0.0, padre.position + sacudida)
	else:
		position = sacudida
	puntos.scale = Vector2.ONE * (1.0 + 0.12 * pop_puntos)
	fallos.scale = Vector2.ONE * (1.0 + 0.18 * pop_fallos)
	fallos.add_theme_color_override(&"font_color", TINTA.lerp(Color(1.0, 0.35, 0.4), pop_fallos))
	puntos.add_theme_color_override(&"font_color", TINTA.lerp(Color(0.6, 1.0, 1.0), pop_puntos))
	icono_jugador.scale = Vector2.ONE * (0.56 + 0.05 * pop_puntos - 0.04 * pop_fallos)
	icono_jugador.frame = 1 if vida <= 0.2 else 0
	icono_rival.frame = 1 if vida >= 0.8 else 0
	_ritmo_interfaz()

	var largo := 0.0
	if juego.song_player and juego.song_player.stream:
		largo = juego.song_player.stream.get_length()
	var t := 0.0
	if is_instance_valid(Conductor.instance):
		t = maxf(0.0, Conductor.instance.time)
	lleno.size.x = 152.0 * (clampf(t / largo, 0.0, 1.0) if largo > 0.0 else 0.0)
	var faltan := int(maxf(0.0, largo - t))
	reloj.text = "%d:%02d" % [faltan / 60, faltan % 60]


## La interfaz tambien sigue la musica, distinta en cada cancion (pedido del usuario).
func _ritmo_interfaz() -> void:
	var g := ritmo_golpe
	icono_rival.scale = Vector2.ONE * 0.56
	icono_rival.self_modulate = Color.WHITE
	marco.scale = Vector2.ONE
	reloj.scale = Vector2.ONE
	match ritmo_cancion:
		"sunset":
			# Tranquila: la barra toma un brillo calido que crece con la musica.
			material_vida.set_shader_parameter(&"u_brillo", maxf(brillo, 0.28 * ritmo_todo))
		"spatial_power":
			# El icono de Silver late en azul con los graves.
			icono_rival.scale = Vector2.ONE * (0.56 + 0.07 * g)
			icono_rival.self_modulate = Color.WHITE.lerp(Color(0.55, 0.85, 1.6), g)
		"timeless_duel":
			# El reloj hace tic con cada bombo.
			reloj.pivot_offset = reloj.size / 2.0
			reloj.scale = Vector2.ONE * (1.0 + 0.22 * g)
		"absolution":
			# La barra se enciende en blanco con cada bombo.
			material_vida.set_shader_parameter(&"u_brillo", maxf(brillo, 0.55 * g))
		"endless_encore_remix":
			# Ecualizador: la barra se ensancha con los graves y los iconos brincan.
			marco.scale = Vector2(1.0, 1.0 + 0.10 * ritmo_graves)
			icono_rival.scale = Vector2.ONE * (0.56 + 0.05 * ritmo_graves)
			icono_jugador.scale *= 1.0 + 0.08 * ritmo_graves


# Para Ale: esta es la barra de vida. La mía se llena con tu risa. Isra.
