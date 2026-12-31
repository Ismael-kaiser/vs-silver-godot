shader_type canvas_item;
// Pedido de Damon: unas pocas estrellas tranquilas que titilan en la parte alta y oscura del cielo.
// Va en la misma pieza del cielo (no es otra pasada): quedan detras de nubes, edificios y personajes,
// y se esconden con el cielo cuando otro fondo lo tapa. Donde el cielo es claro (sol, nubes) no hay.
uniform float u_tiempo = 0.0;
uniform float u_fuerza = 0.8;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	// COLOR ya trae el cielo pintado con su tinte.
	float gris = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	// Solo arriba y solo en lo oscuro: se apagan hacia el horizonte y hacia la luz.
	float donde = (1.0 - smoothstep(0.30, 0.62, gris)) * (1.0 - smoothstep(0.32, 0.50, UV.y));
	if (donde > 0.0) {
		vec2 celda = UV * vec2(60.0, 36.0);
		vec2 i = floor(celda);
		float suerte = azar(i);
		// Una de cada ocho celdas lleva estrella, en un lugar propio de la celda.
		if (suerte > 0.875) {
			vec2 lugar = vec2(azar(i + 7.3), azar(i + 19.1)) * 0.6 + 0.2;
			float d = length(fract(celda) - lugar);
			float punto = 1.0 - smoothstep(0.015, 0.075, d);
			// Cada una respira despacio, a su ritmo (una vuelta cada 4 a 10 segundos).
			float titila = 0.55 + 0.45 * sin(u_tiempo * (0.6 + 1.0 * azar(i + 3.1)) + suerte * 40.0);
			COLOR.rgb += vec3(0.92, 0.96, 1.0) * punto * titila * donde * u_fuerza;
		}
	}
}
