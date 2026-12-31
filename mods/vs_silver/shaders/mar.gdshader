shader_type canvas_item;
render_mode blend_premul_alpha;
// Mar de VS Silver, redisenado para Godot (pedido del usuario; el original era costa.frag).
// En vez de pintar franjas sobre el dibujo, aqui hay una superficie de agua de verdad: un campo de alturas
// con olas que se cruzan, su normal, y con ella reflejo del cielo (Fresnel), el brillo del sol sobre cada
// cresta, el fondo que se ve torcido por el agua y la espuma en lo alto de las olas.
// Usa los mismos nombres de uniforms que costa.gdshader para que el guion no cambie.
uniform float uTiempo = 0.0;
uniform float uNoche = 0.0;
uniform float uFuerza = 0.0;
uniform sampler2D uCielo : hint_default_black, repeat_disable, filter_linear;
uniform float uConCielo = 0.0;
// Version economica (telefono): dos olas grandes en vez de cuatro.
uniform float uLigero = 0.0;
// Para dibujar las olas en imagenes que se repiten (mar_fijo.gdshader): la segunda ola puede ir al paso de la
// primera y la corriente lenta puede quedarse quieta, asi la vuelta cierra sin salto. Normal: 1.7 y -1.
uniform float uPrisa2 = 1.7;
uniform float uTiempoLento = -1.0;
// x, y: u del cielo = x + u * y. z, w: v del cielo = z + (2 * horizonte - v) * w.
uniform vec4 uMapaCielo = vec4(0.0, 1.0, 0.0, 1.0);
// Donde queda el sol a lo ancho del dibujo (0 a 1).
uniform float uSolX = 0.5;

vec4 pre(sampler2D t, vec2 p) {
	vec4 k = texture(t, p);
	return vec4(k.rgb * k.a, k.a);
}

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Una ola con la cresta afilada y el valle ancho, como las del mar (no una onda pareja).
float ola(vec2 w, vec2 rumbo, float largo, float prisa, float t) {
	float f = dot(rumbo, w) * largo + t * prisa;
	return pow(0.5 + 0.5 * sin(f), 1.7);
}

// Altura del agua en un punto del plano. w.x va a lo ancho; w.y se aleja hacia el horizonte.
float altura(vec2 w, float t) {
	float h = 0.0;
	h += ola(w, vec2(0.28, 0.96), 1.15, 1.25, t) * 0.46;
	h += ola(w, vec2(-0.62, 0.78), 1.9, uPrisa2, t) * 0.26;
	if (uLigero < 0.5) {
		h += ola(w, vec2(0.86, 0.50), 3.1, 2.3, t) * 0.14;
		h += ola(w, vec2(-0.20, 0.98), 5.2, 3.2, t) * 0.08;
	}
	return h;
}

vec3 cielo_en(vec2 q, float alto) {
	if (uConCielo > 0.5) {
		return texture(uCielo, clamp(q, vec2(0.002), vec2(0.998))).rgb;
	}
	vec3 bajo = mix(vec3(1.0, 0.58, 0.34), vec3(0.55, 0.34, 0.62), uNoche);
	vec3 alto3 = mix(vec3(0.98, 0.80, 0.52), vec3(0.18, 0.22, 0.45), uNoche);
	return mix(bajo, alto3, clamp(alto * 4.0, 0.0, 1.0));
}

