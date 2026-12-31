shader_type canvas_item;
// Port de luz.frag: filtro de la escena (giro y acercamiento de camara, glitch, ondas de choque,
// prisma, brillo de lo claro y vineta). Lee lo ya dibujado del juego; el HUD va encima.
uniform sampler2D pantalla : hint_screen_texture, filter_linear, repeat_disable;
uniform float u_brillo = 0.45;
// Version economica (telefono): el resplandor toma cuatro muestras en vez de doce.
uniform float u_ligero = 0.0;
// Modo fijo (telefono y efectos ligeros): el giro, el acercamiento y la vineta los hace el juego sin este
// filtro, que solo se enciende para los efectos especiales; por eso aqui no se retoca el color.
uniform float u_fijo = 0.0;
// Cuanto color y contraste le suma el filtro a la imagen (1 = lo de antes; el usuario lo pidio mas vivo).
uniform float u_color = 1.0;
uniform float u_vineta = 0.35;
uniform float u_prisma = 0.0;
uniform float u_tiempo = 0.0;
// Segundos desde el ultimo choque; negativo si no hay.
uniform float u_choque = -1.0;
// Pedido de Damon: fuerza de la onda de choque (1 = la de siempre; un tercio cuando se van las franjas de cine).
uniform float u_choque_fuerza = 1.0;
// Pedido de Damon: golpe de color al cambiar al hoyo negro (rgb = blanco y luego rojo, a = cuanto tapa).
uniform vec4 u_impacto = vec4(0.0);
uniform vec2 u_centro = vec2(0.5);
uniform float u_tipo = 0.0;
uniform float u_giro = 0.0;
uniform float u_acerca = 1.03;
// Ancho entre alto de la pantalla (16:9 en la computadora; mas en un telefono ancho).
uniform float u_aspecto = 1.7778;
uniform float u_glitch = 0.0;
uniform float u_negro = 0.0;
// Vuelta completa de la pantalla en el primer let's go: que tan rapido va girando (0 = quieta).
uniform float u_vuelta = 0.0;
// Enfoque: lo que esta lejos del punto nitido se desenfoca y se apaga un poco. Oscuro: todo se apaga menos cerca del hoyo.
uniform float u_enfoque = 0.0;
uniform vec2 u_centro_nitido = vec2(0.5);
uniform vec4 u_zona_bf = vec4(0.0);
uniform float u_oscuro = 0.0;
// El espacio se deforma alrededor de un punto (Silver en Spatial Power): donde, que tan grande y cuanto.
uniform vec2 u_hoyo = vec2(0.5);
uniform float u_hoyo_ancho = 0.6;
uniform float u_deforma = 0.0;
// Intro de Chaotic Zone: destello suave y la onda que abre la escena (intensidad, segundos, zoom).
uniform float u_flash_entrada = 0.0;
uniform vec3 u_onda_entrada = vec3(0.0);
// Viaje en el tiempo: todo en blanco y negro y el espacio se estira desde el centro.
uniform float u_monocromo = 0.0;
uniform float u_fase_viaje = 0.0;
// Cuanto del tunel del viaje (estirado y estela) acompana al blanco y negro. En Chaotic Zone es 0: solo el gris.
uniform float u_tunel = 1.0;
// En el viaje en blanco los ecos de color de los personajes conservan su color (lo muy saturado no se agrisa).
uniform float u_ecos = 0.0;

vec3 toma(vec2 p) {
	return texture(pantalla, clamp(p, 0.001, 0.999)).rgb;
}

vec3 arcoiris(float t) {
	return 0.5 + 0.5 * cos(6.2832 * (t + vec3(0.0, 0.33, 0.67)));
}

// --- Gravedad de Spatial Power: solo sobre Boyfriend (pedido del usuario). Una sombra baja del techo sobre el.
uniform float u_peso = 0.0;
uniform float u_peso_golpe = 9.0;
// Pantalla partida (pedido del usuario): Silver a la izquierda y Boyfriend a la derecha, cada uno de cerca, con
// una grieta en medio. Centro de cada quien en la imagen (xy) y su acercamiento (z); el temblor es solo de Boyfriend.
uniform float u_partida = 0.0;
uniform vec3 u_lado_silver = vec3(0.25, 0.5, 1.0);
uniform vec3 u_lado_bf = vec3(0.75, 0.5, 1.0);
uniform vec2 u_tiembla_bf = vec2(0.0);

