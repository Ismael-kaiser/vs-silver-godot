extends FunkinScript
## Guion de las canciones ocultas (tecla 9 en el Free Play): Greetings, Karmic y Black Humor de «Vs Var Overhaul».
## El mod original no trae efectos; estos son propios, con la idea del video de la fanbuild (siluetas con reflector,
## revelado con trueno, barras de cine, intermedio de luna en blanco y negro) y llevados mas lejos, a ritmo.
## Todo sale del segundo de la cancion (sirve igual al saltar, pausar o repetir); solo los sonidos y el cambio
## de Varelt se disparan una vez.
## Luz realista (pedido del usuario): cada personaje tiene su reflejo y su sombra en el piso (copias de su dibujo
## volteadas sobre la linea donde pisa), las ventanas proyectan su luz en el piso y sueltan haces, el escenario
## queda mas oscuro de base y los personajes llevan relieve (lado en sombra y filo de luz).

const C := "res://mods/vs_silver/covers"
const POSES := {"sing_left": Vector2(-34.0, 0.0), "sing_right": Vector2(34.0, 0.0), "sing_up": Vector2(0.0, -34.0), "sing_down": Vector2(0.0, 34.0)}
## Pedazo del mundo que cubren el reflector y el cielo.
const AREA := Rect2(-1500.0, -1100.0, 5400.0, 3200.0)
## Segundos de cada cancion donde cae un golpe epico (truenos, caidas, entradas y salidas de cada parte).
const GOLPES := {
	"greetings": [52.8, 68.8, 100.8, 164.8],
	"karmic": [58.84, 108.39, 133.16, 145.55],
	"black_humor": [69.12, 84.48, 99.84, 143.78, 145.62],
}
const PISO := 1175.0
const ROJO := Color(0.86, 0.08, 0.18)
const TIBIO := Color(1.0, 0.93, 0.8)


## Como se ve la cancion en un instante. Cada cancion llena uno por cuadro.
class Cuadro:
	var negro := 0.0
	var sombra := 0.0
	var sil_rival := 0.0
	var sil_jugador := 0.0
	var sil_amiga := 0.0
	var color_rival := Color.WHITE
	var color_jugador := Color.WHITE
	var alfa_rival := 1.0
	var alfa_jugador := 1.0
	var alfa_amiga := 1.0
	var brillo := 1.0
	var foco := 0.0
	var foco_x := 0.5
	var foco_ancho := 1700.0
	var color_foco := TIBIO
	var foco_rival := 0.0
	var rayos := 0.0
	var saturacion := 1.0
	var contraste := 1.0
	var tinte := Color.WHITE
	var vineta := 0.0
	var color_vineta := Color.BLACK
	var aberracion := 0.0
	var barras := 0.0
	var destello := 0.0
	var color_destello := Color.WHITE
	var grano := 0.0
	var cielo := 0.0
	var lamparas := 0.0
	var resplandor := 1.0
	var interfaz := 1.0
	var notas := 1.0
	var zoom := 1.0
	var late := 0
	var fuerza_late := 0.02
	var aberra_late := 0.0
	var tiembla := 0.0
	var forzar := &""
	var sube := 0.0
	var mecer := 0.0
	var brasas := 0.0
	## Luz de base del escenario (menos de 1 = mas oscuro), relieve de luz en los personajes, luz de ventanas.
	var ambiente := 0.78
	var relieve := 1.0
	var ventanas := 1.0
	## Modchart: ola (cada flecha sube y baja), vaiven (toda la fila de lado a lado), salto (brinco al pulso)
	## y giro (la fila se ladea al pulso), en pixeles y grados.
	## Niebla con volumen junto al piso (0 a 1).
	var niebla := 0.0
	## Blanco y negro de toda la pantalla, notas incluidas.
	var gris_total := 0.0
	## Resplandor de cine (lo claro se desborda) y cuanto se ve como pelicula vieja (0 a 1).
	var halo := 0.06
	## Estelas que deja la rival al cantar (0 = ninguna; si no, que tan fuertes) con su color.
	var estelas := 0.0
	var color_estela := Color(1.0, 0.25, 0.35)
	## Lo mismo para Boyfriend (sus estelas son celestes).
	var estelas_jugador := 0.0
	## Efectos sobre el dibujo de cada quien: orilla de luz (todos), tinta y venas (Varelt)
	## y deshacerse en rombos (1 = ya no se ve).
	var filo := 0.3
	var tinta := 0.0
	var venas := 0.0
	var rombos_rival := 0.0
	## Distorsion de Silver en Spatial Power: el espacio se dobla alrededor de la rival (deforma) y la imagen entera
	## se mece como vista a traves de agua (liquido). De 0 a 1.
	var deforma := 0.0
	var liquido := 0.0
	## Que tan arriba de su lugar va volando la rival (px).
	var vuelo := 0.0
	## La imagen se ladea a un lado y al otro con cada pulso (grados) y las notas que vienen brincan con el ritmo (px).
	var inclina := 0.0
	var brinco := 0.0
	var pelicula := 0.0
	## Onda de choque que dobla la imagen (0 a 1; menos de 0, apagada) y desde donde sale, en pantalla.
	var anillo := -1.0
	var centro_anillo := Vector2(0.5, 0.5)

	## Desenfoque hacia el centro, cuadro de impacto y tajo en diagonal (menos de 0, apagado).
	var radial := 0.0
	var impacto := 0.0
	var tajo := -1.0
	## En un golpe epico las barras se salen un instante (1 = fuera) y las flechas vuelven a entrar girando
	## (0 al caer el golpe, 1 ya en su lugar).
	var fuera := 0.0
	var reentra := 1.0

	## Golpe epico en un segundo dado: justo antes cruza un tajo negro; al caer, un cuadro de impacto, la camara
	## se empuja hacia adentro con desenfoque, tiembla y sale la onda de choque.
	func golpe_epico(t: float, cuando: float) -> void:
		var d := t - cuando
		if d >= -0.2 and d < 0.0:
			tajo = (d + 0.2) / 0.2
		if d >= -0.2 and d < 0.08:
			fuera = 1.0
		if d >= 0.0 and d < 0.55:
			reentra = minf(reentra, d / 0.55)
		if d >= 0.0 and d < 0.75:
			var k := 1.0 - d / 0.75
			if d < 0.085:
				impacto = 1.0
			radial = maxf(radial, k * k)
			zoom *= 1.0 + 0.11 * k * k * k
			tiembla = maxf(tiembla, 10.0 * k * k)
			aberracion = maxf(aberracion, 0.006 * k)
		onda_de_choque(t, cuando)

	## Suelta una onda de choque en un segundo dado; dura 0.9 s.
	func onda_de_choque(t: float, cuando: float, donde: Vector2 = Vector2(0.5, 0.55)) -> void:
		if t >= cuando and t < cuando + 0.9:
			anillo = (t - cuando) / 0.9
			centro_anillo = donde
	var ola := 0.0
	var vaiven := 0.0
	var salto := 0.0
	var giro := 0.0

	func destellar(cuanto: float, color: Color) -> void:
		if cuanto > destello:
			destello = cuanto
			color_destello = color


var cancion := ""
var lado := &"opponent"
var zoom_base := 0.6
var velocidad_base := 1.0
var golpe := 0.0
var tinte_fallo := 0.0
var reloj := 0.0
var material_post: ShaderMaterial
var focos: Array[ColorRect] = []
var cielo: ColorRect
var rayos: Array[ColorRect] = []
var capas: Array[Sprite2D] = []
var siluetas: Dictionary = {}
var brasas: CPUParticles2D
var hechos: Dictionary = {}
var bocina: AudioStreamPlayer
var sonido_fallo: AudioStreamPlayer
var sangre: Character
var cambiado := false
var ultimo: Cuadro
var rojo := false
var suelo := PISO
var dobles: Array[Dictionary] = []
var ventanas: Array[Sprite2D] = []
var lunas: Array[Sprite2D] = []
var cielo_ventana: Sprite2D
var zona_luna := Vector2.ONE
var nieblas: Array[ColorRect] = []
var haces_luna: Array[ColorRect] = []
## Notas: las dos filas, donde estaba cada cosa, sus chispas y hasta cuando dura cada cola sostenida.
var filas: Array[Strumline2D] = []
var base_filas: Array[Vector2] = []
var base_flechas: Array = []
var medida_flechas: Array = []
var golpes_nota: Array = []
var chorros_nota: Array = []
var colas: Dictionary = {}
## Entradas y salidas: cuanto se ven ya las flechas y las barras (0 a 1); se acercan suave a lo que pide la cancion,
## asi nada aparece ni desaparece de golpe. Tambien donde estaban la barra de vida y la de tiempo.
var ver_notas := 0.0
var ver_interfaz := 0.0
var casa_barras: Dictionary = {}
## Por donde va la fila de la rival.
var lugar_rival := Vector2(-1.0, -1.0)
## Punto de la cabeza de la rival dentro de su dibujo: de ahi cuelgan sus flechas.
var cabeza_rival := Vector2.ZERO
var paso := 0.016
var material_gris: ShaderMaterial
## Serpiente (la misma ondulacion de las notas de Silver): la ola de cada lado corre con sus notas.
const OLA_ACOMPANA := 0.5
const OLA_K := 0.013
var fase_ola: Array[float] = [0.0, 0.0]
var colas_onduladas := false
## Cuerda: cada flecha del jugador guarda por donde paso, y las notas y la cola, cuanto mas lejos de ella,
## repiten ese movimiento con mas retraso. Asi la columna no se ve tiesa. historia[carril] = lista de (segundo, corrimiento).
const RETRASO_CUERDA := 0.00028
var historia: Array = [[], [], [], []]
var cuerda_activa := false
var estelas_vivas := 0
var pieza_liquido: ColorRect
## Altura normal de la rival, para cuando entra volando.
var lugar_vuelo := INF
var ladeo := 0.0
var zonas_niebla: Array[Rect2] = []
var hojas_cola: Dictionary = {}
var rect_gris: ColorRect
var lugar_amiga := Vector2.ZERO


func _ready_post() -> void:
	cancion = String(Game.load_settings[&"song_name"])
	rojo = cancion == "black_humor"
	process_priority = 1000
	suelo = 1205.0 if rojo else PISO
	game.song_player.volume_db = SilverMezcla.ganancia(cancion)
	SilverMenus.ultimo_fallo = &""
	if rating_manager:
		rating_manager.gameover_file_path = "res://mods/vs_silver/menus/derrota.tscn"
	if SilverMenus.juego_automatico() and game.strumlines.has(&"player"):
		game.strumlines[&"player"].cpu = true
	# Notas «No Animation» (cuando hieren a Varelt): no cambian su pose.
	for clave: Variant in game.chart.strumlines:
		for n: NoteData in game.chart.strumlines[clave].notes:
			if n.type == &"No Animation":
				n.sing_animations = false
	if is_instance_valid(stage):
		zoom_base = stage.default_zoom
	velocidad_base = game.scroll_speed
	if is_instance_valid(spectator):
		lugar_amiga = spectator.position
	bocina = AudioStreamPlayer.new()
	bocina.max_polyphony = 3
	add_child(bocina)
	_armar_escenario()
	_armar_personajes()
	_armar_post()
	_armar_notas()
	if cancion == "black_humor":
		sangre = (load(C + "/personajes/varelt_blood/varelt_blood.tscn") as PackedScene).instantiate()
	_process(0.0)