vec4 mar(sampler2D hoja, vec2 uv) {
	float horizonte = mix(0.235, 0.26, uNoche);
	float agua = smoothstep(horizonte, horizonte + 0.028, uv.y) * uFuerza;
	// Arriba del horizonte no hay agua: la pintura sale tal cual.
	if (agua <= 0.0) {
		return pre(hoja, uv);
	}
	float prof = max(0.0, uv.y - horizonte);
	// Perspectiva: cerca del horizonte las olas se juntan; abajo se ven grandes.
	float lejos = 1.0 / (prof * 3.0 + 0.12);
	vec2 w = vec2((uv.x - 0.5) * lejos * 1.6, lejos * 1.5);
	// Al fondo las olas son mas chicas que un pixel: se apagan para que el horizonte no hierva.
	float cerca = smoothstep(0.0, 0.10, prof);
	float detalle = 0.12 + 0.88 * cerca;

	// El agua no avanza en lineas rectas: una corriente lenta tuerce las olas (se calcula una vez por pixel).
	float lento = uTiempoLento < 0.0 ? uTiempo : uTiempoLento;
	w += 0.20 * vec2(sin(w.y * 0.83 + lento * 0.19) + 0.5 * sin(w.x * 1.31 - lento * 0.13), sin(w.x * 0.71 - lento * 0.17) + 0.5 * sin(w.y * 1.47 + lento * 0.11));
	float h = altura(w, uTiempo);
	// La normal sale de comparar la altura con la de sus vecinos.
	float e = 0.05;
	vec2 pend = vec2(0.0);
	// Rendimiento: al fondo la pendiente es tan chica que no se nota; ahi no se calculan los vecinos.
	if (cerca > 0.02) {
		float hx = altura(w + vec2(e, 0.0), uTiempo);
		float hz = altura(w + vec2(0.0, e), uTiempo);
		pend = vec2(h - hx, h - hz) / e;
	}
	// Rizos chicos del viento, sumados a la pendiente.
	pend += 0.55 * vec2(sin(w.x * 23.0 + w.y * 9.0 + uTiempo * 2.6), cos(w.y * 27.0 - w.x * 7.0 - uTiempo * 2.1));
	pend *= detalle;
	vec3 n = normalize(vec3(pend.x * 0.55, 1.0, pend.y * 0.55));

	// De donde se mira: la camara ve el agua casi de canto al fondo y mas desde arriba cerca.
	vec3 v = normalize(vec3(-(uv.x - 0.5) * 0.5, 0.16 + prof * 1.9, -1.0));
	// De donde llega la luz: el sol, bajo y al frente, a la altura de uSolX.
	vec3 l = normalize(vec3((uSolX - uv.x) * 1.3, 0.20, 1.0));
	vec3 medio = normalize(l + v);

	// El fondo pintado, torcido por la pendiente del agua (refraccion).
	vec4 t = pre(hoja, uv + n.xz * vec2(0.0060, 0.0034) * agua);
	vec3 col = t.rgb;

	// Reflejo del cielo: su espejo sobre el horizonte, movido por la normal.
	float espejo_v = 2.0 * horizonte - uv.y;
	vec2 c = vec2(uMapaCielo.x + (uv.x + n.x * 0.030) * uMapaCielo.y,
			uMapaCielo.z + (espejo_v - abs(n.z) * 0.030 - 0.004) * uMapaCielo.w);
	vec3 cielo = cielo_en(c, prof);
	// Fresnel: de canto el agua es espejo; de frente deja ver su color.
	float fresnel = 0.03 + 0.97 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	float espejo = clamp(0.16 + 0.62 * fresnel, 0.0, 0.72) * mix(1.0, 0.55, smoothstep(0.0, 0.30, prof));
	col = mix(col, cielo * t.a, espejo * agua);

	// Las crestas dejan pasar la luz (se aclaran hacia turquesa) y los valles quedan en sombra.
	float alto = clamp((h - 0.30) / 0.55, 0.0, 1.0);
	vec3 traslucido = mix(vec3(0.20, 0.62, 0.60), vec3(0.42, 0.36, 0.74), uNoche);
	col += traslucido * alto * alto * 0.16 * detalle * agua * t.a;
	col *= 1.0 - (1.0 - alto) * 0.16 * detalle * agua;

	// Brillo del sol: un reflejo fino en cada cresta que mira al sol, y un resplandor ancho debajo de el.
	float brillo = pow(max(dot(n, medio), 0.0), 220.0) * 1.6 + pow(max(dot(n, medio), 0.0), 26.0) * 0.20;
	// Destellos: puntos que se encienden y apagan sobre el camino de luz.
	vec2 celda = floor(w * vec2(26.0, 9.0) + vec2(0.0, uTiempo * 0.7));
	float chispa = step(0.86, azar(celda)) * (0.5 + 0.5 * sin(uTiempo * 6.0 + azar(celda + 3.1) * 40.0));
	float camino = exp(-pow((uv.x - uSolX) / (0.06 + 0.42 * prof), 2.0) * 2.4);
	vec3 sol = mix(vec3(1.0, 0.80, 0.52), vec3(0.92, 0.55, 0.78), uNoche);
	vec3 luz = sol * (brillo * (0.35 + 0.65 * camino) + chispa * camino * 0.55 * pow(max(dot(n, medio), 0.0), 8.0));
	luz *= exp(-prof * 3.2) * (0.35 + 0.65 * cerca);

	// Espuma: aparece en lo alto de las crestas, rota por el ruido, y se deshace al bajar la ola.
	float grano = ruido(w * 9.0 + vec2(uTiempo * 0.35, uTiempo * 0.5));
	float espuma = smoothstep(0.62, 0.86, h + (grano - 0.5) * 0.30) * (0.45 + 0.55 * cerca);
	vec3 blanco = mix(cielo, vec3(1.0), 0.72);
	col = mix(col, blanco * t.a, espuma * 0.62 * agua);

	// Bruma del horizonte: lo lejano se funde con el color del cielo.
	col = mix(col, cielo * t.a, (1.0 - cerca) * 0.35 * agua);
	return vec4(min(col + luz * t.a * agua, vec3(t.a)), t.a);
}

void fragment() {
	COLOR = mar(TEXTURE, UV);
}


// Para Ale: te quiero como el mar, sin orilla y sin final. Isra.
