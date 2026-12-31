extends Node
## Controles tactiles de VS Silver para telefono, como en el Friday Night Funkin' base (V-Slice):
## - En las canciones, cuatro carriles invisibles que cubren la pantalla (las notas quedan igual que en la PC).
##   Se ven apenas: una rayita de su color arriba y abajo, y al tocarlos un resplandor suave en las orillas.
##   Se reparten en todo el ancho real de la pantalla (los telefonos son mas anchos que 16:9).
## - El boton de pausa y el de regreso son los dibujos del juego base.
## - En los menus se toca directamente lo que se quiere elegir. Los botones de flechas, aceptar y cancelar
##   que traia el motor se quitaron (pedido del usuario).
## En la computadora no hay zonas tactiles: con el argumento --toques se arma una copia solo para verlas.

const CARPETA := "res://mods/vs_silver/tactil/"
## Menus que llevan el boton de regreso. Tambien sale en la derrota. En la pausa no: sus opciones se tocan.
const CON_REGRESO: Array[String] = ["menus/libre", "menus/historia", "menus/opciones", "menus/creditos"]
const COLORES: Array[Color] = [Color("c24b99"), Color("00ffff"), Color("12fb06"), Color("f9393f")]
## Reposo: solo las rayitas, tenues. Tocado: resplandor en las orillas, sin tapar el juego.
const RESPLANDOR := """shader_type canvas_item;
uniform vec3 u_color = vec3(1.0);
uniform float u_fuerza = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float orilla = smoothstep(0.35, 1.0, length(p));
	COLOR = vec4(u_color, orilla * orilla * 0.20 * u_fuerza);
}
"""

var controles: Node
var zonas: Array[ColorRect] = []
var luces: Array[ColorRect] = []
## Rayitas de arriba y de abajo de cada carril (dos por carril). Van aparte del resplandor para que en reposo
## no se pinte el carril entero: medido en el telefono, eso costaba 3.5 ms por cuadro sin verse.
var rayas: Array[ColorRect] = []
var brillo: Array[float] = [0.0, 0.0, 0.0, 0.0]
var vista_previa: bool = false
## Cuadros del boton de regreso del juego base (back-button.xml): x, y, ancho, alto y margenes de cada uno.
## Reposo = 0, apretado = 5, confirmar = 6 a 22, a 24 cuadros por segundo, igual que FunkinBackButton.
const CUADROS_REGRESO: Array = [
	[0, 0, 227, 207, 35, 31, 35, 32],
	[0, 0, 227, 207, 35, 31, 35, 32],
	[0, 0, 227, 207, 35, 31, 35, 32],
	[0, 0, 227, 207, 35, 31, 35, 32],
	[0, 0, 227, 207, 35, 31, 35, 32],
	[232, 0, 255, 232, 21, 19, 21, 19],
	[492, 0, 297, 270, 0, 0, 0, 0],
	[0, 275, 285, 260, 6, 5, 6, 5],
	[290, 275, 275, 251, 11, 9, 11, 10],
	[570, 275, 261, 238, 18, 16, 18, 16],
	[0, 540, 215, 196, 41, 37, 41, 37],
	[0, 540, 215, 196, 41, 37, 41, 37],
	[220, 540, 221, 201, 38, 34, 38, 35],
	[220, 540, 221, 201, 38, 34, 38, 35],
	[0, 0, 227, 207, 35, 31, 35, 32],
	[0, 0, 227, 207, 35, 31, 35, 32],
	[0, 0, 227, 207, 35, 31, 35, 32],
	[0, 0, 227, 207, 35, 31, 35, 32],
	[0, 0, 227, 207, 35, 31, 35, 32],
	[0, 0, 227, 207, 35, 31, 35, 32],
	[0, 0, 227, 207, 35, 31, 35, 32],
	[0, 0, 227, 207, 35, 31, 35, 32],
	[0, 0, 227, 207, 35, 31, 35, 32],
]
var dibujo_regreso: AnimatedSprite2D
## Lo que depende de la pantalla actual se recalcula solo cuando cambia (aviso por el canal), no cada cuadro.
var con_regreso := false
var confirmando := false
var pausa: TouchScreenButton
var halo: Sprite2D
var regreso: TouchScreenButton


