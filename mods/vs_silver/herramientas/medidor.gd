extends Node
## Mide cuanto tardan todos los _process del juego en cada cuadro: un nodo corre antes que todos
## (prioridad minima) y otro despues (maxima); la resta es el tiempo de guiones. El monitor lo lee
## para el registro de bajones; con --guiones ademas lo imprime cada 120 cuadros.

static var inicio := 0
static var ultimo_ms := 0.0
static var suma := 0.0
static var peor := 0.0
static var cuadros := 0
var fin := false


func _process(_delta: float) -> void:
	if not fin:
		inicio = Time.get_ticks_usec()
		return
	ultimo_ms = (Time.get_ticks_usec() - inicio) / 1000.0
	suma += ultimo_ms
	peor = maxf(peor, ultimo_ms)
	cuadros += 1
	if cuadros >= 120:
		if SilverMenus.args().has("--guiones"):
			print("GUIONES media=%.2f ms peor=%.2f ms fps=%d" % [suma / cuadros, peor, Engine.get_frames_per_second()])
		suma = 0.0
		peor = 0.0
		cuadros = 0
