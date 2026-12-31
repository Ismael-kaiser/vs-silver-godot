shader_type canvas_item;
render_mode blend_add;
// Fuego del tablero de dificultad del Free Play: llamas que suben de las estrellas encendidas.
// u_lleno: hasta donde hay estrellas (0 a 1 del ancho). u_fuerza: que tan alto arde (0 = nada, 1 = lo maximo).
uniform float u_tiempo = 0.0;
uniform float u_lleno = 0.0;
uniform float u_fuerza = 0.0;
uniform vec3 u_color = vec3(1.0, 0.6, 0.2);
float azar(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float y = 1.0 - UV.y;
	float n = ruido(vec2(UV.x * 16.0, y * 3.0 - u_tiempo * 2.4)) * 0.6 + ruido(vec2(UV.x * 37.0, y * 7.0 - u_tiempo * 4.0)) * 0.4;
	float alto = (0.18 + 0.82 * u_fuerza) * (0.45 + 0.75 * n);
	float llama = smoothstep(alto, alto * 0.30, y) * step(0.001, u_fuerza);
	llama *= smoothstep(u_lleno + 0.015, u_lleno - 0.035, UV.x) * smoothstep(0.0, 0.035, UV.x);
	vec3 col = mix(u_color, vec3(1.0, 0.97, 0.85), smoothstep(0.55, 0.0, y / max(alto, 0.001)) * 0.7);
	COLOR = vec4(col * llama * (0.45 + 0.55 * u_fuerza), llama);
}