float azar_grieta(float n) { return fract(sin(n * 78.233) * 4375.85); }
float quiebre(float y, float pasos, float semilla) {
	float i = floor(y * pasos);
	return mix(azar_grieta(i + semilla), azar_grieta(i + 1.0 + semilla), fract(y * pasos)) - 0.5;
}
// Donde va la grieta a cada altura: inclinada y con quiebres de tres tamanos.
float borde_grieta(float y) {
	return 0.5 + (0.5 - y) * 0.10 + quiebre(y, 5.0, 3.0) * 0.056 + quiebre(y, 13.0, 41.0) * 0.020 + quiebre(y, 37.0, 77.0) * 0.006;
}
float a_tramo(vec2 p, vec2 a, vec2 b, out float k) {
	vec2 ab = b - a;
	k = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * k);
}
// La rotura: orillas disparejas, ramas que se afilan y energia azul adentro.
vec3 pinta_grieta(vec3 col, vec2 p, float golpe) {
	vec2 q = vec2(p.x * u_aspecto, p.y);
	float d = (p.x - borde_grieta(p.y)) * u_aspecto;
	// Lejos de la grieta no hay nada que calcular (las ramas y su halo llegan a 0.24).
	if (abs(d) > 0.25) return col;
	// Cada orilla se astilla por su cuenta.
	float abre = (0.0125 + 0.0330 * max(0.0, quiebre(p.y, 21.0, d > 0.0 ? 11.0 : 58.0) + 0.18) + 0.0030 * sin(u_tiempo * 5.0 + p.y * 8.0) + 0.012 * golpe) * u_partida;
	float cerca = abs(d) - abre;
	for (int n = 0; n < 9; n++) {
		float k = float(n);
		float y0 = (k + 0.2 + 0.6 * azar_grieta(k + 60.0)) / 9.0;
		float hacia = (n % 2 == 0) ? 1.0 : -1.0;
		// Solo las ramas de este lado y de esta altura.
		if (d * hacia < -0.02 || abs(p.y - y0) > 0.32) continue;
		float largo = 0.85 + 1.1 * azar_grieta(k + 9.0);
		vec2 a = vec2(borde_grieta(y0) * u_aspecto, y0);
		vec2 b = a + vec2(hacia * 0.045, (azar_grieta(k + 20.0) - 0.5) * 0.07) * largo;
		vec2 c = b + vec2(hacia * 0.040, (azar_grieta(k + 31.0) - 0.5) * 0.10) * largo;
		vec2 e = b + vec2(hacia * 0.018, (azar_grieta(k + 47.0) - 0.5) * 0.16) * largo;
		float k1;
		float k2;
		float k3;
		float g = 0.0115 * u_partida;
		float d1 = a_tramo(q, a, b, k1) - g * mix(1.0, 0.55, k1);
		float d2 = a_tramo(q, b, c, k2) - g * mix(0.55, 0.0, k2);
		float d3 = a_tramo(q, b, e, k3) - g * mix(0.45, 0.0, k3);
		cerca = min(cerca, min(d1, min(d2, d3)));
	}
	// Brilla (pedido del usuario): por la rotura se asoma energia azul que corre de arriba a abajo, con el centro casi
	// blanco, y deja un halo en las dos orillas. Una sombra fina alrededor la separa de los fondos claros.
	float corre = 0.5 + 0.5 * sin(p.y * 17.0 - u_tiempo * 6.0 + quiebre(p.y, 9.0, 5.0) * 7.0);
	float chispa = pow(0.5 + 0.5 * sin(p.y * 6.0 - u_tiempo * 9.0), 14.0);
	float fuerza = (0.72 + 0.28 * corre + 0.55 * chispa + 0.9 * golpe) * u_partida;
	float fuera = max(cerca, 0.0);
	float lejos = 1.0 - smoothstep(0.15, 0.245, abs(d));
	col *= 1.0 - 0.60 * u_partida * exp(-fuera * 60.0) * lejos;
	col += vec3(0.05, 0.40, 1.0) * fuerza * lejos * (0.50 * exp(-fuera * 22.0) + 0.80 * exp(-fuera * 120.0));
	float dentro = 1.0 - smoothstep(-0.0008, 0.0008, cerca);
	float hondo = smoothstep(0.0, 0.0115, -cerca);
	vec3 energia = mix(vec3(0.10, 0.62, 1.0), vec3(0.90, 1.0, 1.0), clamp(hondo * (0.55 + 0.45 * corre) + 0.5 * chispa + 0.5 * golpe, 0.0, 1.0));
	return min(mix(col, energia, dentro * u_partida), vec3(1.0));
}

