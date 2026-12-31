extends Node
## Solo para pruebas: hace que el jugador toque solo, avisa el tiempo de la cancion,
## y con --capturas=<carpeta> guarda una imagen cada 3 segundos (--cada=<n>); --hasta=<s> cierra el juego.

var ultimo := -1
var capturas := ""
var hasta := 0
var cada := 3
## Con --decimas guarda una captura cada decima de segundo entre --desde y --hasta.
var decimas := false
var desde := 0
var ultima_decima := -1
## Con --salta=<s> brinca a ese segundo de la cancion en cuanto empieza.
var salta := 0.0
## Con --pausa=<s> abre la pausa en ese segundo de la cancion (para probarla).
var pausa := -1.0
var vistas: Dictionary = {}
var cerrando := false
var suma_fps := 0.0
var cuenta_fps := 0


## Para medir cuanto tardan TODOS los guiones de un cuadro (sin el dibujo): una marca corre antes que todos y otra
## despues. Sale en la linea «CPU» de cada segundo.
class Marca extends Node:
	var bot: Node
	var al_final := false

	func _process(_delta: float) -> void:
		var ahora := Time.get_ticks_usec()
		if al_final:
			bot.suma_guiones += ahora - bot.inicio_guiones
			bot.cuadros_guiones += 1
			# Esta marca sigue viva en la pausa (el bot no).
			if SilverMenus.args().has("--espia"):
				bot._espiar()
		else:
			bot.inicio_guiones = ahora


var inicio_guiones := 0
var suma_guiones := 0
var cuadros_guiones := 0
var apagado := false
var espia_dicho := false


func _poner_marcas() -> void:
	for al_final: bool in [false, true]:
		var marca := Marca.new()
		marca.bot = self
		marca.al_final = al_final
		marca.process_priority = 1000000 if al_final else -1000000
		marca.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(marca)


func _ready() -> void:
	_poner_marcas()
	# En las pruebas el juego no se pausa al perder el foco (si no, se queda detenido cuando se usa otra ventana).
	if Global.main_window.focus_exited.is_connected(Global._on_focus_exit):
		Global.main_window.focus_exited.disconnect(Global._on_focus_exit)
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--capturas="):
			capturas = argumento.trim_prefix("--capturas=")
		elif argumento.begins_with("--cada="):
			cada = maxi(1, int(argumento.trim_prefix("--cada=")))
		elif argumento == "--decimas":
			decimas = true
		elif argumento.begins_with("--desde="):
			desde = int(argumento.trim_prefix("--desde="))
		elif argumento.begins_with("--salta="):
			salta = float(argumento.trim_prefix("--salta="))
		elif argumento.begins_with("--pausa="):
			pausa = float(argumento.trim_prefix("--pausa="))
		elif argumento.begins_with("--hasta="):
			hasta = int(argumento.trim_prefix("--hasta="))


## --paso: cuanto avanza la cancion entre un cuadro MOSTRADO y el siguiente. La pantalla ensena un cuadro
## cada 16.67 ms (60 Hz): el ultimo que el juego termino antes de ese instante. Si el juego va mas rapido que la
## pantalla y sin sincronizar, ese avance sale disparejo y las notas rapidas se ven dobles o con tirones.
var paso_reloj: PackedFloat64Array = []
var paso_cancion: PackedFloat64Array = []


func _anotar_paso() -> void:
	if SilverMenus.args().has("--paso") and is_instance_valid(Conductor.instance) and Conductor.instance.time > 2.0:
		paso_reloj.push_back(Time.get_ticks_usec() / 1000.0)
		paso_cancion.push_back(Conductor.instance.time * 1000.0)


func _informe_paso() -> void:
	if paso_reloj.size() < 100:
		return
	var avances: PackedFloat64Array = []
	var i := 0
	var visto := -1.0
	var instante := paso_reloj[0] + 16.6667
	while instante < paso_reloj[paso_reloj.size() - 1]:
		while i + 1 < paso_reloj.size() and paso_reloj[i + 1] <= instante:
			i += 1
		if visto >= 0.0:
			avances.push_back(paso_cancion[i] - visto)
		visto = paso_cancion[i]
		instante += 16.6667
	var suma := 0.0
	var peor := 0.0
	var menor := 999.0
	for a: float in avances:
		suma += a
	var media := suma / avances.size()
	var desvio := 0.0
	for a: float in avances:
		desvio += (a - media) * (a - media)
		peor = maxf(peor, a)
		menor = minf(menor, a)
	desvio = sqrt(desvio / avances.size())
	# Con sincronizacion cada cuadro del juego ES un cuadro mostrado: ahi lo que cuenta es el avance cuadro a cuadro.
	var propio := 0.0
	var medio_propio := (paso_cancion[paso_cancion.size() - 1] - paso_cancion[0]) / (paso_cancion.size() - 1)
	for k: int in range(1, paso_cancion.size()):
		var d := paso_cancion[k] - paso_cancion[k - 1] - medio_propio
		propio += d * d
	print("PASO_PROPIO avance_medio=%.2f ms desvio=%.2f ms" % [medio_propio, sqrt(propio / (paso_cancion.size() - 1))])
	print("PASO cuadros_juego=%d mostrados=%d avance_medio=%.2f ms desvio=%.2f ms menor=%.2f mayor=%.2f" % [paso_reloj.size(), avances.size(), media, desvio, menor, peor])


