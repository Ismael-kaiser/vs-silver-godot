shader_type canvas_item;
render_mode blend_premul_alpha;
// Acabado de cine de la intro, encima de todo: grano de pelicula, esquinas apagadas, destello alargado de lente
// en la luz y polvo de lente que solo se ve donde hay brillo.
uniform sampler2D u_lente : filter_linear;
uniform float u_tiempo = 0.0;
uniform vec2 u_foco = vec2(0.5, 0.5);
uniform float u_brillo = 0.0;
uniform vec3 u_tono = vec3(0.35, 0.60, 1.0);
uniform float u_grano = 0.07;
uniform float u_aspecto = 1.7778;
float azar(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	vec2 p = UV - u_foco;
	// Destello alargado, como el de un lente de cine.
	float raya = exp(-p.y * p.y * 2600.0) * exp(-abs(p.x) * 2.2) + 0.35 * exp(-p.y * p.y * 220.0) * exp(-abs(p.x) * 4.0);
	vec3 luz = (u_tono * 1.1 + 0.25) * raya * u_brillo * 0.55;
	// Polvo del lente: se enciende cerca de la luz.
	float cerca = exp(-dot(p * vec2(u_aspecto, 1.0), p * vec2(u_aspecto, 1.0)) * 2.4);
	luz += texture(u_lente, UV).rgb * (u_tono * 0.6 + 0.4) * u_brillo * (0.9 + 2.6 * cerca);
	// Grano: cambia 24 veces por segundo.
	float cuadro = floor(u_tiempo * 24.0);
	float g = azar(floor(UV * vec2(640.0 * u_aspecto / 1.7778, 360.0)) + cuadro * 7.13) - 0.5;
	luz += vec3(max(g, 0.0)) * u_grano;
	float oscuro = max(-g, 0.0) * u_grano;
	// Esquinas apagadas.
	vec2 q = (UV - 0.5) * vec2(1.0, 0.82);
	oscuro += smoothstep(0.30, 0.78, length(q)) * 0.62;
	COLOR = vec4(luz, clamp(oscuro, 0.0, 1.0));
}
