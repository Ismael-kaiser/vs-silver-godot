@tool
extends Node3D
## Escenario del Welcome: cielo negro con estrellas y auroras, piso que refleja, y el logo y Girlfriend en 2D adentro.
## Se arma en bienvenida.tscn: ahi se puede mover la camara, el logo, Girlfriend y las motas, y el juego lo respeta.
## En el editor el cielo se mueve; el baile, el vaiven y la llegada de la camara solo se ven jugando.
## Lo abre titulo.gd.

const LLEGADA := 3.4

@export_range(0.0, 3.0, 0.05) var brillo_auroras := 1.0
@export_range(0.0, 4.0, 0.05) var velocidad_auroras := 1.0
## Cuanto se mece la camara y cuanto sigue al raton.
@export_range(0.0, 3.0, 0.05) var vaiven := 1.0

var tiempo := 0.0
var llegada := 1.0
var pulso := 0.0
var se_va := -1.0
var raton := Vector2.ZERO
var ligero := false
var cuadros: Array
var hoja_gf: Dictionary
var reloj_gf := 0.0
## Hacia donde se mece Girlfriend, y cuanto lleva mecida.
var lado := 1.0
var mece := 0.0
var camara_en: Transform3D
var logo_en: Transform3D
var espejo: Node3D
var mallas: Array[MeshInstance3D] = []
var de_gf: Array[Material] = []

@onready var lienzo: SubViewport = $Auroras
@onready var camara: Camera3D = $Camara
@onready var logo: Node3D = $Logo
@onready var novia: MeshInstance3D = $Girlfriend


func _ready() -> void:
	hoja_gf = (load("res://mods/vs_silver/menus/titulo/gf_alta.json") as JSON).data
	cuadros = hoja_gf["saludo"]
	camara_en = camara.transform
	logo_en = logo.transform
	for n: Node in find_children("*", "MeshInstance3D"):
		mallas.push_back(n)
	de_gf.push_back(novia.material_override)
	_reflejar()
	if Engine.is_editor_hint():
		return
	ligero = SilverMenus.efectos_ligeros()
	if ligero:
		lienzo.size = Vector2i(256, 128)
		$Auroras/Hoja.size = Vector2(256.0, 128.0)
		($Auroras/Hoja.material as ShaderMaterial).set_shader_parameter(&"u_pasos", 40)
		($Luces.environment as Environment).glow_enabled = false
		$Motas.amount = 24
	_mover(0.0)


## El piso refleja con una copia al reves del logo y de Girlfriend (no se guarda en la escena).
func _reflejar() -> void:
	espejo = Node3D.new()
	espejo.scale = Vector3(1.0, -1.0, 1.0)
	add_child(espejo)
	for original: MeshInstance3D in [$Logo/Capa0, novia]:
		var copia := MeshInstance3D.new()
		copia.mesh = original.mesh
		copia.material_override = original.material_override.duplicate()
		copia.material_override.render_priority = -3
		copia.set_meta(&"de", original)
		espejo.add_child(copia)
		mallas.push_back(copia)
		if original == novia:
			de_gf.push_back(copia.material_override)


## Prende o apaga todo el lugar (mientras va la presentacion no se dibuja).
func mostrar(si: bool) -> void:
	visible = si
	camara.current = si
	lienzo.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED


func llegar() -> void:
	mostrar(true)
	llegada = 0.0


func entrar() -> void:
	se_va = 0.0
	reloj_gf = 0.0


func golpe(fuerte: bool, izquierda: bool) -> void:
	pulso = 1.0 if fuerte else 0.55
	if fuerte and se_va < 0.0:
		lado = -1.0 if izquierda else 1.0
		reloj_gf = 0.0


## Directo al dibujado, para que el editor no guarde estos cambios en la escena.
func _pon(m: Material, que: StringName, valor: Variant) -> void:
	RenderingServer.material_set_param(m.get_rid(), que, valor)


func _process(delta: float) -> void:
	if visible:
		_mover(delta)


