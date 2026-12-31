@tool
extends Control
## Mezclador de la linea de tiempo (pedido del usuario): una tira por pista de audio con su nivel, silencio y solo, el
## tono de la cancion y el volumen general. Se guarda en songs/<cancion>/mezcla.json (scripts/mezcla.gd lo usa al jugar).

const TIRAS := [["musica", "Música"], ["silver", "Voz Silver"], ["bf", "Voz BF"], ["general", "General"]]
const TONOS := [["graves", "Graves"], ["medios", "Medios"], ["agudos", "Agudos"]]
const MINIMO := -40.0
const MAXIMO := 6.0
const TIRA := 58.0
const ABAJO := 74.0

## La linea de tiempo (linea_panel.gd).
var p: Control
var agarrado: int = -1
var perillas: Dictionary = {}
## Lo que marca cada medidor, de 0 a 1, y su pico que baja despacio.
var niveles: Array[float] = [0.0, 0.0, 0.0, 0.0]
var picos: Array[float] = [0.0, 0.0, 0.0, 0.0]


func _ready() -> void:
	clip_contents = true
	for t: Array in TONOS:
		var k: HSlider = (load("res://addons/silver_app/perilla.gd") as GDScript).new()
		k.e = p.e
		k.min_value = -12.0
		k.max_value = 12.0
		k.step = 0.1
		k.size = Vector2(30.0, 30.0) * p.e
		k.tooltip_text = "%s de la canción, en decibeles. Doble clic: como venía." % t[1]
		k.value_changed.connect(func(v: float) -> void: p.cambiar_mezcla(t[0], v))
		k.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.double_click:
				p.cambiar_mezcla(t[0], 0.0))
		add_child(k)
		perillas[t[0]] = k
	resized.connect(_acomodar)


func _acomodar() -> void:
	for i: int in TONOS.size():
		perillas[TONOS[i][0]].position = Vector2(size.x * (i + 0.5) / 3.0 - 15.0 * p.e, size.y - 58.0 * p.e)


func poner(datos: Dictionary) -> void:
	for clave: String in perillas:
		perillas[clave].set_value_no_signal(float(datos.get(clave, 0.0)))
		perillas[clave].editable = not datos.is_empty()
		perillas[clave].queue_redraw()
	queue_redraw()


func _caja(i: int) -> Rect2:
	return Rect2((4.0 + TIRA * i) * p.e, 22.0 * p.e, (TIRA - 4.0) * p.e, size.y - (22.0 + ABAJO) * p.e)


func _riel(i: int) -> Rect2:
	var c := _caja(i)
	return Rect2(c.position + Vector2(14.0, 28.0) * p.e, Vector2(6.0 * p.e, maxf(20.0, c.size.y - 82.0 * p.e)))


func _boton_ms(i: int, cual: int) -> Rect2:
	var c := _caja(i)
	return Rect2(c.position + Vector2(5.0 + 23.0 * cual, c.size.y / p.e - 22.0) * p.e, Vector2(20.0, 17.0) * p.e)


## Los decibeles no van parejos: cerca del cero hay mas recorrido, como en una consola.
func _a_lo_alto(db: float) -> float:
	return pow(inverse_lerp(MINIMO, MAXIMO, clampf(db, MINIMO, MAXIMO)), 1.7)


func _de_lo_alto(k: float) -> float:
	return lerpf(MINIMO, MAXIMO, pow(clampf(k, 0.0, 1.0), 1.0 / 1.7))


## En pausa no suena nada: los medidores bajan.
func apagar() -> void:
	niveles.fill(0.0)
	picos.fill(0.0)
	queue_redraw()


func marcar(nuevos: Array) -> void:
	for i: int in 4:
		niveles[i] = maxf(nuevos[i], niveles[i] * 0.82)
		picos[i] = maxf(niveles[i], picos[i] - 0.006)
	queue_redraw()


