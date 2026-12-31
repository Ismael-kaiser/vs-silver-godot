// Port de nota.frag de VS Silver. La hoja no trae colores sino piezas:
// R = relleno, G = blanco, B = altura dentro de la flecha; lo que falta es borde oscuro.
uniform vec3 u_arriba = vec3(1.0);
uniform vec3 u_medio = vec3(0.6, 0.8, 1.0);
uniform vec3 u_abajo = vec3(0.3, 0.5, 1.0);
uniform vec2 u_medida = vec2(311.0, 311.0);
uniform float u_tiempo = 0.0;
// 0 nota opaca con degradado y malla; 1 receptor de cristal gris; 2 cola translucida; 3 destellos.
uniform float u_modo = 0.0;
// Por donde va el destello de los receptores: de 0 a 1 los recorre; fuera de ahi no se ve.
uniform float u_destello = -1.0;
uniform vec3 u_luz = vec3(1.0);
// 0: colores del carril. 1: relleno negro del viaje. 2: colores desaturados de la galaxia.
uniform float u_paleta_escena = 0.0;
uniform float u_aura_azul = 0.0;
// Receptores de Silver: al tocar una nota se encienden en blanco azulado (en las escenas en blanco y negro, en blanco).
uniform float u_toque = 0.0;

// En Godot 4 COLOR ya llega multiplicado por la textura: el tinte se guarda aparte.
varying vec4 tinte;

void vertex() {
	tinte = COLOR;
}

