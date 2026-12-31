shader_type canvas_item;
// Fondo del panel: la lamina de metal.
#include "metal.gdshaderinc"

void fragment() {
	COLOR = vec4(metal(UV * u_panel, 1.0), 1.0);
}
