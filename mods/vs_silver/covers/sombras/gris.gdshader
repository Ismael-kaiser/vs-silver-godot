shader_type canvas_item;
render_mode unshaded;
// Capa de hasta arriba, sobre las notas y las barras: dobla el espacio alrededor de la rival (la misma distorsion
// de Silver en Spatial Power, luz.gdshader) y vuelve todo blanco y negro en el intermedio de la luna.
// Para Ale: sin ti todo se veria asi, en blanco y negro. Isra.
uniform sampler2D u_pantalla : hint_screen_texture, filter_linear, repeat_disable;
uniform float u_gris = 0.0;
uniform vec2 u_hoyo = vec2(0.5);
uniform float u_hoyo_ancho = 0.6;
uniform float u_deforma = 0.0;
uniform float u_tiempo = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	if (u_deforma > 0.0) {
		vec2 h = (uv - u_hoyo) * vec2(1.7778, 1.0);
		float r = length(h) / u_hoyo_ancho;
		float cerca = exp(-r * r * 1.1) * u_deforma;
		// Anillos que respiran hacia afuera, un remolino leve y calor que sube.
		vec2 rad = h / max(length(h), 0.001);
		float onda_h = sin(r * 9.0 - u_tiempo * 5.5);
		vec2 mueve = rad * onda_h * 0.011 + vec2(-rad.y, rad.x) * 0.010 * sin(u_tiempo * 1.3 + r * 2.5);
		mueve += vec2(sin(uv.y * 46.0 + u_tiempo * 6.0), cos(uv.x * 38.0 - u_tiempo * 5.0)) * 0.0028;
		uv += mueve * cerca * smoothstep(0.0, 0.35, r) * vec2(0.5625, 1.0);
	}
	vec3 c = texture(u_pantalla, uv).rgb;
	COLOR = vec4(mix(c, vec3(dot(c, vec3(0.299, 0.587, 0.114))), u_gris), 1.0);
}
