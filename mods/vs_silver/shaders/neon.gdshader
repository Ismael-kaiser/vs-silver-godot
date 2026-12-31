shader_type canvas_item;
render_mode blend_add;
// Tubo de neon: el rojo de la imagen es el tubo y el verde su resplandor.
uniform float u_luz = 0.0;
uniform vec3 u_tono = vec3(0.16, 0.62, 1.0);
void fragment() {
	vec4 n = texture(TEXTURE, UV);
	float apagado = n.r * 0.10;
	COLOR = vec4(u_tono * (n.g * 1.15 * u_luz + apagado) + mix(u_tono, vec3(1.0), 0.82) * n.r * u_luz, 1.0);
}
