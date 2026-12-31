extends Node
## Spatial Power (pedido del usuario): el eco de la voz de Silver en el «Let's go!» (puro audio) y la camara al ritmo de la cancion.
## Los golpes salen del audio (songs/spatial_power/golpes.json), no de una cuenta fija.

const CARPETA := "res://mods/vs_silver/songs/spatial_power/"
## El grito sale en la letra; su eco suena un pulso despues.
const TARDA_ECO := 280.0

## Tramos de la cancion: desde, hasta (ms), empujon de cada golpe, sacudida de los golpes fuertes y que hace la camara.
## «latigo»: se lanza sobre quien empieza a cantar. «aprieta»: se va cerrando. «lados»: salta de uno a otro (los duetos).
const TRAMOS: Array[Array] = [
	[0.0, 24000.0, 0.022, 0.0, ""],
	[25550.0, 49450.0, 0.050, 0.0035, "latigo"],
	[49450.0, 55450.0, 0.030, 0.0, "aprieta"],
	[55500.0, 61450.0, 0.040, 0.0045, "lados"],
	[61450.0, 70500.0, 0.042, 0.0, "latigo"],
	[70500.0, 79450.0, 0.030, 0.0, "zooms"],
	[79500.0, 84600.0, 0.050, 0.0055, "lados"],
	[109500.0, 133450.0, 0.050, 0.0035, "latigo"],
	[134640.0, 172000.0, 0.026, 0.0, ""],
]
## Subidas que tiemblan cada vez mas hasta reventar en el cambio.
const TEMBLORES: Array[Vector2] = [Vector2(53900.0, 55480.0), Vector2(131900.0, 133500.0)]
const LADOS_CERCA := 1.13
## Notas del usuario (23-dic): 1:02 la imagen se inclina de derecha a izquierda; 1:23 saltan las notas y los receptores.
const INCLINA := Vector2(61450.0, 70500.0)
const INCLINA_GRADOS := 5.5
const SALTAN := Vector2(79500.0, 85300.0)

var guion: Node
var golpes: Array = []
var voces: Array[AudioStreamPlayer] = []
var quien_antes: int = -1
var cambio: float = -9999.0


func armar(de: Node) -> void:
	guion = de
	golpes = JSON.parse_string(FileAccess.get_file_as_string(CARPETA + "golpes.json"))
	for i: int in 2:
		var v := AudioStreamPlayer.new()
		v.stream = load(CARPETA + "eco_vamos_%d.mp3" % (i + 1))
		v.bus = guion.game.song_player.bus
		# En la pausa se calla aunque el guion siga vivo.
		v.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(v)
		voces.push_back(v)


## Grados de la inclinacion: primero a la derecha y luego a la izquierda, dos pulsos por lado, con un tiron en cada cambio.
func inclinacion(t: float) -> float:
	if t < INCLINA.x or t > INCLINA.y:
		return 0.0
	var fuerza := smoothstep(INCLINA.x, INCLINA.x + 260.0, t) * (1.0 - smoothstep(INCLINA.y - 500.0, INCLINA.y, t))
	return INCLINA_GRADOS * fuerza * tanh(2.6 * sin((t - INCLINA.x) / 1500.0 * TAU)) / tanh(2.6)


## Cuanto salta (0 a 1) un carril en este instante: dos si y dos no, alternando en cada pulso.
func salto(t: float, b: float, carril: int) -> float:
	if t < SALTAN.x or t > SALTAN.y:
		return 0.0
	var fuerza := smoothstep(SALTAN.x, SALTAN.x + 200.0, t) * (1.0 - smoothstep(SALTAN.y - 450.0, SALTAN.y, t))
	var alto := 1.0 if (int(floor(b)) + carril) % 2 == 0 else 0.35
	return fuerza * alto * sin(PI * (b - floor(b)))


func mover(t: float, delta: float) -> void:
	_eco(t)
	_camara(t, delta)


## El grito se repite una vez por pulso, cada vez mas bajo, mas opaco y mas lejos (eco_vamos_1 y 2.mp3).
func _eco(t: float) -> void:
	var e: Dictionary = guion.ultimo("letra", t)
	if e.is_empty() or t < 0.0 or String(e.get("a", "")).is_empty():
		return
	var pasa: float = t - float(e["t"])
	var cual := 0 if float(e["t"]) < 60000.0 else 1
	if pasa >= TARDA_ECO and pasa < TARDA_ECO + 120.0 and not voces[cual].playing:
		voces[cual].play()


