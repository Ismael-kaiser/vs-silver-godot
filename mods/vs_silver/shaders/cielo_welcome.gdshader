shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Cielo del Welcome: noche cerrada, estrellas y auroras apenas encendidas, mas oscuro hacia las orillas. Debajo del horizonte se repite al reves, asi el piso lo refleja.
uniform sampler2D u_auroras : filter_linear, repeat_disable;
uniform float u_tiempo = 0.0;
uniform float u_noche = 0.09;
varying vec3 v_dir;
float azar(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex() { v_dir = VERTEX; }
void fragment() {
	vec3 d = normalize(v_dir);
	float el = asin(clamp(abs(d.y), 0.0, 1.0));
	float az = atan(d.x, -d.z);
	vec3 noche = vec3(0.0);
	noche += vec3(0.002, 0.018, 0.045) * exp(-el * 16.0);
	vec2 uv = vec2(degrees(az) / 150.0 + 0.5, 1.0 - degrees(el) / 70.0);
	// Promedio de vecinos: quita el grano del dibujo chico.
	vec2 paso = 1.5 / vec2(textureSize(u_auroras, 0));
	vec3 aurora = texture(u_auroras, uv).rgb * 0.2;
	for (int i = 0; i < 8; i++) {
		float giro = float(i) * 0.7854;
		aurora += texture(u_auroras, uv + vec2(cos(giro), sin(giro)) * paso * (i % 2 == 0 ? 1.0 : 2.0)).rgb * 0.1;
	}
	aurora *= aurora * 3.0;
	float dentro = smoothstep(0.0, 0.06, uv.x) * smoothstep(1.0, 0.94, uv.x);
	vec2 g = vec2(az * cos(el), el) * 58.0;
	vec2 c = floor(g);
	float r = azar(c);
	vec2 q = fract(g) - vec2(0.25 + 0.5 * azar(c + 3.7), 0.25 + 0.5 * azar(c + 9.1));
	float brilla = step(0.70, r) * smoothstep(0.045 + 0.075 * pow(fract(r * 57.0), 4.0), 0.0, length(q)) * (0.35 + 0.95 * fract(r * 23.0)) * (0.55 + 0.45 * sin(u_tiempo * (1.0 + 3.0 * fract(r * 91.0)) + r * 60.0));
	vec3 total = noche + vec3(0.75, 0.88, 1.0) * brilla * smoothstep(0.0, 0.10, el) * (1.0 - min(0.6, dot(aurora, vec3(0.3)))) + aurora * dentro;
	// Oscuridad: las auroras quedan tenues y la pantalla se cierra hacia las esquinas.
	vec2 centro = SCREEN_UV - vec2(0.5, 0.46);
	float cierra = smoothstep(0.78, 0.22, length(centro * vec2(1.0, 1.25)));
	total = noche + vec3(0.75, 0.88, 1.0) * brilla * smoothstep(0.0, 0.10, el) * 0.8 + aurora * dentro * u_noche * mix(0.35, 1.0, cierra);
	ALBEDO = total;
}
