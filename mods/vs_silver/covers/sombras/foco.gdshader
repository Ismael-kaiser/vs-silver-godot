shader_type canvas_item;
render_mode blend_add, unshaded;
// Reflector: un cono de luz que baja hasta el piso, con su charco de luz.
// Para Ale: donde tu estas, ahi apunta mi reflector. Isra.
uniform vec2 u_arriba = vec2(0.5, 0.0);
uniform vec2 u_abajo = vec2(0.5, 0.7);
uniform float u_ancho_arriba = 0.02;
uniform float u_ancho_abajo = 0.15;
uniform float u_fuerza = 0.0;
uniform vec3 u_color = vec3(1.0, 0.93, 0.8);
uniform float u_proporcion = 1.7;
uniform float u_tiempo = 0.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float t = clamp((UV.y - u_arriba.y) / max(0.001, u_abajo.y - u_arriba.y), 0.0, 1.0);
	float centro = mix(u_arriba.x, u_abajo.x, t);
	float ancho = mix(u_ancho_arriba, u_ancho_abajo, t);
	float dentro = smoothstep(ancho, ancho * 0.7, abs(UV.x - centro));
	dentro *= step(u_arriba.y, UV.y) * (1.0 - smoothstep(u_abajo.y - 0.004, u_abajo.y + 0.02, UV.y));
	float haz = dentro * (0.16 + 0.12 * (1.0 - t));
	vec2 d = (UV - u_abajo) / vec2(u_ancho_abajo * 1.04, u_ancho_abajo * 0.17 * u_proporcion);
	float charco = smoothstep(1.0, 0.2, length(d)) * 0.38;
	COLOR = vec4(u_color, (haz + charco) * u_fuerza);
}
