shader_type canvas_item;
render_mode unshaded;
// Niebla de enfrente: una capa baja que pasa por delante de los pies.
#include "niebla.gdshaderinc"

void fragment() {
	float d = bruma(UV, remolino(UV));
	COLOR = vec4(color_bruma(luz_en(UV)), d * 0.5);
}
