shader_type canvas_item;
render_mode blend_add;
// Luces de la presentacion, sumadas encima del lugar en 3D: horizonte, rayos desde un punto y columnas que barren.
// u_fuerza las prende y apaga enteras (relampagos).
uniform float u_fuerza = 0.0;
uniform float u_tiempo = 0.0;
uniform vec2 u_medida = vec2(1280.0, 720.0);
uniform vec2 u_foco = vec2(0.5, 0.6);
uniform float u_rayos = 0.0;
uniform float u_resplandor = 0.0;
uniform float u_horizonte = 0.0;
uniform float u_ancho_horizonte = 0.5;
uniform float u_columnas = 0.0;
uniform float u_niebla = 0.3;
uniform vec3 u_tono = vec3(0.35, 0.60, 1.0);
uniform float u_golpe = 0.0;

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}
float nube(vec2 p) { return ruido(p) * 0.6 + ruido(p * 2.2 + 4.1) * 0.27 + ruido(p * 4.6 + 9.7) * 0.13; }

void fragment() {
	float aspecto = u_medida.x / u_medida.y;
	vec2 p = vec2((UV.x - 0.5) * aspecto, UV.y);
	vec2 foco = vec2((u_foco.x - 0.5) * aspecto, u_foco.y);
	vec2 d = p - foco;
	float lejos = length(d);
	float niebla = nube(vec2(p.x * 2.2 - u_tiempo * 0.10, p.y * 3.4 + u_tiempo * 0.05));
	float ang = atan(d.y, d.x);
	// Dos juegos de rayos que giran en contra. El coseno y el seno evitan la costura del angulo.
	vec2 giro = vec2(cos(ang), sin(ang));
	float r1 = ruido(giro * 7.0 + vec2(u_tiempo * 0.16, 3.0));
	float r2 = ruido(giro * 15.0 - vec2(u_tiempo * 0.24, 8.0));
	float rayos = smoothstep(0.38, 0.95, r1 * 0.62 + r2 * 0.44) * exp(-lejos * 1.35) * (0.55 + 0.6 * niebla);
	float resplandor = exp(-lejos * 3.4) + 0.30 * exp(-lejos * 1.3);
	float linea = exp(-abs(p.y - foco.y) * 150.0) + 0.32 * exp(-abs(p.y - foco.y) * 14.0);
	linea *= smoothstep(u_ancho_horizonte, u_ancho_horizonte * 0.15, abs(d.x));
	float col1 = pow(0.5 + 0.5 * sin(p.x * 5.0 + p.y * 1.3 + u_tiempo * 0.7), 7.0);
	float col2 = pow(0.5 + 0.5 * sin(p.x * 8.3 - p.y * 1.7 - u_tiempo * 0.9 + 1.7), 9.0);
	float columnas = (col1 + 0.7 * col2) * (1.0 - UV.y * 0.75) * (0.45 + 0.8 * niebla);
	float luz = (rayos * u_rayos * 1.5 + resplandor * u_resplandor + linea * u_horizonte + columnas * u_columnas * 0.55) * (1.0 + 0.7 * u_golpe);
	vec3 col = u_tono * luz + vec3(1.0) * pow(clamp(luz, 0.0, 1.4), 2.6) * 0.55;
	col += u_tono * 0.10 * u_niebla * niebla * niebla;
	COLOR = vec4(max(col, vec3(0.0)) * u_fuerza, 1.0);
}
