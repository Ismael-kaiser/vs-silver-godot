class_name SilverLinea
## Linea de tiempo de VS Silver (pedido del usuario): camara y efectos animados a mano en el editor de Godot.
## Se anima en vista/linea_<cancion>.tscn (vista/linea.gd); al guardar esa escena se escribe
## songs/<cancion>/linea.tres, que es lo que se lee aqui. Se suma encima de los eventos de la cancion, y cada
## valor sale solo del segundo en que va: se puede saltar, pausar o reintentar. Sin puntos no toca nada.

## Pista: valor que no cambia nada.
const PISTAS := {
	"camara_x": 0.0, "camara_y": 0.0, "camara_acerca": 1.0, "camara_giro": 0.0,
	"flechas_x": 0.0, "flechas_y": 0.0,
	"oscuro": 0.0, "orillas": 0.0, "gris": 0.0, "distorsion": 0.0, "interfaz": 1.0,
	"vol_musica": 0.0, "vol_silver": 0.0, "vol_bf": 0.0,
}
## Estas las usa la mezcla (scripts/mezcla.gd), no la imagen.
const VOLUMENES: Array[String] = ["vol_musica", "vol_silver", "vol_bf"]

var guion: Node
var animacion: Animation
## Pista -> su numero dentro de la animacion.
var numeros: Dictionary = {}
## Lo que no pone el juego en cada cuadro: [como estaba antes, como lo dejo la linea].
var mio: Dictionary = {}


static func ruta(cancion: String) -> String:
	return "res://mods/vs_silver/songs/%s/linea.tres" % cancion


## Las pistas con puntos de una animacion.
static func leer(a: Animation) -> Dictionary:
	var r: Dictionary = {}
	for i: int in a.get_track_count():
		var nombre := String(a.track_get_path(i).get_concatenated_subnames())
		if PISTAS.has(nombre) and a.track_is_enabled(i) and a.track_get_key_count(i) > 0 and a.track_get_type(i) in [Animation.TYPE_VALUE, Animation.TYPE_BEZIER]:
			r[nombre] = i
	return r


func cargar(cancion: String) -> void:
	numeros = {}
	if not ResourceLoader.exists(ruta(cancion)):
		return
	animacion = load(ruta(cancion))
	numeros = leer(animacion)
	print("LINEA: %s usa su linea de tiempo %s" % [cancion, numeros.keys()])


func pista(nombre: String, segundo: float) -> float:
	if not numeros.has(nombre):
		return PISTAS[nombre]
	var i: int = numeros[nombre]
	if animacion.track_get_type(i) == Animation.TYPE_BEZIER:
		return animacion.bezier_track_interpolate(i, segundo)
	return float(animacion.value_track_interpolate(i, segundo))


func _sin_lo_mio(clave: StringName, ahora: float) -> float:
	return mio[clave][0] if mio.has(clave) and is_equal_approx(mio[clave][1], ahora) else ahora


func con_volumen() -> bool:
	return numeros.has("vol_musica") or numeros.has("vol_silver") or numeros.has("vol_bf")


## Cada cuadro, cuando el juego ya puso lo suyo.
func mover(segundo: float) -> void:
	var m: ShaderMaterial = guion.material_filtro
	if numeros.keys().all(func(n: String) -> bool: return n in VOLUMENES) or m == null or not is_instance_valid(guion.camera):
		return
	segundo = maxf(0.0, segundo)
	guion.camera.offset += Vector2(pista("camara_x", segundo), pista("camara_y", segundo))
	var giro: float = guion._valor(m, &"u_giro", 0.0) + deg_to_rad(pista("camara_giro", segundo))
	var ancho: float = guion.get_viewport().get_visible_rect().size.x / 720.0
	m.set_shader_parameter(&"u_giro", giro)
	# Lo justo para que al girar no asomen las esquinas.
	var acerca: float = guion._valor(m, &"u_acerca", 1.0) * pista("camara_acerca", segundo)
	m.set_shader_parameter(&"u_acerca", maxf(acerca, 1.005 * (absf(cos(giro)) + ancho * absf(sin(giro)))))
	m.set_shader_parameter(&"u_vineta", maxf(guion._valor(m, &"u_vineta", 0.0), pista("orillas", segundo)))
	m.set_shader_parameter(&"u_glitch", maxf(guion._valor(m, &"u_glitch", 0.0), pista("distorsion", segundo)))
	var gris := pista("gris", segundo)
	var mono: float = guion._valor(m, &"u_monocromo", 0.0)
	if gris > mono:
		# El gris de la linea no trae el tunel del viaje en blanco.
		if mono <= 0.0:
			m.set_shader_parameter(&"u_tunel", 0.0)
		m.set_shader_parameter(&"u_monocromo", gris)
		if guion.sin_color:
			guion.sin_color.visible = true
			(guion.sin_color.material as ShaderMaterial).set_shader_parameter(&"u_fuerza", gris)
	if numeros.has("oscuro"):
		var antes := _sin_lo_mio(&"oscuro", guion._valor(m, &"u_negro", 0.0))
		mio[&"oscuro"] = [antes, maxf(antes, pista("oscuro", segundo))]
		m.set_shader_parameter(&"u_negro", mio[&"oscuro"][1])
	if numeros.has("interfaz") and guion.hud is CanvasItem:
		var antes := _sin_lo_mio(&"interfaz", guion.hud.modulate.a)
		mio[&"interfaz"] = [antes, antes * pista("interfaz", segundo)]
		guion.hud.modulate.a = mio[&"interfaz"][1]
	var corre := Vector2(pista("flechas_x", segundo), pista("flechas_y", segundo))
	if corre != Vector2.ZERO:
		for lado: int in 2:
			var linea: Strumline2D = guion._linea(lado)
			if linea and guion.base_receptor[lado].size() >= 4:
				for r: Receptor2D in linea.receptors:
					r.position += corre
