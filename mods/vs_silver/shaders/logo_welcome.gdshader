shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Logo con grosor y sus colores originales. Las capas de atras son el canto (el mismo dibujo, oscuro) y por la de
// enfrente pasa un destello suave.
uniform sampler2D u_logo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float u_capa = 0.0;
uniform float u_tiempo = 0.0;
uniform float u_pulso = 0.0;
void fragment() {
	vec4 t = texture(u_logo, UV);
	vec3 c = t.rgb;
	if (u_capa > 0.0) {
		c *= mix(0.30, 0.05, u_capa);
	} else {
		float cruza = UV.x + UV.y * 0.35;
		float va = fract(u_tiempo * 0.15) * 3.4 - 0.7;
		float claro = smoothstep(0.15, 0.60, dot(t.rgb, vec3(0.333)));
		c += claro * exp(-pow((cruza - va) * 10.0, 2.0)) * 0.45;
		c *= 1.0 + 0.10 * u_pulso;
	}
	ALBEDO = c;
	ALPHA = smoothstep(0.45, 0.62, t.a);
}