func _draw() -> void:
	var e: float = p.e
	draw_style_box(p._chapa(Color("1b1d20"), Color("131417"), Color("0e0f11"), 5.0), Rect2(Vector2.ZERO, size))
	p._texto(self, 0.0, 11.0 * e, "MEZCLADOR", 12.0, p.ORO, size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if not p._hay():
		return
	for i: int in TIRAS.size():
		var clave: String = TIRAS[i][0]
		var c := _caja(i)
		var db := float(p.mezcla.get(clave, 0.0))
		var callada: bool = p.callada(clave)
		draw_style_box(p._chapa(Color("4b4d51"), Color("26282c"), Color("0e0f11"), 5.0), c)
		draw_rect(Rect2(c.position + Vector2(3.0, 2.0) * e, Vector2(c.size.x - 6.0 * e, 3.0 * e)), p.AUDIO[i][3] if i < 3 else p.ORO)
		p._texto(self, c.position.x, c.position.y + 15.0 * e, TIRAS[i][1], 11.0, p.TENUE if callada else p.TINTA, c.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var r := _riel(i)
		draw_style_box(p._hundida(), r)
		for marca: float in [6.0, 0.0, -6.0, -12.0, -24.0]:
			var y := r.end.y - r.size.y * _a_lo_alto(marca)
			draw_line(Vector2(r.position.x - 6.0 * e, y), Vector2(r.position.x - 2.0 * e, y), p.ORO if marca == 0.0 else p.TENUE, e)
		# Medidor: verde, amarillo y rojo arriba.
		var m := Rect2(r.end.x + 11.0 * e, r.position.y, 9.0 * e, r.size.y)
		draw_rect(m, Color("08090b"))
		var gajos := int(r.size.y / (4.0 * e))
		for g: int in gajos:
			var k := (g + 0.5) / gajos
			if k <= niveles[i]:
				draw_rect(Rect2(m.position.x + e, m.end.y - (g + 1) * m.size.y / gajos + e, m.size.x - 2.0 * e, m.size.y / gajos - e), Color("d8433b") if k > 0.93 else (Color("e0bd4a") if k > 0.75 else Color("58b368")))
		if picos[i] > 0.02:
			draw_rect(Rect2(m.position.x + e, m.end.y - m.size.y * minf(picos[i], 1.0), m.size.x - 2.0 * e, 1.5 * e), p.TINTA)
		# Tapa del nivel.
		var yt := r.end.y - r.size.y * _a_lo_alto(db)
		var tapa := Rect2(r.get_center().x - 11.0 * e, yt - 8.0 * e, 22.0 * e, 16.0 * e)
		draw_style_box(p._chapa(Color("d9dade"), Color("74777f"), p.ORO if agarrado == i else Color("101114"), 3.0), tapa)
		draw_rect(Rect2(tapa.position.x + 3.0 * e, yt - 0.75 * e, tapa.size.x - 6.0 * e, 1.5 * e), Color("2a2204"))
		p._texto(self, c.position.x, c.end.y - 34.0 * e, "silencio" if clave in p.mezcla.get("mudos", []) else ("%+.1f dB" % db if absf(db) > 0.04 else "0 dB"), 11.0, p.ORO, c.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		if i < 3:
			p.boton_ms(self, _boton_ms(i, 0), "M", clave in p.mezcla.get("mudos", []))
			p.boton_ms(self, _boton_ms(i, 1), "S", p.solo == clave)
	for i: int in TONOS.size():
		var x := size.x * i / 3.0
		p._texto(self, x, size.y - 66.0 * e, TONOS[i][1], 11.0, p.TENUE, size.x / 3.0, HORIZONTAL_ALIGNMENT_CENTER)
		p._texto(self, x, size.y - 14.0 * e, "%+.1f" % float(p.mezcla.get(TONOS[i][0], 0.0)), 11.0, p.ORO, size.x / 3.0, HORIZONTAL_ALIGNMENT_CENTER)


func _gui_input(evento: InputEvent) -> void:
	if not p._hay():
		return
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if not evento.pressed:
			agarrado = -1
			queue_redraw()
			return
		for i: int in TIRAS.size():
			var clave: String = TIRAS[i][0]
			if i < 3 and _boton_ms(i, 0).has_point(evento.position):
				p.silenciar(clave)
			elif i < 3 and _boton_ms(i, 1).has_point(evento.position):
				p.poner_solo(clave)
			elif _riel(i).grow_individual(14.0 * p.e, 10.0 * p.e, 24.0 * p.e, 10.0 * p.e).has_point(evento.position):
				if evento.double_click:
					p.cambiar_mezcla(clave, 0.0)
				else:
					agarrado = i
					_mover(evento.position.y)
		accept_event()
	elif evento is InputEventMouseMotion and agarrado >= 0:
		_mover(evento.position.y)
		accept_event()


func _mover(y: float) -> void:
	var r := _riel(agarrado)
	var db := snappedf(_de_lo_alto((r.end.y - y) / r.size.y), 0.1)
	p.cambiar_mezcla(TIRAS[agarrado][0], 0.0 if absf(db) < 0.4 else db)

# Para Ale: si mi vida fuera una cancion, tu voz iria siempre al frente. Isra.
