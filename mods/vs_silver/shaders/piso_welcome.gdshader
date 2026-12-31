shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Piso mojado del Welcome: deja ver lo reflejado (hay una copia al reves debajo) mas mientras mas de lado se mira.
uniform float u_pulso = 0.0;
uniform float u_tiempo = 0.0;
varying vec3 v_mundo;
float azar(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ruido(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { v_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = v_mundo.xz;
	float roza = 1.0 - abs(normalize(CAMERA_POSITION_WORLD - v_mundo).y);
	float charco = smoothstep(0.35, 0.72, ruido(p * 0.55) * 0.7 + ruido(p * 1.9) * 0.3);
	float deja = mix(0.10, 0.42, charco) * mix(0.35, 1.5, pow(roza, 5.0)) + 0.16 * exp(-abs(length(p - vec2(2.75, 0.0)) - 0.5) * 0.9);
	// Aro de luz que sale de las bocinas con el ritmo.
	float r = length(p - vec2(2.75, 0.0));
	float aro = exp(-pow((r - (1.0 - u_pulso) * 5.0 - 1.0) * 5.0, 2.0)) * u_pulso * u_pulso;
	// Charco de luz de neon alrededor de las bocinas: celeste de un lado, magenta del otro.
	vec3 neon = mix(vec3(0.10, 0.85, 1.0), vec3(1.0, 0.12, 0.78), smoothstep(-1.3, 1.3, p.x - 2.75));
	float charco_luz = exp(-r * r * 0.30) * (0.045 + 0.04 * u_pulso);
	// Lampara tenue de frente (del lado de la camara): un ovalo calido en el piso delante de las bocinas.
	vec2 q = (p - vec2(2.75, 1.9)) * vec2(0.42, 0.55);
	float lampara = exp(-dot(q, q) * 1.6) * 0.030;
	vec3 total = vec3(0.0002, 0.0006, 0.0018) + vec3(0.18, 0.75, 1.0) * aro * 0.30 + neon * charco_luz + vec3(1.0, 0.88, 0.70) * lampara;
	ALBEDO = total;
	ALPHA = clamp(1.0 - deja + aro * 0.05, 0.0, 1.0);
}
