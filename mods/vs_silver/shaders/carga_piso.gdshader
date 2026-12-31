shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Piso de la pantalla de carga: una rejilla de neon que corre hacia la camara y se pierde en el horizonte.
// u_avance son los metros recorridos; u_carga (0 a 1) manda una ola de luz que llega mas lejos conforme carga.
uniform float u_tiempo = 0.0;
uniform float u_avance = 0.0;
uniform float u_carga = 0.0;
varying vec3 v_mundo;
void vertex() { v_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(v_mundo.x, v_mundo.z + u_avance) / 2.0;
	vec2 ancho = fwidth(p);
	vec2 g = abs(fract(p - 0.5) - 0.5) / max(ancho, vec2(0.0001));
	// Lejos las lineas se juntan: se apagan antes de volverse una mancha.
	float fina = 1.0 - smoothstep(0.25, 0.60, max(ancho.x, ancho.y));
	float linea = (1.0 - min(min(g.x, g.y) / 1.4, 1.0)) * fina;
	float lejos = length(v_mundo.xz - CAMERA_POSITION_WORLD.xz);
	float cerca = exp(-lejos * 0.030);
	vec3 tono = mix(vec3(1.0, 0.20, 0.80), vec3(0.20, 0.92, 1.0), cerca);
	vec3 col = vec3(0.004, 0.0, 0.014) + tono * linea * (0.18 + 0.95 * cerca);
	// Ola de luz que recorre la rejilla hacia el horizonte.
	float ola = fract(u_tiempo * 0.22);
	float d = (lejos - ola * (30.0 + 90.0 * u_carga)) / 3.0;
	col += tono * linea * exp(-d * d) * 1.2;
	// Bruma del horizonte, del color del cielo.
	col = mix(col, vec3(0.10, 0.015, 0.12), (1.0 - exp(-lejos * 0.012)) * 0.80);
	// El 3D trabaja en luz lineal: sin esto los colores salen lavados.
	ALBEDO = pow(col, vec3(2.2));
}
