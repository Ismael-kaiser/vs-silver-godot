shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Cielo de neon de la pantalla de carga: noche morada, horizonte encendido de rosa a celeste, auroras y estrellas.
uniform sampler2D u_auroras : filter_linear, repeat_disable;
uniform float u_tiempo = 0.0;
varying vec3 v_dir;
float azar(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex() { v_dir = VERTEX; }
void fragment() {
	vec3 d = normalize(v_dir);
	float el = asin(clamp(d.y, -1.0, 1.0));
	float arriba = max(el, 0.0);
	float az = atan(d.x, -d.z);
	vec3 col = mix(vec3(0.016, 0.002, 0.045), vec3(0.0, 0.0, 0.004), smoothstep(0.0, 0.6, arriba));
	// Horizonte encendido: va de rosa a celeste segun hacia donde se mire.
	vec3 neon = mix(vec3(1.0, 0.20, 0.78), vec3(0.18, 0.90, 1.0), 0.5 + 0.5 * sin(az * 1.4 + u_tiempo * 0.12));
	col += neon * (0.34 * exp(-arriba * 18.0) + 0.03 * exp(-arriba * 4.0));
	// Auroras de neon.
	vec2 uv = vec2(degrees(az) / 150.0 + 0.5, 1.0 - degrees(arriba) / 70.0);
	vec2 paso = 1.5 / vec2(textureSize(u_auroras, 0));
	vec3 a = texture(u_auroras, uv).rgb * 0.2;
	for (int i = 0; i < 8; i++) {
		float giro = float(i) * 0.7854;
		a += texture(u_auroras, uv + vec2(cos(giro), sin(giro)) * paso * (i % 2 == 0 ? 1.0 : 2.0)).rgb * 0.1;
	}
	float fuerza = dot(a, vec3(0.40, 0.45, 0.40));
	fuerza = min(fuerza * fuerza * 0.9, 0.42);
	vec3 tono = mix(vec3(0.12, 0.95, 1.0), vec3(1.0, 0.22, 0.85), smoothstep(0.20, 0.80, uv.x + 0.18 * sin(u_tiempo * 0.17 + uv.y * 3.0)));
	col += tono * fuerza * smoothstep(0.0, 0.06, uv.x) * smoothstep(1.0, 0.94, uv.x) * step(0.0, el);
	// Estrellas que titilan.
	vec2 g = vec2(az * cos(arriba), arriba) * 52.0;
	vec2 c = floor(g);
	float r = azar(c);
	vec2 q = fract(g) - vec2(0.25 + 0.5 * azar(c + 3.7), 0.25 + 0.5 * azar(c + 9.1));
	float brilla = step(0.72, r) * smoothstep(0.05 + 0.07 * pow(fract(r * 57.0), 4.0), 0.0, length(q)) * (0.35 + 0.9 * fract(r * 23.0)) * (0.55 + 0.45 * sin(u_tiempo * (1.0 + 3.0 * fract(r * 91.0)) + r * 60.0));
	col += vec3(0.85, 0.90, 1.0) * brilla * smoothstep(0.02, 0.14, el);
	// El 3D trabaja en luz lineal: sin esto los colores salen lavados.
	ALBEDO = pow(col, vec3(2.2));
}
// Para Ale: hasta mientras carga, pienso en ti. Isra.
