shader_type canvas_item;
// Acabado de pantalla de la sala de pruebas, como pelicula de anime: resplandor de las luces altas, grano,
// barras de cine, un temblor minimo de proyector, el «glitch de frames», separacion de colores y destello.
// Para Ale: contigo nunca se me traba la imagen. Isra.
uniform sampler2D pantalla : hint_screen_texture, filter_linear, repeat_disable;
uniform float u_falla = 0.0;
uniform float u_aberracion = 0.0;
uniform float u_destello = 0.0;
uniform vec2 u_sacude = vec2(0.0);
uniform float u_resplandor = 1.0;
uniform float u_grano = 0.05;
uniform float u_barras = 0.085;
uniform float u_proporcion = 1.7778;
uniform float u_tiempo = 0.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float paso = floor(u_tiempo * 12.0);
	vec2 uv = SCREEN_UV + u_sacude + (vec2(azar(vec2(paso, 1.0)), azar(vec2(paso, 2.0))) - 0.5) * 0.0012;
	float columna = floor(uv.x * 130.0);
	float tira = azar(vec2(columna, paso));
	float arranque = azar(vec2(columna, paso + 1.0));
	float largo = 0.10 + 0.55 * azar(vec2(columna, paso + 2.0));
	float estirada = step(0.52, tira) * step(arranque, uv.y) * step(uv.y, arranque + largo) * step(0.02, u_falla);
	float franja = azar(vec2(floor(uv.y * 22.0), paso + 3.0));
	uv.y = mix(uv.y, arranque, estirada);
	uv.x += (franja - 0.5) * 0.10 * u_falla * step(0.62, franja);
	vec2 d = (uv - 0.5) * (u_aberracion + 0.0025) + vec2(0.010 * u_falla, 0.0);
	vec3 c = vec3(texture(pantalla, uv + d).r, texture(pantalla, uv).g, texture(pantalla, uv - d).b);
	// Resplandor: lo que pasa de cierto brillo se derrama alrededor.
	vec3 brillo = vec3(0.0);
	for (int i = 0; i < 10; i++) {
		float a = float(i) * 0.6283;
		vec2 dir = vec2(cos(a) / u_proporcion, sin(a));
		brillo += max(texture(pantalla, uv + dir * 0.010).rgb - 0.66, vec3(0.0));
		brillo += max(texture(pantalla, uv + dir * 0.026).rgb - 0.66, vec3(0.0)) * 0.7;
	}
	c += brillo * 0.16 * u_resplandor;
	c = mix(c, vec3(1.0), u_falla * 0.38);
	c = mix(c, vec3(0.03, 0.0, 0.01), step(0.93, tira) * estirada * u_falla);
	c += (azar(SCREEN_UV * 911.0 + paso * 7.0) - 0.5) * u_grano;
	c *= 1.0 - 0.22 * smoothstep(0.45, 0.95, length((SCREEN_UV - 0.5) * vec2(1.25, 1.0)));
	c = mix(c, vec3(1.0), clamp(u_destello, 0.0, 1.0));
	c *= 1.0 - min(1.0, step(SCREEN_UV.y, u_barras) + step(1.0 - u_barras, SCREEN_UV.y));
	COLOR = vec4(c, 1.0);
}