func _exit_tree() -> void:
	if is_instance_valid(sangre):
		sangre.free()


func _sombreado(nombre: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("%s/sombras/%s.gdshader" % [C, nombre])
	return m


func _lienzo(nombre: String, profundidad: int, zona: Rect2) -> ColorRect:
	var r := ColorRect.new()
	r.position = zona.position
	r.size = zona.size
	r.z_index = profundidad
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = _sombreado(nombre)
	(r.material as ShaderMaterial).set_shader_parameter(&"u_proporcion", zona.size.x / zona.size.y)
	stage.add_child(r)
	return r


func _armar_escenario() -> void:
	if not is_instance_valid(stage):
		return
	for n: Node in stage.get_children():
		if n is Sprite2D and n.has_meta(&"scroll"):
			capas.push_back(n)
			if n.name == &"Light22":
				var suma := CanvasItemMaterial.new()
				suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
				n.material = suma
	cielo = _lienzo("luna", -4, AREA)
	# Luz de las ventanas tendida en el piso: el mismo vitral, volteado, hijo del fondo para que se mueva con el.
	var pared := stage.get_node_or_null(^"Bg") as Sprite2D
	if pared:
		var datos: Array = [[Rect2(1100.0, 250.0, 870.0, 790.0), Vector2(1100.0, 1236.0), Vector2(1.0, 0.5), 0.0]] if rojo else [
			[Rect2(560.0, 250.0, 340.0, 640.0), Vector2(560.0, 1008.0), Vector2(1.3, 0.6), -0.5],
			[Rect2(1660.0, 250.0, 340.0, 640.0), Vector2(1558.0, 1008.0), Vector2(1.3, 0.6), 0.5]]
		for dato: Array in datos:
			var v := Sprite2D.new()
			v.texture = pared.texture
			v.centered = false
			v.region_enabled = true
			v.region_rect = dato[0]
			v.flip_v = true
			v.position = dato[1]
			v.scale = dato[2]
			v.skew = dato[3]
			v.material = _sombreado("luz_ventana")
			var zona: Rect2 = dato[0]
			(v.material as ShaderMaterial).set_shader_parameter(&"u_region", Vector4(zona.position.x, zona.position.y, zona.size.x, zona.size.y))
			(v.material as ShaderMaterial).set_shader_parameter(&"u_luna", 0.85 if rojo else 0.0)
			pared.add_child(v)
			ventanas.push_back(v)
	# Luna llena detras de las ventanas. En el castillo rojo los tres ventanales dejan ver el cielo de noche con
	# la luna grande en medio (en lugar del vidrio rojo); en el otro, la luna se asoma tras el vitral derecho.
	# De ahi entra un haz de luz fria.
	if pared:
		var hueco := Rect2(1100.0, 240.0, 870.0, 800.0) if rojo else Rect2(1660.0, 250.0, 340.0, 640.0)
		var luna := Sprite2D.new()
		luna.texture = pared.texture
		luna.centered = false
		luna.region_enabled = true
		luna.region_rect = hueco
		luna.position = hueco.position
		luna.material = _sombreado("cielo_ventana" if rojo else "luna_ventana")
		var m_luna := luna.material as ShaderMaterial
		m_luna.set_shader_parameter(&"u_region", Vector4(hueco.position.x, hueco.position.y, hueco.size.x, hueco.size.y))
		pared.add_child(luna)
		zona_luna = hueco.size * pared.scale
		if rojo:
			cielo_ventana = luna
		else:
			m_luna.set_shader_parameter(&"u_centro", Vector2(0.5, 0.36))
			m_luna.set_shader_parameter(&"u_radio", 0.20)
			lunas.push_back(luna)
		var centro_x := pared.position.x + (hueco.position.x + hueco.size.x * 0.5) * pared.scale.x
		var arriba_y := pared.position.y + (hueco.position.y + hueco.size.y * 0.25) * pared.scale.y
		var haz_luna := _lienzo("rayos", -3, Rect2(centro_x - 800.0, arriba_y, 1600.0, 1500.0))
		var m_haz_luna := haz_luna.material as ShaderMaterial
		m_haz_luna.set_shader_parameter(&"u_lado", 0.0 if rojo else -1.0)
		m_haz_luna.set_shader_parameter(&"u_a", Vector3(0.80, 0.90, 1.0))
		m_haz_luna.set_shader_parameter(&"u_b", Vector3(0.92, 0.96, 1.0))
		m_haz_luna.set_shader_parameter(&"u_c", Vector3(0.70, 0.82, 1.0))
		haces_luna.push_back(haz_luna)
	if rojo:
		# Haces de luz de luna, apenas rosados por el salon, que bajan de los tres ventanales.
		var haz := _lienzo("rayos", -3, Rect2(136.0, -60.0, 1600.0, 1500.0))
		var m_haz := haz.material as ShaderMaterial
		m_haz.set_shader_parameter(&"u_lado", 0.0)
		m_haz.set_shader_parameter(&"u_a", Vector3(0.80, 0.86, 1.0))
		m_haz.set_shader_parameter(&"u_b", Vector3(1.0, 0.86, 0.92))
		m_haz.set_shader_parameter(&"u_c", Vector3(0.74, 0.80, 1.0))
		rayos.push_back(haz)
	if cancion != "black_humor":
		# Los dos vitrales del castillo: de cada uno cae luz de colores hacia el centro.
		for dato: Array in [[362.0, 1.0], [1786.0, -1.0]]:
			var r := _lienzo("rayos", -3, Rect2(dato[0] - 700.0, 40.0, 1400.0, 1300.0))
			(r.material as ShaderMaterial).set_shader_parameter(&"u_lado", dato[1])
			rayos.push_back(r)
	for i: int in 2:
		focos.push_back(_lienzo("foco", -2, AREA))
	# Niebla: una capa alta detras de los personajes (tuerce la luz que la atraviesa) y una baja por delante.
	# Cada una ocupa solo la franja donde hay bruma, y su ruido viene de una textura que se repite.
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.012
	ruido.fractal_octaves = 3
	var textura_ruido := NoiseTexture2D.new()
	textura_ruido.width = 256
	textura_ruido.height = 256
	textura_ruido.seamless = true
	textura_ruido.noise = ruido
	var luz_mundo := Vector2(1000.0, 300.0)
	if pared:
		luz_mundo = pared.position + (Vector2(1535.0, 520.0) if rojo else Vector2(1830.0, 560.0)) * pared.scale
	for frente: bool in [false, true]:
		var alto := 300.0 if frente else 900.0
		var pie := suelo + (70.0 if frente else 0.0)
		var zona := Rect2(AREA.position.x, pie - alto - 60.0, AREA.size.x, alto + 60.0 + alto * 0.4)
		var n := _lienzo("niebla_frente" if frente else "niebla", 36 if frente else -1, zona)
		var m_niebla := n.material as ShaderMaterial
		m_niebla.set_shader_parameter(&"u_ruido", textura_ruido)
		m_niebla.set_shader_parameter(&"u_escala", zona.size.y / AREA.size.y)
		m_niebla.set_shader_parameter(&"u_piso", (pie - zona.position.y) / zona.size.y)
		m_niebla.set_shader_parameter(&"u_alto", alto / zona.size.y)
		m_niebla.set_shader_parameter(&"u_semilla", 3.7 if frente else 0.0)
		m_niebla.set_shader_parameter(&"u_color", Vector3(0.50, 0.30, 0.38) if rojo else Vector3(0.62, 0.62, 0.76))
		m_niebla.set_shader_parameter(&"u_luz", (luz_mundo - zona.position) / zona.size)
		m_niebla.set_meta(&"luz_ventana", (luz_mundo - zona.position) / zona.size)
		zonas_niebla.push_back(zona)
		n.visible = false
		nieblas.push_back(n)
	# Polvo que flota en la luz (o brasas en el castillo rojo): puntitos redondos y suaves, pocos y lentos.
	brasas = CPUParticles2D.new()
	brasas.texture = _puntito(28, false)
	brasas.z_index = 40
	brasas.position = Vector2(1000.0, 700.0)
	brasas.amount = 34
	brasas.lifetime = 7.0
	brasas.preprocess = 7.0
	brasas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	brasas.emission_rect_extents = Vector2(1500.0, 560.0)
	brasas.direction = Vector2(0.3, -1.0)
	brasas.spread = 60.0
	brasas.gravity = Vector2(0.0, -6.0 if rojo else 0.0)
	brasas.initial_velocity_min = 8.0
	brasas.initial_velocity_max = 34.0 if rojo else 22.0
	brasas.scale_amount_min = 0.25
	brasas.scale_amount_max = 0.75
	var paso := Gradient.new()
	paso.set_color(0, Color(1.0, 0.45, 0.25, 0.0) if rojo else Color(1.0, 0.96, 0.88, 0.0))
	paso.add_point(0.3, Color(1.0, 0.38, 0.22, 0.75) if rojo else Color(1.0, 0.96, 0.88, 0.42))
	paso.add_point(0.7, Color(1.0, 0.30, 0.18, 0.6) if rojo else Color(0.95, 0.95, 1.0, 0.36))
	paso.set_color(3, Color(0.9, 0.05, 0.1, 0.0) if rojo else Color(0.9, 0.94, 1.0, 0.0))
	brasas.color_ramp = paso
	var suma_brasas := CanvasItemMaterial.new()
	suma_brasas.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	brasas.material = suma_brasas
	stage.add_child(brasas)


func _armar_personajes() -> void:
	for clave: StringName in [&"player", &"opponent", &"spectator"]:
		var c: Character = get(clave)
		if is_instance_valid(c):
			siluetas[clave] = _sombreado("silueta")
			c.set_character_material(siluetas[clave])
			_doblar(clave, c)


## Medidas del personaje en reposo: la linea donde pisa (en su espacio) y, dentro de su dibujo, donde queda
## el piso, cuanto mide de alto y donde esta su centro. Con eso se dan sombra, reflejo y relieve sin parpadeos.
func _medir(clave: StringName, c: Character) -> Dictionary:
	var s := c.sprite as AnimatedSprite2D
	var cuadro := s.sprite_frames.get_frame_texture(s.animation, 0) as AtlasTexture
	var ancho := 400.0
	var fila := 400.0
	if cuadro:
		ancho = cuadro.get_width()
		fila = cuadro.get_height()
		var imagen := cuadro.get_image()
		if imagen:
			if imagen.is_compressed():
				imagen.decompress()
			for y: int in range(imagen.get_height() - 1, -1, -1):
				var hay := false
				for x: int in range(0, imagen.get_width(), 4):
					if imagen.get_pixel(x, y).a > 0.5:
						hay = true
						break
				if hay:
					fila = cuadro.margin.position.y + y + 1.0
					break
	var pie := s.offset.y + fila
	# Neu vuela: su reflejo y su sombra caen en el piso de verdad, no en la orilla de su vestido.
	if cancion == "karmic" and clave == &"opponent":
		pie = (c.to_local(Vector2(c.global_position.x, suelo)).y - s.position.y) / s.scale.y
	if clave == &"opponent":
		cabeza_rival = Vector2(s.offset.x + ancho * 0.5, s.offset.y + (cuadro.margin.position.y if cuadro else 0.0))
	return {"linea": s.position.y + pie * s.scale.y, "pie": pie, "alto": fila, "centro": s.offset.x + ancho * 0.5}


## Dos copias del dibujo del personaje colgadas de el: su sombra (aplastada y ladeada) y su reflejo (volteado).
func _doblar(clave: StringName, c: Character) -> void:
	var s := c.sprite as AnimatedSprite2D
	if s == null or s.sprite_frames == null:
		return
	var medida := _medir(clave, c)
	var linea: float = medida["linea"]
	var d := {"clave": clave, "original": s, "linea": linea}
	var materiales: Array[ShaderMaterial] = [siluetas[clave]]
	for tipo: String in ["sombra", "reflejo"]:
		var pivote := Node2D.new()
		pivote.position = Vector2(0.0, linea)
		pivote.z_index = -1
		if tipo == "sombra":
			pivote.scale = Vector2(1.0, -0.24)
			pivote.skew = 0.55 if clave == &"opponent" else (-0.55 if clave == &"player" else 0.0)
		else:
			pivote.scale = Vector2(1.0, -1.0)
		var copia := AnimatedSprite2D.new()
		copia.sprite_frames = s.sprite_frames
		copia.animation = s.animation
		copia.centered = s.centered
		copia.scale = s.scale
		copia.position = s.position - Vector2(0.0, linea)
		copia.material = _sombreado(tipo)
		pivote.add_child(copia)
		c.add_child(pivote)
		c.move_child(pivote, 0)
		d[tipo] = copia
		d["pivote_" + tipo] = pivote
		materiales.push_back(copia.material)
	for m: ShaderMaterial in materiales:
		m.set_shader_parameter(&"u_pie", medida["pie"])
		m.set_shader_parameter(&"u_alto", medida["alto"])
	siluetas[clave].set_shader_parameter(&"u_centro", medida["centro"])
	siluetas[clave].set_shader_parameter(&"u_lado_luz", 1.0 if clave == &"opponent" else (-1.0 if clave == &"player" else 0.0))
	dobles.push_back(d)


## Puntito redondo y suave (o rombo, para las notas) hecho al vuelo, para que las particulas no sean cuadros.
func _puntito(lado: int, rombo: bool) -> ImageTexture:
	var imagen := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	for y: int in lado:
		for x: int in lado:
			var d := Vector2((x + 0.5) / lado - 0.5, (y + 0.5) / lado - 0.5) * 2.0
			var lejos := (absf(d.x) * 1.5 + absf(d.y)) if rombo else d.length()
			var a := clampf((1.0 - lejos) * (6.0 if rombo else 1.6), 0.0, 1.0)
			imagen.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a if not rombo else a))
	return ImageTexture.create_from_image(imagen)


