shader_type canvas_item;
// Sala de pruebas de los efectos que pidio Damon (referencia: opening «ONOGAMI» de Dragon Ball Super: Beerus).
// Fondos al estilo de un anime: formas de borde duro, pocos tonos planos y contornos de tinta, nada de manchas
// suaves. El tiempo llega ya «a doces» (12 cuadros por segundo) para que se mueva como dibujado a mano.
// Para Ale: ningun fondo de estos brilla tanto como tu. Isra.
uniform int u_modo = 0;
uniform int u_fase = 0;
uniform float u_tiempo = 0.0;
uniform vec3 u_croma = vec3(0.95, 0.08, 0.1);
uniform float u_mitad = 0.5;
uniform float u_piso = 0.76;
uniform float u_proporcion = 1.7778;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * ruido(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return v;
}

// Trozo de roca anguloso dentro de una rejilla: (cuanto tapa, 1 si es su cara clara, contorno de tinta).
vec3 roca(vec2 g, float semilla, float cuantas) {
	vec2 celda = floor(g);
	float r = azar(celda + semilla);
	vec2 f = fract(g) - 0.5 + (vec2(azar(celda + semilla + 3.1), azar(celda + semilla + 7.7)) - 0.5) * 0.4;
	float giro = r * 6.283;
	vec2 q = vec2(f.x * cos(giro) - f.y * sin(giro), f.x * sin(giro) + f.y * cos(giro));
	float forma = max(abs(q.x) * (0.8 + r), abs(q.y) * (1.6 - r)) + 0.35 * abs(q.x + q.y);
	float medida = 0.09 + 0.20 * azar(celda + semilla + 1.7);
	float hay = step(1.0 - cuantas, r);
	float tapa = step(forma, medida) * hay;
	float tinta = step(forma, medida + 0.022) * hay - tapa;
	return vec3(tapa, step(0.0, q.y - q.x * 0.6), tinta);
}

vec3 escombros(vec2 uv, float t) {
	vec2 p = vec2(uv.x * u_proporcion, uv.y);
	// Polvo en cuatro tonos planos.
	float a = fbm(p * 2.6 + vec2(-t * 0.15, t * 0.04));
	vec3 c = vec3(0.10, 0.08, 0.09);
	c = mix(c, vec3(0.24, 0.20, 0.21), step(0.40, a));
	c = mix(c, vec3(0.44, 0.36, 0.33), step(0.52, a));
	c = mix(c, vec3(0.80, 0.62, 0.36), step(0.66, a));
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		vec3 dato = roca(p * (1.9 + n * 2.1) + vec2(-t * (0.16 + n * 0.16), t * 0.04 * (n - 1.0)), n * 19.0, 0.42);
		vec3 piedra = mix(vec3(0.16, 0.14, 0.17), vec3(0.52, 0.48, 0.52), dato.y);
		c = mix(c, piedra, dato.x);
		c = mix(c, vec3(0.03, 0.02, 0.04), dato.z);
	}
	vec2 h = p * vec2(40.0, 70.0) + vec2(-t * 3.0, 0.0);
	float chispa = step(0.991, azar(floor(h)));
	c = mix(c, mix(vec3(1.0, 0.5, 0.1), vec3(1.0, 0.96, 0.8), azar(floor(h) + 2.0)), chispa);
	return c;
}