func _mover(delta: float) -> void:
	tiempo += delta
	pulso *= exp(-delta * 3.6)
	var auroras := RenderingServer.viewport_get_texture(lienzo.get_viewport_rid())
	var hoja: Material = $Auroras/Hoja.material
	_pon(hoja, &"u_tiempo", tiempo * velocidad_auroras)
	_pon(hoja, &"u_brillo", brillo_auroras)
	_pon(hoja, &"u_pulso", pulso)
	for n: MeshInstance3D in mallas:
		_pon(n.material_override, &"u_auroras", auroras)
		_pon(n.material_override, &"u_tiempo", tiempo)
		_pon(n.material_override, &"u_pulso", pulso)
	if not Engine.is_editor_hint():
		_mover_camara(delta)
		_mover_logo()
		_bailar(delta)
	for copia: Node3D in espejo.get_children():
		copia.global_transform = Transform3D(Basis.FLIP_Y, Vector3.ZERO) * global_transform.affine_inverse() * copia.get_meta(&"de").global_transform


func _mover_camara(delta: float) -> void:
	# El raton empuja un poco la mirada; sola, la camara se mece.
	var donde := Vector2.ZERO
	if not Global.is_mobile:
		donde = (get_viewport().get_mouse_position() / get_viewport().get_visible_rect().size * 2.0 - Vector2.ONE).clampf(-1.0, 1.0)
	raton = raton.lerp(donde, minf(1.0, delta * 2.2))
	var fin_mira := camara_en.origin - camara_en.basis.z * 7.6
	var lugar := camara_en.origin + vaiven * Vector3(sin(tiempo * 0.31) * 0.42 + raton.x * 0.75, sin(tiempo * 0.43) * 0.08 - raton.y * 0.28, cos(tiempo * 0.23) * 0.16)
	llegada = minf(1.0, llegada + delta / LLEGADA)
	lugar = (camara_en.origin + Vector3(0.0, 5.0, 7.4)).lerp(lugar, 1.0 - pow(1.0 - llegada, 3.0))
	var mira := (fin_mira + Vector3(0.0, 13.0, 0.0)).lerp(fin_mira, 1.0 - pow(1.0 - llegada, 2.2))
	camara.fov = 45.0 - 0.5 * pulso
	if se_va >= 0.0:
		# Al aceptar pasa entre el logo y Girlfriend y sube a las auroras.
		se_va += delta
		var k := smoothstep(0.0, 1.15, se_va)
		lugar = lugar.lerp(Vector3(0.35, 2.5, 0.6), k)
		mira = mira.lerp(Vector3(0.0, 12.0, -14.0), k)
		camara.fov = 45.0 + 22.0 * k
	camara.look_at_from_position(lugar, mira)


## El logo flota y late; llega girando desde un lado.
func _mover_logo() -> void:
	var entra := 1.0 - pow(1.0 - clampf((llegada - 0.12) / 0.55, 0.0, 1.0), 4.0)
	logo.transform = logo_en
	logo.position += Vector3(-(1.0 - entra) * 1.5, sin(tiempo * 0.9) * 0.05, 0.0)
	logo.rotation += Vector3(0.02 * sin(tiempo * 0.7), 0.05 * sin(tiempo * 0.5) + (1.0 - entra) * 1.1, 0.0)
	logo.scale *= 1.0 + 0.030 * pulso


func _bailar(delta: float) -> void:
	reloj_gf += delta
	mece = lerpf(mece, lado, 1.0 - exp(-delta * 6.5))
	var toca: int = cuadros[mini(int(reloj_gf * 24.0), cuadros.size() - 1)]
	var columnas := int(hoja_gf["columnas"])
	var en_hoja := Vector2(toca % columnas, toca / columnas) * Vector2(hoja_gf["paso"][0], hoja_gf["paso"][1]) + Vector2(3.0, 3.0)
	for m: Material in de_gf:
		_pon(m, &"u_lugar", en_hoja)
		_pon(m, &"u_mece", mece)
		_pon(m, &"u_brinca", sin(minf(reloj_gf / 0.40, 1.0) * PI) - 0.5 * pulso)


# Para Ale: hice un cielo entero para que tuvieras donde brillar. Isra.