var ultimo_t := -1.0
var difs: PackedFloat32Array = []
var cuadros_ms: PackedFloat32Array = []


## Prueba --espia: en pausa, escribe en cada cuadro como se esta pintando Boyfriend (para cazar parpadeos).
func _espiar() -> void:
	var bf := get_tree().root.find_child("SilverBf", true, false)
	if bf == null or not is_instance_valid(Game.instance) or Game.instance.process_mode != Node.PROCESS_MODE_DISABLED:
		return
	var d: AnimatedSprite2D = bf.get(&"sprite")
	var m := d.material as ShaderMaterial
	if not espia_dicho:
		espia_dicho = true
		print("ESPIA-NODO %s clase=%s dibujo=%s hijos=%s" % [bf.get_path(), bf.get_class(), d.get_path(), bf.get_children().map(func(h: Node) -> String: return "%s:%s" % [h.name, h.get_class()])])
	var linea := ""
	for h: Node in bf.get_children():
		if h is AnimatedSprite2D:
			var a := h as AnimatedSprite2D
			var ma := a.material as ShaderMaterial
			linea += " | %s ve=%s %s:%d mat=%s fz=%s fr=%s tinte=%s" % [a.name, a.visible, a.animation, a.frame, ma.shader.resource_path.get_file() if ma and ma.shader else str(a.material),
				ma.get_shader_parameter(&"u_fuerza") if ma else "-", ma.get_shader_parameter(&"u_frente") if ma else "-", a.modulate]
	print("ESPIA %d%s" % [Engine.get_frames_drawn(), linea])


