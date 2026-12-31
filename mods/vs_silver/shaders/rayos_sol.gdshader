shader_type canvas_item;
render_mode blend_disabled;
// Rayos de sol de VS Silver, redisenados para Godot (pedido del usuario; el original era un dibujo fijo, rayos.png).
// Luz volumetrica de verdad: desde cada punto de la pantalla se camina hacia el sol sumando la luz que hay en el
// camino. Lo que tapa al sol (edificios, barandal) corta los rayos y deja su sombra en el aire.
// La pantalla ya dibujada, achicada (la pone el guion). Los rayos son luz suave: se calculan a media resolucion.
uniform sampler2D pantalla : filter_linear, repeat_disable;
// Donde esta el sol, en partes de pantalla.
uniform vec2 u_sol = vec2(0.5, 0.3);
uniform float u_fuerza = 0.0;
uniform vec3 u_color = vec3(1.0, 0.84, 0.54);
uniform float u_tiempo = 0.0;
uniform float u_aspecto = 1.7778;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(azar(vec2(i, 0.0)), azar(vec2(i + 1.0, 0.0)), f);
}

void fragment() {
	COLOR = vec4(0.0);
	if (u_fuerza > 0.001) {
		vec2 uv = UV;
		vec2 d = (uv - u_sol) * vec2(u_aspecto, 1.0);
		float lejos = length(d);
		// Lejos del sol la luz ya no se nota: ahi no se calcula nada.
		float alcance = 1.0 - smoothstep(0.45, 0.85, lejos);
		if (alcance > 0.0) {
		vec2 paso = (u_sol - uv) / 8.0;
		// Un corrimiento distinto en cada pixel esconde los escalones entre muestras.
		vec2 p = uv + paso * azar(floor(UV * 640.0));
		float peso = 1.0;
		vec3 suma = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			vec3 m = texture(pantalla, clamp(p, vec2(0.001), vec2(0.999))).rgb;
			// Solo lo muy claro (el sol y el cielo junto a el) es luz; lo demas la tapa.
			// Umbral alto: la pantalla que se lee ya trae los rayos del cuadro anterior; asi no se suman sobre si mismos.
			suma += max(m - 0.74, 0.0) * peso;
			peso *= 0.86;
			p += paso;
		}
		// Los haces no son parejos: unos mas fuertes que otros, y cambian despacio.
		float angulo = atan(d.y, d.x);
		float haces = 0.70 + 0.30 * ruido(angulo * 7.0 + u_tiempo * 0.10) + 0.20 * ruido(angulo * 19.0 - u_tiempo * 0.16);
		vec3 rayos = suma / 8.0 * 3.2 * haces * exp(-lejos * 1.6);
		// Resplandor del aire alrededor del sol.
		float aire = exp(-lejos * lejos * 12.0) * 0.12 + exp(-lejos * 4.5) * 0.03;
		vec3 luz = (rayos + aire) * u_color * u_fuerza * alcance;
		COLOR = vec4(min(luz, vec3(0.85)), 1.0);
		}
	}
}
