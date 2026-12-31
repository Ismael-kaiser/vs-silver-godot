shader_type canvas_item;
render_mode blend_add;
// Un resplandor ya dibujado en varias fases: aqui se funden dos en una sola pieza que se suma a lo de atras
// (antes eran dos piezas grandes encimadas, una por fase).
uniform sampler2D u_a : filter_linear, repeat_disable;
uniform sampler2D u_b : filter_linear, repeat_disable;
uniform float u_mezcla = 0.0;
varying vec4 tinte;

void vertex() {
	tinte = COLOR;
}

void fragment() {
	vec4 c = mix(texture(u_a, UV), texture(u_b, UV), u_mezcla);
	COLOR = vec4(c.rgb * tinte.rgb, c.a * tinte.a);
}