func _trozo(nombre: String, region: Rect2, margen: Rect2) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = load(CARPETA + nombre)
	t.region = region
	t.margin = margen
	return t


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	vista_previa = SilverMenus.args().has("--toques") and not Global.is_mobile
	if vista_previa:
		# Copia de la capa tactil del motor, sin su guion (que se borra solo fuera del telefono).
		controles = load("res://engine/globals/touch_controls/touch_controls.tscn").instantiate()
		controles.set_script(null)
		add_child(controles)
	elif Global.is_mobile and is_instance_valid(TouchControls):
		controles = TouchControls
	if controles == null:
		set_process(false)
		return
	var juego: Control = controles.get_node(^"Game")
	var menus: Control = controles.get_node(^"Menus")
	var nombres: Array[String] = ["Left", "Down", "Up", "Right"]
	var sombreador := Shader.new()
	sombreador.code = RESPLANDOR
	for i: int in 4:
		var zona: ColorRect = juego.get_node(nombres[i])
		# El destello liso del motor no se dibuja: queda el resplandor suave.
		zona.self_modulate.a = 0.0
		var luz := ColorRect.new()
		luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = sombreador
		m.set_shader_parameter(&"u_color", Vector3(COLORES[i].r, COLORES[i].g, COLORES[i].b))
		luz.material = m
		luz.visible = false
		zona.add_child(luz)
		zona.move_child(luz, 0)
		for k: int in 2:
			var raya := ColorRect.new()
			raya.mouse_filter = Control.MOUSE_FILTER_IGNORE
			raya.color = Color(COLORES[i], 0.22)
			zona.add_child(raya)
			rayas.push_back(raya)
		zonas.push_back(zona)
		luces.push_back(luz)
	# Pausa: el boton del juego base, con su circulo tenue detras.
	pausa = juego.get_node_or_null(^"Pause")
	if pausa:
		pausa.texture_normal = _trozo("pause_button.png", Rect2(0.0, 0.0, 101.0, 93.0), Rect2(11.0, 10.0, 22.0, 20.0))
		pausa.texture_pressed = pausa.texture_normal
		pausa.shape = null
		if vista_previa:
			pausa.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
		pausa.scale = Vector2(0.8, 0.8)
		halo = Sprite2D.new()
		halo.texture = load(CARPETA + "pause_circle.png")
		halo.modulate.a = 0.1
		halo.scale = Vector2(0.58, 0.55)
		halo.position = Vector2(61.5, 56.5)
		halo.show_behind_parent = true
		pausa.add_child(halo)
	# Regreso: el boton del juego base, abajo a la derecha, con su animacion: tenue en reposo, pleno y
	# hundido al apretarlo, y al soltarlo hace su giro de confirmar y despues regresa (como en V-Slice).
	regreso = TouchScreenButton.new()
	regreso.name = "Volver"
	var forma := RectangleShape2D.new()
	forma.size = Vector2(297.0, 270.0)
	regreso.shape = forma
	regreso.shape_centered = false
	regreso.scale = Vector2(0.7, 0.7)
	regreso.modulate.a = 0.3
	var cuadros := SpriteFrames.new()
	cuadros.remove_animation(&"default")
	for nombre: String in ["reposo", "apretado", "confirmar"]:
		cuadros.add_animation(nombre)
		cuadros.set_animation_speed(nombre, 24.0)
		cuadros.set_animation_loop(nombre, false)
	var hoja: Texture2D = load(CARPETA + "back_button.png")
	for i: int in 23:
		var c: Array = CUADROS_REGRESO[i]
		var t := AtlasTexture.new()
		t.atlas = hoja
		t.region = Rect2(c[0], c[1], c[2], c[3])
		t.margin = Rect2(c[4], c[5], c[6] + c[4], c[7] + c[5])
		if i == 0:
			cuadros.add_frame(&"reposo", t)
		elif i == 5:
			cuadros.add_frame(&"apretado", t)
		elif i >= 6:
			cuadros.add_frame(&"confirmar", t)
	dibujo_regreso = AnimatedSprite2D.new()
	dibujo_regreso.sprite_frames = cuadros
	dibujo_regreso.centered = false
	dibujo_regreso.animation = &"reposo"
	regreso.add_child(dibujo_regreso)
	regreso.pressed.connect(func() -> void:
		if confirmando:
			return
		dibujo_regreso.play(&"apretado")
		regreso.modulate.a = 1.0)
	regreso.released.connect(func() -> void:
		if confirmando:
			return
		confirmando = true
		dibujo_regreso.play(&"confirmar"))
	dibujo_regreso.animation_finished.connect(func() -> void:
		if dibujo_regreso.animation != &"confirmar":
			return
		# Al terminar el giro se pide regresar, como si se hubiera pulsado cancelar.
		var accion := InputEventAction.new()
		accion.action = &"menu_cancel"
		accion.pressed = true
		Input.parse_input_event(accion)
		var suelta := InputEventAction.new()
		suelta.action = &"menu_cancel"
		suelta.pressed = false
		Input.parse_input_event(suelta)
		get_tree().create_timer(0.3).timeout.connect(func() -> void:
			confirmando = false
			dibujo_regreso.play(&"reposo")
			regreso.modulate.a = 0.3))
	menus.add_child(regreso)
	SilverCanal.uno().pantalla_cambio.connect(_al_cambiar_pantalla)
	_al_cambiar_pantalla(SceneManager.current_scene)
	# Los botones antiguos del motor (flechas, aceptar, cancelar, cambiar de mod) se van: todo se toca directo.
	for boton: Node in menus.get_children():
		if boton != regreso:
			boton.queue_free()