func _process(_delta: float) -> void:
	_anotar_paso()
	# Con --tiron mide cuanto se aparta el avance del reloj de la cancion del tiempo real de cada cuadro.
	if SilverMenus.args().has("--tiron") and is_instance_valid(Conductor.instance) and is_instance_valid(Game.instance) and Game.instance.song_started:
		var ahora := Conductor.instance.time
		if ultimo_t >= 0.0:
			difs.push_back((ahora - ultimo_t - _delta) * 1000.0)
			cuadros_ms.push_back(_delta * 1000.0)
		ultimo_t = ahora
		if difs.size() == 600:
			var s := 0.0
			var peor := 0.0
			for d: float in difs:
				s += d * d
				peor = maxf(peor, absf(d))
			print("TIRON rms=%.2f ms peor=%.2f ms" % [sqrt(s / difs.size()), peor])
			var medio := 0.0
			for d: float in cuadros_ms:
				medio += d
			medio /= maxf(1.0, cuadros_ms.size())
			var var_c := 0.0
			var saltos := 0
			for d: float in cuadros_ms:
				var_c += (d - medio) * (d - medio)
				if d > medio * 1.5:
					saltos += 1
			print("CUADROS medio=%.2f ms desv=%.2f ms saltos=%d de %d" % [medio, sqrt(var_c / maxf(1.0, cuadros_ms.size())), saltos, cuadros_ms.size()])
			cuadros_ms.clear()
			difs.clear()
	# Con --grabar: al volver al menu despues de la ultima cancion de la semana, espera 3 s y cierra.
	if SilverMenus.args().has("--grabar"):
		if is_instance_valid(Game.instance):
			vistas[String(Game.load_settings[&"song_name"])] = true
		elif vistas.size() >= 3 and not cerrando:
			cerrando = true
			print("GRABACION terminada")
			get_tree().create_timer(3.0).timeout.connect(get_tree().quit)
	if not is_instance_valid(Game.instance):
		return
	# Con --manual=note_left no toca solo: aprieta esa tecla cada cuarto de segundo, como un jugador.
	var manual := ""
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--manual="):
			manual = argumento.trim_prefix("--manual=")
	if not manual.is_empty():
		var fase := fmod(Time.get_ticks_msec() / 1000.0, 0.25)
		if fase < 0.12 and not Input.is_action_pressed(manual):
			Input.action_press(manual)
		elif fase >= 0.12 and Input.is_action_pressed(manual):
			Input.action_release(manual)
	elif Game.instance.strumlines.has(&"player") and is_instance_valid(Game.instance.strumlines[&"player"]):
		Game.instance.strumlines[&"player"].cpu = true
	if not is_instance_valid(Conductor.instance) or not Game.instance.song_started:
		return
	# Prueba: --morir=<s> deja la vida en cero en ese segundo (para ver la derrota).
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--morir=") and Conductor.instance.time >= float(argumento.trim_prefix("--morir=")):
			var puntos: RatingManager = get_tree().get_first_node_in_group(&"RatingManager")
			if puntos and puntos.health > 0.0:
				print("MUERE")
				puntos.health = 0.0
	# Prueba: --terminar=<s> termina la cancion en ese segundo (para ver el paso a la siguiente).
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--terminar=") and Conductor.instance.time >= float(argumento.trim_prefix("--terminar=")) and Game.instance.playing:
			print("TERMINA ", Game.load_settings[&"song_name"])
			Game.instance.finish_song()
			return
	if salta > 0.0 and Conductor.instance.time > 0.3:
		Game.instance.skip_to(salta)
		salta = 0.0
		return
	if pausa >= 0.0 and Conductor.instance.time >= pausa:
		pausa = -1.0
		var tecla := InputEventAction.new()
		tecla.action = &"game_pause"
		tecla.pressed = true
		Input.parse_input_event(tecla)
	var decima := int(Conductor.instance.time * 10.0)
	if decimas and not capturas.is_empty() and decima != ultima_decima and decima >= desde * 10:
		ultima_decima = decima
		get_viewport().get_texture().get_image().save_jpg("%s/d_%04d.jpg" % [capturas, decima], 0.8)
	var segundo := int(Conductor.instance.time)
	if segundo == ultimo:
		return
	ultimo = segundo
	print("PRUEBA t=%d fps=%d" % [segundo, Engine.get_frames_per_second()])
	for argumento: String in SilverMenus.args():
		if argumento.begins_with("--capas=") and segundo == int(argumento.trim_prefix("--capas=")):
			_capas()
		# Prueba --apaga=<s>: desde ese segundo la pantalla ya no se dibuja; lo que quede de tiempo por cuadro es
		# puro procesador (guiones, particulas, sonido).
		if argumento.begins_with("--apaga=") and segundo >= int(argumento.trim_prefix("--apaga=")) and not apagado:
			apagado = true
			RenderingServer.viewport_set_active(get_viewport().get_viewport_rid(), false)
			print("APAGADO t=%d" % segundo)
		if argumento.begins_with("--perfil=") and segundo == int(argumento.trim_prefix("--perfil=")) and not perfilando:
			perfilando = true
			_perfil()
	if SilverMenus.args().has("--camara") and is_instance_valid(FunkinCamera2D.instance):
		var vc := FunkinCamera2D.instance.get_viewport()
		print("VISTA %s rect=%s canvas=%s centro=%s anchor=%d off=%s" % [vc.name, vc.get_visible_rect().size, vc.canvas_transform, FunkinCamera2D.instance.get_screen_center_position().round(), FunkinCamera2D.instance.anchor_mode, FunkinCamera2D.instance.offset])
		var cam := FunkinCamera2D.instance
		print("CAMARA t=%d pos=%s meta=%s zoom=%.3f" % [segundo, cam.position.round(), cam.position_target.round(), cam.zoom.x])
	if segundo >= 4:
		suma_fps += Engine.get_frames_per_second()
		cuenta_fps += 1
		print("MEDIA %.0f" % (suma_fps / cuenta_fps))
		var v := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(v, true)
		var otros := ""
		for sv: Node in get_tree().root.find_children("*", "SubViewport", true, false):
			var rid: RID = (sv as SubViewport).get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(rid, true)
			otros += "  %s=%.2f" % [sv.get_parent().name if sv.get_parent() else sv.name, RenderingServer.viewport_get_measured_render_time_gpu(rid)]
		print("LIENZOS" + otros)
		if cuadros_guiones > 0:
			print("CPU guiones=%.2f ms por cuadro (%d cuadros)" % [suma_guiones / 1000.0 / cuadros_guiones, cuadros_guiones])
			suma_guiones = 0
			cuadros_guiones = 0
		print("TIEMPOS guiones=%.2f ms  dibujo_cpu=%.2f ms  dibujo_gpu=%.2f ms" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			RenderingServer.viewport_get_measured_render_time_cpu(v) + RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(v)])
	if not decimas and not capturas.is_empty() and segundo % cada == 0:
		get_viewport().get_texture().get_image().save_jpg("%s/g_%03d.jpg" % [capturas, segundo], 0.95 if SilverMenus.args().has("--grabar") else 0.8)
	if hasta > 0 and segundo >= hasta:
		_informe_paso()
		get_tree().quit()


