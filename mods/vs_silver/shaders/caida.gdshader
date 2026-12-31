shader_type canvas_item;
render_mode blend_premul_alpha;
// El peso que cae sobre Boyfriend: rayas negras de comic que lo aplastan desde arriba (pedido del usuario: solo a el,
// y sin deformarlo). Es una pieza del escenario delante de los personajes. Medidas en pixeles de la pieza (1100 x 1800).
uniform float uTiempo;
uniform float uFuerza;
uniform float uGolpe;
uniform float uPies = 1700.0;
uniform float uCabeza = 1240.0;

float azar(float n) { return fract(sin(n * 91.345) * 4745.5453); }

// Puas fijas en su carril que bajan del techo y se afilan hacia abajo; cambian de largo a saltos, como dibujadas.
float puas(vec2 p, float paso, float gordo, float hasta, float semilla) {
	float c = floor(p.x / paso);
	float h = azar(c + semilla);
	float salto = azar(c * 3.1 + floor(uTiempo * 13.0 + h * 5.0) * 1.7 + semilla);
	float lado = abs((c + 0.5) * paso - 550.0) / 430.0;
	float punta = hasta - 210.0 * salto - 420.0 * lado * lado * (0.6 + 0.4 * h);
	float k = p.y / max(punta, 1.0);
	float ancho = gordo * (0.45 + 0.55 * h) * (1.0 - k);
	float x = abs(p.x - (c + 0.35 + 0.3 * azar(c * 7.7 + semilla)) * paso);
	return step(k, 1.0) * step(0.12, h) * (1.0 - smoothstep(ancho - 1.2, ancho + 1.2, x));
}

// Rayas sueltas que caen a plomo hasta el piso.
float caen(vec2 p, float paso, float gordo, float semilla) {
	float c = floor(p.x / paso);
	float h = azar(c + semilla);
	float ritmo = uTiempo * (2.0 + 1.6 * h) + h * 7.0;
	float s = azar(c * 1.7 + floor(ritmo) * 13.1 + semilla);
	float largo = 260.0 + 520.0 * azar(s * 31.0 + 2.0);
	float punta = mix(-200.0, uPies + 40.0 + largo, fract(ritmo));
	float d = (punta - p.y) / largo;
	float ancho = gordo * smoothstep(0.0, 0.25, d) * (1.0 - smoothstep(0.55, 1.0, d));
	float x = abs(p.x - (c + 0.2 + 0.6 * azar(s * 17.0)) * paso);
	return step(0.40, s) * step(0.02, ancho) * step(p.y, uPies + 20.0) * (1.0 - smoothstep(ancho - 1.0, ancho + 1.0, x));
}

void fragment() {
	COLOR = vec4(0.0);
	vec2 p = UV * vec2(1100.0, 1800.0);
	float lejos = abs(p.x - 550.0);
	if (uFuerza > 0.0 && p.y < uPies + 30.0) {
		float golpe = exp(-max(uGolpe, 0.0) * 3.0);
		// Cada golpe las hunde hasta su cabeza.
		float hasta = uCabeza + 70.0 + 190.0 * golpe;
		float raya = max(puas(p, 52.0, 23.0, hasta, 3.0), puas(p, 29.0, 9.0, hasta + 70.0, 19.0));
		raya = max(raya, max(caen(p, 58.0, 6.5, 11.0), caen(p, 31.0, 3.6, 29.0) * 0.9));
		// Sobre su cuerpo se aclaran para que se le vea cantar.
		float cuerpo = (1.0 - smoothstep(120.0, 230.0, lejos)) * smoothstep(uCabeza - 40.0, uCabeza + 60.0, p.y);
		raya *= 1.0 - 0.72 * cuerpo;
		raya *= 1.0 - smoothstep(380.0, 540.0, lejos);
		float a = raya * uFuerza * 0.94;
		COLOR = vec4(vec3(0.02, 0.0, 0.025) * a, a);
	}
}
