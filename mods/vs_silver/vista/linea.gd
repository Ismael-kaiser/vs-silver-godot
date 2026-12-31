@tool
extends Node2D
## Cancion abierta en la linea de tiempo del editor (panel «Compositor», addons/silver_app/linea_panel.gd).
## Guarda los puntos en el nodo «Tiempo» y le da al panel las notas, los turnos y el ritmo del chart. Al jugar esta
## escena corre la cancion de verdad, manejada desde el panel. Cmd+S deja la linea lista para el juego.

@export_group("Camara", "camara_")
## Corre la camara a los lados, en pixeles.
@export_range(-600.0, 600.0, 1.0) var camara_x: float = 0.0
@export_range(-400.0, 400.0, 1.0) var camara_y: float = 0.0
## 1 es normal; 1.5 es bien cerca.
@export_range(1.0, 2.0, 0.01) var camara_acerca: float = 1.0
## En grados.
@export_range(-30.0, 30.0, 0.1) var camara_giro: float = 0.0
@export_group("Flechas", "flechas_")
@export_range(-300.0, 300.0, 1.0) var flechas_x: float = 0.0
@export_range(-200.0, 200.0, 1.0) var flechas_y: float = 0.0
@export_group("Efectos")
@export_range(0.0, 1.0, 0.01) var oscuro: float = 0.0
## Orillas de la pantalla oscuras.
@export_range(0.0, 1.0, 0.01) var orillas: float = 0.0
## Blanco y negro.
@export_range(0.0, 1.0, 0.01) var gris: float = 0.0
@export_range(0.0, 1.5, 0.01) var distorsion: float = 0.0
## Vida, puntos y flechas: 1 se ven, 0 no.
@export_range(0.0, 1.0, 0.01) var interfaz: float = 1.0
@export_group("Volumen", "vol_")
## En decibeles: 0 es como viene.
@export_range(-40.0, 6.0, 0.1) var vol_musica: float = 0.0
@export_range(-40.0, 6.0, 0.1) var vol_silver: float = 0.0
@export_range(-40.0, 6.0, 0.1) var vol_bf: float = 0.0
@export_group("No tocar")
@export var cancion: String = ""
## Lo mueve su propia pista: por donde va la raya.
@export var segundo: float = 0.0

var notas: Array[Array] = [[], []]
## El chart completo: por dificultad, [[milisegundo, carril (0-3 Boyfriend, 4-7 Silver), largo, tipo], ...].
var chart: Dictionary = {}
var velocidades: Dictionary = {}
## Como venia de fabrica, para poder volver.
var original: Dictionary = {}
var velocidades_original: Dictionary = {}
var dificultad: String = "hard"
## Lo que se edito y falta guardar: "eventos", "mezcla", "chart".
var cambiado: Dictionary = {}
var focos: Array[Vector2] = []
var acercamientos: Array[Vector3] = []
## Los efectos y shaders de la cancion: [{"t": milisegundos, "v": {"n": cual, "a": valor, "s": cuanto tarda...}}]
var eventos: Array = []
## Lo del mezclador (scripts/mezcla.gd).
var mezcla: Dictionary = {}
var pulso: float = 0.5
## Cambios de ritmo: [segundo, pulso en segundos, pulsos por compas].
var tempos: Array[Array] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		_leer_chart()
	else:
		_jugar()


## Cmd+R: la cancion de verdad, con el juego automatico, desde donde quedo la raya.
func _jugar() -> void:
	var lista := PackedStringArray(["--cancion=" + cancion, "--bot"])
	if EngineDebugger.is_active():
		lista.push_back("--linea-viva")
	elif segundo >= 1.0:
		lista.push_back("--salta=%d" % int(segundo))
	lista.append_array(OS.get_cmdline_user_args())
	SilverMenus._args = lista
	SilverMenus._args_listos = true
	get_tree().change_scene_to_file.call_deferred("res://mods/vs_silver/module.tscn")


func _leer_chart() -> void:
	var carpeta := "res://mods/vs_silver/songs/%s/charts/" % cancion
	var de_fabrica: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(carpeta + "chart.json"))
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(carpeta + "meta.json"))
	pulso = 60.0 / float(meta["timeChanges"][0]["bpm"])
	for c: Dictionary in meta["timeChanges"]:
		tempos.push_back([float(c["t"]) / 1000.0, 60.0 / float(c["bpm"]), int(c.get("n", 4))])
	_sacar_notas(de_fabrica, original, velocidades_original)
	var suyas: Variant = SilverEstudio.leer(ruta_notas())
	_sacar_notas(suyas if suyas is Dictionary else de_fabrica, chart, velocidades)
	poner_dificultad(dificultad)
	for e: Dictionary in de_fabrica["events"]:
		var v: Variant = e["v"]
		if e["e"] == "FocusCamera":
			focos.push_back(Vector2(float(e["t"]) / 1000.0, float(v["char"]) if v is Dictionary else float(v)))
		elif e["e"] == "Silver":
			eventos.push_back({"t": float(e["t"]), "v": v})
		elif e["e"] == "ZoomCamera":
			acercamientos.push_back(Vector3(float(e["t"]) / 1000.0, float(v["zoom"]), float(v.get("duration", 4.0)) * pulso / 4.0))
	mezcla = SilverMezcla.leer(cancion)
	# Si ya se editaron, valen los guardados (los mismos que usa el juego).
	for ruta: String in [SilverEstudio.ruta_eventos(cancion), ruta_eventos()]:
		var guardados: Variant = SilverEstudio.leer(ruta)
		if guardados is Dictionary and guardados.get("eventos") is Array:
			eventos = guardados["eventos"]
			break