## Fuerza del ultimo golpe del bajo, ya apagandose.
func _golpe(t: float) -> float:
	var i := golpes.bsearch_custom([t, 0.0], func(a: Array, b: Array) -> bool: return a[0] < b[0]) - 1
	var r := 0.0
	for k: int in range(maxi(0, i - 1), i + 1):
		r = maxf(r, float(golpes[k][1]) * exp(-(t - float(golpes[k][0])) / 130.0))
	return r


func _camara(t: float, delta: float) -> void:
	var camara: Camera2D = guion.camera
	if camara == null or t < 0.0:
		return
	var tramo: Array = []
	for x: Array in TRAMOS:
		if t >= x[0] and t < x[1]:
			tramo = x
	if tramo.is_empty():
		quien_antes = -1
		return
	var modo: String = tramo[4]
	var golpe := _golpe(t)
	var cerca: float = float(tramo[2]) * golpe
	var tiembla: float = float(tramo[3]) * smoothstep(0.45, 0.95, golpe)
	match modo:
		"latigo":
			if guion.quien != quien_antes:
				if quien_antes >= 0:
					cambio = t
				quien_antes = guion.quien
			var tras := t - cambio
			if tras >= 0.0 and tras < 1600.0:
				cerca += 0.11 * exp(-tras / 380.0) * smoothstep(0.0, 70.0, tras)
				if tras < 420.0:
					camara.position = camara.position.lerp(camara.get(&"position_target"), minf(1.0, delta * 9.0))
		"zooms":
			# Un acercamiento por pulso, cada vez mas cerca, y en cada compas se suelta de golpe.
			var va := fmod(t - float(tramo[0]), 1500.0) / 375.0
			var escalon := floorf(va) + 1.0 - pow(1.0 - minf(1.0, (va - floorf(va)) * 2.6), 3.0)
			var suelta := 1.0 - smoothstep(-160.0, 0.0, t - float(tramo[1]))
			var sale := 4.0 * pow(1.0 - minf(1.0, va * 1.8), 3.0) if t - float(tramo[0]) > 1500.0 else 0.0
			# Se cierra sobre quien canta, para que no quede fuera de cuadro.
			var foco: Vector2 = guion._punto_de(guion.player if guion.quien == 0 else guion.opponent)
			camara.position = camara.position.lerp(foco, minf(1.0, delta * 7.0) * suelta)
			camara.zoom = camara.get(&"zoom_target") * (1.0 + 0.15 * maxf(escalon, sale) * suelta)
		"aprieta":
			cerca += 0.08 * pow((t - float(tramo[0])) / (float(tramo[1]) - float(tramo[0])), 2.0)
		"lados":
			# Primero cada dos pulsos y la segunda mitad cada pulso.
			var va := t - float(tramo[0])
			var mitad := (float(tramo[1]) - float(tramo[0])) * 0.5
			var paso := 750.0 if va < mitad else 375.0
			var a_bf := int(va / paso) % 2 == 1
			var medio: Vector2 = (guion._punto_de(guion.player) + guion._punto_de(guion.opponent)) / 2.0
			var meta := medio.lerp(guion._punto_de(guion.player if a_bf else guion.opponent), 0.85)
			camara.set(&"position_target", meta)
			camara.position = camara.position.lerp(meta, minf(1.0, delta * 12.0))
			var entra := smoothstep(0.0, 260.0, va) * (1.0 - smoothstep(-220.0, 0.0, t - float(tramo[1])))
			camara.zoom = camara.get(&"zoom_target") * lerpf(1.0, LADOS_CERCA, entra)
			cerca += 0.05 * exp(-fmod(va, paso) / 120.0)
	for s: Vector2 in TEMBLORES:
		if t >= s.x and t < s.y:
			tiembla = maxf(tiembla, 0.0065 * pow((t - s.x) / (s.y - s.x), 1.6))
	if tiembla > 0.0 and guion.gravedad.partida <= 0.0:
		camara.offset += Vector2(sin(t * 0.083), cos(t * 0.101)) * tiembla * 1280.0 / camara.zoom.x
	camara.call(&"force_update_scroll")
	var filtro: ShaderMaterial = guion.material_filtro
	filtro.set_shader_parameter(&"u_acerca", float(filtro.get_shader_parameter(&"u_acerca")) * (1.0 + cerca))


# Para Ale: a donde mire la camara, yo te busco a ti. Isra.
