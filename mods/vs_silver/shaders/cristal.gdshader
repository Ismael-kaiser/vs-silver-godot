shader_type canvas_item;
// Vidrio negro mate de la pausa: oscuro y translucido, sin brillos, con un borde claro fino.
// La pieza es un paralelogramo dentro de su rectangulo.
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 u_medida = vec2(276.0, 52.0);
uniform float u_inclina = 20.0;
uniform float u_borde = 1.5;
uniform float u_borde_alfa = 0.32;
uniform vec4 u_color : source_color = vec4(0.03, 0.035, 0.045, 0.6);
// Cuanto se difumina lo que hay detras (0 = nada).
uniform float u_difumina = 0.0;
// Pedido de Damon: rayos de luz como bajo el agua, desde la esquina de arriba a la derecha, y un mar de luces
// mas abajo, en blanco y azul oscuro. u_mar es su fuerza (0 = sin efecto); u_foco, de donde salen los rayos.
uniform float u_mar = 0.0;
uniform vec2 u_foco = vec2(442.0, 10.0);
uniform float u_horizonte = 215.0;

float azar(vec2 n) {
	return fract(sin(dot(n, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(float x, float fila) {
	float i = floor(x);
	float f = fract(x);
	return mix(azar(vec2(i, fila)), azar(vec2(i + 1.0, fila)), f * f * (3.0 - 2.0 * f));
}

// Rayos: franjas de luz que abren en abanico y se mecen despacio.
vec3 rayos(vec2 p) {
	vec2 q = p - u_foco + vec2(-30.0, 90.0);
	float lejos = length(q);
	float ang = atan(q.x, q.y);
	float anchos = ruido(ang * 7.0 + TIME * 0.10, 1.0) * ruido(ang * 13.0 - TIME * 0.16, 2.0);
	float finos = ruido(ang * 31.0 + TIME * 0.22, 3.0) * ruido(ang * 19.0 - TIME * 0.13, 4.0);
	float haz = smoothstep(0.10, 0.75, anchos) + 0.55 * smoothstep(0.18, 0.85, finos);
	float cae = exp(-lejos / 215.0);
	return mix(vec3(0.05, 0.15, 0.62), vec3(1.0), smoothstep(0.22, 0.72, cae)) * (haz * 1.5 + 0.22) * cae;
}

float ruido2(vec2 n) {
	vec2 i = floor(n);
	vec2 f = fract(n);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Mar de luces: agua oscura con manchas de luz que ondulan, y puntos finos que solo brillan dentro de ellas.
// rayo es cuanta luz cae ahi: donde llegan los rayos el mar se enciende mas.
vec3 mar_de_luces(vec2 p, float rayo) {
	// El horizonte sube y baja con el oleaje: nunca es una linea recta.
	float baja = p.y - u_horizonte - 11.0 * sin(p.x * 0.011 + TIME * 0.22) - 6.0 * sin(p.x * 0.027 - TIME * 0.31);
	float cerca = clamp(baja / 200.0, 0.0, 1.0);
	float cubre = smoothstep(-6.0, 48.0, baja) * (1.0 - smoothstep(120.0, 205.0, baja));
	vec3 luz = vec3(0.03, 0.09, 0.36) * exp(-abs(baja - 14.0) / 62.0) * 0.45;
	if (cubre <= 0.0) {
		return luz;
	}
	// Plano del agua en perspectiva: lejos se aprieta, cerca se abre.
	float hondo = 1.0 / (0.16 + cerca);
	vec2 agua = vec2((p.x - u_foco.x * 0.55) * hondo * 0.0085, hondo * 2.1 + TIME * 0.16);
	float olas = ruido2(agua + 0.6 * vec2(ruido2(agua * 0.7 + TIME * 0.06), 0.0)) * 0.65 + ruido2(agua * 2.3 - vec2(TIME * 0.07, 0.0)) * 0.35;
	float mancha = smoothstep(0.42, 0.82, olas);
	luz += mix(vec3(0.02, 0.09, 0.50), vec3(0.55, 0.68, 1.0), mancha * mancha) * mancha * 0.42 * cubre;
	// Puntos finos en tres tamanos.
	for (int i = 0; i < 3; i++) {
		float paso = 9.0 + 8.0 * float(i);
		vec2 q = vec2(p.x + 5.0 * sin(TIME * 0.3 + float(i)), baja * 1.5 + 6.0 * sin(p.x * 0.02 + TIME * 0.5 + float(i) * 2.0)) / paso;
		vec2 celda = floor(q);
		float a = azar(celda + float(i) * 17.0);
		float b = azar(celda.yx + float(i) * 31.0);
		vec2 d2 = (fract(q) - 0.3 - 0.4 * vec2(a, b)) * paso / vec2(1.0, 1.5);
		float talla = (0.75 + 0.35 * float(i)) * (0.7 + 0.6 * b);
		float punto = exp(-dot(d2, d2) / (talla * talla));
		float late = 0.55 + 0.45 * sin(TIME * (0.6 + a * 1.4) + b * 40.0);
		luz += mix(vec3(0.18, 0.36, 0.95), vec3(1.0), smoothstep(0.25, 0.6, b)) * punto * late * step(0.45, a) * smoothstep(0.30, 0.75, olas) * cubre;
	}
	return luz * (0.65 + 2.2 * rayo);
}

void fragment() {
	vec2 p = UV * u_medida;
	float k = u_medida.y / length(vec2(u_inclina, u_medida.y));
	float izq = (p.x - u_inclina * (1.0 - UV.y)) * k;
	float der = (u_medida.x - u_inclina * UV.y - p.x) * k;
	float d = min(min(izq, der), min(p.y, u_medida.y - p.y));
	float suave = max(fwidth(izq), 0.0001);
	float forma = clamp(d / suave + 0.5, 0.0, 1.0);
	float borde = (1.0 - clamp((d - u_borde) / suave + 0.5, 0.0, 1.0)) * u_borde_alfa;
	vec3 color = u_color.rgb;
	float alfa = u_color.a;
	if (u_difumina > 0.0) {
		color = mix(textureLod(pantalla, SCREEN_UV, u_difumina).rgb, color, alfa);
		alfa = 1.0;
	}
	if (u_mar > 0.0) {
		// Fondo azul profundo que se va perdiendo en el negro mate.
		color = mix(color, vec3(0.010, 0.018, 0.060), 0.72 * (1.0 - smoothstep(190.0, 420.0, p.y)));
		vec3 haces = rayos(p);
		color += (haces + mar_de_luces(p, haces.b)) * u_mar;
	}
	// El borde se encima sobre el vidrio.
	float total = borde + alfa * (1.0 - borde);
	color = (vec3(0.92, 0.95, 1.0) * borde + color * alfa * (1.0 - borde)) / max(total, 0.0001);
	COLOR = vec4(color, total * forma * COLOR.a);
}
