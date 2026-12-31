class_name SilverMezcla
extends RefCounted
## Mezcla de audio del juego (pedido del usuario): todas las canciones al mismo nivel, musica con mas cuerpo y un tope
## al final para que nada truene. No toca el reloj de la cancion ni las notas (el tope adelanta 2 milesimas, no se nota).
## Para comparar: --sin=mezcla la apaga.

## Decibeles que sube o baja cada cancion para quedar en -11 LUFS con musica y voz juntas (medido con ffmpeg ebur128).
## La relacion entre voz y musica de cada una se queda como la hizo su autor.
const GANANCIA: Dictionary[String, float] = {
	"timeless_duel": -4.1, "absolution": 0.2, "sunset": -2.3, "chaotic_zone": -0.5, "spatial_power": -0.9,
	"endless_encore_remix": 1.6, "greetings": 2.5, "karmic": 0.9, "black_humor": -1.5,
}

## Tono de fabrica del canal de musica: 32, 100, 320, 1k, 3.2k y 10k Hz.
const TONO: Array[float] = [1.0, 2.0, -1.5, 0.0, 1.2, 1.8]
## Mezclador de la linea de tiempo del editor: decibeles que se suman por cancion. Asi no cambia nada.
const NEUTRA := {"musica": 0.0, "silver": 0.0, "bf": 0.0, "general": 0.0, "graves": 0.0, "medios": 0.0, "agudos": 0.0, "mudos": []}

var guion: Node
var datos: Dictionary = NEUTRA
var activa: bool = false
## Cuando canta cada quien: [los de Silver, los de Boyfriend], cada uno [[inicio, fin], ...].
var cantan: Array = [[], []]
var musica_i: int = -1
var voz_i: int = -1
var voz: float = 1.0


static func ruta(cancion: String) -> String:
	return "res://mods/vs_silver/songs/%s/mezcla.json" % cancion


static func leer(cancion: String) -> Dictionary:
	var r: Dictionary = NEUTRA.duplicate(true)
	if FileAccess.file_exists(ruta(cancion)):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta(cancion)))
		if d is Dictionary:
			r.merge(d, true)
	return r


## Junta las notas [[segundo, carril, largo], ...] en turnos de canto. La voz de Silver y la de Boyfriend vienen en
## un mismo archivo: asi se sabe de quien es cada pedazo.
static func turnos(notas: Array) -> Array:
	var r: Array = []
	for n: Array in notas:
		var a: float = n[0] - 0.05
		var b: float = n[0] + maxf(n[2], 0.12) + 0.2
		if not r.is_empty() and a - r[-1][1] < 0.45:
			r[-1][1] = maxf(r[-1][1], b)
		else:
			r.push_back([a, b])
	return r


static func canta(suyos: Array, segundo: float) -> bool:
	for t: Array in suyos:
		if t[0] > segundo:
			return false
		if t[1] >= segundo:
			return true
	return false


## Se arma con cada cancion. Sin mezcla guardada ni volumen animado no toca nada.
func armar(de: Node, cancion: String) -> void:
	guion = de
	var pistas := guion.game.song_player.stream as AudioStreamSynchronized
	if pistas:
		for i: int in pistas.stream_count:
			if pistas.get_sync_stream(i).resource_path.get_file().begins_with("Voices"):
				voz_i = i
			else:
				musica_i = i
	turnar()
	if apagada():
		return
	var suya := leer(cancion)
	if suya != NEUTRA:
		usar(suya)


func turnar() -> void:
	for lado: int in 2:
		var m: StrumlineManager = guion.game.strumlines.get([&"opponent", &"player"][lado])
		if is_instance_valid(m):
			var notas: Array = []
			for n: NoteData in m.notes:
				notas.push_back([n.time, 0, n.length])
			cantan[lado] = turnos(notas)


func usar(nueva: Dictionary) -> void:
	datos = nueva
	activa = true
	guion.game.song_player.volume_db = ganancia(guion.cancion) + float(datos["general"])
	_tono(datos)


func _tono(d: Dictionary) -> void:
	var bus := AudioServer.get_bus_index(&"Music")
	for i: int in AudioServer.get_bus_effect_count(bus):
		var eq := AudioServer.get_bus_effect(bus, i) as AudioEffectEQ6
		if eq:
			for b: int in TONO.size():
				eq.set_band_gain_db(b, TONO[b] + float(d[["graves", "medios", "agudos"][b / 2]]))


## Al salir de la cancion los menus recuperan su tono de siempre.
func soltar() -> void:
	if activa:
		_tono(NEUTRA)


func _fuerza(cual: String, segundo: float) -> float:
	if cual in datos["mudos"]:
		return 0.0
	return db_to_linear(float(datos[cual]) + guion.linea_tiempo.pista("vol_" + cual, segundo))


func mover(segundo: float, delta: float) -> void:
	if not activa and not guion.linea_tiempo.con_volumen():
		return
	var pistas := guion.game.song_player.stream as AudioStreamSynchronized
	if pistas == null:
		return
	if musica_i >= 0:
		pistas.set_sync_stream_volume(musica_i, linear_to_db(maxf(0.0001, _fuerza("musica", segundo))))
	if voz_i >= 0:
		var silver := canta(cantan[0], segundo)
		var bf := canta(cantan[1], segundo)
		var quiere := voz
		if silver and bf:
			quiere = maxf(_fuerza("silver", segundo), _fuerza("bf", segundo))
		elif silver or bf:
			quiere = _fuerza("silver" if silver else "bf", segundo)
		# Un parpadeo para cambiar, asi no truena.
		voz = move_toward(voz, quiere, delta * 16.0)
		pistas.set_sync_stream_volume(voz_i, linear_to_db(maxf(0.0001, voz)))


static func apagada() -> bool:
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--sin=") and "mezcla" in argumento.trim_prefix("--sin=").split(","):
			return true
	return false


static func ganancia(cancion: String) -> float:
	return 0.0 if apagada() else GANANCIA.get(cancion, 0.0)


## Se llama una vez al abrir el juego. El volumen general va despues del tope, asi que sigue funcionando igual.
static func poner() -> void:
	if apagada():
		return
	var musica := AudioServer.get_bus_index(&"Music")
	if musica < 0 or AudioServer.get_bus_effect_count(0) > 0:
		return
	# Bajos con peso, menos «caja» en los medios bajos y voces y platillos mas claros.
	var tono := AudioEffectEQ6.new()
	for i: int in TONO.size():
		tono.set_band_gain_db(i, TONO[i])
	AudioServer.add_bus_effect(musica, tono)
	# Une voz y musica sin quitarles golpe: ataque lento y razon baja.
	var une := AudioEffectCompressor.new()
	une.threshold = -12.0
	une.ratio = 2.0
	une.attack_us = 25000.0
	une.release_ms = 180.0
	une.gain = 1.0
	AudioServer.add_bus_effect(musica, une)
	var ancho := AudioEffectStereoEnhance.new()
	ancho.pan_pullout = 1.15
	AudioServer.add_bus_effect(musica, ancho)
	var tope := AudioEffectHardLimiter.new()
	tope.ceiling_db = -1.0
	tope.release = 0.12
	AudioServer.add_bus_effect(0, tope)
