shader_type canvas_item;
render_mode blend_add, unshaded;
// Luz de vitral: haces inclinados de colores que caen desde la ventana y se mueven despacio.
// Para Ale: contigo hasta la luz entra de colores. Isra.
uniform float u_fuerza = 0.0;
uniform float u_lado = 1.0;
uniform float u_tiempo = 0.0;
uniform vec3 u_a = vec3(0.35, 0.85, 1.0);
uniform vec3 u_b = vec3(1.0, 0.45, 0.75);
uniform vec3 u_c = vec3(1.0, 0.88, 0.4);

float h(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

float ruido(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(h(i), h(i + 1.0), f);
}

void fragment() {
	float y = UV.y;
	float x = UV.x - 0.5 - u_lado * y * 0.30;
	float ancho = 0.15 + y * 0.11;
	float dentro = smoothstep(ancho, ancho * 0.5, abs(x));
	float franja = ruido(x * 22.0 + u_tiempo * 0.16) * 0.65 + ruido(x * 61.0 - u_tiempo * 0.23) * 0.35;
	float cae = smoothstep(0.0, 0.07, y) * (1.0 - smoothstep(0.5, 1.0, y));
	float k = ruido(x * 9.0 + 3.0 + u_tiempo * 0.05);
	vec3 color = mix(mix(u_a, u_b, smoothstep(0.2, 0.5, k)), u_c, smoothstep(0.55, 0.9, k));
	COLOR = vec4(color, dentro * cae * (0.3 + 0.7 * franja) * u_fuerza);
}