## Prueba --capas=<s>: lista lo que se dibuja en ese segundo con el area de pantalla que cubre (1.0 = una pantalla
## entera), para encontrar capas grandes que se pintan aunque no se vean.
func _capas() -> void:
	var filas: Array = []
	var total: Dictionary = {}
	for n: Node in get_tree().root.find_children("*", "CanvasItem", true, false):
		var c := n as CanvasItem
		if not c.is_visible_in_tree():
			continue
		var caja := Rect2()
		if c is Sprite2D and (c as Sprite2D).texture:
			caja = (c as Sprite2D).get_rect()
		elif c is AnimatedSprite2D and (c as AnimatedSprite2D).sprite_frames and (c as AnimatedSprite2D).sprite_frames.has_animation((c as AnimatedSprite2D).animation) and (c as AnimatedSprite2D).sprite_frames.get_frame_count((c as AnimatedSprite2D).animation) > 0:
			var t := (c as AnimatedSprite2D).sprite_frames.get_frame_texture((c as AnimatedSprite2D).animation, (c as AnimatedSprite2D).frame)
			if t:
				caja = Rect2((-t.get_size() / 2.0 if (c as AnimatedSprite2D).centered else Vector2.ZERO) + (c as AnimatedSprite2D).offset, t.get_size())
		elif c is ColorRect or c is TextureRect or c is Panel:
			caja = Rect2(Vector2.ZERO, (c as Control).size)
		elif c is Polygon2D and (c as Polygon2D).polygon.size() > 2:
			caja = Rect2((c as Polygon2D).polygon[0], Vector2.ZERO)
			for q: Vector2 in (c as Polygon2D).polygon:
				caja = caja.expand(q)
		elif c is GPUParticles2D:
			caja = (c as GPUParticles2D).visibility_rect
		else:
			continue
		var vista := c.get_viewport()
		var marco := Rect2(Vector2.ZERO, vista.get_visible_rect().size)
		var en_pantalla := (c.get_global_transform_with_canvas() * caja).intersection(marco)
		var parte := en_pantalla.get_area() / marco.get_area()
		if parte < 0.02:
			continue
		var tinte := c.modulate.a * c.self_modulate.a
		var padre := c.get_parent()
		while padre is CanvasItem:
			tinte *= (padre as CanvasItem).modulate.a
			padre = padre.get_parent()
		var sombreador := ""
		if c.material is ShaderMaterial and (c.material as ShaderMaterial).shader:
			sombreador = (c.material as ShaderMaterial).shader.resource_path.get_file()
		elif c.material:
			sombreador = c.material.get_class()
		var lienzo := String(vista.name) if vista != get_tree().root else "pantalla"
		total[lienzo] = float(total.get(lienzo, 0.0)) + parte
		filas.push_back([parte, "%5.2f  alfa %.2f  %-10s %-16s %-28s %s" % [parte, tinte, lienzo, c.get_class(), String(c.get_path()).right(28), sombreador]])
	filas.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	print("CAPAS total por lienzo: ", total)
	for f: Array in filas:
		print("CAPA ", f[1])


var perfilando := false


## Parte de la pantalla que cubre lo que dibuja un nodo (-1 si no es de los que se miden).
func _parte(c: CanvasItem) -> float:
	var caja := Rect2()
	if c is Sprite2D and (c as Sprite2D).texture:
		caja = (c as Sprite2D).get_rect()
	elif c is AnimatedSprite2D and (c as AnimatedSprite2D).sprite_frames and (c as AnimatedSprite2D).sprite_frames.has_animation((c as AnimatedSprite2D).animation) and (c as AnimatedSprite2D).sprite_frames.get_frame_count((c as AnimatedSprite2D).animation) > 0:
		var t := (c as AnimatedSprite2D).sprite_frames.get_frame_texture((c as AnimatedSprite2D).animation, (c as AnimatedSprite2D).frame)
		if t == null:
			return -1.0
		caja = Rect2((-t.get_size() / 2.0 if (c as AnimatedSprite2D).centered else Vector2.ZERO) + (c as AnimatedSprite2D).offset, t.get_size())
	elif c is ColorRect or c is TextureRect or c is Panel:
		caja = Rect2(Vector2.ZERO, (c as Control).size)
	elif c is GPUParticles2D:
		caja = (c as GPUParticles2D).visibility_rect
	else:
		return -1.0
	var marco := Rect2(Vector2.ZERO, c.get_viewport().get_visible_rect().size)
	return (c.get_global_transform_with_canvas() * caja).intersection(marco).get_area() / marco.get_area()


