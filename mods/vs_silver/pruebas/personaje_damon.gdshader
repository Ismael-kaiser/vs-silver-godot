shader_type canvas_item;
// Como se pintan los personajes en cada efecto de la sala de pruebas de Damon.
// 0 normal, 1 morado plano con filo claro, 2 lineart de color sobre relleno quemado, 3 silueta rosa,
// 4 sombreado frio con filo dorado, 5 silueta casi negra con los ojos normales y el iris encendido,
// 6 contraluz de fuego con ojos al blanco, 7 blanco, 8 negro, 9 sombra de espacio con filo calido.
// La mascara de ojos viene en otra hoja: se ubica con el recorte de cada cuadro (lo pasa el guion).
// Para Ale: te pintaria de todos los colores, pero ya los traes. Isra.
uniform int u_modo = 0;
uniform float u_tiempo = 0.0;
uniform vec3 u_linea_a = vec3(1.0, 0.1, 0.1);
uniform vec3 u_linea_b = vec3(1.0, 0.5, 0.0);
uniform vec3 u_sombra = vec3(1.0, 0.72, 0.76);
uniform sampler2D u_ojos : filter_linear, repeat_disable;
uniform vec4 u_region = vec4(0.0);
uniform vec2 u_margen = vec2(0.0);
uniform vec4 u_ojos_region = vec4(0.0);
uniform vec2 u_ojos_margen = vec2(0.0);
uniform vec3 u_luz_ojos = vec3(1.0, 0.9, 0.3);
uniform float u_filo = 3.0;
uniform float u_hd = 1.0;

float mascara(vec2 uv, vec2 hoja) {
	vec2 q = (uv * hoja - u_region.xy + u_margen) / u_hd - u_ojos_margen;
	if (q.x < 0.0 || q.y < 0.0 || q.x > u_ojos_region.z || q.y > u_ojos_region.w) {
		return 0.0;
	}
	vec4 m = texture(u_ojos, (q + u_ojos_region.xy) / vec2(textureSize(u_ojos, 0)));
	return m.r * m.a;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float luz = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float linea = 1.0 - smoothstep(0.10, 0.32, luz);
	vec2 px = TEXTURE_PIXEL_SIZE * u_filo * u_hd;
	float ojo = mascara(UV, vec2(textureSize(TEXTURE, 0)));
	float color_vivo = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	float vecino = min(min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
	float filo = clamp(1.0 - vecino, 0.0, 1.0) * c.a;
	vec3 col = c.rgb;
	if (u_modo == 1) {
		// Dos tonos de morado de borde duro, tinta mas oscura y un brillo blanco solo del lado de la luz.
		col = mix(vec3(0.30, 0.15, 0.56), vec3(0.55, 0.40, 0.86), step(0.50, luz));
		col = mix(col, vec3(0.17, 0.06, 0.36), step(0.5, linea));
		float de_lado = clamp(c.a - texture(TEXTURE, UV - vec2(px.x, px.y * 0.6)).a, 0.0, 1.0);
		col = mix(col, vec3(0.94, 0.90, 1.0), step(0.5, de_lado));
	} else if (u_modo == 2) {
		vec3 relleno = mix(u_sombra, vec3(1.0), smoothstep(0.30, 0.78, luz));
		vec3 trazo = mix(u_linea_a, u_linea_b, 0.5 + 0.5 * sin(UV.y * 90.0 + UV.x * 55.0 + u_tiempo * 2.5));
		col = mix(relleno, trazo, linea);
		vec3 arco = 0.5 + 0.5 * cos(u_tiempo * 3.0 + UV.y * 160.0 + vec3(0.0, 2.1, 4.2));
		col = mix(col, arco, filo * 0.55);
	} else if (u_modo == 3) {
		col = mix(vec3(1.0, 0.62, 0.62), vec3(1.0), smoothstep(0.5, 0.9, luz));
		col = mix(col, vec3(0.86, 0.26, 0.30), linea * 0.6);
	} else if (u_modo == 4) {
		col = c.rgb * vec3(0.60, 0.58, 0.86);
		col = mix(col, vec3(1.0, 0.95, 0.62), step(0.5, clamp(c.a - texture(TEXTURE, UV - vec2(0.0, px.y)).a, 0.0, 1.0)));
	} else if (u_modo == 5) {
		col = vec3(0.05, 0.05, 0.07) + filo * vec3(0.22);
		float pupila = max(smoothstep(0.18, 0.42, color_vivo), 1.0 - smoothstep(0.12, 0.35, luz));
		vec3 ojo_normal = c.rgb + u_luz_ojos * pupila * 0.9;
		col = mix(col, ojo_normal, ojo);
	} else if (u_modo == 6) {
		col = mix(vec3(0.02, 0.0, 0.0), vec3(0.42, 0.05, 0.0), smoothstep(0.2, 0.9, luz) * 0.6);
		col = mix(col, vec3(1.0, 0.62, 0.15), filo);
		col = mix(col, vec3(1.0, 0.97, 0.85), ojo);
	} else if (u_modo == 7) {
		col = vec3(1.0);
	} else if (u_modo == 8) {
		col = vec3(0.0);
	} else if (u_modo == 9) {
		col = vec3(0.02, 0.03, 0.05) + c.rgb * 0.10;
		col = mix(col, vec3(1.0, 0.80, 0.52), filo * 0.95);
		col = mix(col, c.rgb * 1.1 + u_luz_ojos * smoothstep(0.18, 0.42, color_vivo) * 0.6, ojo);
	}
	COLOR = vec4(col, c.a);
}
