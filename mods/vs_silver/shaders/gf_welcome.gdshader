shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Girlfriend en el Welcome, de noche: casi todo su cuerpo queda en sombra y la alumbran dos luces de neon,
// celeste por la izquierda (el letrero) y magenta por la derecha. Su contorno brilla como un tubo de neon.
// Una lampara tenue la alumbra de frente para que se alcance a ver.
// De las bocinas para arriba se mece y brinca con el ritmo.
uniform sampler2D u_hoja : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 u_lugar = vec2(0.0);
uniform vec2 u_tam = vec2(673.0, 517.0);
uniform float u_pulso = 0.0;
uniform float u_mece = 0.0;
uniform float u_brinca = 0.0;
uniform float u_tiempo = 0.0;
// Lampara tenue que la alumbra de frente, desde donde esta la camara.
uniform float u_lampara = 0.40;
const vec3 LAMPARA = vec3(1.0, 0.88, 0.70);
const vec3 CELESTE = vec3(0.10, 0.85, 1.0);
const vec3 MAGENTA = vec3(1.0, 0.12, 0.78);
vec4 lee(vec2 px, vec2 hoja) { return texture(u_hoja, (u_lugar + clamp(px, vec2(0.5), u_tam - 0.5)) / hoja); }
// Que tan descubierto esta un punto hacia un lado: 1 en la orilla que mira a la luz, 0 bien adentro.
float abierto(vec2 px, vec2 hacia, vec2 hoja) {
	float h = u_tam.y;
	return ((1.0 - lee(px + hacia * h * 0.012, hoja).a) * 1.3 + (1.0 - lee(px + hacia * h * 0.032, hoja).a) + (1.0 - lee(px + hacia * h * 0.065, hoja).a) * 0.7) / 3.0;
}
void fragment() {
	vec2 hoja = vec2(textureSize(u_hoja, 0));
	vec2 px = UV * u_tam;
	float arriba = smoothstep(0.55, 0.06, UV.y);
	px.x -= u_mece * arriba * u_tam.y * 0.038;
	px.y += u_brinca * arriba * u_tam.y * 0.029;
	vec4 c = lee(px, hoja);
	float gris = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 vivo = max(mix(vec3(gris), c.rgb, 1.32), vec3(0.0));
	vivo = mix(vivo, vivo * vivo * (3.0 - 2.0 * min(vivo, vec3(1.0))), 0.45);
	// El tubo parpadea de vez en cuando, como lampara vieja.
	float tic = floor(u_tiempo * 14.0);
	float falla = step(0.93, fract(sin(tic * 12.9898) * 43758.5453)) * step(0.55, fract(sin(floor(u_tiempo * 0.7) * 78.233) * 9631.7));
	float tubo = (1.0 - 0.55 * falla) * (0.78 + 0.5 * u_pulso);
	vec2 izq = normalize(vec2(-0.86, -0.50));
	vec2 der = normalize(vec2(0.90, -0.42));
	float luz_c = abierto(px, izq, hoja);
	float luz_m = abierto(px, der, hoja);
	// Sombra: lo que no mira a ninguna luz se queda casi a oscuras, mas hacia abajo.
	float penumbra = mix(0.07, 0.17, arriba);
	vec3 total = vivo * penumbra * vec3(0.55, 0.70, 1.0);
	total += vivo * CELESTE * luz_c * 1.25 * tubo;
	total += vivo * MAGENTA * luz_m * 0.95 * tubo;
	// Lampara de frente: un circulo suave de luz calida, mas fuerte en el centro y casi nada en las orillas.
	float foco = smoothstep(0.78, 0.10, length((UV - vec2(0.5, 0.42)) * vec2(1.15, 1.0)));
	total += vivo * LAMPARA * u_lampara * foco;
	// Filo encendido justo en la orilla.
	float h = u_tam.y;
	float filo_c = 1.0 - lee(px + izq * h * 0.006, hoja).a;
	float filo_m = 1.0 - lee(px + der * h * 0.006, hoja).a;
	total += (CELESTE * filo_c * 1.7 + MAGENTA * filo_m * 1.3) * tubo;
	// Halo por fuera del dibujo: el resplandor del tubo en el aire.
	float cerca = 0.0;
	float lado = 0.0;
	for (int i = 0; i < 8; i++) {
		float giro = float(i) * 0.7854;
		vec2 d = vec2(cos(giro), sin(giro));
		float a1 = lee(px + d * h * 0.011, hoja).a;
		float a2 = lee(px + d * h * 0.026, hoja).a;
		cerca += a1 * 0.085 + a2 * 0.04;
		lado += (a1 + a2) * d.x;
	}
	vec3 halo = mix(MAGENTA, CELESTE, smoothstep(-0.6, 0.6, lado)) * cerca * tubo;
	ALBEDO = mix(halo * 1.6, total, c.a);
	ALPHA = max(c.a, min(1.0, cerca * 0.9) * (1.0 - c.a));
}
// Para Ale: tu risa se ve asi de viva en mi cabeza. Isra.
