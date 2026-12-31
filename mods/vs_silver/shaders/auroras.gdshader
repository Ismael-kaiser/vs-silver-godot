shader_type canvas_item;
// Auroras del Welcome. Se dibujan chicas (512x256) y el cielo 3D las estira: son suaves y asi casi no cuestan.
// UV.x = hacia donde se mira (150 grados), UV.y = altura (0 arriba a 70 grados, 1 en el horizonte).
uniform float u_tiempo = 0.0;
uniform float u_pulso = 0.0;
uniform float u_brillo = 1.0;
uniform int u_pasos = 26;
float azar(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}
// Cortina: el filo de un ruido torcido, visto desde arriba. Los pliegues finos son los que dan los rayos verticales.
float cortina(vec2 p, float t) {
	p += (vec2(ruido(p * 0.50 + t * 0.09), ruido(p * 0.50 + 7.3 - t * 0.07)) - 0.5) * 3.4;
	float a = 1.0 - abs(ruido(p * vec2(0.34, 0.90) + vec2(t * 0.04, 3.1)) * 2.0 - 1.0);
	float b = 1.0 - abs(ruido(p * vec2(0.62, 1.30) + vec2(9.0, -t * 0.05)) * 2.0 - 1.0);
	float pliegue = 0.18 + 1.25 * pow(ruido(p * vec2(5.5, 1.2) + t * 0.30), 2.0);
	return (pow(a, 24.0) * 1.9 + 0.7 * pow(b, 34.0)) * pliegue;
}
void fragment() {
	float az = radians(mix(-75.0, 75.0, UV.x));
	float el = radians(mix(70.0, 0.0, UV.y)) + 0.035;
	vec3 dir = vec3(sin(az) * cos(el), sin(el), cos(az) * cos(el));
	vec3 suma = vec3(0.0);
	float pasos = float(u_pasos);
	float baila = azar(FRAGCOORD.xy);
	for (int i = 0; i < u_pasos; i++) {
		float k = (float(i) + baila) / pasos;
		float alto = 0.80 + 1.05 * pow(k, 1.3);
		vec2 p = dir.xz * (alto / (dir.y * 1.9 + 0.32));
		vec3 bajo = mix(vec3(0.02, 1.00, 0.50), vec3(0.02, 0.62, 1.0), smoothstep(0.08, 0.50, k));
		vec3 tono = mix(bajo, vec3(0.78, 0.10, 1.0), smoothstep(0.32, 0.85, k));
		suma += tono * cortina(p * 1.45, u_tiempo) * exp(-k * 2.1) * smoothstep(0.0, 0.10, k);
	}
	suma = max(vec3(0.0), suma * 15.0 * u_brillo / pasos - 0.05) * (1.0 + 0.22 * u_pulso);
	suma *= smoothstep(0.0, 0.22, el) * smoothstep(1.20, 0.62, el);
	COLOR = vec4(sqrt(suma / 3.0), 1.0);
}
// Para Ale: si el cielo se pinta de colores, es porque pense en ti. Isra.
