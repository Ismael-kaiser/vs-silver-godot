shader_type canvas_item;
render_mode blend_add;
// Una placa de ambiente de la intro (humo o nubes): se suma a la luz, se desliza despacio y toma su tono.
uniform sampler2D u_hoja : repeat_enable, filter_linear;
uniform vec2 u_corre = vec2(0.0);
uniform vec2 u_escala = vec2(1.0);
uniform float u_fuerza = 0.0;
uniform vec3 u_tono = vec3(0.6, 0.8, 1.0);
// Donde esta la luz (0 a 1): cerca de ella la placa se enciende mas.
uniform vec2 u_foco = vec2(0.5, 0.5);
uniform float u_cerca = 0.0;
void fragment() {
	vec3 c = texture(u_hoja, (UV - 0.5) * u_escala + 0.5 + u_corre).rgb;
	float d = distance(UV, u_foco);
	float luz = mix(1.0, exp(-d * d * 5.0) * 1.8 + 0.25, u_cerca);
	// Las orillas se apagan para que no se note el borde de la placa.
	float orilla = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.88, UV.y);
	COLOR = vec4(c * u_tono * u_fuerza * luz * orilla, 1.0);
}
