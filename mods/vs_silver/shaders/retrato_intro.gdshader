shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Retrato de un creador en la presentacion: la foto dentro de un aro de luz que se cierra al encenderse,
// con un arco celeste que le da vueltas y un resplandor detras.
uniform sampler2D u_foto : source_color, filter_linear_mipmap, repeat_disable;
uniform float u_llega = 0.0;
uniform float u_destello = 0.0;
uniform float u_tiempo = 0.0;
uniform float u_redondo = 0.0;
uniform float u_alfa = 1.0;
const vec3 CELESTE = vec3(0.16, 0.68, 1.0);
void fragment() {
	// La foto ocupa el centro del cuadro: q va de -0.5 a 0.5 sobre ella.
	vec2 q = (UV - 0.5) * 1.6;
	float r = length(q);
	float crece = mix(0.72, 1.0, u_llega);
	vec2 uv = q / crece + 0.5;
	vec4 foto = texture(u_foto, uv);
	float dentro = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	foto.a *= dentro * mix(1.0, smoothstep(0.500, 0.485, r / crece), u_redondo) * u_llega;
	float vuelta = fract(atan(q.x, -q.y) / 6.2832 + 1.0);
	float radio = 0.565;
	float aro = smoothstep(0.013, 0.004, abs(r - radio)) * step(vuelta, u_llega);
	float giro = fract(vuelta - u_tiempo * 0.11);
	float arco = smoothstep(0.018, 0.006, abs(r - radio - 0.045)) * (smoothstep(0.18, 0.0, giro) + 0.5 * smoothstep(0.08, 0.0, abs(giro - 0.5))) * u_llega;
	float halo = exp(-r * r * 6.0) * (0.20 * u_llega + 0.9 * u_destello);
	float fuerza = aro + arco * 1.3 + halo;
	vec3 luz = (vec3(1.0) * aro + CELESTE * (arco * 1.3 + halo)) / max(fuerza, 0.001);
	float a_luz = clamp(fuerza, 0.0, 1.0);
	ALBEDO = mix(luz, foto.rgb, foto.a);
	ALPHA = (foto.a + a_luz * (1.0 - foto.a)) * u_alfa;
}
// Para Ale: tu cara es la unica que no necesita aro de luz para brillar. Isra.
