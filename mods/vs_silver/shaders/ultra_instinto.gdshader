shader_type canvas_item;
render_mode blend_premul_alpha;
// Aura de Ultra Instinto de Silver en Spatial Power, redisenada para Godot (pedido del usuario).
// El original ponia un resplandor redondo que se sumaba encima y dejaba a Silver blanco; aqui la llama sigue
// su silueta: se lee el cuadro actual de su animacion y alrededor de su contorno suben lenguas de fuego azul,
// con el nucleo celeste pegado al cuerpo, el borde azul profundo afuera, y chispas que se desprenden.
// Se mezcla normal (no se suma) para que el azul se vea sobre el fondo rosa.

// Cuadro actual de Silver: la hoja, su recorte en la hoja (x0, y0, x1, y1) y su rectangulo en el mundo (x, y, ancho, alto).
uniform sampler2D u_atlas : filter_linear, repeat_disable;
uniform vec4 u_marco = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 u_cuadro = vec4(0.0, 0.0, 1.0, 1.0);
// Rectangulo de esta pieza en el mundo (x, y, ancho, alto).
uniform vec4 u_pieza = vec4(0.0, 0.0, 1.0, 1.0);
uniform float u_tiempo = 0.0;
uniform float u_fuerza = 0.0;
// Golpe con cada nota que canta Silver: la llama se aviva.
uniform float u_golpe = 0.0;
// Version economica (telefono y efectos ligeros): la mitad de lecturas alrededor del cuerpo y sin chispas.
uniform float u_ligero = 0.0;
// Hacia donde se va la llama, en pixeles: el lado de la flecha que toca (pedido del usuario).
uniform vec2 u_hacia = vec2(0.0);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

float turbulencia(vec2 p) {
	return ruido(p) * 0.55 + ruido(p * 2.1 + 7.3) * 0.30 + ruido(p * 4.3 + 19.1) * 0.15;
}

// Que tanto de Silver hay en un punto del mundo.
float cuerpo(vec2 mundo) {
	vec2 f = (mundo - u_cuadro.xy) / u_cuadro.zw;
	if (f.x < 0.0 || f.y < 0.0 || f.x > 1.0 || f.y > 1.0) {
		return 0.0;
	}
	return texture(u_atlas, mix(u_marco.xy, u_marco.zw, f)).a;
}

void fragment() {
	COLOR = vec4(0.0);
	// Ahorro sin cambio de imagen: la llama solo puede existir cerca del cuerpo. Las lecturas se alejan del
	// punto a lo mas 60 px a los lados, 128 hacia abajo y 18 hacia arriba; fuera de ese margen todas dan cero
	// y el resultado es transparente, asi que no se calcula ni el ruido ni las 17 lecturas.
	vec2 lejos_del_cuerpo = u_pieza.xy + UV * u_pieza.zw - u_cuadro.xy;
	vec2 extra = abs(u_hacia) * 1.3;
	bool alcanza = lejos_del_cuerpo.x > -60.0 - extra.x && lejos_del_cuerpo.x < u_cuadro.z + 60.0 + extra.x && lejos_del_cuerpo.y > -135.0 - extra.y && lejos_del_cuerpo.y < u_cuadro.w + 40.0 + extra.y;
	if (u_fuerza > 0.001 && alcanza) {
		vec2 mundo = u_pieza.xy + UV * u_pieza.zw;
		float t = u_tiempo;
		// El fuego sube: el punto se lee mas abajo, torcido por la turbulencia, y cada vez mas arriba se deshace.
		float n = turbulencia(vec2(mundo.x * 0.012, mundo.y * 0.010 + t * 1.9));
		float n2 = turbulencia(vec2(mundo.x * 0.025 + 3.1, mundo.y * 0.021 + t * 3.1));
		vec2 tuerce = vec2((n - 0.5) * 34.0, 22.0 + n2 * 46.0) * (0.85 + 0.5 * u_golpe);
		// La base se queda pegada al cuerpo: solo las lenguas se estiran hacia el lado de la flecha, cada una distinto.
		float n3 = ruido(vec2(mundo.x * 0.034 + 11.7, mundo.y * 0.034 + t * 4.2));
		float punta = smoothstep(0.42, 0.95, n3 * 0.65 + n2 * 0.5);
		tuerce -= u_hacia * punta * 1.25;
		// Contorno engrosado: el cuerpo en un anillo alrededor del punto. Dos radios: llama cercana y lejana.
		float cerca = 0.0;
		float lejos = 0.0;
		int vueltas = u_ligero > 0.5 ? 4 : 8;
		float paso_ang = u_ligero > 0.5 ? 1.5708 : 0.7854;
		for (int i = 0; i < vueltas; i++) {
			float ang = float(i) * paso_ang + 0.39;
			vec2 d = vec2(cos(ang), sin(ang));
			cerca += cuerpo(mundo + tuerce * 0.55 + d * 14.0);
			lejos += cuerpo(mundo + tuerce + d * 36.0);
		}
		cerca /= float(vueltas);
		lejos /= float(vueltas);
		float propio = cuerpo(mundo);
		// Lenguas: el ruido corta la llama en tiras que suben.
		float lenguas = smoothstep(0.30, 0.75, n2 + 0.25 * sin(mundo.x * 0.07 + t * 5.0));
		float llama_lejos = smoothstep(0.05, 0.55, lejos) * (0.35 + 0.65 * lenguas);
		float llama_cerca = smoothstep(0.10, 0.70, cerca);
		float llama = max(llama_lejos * 0.85, llama_cerca) * (1.0 - propio * 0.9);
		// Colores: azul profundo afuera, celeste en medio, casi blanco pegado al cuerpo.
		vec3 hondo = vec3(0.02, 0.18, 0.95);
		vec3 medio = vec3(0.10, 0.62, 1.0);
		vec3 blanco = vec3(0.80, 0.97, 1.0);
		vec3 col = mix(hondo, medio, smoothstep(0.15, 0.65, llama));
		col = mix(col, blanco, smoothstep(0.75, 1.0, llama_cerca) * (0.55 + 0.45 * u_golpe));
		float alfa = clamp(llama * (0.78 + 0.22 * u_golpe), 0.0, 0.95);
		// Chispas que se desprenden de la llama y suben.
		vec2 g = vec2(mundo.x * 0.045, mundo.y * 0.045 + t * 2.6);
		vec2 c = floor(g);
		float h = azar(c);
		float chispa = 0.0;
		if (h > 0.90 && u_ligero < 0.5) {
			vec2 f = fract(g) - 0.5 - (vec2(azar(c + 3.1), azar(c + 7.7)) - 0.5) * 0.5;
			chispa = smoothstep(0.16, 0.0, length(f)) * (0.6 + 0.4 * sin(t * 7.0 + h * 50.0)) * smoothstep(0.0, 0.3, lejos + cerca * 0.5);
		}
		col = mix(col, blanco, chispa);
		alfa = max(alfa, chispa * 0.9);
		alfa *= u_fuerza;
		COLOR = vec4(col * alfa, alfa);
	}
}


// Para Ale: amarte me sale por puro instinto. Isra.