func _gpu_ms() -> float:
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	for sv: Node in get_tree().root.find_children("*", "SubViewport", true, false):
		ms += RenderingServer.viewport_get_measured_render_time_gpu((sv as SubViewport).get_viewport_rid())
	return ms


func _medir_gpu(cuadros: int) -> float:
	for i: int in 4:
		await get_tree().process_frame
	var suma := 0.0
	for i: int in cuadros:
		await get_tree().process_frame
		suma += _gpu_ms()
	return suma / cuadros


## Prueba --perfil=<s>: desde ese segundo esconde una por una las piezas que se dibujan (y, si llevan sombreador,
## tambien prueba a dibujarlas sin el) y mide cuanto baja el tiempo de dibujo. Solo afecta a lo que se ve durante
## la prueba; al terminar deja todo como estaba.
func _perfil() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for sv: Node in get_tree().root.find_children("*", "SubViewport", true, false):
		RenderingServer.viewport_set_measure_render_time((sv as SubViewport).get_viewport_rid(), true)
	var grupos: Dictionary = {}
	for n: Node in get_tree().root.find_children("*", "CanvasItem", true, false):
		var c := n as CanvasItem
		if not c.is_visible_in_tree():
			continue
		var su_lienzo := c.get_viewport()
		if su_lienzo is SubViewport and (su_lienzo as SubViewport).render_target_update_mode in [SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_ONCE]:
			continue
		var parte := _parte(c)
		var sombreador := ""
		if c.material is ShaderMaterial and (c.material as ShaderMaterial).shader:
			sombreador = (c.material as ShaderMaterial).shader.resource_path.get_file()
		if parte < 0.01 or (parte < 0.08 and sombreador.is_empty()):
			continue
		# Las piezas chicas iguales (notas, fuegos, particulas de cada receptor) se miden juntas.
		var clave := String(c.get_path()).right(34)
		if parte < 0.3:
			clave = "%s %s" % [c.get_class(), sombreador if not sombreador.is_empty() else String(c.get_parent().get_parent().name if c.get_parent() and c.get_parent().get_parent() else "")]
		if not grupos.has(clave):
			grupos[clave] = {"n": [], "parte": 0.0, "s": sombreador}
		grupos[clave]["n"].push_back(c)
		grupos[clave]["parte"] += parte
	var base := await _medir_gpu(14)
	print("PERFIL base %.1f ms, %d grupos" % [base, grupos.size()])
	for clave: String in grupos:
		var g: Dictionary = grupos[clave]
		var vivos: Array = (g["n"] as Array).filter(func(x: Variant) -> bool: return is_instance_valid(x))
		if vivos.is_empty():
			continue
		for x: CanvasItem in vivos:
			RenderingServer.canvas_item_set_visible(x.get_canvas_item(), false)
		var oculto := await _medir_gpu(10)
		var plano := -1.0
		vivos = vivos.filter(func(x: Variant) -> bool: return is_instance_valid(x))
		for x: CanvasItem in vivos:
			RenderingServer.canvas_item_set_visible(x.get_canvas_item(), true)
		if not String(g["s"]).is_empty():
			for x: CanvasItem in vivos:
				RenderingServer.canvas_item_set_material(x.get_canvas_item(), RID())
			plano = await _medir_gpu(10)
			vivos = vivos.filter(func(x: Variant) -> bool: return is_instance_valid(x))
			for x: CanvasItem in vivos:
				if x.material:
					RenderingServer.canvas_item_set_material(x.get_canvas_item(), x.material.get_rid())
		var otra := await _medir_gpu(8)
		base = lerpf(base, otra, 0.5)
		print("PERFIL %5.1f ms al esconder | %s | cubre %.2f x%d | %s" % [otra - oculto, ("%5.1f ms el sombreador" % (otra - plano)) if plano >= 0.0 else "                    ", g["parte"], vivos.size(), clave])
	print("PERFIL fin, base %.1f ms" % base)
