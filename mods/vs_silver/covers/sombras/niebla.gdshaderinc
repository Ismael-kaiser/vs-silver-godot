// Niebla con volumen: bancos de bruma que se arrastran junto al piso y se encienden cerca de la luz.
// Para Ale: contigo hasta la niebla se ve bonita. Isra.
uniform float u_proporcion = 1.0;
// Alto de la franja comparado con el del escenario entero, para que la bruma mida lo mismo en cualquier franja.
uniform float u_escala = 1.0;
uniform float u_fuerza = 0.0;
uniform float u_tiempo = 0.0;
uniform float u_piso = 0.72;
uniform float u_alto = 0.28;
uniform float u_semilla = 0.0;
uniform vec3 u_color = vec3(0.62, 0.62, 0.76);
uniform float u_ambiente = 1.0;
uniform vec2 u_luz = vec2(0.5, 0.3);
uniform vec3 u_color_luz = vec3(0.85, 0.92, 1.0);
uniform float u_brillo_luz = 0.0;

// Ruido ya dibujado en una textura que se repite: sale mucho mas barato que calcularlo en cada punto.
uniform sampler2D u_ruido : repeat_enable, filter_linear;

float capas(vec2 p) {
	return texture(u_ruido, p * 0.23).r;
}

// Remolino que tuerce la bruma (y, en la capa de atras, la luz que pasa por ella).
vec2 remolino(vec2 uv) {
	vec2 p = vec2(uv.x * u_proporcion, uv.y) * u_escala + u_semilla;
	return vec2(capas(p * 9.0 + vec2(u_tiempo * 0.22, 0.0)), capas(p * 9.0 + vec2(4.2, u_tiempo * 0.18))) - 0.5;
}

// Cuanta bruma hay en un punto (0 a 1), ya con su fuerza.
float bruma(vec2 uv, vec2 w) {
	vec2 p = vec2(uv.x * u_proporcion, uv.y) * u_escala + u_semilla;
	// Dos bancos que corren en sentidos contrarios (unos 120 y 65 px por segundo) y suben un poco; el borde de
	// arriba tambien rueda, para que se vea avanzar y no parezca una foto.
	float n = capas(p * vec2(7.0, 17.0) + w * 0.9 + vec2(u_tiempo * 0.26, u_tiempo * 0.10));
	float n2 = capas(p * vec2(15.0, 31.0) + w + vec2(-u_tiempo * 0.30, u_tiempo * 0.16));
	float rueda = capas(vec2(p.x * 5.0 - u_tiempo * 0.16, u_tiempo * 0.12)) - 0.5;
	float altura = (u_piso - uv.y) / u_alto + rueda * 0.45;
	float perfil = smoothstep(1.0, 0.0, altura) * smoothstep(-0.35, 0.0, altura);
	return clamp((n * 0.7 + n2 * 0.3) * 1.5 - 0.35 + perfil * 0.4, 0.0, 1.0) * perfil * u_fuerza;
}

// Cuanta luz le llega a la bruma: un resplandor alrededor de la ventana y el haz que baja de ella.
float luz_en(vec2 uv) {
	vec2 d = (uv - u_luz) * vec2(u_proporcion, 1.0) * u_escala;
	return exp(-length(d) * 4.5) * 0.9 + exp(-abs(d.x) * 7.0) * smoothstep(0.0, 0.08, d.y) * 0.35;
}

vec3 color_bruma(float luz) {
	return u_color * u_ambiente + u_color_luz * luz * u_brillo_luz;
}