void fragment() {
	vec2 centrado = SCREEN_UV - 0.5;
	vec2 g = centrado * vec2(u_aspecto, 1.0);
	float s = sin(u_giro);
	float c = cos(u_giro);
	vec2 uv = vec2(g.x * c - g.y * s, g.x * s + g.y * c) / vec2(u_aspecto, 1.0) / u_acerca + 0.5;
	float lado_bf = 0.0;
	if (u_partida > 0.0) {
		lado_bf = step(borde_grieta(SCREEN_UV.y), SCREEN_UV.x);
		vec3 de_quien = mix(u_lado_silver, u_lado_bf, lado_bf);
		vec2 cuadro = de_quien.xy + (SCREEN_UV - vec2(mix(0.25, 0.75, lado_bf), 0.5)) / de_quien.z + u_tiembla_bf * lado_bf;
		uv = mix(uv, cuadro, u_partida);
	}
	if (u_onda_entrada.x > 0.0) {
		// Un frente de agua cruza la pantalla mientras cae el golpe de zoom.
		vec2 centro_entrada = vec2(0.69, 0.53);
		uv = centro_entrada + (uv - centro_entrada) / (1.0 + u_onda_entrada.z);
		vec2 pe = (uv - centro_entrada) * vec2(u_aspecto, 1.0);
		float radio_e = length(pe);
		float frente = radio_e - u_onda_entrada.y * 1.62;
		float ola_e = sin(frente * 31.0) * (1.0 - smoothstep(0.04, 0.31, abs(frente)));
		uv += pe / max(radio_e, 0.01) * vec2(0.5625, 1.0) * ola_e * u_onda_entrada.x * 0.043;
	}
	vec2 eje_viaje = vec2(0.5, 0.47);
	float golpe_viaje = 0.0;
	float r_viaje = 0.0;
	if (u_monocromo * u_tunel > 0.0) {
		vec2 p = (uv - eje_viaje) * vec2(u_aspecto, 1.0);
		r_viaje = length(p);
		golpe_viaje = exp(-3.0 * fract(u_fase_viaje));
		// Tunel que respira con cada golpe y un remolino suave, ida y vuelta.
		float jala = (0.10 + 0.07 * golpe_viaje) * r_viaje * r_viaje;
		float giro_v = (0.16 * sin(u_fase_viaje * 0.785) + 0.05 * golpe_viaje) * r_viaje * r_viaje;
		float cg = cos(giro_v);
		float sg = sin(giro_v);
		vec2 q = vec2(p.x * cg - p.y * sg, p.x * sg + p.y * cg) * (1.0 - jala);
		uv += (q - p) / vec2(u_aspecto, 1.0) * u_monocromo * u_tunel * smoothstep(0.08, 0.55, r_viaje);
	}
	if (u_deforma > 0.0) {
		vec2 h = (uv - u_hoyo) * vec2(u_aspecto, 1.0);
		float r = length(h) / u_hoyo_ancho;
		float cerca = exp(-r * r * 1.1) * u_deforma;
		// Anillos que respiran hacia afuera, un remolino leve y calor que sube.
		vec2 rad = h / max(length(h), 0.001);
		float onda_h = sin(r * 9.0 - u_tiempo * 5.5);
		vec2 mueve = rad * onda_h * 0.011 + vec2(-rad.y, rad.x) * 0.010 * sin(u_tiempo * 1.3 + r * 2.5);
		mueve += vec2(sin(uv.y * 46.0 + u_tiempo * 6.0), cos(uv.x * 38.0 - u_tiempo * 5.0)) * 0.0028;
		uv += mueve * cerca * smoothstep(0.0, 0.35, r) * vec2(0.5625, 1.0);
	}
	if (u_glitch > 0.0) {
		float fila = floor(SCREEN_UV.y * 26.0);
		float h = fract(sin(fila * 91.7 + floor(u_tiempo * 24.0) * 13.1) * 43758.5);
		uv.x += step(0.62, h) * (h - 0.81) * 0.10 * u_glitch;
	}
	float anillo = 0.0;
	float lejos = 0.0;
	float parte = 0.0;
	vec2 rumbo = vec2(0.0);
	if (u_prisma > 0.0 || u_choque >= 0.0) {
		vec2 p = SCREEN_UV * vec2(u_aspecto, 1.0);
		if (abs(u_tipo) < 0.5) {
			vec2 d = p - u_centro * vec2(u_aspecto, 1.0);
			lejos = length(d);
			rumbo = d / max(lejos, 0.001);
		} else {
			rumbo = vec2(0.55 * u_tipo, 0.835);
			lejos = dot(p - vec2(u_tipo > 0.0 ? 0.0 : u_aspecto, 0.0), rumbo) * 0.8;
		}
		rumbo *= vec2(0.5625, 1.0);
		if (u_prisma > 0.0) {
			anillo = sin(lejos * 30.0 - u_tiempo * 8.0) * exp(-lejos * 0.9);
			uv += rumbo * anillo * 0.011 * u_prisma;
			uv.x += sin(SCREEN_UV.y * 15.0 + u_tiempo * 2.6) * 0.004 * u_prisma;
			parte = (0.010 + 0.022 * lejos) * u_prisma;
		}
		if (u_choque >= 0.0) {
			// Ondas suaves que se abren y se apagan poco a poco, como en el agua.
			float q = lejos - u_choque * 1.1;
			float ola = sin(q * 16.0) * exp(-q * q * 5.0) * (1.0 - smoothstep(0.6, 1.75, u_choque)) * smoothstep(0.0, 0.12, u_choque) * u_choque_fuerza;
			uv -= rumbo * ola * 0.020;
			parte += abs(ola) * 0.012;
		}
	}
	vec3 f = toma(uv);
	vec3 col = f;
	if (u_enfoque > 0.0) {
		vec2 hf = (uv - u_centro_nitido) * vec2(u_aspecto, 1.0);
		float fuera = smoothstep(0.18, 0.63, length(hf));
		if (u_zona_bf.z > 0.0) fuera *= smoothstep(1.0, 1.55, length((uv - u_zona_bf.xy) / u_zona_bf.zw));
		float rd = 0.0048 * u_enfoque * fuera;
		if (rd > 0.0002) {
			vec2 qd = vec2(rd, rd * u_aspecto);
			vec3 sd = col + toma(uv + vec2(qd.x, 0.0)) + toma(uv - vec2(qd.x, 0.0)) + toma(uv + vec2(0.0, qd.y)) + toma(uv - vec2(0.0, qd.y));
			sd += toma(uv + qd * 0.7) + toma(uv - qd * 0.7) + toma(uv + vec2(qd.x, -qd.y) * 0.7) + toma(uv + vec2(-qd.x, qd.y) * 0.7);
			col = sd / 9.0;
		}
		col *= 1.0 - 0.28 * u_enfoque * fuera;
	}
	if (u_vuelta > 0.001) {
		// Los colores se separan a lo largo del giro y unos trazos de luz corren por las orillas.
		vec2 pv = (uv - 0.5) * vec2(u_aspecto, 1.0);
		vec2 lado_v = vec2(-pv.y, pv.x) / vec2(u_aspecto, 1.0) * 0.05 * u_vuelta;
		col.r = mix(col.r, toma(uv + lado_v).r, 0.85);
		col.b = mix(col.b, toma(uv - lado_v).b, 0.85);
		float rv = length(g);
		float aro = floor(rv * 64.0);
		float azar = fract(sin(aro * 78.233) * 43758.5453);
		float corre = fract(atan(g.y, g.x) / 6.28318 + azar * 7.0 - u_tiempo * (1.6 + azar));
		float trazo = step(0.66, azar) * pow(corre, 7.0) * smoothstep(0.30, 0.75, rv) * smoothstep(0.0, 0.25, fract(rv * 64.0)) * smoothstep(1.0, 0.75, fract(rv * 64.0));
		col += vec3(0.62, 0.86, 1.0) * trazo * u_vuelta * 0.8;
	}
	if (u_oscuro > 0.0) {
		float lejos_o = smoothstep(0.08, 0.8, length((uv - u_hoyo) * vec2(u_aspecto, 1.0)));
		col *= max(0.0, 1.0 - u_oscuro * (0.45 + 0.55 * lejos_o));
	}
	if (u_monocromo * u_tunel > 0.0) {
		// Estela hacia el centro y un destello blanco que recorre la orilla en cada golpe.
		vec2 hacia = (eje_viaje - uv) * (0.035 + 0.045 * golpe_viaje) * u_monocromo * smoothstep(0.1, 0.8, r_viaje);
		col = (col + toma(uv + hacia * 0.33) * 0.8 + toma(uv + hacia * 0.66) * 0.55 + toma(uv + hacia) * 0.3) / 2.65;
		col = mix(col, vec3(1.0), 0.16 * golpe_viaje * smoothstep(0.35, 1.0, r_viaje) * u_monocromo);
	}
	if (parte > 0.0005) {
		col = vec3(toma(uv + rumbo * parte * 0.5).r + toma(uv + rumbo * parte * 0.22).r, 0.0, toma(uv - rumbo * parte * 0.5).b + toma(uv - rumbo * parte * 0.22).b) * 0.5;
		col.g = f.g;
		vec3 iris = arcoiris(lejos * 1.6 - u_tiempo * 0.25);
		col = mix(col, dot(col, vec3(0.34)) * (0.35 + 1.5 * iris), 0.38 * min(1.0, u_prisma + parte * 14.0));
		col += iris * pow(max(anillo, 0.0), 5.0) * 0.20 * u_prisma;
	}
	if (u_glitch > 0.0) {
		col.r = mix(col.r, toma(uv + vec2(0.012 * u_glitch, 0.0)).r, u_glitch);
		col.b = mix(col.b, toma(uv - vec2(0.012 * u_glitch, 0.0)).b, u_glitch);
	}
	if (u_brillo > 0.0) {
		// Mejora sobre el original: en vez de cuatro copias corridas (dejaban un contorno fantasma con escalones),
		// un halo suave de doce muestras en dos anillos. La fuerza total es la misma.
		vec2 radio_b = vec2(0.0075, 0.0075 * u_aspecto);
		vec3 b = vec3(0.0);
		if (u_ligero > 0.5) {
			// Version economica (telefono): cuatro muestras en cruz, con la misma fuerza total.
			for (int i = 0; i < 4; i++) {
				float ang = float(i) * 1.5708 + 0.7854;
				b += max(toma(uv + vec2(cos(ang), sin(ang)) * radio_b * 0.8) - 0.66, 0.0) * 3.0;
			}
		} else {
			for (int i = 0; i < 12; i++) {
				float ang = float(i) * 0.5236 + 0.26;
				float anillo_b = (i % 2 == 0) ? 1.0 : 0.55;
				b += max(toma(uv + vec2(cos(ang), sin(ang)) * radio_b * anillo_b) - 0.66, 0.0) * ((i % 2 == 0) ? 0.75 : 1.25);
			}
		}
		col += b * (4.0 / 12.0) * 0.30 * u_brillo;
	}
	col *= 1.0 - u_vineta * smoothstep(0.28, 0.78, length(centrado * vec2(1.0, 0.92)));
	// Mejora sobre el original: un poco mas de color y de contraste, para que la imagen no se vea deslavada.
	if (u_fijo < 0.5) {
		float gris_f = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(vec3(gris_f), col, 1.0 + 0.10 * u_color);
		col = clamp(col, vec3(0.0), vec3(1.0));
		col = mix(col, col * col * (3.0 - 2.0 * col), min(0.10 * u_color, 1.0));
		// Punto negro: con mas fuerza, lo oscuro baja un poco para quitar el velo claro de la imagen.
		float negro_f = 0.014 * max(u_color - 1.0, 0.0);
		col = max(col - negro_f, vec3(0.0)) / (1.0 - negro_f);
	}
	float tope_c = max(col.r, max(col.g, col.b));
	float saturado = (tope_c - min(col.r, min(col.g, col.b))) / max(tope_c, 0.001);
	float conserva = smoothstep(0.45, 0.70, saturado) * u_ecos;
	// Pedido de Damon: el golpe blanco y rojo va antes del blanco y negro, asi ahi nunca sale color.
	col = mix(col, u_impacto.rgb, u_impacto.a);
	col = mix(col, vec3(dot(col, vec3(0.299, 0.587, 0.114))), u_monocromo * (1.0 - conserva));
	col = mix(col, vec3(1.0), u_flash_entrada);
	col *= 1.0 - u_negro;
	col = min(col, vec3(1.0));
	if (u_peso * lado_bf > 0.0) {
		float golpe_p = exp(-max(u_peso_golpe, 0.0) * 3.0);
		float columna = exp(-pow((SCREEN_UV.x - 0.75) / 0.17, 2.0));
		float baja = 1.0 - smoothstep(0.05, 0.62 + 0.16 * golpe_p, SCREEN_UV.y);
		col *= 1.0 - (0.46 + 0.20 * golpe_p) * u_peso * columna * baja;
	}
	if (u_partida > 0.0) {
		col = pinta_grieta(col, SCREEN_UV, 1.0 - smoothstep(0.0, 0.35, max(0.0, u_peso_golpe)));
	}
	COLOR = vec4(col, 1.0);
}


// Para Ale: tu eres la luz de todas mis escenas. Isra.
