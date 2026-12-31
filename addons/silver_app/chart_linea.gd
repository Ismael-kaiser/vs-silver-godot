@tool
extends Control
## Editor de chart (pedido del usuario), igual a como se juega: las notas del mod suben hacia sus receptores, Silver a la
## izquierda y Boyfriend a la derecha, con el tamano, la separacion y la velocidad de la cancion. Va en un panel alto a la
## derecha del editor. Lo que se cambia se ve al momento en la cancion del centro, se puede deshacer y se guarda con
## Cmd+S en songs/<cancion>/notas.json; el chart original no se toca.
##
## Una nota es [milisegundo, carril del chart (0-3 Boyfriend, 4-7 Silver), largo en milisegundos, tipo]. Las notas no se
## modifican: cada cambio pone una nueva, asi deshacer solo guarda la lista.

const DIFICULTADES := [["Fácil", "easy"], ["Normal", "normal"], ["Difícil", "hard"]]
## En cuantas partes se divide un compas de cuatro.
const AJUSTES: Array[int] = [4, 8, 12, 16, 20, 24, 32, 48, 64, 96, 192]
const FLECHAS: Array[String] = ["left", "down", "up", "right"]
## Medidas del juego: separacion de carriles, tamano de las hojas, ancho de la cola y pixeles por segundo a velocidad 1.
const SEPARA := 112.0
const ESCALA := 0.7
const COLA := 73.0
const CORRE := 450.0
const NOMBRE := 22.0
const ORILLA := 40.0
const ENTRE := 12.0
const DERECHA := 4.0

## La linea de tiempo (linea_panel.gd).
var p: Control
var abierto: bool = false
## Arriba lo de la cancion, a la izquierda las herramientas y abajo los contadores, como en la linea de tiempo.
var tira: HBoxContainer
var columna: VBoxContainer
var pie: HBoxContainer
var fondo: ColorRect
var hoja: Control
## Un lienzo por carril, porque cada uno lleva los colores de su flecha.
var colas: Array[Control] = []
var receptores: Array[Control] = []
var flechas: Array[Control] = []
var encima: Control
var hoja_notas: SpriteFrames
var hoja_receptores: SpriteFrames
## 1 es como se ve jugando.
var zoom: float = 1.0
## Segundo que esta en los receptores (entre aviso y aviso del juego avanza solo, para que corra parejo).
var aqui: float = 0.0
## Las notas que caben en pantalla, por carril a la vista.
var caben: Array = [[], [], [], [], [], [], [], []]
var cola_larga: float = 0.0
var dificultad: OptionButton
var ajuste: OptionButton
var velocidad: SpinBox
var lapiz: Button
var cuenta: Label
var encimadas_boton: Button
## Botones que piden notas elegidas.
var con_elegidas: Array[Button] = []
var real: Button

var elegidas: Dictionary = {}
var encimadas: Dictionary = {}
var copiadas: Array = []
## Lo que se esta arrastrando: "", "poner", "mover", "largo" o "marco".
var arrastra: String = ""
var de_donde: Vector2
var de_ms: float = 0.0
var hasta_donde: Vector2
var agarrada: Array = []
## La lista como se ve mientras se arrastra; al soltar se guarda.
var previa: Array = []
var raton: Vector2 = Vector2(-1.0, -1.0)
## Teclas 1 a 8 apretadas: [milisegundo en que se puso, instante del reloj].
var apretadas: Dictionary = {}


