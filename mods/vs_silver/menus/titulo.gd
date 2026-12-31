extends TitleScreen
## Pantalla de bienvenida de VS Silver: un escenario en 3D con el logo y Girlfriend en 2D (bienvenida.gd). Al aceptar va
## al menu del mod.
## Antes sale la presentacion con los creadores (presentacion.gd), en lugar de las frases del motor.

## Tempo real de menu.ogg.
const TEMPO := 136.0

var presentacion: Node2D
var lugar: Node3D
var letrero: Label
var cola: Variant
var raya: ColorRect


func _ready() -> void:
	var frases := FileAccess.get_file_as_string("res://mods/vs_silver/menus/titulo/frases.txt")
	var lista: Array[String] = []
	for linea: String in frases.split("\n", false):
		lista.push_back(linea.strip_edges())
	randomized_lines = lista
	lugar = load("res://mods/vs_silver/menus/bienvenida.tscn").instantiate()
	add_child(lugar)
	lugar.mostrar(false)
	# Lo de la pantalla anterior ya no se usa.
	for viejo: CanvasItem in post_intro.get_children():
		viejo.visible = false
	_letrero()
	# La pantalla de primera vez del Funkin original ya no existe: se marca como vista.
	SaveData.had_core_save = true
	super()
	Conductor.tempo = TEMPO
	if not in_intro:
		lugar.llegar()
	# El destello no se come los toques: tocar la pantalla tambien entra.
	if flash:
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		SilverMenus.alargar(flash)


func _letrero() -> void:
	letrero = SilverMenus.texto(post_intro, "", Vector2(0.0, 632.0), 30, Color.WHITE)
	if Global.is_mobile:
		letrero.text = "TOCA PARA EMPEZAR" if SilverMenus.es() else "TAP TO START"
	else:
		letrero.text = "PRESIONA ENTER" if SilverMenus.es() else "PRESS ENTER"
	letrero.add_theme_constant_override(&"outline_size", 8)
	letrero.add_theme_color_override(&"font_outline_color", Color(0.0, 0.02, 0.05, 0.85))
	letrero.size.x = 1280.0
	letrero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raya = ColorRect.new()
	raya.size = Vector2(360.0, 3.0)
	raya.position = Vector2(460.0, 676.0)
	raya.material = ShaderMaterial.new()
	raya.material.shader = load(SilverMenus.S + "linea_metal.gdshader")
	post_intro.add_child(raya)


func _process(_delta: float) -> void:
	if in_intro:
		return
	# Aparece cuando la camara ya llego, y respira; al aceptar se va.
	var ver: float = clampf((lugar.llegada - 0.75) * 4.0, 0.0, 1.0)
	if lugar.se_va >= 0.0:
		ver = maxf(0.0, 1.0 - lugar.se_va * 3.0)
	letrero.modulate.a = ver * (0.86 + 0.14 * sin(lugar.tiempo * 2.6))
	raya.modulate.a = ver


func start_intro() -> void:
	intro_sequence.hide()
	# La presentacion trae su propia musica; la del menu empieza con el logo.
	MenuSounds.music.stop()
	presentacion = Node2D.new()
	presentacion.set_script(load("res://mods/vs_silver/menus/presentacion.gd"))
	add_child(presentacion)
	move_child(presentacion, flash.get_index())
	presentacion.termino.connect(skip_intro)


func _on_beat_hit(beat: int) -> void:
	lugar.golpe(beat % 2 == 0, beat % 4 == 0)


func skip_intro() -> void:
	super()
	cola = presentacion.sonido
	var desde: float = presentacion.soltar_sonido(self)
	presentacion.queue_free()
	Conductor.reset()
	Conductor.tempo = TEMPO
	MenuSounds.music.play(desde)
	lugar.llegar()
	# El destello blanco de la presentacion se abre sobre el logo.
	if SaveData.get_save_value(&"core", "flashing_lights"):
		flash.color.a = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if transitioning or event.is_echo() or not event.is_pressed():
		return
	if event.is_action(&"menu_cancel") and not Global.is_mobile:
		get_tree().quit()
	var toque: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if event.is_action(&"menu_accept") or toque:
		if in_intro:
			skip_intro()
			return
		transitioning = true
		MenuSounds.confirm.play()
		if SaveData.get_save_value(&"core", "flashing_lights"):
			flash.color = Color(Color.WHITE, 0.5)
		else:
			flash.color = Color.TRANSPARENT
		# La camara se acerca y pasa entre el logo y Girlfriend, como antes.
		lugar.entrar()
		# Lo que quede de la orquesta se apaga antes de cambiar de pantalla.
		if is_instance_valid(cola):
			create_tween().tween_property(cola, ^"volume_db", -50.0, 0.8)
		# Mientras se acerca, la imagen se oscurece; ya en negro empieza en el menu la transicion de 3D a 2D.
		flash_tween = FunkinUtils.replace_tween(self, flash_tween)
		flash_tween.tween_property(flash, ^"color:a", 0.0, 0.5)
		flash_tween.tween_callback(func() -> void: flash.color = Color(0.0, 0.0, 0.0, 0.0))
		flash_tween.tween_property(flash, ^"color:a", 1.0, 0.45)
		flash_tween.tween_callback(_al_menu)


func _al_menu() -> void:
	var negro := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	negro.fill(Color.BLACK)
	var menu: GDScript = load("res://mods/vs_silver/menus/principal.gd")
	menu.desde_welcome = ImageTexture.create_from_image(negro)
	SceneManager.swap_to_file(SilverMenus.PRINCIPAL)


# Para Ale: todo juego tiene una pantalla de inicio. Mi mejor inicio fuiste tú. Isra.