vec4 pintar(sampler2D tex, vec2 uv_n) {
	vec4 m = texture(tex, uv_n);
	float ve_a = m.a * tinte.a;
	vec3 k = m.rgb;
	vec3 col = vec3(0.0);
	float alfa = ve_a;
	if (m.a < 0.004) {
		alfa = 0.0;
	} else if (u_paleta_escena > 0.5 && u_paleta_escena < 1.5) {
		float luz = clamp(k.r + k.g, 0.0, 1.0);
		float borde = smoothstep(0.24, 0.67, 1.0 - luz);
		float gris = 0.018 + 0.93 * borde;
		if (u_modo > 0.5 && u_modo < 1.5) {
			float prende = step(0.04, k.r);
			float filo = smoothstep(0.67, 0.94, luz);
			gris = mix(0.028 + 0.62 * filo, gris + k.g * 0.24, prende);
		} else if (u_modo > 2.5) {
			gris = 0.45 + 0.55 * luz;
		}
		col = vec3(min(gris, 1.0));
	} else if (u_paleta_escena > 1.5) {
		if (u_modo > 2.5) {
			alfa = 0.0;
		} else {
			float relleno = clamp(k.r + k.g, 0.0, 1.0);
			float brillo = 0.055 + 0.35 * relleno;
			if (u_modo > 0.5 && u_modo < 1.5) {
				brillo = 0.06 + 0.31 * relleno;
				alfa *= mix(0.68, 0.86, step(0.04, k.r));
			} else if (u_modo > 1.5 && u_modo < 2.5) {
				alfa *= 0.69;
			}
			float gris = dot(u_medio, vec3(0.299, 0.587, 0.114));
			col = vec3(brillo) + (u_medio - gris) * (0.055 * k.r);
		}
	} else {
		vec2 px = uv_n * u_medida;
		// El degradado respira despacio.
		float p = smoothstep(0.1, 0.9, k.b + 0.1 * sin(u_tiempo * 1.4 + k.b * 2.0));
		vec3 c = p < 0.5 ? mix(u_arriba, u_medio, p * 2.0) : mix(u_medio, u_abajo, p * 2.0 - 1.0);
		vec3 plano = u_medio;
		float falta = max(0.0, 1.0 - k.r - k.g);
		vec3 oscuro = mix(u_medio, u_abajo, 0.6) * 0.18;

		if (u_modo > 0.5 && u_modo < 1.5) {
			// Receptor: apagado es gris translucido; al tocarlo brilla con el color de su carril.
			float luz = k.r + k.g;
			float prendido = step(0.04, k.r);
			float filo = smoothstep(0.72, 0.95, luz) * (1.0 - prendido);
			float distancia = (k.b - 1.5 * u_destello + 0.25) * 5.5;
			float barre = exp(-distancia * distancia) * step(0.0, u_destello) * step(u_destello, 1.0);
			float reflejo = 1.0 - smoothstep(0.30, 0.42, k.b);
			vec3 gris = vec3(0.62, 0.66, 0.71) * min(1.0, luz * 1.5) + 0.10 * reflejo + 0.75 * barre * step(0.3, luz);
			col = mix(gris, vec3(1.0), filo);
			alfa *= mix(mix(0.62, 0.42 + 0.10 * reflejo + 0.50 * barre, smoothstep(0.15, 0.5, luz)), 0.9, filo);
			vec3 brilla = mix(plano * luz, vec3(1.0), smoothstep(0.75, 1.0, luz) * 0.72) + 0.15 * reflejo;
			col = mix(col, brilla, prendido);
			alfa = mix(alfa, ve_a * 0.85, prendido);
			if (u_aura_azul > 0.5) {
				vec2 paso = vec2(4.5) / u_medida;
				float interior = min(min(texture(tex, uv_n + vec2(paso.x, 0.0)).a, texture(tex, uv_n - vec2(paso.x, 0.0)).a),
						min(texture(tex, uv_n + vec2(0.0, paso.y)).a, texture(tex, uv_n - vec2(0.0, paso.y)).a));
				float perfil = smoothstep(0.09, 0.65, 1.0 - interior);
				col = mix(col, vec3(0.06, 0.60, 1.0), perfil * 0.96);
				alfa = max(alfa, perfil * ve_a * 0.9);
				// Agarre (Spatial Power): al acertar, el receptor entero se enciende en azul y se calma.
				float agarre = clamp(u_aura_azul - 1.0, 0.0, 1.0);
				col = mix(col, vec3(0.22, 0.74, 1.0) * (0.75 + 0.55 * luz), agarre * 0.85);
				col += vec3(0.20, 0.50, 1.0) * agarre * perfil * 0.7;
			}
		} else if (u_modo > 1.5 && u_modo < 2.5) {
			// Cola: color liso y translucido, nada mas.
			col = mix(mix(u_arriba, u_abajo, 0.75), vec3(1.0), 0.3 * k.g) * (1.0 - 0.7 * falta);
			alfa *= 0.75;
		} else {
			if (u_modo < 0.5) {
				// Malla de puntitos en diagonal, que crecen hacia abajo.
				vec2 q = fract(vec2(px.x + px.y, px.x - px.y) / 11.0) - 0.5;
				float punto = 1.0 - smoothstep(0.10 + 0.24 * p, 0.20 + 0.24 * p, length(q));
				c = mix(c, mix(u_abajo, vec3(1.0), 0.55), punto * 0.75);
			}
			col = c * k.r + vec3(k.g) + oscuro * falta;
			if (u_modo < 0.5) {
				// Franja holografica que las cruza, lineas de escaner y un filo de neon por dentro del borde.
				float pasa = fract((px.x * 0.7 + px.y) / u_medida.y * 1.6 - u_tiempo * 0.45);
				float distancia = (pasa - 0.5) * 9.0;
				float franja = exp(-distancia * distancia);
				vec3 iris = 0.5 + 0.5 * cos(6.2832 * (pasa + k.b * 0.6 + vec3(0.0, 0.33, 0.67)));
				col += mix(iris, vec3(1.0), 0.35) * franja * 0.42 * k.r;
				col *= 0.94 + 0.06 * sin(px.y * 1.6 - u_tiempo * 6.0);
				float neon = smoothstep(0.05, 0.4, falta) * (1.0 - smoothstep(0.55, 0.95, falta)) * step(0.02, k.r + k.g + 0.02);
				col += mix(u_medio, vec3(1.0), 0.25) * neon * 0.9;
			}
		}
		// Les da por arriba: el filo de arriba brilla y lo de abajo queda en sombra.
		float sombra = u_modo < 0.5 ? mix(1.14, 0.70, smoothstep(0.15, 1.0, k.b)) : 1.0;
		// La luz de la escena apenas las tine: si las tine mucho se ven deslavadas.
		col *= mix(vec3(1.0), u_luz, u_modo < 0.5 ? 0.3 : (u_modo < 1.5 ? 0.45 : 0.2)) * sombra;
		if (u_modo < 0.5) {
			col += u_luz * 0.22 * (1.0 - smoothstep(0.0, 0.5, k.b)) * (k.r * 0.6 + k.g);
		}
	}
	// Colores vivos: con la paleta normal se les sube la saturacion (los receptores apagados siguen grises).
	// El receptor (modo 1) queda como en el mod original: su destello al acertar no se toca.
	if (u_paleta_escena < 0.5 && (u_modo < 0.5 || (u_modo > 1.5 && u_modo < 2.5))) {
		float gris_col = dot(col, vec3(0.299, 0.587, 0.114));
		col = max(mix(vec3(gris_col), col, 1.35), vec3(0.0));
	}
	if (u_toque > 0.001 && u_modo > 0.5 && u_modo < 1.5 && m.a >= 0.004) {
		vec3 frio = u_paleta_escena > 0.5 && u_paleta_escena < 1.5 ? vec3(1.0) : mix(vec3(0.50, 0.78, 1.0), vec3(0.94, 0.98, 1.0), clamp((k.r + k.g) * 1.1, 0.0, 1.0));
		col = mix(col, frio, u_toque * 0.92);
		alfa = max(alfa, ve_a * u_toque);
	}
	return vec4(min(col, vec3(1.0)) * tinte.rgb, alfa);
}


// Fluidez (pedido del usuario): desenfoque de movimiento. A 60 cuadros las notas avanzan muchos pixeles de
// golpe y se ven a saltitos; aqui cada nota se estira un poco a lo largo de su recorrido, lo que avanza en un
// cuadro, como hace una camara de verdad. Solo en las notas (modo 0), sin salirse de su recuadro en la hoja.
uniform float u_estela = 0.0;
uniform vec4 u_region = vec4(0.0, 0.0, 1.0, 1.0);

void fragment() {
	if (u_estela > 0.0005 && u_modo < 0.5) {
		vec4 suma = vec4(0.0);
		float pesos = 0.0;
		for (int i = -3; i <= 3; i++) {
			float k = float(i) / 3.0;
			vec2 q = UV + vec2(0.0, k * u_estela * 0.5);
			float w = 1.0 - abs(k) * 0.55;
			if (q.y >= u_region.y && q.y <= u_region.w) {
				suma += pintar(TEXTURE, q) * w;
			}
			pesos += w;
		}
		COLOR = suma / pesos;
	} else {
		COLOR = pintar(TEXTURE, UV);
	}
}