func _ready() -> void:
	name = "Chart"
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(360.0, 380.0) * p.e
	fondo = ColorRect.new()
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.material = p.fondo.material.duplicate()
	add_child(fondo)
	hoja_notas = load("res://mods/vs_silver/styles/silver/notes.res")
	hoja_receptores = load("res://mods/vs_silver/styles/silver/receptors.res")
	tira = _fila_de(HBoxContainer.new(), 6.0)
	dificultad = _lista("Dificultad que se edita", 84.0)
	for d: Array in DIFICULTADES:
		dificultad.add_item(d[0])
	dificultad.item_selected.connect(func(i: int) -> void: poner_dificultad(DIFICULTADES[i][1]))
	ajuste = _lista("A qué parte del compás se pegan las notas. El imán del Compositor lo apaga.", 66.0)
	for a: int in AJUSTES:
		ajuste.add_item("1/%d" % a)
	ajuste.selected = AJUSTES.find(16)
	ajuste.item_selected.connect(func(_i: int) -> void: ver())
	velocidad = SpinBox.new()
	velocidad.min_value = 0.5
	velocidad.max_value = 10.0
	velocidad.step = 0.01
	velocidad.prefix = "Vel."
	velocidad.custom_minimum_size.x = 96.0 * p.e
	velocidad.tooltip_text = "Velocidad de las flechas en esta dificultad"
	velocidad.value_changed.connect(_cambiar_velocidad)
	# Al dar Enter el teclado vuelve a las notas.
	velocidad.get_line_edit().text_submitted.connect(func(_t: String) -> void: grab_focus.call_deferred())
	tira.add_child(velocidad)
	var hueco := Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tira.add_child(hueco)
	var acciones := Button.new()
	acciones.text = "Acciones"
	acciones.tooltip_text = "Elegir, voltear, pegar al ritmo, quitar colas, traer otra dificultad..."
	acciones.focus_mode = Control.FOCUS_NONE
	acciones.pressed.connect(func() -> void: p.menus.abrir(_acciones(), _en_p(tira.position + acciones.position + Vector2(0.0, acciones.size.y))))
	tira.add_child(acciones)
	columna = _fila_de(VBoxContainer.new(), 4.0)
	lapiz = _herramienta("lapiz", "Lápiz: clic en un lugar vacío pone una nota, y arrastrar la hace larga", true)
	var elige := _herramienta("marco", "Elegir: arrastra en un lugar vacío para agarrar varias notas (con el lápiz, también con Mayúsculas)", true)
	var grupo := ButtonGroup.new()
	lapiz.button_group = grupo
	elige.button_group = grupo
	lapiz.button_pressed = true
	_separa()
	# Solo con notas elegidas: un clic sin querer no debe voltear el chart entero (para eso esta «Acciones»).
	for h: Array in [["espejo", "Espejo: izquierda por derecha, en las notas elegidas", _espejo], ["lados", "Pasa las notas elegidas al otro lado: Silver por BF", _de_lado],
			["duplicar", "Duplica las notas elegidas en el siguiente compás (Cmd+D)", duplicar], ["borrar", "Borra las notas elegidas (Supr)", borrar]]:
		var b := _herramienta(h[0], h[1])
		b.pressed.connect(h[2])
		con_elegidas.push_back(b)
	_separa()
	_herramienta("mas", "Acercar: notas más separadas").pressed.connect(func() -> void: poner_zoom(zoom * 1.25))
	_herramienta("menos", "Alejar: caben más notas").pressed.connect(func() -> void: poner_zoom(zoom / 1.25))
	pie = _fila_de(HBoxContainer.new(), 6.0)
	cuenta = Label.new()
	cuenta.clip_text = true
	cuenta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuenta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cuenta.add_theme_stylebox_override(&"normal", p._hundida())
	cuenta.add_theme_color_override(&"font_color", p.ORO)
	cuenta.add_theme_font_size_override(&"font_size", int(12.0 * p.e))
	pie.add_child(cuenta)
	encimadas_boton = _boton_pie("Notas que caen encima de otra en el mismo carril. Clic: ir a la siguiente")
	encimadas_boton.add_theme_color_override(&"font_color", Color("ff8078"))
	encimadas_boton.pressed.connect(_ir_a_encimada)
	real = _boton_pie("Separación de las notas. Clic: como se ven jugando")
	real.pressed.connect(func() -> void: poner_zoom(1.0))
	hoja = Control.new()
	hoja.clip_contents = true
	hoja.draw.connect(_dibujar_hoja)
	hoja.gui_input.connect(_raton_hoja)
	hoja.mouse_exited.connect(func() -> void:
		raton.x = -1.0
		encima.queue_redraw())
	add_child(hoja)
	for juego: Array in [[colas, _dibujar_cola, 2.0, Vector2(832.0, 87.0)], [receptores, _dibujar_receptor, 1.0, Vector2(2019.0, 810.0)], [flechas, _dibujar_flechas, 0.0, Vector2(311.0, 311.0)]]:
		for col: int in 8:
			var c := _lienzo((juego[1] as Callable).bind(col))
			c.material = _material(col, juego[2], juego[3])
			juego[0].push_back(c)
	encima = _lienzo(_dibujar_encima)
	resized.connect(_acomodar)
	# Si el teclado se va a otro lado con una tecla apretada, esa nota se cierra ahi.
	for quien: Control in [self, p]:
		quien.focus_exited.connect(func() -> void:
			for fila: int in apretadas.keys():
				_soltar_tecla(fila))
	visibility_changed.connect(al_dia)


