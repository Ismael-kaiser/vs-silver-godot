shader_type canvas_item;
render_mode blend_premul_alpha;
// Destello de lente de VS Silver, redisenado para Godot (pedido del usuario; el original era destello.frag).
// Imita lo que hace un lente de camara con el sol de frente: una fila de reflejos con la forma del diafragma
// (hexagonos) a lo largo de la linea que une el sol con el centro de la pantalla, cada uno con su borde de
// colores, un aro de arcoiris, y una raya horizontal de luz. Queda detras de los personajes.
// Mismos uniforms que antes: u_centro va del sol al centro de la pantalla, en pixeles.
uniform vec2 u_medida = vec2(3200.0, 1800.0);
uniform vec2 u_centro = vec2(0.0);
uniform float u_fuerza = 0.0;
uniform float u_zoom = 1.0;
uniform float u_tiempo = 0.0;

vec3 arcoiris(float t) {
	return clamp(0.5 + 0.75 * cos(6.2832 * (t + vec3(0.0, 0.33, 0.67))), 0.0, 1.0);
}

// Distancia a un hexagono (la forma del diafragma), en radios.
float hexagono(vec2 p) {
	p = abs(p);
	return max(p.x * 0.866 + p.y * 0.5, p.y);
}

// Un reflejo del diafragma: disco tenue con la orilla mas marcada. Devuelve tambien que tan cerca del borde cae.
vec2 reflejo(vec2 p, float radio) {
	float d = hexagono(p / radio);
	return vec2((1.0 - smoothstep(0.80, 1.0, d)) * (0.45 + 0.55 * smoothstep(0.55, 0.98, d)), d);
}

void fragment() {
	// q: pixeles desde el punto espejo del sol. El sol queda en -2 * u_centro y el centro de la pantalla en -u_centro.
	vec2 q = (UV - 0.5) * u_medida * u_zoom;
	float recorrido = length(u_centro);
	vec2 eje = u_centro / max(recorrido, 1.0);
	// Con el sol al centro no hay destello; crece al apartarse.
	float apertura = smoothstep(8.0, 95.0, recorrido);
	vec3 luz = vec3(0.0);

	// Fila de reflejos: donde cae cada uno (0 = sol, 0.5 = centro de pantalla, 1 = punto espejo), tamano, fuerza y tono.
	const int N = 5;
	float donde[N] = float[N](0.34, 0.58, 0.80, 1.04, 1.22);
	float radio[N] = float[N](10.0, 6.0, 24.0, 36.0, 15.0);
	float fuerza[N] = float[N](0.16, 0.20, 0.08, 0.06, 0.12);
	for (int i = 0; i < N; i++) {
		vec2 p = q + 2.0 * u_centro * (1.0 - donde[i]);
		// Solo se calcula cerca de cada reflejo.
		if (abs(p.x) < radio[i] * 1.2 && abs(p.y) < radio[i] * 1.2) {
			vec2 f = reflejo(p, radio[i]);
			// El borde de cada reflejo se abre en colores, como en un lente real.
			vec3 tono = mix(vec3(1.0), arcoiris(0.08 + float(i) * 0.19 + f.y * 0.35), 0.35 + 0.45 * smoothstep(0.5, 1.0, f.y));
			luz += tono * f.x * fuerza[i];
		}
	}

	// Aro de arcoiris alrededor del punto espejo, mas fuerte del lado que mira al sol.
	float lejos = length(q);
	float banda = (lejos - 64.0) / 9.0;
	float arco = smoothstep(-0.55, 0.8, dot(q / max(lejos, 1.0), -eje));
	luz += vec3(exp(-(banda - 1.0) * (banda - 1.0)), exp(-banda * banda), exp(-(banda + 1.0) * (banda + 1.0))) * 0.26 * arco;

	// Raya horizontal de luz por el centro de la pantalla, que respira despacio.
	vec2 r = q + u_centro;
	float raya = exp(-abs(r.y) / 2.2) * exp(-abs(r.x) / 210.0);
	luz += vec3(0.55, 0.78, 1.0) * raya * (0.10 + 0.03 * sin(u_tiempo * 1.7));

	luz *= apertura;
	vec2 o = abs(UV - 0.5) * 2.0;
	luz *= (1.0 - smoothstep(0.75, 1.0, o.x)) * (1.0 - smoothstep(0.75, 1.0, o.y));
	vec3 emision = clamp(luz * u_fuerza, 0.0, 0.91);
	COLOR = vec4(emision, max(emision.r, max(emision.g, emision.b)));
}
