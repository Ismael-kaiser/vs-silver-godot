class_name SilverFijo
## Efectos fijos (telefono y «Efectos ligeros»; pedido del usuario): lo que un sombreador calculaba en cada
## cuadro se dibuja una sola vez en un lienzo y despues se muestra como una imagen comun. En la computadora,
## con los efectos normales, nada de esto se usa.


## Deja fija la imagen de un Sprite2D que lleva sombreador. El lienzo mide lo mismo que su imagen, asi que el
## tamano y el recorte del sprite no cambian. Devuelve el lienzo: para dibujarlo otra vez (cambio la luz) basta
## con ponerle render_target_update_mode = UPDATE_ONCE.
static func sprite(s: Sprite2D, donde: Node) -> SubViewport:
	var lienzo := SubViewport.new()
	lienzo.size = Vector2i(s.texture.get_size())
	lienzo.transparent_bg = true
	lienzo.disable_3d = true
	lienzo.render_target_update_mode = SubViewport.UPDATE_ONCE
	donde.add_child(lienzo)
	var copia := Sprite2D.new()
	copia.texture = s.texture
	copia.centered = false
	copia.region_enabled = s.region_enabled
	copia.region_rect = s.region_rect
	if s.region_enabled:
		copia.position = s.region_rect.position
	copia.material = s.material
	copia.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lienzo.add_child(copia)
	s.texture = lienzo.get_texture()
	s.material = null
	# El lienzo no trae versiones reducidas: se lee con filtro suave normal.
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return lienzo


## Dibuja una sola vez un sombreador que no necesita imagen (un resplandor, por ejemplo) y devuelve la imagen.
static func pieza(material: Material, medida: Vector2i, donde: Node) -> Texture2D:
	var lienzo := SubViewport.new()
	lienzo.size = medida
	lienzo.transparent_bg = true
	lienzo.disable_3d = true
	lienzo.render_target_update_mode = SubViewport.UPDATE_ONCE
	donde.add_child(lienzo)
	var imagen := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	imagen.fill(Color.WHITE)
	var cuadro := Sprite2D.new()
	cuadro.texture = ImageTexture.create_from_image(imagen)
	cuadro.centered = false
	cuadro.scale = Vector2(medida)
	cuadro.material = material
	lienzo.add_child(cuadro)
	return lienzo.get_texture()


## Pasa a un lienzo chico una pieza que lleva un sombreador de luz suave (una llama, un resplandor): el sombreador
## se calcula en pocos pixeles y la pieza muestra esa imagen agrandada. Solo sirve si el sombreador usa UV y sus
## propios datos (no la pantalla) y entrega el color ya multiplicado por su transparencia.
static func en_bajo(pieza: Sprite2D, medida: Vector2i, donde: Node) -> SubViewport:
	var mundo: Vector2 = pieza.scale * pieza.texture.get_size()
	var lienzo := SubViewport.new()
	lienzo.size = medida
	lienzo.transparent_bg = true
	lienzo.disable_3d = true
	lienzo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	donde.add_child(lienzo)
	var dentro := Sprite2D.new()
	dentro.texture = pieza.texture
	dentro.centered = false
	dentro.scale = Vector2(medida) / pieza.texture.get_size()
	dentro.material = pieza.material
	lienzo.add_child(dentro)
	pieza.texture = lienzo.get_texture()
	pieza.scale = mundo / Vector2(medida)
	var ya_multiplicado := CanvasItemMaterial.new()
	ya_multiplicado.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	pieza.material = ya_multiplicado
	pieza.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pieza.set_meta(&"lienzo", lienzo)
	return lienzo


## El lienzo chico de una pieza solo se dibuja mientras la pieza se ve.
static func seguir(pieza: Sprite2D) -> void:
	if pieza == null or not pieza.has_meta(&"lienzo"):
		return
	var lienzo: SubViewport = pieza.get_meta(&"lienzo")
	lienzo.render_target_update_mode = SubViewport.UPDATE_ALWAYS if pieza.is_visible_in_tree() else SubViewport.UPDATE_DISABLED


## Prepara de una vez todos los sombreadores del mod, al cargar la cancion: el telefono arma cada sombreador la
## primera vez que lo pinta, y eso daba un tiron (un cuadro de mas de 100 ms) justo cuando entraba un efecto o
## cambiaba el escenario. Aqui se pinta cada uno en un lienzo diminuto que nadie ve, mientras todavia se carga.
static func precalentar(donde: Node) -> void:
	var lienzo := SubViewport.new()
	lienzo.size = Vector2i(64, 64)
	lienzo.transparent_bg = true
	lienzo.disable_3d = true
	lienzo.render_target_update_mode = SubViewport.UPDATE_ONCE
	donde.add_child(lienzo)
	var imagen := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	imagen.fill(Color.WHITE)
	var blanco := ImageTexture.create_from_image(imagen)
	var k := 0
	for carpeta: String in ["res://mods/vs_silver/shaders/", "res://mods/vs_silver/hud/"]:
		for archivo: String in DirAccess.get_files_at(carpeta):
			if not archivo.ends_with(".gdshader"):
				continue
			var sombreador: Shader = load(carpeta + archivo)
			if sombreador == null or sombreador.get_mode() != Shader.MODE_CANVAS_ITEM:
				continue
			var pieza := Sprite2D.new()
			pieza.texture = blanco
			pieza.centered = false
			pieza.position = Vector2(2.0 * (k % 32), 2.0 * (k / 32))
			var m := ShaderMaterial.new()
			m.shader = sombreador
			pieza.material = m
			lienzo.add_child(pieza)
			k += 1
	# Dibujado una vez, el lienzo ya no hace falta.
	donde.get_tree().create_timer(1.5).timeout.connect(lienzo.queue_free)


# Para Ale: hay cosas que se quedan fijas para siempre. Lo que siento por ti es una. Isra.