func _lienzo(dibuja: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.draw.connect(dibuja)
	hoja.add_child(c)
	return c


## El mismo sombreador y los mismos colores con que el juego pinta las notas.
func _material(col: int, modo: float, medida: Vector2) -> ShaderMaterial:
	var de: Dictionary = (load("res://mods/vs_silver/scripts/silver.gd") as GDScript).get_script_constant_map()
	var tonos: Array = de["PALETA_SILVER" if col < 4 else "PALETA_BF"][col % 4]
	var m := ShaderMaterial.new()
	m.shader = load("res://mods/vs_silver/shaders/nota.gdshader")
	for i: int in 3:
		var c := Color(tonos[i])
		m.set_shader_parameter([&"u_arriba", &"u_medio", &"u_abajo"][i], Vector3(c.r, c.g, c.b))
	m.set_shader_parameter(&"u_medida", medida)
	m.set_shader_parameter(&"u_modo", modo)
	return m


func _process(delta: float) -> void:
	if not abierto or not is_visible_in_tree() or not p.tocando:
		return
	aqui += delta
	aqui = p.ahora if absf(aqui - p.ahora) > 0.08 else lerpf(aqui, p.ahora, 0.1)
	ver()


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventKey and p._hay():
		if tecla(evento):
			accept_event()
		elif evento.pressed and evento.keycode in [KEY_SPACE, KEY_HOME, KEY_M] and not evento.is_command_or_control_pressed():
			# Las demas teclas de la linea de tiempo cortarian o borrarian un clip sin querer.
			p._gui_input(evento)
			accept_event()


func _en_p(local: Vector2) -> Vector2:
	return get_screen_position() - p.get_screen_position() + local


func poner_zoom(z: float) -> void:
	zoom = clampf(z, 0.15, 4.0)
	ver()


func _lista(ayuda: String, ancho: float) -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.tooltip_text = ayuda
	o.fit_to_longest_item = false
	o.custom_minimum_size.x = ancho * p.e
	tira.add_child(o)
	return o


func _fila_de(c: BoxContainer, separa: float) -> BoxContainer:
	c.theme = p.barra.theme
	c.add_theme_constant_override(&"separation", int(separa * p.e))
	add_child(c)
	return c


func _herramienta(icono: String, ayuda: String, prende: bool = false) -> Button:
	var b: Button = p._boton_icono(icono, ayuda, prende)
	columna.add_child(b)
	return b


func _separa() -> void:
	var raya := ColorRect.new()
	raya.color = Color("0e0f11")
	raya.custom_minimum_size.y = 2.0 * p.e
	columna.add_child(raya)


func _boton_pie(ayuda: String) -> Button:
	var b := Button.new()
	b.tooltip_text = ayuda
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override(&"font_size", int(12.0 * p.e))
	pie.add_child(b)
	return b


func _acomodar() -> void:
	var m: float = 6.0 * p.e
	fondo.size = size
	(fondo.material as ShaderMaterial).set_shader_parameter(&"u_panel", size)
	tira.position = Vector2(m, m)
	tira.size = Vector2(size.x - 2.0 * m, 32.0 * p.e)
	var techo: float = 44.0 * p.e
	var x: float = p.HERRAMIENTAS * p.e
	pie.size = Vector2(size.x - x - m, 24.0 * p.e)
	pie.position = Vector2(x, size.y - 30.0 * p.e)
	columna.position = Vector2(4.0 * p.e, techo)
	hoja.position = Vector2(x, techo)
	hoja.size = Vector2(maxf(40.0, size.x - x - m), maxf(40.0, pie.position.y - techo - m))
	ver()


# ---------- La lista de notas ----------

func _notas() -> Array:
	return p.raiz.chart[p.raiz.dificultad]


static func _llave(n: Array) -> Vector2i:
	return Vector2i(roundi(n[0] * 10.0), n[1])


static func _orden(a: Array, b: Array) -> bool:
	return a[1] < b[1] if is_equal_approx(a[0], b[0]) else a[0] < b[0]


## Al abrir una cancion, cambiar de dificultad, deshacer o guardar un cambio.
func al_dia() -> void:
	if not abierto or not is_node_ready() or not p._hay():
		return
	dificultad.selected = ["easy", "normal", "hard"].find(p.raiz.dificultad)
	velocidad.set_value_no_signal(p.raiz.velocidades.get(p.raiz.dificultad, 1.0))
	# Un cambio a medio arrastre (deshacer, borrar, otra dificultad) lo suelta.
	arrastra = ""
	previa = []
	encimadas.clear()
	cola_larga = 0.0
	var hay: Dictionary = {}
	var hasta: Array[float] = []
	hasta.resize(8)
	hasta.fill(-1000.0)
	for n: Array in _notas():
		hay[_llave(n)] = true
		cola_larga = maxf(cola_larga, n[2])
		if n[0] < hasta[n[1]] + 8.0:
			encimadas[_llave(n)] = true
		hasta[n[1]] = maxf(hasta[n[1]], n[0] + n[2])
	for k: Vector2i in elegidas.keys():
		if not hay.has(k):
			elegidas.erase(k)
	encimadas_boton.visible = not encimadas.is_empty()
	encimadas_boton.text = "%d encimada%s" % [encimadas.size(), "" if encimadas.size() == 1 else "s"]
	ver()


func ver() -> void:
	if not abierto or not is_node_ready() or not is_visible_in_tree() or not p._hay():
		return
	if not p.tocando:
		aqui = p.ahora
	var notas: Array = _notas() if previa.is_empty() else previa
	for l: Array in caben:
		l.clear()
	var a := _ms(0.0) - 1000.0 * _alto_nota() / _por_segundo()
	var b := _ms(hoja.size.y) + 1000.0 * _alto_nota() / _por_segundo()
	# Mientras se arrastra la lista puede estar fuera de orden.
	var i := 0 if not previa.is_empty() else notas.bsearch_custom(a - cola_larga, func(n: Array, ms: float) -> bool: return n[0] < ms)
	while i < notas.size():
		var n: Array = notas[i]
		if n[0] <= b and n[0] + n[2] >= a:
			caben[_fila(n[1])].push_back(n)
		elif n[0] > b and previa.is_empty():
			break
		i += 1
	hoja.queue_redraw()
	encima.queue_redraw()
	for juego: Array in [colas, receptores, flechas]:
		for c: Control in juego:
			c.queue_redraw()


func _contar() -> void:
	for b: Button in con_elegidas:
		b.disabled = elegidas.is_empty()
	var notas := _notas()
	var bf := 0
	for n: Array in notas:
		bf += int(n[1] < 4)
	real.text = "%d %%" % roundi(zoom * 100.0)
	cuenta.text = "Silver %d · BF %d%s" % [notas.size() - bf, bf, "" if elegidas.is_empty() else " · %d %s" % [elegidas.size(), "elegida" if elegidas.size() == 1 else "elegidas"]]


## Guarda un cambio, con deshacer. luego queda ordenada aqui. En un mismo instante y carril solo cabe una nota: la
## que se acaba de poner o mover toma el lugar de la que habia (y entre dos de esas, la mas larga).
func _guardar(que: String, luego: Array, elige: Array = []) -> void:
	var suyas: Dictionary = {}
	for n: Array in elige:
		var k := _llave(n)
		if not suyas.has(k) or n[2] > suyas[k][2]:
			suyas[k] = n
	if not suyas.is_empty():
		luego = luego.filter(func(n: Array) -> bool: return not suyas.has(_llave(n))) + suyas.values()
	luego.sort_custom(_orden)
	var dif: String = p.raiz.dificultad
	var u: EditorUndoRedoManager = p.plugin.get_undo_redo()
	u.create_action(que, UndoRedo.MERGE_DISABLE, p.raiz)
	u.add_do_method(p, &"poner_chart", p.raiz, dif, luego)
	u.add_undo_method(p, &"poner_chart", p.raiz, dif, _notas())
	if not elige.is_empty():
		elegidas.clear()
		for n: Array in elige:
			elegidas[_llave(n)] = true
	u.commit_action()


func poner_dificultad(dif: String) -> void:
	elegidas.clear()
	p.raiz.poner_dificultad(dif)
	p.chart_cambio()


func _cambiar_velocidad(v: float) -> void:
	var u: EditorUndoRedoManager = p.plugin.get_undo_redo()
	u.create_action("Velocidad de las flechas (%s)" % dificultad.text, UndoRedo.MERGE_ENDS, p.raiz)
	u.add_do_method(p, &"poner_velocidad", p.raiz, p.raiz.dificultad, v)
	u.add_undo_method(p, &"poner_velocidad", p.raiz, p.raiz.dificultad, p.raiz.velocidades.get(p.raiz.dificultad, 1.0))
	u.commit_action()


## Lo que dura un cuadrito del ajuste, en milisegundos.
func _paso(segundo: float) -> float:
	return p.raiz._tempo(segundo)[1] * 4000.0 / AJUSTES[ajuste.selected]


func _al_ajuste(ms: float) -> float:
	ms = clampf(ms, 0.0, p.largo * 1000.0)
	if not p.al_ritmo.button_pressed:
		return roundf(ms)
	var c: Array = p.raiz._tempo(ms / 1000.0)
	var paso := _paso(ms / 1000.0)
	return maxf(0.0, snappedf(c[0] * 1000.0 + roundf((ms - c[0] * 1000.0) / paso) * paso, 0.001))


## Las elegidas, o todas si no hay ninguna.
func _tocadas() -> Array:
	return _notas().filter(func(n: Array) -> bool: return elegidas.is_empty() or elegidas.has(_llave(n)))


## Cambia cada nota tocada con f(nota) -> nota nueva, o null para quitarla.
func _cambiar(que: String, f: Callable) -> void:
	var luego: Array = []
	var nuevas: Array = []
	for n: Array in _notas():
		if elegidas.is_empty() or elegidas.has(_llave(n)):
			var m: Variant = f.call(n)
			if m != null:
				luego.push_back(m)
				nuevas.push_back(m)
		else:
			luego.push_back(n)
	_guardar(que, luego, [] if elegidas.is_empty() else nuevas)


func borrar() -> void:
	if not elegidas.is_empty():
		_cambiar("Borrar notas", func(_n: Array) -> Variant: return null)


func copiar() -> void:
	if not elegidas.is_empty():
		copiadas = _tocadas()


## Pega con la primera nota en la raya, respetando la distancia entre todas.
func pegar(segundo: float) -> void:
	if copiadas.is_empty():
		return
	var corrido: float = _al_ajuste(segundo * 1000.0) - copiadas[0][0]
	var nuevas: Array = []
	for n: Array in copiadas:
		if n[0] + corrido < p.largo * 1000.0:
			nuevas.push_back([snappedf(n[0] + corrido, 0.001), n[1], n[2], n[3]])
	_guardar("Pegar notas", _notas() + nuevas, nuevas)


func duplicar() -> void:
	if elegidas.is_empty():
		return
	var antes := copiadas
	copiar()
	var ultima: Array = copiadas[-1]
	# Justo despues, en el siguiente compas.
	var c: Array = p.raiz._tempo(ultima[0] / 1000.0)
	var compas: float = c[1] * c[2]
	var primero: float = c[0] + floorf((copiadas[0][0] / 1000.0 - c[0]) / compas + 0.001) * compas
	var salto: float = maxf(1.0, ceilf((ultima[0] / 1000.0 - primero) / compas + 0.001)) * compas
	pegar(copiadas[0][0] / 1000.0 + salto)
	copiadas = antes


func _elegir(cual: Callable) -> void:
	elegidas.clear()
	for n: Array in _notas():
		if cual.call(n):
			elegidas[_llave(n)] = true
	ver()


func _quitar_encimadas() -> void:
	_guardar("Quitar notas encimadas", _notas().filter(func(n: Array) -> bool: return not encimadas.has(_llave(n)) ) + _repetidas_unicas())


## De las encimadas exactas (mismo instante y carril) se queda la primera.
func _repetidas_unicas() -> Array:
	var r: Dictionary = {}
	var hasta: Array[float] = []
	hasta.resize(8)
	hasta.fill(-1000.0)
	for n: Array in _notas():
		var k := _llave(n)
		# La primera de un par exacto comparte llave con la repetida: hay que devolverla.
		if encimadas.has(k) and n[0] >= hasta[n[1]] + 8.0:
			r[k] = n
		hasta[n[1]] = maxf(hasta[n[1]], n[0] + n[2])
	return r.values()


func _ir_a_encimada() -> void:
	for n: Array in _notas():
		if encimadas.has(_llave(n)) and n[0] / 1000.0 > p.ahora + 0.01:
			p.ir_a(n[0] / 1000.0)
			return
	for n: Array in _notas():
		if encimadas.has(_llave(n)):
			p.ir_a(n[0] / 1000.0)
			return


func _traer(de: String) -> void:
	elegidas.clear()
	_guardar("Traer notas de otra dificultad", p.raiz.chart[de].duplicate())


## Deja solo las que caen en corcheas (o en pulsos): una base para una dificultad mas facil.
func _aligerar(partes: float) -> void:
	_cambiar("Aligerar", func(n: Array) -> Variant:
		var c: Array = p.raiz._tempo(n[0] / 1000.0)
		var k: float = (n[0] / 1000.0 - c[0]) / c[1] * partes
		return n if absf(k - roundf(k)) < 0.04 else null)


func _espejo() -> void:
	_cambiar("Espejo", func(n: Array) -> Array: return [n[0], n[1] - n[1] % 4 + 3 - n[1] % 4, n[2], n[3]])


func _de_lado() -> void:
	_cambiar("Pasar de lado", func(n: Array) -> Array: return [n[0], (n[1] + 4) % 8, n[2], n[3]])


func _acciones() -> Array:
	var cuales := "las elegidas" if not elegidas.is_empty() else "todo el chart"
	var otras: Array = []
	for d: Array in DIFICULTADES:
		if d[1] != p.raiz.dificultad and p.raiz.chart.has(d[1]):
			otras.push_back({"t": "Las de %s (%d)" % [d[0], p.raiz.chart[d[1]].size()], "h": _traer.bind(d[1])})
	return [
		{"t": "Elegir", "sub": [
			{"t": "Todas (Cmd+A)", "h": _elegir.bind(func(_n: Array) -> bool: return true)},
			{"t": "Las de Silver", "h": _elegir.bind(func(n: Array) -> bool: return n[1] >= 4)},
			{"t": "Las de Boyfriend", "h": _elegir.bind(func(n: Array) -> bool: return n[1] < 4)},
			{"t": "De la raya en adelante", "h": _elegir.bind(func(n: Array) -> bool: return n[0] >= p.ahora * 1000.0 - 1.0)},
			{"t": "Las largas", "h": _elegir.bind(func(n: Array) -> bool: return n[2] > 0.0)},
			{"t": "Ninguna (Esc)", "h": _elegir.bind(func(_n: Array) -> bool: return false)}]},
		"-",
		{"t": "Esto cambia " + cuales, "no": true},
		{"t": "Espejo (izquierda por derecha)", "h": _espejo},
		{"t": "Voltear (arriba por abajo)", "h": _cambiar.bind("Voltear", func(n: Array) -> Array: return [n[0], n[1] - n[1] % 4 + [0, 2, 1, 3][n[1] % 4], n[2], n[3]])},
		{"t": "Pasar al otro lado (Silver por BF)", "h": _de_lado},
		{"t": "Copiar también al otro lado", "h": func() -> void:
			var nuevas := _tocadas().map(func(n: Array) -> Array: return [n[0], (n[1] + 4) % 8, n[2], n[3]])
			_guardar("Copiar al otro lado", _notas() + nuevas, nuevas)},
		{"t": "Pegar al ritmo (%s)" % ajuste.text, "h": _cambiar.bind("Pegar al ritmo", func(n: Array) -> Array: return [_al_ajuste(n[0]), n[1], n[2], n[3]])},
		{"t": "Quitar las colas largas", "h": _cambiar.bind("Quitar colas", func(n: Array) -> Array: return [n[0], n[1], 0.0, n[3]])},
		{"t": "Aligerar", "sub": [{"t": "Dejar solo las de medio pulso", "h": _aligerar.bind(2.0)}, {"t": "Dejar solo las del pulso", "h": _aligerar.bind(1.0)}]},
		"-",
		{"t": "Quitar notas encimadas", "no": encimadas.is_empty(), "h": _quitar_encimadas},
		{"t": "Traer notas de otra dificultad", "sub": otras},
		{"t": "Volver al chart original de esta dificultad", "no": _notas() == p.raiz.original[p.raiz.dificultad], "h": func() -> void:
			elegidas.clear()
			_guardar("Volver al chart original", p.raiz.original[p.raiz.dificultad].duplicate())},
	]


# ---------- Medidas ----------

func _carril_ancho() -> float:
	return minf(56.0 * p.e, (hoja.size.x - (ORILLA + ENTRE + DERECHA) * p.e) / 8.0)


## Cuanto mide aqui un pixel del juego.
func _k() -> float:
	return _carril_ancho() / SEPARA


func _alto_nota() -> float:
	return 157.0 * ESCALA * _k()


## Altura de los receptores: arriba, como en el juego, con lugar para ver las que acaban de pasar.
func _linea() -> float:
	return NOMBRE * p.e + _alto_nota() * 1.5


func _por_segundo() -> float:
	return CORRE * float(p.raiz.velocidades.get(p.raiz.dificultad, 1.0)) * _k() * zoom


func _y(ms: float) -> float:
	return _linea() + (ms / 1000.0 - aqui) * _por_segundo()


func _ms(y: float) -> float:
	return (aqui + (y - _linea()) / _por_segundo()) * 1000.0


## Donde empieza un carril a la vista (0 a 3 Silver, 4 a 7 Boyfriend).
func _x(col: int) -> float:
	var libre: float = hoja.size.x - _carril_ancho() * 8.0 - (ORILLA + ENTRE + DERECHA) * p.e
	return ORILLA * p.e + libre * 0.5 + col * _carril_ancho() + (ENTRE * p.e if col > 3 else 0.0)


func _columna(x: float) -> int:
	for col: int in range(7, 0, -1):
		if x >= _x(col):
			return col
	return 0


## De carril del chart a carril a la vista, y al reves (es la misma cuenta).
static func _fila(carril: int) -> int:
	return (carril + 4) % 8


# ---------- Dibujo ----------

func _dibujar_hoja() -> void:
	if not p._hay():
		return
	var e: float = p.e
	var w := _carril_ancho()
	var alto := hoja.size.y
	hoja.draw_rect(Rect2(Vector2.ZERO, hoja.size), Color("0c0d10"))
	for col: int in 8:
		hoja.draw_rect(Rect2(_x(col), 0.0, w, alto), Color("1b1d22") if col % 2 == 0 else Color("16181c"))
	# Compases, pulsos y el ajuste.
	var t := maxf(0.0, _ms(0.0) / 1000.0)
	var fin: float = minf(p.largo, _ms(alto) / 1000.0)
	var c: Array = p.raiz._tempo(t)
	var paso: float = c[1] * 4.0 / AJUSTES[ajuste.selected]
	var se_ve := paso * _por_segundo() > 6.0 * e
	var k := ceili((t - c[0]) / paso - 0.001)
	while c[0] + k * paso <= fin:
		t = c[0] + k * paso
		var otro: Array = p.raiz._tempo(t + 0.001)
		if otro[0] > c[0] + 0.001:
			c = otro
			paso = c[1] * 4.0 / AJUSTES[ajuste.selected]
			k = 0
			continue
		var pulso := k * 4.0 / AJUSTES[ajuste.selected]
		var es_pulso := absf(pulso - roundf(pulso)) < 0.001
		var es_compas := es_pulso and posmod(roundi(pulso), int(c[2])) == 0
		if es_pulso or se_ve:
			var y := _y(t * 1000.0)
			var tono := Color(1.0, 1.0, 1.0, 0.42 if es_compas else (0.17 if es_pulso else 0.06))
			for lado: int in 2:
				hoja.draw_line(Vector2(_x(lado * 4), y), Vector2(_x(lado * 4 + 3) + w, y), tono, (2.0 if es_compas else 1.0) * e)
			if es_compas:
				p._texto(hoja, 2.0 * e, y, "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)], 11.0, p.TENUE)
		k += 1


func _dibujar_cola(col: int) -> void:
	if not p._hay():
		return
	var en := colas[col]
	var nombre := FLECHAS[col % 4]
	var cuerpo := hoja_notas.get_frame_texture(nombre + " sustain", 0)
	var punta := hoja_notas.get_frame_texture(nombre + " sustain end", 0)
	var ancho := COLA * _k()
	var alto_punta := punta.get_height() * ESCALA * _k()
	var x := _x(col) + (_carril_ancho() - ancho) * 0.5
	for n: Array in caben[col]:
		if n[2] <= 0.0:
			continue
		var y := _y(n[0])
		var fin := _y(n[0] + n[2])
		# Como en el juego: al pasar por el receptor se va gastando.
		if n[0] < aqui * 1000.0:
			y = minf(_linea(), fin)
		var corte := fin - alto_punta
		if corte > y:
			en.draw_texture_rect(cuerpo, Rect2(x, y, ancho, corte - y), false)
		var falta := maxf(0.0, y - corte) / alto_punta
		if falta < 1.0:
			en.draw_texture_rect_region(punta, Rect2(x, maxf(y, corte), ancho, alto_punta * (1.0 - falta)), Rect2(0.0, punta.get_height() * falta, punta.get_width(), punta.get_height() * (1.0 - falta)))


func _estampa(en: Control, cual: Texture2D, col: int, y: float, tono: Color = Color.WHITE) -> void:
	var medida := cual.get_size() * ESCALA * _k()
	en.draw_texture_rect(cual, Rect2(Vector2(_x(col) + _carril_ancho() * 0.5, y) - medida * 0.5, medida), false, tono)


func _dibujar_receptor(col: int) -> void:
	if not p._hay():
		return
	var ms := aqui * 1000.0
	var cuadro := -1
	if p.tocando:
		for n: Array in caben[col]:
			if n[0] <= ms and ms < n[0] + maxf(n[2], 130.0):
				cuadro = clampi(int((ms - n[0]) / 42.0), 0, 3)
	var nombre := FLECHAS[col % 4]
	_estampa(receptores[col], hoja_receptores.get_frame_texture(nombre + " static", 0) if cuadro < 0 else hoja_receptores.get_frame_texture(nombre + " confirm", cuadro), col, _linea())


func _dibujar_flechas(col: int) -> void:
	if not p._hay():
		return
	var cual := hoja_notas.get_frame_texture(FLECHAS[col % 4] + " note", 0)
	var ms := aqui * 1000.0 - 1.0
	for n: Array in caben[col]:
		# Las que ya pasaron quedan tenues arriba; tocando desaparecen, como al acertarlas.
		if n[0] >= ms:
			_estampa(flechas[col], cual, col, _y(n[0]))
		elif not p.tocando:
			_estampa(flechas[col], cual, col, _y(n[0]), Color(1.0, 1.0, 1.0, 0.38))


func _dibujar_encima() -> void:
	if not p._hay():
		return
	_contar()
	var e: float = p.e
	var w := _carril_ancho()
	for lado: int in 2:
		encima.draw_line(Vector2(_x(lado * 4), _linea()), Vector2(_x(lado * 4 + 3) + w, _linea()), Color(p.ORO, 0.55), 1.0 * e)
	for col: int in 8:
		for n: Array in caben[col]:
			var k := _llave(n)
			var caja := Rect2(_x(col), _y(n[0]) - _alto_nota() * 0.5, w, _alto_nota() + maxf(0.0, n[2] / 1000.0 * _por_segundo() - _alto_nota() * 0.5)).grow(1.0 * e)
			if elegidas.has(k):
				encima.draw_style_box(_borde(p.ORO, 0.13), caja)
			if encimadas.has(k):
				encima.draw_style_box(_borde(Color("ff5a50"), 0.10), caja.grow(2.0 * e))
	if arrastra == "marco":
		var marco := _marco()
		encima.draw_rect(marco, Color(p.ORO, 0.12))
		encima.draw_rect(marco, p.ORO, false, 1.0 * e)
	elif arrastra == "" and raton.x >= _x(0) and lapiz.button_pressed and not p.tocando and _nota_en(raton).is_empty():
		# Donde caeria la nota.
		var col := _columna(raton.x)
		encima.draw_style_box(_borde(_tono(col), 0.22), Rect2(_x(col), _y(_al_ajuste(_ms(raton.y))) - _alto_nota() * 0.5, w, _alto_nota()).grow(-2.0 * e))
	# De quien es cada lado.
	encima.draw_rect(Rect2(0.0, 0.0, hoja.size.x, NOMBRE * e), Color("121316"))
	for lado: int in 2:
		var desde := _x(lado * 4)
		p._cabeza(encima, Rect2(desde, 1.0 * e, w * 4.0, (NOMBRE - 3.0) * e), [Color("98a2ad"), Color("5d86b8")][lado], false)
		p._texto(encima, desde + 10.0 * e, NOMBRE * 0.5 * e, ["Silver", "Boyfriend"][lado], 14.0, p.TINTA)
		p._texto(encima, desde, NOMBRE * 0.5 * e, ["teclas 1 a 4", "teclas 5 a 8"][lado], 11.0, p.TENUE, w * 4.0 - 8.0 * e, HORIZONTAL_ALIGNMENT_RIGHT)


func _tono(col: int) -> Color:
	return p.colores_notas[0 if col < 4 else 1][col % 4]


func _borde(tono: Color, relleno: float) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(tono, relleno)
	b.border_color = tono
	b.set_border_width_all(maxi(1, int(1.5 * p.e)))
	b.set_corner_radius_all(int(6.0 * p.e))
	return b


# ---------- Raton ----------

func _marco() -> Rect2:
	return Rect2(Vector2(de_donde.x, _y(de_ms)), hasta_donde - Vector2(de_donde.x, _y(de_ms))).abs()


## La nota que hay ahi: [nota, si es la punta de su cola], o nada. Gana la cabeza mas cercana.
func _nota_en(donde: Vector2) -> Array:
	if donde.x < _x(0) or donde.y < NOMBRE * p.e:
		return []
	var ms := _ms(donde.y)
	var radio := _alto_nota() * 0.5 / _por_segundo() * 1000.0
	var r: Array = []
	var cerca := radio
	for n: Array in caben[_columna(donde.x)]:
		if absf(n[0] - ms) <= cerca:
			cerca = absf(n[0] - ms)
			r = [n, false]
		elif r.is_empty() and ms > n[0] and ms <= n[0] + n[2] + radio * 0.3:
			r = [n, ms > n[0] + maxf(radio, n[2] - radio)]
	return r


func _raton_hoja(evento: InputEvent) -> void:
	if not p._hay():
		return
	if evento is InputEventMouseButton:
		var b := evento as InputEventMouseButton
		if b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if b.pressed:
				var hacia := -1.0 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
				if b.is_command_or_control_pressed():
					poner_zoom(zoom * (1.12 if hacia < 0.0 else 0.89))
				else:
					_correr(hacia * _paso(aqui) / 1000.0)
			return
		grab_focus()
		if b.button_index == MOUSE_BUTTON_LEFT:
			if b.pressed and b.position.x >= _x(0) and b.position.y > NOMBRE * p.e:
				_empezar(b)
			elif not b.pressed:
				_soltar()
		elif b.button_index == MOUSE_BUTTON_RIGHT and b.pressed:
			_menu(b.position)
	elif evento is InputEventPanGesture:
		var g := evento as InputEventPanGesture
		if g.is_command_or_control_pressed():
			poner_zoom(zoom * (1.0 - g.delta.y * 0.03))
		else:
			_correr(g.delta.y * 14.0 * p.e / _por_segundo())
	elif evento is InputEventMagnifyGesture:
		poner_zoom(zoom * (evento as InputEventMagnifyGesture).factor)
	elif evento is InputEventMouseMotion:
		raton = (evento as InputEventMouseMotion).position
		if arrastra != "":
			_arrastrar(raton)
			ver()
		else:
			var hay := _nota_en(raton)
			hoja.mouse_default_cursor_shape = Control.CURSOR_ARROW if hay.is_empty() else (Control.CURSOR_VSIZE if hay[1] else Control.CURSOR_POINTING_HAND)
			encima.queue_redraw()


## Rueda o dos dedos: corre la cancion, tambien mientras se arrastra algo.
func _correr(segundos: float) -> void:
	p.ir_a(p.ahora + segundos)
	aqui = p.ahora
	if arrastra != "":
		_arrastrar(raton)
	ver()


func _empezar(b: InputEventMouseButton) -> void:
	de_donde = b.position
	hasta_donde = b.position
	raton = b.position
	de_ms = _ms(b.position.y)
	var hay := _nota_en(b.position)
	if hay.is_empty():
		if b.shift_pressed or not lapiz.button_pressed:
			arrastra = "marco"
			if not b.shift_pressed and not b.is_command_or_control_pressed():
				elegidas.clear()
		else:
			arrastra = "poner"
			agarrada = [_al_ajuste(de_ms), _fila(_columna(b.position.x)), 0.0, ""]
			elegidas = {_llave(agarrada): true}
			previa = _notas() + [agarrada]
	else:
		agarrada = hay[0]
		var k := _llave(agarrada)
		if b.shift_pressed or b.is_command_or_control_pressed():
			if elegidas.has(k):
				elegidas.erase(k)
			else:
				elegidas[k] = true
		else:
			if not elegidas.has(k):
				elegidas = {k: true}
			arrastra = "largo" if hay[1] else "mover"
	ver()


func _arrastrar(donde: Vector2) -> void:
	hasta_donde = donde
	var ms := _ms(donde.y)
	var movio: bool = absf(ms - de_ms) / 1000.0 * _por_segundo() > 5.0 * p.e
	match arrastra:
		"poner":
			previa = _notas() + [[agarrada[0], agarrada[1], maxf(0.0, _al_ajuste(ms) - agarrada[0]) if movio else 0.0, ""]]
		"largo":
			var cuanto: float = _al_ajuste(ms) - agarrada[0] - agarrada[2]
			_previa(func(n: Array) -> Array: return [n[0], n[1], snappedf(maxf(0.0, n[2] + cuanto), 0.001), n[3]])
		"mover":
			var filas := _columna(donde.x) - _fila(agarrada[1])
			if previa.is_empty() and not movio and filas == 0:
				return
			var cuanto: float = _al_ajuste(agarrada[0] + ms - de_ms) - agarrada[0] if movio else 0.0
			var arriba := 7
			var abajo := 0
			var primera := INF
			for n: Array in _tocadas():
				arriba = mini(arriba, _fila(n[1]))
				abajo = maxi(abajo, _fila(n[1]))
				primera = minf(primera, n[0])
			filas = clampi(filas, -arriba, 7 - abajo)
			cuanto = maxf(cuanto, -primera)
			_previa(func(n: Array) -> Array: return [snappedf(n[0] + cuanto, 0.001), _fila(_fila(n[1]) + filas), n[2], n[3]])


## Como quedarian las elegidas si se soltara ahora.
var _movidas: Array = []


func _previa(f: Callable) -> void:
	previa = []
	_movidas = []
	for n: Array in _notas():
		if elegidas.has(_llave(n)):
			_movidas.push_back(f.call(n))
			previa.push_back(_movidas[-1])
		else:
			previa.push_back(n)


func _soltar() -> void:
	var era := arrastra
	arrastra = ""
	if era == "marco":
		var marco := _marco()
		# Basta con tocar la flecha.
		var media := Vector2(_carril_ancho(), _alto_nota()) * 0.35
		for n: Array in _notas():
			if marco.intersects(Rect2(Vector2(_x(_fila(n[1])) + _carril_ancho() * 0.5, _y(n[0])) - media, media * 2.0)):
				elegidas[_llave(n)] = true
		ver()
	elif era == "poner":
		_guardar("Poner nota", previa, [previa[-1]])
	elif era in ["mover", "largo"]:
		if previa.is_empty() or previa == _notas():
			previa = []
			if era == "mover":
				elegidas = {_llave(agarrada): true}
			ver()
		else:
			_guardar("Mover notas" if era == "mover" else "Alargar notas", previa, _movidas)


func _menu(donde: Vector2) -> void:
	var s: float = _ms(donde.y) / 1000.0
	var hay := _nota_en(donde)
	if not hay.is_empty() and not elegidas.has(_llave(hay[0])):
		elegidas = {_llave(hay[0]): true}
		ver()
	var lado := "silver" if _columna(donde.x) < 4 else "bf"
	var r: Array = [
		{"t": "Borrar", "no": hay.is_empty(), "h": borrar}, {"t": "Copiar", "no": hay.is_empty(), "h": copiar},
		{"t": "Duplicar en el siguiente compás", "no": hay.is_empty(), "h": duplicar},
		{"t": "Pegar aquí", "no": copiadas.is_empty(), "h": pegar.bind(s)}, {"t": "Llevar la raya aquí", "h": p.ir_a.bind(s)}, "-"]
	r.append_array(_acciones())
	r += ["-", {"t": "Nodos internos", "sub": p.menus.nodos(["flechas_" + lado, lado])}]
	p.menus.abrir(r, _en_p(hoja.position + donde))


# ---------- Teclas ----------

## Devuelve si la uso.
func tecla(ev: InputEventKey) -> bool:
	var n := ev.keycode - KEY_1
	if n >= 0 and n < 8 and not ev.is_command_or_control_pressed():
		if ev.pressed and not ev.echo:
			_tocar_tecla(n)
		elif not ev.pressed:
			_soltar_tecla(n)
		return true
	if not ev.pressed:
		return false
	var cmd := ev.is_command_or_control_pressed()
	match ev.keycode:
		KEY_A when cmd: _elegir(func(_n: Array) -> bool: return true)
		KEY_C when cmd: copiar()
		KEY_X when cmd:
			copiar()
			borrar()
		KEY_V when cmd: pegar(p.ahora)
		KEY_D when cmd: duplicar()
		KEY_ESCAPE:
			arrastra = ""
			previa = []
			_elegir(func(_n: Array) -> bool: return false)
		KEY_DELETE, KEY_BACKSPACE: borrar()
		KEY_UP, KEY_DOWN:
			var hacia := -1.0 if ev.keycode == KEY_UP else 1.0
			var paso := hacia * _paso(p.ahora)
			if elegidas.is_empty():
				p.ir_a(_al_ajuste(p.ahora * 1000.0 + paso) / 1000.0)
			else:
				_empujar(paso, 0)
		KEY_LEFT, KEY_RIGHT:
			var hacia := -1 if ev.keycode == KEY_LEFT else 1
			if not elegidas.is_empty():
				_empujar(0.0, hacia)
		KEY_Q, KEY_E when not cmd:
			var cuanto := (-1.0 if ev.keycode == KEY_Q else 1.0) * _paso(p.ahora)
			if not elegidas.is_empty():
				_cambiar("Alargar notas", func(m: Array) -> Array: return [m[0], m[1], snappedf(maxf(0.0, m[2] + cuanto), 0.001), m[3]])
		_: return false
	return true


## Mueve las elegidas con las flechas del teclado. Si el lugar ya lo ocupa otra nota brinca al siguiente libre, para no
## borrarla al pasar por encima.
func _empujar(ms: float, filas: int) -> void:
	var otras: Dictionary = {}
	for n: Array in _notas():
		if not elegidas.has(_llave(n)):
			otras[_llave(n)] = true
	for veces: int in range(1, 65):
		var mueve := func(m: Array) -> Array: return [snappedf(m[0] + ms * veces, 0.001), _fila(_fila(m[1]) + filas * veces), m[2], m[3]]
		var libre := true
		for m: Array in _tocadas():
			var fila := _fila(m[1]) + filas * veces
			if fila < 0 or fila > 7 or m[0] + ms * veces < 0.0 or m[0] + ms * veces > p.largo * 1000.0:
				return
			libre = libre and not otras.has(_llave(mueve.call(m)))
		if libre:
			_cambiar("Mover notas", mueve)
			return


## 1 a 4 Silver, 5 a 8 Boyfriend. Tocando la cancion se graban al ritmo; en pausa, la misma tecla la quita.
func _tocar_tecla(fila: int) -> void:
	var carril := _fila(fila)
	var ms := _al_ajuste(p.ahora * 1000.0)
	var ya := _notas().filter(func(n: Array) -> bool: return n[1] == carril and absf(n[0] - ms) < 8.0)
	if not ya.is_empty():
		if not p.tocando:
			_guardar("Quitar nota", _notas().filter(func(n: Array) -> bool: return not n in ya))
		return
	var nueva := [ms, carril, 0.0, ""]
	apretadas[fila] = nueva
	_guardar("Poner nota", _notas() + [nueva], [nueva])


## Si se dejo apretada mientras tocaba, queda larga.
func _soltar_tecla(fila: int) -> void:
	if not apretadas.has(fila):
		return
	var nota: Array = apretadas[fila]
	apretadas.erase(fila)
	var cola := _al_ajuste(p.ahora * 1000.0) - float(nota[0])
	if not p.tocando or p.ahora * 1000.0 - nota[0] < 220.0 or cola <= 0.0 or not nota in _notas():
		return
	var larga := [nota[0], nota[1], snappedf(cola, 0.001), ""]
	_guardar("Alargar nota", _notas().map(func(n: Array) -> Array: return larga if n == nota else n), [larga])

# Para Ale: si tuviera que poner cada nota de mi vida, todas caerian contigo. Isra.
