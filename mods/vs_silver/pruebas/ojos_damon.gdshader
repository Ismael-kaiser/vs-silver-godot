shader_type canvas_item;
render_mode blend_add, unshaded;
// Resplandor de los ojos: un halo suave alrededor de la mascara de ojos (el ojo en si lo pinta personaje_damon).
// Para Ale: asi me brillan los ojos cuando te veo. Isra.
uniform vec3 u_color = vec3(1.0);
uniform float u_fuerza = 0.0;

void fragment() {
	vec4 m = texture(TEXTURE, UV);
	float halo = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		vec2 d = vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE;
		vec4 cerca = texture(TEXTURE, UV + d * 5.0);
		vec4 lejos = texture(TEXTURE, UV + d * 11.0);
		halo += cerca.r * cerca.a * 0.08 + lejos.r * lejos.a * 0.045;
	}
	COLOR = vec4(u_color, clamp(halo, 0.0, 1.0) * (1.0 - m.r * m.a) * u_fuerza);
}
