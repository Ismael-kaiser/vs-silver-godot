shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Agua quieta de la presentacion: deja ver lo reflejado (las copias al reves que hay debajo) y lleva un aro
// de luz que se abre desde quien se acaba de encender.
uniform vec3 u_onda = vec3(0.0, 0.0, 2.0);
uniform float u_fuerza = 1.0;
uniform float u_tiempo = 0.0;
varying vec3 v_mundo;
float azar(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ruido(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { v_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = v_mundo.xz;
	float roza = 1.0 - abs(normalize(CAMERA_POSITION_WORLD - v_mundo).y);
	float charco = smoothstep(0.30, 0.75, ruido(p * 0.55) * 0.7 + ruido(p * 1.9 + u_tiempo * 0.04) * 0.3);
	float deja = mix(0.22, 0.55, charco) * mix(0.55, 1.5, pow(roza, 5.0));
	float r = length(p - u_onda.xy);
	float k = clamp(u_onda.z, 0.0, 1.0);
	float vivo = step(u_onda.z, 1.5) * u_fuerza;
	float aro = exp(-pow((r - k * 9.0 - 0.5) * 3.0, 2.0)) * (1.0 - k) * (1.0 - k) * vivo;
	float pie = exp(-r * r * 0.20) * 0.05 * vivo;
	ALBEDO = vec3(0.0003, 0.0010, 0.0030) + vec3(0.03, 0.52, 1.0) * (aro * 0.55 + pie);
	ALPHA = clamp(1.0 - deja + aro * 0.1, 0.0, 1.0);
}
