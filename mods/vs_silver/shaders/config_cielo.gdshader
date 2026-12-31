shader_type canvas_item;
// Fondo vivo de Configuracion: noche negra con estrellas y las auroras del Welcome, del color de cada pestana, y un
// piso que las refleja. A la izquierda se apaga para que las letras se lean.
uniform sampler2D u_auroras : filter_linear, repeat_disable;
uniform float u_tiempo = 0.0;
uniform float u_pulso = 0.0;
uniform vec3 u_color = vec3(0.37, 0.90, 1.0);
uniform float u_aspecto = 1.7778;
const float SUELO = 0.80;
float azar(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec3 cielo(vec2 p) {
	vec2 a = vec2(0.10 + 0.80 * p.x, 0.08 + 0.90 * p.y);
	vec2 paso = 1.5 / vec2(textureSize(u_auroras, 0));
	vec3 aurora = texture(u_auroras, a).rgb * 0.2;
	for (int i = 0; i < 8; i++) {
		float giro = float(i) * 0.7854;
		aurora += texture(u_auroras, a + vec2(cos(giro), sin(giro)) * paso * (i % 2 == 0 ? 1.0 : 2.0)).rgb * 0.1;
	}
	aurora *= aurora * 2.6;
	aurora = mix(aurora, u_color * dot(aurora, vec3(0.40, 0.45, 0.40)) * 1.5, 0.62);
	vec2 g = vec2(p.x * u_aspecto, p.y) * 26.0;
	vec2 c = floor(g);
	float r = azar(c);
	vec2 q = fract(g) - vec2(0.25 + 0.5 * azar(c + 3.7), 0.25 + 0.5 * azar(c + 9.1));
	float brilla = step(0.72, r) * smoothstep(0.035 + 0.06 * pow(fract(r * 57.0), 4.0), 0.0, length(q)) * (0.35 + 0.9 * fract(r * 23.0)) * (0.55 + 0.45 * sin(u_tiempo * (1.0 + 3.0 * fract(r * 91.0)) + r * 60.0));
	return aurora + vec3(0.8, 0.9, 1.0) * brilla;
}
void fragment() {
	vec2 p = vec2(UV.x, UV.y / SUELO);
	vec3 col;
	if (p.y < 1.0) {
		col = cielo(p) + u_color * 0.10 * exp((p.y - 1.0) * 9.0);
	} else {
		float baja = (UV.y - SUELO) / (1.0 - SUELO);
		float onda = sin(baja * 40.0 - u_tiempo * 1.6) * 0.004 * baja;
		col = cielo(vec2(UV.x + onda, 1.0 - baja * 0.75)) * (0.50 - 0.34 * baja);
		col += u_color * (0.16 + 0.10 * u_pulso) * exp(-baja * 7.0);
		// Luz bajo los pies de quien este en el escenario.
		vec2 charco = vec2((UV.x - 0.845) * u_aspecto, (baja - 0.45) * 0.42);
		col += u_color * (0.30 + 0.25 * u_pulso) * exp(-dot(charco, charco) * 26.0);
	}
	col *= mix(0.17, 1.0, smoothstep(0.50, 0.84, UV.x)) * (1.0 + 0.12 * u_pulso);
	COLOR = vec4(col, 1.0);
}
// Para Ale: hasta los ajustes tienen un cielo para ti. Isra.