## Notas: guarda donde va cada flecha (para moverlas con el modchart) y le cuelga a cada una su cascada de
## rombos: un golpe al acertar y un chorro mientras se sostiene una cola.
func _armar_notas() -> void:
	if hud == null:
		return
	var rombo := _puntito(18, true)
	var apaga := Gradient.new()
	apaga.set_color(0, Color(1.0, 0.95, 0.96, 1.0))
	apaga.add_point(0.45, Color(0.95, 0.22, 0.36, 0.9))
	apaga.set_color(2, Color(0.45, 0.02, 0.12, 0.0))
	for clave: StringName in [&"opponent_renderer", &"player_renderer"]:
		var fila := hud.get(clave) as Strumline2D
		if fila == null:
			continue
		filas.push_back(fila)
		fila.note_spawned.connect(func(nota: Note2D) -> void:
			var vieja := nota.get_node_or_null(^"ColaOndulada")
			if vieja:
				vieja.free()
				nota.hold_clip.visible = nota.data != null and nota.data.length > 0.0)
		base_filas.push_back(fila.position)
		var lugares: Array[Vector2] = []
		var medidas: Array[Vector2] = []
		var golpes: Array[CPUParticles2D] = []
		var chorros: Array[CPUParticles2D] = []
		for flecha: Receptor2D in fila.receptors:
			lugares.push_back(flecha.position)
			medidas.push_back(flecha.sprite.scale if flecha.sprite else Vector2.ONE)
			for continuo: bool in [false, true]:
				var p := CPUParticles2D.new()
				p.texture = rombo
				p.z_index = 2
				p.amount = 10 if continuo else 7
				p.lifetime = 0.75
				p.one_shot = not continuo
				p.explosiveness = 0.0 if continuo else 0.92
				p.emitting = false
				p.direction = Vector2(0.0, -1.0)
				p.spread = 55.0
				p.initial_velocity_min = 90.0
				p.initial_velocity_max = 250.0
				p.gravity = Vector2(0.0, 640.0)
				p.angular_velocity_min = -260.0
				p.angular_velocity_max = 260.0
				p.scale_amount_min = 0.55
				p.scale_amount_max = 1.15
				p.color_ramp = apaga
				flecha.add_child(p)
				if continuo:
					chorros.push_back(p)
				else:
					golpes.push_back(p)
		if clave == &"opponent_renderer" and is_instance_valid(opponent) and is_instance_valid(stage):
			# Como las notas a la espalda de Silver: la fila de la rival vive en el escenario, detras de ella.
			fila.reparent(stage, false)
			fila.z_index = opponent.z_index - 3
			fila.scale = Vector2(0.72, 0.72)
		base_flechas.push_back(lugares)
		medida_flechas.push_back(medidas)
		golpes_nota.push_back(golpes)
		chorros_nota.push_back(chorros)


func _on_note_hit(note: NoteData, strumline_key: StringName) -> void:
	var lado := 1 if strumline_key == &"player" else 0
	var carril := note.direction % 4
	if lado >= golpes_nota.size() or carril >= (golpes_nota[lado] as Array).size():
		return
	var golpe_nota: CPUParticles2D = golpes_nota[lado][carril]
	golpe_nota.restart()
	golpe_nota.emitting = true
	if note.length > 0.0:
		colas["%d:%d" % [lado, carril]] = note.time + note.length
	if lado == 0 and ultimo and ultimo.estelas > 0.01:
		_dejar_estela(opponent, carril, ultimo.estelas, ultimo.color_estela)
	if lado == 1 and ultimo and ultimo.estelas_jugador > 0.01:
		_dejar_estela(player, carril, ultimo.estelas_jugador, Color(0.35, 0.85, 1.0))


