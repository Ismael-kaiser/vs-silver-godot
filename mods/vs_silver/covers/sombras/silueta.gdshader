shader_type canvas_item;
// Personajes de las canciones ocultas: se pueden volver silueta de un color, oscurecerse o desvanecerse.
// Relieve de luz: toman el tono del ambiente (para que no brillen mas que el escenario), el lado contrario
// a la luz queda en sombra y se oscurecen junto al piso. Todo se mide en el espacio del dibujo (no en el
// recorte de cada cuadro), para que la luz no parpadee al cambiar de cuadro.
// Encima, efectos propios de cada quien, en tonos planos y a 12 dibujos por segundo, como hechos a mano:
// orilla de luz, tinta que sube, venas que laten y deshacerse en rombos.
// Para Ale: hasta tu silueta la reconoceria entre mil. Isra.
uniform float u_silueta = 0.0;
uniform vec3 u_color = vec3(1.0);
uniform float u_brillo = 1.0;
uniform float u_alfa = 1.0;
uniform float u_centro = 0.0;
uniform float u_pie = 1.0;
uniform float u_alto = 1.0;
uniform float u_lado_luz = 0.0;
uniform vec3 u_ambiente = vec3(1.0);
uniform float u_relieve = 0.0;
uniform float u_tiempo = 0.0;
// Orilla de luz: una franja plana del lado de la luz. No toca la linea negra del dibujo.
uniform float u_filo = 0.0;
uniform vec3 u_color_filo = vec3(1.0);
// Tinta (Varelt): mancha negra de orilla roja que sube desde los pies. Venas: lo rojo late de abajo hacia arriba.
uniform float u_tinta = 0.0;
uniform float u_venas = 0.0;
// Deshacerse en rombos: 0 entero, 1 ya no se ve.
uniform float u_rombos = 0.0;
varying vec4 v_tinte;
varying vec2 v_local;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Lee el dibujo sin salirse de su cuadro: fuera de el no hay nada (asi no se cuela el cuadro de al lado).
vec4 leer(sampler2D hoja, vec4 cuadro, vec2 uv) {
	vec2 dentro = step(cuadro.xy, uv) * step(uv, cuadro.xy + cuadro.zw);
	return texture(hoja, uv) * dentro.x * dentro.y;
}

void vertex() {
	v_tinte = COLOR;
	v_local = VERTEX;
}

void fragment() {
	float alto = max(1.0, u_alto);
	float altura = (u_pie - v_local.y) / alto;
	float ancho = (v_local.x - u_centro) / alto;
	float dibujo = floor(u_tiempo * 12.0);
	vec2 uv = UV;
	vec4 c = leer(TEXTURE, REGION_RECT, uv);
	vec3 pintado = c.rgb * u_brillo * v_tinte.rgb * mix(vec3(1.0), u_ambiente, u_relieve);
	float lado = ancho * u_lado_luz;
	pintado *= 1.0 - u_relieve * 0.30 * smoothstep(0.04, -0.28, lado) * abs(u_lado_luz);
	pintado *= 1.0 - u_relieve * 0.32 * smoothstep(u_pie - u_alto * 0.22, u_pie, v_local.y);
	// Lo que es relleno y no linea negra: solo ahi se pinta luz.
	float relleno = smoothstep(0.10, 0.22, max(c.r, max(c.g, c.b)));
	if (u_filo > 0.0) {
		vec2 hacia = normalize(vec2(u_lado_luz, -0.65)) * alto * 0.017 * TEXTURE_PIXEL_SIZE;
		float orilla = 1.0 - smoothstep(0.35, 0.65, leer(TEXTURE, REGION_RECT, uv + hacia).a);
		pintado = mix(pintado, pintado * 0.75 + u_color_filo * 0.42, orilla * relleno * u_filo);
	}
	if (u_venas > 0.0) {
		float rojo = smoothstep(0.16, 0.30, c.r - max(c.g, c.b));
		float sube = step(0.70, fract(altura * 1.4 - u_tiempo * 0.9 + 0.10 * ruido(v_local / alto * 9.0)));
		pintado = mix(pintado, vec3(1.0, 0.20, 0.24) * (0.45 + 0.55 * u_brillo), rojo * sube * 0.75 * u_venas);
	}
	if (u_tinta > 0.0) {
		float limite = u_tinta * 0.23 + (ruido(vec2(ancho * 13.0, dibujo * 0.35)) - 0.5) * 0.15 + (ruido(vec2(ancho * 38.0, dibujo * 0.6)) - 0.5) * 0.06;
		float mancha = step(altura, limite) * step(0.001, u_tinta);
		float borde = step(limite - 0.014, altura) * mancha;
		pintado = mix(pintado, vec3(0.045, 0.0, 0.02), mancha * 0.8);
		pintado = mix(pintado, vec3(0.86, 0.06, 0.14), borde);
	}
	vec3 final = mix(pintado, u_color, u_silueta);
	float alfa = c.a * u_alfa * v_tinte.a;
	if (u_rombos > 0.0) {
		vec2 g = vec2(ancho * 1.5 + altura, ancho * 1.5 - altura) * 17.0;
		float turno = azar(floor(g)) * 0.45 + clamp(altura, 0.0, 1.2) * 0.44;
		float queda = turno - u_rombos * 1.01;
		alfa *= step(0.0, queda);
		final = mix(final, vec3(0.95, 0.12, 0.26), step(queda, 0.05));
	}
	COLOR = vec4(final, alfa);
}
