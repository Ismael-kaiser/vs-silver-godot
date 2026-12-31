class_name SilverGama
## Detecta la gama del dispositivo la primera vez que abre el juego y deja puestos los ajustes que le convienen.
## Solo pone lo que el jugador no haya elegido ya; despues todo se cambia en Configuracion.
##
## Motor grafico (lo decide Godot al arrancar, con caida automatica):
##   Mac: Metal.  PC y telefonos con Vulkan: Vulkan.  Sin Vulkan: OpenGL.
## Telefono de gama baja: ademas arranca con OpenGL (modo gama baja) desde la siguiente vez que se abra.

enum {BAJA, MEDIA, ALTA}
const NOMBRES_ES: Array[String] = ["BAJA", "MEDIA", "ALTA"]
const NOMBRES_EN: Array[String] = ["LOW-END", "MID-RANGE", "HIGH-END"]

## Tarjetas de video que se quedan cortas para los efectos del mod, y las que van sobradas.
const DEBILES: Array[String] = ["powervr", "mali-4", "mali-t", "mali-g31", "mali-g51", "mali-g52", "adreno (tm) 3", "adreno (tm) 4", "adreno (tm) 5", "adreno (tm) 61", "intel(r) hd", "intel hd"]
const FUERTES: Array[String] = ["adreno (tm) 7", "adreno (tm) 8", "mali-g77", "mali-g78", "mali-g610", "mali-g615", "mali-g620", "mali-g710", "mali-g715", "mali-g720", "mali-g725", "immortalis", "xclipse", "apple", "nvidia", "geforce", "radeon rx", "arc("]


static func detectar() -> int:
	var gigas := float(OS.get_memory_info().get("physical", 0)) / 1073741824.0
	return clasificar(gigas, OS.get_processor_count(), RenderingServer.get_video_adapter_name(), OS.has_feature("mobile"))


## `gigas` es la memoria real (un telefono «de 8 GB» informa unos 7.4). Con 0 no se sabe y no cuenta.
static func clasificar(gigas: float, nucleos: int, tarjeta: String, movil: bool) -> int:
	var t := tarjeta.to_lower()
	var debil := DEBILES.any(func(n: String) -> bool: return t.contains(n))
	var fuerte := not debil and FUERTES.any(func(n: String) -> bool: return t.contains(n))
	var poca := gigas > 0.0 and gigas < (4.5 if movil else 5.0)
	if debil or poca or nucleos <= (4 if movil else 2):
		return BAJA
	if fuerte and (gigas <= 0.0 or gigas >= 7.0):
		return ALTA
	return MEDIA


## Enciende o apaga el modo gama baja: con el archivo presente, el juego arranca con OpenGL.
static func poner_opengl(si: bool) -> void:
	if si:
		var f := FileAccess.open("user://motor.cfg", FileAccess.WRITE)
		f.store_string("[rendering]\n\nrenderer/rendering_method=\"gl_compatibility\"\nrenderer/rendering_method.mobile=\"gl_compatibility\"\n")
		f.close()
	elif FileAccess.file_exists("user://motor.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://motor.cfg"))


## Primer arranque: guarda la gama y los ajustes que le tocan. En las pruebas solo informa.
static func aplicar(arbol: SceneTree) -> void:
	var datos := SilverMenus.datos()
	var prueba := SilverMenus.args().has("--bot") or SilverMenus.args().has("--foto") or SilverMenus.args().has("--movil")
	if prueba or datos.has_section_key("opciones", "gama"):
		if SilverMenus.args().has("--bot"):
			print("GAMA ", NOMBRES_ES[detectar()], " (", RenderingServer.get_video_adapter_name(), ", ", OS.get_processor_count(), " nucleos)")
		return
	var gama := detectar()
	SilverMenus.guardar("opciones", "gama", gama)
	var movil := OS.has_feature("mobile")
	if movil and gama == ALTA:
		if not datos.has_section_key("opciones", "efectos_ligeros"):
			SilverMenus.guardar("opciones", "efectos_ligeros", false)
	elif gama == BAJA:
		if not datos.has_section_key("opciones", "efectos_ligeros"):
			SilverMenus.guardar("opciones", "efectos_ligeros", true)
		if movil:
			if not datos.has_section_key("opciones", "calidad_movil"):
				SilverMenus.guardar("opciones", "calidad_movil", 3)
			poner_opengl(true)
	var es := SilverMenus.es()
	var detalle := ""
	if movil and gama == BAJA:
		detalle = "Modo gama baja puesto: se aplica al reabrir el juego" if es else "Low-end mode set: applies when you reopen the game"
	else:
		detalle = "Ajustes puestos para tu equipo" if es else "Settings chosen for your device"
	SilverAviso.mostrar(arbol, ("GAMA " + NOMBRES_ES[gama]) if es else (NOMBRES_EN[gama] + " DEVICE"), detalle, true)
