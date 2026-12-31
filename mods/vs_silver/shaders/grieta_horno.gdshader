shader_type canvas_item;
render_mode blend_disabled;
// Modo fijo (telefono): dibuja UNA vez la forma de la grieta que parte la pantalla (gravedad de Spatial Power) y la
// guarda como distancias. Es la misma cuenta que pinta_grieta de luz.gdshader (si cambia alla, cambiar aqui), con la
// grieta abierta del todo y sin golpe.
// Sale: rojo = distancia fina a la orilla, verde = distancia larga (para el halo), azul = de que lado queda,
// alfa = si lo mas cercano es una rama (las ramas no se ensanchan con el golpe).
uniform float u_aspecto = 1.7778;
uniform vec2 u_franja = vec2(0.26, 0.48);

float azar_grieta(float n) { return fract(sin(n * 78.233) * 4375.85); }
float quiebre(float y, float pasos, float semilla) {
	float i = floor(y * pasos);
	return mix(azar_grieta(i + semilla), azar_grieta(i + 1.0 + semilla), fract(y * pasos)) - 0.5;
}
float borde_grieta(float y) {
	return 0.5 + (0.5 - y) * 0.10 + quiebre(y, 5.0, 3.0) * 0.056 + quiebre(y, 13.0, 41.0) * 0.020 + quiebre(y, 37.0, 77.0) * 0.006;
}
float a_tramo(vec2 p, vec2 a, vec2 b, out float k) {
	vec2 ab = b - a;
	k = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * k);
}

void fragment() {
	vec2 p = vec2(u_franja.x + UV.x * u_franja.y, UV.y);
	vec2 q = vec2(p.x * u_aspecto, p.y);
	float d = (p.x - borde_grieta(p.y)) * u_aspecto;
	float abre = 0.0125 + 0.0330 * max(0.0, quiebre(p.y, 21.0, d > 0.0 ? 11.0 : 58.0) + 0.18);
	float tronco = abs(d) - abre;
	float ramas = 9.0;
	for (int n = 0; n < 9; n++) {
		float k = float(n);
		float y0 = (k + 0.2 + 0.6 * azar_grieta(k + 60.0)) / 9.0;
		float hacia = (n % 2 == 0) ? 1.0 : -1.0;
		if (d * hacia < -0.02 || abs(p.y - y0) > 0.32) continue;
		float largo = 0.85 + 1.1 * azar_grieta(k + 9.0);
		vec2 a = vec2(borde_grieta(y0) * u_aspecto, y0);
		vec2 b = a + vec2(hacia * 0.045, (azar_grieta(k + 20.0) - 0.5) * 0.07) * largo;
		vec2 c = b + vec2(hacia * 0.040, (azar_grieta(k + 31.0) - 0.5) * 0.10) * largo;
		vec2 e = b + vec2(hacia * 0.018, (azar_grieta(k + 47.0) - 0.5) * 0.16) * largo;
		float k1;
		float k2;
		float k3;
		float g = 0.0115;
		float d1 = a_tramo(q, a, b, k1) - g * mix(1.0, 0.55, k1);
		float d2 = a_tramo(q, b, c, k2) - g * mix(0.55, 0.0, k2);
		float d3 = a_tramo(q, b, e, k3) - g * mix(0.45, 0.0, k3);
		ramas = min(ramas, min(d1, min(d2, d3)));
	}
	float cerca = min(tronco, ramas);
	COLOR = vec4(clamp((cerca + 0.0125) / 0.05, 0.0, 1.0), sqrt(clamp(max(cerca, 0.0) / 0.25, 0.0, 1.0)), step(0.0, d), step(ramas, tronco));
}

// Para Ale: ni una grieta nos separa. Isra.
