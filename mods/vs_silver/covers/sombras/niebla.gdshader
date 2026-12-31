shader_type canvas_item;
render_mode unshaded;
// Niebla de atras de los personajes: ademas de taparlo, tuerce un poco lo que hay detras (ventanas, faroles,
// haces de luz), como la luz cuando atraviesa bruma.
#include "niebla.gdshaderinc"
uniform sampler2D u_pantalla : hint_screen_texture, filter_linear;
uniform float u_distorsion = 0.006;

void fragment() {
	vec2 w = remolino(UV);
	float d = bruma(UV, w);
	float luz = luz_en(UV);
	vec3 fondo = texture(u_pantalla, SCREEN_UV + w * u_distorsion * d * (1.0 + 2.0 * luz)).rgb;
	COLOR = vec4(mix(fondo, color_bruma(luz), d * 0.55), 1.0);
}