func _sacar_notas(de: Dictionary, en: Dictionary, rapidez: Dictionary) -> void:
	for dif: String in de["notes"]:
		var lista: Array = []
		for n: Dictionary in de["notes"][dif]:
			lista.push_back([float(n["t"]), int(n["d"]), float(n.get("l", 0.0)), String(n.get("k", ""))])
		lista.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1] if is_equal_approx(a[0], b[0]) else a[0] < b[0])
		en[dif] = lista
	rapidez.merge(de["scrollSpeed"], true)


## Las notas que se ven en la linea son las de esta dificultad.
func poner_dificultad(dif: String) -> void:
	dificultad = dif
	notas = [[], []]
	for n: Array in chart[dif]:
		notas[0 if n[1] >= 4 else 1].push_back([n[0] / 1000.0, n[1] % 4, n[2] / 1000.0])


## Las notas editadas van aparte, con el mismo formato del chart (lo lee VSliceChart).
func ruta_notas() -> String:
	return "res://mods/vs_silver/songs/%s/notas.json" % cancion


func escribir_notas() -> void:
	if chart == original and velocidades == velocidades_original:
		if FileAccess.file_exists(ruta_notas()):
			DirAccess.remove_absolute(ruta_notas())
			print("VS Silver: %s vuelve a su chart original" % cancion)
		return
	var todas: Dictionary = {}
	for dif: String in chart:
		todas[dif] = chart[dif].map(func(n: Array) -> Dictionary:
			var r := {"t": n[0], "d": n[1]}
			if n[2] > 0.0:
				r["l"] = n[2]
			if n[3] != "":
				r["k"] = n[3]
			return r)
	var f := FileAccess.open(ruta_notas(), FileAccess.WRITE)
	if f == null:
		push_error("VS Silver: no se pudo guardar " + ruta_notas())
		return
	f.store_string(JSON.stringify({"scrollSpeed": velocidades, "notes": todas}))
	print("VS Silver: chart de %s guardado" % cancion)


func ruta_eventos() -> String:
	return "res://mods/vs_silver/songs/%s/eventos.json" % cancion


func _tempo(s: float) -> Array:
	var r: Array = tempos[0]
	for c: Array in tempos:
		if c[0] <= s + 0.0005:
			r = c
	return r


## El cuarto de pulso mas cercano.
func al_ritmo(s: float) -> float:
	var c := _tempo(s)
	var paso: float = c[1] / 4.0
	return c[0] + roundf((s - c[0]) / paso) * paso


func es_compas(s: float) -> bool:
	var c := _tempo(s)
	return roundi((s - c[0]) / c[1]) % int(c[2]) == 0


## Los pulsos entre dos segundos.
func pulsos(a: float, b: float) -> PackedFloat64Array:
	var r: PackedFloat64Array = []
	for i: int in tempos.size():
		var hasta: float = minf(b, tempos[i + 1][0] - 0.001 if i + 1 < tempos.size() else b)
		var t: float = tempos[i][0] + maxf(0.0, ceilf((a - tempos[i][0]) / tempos[i][1])) * tempos[i][1]
		while t <= hasta:
			r.push_back(t)
			t += tempos[i][1]
	return r


# ---------- Al guardar la escena se escribe lo que usa el juego ----------

func _notification(que: int) -> void:
	if que == NOTIFICATION_EDITOR_PRE_SAVE:
		exportar()


func exportar() -> void:
	var tiempo: AnimationPlayer = get_node_or_null(^"Tiempo")
	if tiempo == null or not tiempo.has_animation(&"cancion"):
		return
	var a: Animation = tiempo.get_animation(&"cancion").duplicate(true)
	var sirven: Array = SilverLinea.leer(a).values()
	for i: int in range(a.get_track_count() - 1, -1, -1):
		if not i in sirven:
			a.remove_track(i)
	for marca: StringName in a.get_marker_names():
		a.remove_marker(marca)
	var ruta := SilverLinea.ruta(cancion)
	if a.get_track_count() == 0 and not FileAccess.file_exists(ruta):
		return
	a.take_over_path(ruta)
	var error := ResourceSaver.save(a, ruta)
	if error == OK:
		print("VS Silver: linea de tiempo de %s guardada (%d pistas con puntos)" % [cancion, a.get_track_count()])
	else:
		push_error("VS Silver: no se pudo guardar %s (error %d)" % [ruta, error])