## Tuberia: al cambiar de pantalla se decide si va el boton de regreso.
func _al_cambiar_pantalla(escena: Node) -> void:
	var ruta: String = escena.scene_file_path if is_instance_valid(escena) else ""
	con_regreso = ruta.contains("menus/derrota")
	for clave: String in CON_REGRESO:
		con_regreso = con_regreso or ruta.contains(clave)


func _process(delta: float) -> void:
	var escena: Node = SceneManager.current_scene if is_instance_valid(SceneManager.current_scene) else null
	var en_cancion := escena is Game and escena.process_mode != Node.PROCESS_MODE_DISABLED
	if vista_previa:
		controles.get_node(^"Game").visible = en_cancion
		controles.get_node(^"Menus").visible = not en_cancion
	# Los botones van pegados a la orilla real de la pantalla (los telefonos son mas anchos que 16:9).
	var ancho: float = controles.get_viewport().get_visible_rect().size.x
	if pausa:
		pausa.position = Vector2(ancho - 123.0 * 0.8 - 24.0, 30.0)
	regreso.position = Vector2(ancho - 230.0, 720.0 - 200.0)
	regreso.visible = con_regreso
	# Los cuatro carriles se reparten en todo el ancho de la pantalla (el motor los dejaba en 1280, al centro
	# o a un lado en los telefonos anchos). La zona que recibe el toque se ajusta igual.
	var carril := ancho / 4.0
	for i: int in zonas.size():
		# La zona ya no pinta nada (mide cero); el toque lo recibe su boton, que conserva su forma.
		zonas[i].position = Vector2(carril * i, 0.0)
		zonas[i].size = Vector2.ZERO
		luces[i].size = Vector2(carril, 720.0)
		rayas[i * 2].size = Vector2(carril, 9.0)
		rayas[i * 2 + 1].position = Vector2(0.0, 711.0)
		rayas[i * 2 + 1].size = Vector2(carril, 9.0)
		var boton := zonas[i].get_node_or_null(^"Button") as TouchScreenButton
		if boton:
			boton.position = Vector2(carril / 2.0, 360.0)
			var forma := boton.shape as RectangleShape2D
			if forma and forma.size.x != carril:
				forma.size = Vector2(carril, 720.0)
		var tocado := false
		if vista_previa:
			# Para la captura de prueba: el segundo carril sale como si estuviera tocado.
			tocado = i == 1
		elif "states" in controles:
			tocado = controles.states[i]
		# Se enciende de golpe y se apaga suave, como en el juego base.
		brillo[i] = 1.0 if tocado else maxf(0.0, brillo[i] - delta * 5.0)
		(luces[i].material as ShaderMaterial).set_shader_parameter(&"u_fuerza", brillo[i])
		# El resplandor solo se pinta mientras dura; las rayitas son las de siempre.
		luces[i].visible = brillo[i] > 0.0
		rayas[i * 2].color.a = 0.22 + 0.45 * brillo[i]
		rayas[i * 2 + 1].color.a = rayas[i * 2].color.a