## Quien canta deja una estela de su color: una copia de su pose que se va un poco hacia donde canta
## y se apaga enseguida.
func _dejar_estela(quien: Character, carril: int, fuerza: float, color: Color) -> void:
	if not is_instance_valid(quien) or estelas_vivas >= 8:
		return
	var dibujo := quien.sprite as AnimatedSprite2D
	if dibujo == null or dibujo.sprite_frames == null:
		return
	var estela := Sprite2D.new()
	estela.texture = dibujo.sprite_frames.get_frame_texture(dibujo.animation, dibujo.frame)
	estela.centered = dibujo.centered
	estela.offset = dibujo.offset
	estela.position = dibujo.position
	estela.scale = dibujo.scale
	estela.flip_h = dibujo.flip_h
	estela.z_index = -1
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	estela.material = suma
	estela.modulate = Color(color.r, color.g, color.b, 0.55 * fuerza)
	quien.add_child(estela)
	estelas_vivas += 1
	var hacia: Vector2 = [Vector2(-46.0, 0.0), Vector2(0.0, 40.0), Vector2(0.0, -46.0), Vector2(46.0, 0.0)][carril % 4]
	var tw := estela.create_tween().set_parallel()
	tw.tween_property(estela, ^"position", estela.position + hacia, 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(estela, ^"modulate:a", 0.0, 0.42)
	tw.chain().tween_callback(func() -> void:
		estelas_vivas -= 1
		estela.queue_free())


## Cuanto se corre lo que esta a «distancia» pixeles de la flecha: lo que la flecha hizo hace un rato, menos lo de ahora.
func _cuerda(carril: int, t: float, distancia: float) -> float:
	var lista: Array = historia[carril]
	if lista.size() < 2:
		return 0.0
	var ahora: float = (lista[lista.size() - 1] as Vector2).y
	var cuando := t - distancia * RETRASO_CUERDA
	var antes: float = (lista[0] as Vector2).y
	var lo := 0
	var hi := lista.size() - 1
	if (lista[0] as Vector2).x <= cuando:
		while hi - lo > 1:
			var m := (lo + hi) >> 1
			if (lista[m] as Vector2).x <= cuando:
				lo = m
			else:
				hi = m
		var a: Vector2 = lista[lo]
		var b: Vector2 = lista[hi]
		antes = lerpf(a.y, b.y, clampf((cuando - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0))
	return antes - ahora


## Modchart y cascada: mueve las flechas segun la cancion y, cada dos pulsos, un brillo carmesi las recorre.
func _mover_notas(q: Cuadro, t: float) -> void:
	var pulso := conductor.beat if t >= 0.0 else 0.0
	var par := 1.0 if int(floorf(pulso)) % 2 == 0 else -1.0
	var barrido := fmod(pulso, 2.0)
	for lado: int in filas.size():
		var fila := filas[lado]
		var cara := 1.0 if lado == 1 else -1.0
		# Las notas se desvanecen rapido; cada flecha entra o sale por su cuenta, una tras otra.
		fila.modulate.a = clampf(ver_notas * 2.0, 0.0, 1.0)
		var lugar := base_filas[lado]
		var a_la_espalda := lado == 0 and is_instance_valid(opponent) and fila.get_parent() == stage
		if a_la_espalda:
			# Sus flechas flotan sobre su cabeza y la siguen; las notas suben por detras de ella.
			var dibujo := opponent.sprite as AnimatedSprite2D
			var destino: Vector2 = stage.to_local(dibujo.to_global(cabeza_rival)) + Vector2(0.0, -78.0)
			# Si su cabeza queda muy arriba (Neu vuela), las flechas bajan lo justo para no salirse de la pantalla;
			# entonces pasan por delante de ella para que no las tape.
			var camara := get_viewport().get_canvas_transform()
			var visto: Vector2 = camara * stage.to_global(destino)
			var dentro: Vector2 = Vector2(clampf(visto.x, 170.0, 1110.0), clampf(visto.y, 100.0, 520.0))
			fila.z_index = opponent.z_index + (1 if dentro.y - visto.y > 30.0 else -3)
			destino = stage.to_local(camara.affine_inverse() * dentro)
			lugar_rival = destino if lugar_rival.x < 0.0 else lugar_rival.lerp(destino, 1.0 - exp(-paso * 6.0))
			lugar = lugar_rival
			if fila.downscroll:
				fila.downscroll = false
		# La ola avanza a la mitad de la velocidad de las notas, en su mismo sentido, como en Silver.
		var serpiente := q.ola * 3.0 if t >= 0.0 else 0.0
		var ondula := serpiente > 1.0 and not a_la_espalda
		var se_mueve := false
		var cae := -fila.get_scroll_speed() * Strumline2D.FNF_SCROLL_DISTANCE_MULT * (-1.0 if fila.downscroll else 1.0) * fila.global_scale.y
		fase_ola[lado] = fmod(fase_ola[lado] + OLA_K * cae * OLA_ACOMPANA * paso, TAU * 1000.0)
		fila.position = lugar + Vector2(q.vaiven * sin(reloj * 1.3 + lado * PI), 0.0)
		fila.rotation = 0.035 * q.mecer * sin(reloj * 2.1 + lado * 1.7) + deg_to_rad(q.giro) * par * cara * golpe
		fila.skew = 0.05 * q.mecer * sin(reloj * 1.6 + lado * 3.4)
		for c: int in fila.receptors.size():
			var flecha := fila.receptors[c]
			var brinco := q.salto * golpe * (1.0 if (c + int(floorf(pulso))) % 2 == 0 else 0.35)
			flecha.position = (base_flechas[lado][c] as Vector2) + Vector2(0.0, q.ola * sin(reloj * 2.6 + c * 0.9 + lado * 2.0) - brinco)
			if a_la_espalda:
				# Vivas: en abanico, cada una flota por su cuenta y el abanico se abre y se cierra cada cuatro pulsos.
				var orilla := c - 1.5
				flecha.position += Vector2(orilla * (8.0 + 9.0 * sin(pulso * PI / 4.0)) + 5.0 * sin(reloj * 1.9 + c * 1.7),
						orilla * orilla * 13.0 - 15.0 + 11.0 * sin(reloj * 2.7 + c * 1.1))
				flecha.rotation_degrees = orilla * 7.0 + 6.0 * sin(reloj * 2.3 + c * 1.3)
				# Sus notas no se ven: solo sus flechas, que se encienden y sueltan sus rombos al cantar.
				for nota: Note2D in flecha.notes:
					if is_instance_valid(nota):
						nota.modulate.a = 0.0
			var brillo := clampf(1.0 - absf(barrido - 0.12 - c * 0.14) / 0.2, 0.0, 1.0) if t >= 0.0 else 0.0
			if flecha.sprite:
				flecha.sprite.self_modulate = Color.WHITE.lerp(Color(1.0, 0.55, 0.62), brillo * 0.85)
				flecha.sprite.scale = (medida_flechas[lado][c] as Vector2) * (1.0 + 0.10 * brillo)
			var chorro: CPUParticles2D = chorros_nota[lado][c]
			chorro.emitting = float(colas.get("%d:%d" % [lado, c], -1.0)) > t
			# Brinco: las notas que vienen saltan con el pulso por su cuenta, mas mientras mas lejos estan.
			if q.brinco > 0.5 and not a_la_espalda:
				var alto_brinco := q.brinco * (1.0 if (c + int(floorf(pulso))) % 2 == 0 else 0.35) * sin(PI * (pulso - floorf(pulso))) * (1.0 if fila.downscroll else -1.0)
				for nota: Note2D in flecha.notes:
					if is_instance_valid(nota):
						nota.position.y += alto_brinco * smoothstep(90.0, 260.0, absf(nota.position.y - flecha.position.y))
			# Entrada y salida: cada flecha cae a su lugar girando, una tras otra, con un rebote al final.
			var llega := _rebote(clampf(ver_notas * 1.7 - c * 0.23, 0.0, 1.0))
			var desde := 80.0 if a_la_espalda else (120.0 if fila.downscroll else -120.0)
			flecha.position.y += (1.0 - llega) * desde
			flecha.modulate.a = clampf(ver_notas * 1.7 - c * 0.23, 0.0, 1.0)
			# Reentrada en los golpes epicos: saltan grandes y giran hasta asentarse.
			var asienta := clampf(q.reentra * 1.6 - c * 0.2, 0.0, 1.0)
			var falta := (1.0 - asienta) * (1.0 - asienta)
			flecha.scale = Vector2.ONE * lerpf(0.3, 1.0, llega) * (1.0 + 0.55 * falta)
			var vuelta := (1.0 - llega) * 90.0 + falta * 360.0
			if a_la_espalda:
				flecha.rotation_degrees += vuelta * (1.0 if c % 2 == 0 else -1.0)
			else:
				flecha.rotation_degrees = vuelta * (1.0 if c % 2 == 0 else -1.0)
			# Serpiente de Silver: la flecha se mece con la ola, cada nota se corre segun su altura (medido desde
			# su flecha, donde no se mueve) y la cola de las notas largas se curva siguiendo la misma ola.
			# Cuerda: ademas, las notas repiten con retraso lo que hizo su flecha, y cada una se ladea con la curva.
			var base := sin(flecha.global_position.y * OLA_K - fase_ola[lado] + c * 0.6)
			if ondula:
				flecha.position.x += serpiente * base
			if lado == 1:
				var lista: Array = historia[c]
				var corrido: float = fila.position.x - base_filas[lado].x + flecha.position.x - (base_flechas[lado][c] as Vector2).x
				if not lista.is_empty() and t < (lista[lista.size() - 1] as Vector2).x:
					lista.clear()
				lista.push_back(Vector2(t, corrido))
				while lista.size() > 2 and t - (lista[0] as Vector2).x > 1.4:
					lista.pop_front()
				if absf((lista[0] as Vector2).y - corrido) > 0.5:
					se_mueve = true
				var activa := ondula or cuerda_activa
				if activa or colas_onduladas:
					for nota: Note2D in flecha.notes:
						if not is_instance_valid(nota):
							continue
						var lejos := nota.global_position.y - flecha.global_position.y
						if activa:
							var ola_nota := sin(nota.global_position.y * OLA_K - fase_ola[lado] + c * 0.6)
							nota.position.x += (serpiente * (ola_nota - base) if ondula else 0.0) + _cuerda(c, t, absf(lejos))
						if nota.animated_node is Node2D:
							var pendiente := serpiente * OLA_K * cos(nota.global_position.y * OLA_K - fase_ola[lado] + c * 0.6) if ondula else 0.0
							(nota.animated_node as Node2D).rotation = -atan(pendiente) * smoothstep(0.0, 120.0, absf(lejos)) if activa else 0.0
						_ondular_cola(nota, serpiente if ondula else 0.0, c, fase_ola[lado], base, activa, t, lejos)
		if lado == 1:
			colas_onduladas = ondula or cuerda_activa
			cuerda_activa = se_mueve


## Curva que se pasa un poco y regresa (0 a 1), para entradas con rebote.
static func _rebote(x: float) -> float:
	return 1.0 + 2.70158 * pow(x - 1.0, 3.0) + 1.70158 * pow(x - 1.0, 2.0)


## Textura de la cola de una nota, acostada, para poder dibujarla como linea.
func _hoja_cola(nota: Note2D) -> Texture2D:
	var clave := String(nota.direction)
	if hojas_cola.has(clave):
		return hojas_cola[clave]
	var hoja: Texture2D = nota.hold_rect.texture
	var resultado: Texture2D = null
	if hoja:
		var imagen := hoja.get_image()
		if imagen:
			if imagen.is_compressed():
				imagen.decompress()
			imagen.rotate_90(CLOCKWISE)
			resultado = ImageTexture.create_from_image(imagen)
	hojas_cola[clave] = resultado
	return resultado


## Dibuja la cola de una nota larga como una linea que sigue la ola de su carril (igual que en las canciones de
## Silver); al terminar la serpiente vuelve la cola normal.
func _ondular_cola(nota: Note2D, serpiente: float, carril: int, fase: float, base: float, activa: bool, t: float = 0.0, distancia: float = 0.0) -> void:
	var linea: Line2D = nota.get_node_or_null(^"ColaOndulada")
	if not activa or not is_instance_valid(nota.data) or nota.data.length <= 0.0:
		if linea:
			linea.queue_free()
			nota.hold_clip.visible = true
		return
	var hoja := _hoja_cola(nota)
	if hoja == null:
		return
	if linea == null:
		linea = Line2D.new()
		linea.name = "ColaOndulada"
		linea.texture = hoja
		linea.texture_mode = Line2D.LINE_TEXTURE_TILE
		linea.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		linea.width = nota.hold_clip.size.x
		linea.joint_mode = Line2D.LINE_JOINT_ROUND
		linea.show_behind_parent = true
		nota.add_child(linea)
		nota.move_child(linea, 0)
		# La punta de la cola, la misma pieza que usa la cola normal, va al final de la linea.
		var punta := Sprite2D.new()
		punta.name = "Punta"
		punta.texture = nota.hold_tail.texture
		punta.centered = false
		linea.add_child(punta)
	nota.hold_clip.visible = false
	# Lo que queda de cola: entera mientras viene; mientras se sostiene, lo que aun no pasa por la flecha.
	var largo: float = nota.hold_clip.size.y + minf(0.0, nota.hold_rect.position.y)
	var sentido: float = nota.hold_clip.scale.y
	var propio := sin(nota.global_position.y * OLA_K - fase + carril * 0.6)
	# Mientras se sostiene, la nota esta clavada en la flecha: la curva se mide desde ella.
	var origen := base if nota.data.state == NoteData.NoteState.HELD else propio
	var puntos := PackedVector2Array()
	var tramo_cola := 14.0
	var n := maxi(1, int(ceil(maxf(0.0, largo) / tramo_cola)))
	# La cola tambien sigue a la flecha como cuerda: lo de la nota ya se aplico, aqui solo lo que falta por punto.
	var de_nota := 0.0 if nota.data.state == NoteData.NoteState.HELD else _cuerda(carril, t, absf(distancia))
	for k: int in n + 1:
		var y := minf(largo, k * tramo_cola) * sentido
		var cuerda := _cuerda(carril, t, absf(distancia + y)) - de_nota
		puntos.push_back(Vector2(serpiente * (sin((nota.global_position.y + y) * OLA_K - fase + carril * 0.6) - origen) + cuerda, y))
	linea.points = puntos
	var punta: Sprite2D = linea.get_node_or_null(^"Punta")
	if punta and punta.texture and puntos.size() >= 2:
		var fin := puntos[puntos.size() - 1]
		var rumbo := (fin - puntos[puntos.size() - 2]).normalized()
		var medida := punta.texture.get_size()
		punta.scale = Vector2(linea.width / medida.x, nota.hold_tail.size.y / medida.y)
		# La pieza apunta hacia abajo en su dibujo: se gira para seguir el rumbo del final de la cola.
		punta.rotation = rumbo.angle() - PI / 2.0
		punta.position = fin - rumbo * 3.0 - Vector2(linea.width / 2.0, 0.0).rotated(punta.rotation)
	linea.visible = largo > 1.0
	linea.modulate.a = nota.hold_clip.modulate.a


## El «liquido» de Silver, con su mismo sombreador y su mismo ruido (_armar_liquido en silver.gd). Va encima de
## todo, asi que tambien mece las notas, las flechas, las colas, las particulas y las barras de vida y de tiempo.
func _armar_liquido() -> void:
	var olas := FastNoiseLite.new()
	olas.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	olas.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	olas.fractal_octaves = 3
	olas.frequency = 0.012
	var hoja := NoiseTexture2D.new()
	hoja.width = 512
	hoja.height = 512
	hoja.seamless = true
	hoja.noise = olas
	var m := ShaderMaterial.new()
	m.shader = load("res://mods/vs_silver/shaders/liquido.gdshader")
	m.set_shader_parameter(&"ruido", hoja)
	m.set_shader_parameter(&"u_ligero", 1.0 if Global.is_mobile else 0.0)
	m.set_shader_parameter(&"u_fijo", 0.0)
	pieza_liquido = ColorRect.new()
	pieza_liquido.set_anchors_preset(Control.PRESET_FULL_RECT)
	pieza_liquido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pieza_liquido.material = m
	pieza_liquido.visible = false
	var capa := CanvasLayer.new()
	capa.layer = game.hud_layer.layer + 1
	add_child(capa)
	capa.add_child(pieza_liquido)


func _armar_post() -> void:
	_armar_liquido()
	var capa := CanvasLayer.new()
	capa.layer = game.hud_layer.layer - 1
	add_child(capa)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	material_post = _sombreado("post")
	r.material = material_post
	capa.add_child(r)
	# Otra capa por encima de las notas: la distorsion alrededor de la rival y el blanco y negro de todo.
	var capa_gris := CanvasLayer.new()
	capa_gris.layer = game.hud_layer.layer + 1
	add_child(capa_gris)
	var g := ColorRect.new()
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	material_gris = _sombreado("gris")
	g.material = material_gris
	g.visible = false
	rect_gris = g
	capa_gris.add_child(g)


func _on_event_hit(event: EventData) -> void:
	if event.name == &"Camera Pan":
		lado = event.data.get(&"side", lado)


func _on_note_missed(note: NoteData, strumline_key: StringName) -> void:
	if strumline_key == &"player":
		tinte_fallo = 1.0
		if sonido_fallo == null:
			sonido_fallo = AudioStreamPlayer.new()
			add_child(sonido_fallo)
		sonido_fallo.stream = load("res://mods/vs_silver/sonidos/missnote%d.ogg" % randi_range(1, 3))
		sonido_fallo.volume_db = linear_to_db(0.55)
		sonido_fallo.play()
		SilverMenus.ultimo_fallo = StringName("sing_%s_miss" % ["left", "down", "up", "right"][note.direction % 4])


func _on_beat_hit(beat: int) -> void:
	if beat < 0 or ultimo == null:
		return
	golpe = 1.0
	if ultimo.late > 0 and beat % ultimo.late == 0:
		if camera:
			camera.zoom += Vector2.ONE * ultimo.fuerza_late * zoom_base
		if hud is Control:
			hud.scale += Vector2.ONE * ultimo.fuerza_late * 0.8


# --- Ayudas para escribir las canciones ---

## De 0 a 1 entre dos segundos, suave.
static func sube(t: float, a: float, b: float) -> float:
	return smoothstep(a, b, t)


## 1 dentro de un tramo, con entrada y salida suaves.
static func tramo(t: float, a: float, b: float, entra: float = 0.3, sale: float = 0.3) -> float:
	return smoothstep(a, a + entra, t) * (1.0 - smoothstep(b - sale, b, t))


## Golpe que arranca en un segundo y se apaga.
static func golpea(t: float, cuando: float, dura: float) -> float:
	return 0.0 if t < cuando else pow(maxf(0.0, 1.0 - (t - cuando) / dura), 2.0)


## Lampara que tartamudea al prender y luego se queda encendida.
static func parpadea(t: float, cuando: float, dura: float) -> float:
	if t < cuando:
		return 0.0
	if t > cuando + dura:
		return 1.0
	return 1.0 if fposmod(sin(floorf((t - cuando) * 19.0) * 91.7) * 43758.5, 1.0) > 0.42 else 0.12


func _sonar(clave: String, t: float, cuando: float, archivo: String, volumen: float = 0.0) -> void:
	if t >= cuando and t < cuando + 0.6 and not hechos.has(clave):
		hechos[clave] = true
		bocina.stream = load("%s/sonidos/%s.ogg" % [C, archivo])
		bocina.volume_db = volumen
		bocina.play()
	elif t < cuando - 0.5:
		hechos.erase(clave)


# --- Greetings: Var. Sombras con reflector, vitrales en la oscuridad y el castillo que se revela con un trueno. ---
func _greetings(t: float, q: Cuadro) -> void:
	var fin := sube(t, 180.8, 181.6)
	var sombras := maxf(1.0 - sube(t, 52.8, 52.86), fin)
	var luz := sube(t, 2.4, 2.9) * (0.8 + 0.2 * parpadea(t, 2.4, 1.3)) * (1.0 - sube(t, 48.0, 48.5))
	if t >= 52.8:
		luz = 1.0 - sube(t, 182.4, 184.6)
	q.negro = maxf(1.0 - sube(t, -0.6, 1.2), sube(t, 184.4, 187.5))
	q.sombra = sombras
	q.niebla = maxf(maxf(0.6 * (1.0 - sube(t, 52.8, 56.0)), 0.6 * tramo(t, 98.4, 101.2, 0.4, 0.4)), maxf(0.6 * tramo(t, 162.4, 165.2, 0.4, 0.4), 0.7 * fin))
	# En el apagon de antes del trueno la niebla casi no se ve: no hay luz que la alumbre.
	q.niebla *= 1.0 - 0.85 * tramo(t, 48.0, 52.8, 0.5, 0.05)
	# Como pelicula: barras de cine mientras estan a oscuras, que se abren de golpe con el trueno.
	q.barras = maxf(0.105 * (1.0 - sube(t, 52.8, 53.3)), 0.105 * fin)
	# Var: elegante. Desde la caida deja estelas color lavanda al cantar.
	q.estelas = 0.4 * sube(t, 68.8, 69.2) * (1.0 - fin)
	q.color_estela = Color(0.78, 0.66, 1.0)
	# De tus comentarios de niveles anteriores: la imagen se ladea con el pulso desde la caida, y en el tramo final
	# las notas brincan y Boyfriend tambien deja estelas.
	q.inclina = 1.5 * sube(t, 68.8, 69.4) * (1.0 - fin)
	var remate := sube(t, 164.8, 165.2) * (1.0 - fin)
	q.brinco = 26.0 * remate
	q.estelas_jugador = 0.6 * remate
	q.deforma = 0.6 * sube(t, 68.8, 70.0) * (1.0 - fin)
	q.sil_rival = sombras
	q.sil_jugador = sombras
	q.sil_amiga = sombras
	q.alfa_rival = lerpf(1.0, luz, sombras)
	q.alfa_jugador = q.alfa_rival
	q.alfa_amiga = q.alfa_rival
	q.foco = sombras * luz * (0.82 + 0.18 * golpe)
	q.color_foco = TIBIO.lerp(Color(1.0, 0.78, 0.86), sube(t, 28.8, 30.0))
	# En las siluetas no hay haces de colores ni se ven los ventanales: solo el reflector sobre ellos.
	q.interfaz = sube(t, 52.8, 53.7) * (1.0 - fin)
	q.notas = sube(t, 7.2, 9.2)
	q.ola = 5.0 * sombras + 8.0 * tramo(t, 28.8, 48.0, 1.0, 0.5)
	q.vaiven = 10.0 * tramo(t, 28.8, 48.0, 1.0, 0.5)
	q.brasas = 0.25 * (1.0 - sombras)
	q.destellar(golpea(t, 28.8, 0.6) * 0.22, Color(1.0, 0.8, 0.9))
	if t >= 52.8 and fin < 1.0:
		var caida := sube(t, 68.8, 68.86)
		q.destellar(golpea(t, 52.8, 1.2), Color.WHITE)
		q.rayos = 0.24 + 0.2 * caida + 0.16 * golpe * caida
		q.zoom = 1.0 + 0.1 * clampf((t - 60.8) / 8.0, 0.0, 1.0) * (1.0 - caida)
		q.vineta = 0.28 * clampf((t - 60.8) / 8.0, 0.0, 1.0) * (1.0 - caida) + 0.16 * caida
		q.saturacion = 1.0 + 0.12 * caida
		q.brasas = 0.3 + 0.5 * caida
		if caida > 0.0:
			q.destellar(golpea(t, 68.8, 0.9) * 0.75, Color(1.0, 0.95, 0.9))
			q.late = 1
			q.fuerza_late = 0.024
			q.aberra_late = 0.0032
			q.salto = 14.0
			q.ola = 4.0
		# Respiro de un compas antes de volver a caer.
		var respiro := tramo(t, 98.8, 100.8, 0.25, 0.05)
		q.saturacion = lerpf(q.saturacion, 0.15, respiro)
		q.zoom += 0.14 * respiro
		q.vineta = maxf(q.vineta, 0.55 * respiro)
		q.destellar(golpea(t, 100.8, 0.7) * 0.55, Color.WHITE)
		# Solos: la camara se acerca a quien canta.
		q.zoom += 0.11 * tramo(t, 140.8, 148.8, 0.6, 0.4) + 0.08 * tramo(t, 148.8, 153.0, 0.5, 0.5)
		# Ultimo respiro y cierre con todo.
		var ultimo_respiro := tramo(t, 162.8, 164.8, 0.2, 0.05)
		q.sombra = maxf(q.sombra, 0.78 * ultimo_respiro)
		q.foco = maxf(q.foco, 0.9 * ultimo_respiro)
		q.foco_x = 1.0 if lado == &"player" else 0.0
		q.foco_ancho = lerpf(1700.0, 640.0, ultimo_respiro)
		if t >= 164.8:
			q.destellar(golpea(t, 164.8, 1.0) * 0.85, Color.WHITE)
			q.fuerza_late = 0.032
			q.aberra_late = 0.005
			q.rayos = 0.5 + 0.2 * golpe
			q.salto = 18.0
			q.giro = 3.0
		if respiro > 0.5 or ultimo_respiro > 0.5:
			q.late = 0
			q.salto = 0.0
			q.ola = 10.0
	if fin > 0.0:
		q.rayos = 0.0
		q.foco = (1.0 - fin * 0.2) * luz
	_sonar("trueno", t, 52.8, "thunder_1", -2.0)
	_sonar("trueno2", t, 164.8, "thunder_2", -4.0)
	# El chart acelera las notas justo antes del trueno.
	game.scroll_speed = velocidad_base * (1.0 + 0.4 * sube(t, 51.9, 52.9))


# --- Karmic: Neu. Boyfriend solo bajo un reflector, Neu llega como sombra roja, el castillo se tine de rosa
# y a media cancion todo se vuelve pesadilla. ---
func _karmic(t: float, q: Cuadro) -> void:
	var revelado := sube(t, 58.84, 58.9)
	var final := sube(t, 210.58, 213.2)
	var pesadilla := tramo(t, 108.39, 145.55, 0.7, 0.06)
	var furia := tramo(t, 133.16, 145.55, 0.1, 0.06)
	var luz_bf := sube(t, 3.1, 3.5) * (0.8 + 0.2 * parpadea(t, 3.1, 1.2))
	var llega := sube(t, 30.97, 31.25)
	q.negro = maxf(1.0 - sube(t, -0.6, 1.6), sube(t, 235.35, 240.5))
	q.sombra = maxf(maxf(0.95 * (1.0 - revelado), 0.72 * pesadilla), 0.93 * final)
	q.niebla = maxf(maxf(0.65 * (1.0 - sube(t, 58.84, 62.0)), 0.8 * pesadilla), 0.7 * final)
	# Como pelicula: barras de cine en la llegada de Neu, en la pesadilla y en el cierre.
	q.barras = maxf(maxf(0.105 * (1.0 - sube(t, 58.84, 59.3)), 0.075 * pesadilla), 0.105 * final)
	q.pelicula = 0.45 * pesadilla
	# Neu: en la pesadilla deja estelas carmesi.
	q.estelas = maxf(0.9 * pesadilla, 0.6 * sube(t, 145.55, 146.0) * (1.0 - final))
	q.color_estela = Color(1.0, 0.22, 0.34)
	# De tus comentarios: en la pesadilla la imagen se ladea, las notas brincan en la furia y Boyfriend responde
	# con sus estelas.
	q.inclina = maxf(2.0 * pesadilla, 1.3 * sube(t, 145.55, 146.2) * (1.0 - final))
	q.brinco = 30.0 * furia
	q.estelas_jugador = 0.7 * pesadilla
	# Neu: llega volando. Se prende la luz roja y ella baja planeando desde arriba, frenando suave hasta su lugar,
	# con un vaiven que se apaga. Al final se deshace en rombos. En la pesadilla lo rojo de sus alas late.
	var baja := clampf((t - 30.97) / 2.2, 0.0, 1.0)
	q.vuelo = 760.0 * pow(1.0 - baja, 3.0) + 26.0 * sin((t - 30.97) * 3.4) * (1.0 - baja)
	q.rombos_rival = sube(t, 212.0, 216.6)
	q.venas = 0.7 * pesadilla
	q.deforma = maxf(pesadilla, 0.5 * sube(t, 145.55, 146.5) * (1.0 - final))
	q.liquido = pesadilla
	q.tinte = Color.WHITE.lerp(Color(1.0, 0.86, 0.9), revelado * (1.0 - final))
	q.alfa_jugador = lerpf(luz_bf, 1.0, revelado)
	q.alfa_rival = lerpf(llega, 1.0, revelado) * (1.0 - sube(t, 212.0, 216.6))
	q.alfa_amiga = revelado * (1.0 - final)
	q.sil_rival = 1.0 - revelado
	q.color_rival = Color(0.09, 0.0, 0.03)
	q.foco = maxf(luz_bf * (1.0 - revelado) * 0.9, final * 0.85) * (0.86 + 0.14 * golpe)
	q.foco_x = 1.0
	q.foco_ancho = 640.0
	q.foco_rival = llega * (1.0 - revelado) * (0.8 + 0.2 * golpe)
	q.interfaz = revelado * (1.0 - sube(t, 224.0, 227.0))
	q.notas = sube(t, 3.6, 5.6)
	q.ola = 4.0 * (1.0 - revelado)
	q.destellar(maxf(golpea(t, 6.19, 0.5), golpea(t, 18.58, 0.5)) * 0.2, ROJO)
	q.destellar(golpea(t, 30.97, 1.4) * 0.22, ROJO)
	if t < 30.97:
		q.forzar = &"player"
		q.zoom = 1.22
	elif revelado < 1.0:
		q.zoom = 1.07
		q.vineta = 0.3
		q.color_vineta = Color(0.2, 0.0, 0.04)
	else:
		q.destellar(golpea(t, 58.84, 1.1) * 0.9, Color(1.0, 0.88, 0.92))
		q.rayos = 0.26 + 0.14 * golpe
		q.saturacion = 1.08
		q.brasas = 0.4
		q.late = 2 if t < 83.61 else 1
		q.fuerza_late = 0.02
		q.aberra_late = 0.002
		q.salto = 6.0 if t < 83.61 else 10.0
		q.zoom = 1.05 if lado == &"opponent" else 1.0
	if pesadilla > 0.0:
		q.saturacion = lerpf(q.saturacion, 0.38, pesadilla)
		q.tinte = q.tinte.lerp(Color(1.0, 0.74, 0.8), pesadilla)
		q.vineta = (0.6 + 0.14 * golpe) * pesadilla
		q.color_vineta = Color(0.24, 0.0, 0.05)
		q.forzar = &"opponent"
		q.zoom = lerpf(q.zoom, 1.16 + 0.08 * furia, pesadilla)
		q.mecer = pesadilla
		q.ola = 14.0 * pesadilla
		q.salto = 16.0 * furia
		q.giro = 5.0 * furia
		q.rayos *= 1.0 - pesadilla
		q.late = 1 if furia > 0.5 else 0
		q.fuerza_late = 0.03
		q.aberra_late = 0.007 * furia
		q.tiembla = 5.0 * golpe * furia
		q.destellar(golpea(t, 120.77, 0.8) * 0.5, ROJO)
		q.tiembla += 12.0 * golpea(t, 120.77, 0.7)
		q.brasas = 0.9
	if t >= 145.55 and final < 1.0:
		q.destellar(golpea(t, 145.55, 1.0) * 0.85, Color.WHITE)
		if t < 157.94:
			q.forzar = &"player"
			q.zoom = 1.17
			q.fuerza_late = 0.028
			q.aberra_late = 0.004
			q.salto = 16.0
		elif t < 161.03:
			q.late = 0
			q.salto = 0.0
		else:
			q.fuerza_late = 0.024
			q.aberra_late = 0.003
			q.salto = 12.0
			q.ola = 5.0
			q.rayos = 0.36 + 0.16 * golpe
			q.brasas = 0.8
	if final > 0.0:
		q.forzar = &"player"
		q.zoom = lerpf(q.zoom, 1.2, final)
		q.saturacion = lerpf(q.saturacion, 0.55, final)
		q.late = 0
		q.salto = 0.0
		q.ola = 6.0 * final
		q.rayos *= 1.0 - final
		q.brasas *= 1.0 - final
	_sonar("llega", t, 30.97, "thunder_2", -3.0)
	_sonar("trueno", t, 58.84, "thunder_1", -2.0)


# --- Black Humor: Varelt. Entrada de cine bajando desde las lamparas, caida con las lamparas latiendo,
# intermedio bajo la luna en blanco y negro, y la furia cuando la hieren. ---
func _black_humor(t: float, q: Cuadro) -> void:
	var inter := tramo(t, 84.48, 99.84, 0.12, 0.05)
	var caida := tramo(t, 69.12, 84.48, 0.05, 0.05)
	var furia := tramo(t, 145.62, 203.06, 0.3, 2.0)
	var cierre := sube(t, 216.74, 218.4)
	var prendidas := sube(t, 3.84, 4.2) * (0.55 + 0.45 * parpadea(t, 3.84, 1.4)) * (1.0 - cierre)
	q.negro = maxf(1.0 - sube(t, 0.0, 2.6), sube(t, 217.6, 219.7))
	q.barras = maxf(maxf(0.125 * (1.0 - sube(t, 7.2, 8.4)), 0.105 * inter), 0.125 * sube(t, 214.8, 216.7))
	q.sube = 560.0 * (1.0 - smoothstep(1.2, 7.4, t))
	q.zoom = 1.08 - 0.08 * sube(t, 1.2, 7.4)
	q.sombra = maxf(0.55 * (1.0 - sube(t, 3.84, 6.5)), cierre * 0.9)
	q.lamparas = prendidas * (0.22 + 0.5 * golpe * maxf(caida, furia))
	q.resplandor = prendidas * (0.6 + 0.4 * golpe)
	q.rayos = prendidas * (0.20 + 0.16 * golpe * maxf(caida, furia)) * (1.0 - inter)
	q.ventanas = prendidas
	q.interfaz = sube(t, 7.68, 9.2) * (1.0 - cierre)
	q.notas = sube(t, 5.0, 7.0)
	q.brasas = 0.35 * prendidas
	q.destellar(golpea(t, 15.36, 0.6) * 0.38, ROJO)
	if t >= 15.36:
		q.late = 1 if t < 23.04 else 2
		q.fuerza_late = 0.02 if t < 23.04 else 0.014
		q.salto = 8.0
	# Subida antes de la caida.
	var antes := clampf((t - 61.44) / 7.68, 0.0, 1.0) * (1.0 - sube(t, 69.1, 69.14))
	q.zoom += 0.1 * antes
	q.vineta = 0.32 * antes
	if antes > 0.0:
		q.late = 1
	if caida > 0.0:
		q.destellar(golpea(t, 69.12, 0.9) * 0.7, ROJO)
		q.late = 1
		q.fuerza_late = 0.036
		q.aberra_late = 0.006
		q.tiembla = 4.5 * golpe
		q.salto = 18.0
		q.giro = 4.0
		q.tinte = Color(1.06, 0.9, 0.92)
		q.brasas = 1.0
		q.vineta = 0.2
		q.color_vineta = Color(0.25, 0.0, 0.04)
	# Intermedio en blanco y negro: el castillo se queda a oscuras y solo lo alumbra la luna de los ventanales,
	# con sus haces de luz y niebla en el piso. Todo pierde el color, notas incluidas. Entra como la cancion:
	# la camara baja desde la luna hasta ellos, con barras de cine.
	if inter > 0.0:
		var entrada := 1.0 - smoothstep(84.48, 88.2, t)
		q.destellar(golpea(t, 84.48, 0.9) * 0.85, Color.WHITE)
		q.gris_total = inter
		q.saturacion = 1.0 - inter
		q.contraste = 1.0 + 0.12 * inter
		q.pelicula = inter
		q.halo = 0.2 + 0.5 * inter
		# Todo a oscuras: los ventanales y los faroles se apagan y solo una lampara conica cae sobre ellos.
		q.sombra = maxf(q.sombra, 0.9 * inter)
		q.lamparas *= 1.0 - inter
		q.resplandor *= 1.0 - inter
		q.ventanas *= 1.0 - inter
		q.rayos *= 1.0 - inter
		q.foco = maxf(q.foco, (0.9 + 0.1 * golpe) * inter)
		q.foco_x = 0.5
		q.foco_ancho = 1700.0
		q.brillo = lerpf(q.brillo, 1.5, inter)
		q.niebla = maxf(q.niebla, 0.85 * inter)
		q.grano = 0.085 * inter
		q.sube = maxf(q.sube, 330.0 * entrada * inter)
		q.zoom = lerpf(q.zoom, 0.95 - 0.09 * entrada, inter)
		q.vineta = 0.5 * inter
		q.color_vineta = Color.BLACK
		q.late = 0
		q.salto = 0.0
		q.ola = 16.0 * inter
		q.vaiven = 14.0 * inter
		q.brasas = 0.0
	if t >= 99.84 and cierre < 1.0:
		q.destellar(golpea(t, 99.84, 1.0) * 0.9, Color(1.0, 0.9, 0.92))
		if t < 138.24:
			q.late = 1
			q.fuerza_late = 0.022
			q.aberra_late = 0.003
			q.salto = 12.0
			q.brasas = 0.6
	# La hieren: la camara se le pega, golpe carmesi, y vuelve con sangre y mas rapido.
	var acecho := tramo(t, 141.93, 145.62, 1.6, 0.25)
	if acecho > 0.0:
		q.forzar = &"opponent"
		q.zoom = lerpf(q.zoom, 1.3, acecho)
		q.late = 0
		q.salto = 0.0
		q.destellar(golpea(t, 143.78, 1.1) * 0.9, ROJO)
		q.tiembla = 16.0 * golpea(t, 143.78, 1.1)
		q.aberracion = 0.012 * golpea(t, 143.78, 1.4)
		q.saturacion = 1.0 - 0.5 * golpea(t, 143.78, 1.6)
	if furia > 0.0:
		q.destellar(golpea(t, 145.62, 0.7) * 0.45, ROJO)
		q.tinte = Color.WHITE.lerp(Color(1.1, 0.84, 0.86), furia)
		q.vineta = 0.4 * furia
		q.color_vineta = Color(0.3, 0.0, 0.05)
		q.late = 1
		q.fuerza_late = lerpf(0.02, 0.034, sube(t, 145.62, 147.0) * (1.0 - sube(t, 188.29, 190.0)))
		q.aberra_late = 0.005 * furia
		q.salto = 18.0 * furia
		q.giro = 6.0 * furia
		q.vaiven = 8.0 * furia
		q.brasas = 1.4 * furia
	if t >= 203.06:
		var baja := sube(t, 203.06, 216.74)
		q.late = 2
		q.vineta = maxf(q.vineta, 0.5 * baja)
		q.saturacion = lerpf(1.0, 0.55, baja)
	_sonar("luna", t, 84.48, "thunder_2", -6.0)
	_sonar("vuelve", t, 99.84, "thunder_1", -2.0)
	_sonar("herida", t, 143.78, "thunder_2", -2.0)
	q.niebla = maxf(q.niebla, maxf(maxf(0.6 * (1.0 - sube(t, 13.0, 17.0)), 0.5 * antes), maxf(0.9 * acecho, maxf(0.55 * sube(t, 203.06, 210.0), 0.7 * cierre))))
	# Varelt: desde que la hieren deja estelas rojas; tambien en la caida.
	q.estelas = maxf(0.6 * caida, furia) * (1.0 - inter)
	q.color_estela = Color(1.0, 0.12, 0.18)
	# De tus comentarios: la imagen se ladea en la caida y en la furia; en la furia las notas brincan y Boyfriend
	# tambien deja estelas.
	q.inclina = maxf(1.5 * caida, 2.2 * furia) * (1.0 - inter)
	q.brinco = 30.0 * furia
	q.estelas_jugador = 0.8 * furia
	# Varelt: desde que la hieren le sube tinta por el vestido y lo rojo le late como venas.
	q.tinta = maxf(0.5 * acecho, furia * (0.75 + 0.25 * golpe)) * (1.0 - inter)
	q.venas = maxf(0.4 * caida, furia) * (1.0 - inter)
	q.deforma = maxf(0.6 * caida, furia) * (1.0 - inter)
	q.liquido = 0.7 * furia
	if t >= 143.778 and not cambiado:
		_herir(t < 145.5)


## Varelt pasa a su version herida: mismos nodos, otros dibujos y otras animaciones.
func _herir(con_golpe: bool) -> void:
	cambiado = true
	if not (is_instance_valid(sangre) and is_instance_valid(opponent)):
		return
	(opponent.sprite as AnimatedSprite2D).sprite_frames = (sangre.sprite as AnimatedSprite2D).sprite_frames
	var reproductor := opponent.animation_player
	reproductor.stop()
	reproductor.remove_animation_library(&"")
	reproductor.add_animation_library(&"", sangre.animation_player.get_animation_library(&""))
	if con_golpe:
		opponent.play_anim(&"hurt", true, true)
	else:
		opponent.dance(true)
	var vida: Node = hud.get(&"health_bar") if hud else null
	if vida and vida.get(&"opponent_icon") is Sprite2D:
		(vida.get(&"opponent_icon") as Sprite2D).texture = sangre.icon.texture


func _uv(punto: Vector2) -> Vector2:
	return (punto - AREA.position) / AREA.size


func _poner_foco(i: int, x: float, ancho: float, fuerza: float, color: Color) -> void:
	var m := focos[i].material as ShaderMaterial
	focos[i].visible = fuerza > 0.003
	if not focos[i].visible:
		return
	m.set_shader_parameter(&"u_abajo", _uv(Vector2(x, PISO)))
	m.set_shader_parameter(&"u_arriba", _uv(Vector2(x + 90.0, PISO - 1750.0)))
	m.set_shader_parameter(&"u_ancho_abajo", ancho * 0.5 / AREA.size.x)
	m.set_shader_parameter(&"u_ancho_arriba", ancho * 0.07 / AREA.size.x)
	m.set_shader_parameter(&"u_fuerza", fuerza)
	m.set_shader_parameter(&"u_color", Vector3(color.r, color.g, color.b))
	m.set_shader_parameter(&"u_tiempo", reloj)


func _silueta(clave: StringName, cuanto: float, color: Color, alfa: float, brillo: float) -> void:
	var m: ShaderMaterial = siluetas.get(clave)
	if m == null:
		return
	m.set_shader_parameter(&"u_silueta", cuanto)
	m.set_shader_parameter(&"u_color", Vector3(color.r, color.g, color.b))
	m.set_shader_parameter(&"u_alfa", alfa)
	m.set_shader_parameter(&"u_brillo", brillo)


func _process(delta: float) -> void:
	if material_post == null or not is_instance_valid(conductor) or not is_instance_valid(game):
		return
	var t := conductor.time
	reloj += delta
	paso = delta
	golpe = maxf(0.0, golpe - delta / maxf(0.05, conductor.beat_delta))
	tinte_fallo = maxf(0.0, tinte_fallo - delta * 3.0)
	if is_instance_valid(player):
		player.modulate = Color.WHITE.lerp(Color(0.55, 0.45, 0.85), tinte_fallo)
	var q := Cuadro.new()
	match cancion:
		"greetings":
			_greetings(t, q)
		"karmic":
			_karmic(t, q)
		"black_humor":
			_black_humor(t, q)
	for cuando: float in GOLPES.get(cancion, []):
		q.golpe_epico(t, cuando)
	ultimo = q

	if is_instance_valid(opponent):
		if lugar_vuelo == INF:
			lugar_vuelo = opponent.position.y
		opponent.position.y = lugar_vuelo - q.vuelo
	# Camara: va con quien canta (o con quien diga la cancion), se mueve con su pose y tiembla con los golpes.
	var quien := q.forzar if q.forzar != &"" else lado
	var canta: Character = player if quien == &"player" else opponent
	if camera and is_instance_valid(canta):
		camera.bumps = false
		# La camara no sigue el vuelo: la espera en su lugar para verla bajar.
		camera.position_target = canta.get_camera_position() + Vector2(0.0, q.vuelo if canta == opponent else 0.0) + POSES.get(String(canta.animation), Vector2.ZERO) - Vector2(0.0, q.sube)
		camera.zoom_target = Vector2.ONE * zoom_base * q.zoom
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * q.tiembla
	if hud:
		hud.set(&"bumps", false)

	# Escenario: las capas siguen a la camara segun su «scroll» (como en Codename) y se oscurecen juntas.
	var centro: Vector2 = camera.global_position if camera else Vector2(640.0, 360.0)
	var claro := (1.0 - q.sombra) * q.ambiente
	for capa: Sprite2D in capas:
		capa.position = (capa.get_meta(&"base") as Vector2) + (centro - Vector2(640.0, 360.0)) * (1.0 - float(capa.get_meta(&"scroll")))
		match capa.name:
			&"Light":
				capa.modulate = Color(1.0, 1.0, 1.0, q.lamparas)
			&"Light22":
				capa.modulate = Color(1.0, 1.0, 1.0, q.resplandor * (1.0 - q.cielo))
			_:
				capa.modulate = Color(claro, claro, claro, 1.0)
	# Girlfriend sigue a la camara un poquito menos que los demas (scroll 0.95 en el escenario original).
	if is_instance_valid(spectator):
		spectator.position = lugar_amiga + (centro - Vector2(640.0, 360.0)) * 0.05
	if cielo:
		cielo.visible = q.cielo > 0.003
		cielo.position = AREA.position + (centro - Vector2(640.0, 360.0)) * 0.82
		(cielo.material as ShaderMaterial).set_shader_parameter(&"u_ver", q.cielo)
		(cielo.material as ShaderMaterial).set_shader_parameter(&"u_tiempo", reloj)
	for r: ColorRect in rayos:
		r.visible = q.rayos > 0.003
		(r.material as ShaderMaterial).set_shader_parameter(&"u_fuerza", q.rayos)
		(r.material as ShaderMaterial).set_shader_parameter(&"u_tiempo", reloj)

	# Reflectores: uno que va de Var a Boyfriend y otro, rojo, detras del rival.
	var x_rival := (opponent.get_camera_position().x - 150.0) if is_instance_valid(opponent) else 700.0
	var x_jugador := (player.get_camera_position().x + 100.0) if is_instance_valid(player) else 1550.0
	if focos.size() == 2:
		_poner_foco(0, lerpf(x_rival, x_jugador, q.foco_x), q.foco_ancho, q.foco, q.color_foco)
		_poner_foco(1, x_rival, 980.0, q.foco_rival, ROJO)
	var apagado := lerpf(1.0, 0.5, q.sombra) * q.brillo
	# Si se esta deshaciendo en rombos no se desvanece a la vez: la borran los rombos.
	_silueta(&"opponent", q.sil_rival, q.color_rival, 1.0 if q.rombos_rival > 0.0 else q.alfa_rival, apagado)
	_silueta(&"player", q.sil_jugador, q.color_jugador, q.alfa_jugador, apagado)
	_silueta(&"spectator", q.sil_amiga, q.color_jugador, q.alfa_amiga, apagado)

	# Luz realista: reflejo y sombra de cada quien, relieve de luz y la luz de las ventanas en el piso.
	# Tono del ambiente sobre los personajes: asi no brillan mas que el escenario.
	var luz_ambiente := Vector3(0.90, 0.66, 0.70) if rojo else Vector3(0.84, 0.80, 0.88)
	var luz_filo := Vector3(0.86, 0.84, 1.0) if rojo else Vector3(1.0, 0.94, 0.86)
	var tinte_piso := Vector3(1.0, 0.62, 0.66) if rojo else Vector3(0.92, 0.88, 0.90)
	for d: Dictionary in dobles:
		var s: AnimatedSprite2D = d["original"]
		var clave: StringName = d["clave"]
		var sil := q.sil_rival if clave == &"opponent" else (q.sil_jugador if clave == &"player" else q.sil_amiga)
		var alfa := q.alfa_rival if clave == &"opponent" else (q.alfa_jugador if clave == &"player" else q.alfa_amiga)
		var color := q.color_rival if clave == &"opponent" else q.color_jugador
		var m_personaje: ShaderMaterial = siluetas[clave]
		m_personaje.set_shader_parameter(&"u_ambiente", luz_ambiente)
		var entero := (1.0 - sil) * (1.0 - q.cielo)
		m_personaje.set_shader_parameter(&"u_tiempo", reloj)
		m_personaje.set_shader_parameter(&"u_filo", q.filo * entero * lerpf(1.0, 0.45, q.sombra))
		if clave == &"player":
			# Boyfriend: su orilla se vuelve celeste cuando saca su energia.
			m_personaje.set_shader_parameter(&"u_color_filo", luz_filo.lerp(Vector3(0.35, 0.85, 1.0), minf(1.0, q.estelas_jugador * 1.4)))
		else:
			m_personaje.set_shader_parameter(&"u_color_filo", luz_filo)
		if clave == &"opponent":
			m_personaje.set_shader_parameter(&"u_tinta", q.tinta * entero)
			m_personaje.set_shader_parameter(&"u_venas", q.venas * entero)
			m_personaje.set_shader_parameter(&"u_rombos", q.rombos_rival)
		m_personaje.set_shader_parameter(&"u_relieve", q.relieve * (1.0 - sil) * (1.0 - q.cielo) * (1.0 - 0.7 * minf(1.0, q.foco + q.foco_rival)))
		for tipo: String in ["sombra", "reflejo"]:
			var copia: AnimatedSprite2D = d[tipo]
			# Si la rival va volando, el piso le queda mas abajo: ahi se quedan su sombra y su reflejo.
			if clave == &"opponent":
				(d["pivote_" + tipo] as Node2D).position.y = float(d["linea"]) + q.vuelo / opponent.scale.y
			if copia.sprite_frames != s.sprite_frames:
				copia.sprite_frames = s.sprite_frames
			if copia.animation != s.animation:
				copia.animation = s.animation
			copia.frame = s.frame
			copia.offset = s.offset
			var m_copia := copia.material as ShaderMaterial
			if tipo == "sombra":
				m_copia.set_shader_parameter(&"u_fuerza", 0.46 * alfa * (1.0 - q.sombra) * (1.0 - q.cielo) * (1.0 - sil))
			else:
				m_copia.set_shader_parameter(&"u_fuerza", (0.36 if rojo else 0.20) * alfa * (1.0 - q.cielo))
				m_copia.set_shader_parameter(&"u_silueta", sil)
				m_copia.set_shader_parameter(&"u_color", Vector3(color.r, color.g, color.b))
				m_copia.set_shader_parameter(&"u_tinte", tinte_piso.lerp(Vector3.ONE, sil))
				m_copia.set_shader_parameter(&"u_tiempo", reloj)
	# A oscuras los ventanales no brillan: ahi solo alumbra el reflector.
	var entra_luna := (1.0 - q.sombra) * q.ventanas * (1.0 - q.cielo)
	for luna: Sprite2D in lunas:
		(luna.material as ShaderMaterial).set_shader_parameter(&"u_fuerza", entra_luna * (0.9 + 0.1 * golpe))
	# La luna esta lejos: cuando la camara se mueve se queda casi quieta y es la ventana la que pasa frente a ella.
	var medio := Vector2((x_rival + 150.0 + x_jugador - 100.0) * 0.5, centro.y)
	var desliz := Vector2((centro.x - medio.x) * 0.45, 0.0) / zona_luna
	for luna: Sprite2D in lunas:
		(luna.material as ShaderMaterial).set_shader_parameter(&"u_desliz", desliz)
	for i: int in nieblas.size():
		var fuerza_niebla := q.niebla * (1.0 - q.cielo) * (1.0 if i == 0 else 0.7)
		nieblas[i].visible = fuerza_niebla > 0.003
		var m_niebla := nieblas[i].material as ShaderMaterial
		m_niebla.set_shader_parameter(&"u_fuerza", fuerza_niebla)
		m_niebla.set_shader_parameter(&"u_tiempo", reloj)
		m_niebla.set_shader_parameter(&"u_ambiente", lerpf(0.22, 1.0, 1.0 - q.sombra) * q.brillo)
		# A la niebla la alumbra la ventana o, si esta prendido, el reflector que cae sobre ellos.
		var luz_de_ventana := (0.9 * q.ventanas * (1.0 - q.sombra) + 0.4 * minf(1.0, q.rayos * 2.0)) * (0.9 + 0.1 * golpe)
		var con_foco := q.foco * 1.5 > luz_de_ventana
		var x_foco := lerpf(x_rival, x_jugador, q.foco_x)
		m_niebla.set_shader_parameter(&"u_luz", (Vector2(x_foco + 40.0, PISO - 760.0) - zonas_niebla[i].position) / zonas_niebla[i].size if con_foco else m_niebla.get_meta(&"luz_ventana"))
		m_niebla.set_shader_parameter(&"u_brillo_luz", q.foco * 1.5 if con_foco else luz_de_ventana)
	if cielo_ventana:
		(cielo_ventana.material as ShaderMaterial).set_shader_parameter(&"u_desliz", desliz)
		# Los ventanales siguen claros aunque el salon se apague: son lo unico que alumbra en lo oscuro.
		var m_cielo := cielo_ventana.material as ShaderMaterial
		m_cielo.set_shader_parameter(&"u_ver", 1.0 - q.cielo)
		m_cielo.set_shader_parameter(&"u_brillo", lerpf(0.3, 1.0, 1.0 - q.sombra) * q.ventanas * (0.94 + 0.06 * golpe))
		m_cielo.set_shader_parameter(&"u_tiempo", reloj)
	for haz: ColorRect in haces_luna:
		haz.visible = entra_luna > 0.003
		(haz.material as ShaderMaterial).set_shader_parameter(&"u_fuerza", entra_luna * 0.34)
		(haz.material as ShaderMaterial).set_shader_parameter(&"u_tiempo", reloj)
	for v: Sprite2D in ventanas:
		# En lo oscuro solo cae luz de ventana si hay haces entrando.
		var entra := maxf(1.0 - q.sombra, minf(1.0, q.rayos * 2.0))
		(v.material as ShaderMaterial).set_shader_parameter(&"u_fuerza", (0.28 if rojo else 0.30) * q.ventanas * entra * (0.85 + 0.15 * golpe) * (1.0 - q.cielo))
	if brasas:
		# Solo con el escenario iluminado: en lo oscuro el polvo no tiene de donde agarrar luz.
		var polvo := minf(1.0, q.brasas) * (1.0 - q.sombra) * (1.0 - q.cielo)
		brasas.modulate.a = polvo
		brasas.visible = polvo > 0.01

	# Pantalla.
	var m := material_post
	m.set_shader_parameter(&"u_saturacion", q.saturacion)
	m.set_shader_parameter(&"u_contraste", q.contraste * 1.06)
	m.set_shader_parameter(&"u_tinte", Vector3(q.tinte.r, q.tinte.g, q.tinte.b))
	m.set_shader_parameter(&"u_vineta", maxf(q.vineta, 0.2))
	m.set_shader_parameter(&"u_color_vineta", Vector3(q.color_vineta.r, q.color_vineta.g, q.color_vineta.b))
	m.set_shader_parameter(&"u_aberracion", q.aberracion + q.aberra_late * golpe)
	m.set_shader_parameter(&"u_barras", q.barras)
	m.set_shader_parameter(&"u_destello", q.destello)
	m.set_shader_parameter(&"u_color_destello", Vector3(q.color_destello.r, q.color_destello.g, q.color_destello.b))
	m.set_shader_parameter(&"u_grano", maxf(q.grano, 0.022))
	m.set_shader_parameter(&"u_halo", q.halo)
	# La imagen se ladea a un lado y al otro con cada pulso, suave.
	ladeo = lerpf(ladeo, q.inclina * (1.0 if int(floorf(conductor.beat)) % 2 == 0 else -1.0), 1.0 - exp(-paso * 7.0))
	m.set_shader_parameter(&"u_giro", deg_to_rad(ladeo) if absf(ladeo) > 0.01 else 0.0)
	m.set_shader_parameter(&"u_radial", q.radial)
	m.set_shader_parameter(&"u_impacto", q.impacto)
	m.set_shader_parameter(&"u_tajo", q.tajo)
	m.set_shader_parameter(&"u_pelicula", q.pelicula)
	pieza_liquido.visible = q.liquido > 0.003
	if pieza_liquido.visible:
		var ml := pieza_liquido.material as ShaderMaterial
		# 0.85 y el empujon con cada pulso son los de Spatial Power.
		ml.set_shader_parameter(&"u_fuerza", 0.85 * q.liquido * (0.85 + 0.15 * golpe))
		ml.set_shader_parameter(&"u_tiempo", t)
		ml.set_shader_parameter(&"u_ancho", get_viewport().get_visible_rect().size.x)
	m.set_shader_parameter(&"u_anillo", q.anillo)
	m.set_shader_parameter(&"u_centro_anillo", q.centro_anillo)
	if material_gris:
		material_gris.set_shader_parameter(&"u_gris", q.gris_total)
		material_gris.set_shader_parameter(&"u_tiempo", reloj)
		rect_gris.visible = q.gris_total > 0.003 or q.deforma > 0.003
		material_gris.set_shader_parameter(&"u_deforma", q.deforma)
		if q.deforma > 0.0 and is_instance_valid(opponent) and camera:
			var medida := get_viewport().get_visible_rect().size
			var cuerpo := opponent.get_camera_position() + Vector2(-150.0, 100.0)
			material_gris.set_shader_parameter(&"u_hoyo", (medida / 2.0 + (cuerpo - camera.get_screen_center_position()) * camera.zoom) / medida)
			material_gris.set_shader_parameter(&"u_hoyo_ancho", 480.0 * camera.zoom.x / 720.0)
	m.set_shader_parameter(&"u_negro", q.negro)
	m.set_shader_parameter(&"u_tiempo", reloj)

	# Interfaz: la vida y el tiempo se pueden esconder sin esconder las notas; en la pesadilla las notas se mecen.
	if hud:
		# Nada aparece ni desaparece de golpe: las barras entran y salen deslizandose desde su orilla, con rebote,
		# y en los golpes epicos se salen un instante y vuelven.
		ver_interfaz = move_toward(ver_interfaz, q.interfaz * (1.0 - q.fuera), paso * 3.2)
		ver_notas = move_toward(ver_notas, q.notas, paso * 2.4)
		var entra_barra := _rebote(ver_interfaz)
		for parte: StringName in [&"health_bar", &"time_bar"]:
			var nodo: Variant = hud.get(parte)
			if nodo is CanvasItem:
				var barra := nodo as CanvasItem
				if not casa_barras.has(parte):
					casa_barras[parte] = barra.get(&"position")
				var casa: Vector2 = casa_barras[parte]
				var hacia_fuera := 130.0 if casa.y > 360.0 else -90.0
				barra.set(&"position", casa + Vector2(0.0, (1.0 - entra_barra) * hacia_fuera))
				barra.modulate.a = clampf(ver_interfaz * 1.5, 0.0, 1.0)
	_mover_notas(q, t)

# Para Ale: en cada reflector, cada trueno y cada luna de este guion hay un pedacito de lo que siento por ti. Isra.
