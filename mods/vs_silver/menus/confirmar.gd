extends CanvasLayer
## Al elegir en un menu: destello, un asomo de negativo, acercamiento hacia el punto elegido y fundido a negro
## (port de arrancarConfirmacion/moverConfirmacion). Lee la pantalla ya dibujada.

var filtro: ColorRect
var m: ShaderMaterial
var tiempo: float = -1.0
var fuerte: bool = false


func _ready() -> void:
	layer = 50
	filtro = ColorRect.new()
	filtro.size = Vector2(1280.0, 720.0)
	filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m = ShaderMaterial.new()
	m.shader = load("res://mods/vs_silver/shaders/menu_confirmar.gdshader")
	filtro.material = m
	filtro.visible = false
	add_child(filtro)


## centro en partes de la pantalla (0 a 1). «a_fondo» es la version completa del Free Play; la del menu es sutil.
func arrancar(centro: Vector2, a_fondo: bool) -> void:
	fuerte = a_fondo
	tiempo = 0.0
	m.set_shader_parameter(&"uCentro", centro)
	filtro.visible = true


static func _qio(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return 2.0 * k * k if k < 0.5 else 1.0 - 2.0 * (1.0 - k) * (1.0 - k)


func _process(delta: float) -> void:
	if tiempo < 0.0:
		return
	tiempo += delta
	var fase := tiempo - (0.57 if fuerte else 0.0)
	if fase < 0.0:
		return
	var destello := maxf(0.0, 1.0 - absf(fase - 0.13) / 0.13)
	var negativo := _qio((fase - 0.22) / 0.09) * (1.0 - _qio((fase - 0.37) / 0.11))
	var zoom := _qio((fase - 0.30) / 0.29)
	var negro := _qio((fase - 0.52) / 0.24)
	var fuerza := 1.0 if SaveData.get_save_value(&"core", "flashing_lights") else 0.24
	var suave := 1.0 if fuerte else 0.3
	m.set_shader_parameter(&"uFlash", destello * fuerza * suave)
	m.set_shader_parameter(&"uNegativo", negativo * fuerza * suave * 0.7)
	m.set_shader_parameter(&"uZoom", zoom * fuerza * (1.0 if fuerte else 0.5))
	m.set_shader_parameter(&"uNegro", negro)
