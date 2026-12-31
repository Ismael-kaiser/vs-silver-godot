shader_type canvas_item;
// Cielo de noche para el intermedio de Black Humor: luna llena, estrellas y capas de nubes que pasan.
// Para Ale: la luna me cae bien porque tambien te ve a ti. Isra.
uniform float u_ver = 0.0;
uniform float u_tiempo = 0.0;
uniform float u_proporcion = 1.7;
uniform vec2 u_luna = vec2(0.56, 0.36);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

float nubes(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * ruido(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 p = vec2(UV.x * u_proporcion, UV.y);
	vec3 cielo = mix(vec3(0.04, 0.05, 0.09), vec3(0.20, 0.22, 0.30), smoothstep(0.1, 0.85, UV.y));
	vec2 g = p * 150.0;
	float estrella = step(0.993, azar(floor(g))) * smoothstep(0.45, 0.0, length(fract(g) - 0.5));
	cielo += estrella * (0.55 + 0.45 * sin(u_tiempo * 2.2 + azar(floor(g)) * 40.0)) * (1.0 - UV.y);
	vec2 l = vec2(u_luna.x * u_proporcion, u_luna.y);
	float dl = length(p - l);
	cielo += exp(-dl * 6.5) * 0.6;
	vec3 cara = vec3(0.94, 0.95, 0.99) - ruido(p * 30.0) * 0.16 - ruido(p * 11.0) * 0.10;
	cielo = mix(cielo, cara, smoothstep(0.086, 0.081, dl));
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		vec2 q = p * (2.2 + n * 1.3) + vec2(u_tiempo * (0.020 + n * 0.022) + n * 5.0, n * 3.0);
		float altura = 0.50 + n * 0.14;
		float capa = smoothstep(0.50, 0.78, nubes(q) + (UV.y - altura) * 1.25);
		vec3 tono = mix(vec3(0.30, 0.32, 0.40), vec3(0.68, 0.70, 0.78), n * 0.42) + exp(-dl * 3.0) * 0.18;
		cielo = mix(cielo, tono, capa);
	}
	COLOR = vec4(cielo, u_ver);
}