void fragment() {
	vec2 uv = UV;
	float t = u_tiempo;
	vec2 p = vec2(uv.x * u_proporcion, uv.y);
	vec3 col = vec3(0.0);
	float alfa = 1.0;
	if (u_modo == 0) {
		alfa = 0.0;
	} else if (u_modo == 1) {
		// Blanco con lineas de velocidad grises muy tenues.
		col = vec3(1.0);
		float linea = step(0.965, ruido(vec2(uv.y * 70.0, 3.0))) * step(0.35, ruido(vec2(uv.x * 3.0 - t * 4.0, uv.y * 70.0)));
		col -= linea * 0.10;
	} else if (u_modo == 2) {
		float borde = u_mitad + 0.03 * sin(uv.y * 7.0 + t * 0.6) + 0.07 * (ruido(vec2(uv.y * 5.0, t * 0.35)) - 0.5);
		vec2 q = uv;
		float suerte = azar(vec2(floor(q.y * 30.0), floor(t * 12.0)));
		q.x += (suerte - 0.5) * 0.09 * step(0.72, suerte);
		vec3 d = escombros(q, t) * (0.86 + 0.14 * step(0.5, fract(uv.y * 180.0)));
		d = mix(d, vec3(0.86, 0.78, 0.98), 0.3 * step(0.92, suerte));
		// Humo blanco que se come el borde, en dos pasos y no en degradado.
		float humo = max(0.0, uv.x - borde) - 0.05 * fbm(p * 4.0 + vec2(t * 0.2, 0.0));
		col = mix(vec3(1.0), d, step(0.045, humo));
		col = mix(col, mix(vec3(1.0), d, 0.35), step(0.045, humo) * (1.0 - step(0.085, humo)));
	} else if (u_modo == 3) {
		col = u_croma * 0.95;
		col = mix(col, u_croma * 0.62, step(0.56, fbm(p * 1.3 + vec2(t * 0.25, 0.0))));
		col = mix(col, u_croma * 1.25 + 0.12, step(0.70, fbm(p * 1.1 - vec2(t * 0.2, 3.0))));
		float raya = step(0.972, ruido(vec2(uv.y * 80.0, 5.0))) * step(0.4, ruido(vec2(uv.x * 2.0 - t * 6.0, uv.y * 80.0)));
		col = mix(col, vec3(1.0, 0.92, 0.92), raya);
		for (int i = 0; i < 2; i++) {
			float n = float(i);
			vec3 dato = roca(p * (2.4 + n * 2.6) + vec2(t * (0.9 + n * 0.7), -t * 0.25), 5.0 + n * 23.0, 0.34);
			col = mix(col, vec3(0.05, 0.0, 0.02), max(dato.x, dato.z));
		}
	} else if (u_modo == 4) {
		float d = length((uv - vec2(0.32, 0.36)) * vec2(u_proporcion, 1.0));
		col = vec3(0.60, 0.02, 0.05);
		col = mix(col, vec3(0.80, 0.05, 0.08), step(d, 0.95));
		col = mix(col, vec3(0.95, 0.16, 0.16), step(d, 0.62));
		col = mix(col, vec3(1.0, 0.40, 0.34), step(d, 0.30));
		vec2 h = p * 36.0 + vec2(t * 1.2, -t * 2.2);
		col = mix(col, vec3(1.0, 0.88, 0.88), step(0.985, azar(floor(h))) * step(length(fract(h) - 0.5), 0.3));
	} else if (u_modo == 5) {
		vec2 v = (uv - vec2(0.5, -0.35)) * vec2(u_proporcion, 1.0);
		float angulo = atan(v.x, v.y) + t * 0.02;
		float ancho = step(0.50, ruido(vec2(angulo * 9.0, 2.0)));
		float fino = step(0.66, ruido(vec2(angulo * 26.0 + 5.0, 7.0)));
		col = vec3(1.0, 0.70, 0.10);
		col = mix(col, vec3(1.0, 0.86, 0.36), ancho);
		col = mix(col, vec3(1.0, 0.99, 0.84), fino * ancho);
		// Rocas rojas flotando, de dos tonos y con contorno.
		for (int i = 0; i < 2; i++) {
			float n = float(i);
			vec3 dato = roca(p * (2.2 + n * 2.4) + vec2(n * 3.0, t * (0.10 + n * 0.08)), 31.0 + n * 9.0, 0.22);
			col = mix(col, mix(vec3(0.70, 0.10, 0.04), vec3(0.96, 0.30, 0.10), dato.y), dato.x);
			col = mix(col, vec3(0.42, 0.04, 0.02), dato.z);
		}
		// Piso encendido: losas de dos tonos con grietas blancas de borde duro.
		float piso = step(u_piso, uv.y);
		float hondo = max(0.012, uv.y - u_piso + 0.05);
		vec2 g = vec2((uv.x - 0.5) * u_proporcion / (hondo * 3.4), 0.5 / hondo);
		float losa = ruido(g * vec2(2.6, 1.3));
		vec3 suelo = mix(vec3(1.0, 0.52, 0.02), vec3(1.0, 0.72, 0.10), step(0.5, losa));
		suelo = mix(suelo, vec3(1.0, 1.0, 0.86), step(abs(losa - 0.5), 0.035));
		col = mix(col, suelo, piso);
	} else if (u_modo == 6) {
		vec2 w = p * 1.7 + vec2(fbm(p * 1.6 + t * 0.20), fbm(p * 1.6 - t * 0.16 + 4.0)) * 1.6;
		float f = fbm(w + vec2(0.0, t * 0.4));
		float centro = 1.0 - smoothstep(0.0, 1.0, length((uv - vec2(0.5, 0.42)) * vec2(u_proporcion * 0.75, 1.0)));
		float k = f * 0.85 + centro * 0.85;
		col = vec3(0.78, 0.16, 0.0);
		col = mix(col, vec3(1.0, 0.46, 0.02), smoothstep(0.40, 0.42, k));
		col = mix(col, vec3(1.0, 0.72, 0.14), smoothstep(0.62, 0.64, k));
		col = mix(col, vec3(1.0, 0.93, 0.55), smoothstep(0.84, 0.86, k));
		col = mix(col, vec3(1.0, 1.0, 0.88), smoothstep(1.08, 1.10, k));
	} else if (u_modo == 7) {
		vec2 v = (uv - vec2(0.5, 0.42)) * vec2(u_proporcion, 1.0);
		float r = length(v);
		float r0 = 0.17;
		col = vec3(0.01, 0.012, 0.02);
		vec2 g = p * 120.0;
		col += step(0.992, azar(floor(g))) * smoothstep(0.5, 0.0, length(fract(g) - 0.5)) * 0.9;
		col += vec3(0.22, 0.17, 0.10) * pow(fbm(v * 3.0 + vec2(t * 0.02, 0.0)), 2.0) * smoothstep(1.0, 0.2, r);
		col += vec3(0.05, 0.08, 0.16) * pow(fbm(v * 2.0 + 7.0), 3.0);
		vec2 d = vec2(v.x, v.y / 0.16);
		float rd = length(d);
		float disco = smoothstep(r0 * 1.12, r0 * 1.5, rd) * smoothstep(r0 * 4.8, r0 * 1.9, rd);
		float vetas = 0.5 + 0.5 * ruido(vec2(rd * 42.0, atan(d.y, d.x) * 3.0 + t * 0.5));
		float doppler = 0.6 + 0.6 * smoothstep(0.45, -0.45, v.x);
		vec3 luz = mix(vec3(1.0, 0.52, 0.18), vec3(1.0, 0.96, 0.88), smoothstep(r0 * 3.2, r0 * 1.3, rd));
		float delante = step(0.0, v.y);
		float sombra = smoothstep(r0 * 1.02, r0 * 0.98, r);
		float arco = exp(-pow((r - r0 * 1.45) / 0.04, 2.0)) * smoothstep(0.12, -0.25, v.y) * (0.6 + 0.4 * vetas);
		col += luz * arco * 0.85 * (1.0 - sombra);
		col += vec3(1.0, 0.9, 0.75) * exp(-pow((r - r0 * 1.05) / 0.006, 2.0)) * 1.2;
		col *= 1.0 - sombra;
		col += luz * disco * vetas * doppler * 1.4 * (1.0 - sombra * (1.0 - delante));
		col += luz * exp(-rd * 2.2) * 0.10;
	} else {
		vec2 v = (uv - 0.5) * vec2(u_proporcion, 1.0);
		float r = length(v);
		float angulo = atan(v.y, v.x);
		if (u_fase == 0) {
			float giro = sin(angulo * 3.0 + r * 14.0 - t * 30.0);
			col = mix(vec3(0.72, 0.78, 0.68), vec3(1.0), step(0.1, giro));
		} else if (u_fase == 1) {
			float grosor = ruido(vec2(angulo * 34.0, 1.0));
			float lineas = step(0.80, grosor) * step(0.05 + 0.25 * azar(vec2(floor(angulo * 34.0), 2.0)), r);
			col = mix(vec3(0.22, 0.02, 0.02), vec3(1.0, 0.86, 0.70), lineas);
			col = mix(col, vec3(1.0, 0.98, 0.9), step(r, 0.07));
		} else if (u_fase == 2) {
			float mancha = step(r + 0.10 * ruido(vec2(angulo * 5.0, 3.0)) + 0.03 * ruido(vec2(angulo * 21.0, 9.0)), 0.42);
			col = mix(vec3(1.0, 0.80, 0.12), vec3(0.95, 0.22, 0.05), mancha);
		} else {
			float n = ruido(vec2(uv.x * 2.0 - t * 40.0, uv.y * 46.0));
			col = mix(vec3(1.0, 0.70, 0.16), vec3(1.0), step(0.5, n));
			col = mix(col, vec3(0.90, 0.25, 0.05), step(n, 0.16));
		}
	}
	COLOR = vec4(col, alfa);
}
