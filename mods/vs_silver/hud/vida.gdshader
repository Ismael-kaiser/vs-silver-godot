shader_type canvas_item;
// Barra de vida doble de VS Silver: la mitad izquierda es del rival y la derecha del jugador.
uniform float u_novio = 0.5;
uniform float u_brillo = 0.0;
uniform vec2 u_panel = vec2(0.0);
// Efectos: tiempo, golpe rojo del lado del jugador (fallo o drenaje), brillo del rival al drenar y peligro (vida baja).
uniform float u_tiempo = 0.0;
uniform float u_rojo = 0.0;
uniform float u_drena = 0.0;
uniform float u_peligro = 0.0;
// Bombo de la cancion, vida de hace un momento (lo perdido se ve caer) y carga completa de cada lado (0 a 1).
uniform float u_golpe = 0.0;
uniform float u_antes = 0.5;
uniform vec2 u_llena = vec2(0.0);

float azar(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}
// Chispas que salen de la energia y suben apagandose: dos hileras a distinto paso.
float chispas(vec2 q, float hasta, float cuantas) {
	float suma = 0.0;
	for (int i = 0; i < 2; i++) {
		float k = float(i);
		float ancho = 15.0 + 8.0 * k;
		float n = floor(q.x / ancho);
		float r = azar(vec2(n, 3.0 + k));
		float vive = fract(u_tiempo * (0.55 + 0.5 * r) + r * 7.0);
		vec2 en = vec2((n + 0.25 + 0.5 * azar(vec2(n, 9.0 + k))) * ancho + sin(vive * 7.0 + r * 20.0) * 3.0, 50.0 - vive * 40.0);
		float d = length(q - en);
		suma += step(1.0 - cuantas, azar(vec2(n, 21.0 + k))) * step(en.x, hasta) * step(125.0, en.x) * exp(-d * d / (1.2 + 1.6 * r)) * (1.0 - vive) * smoothstep(0.0, 0.12, vive);
	}
	return suma;
}

// En Godot 4 COLOR ya llega multiplicado por la textura: el tinte se guarda aparte.
varying vec4 tinte;

void vertex() {
	tinte = COLOR;
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec4 m = texture(TEXTURE, UV);
	float x = min(p.x, 1120.0 - p.x) - 0.5 * (p.y - 56.0);
	float y = (p.y - 49.0) / 14.0;
	if (x >= 130.0 && x < 445.0 && y >= 0.0 && y < 1.0) {
		bool bf = p.x > 560.0;
		float vida = bf ? u_novio : 1.0 - u_novio;
		float super = bf ? u_llena.y : u_llena.x;
		// La punta ondea como liquido (llena se queda quieta) y brinca con el bombo.
		float ola = (sin(y * 5.0 + u_tiempo * 6.5) * 2.2 + sin(y * 9.0 - u_tiempo * 9.0) * 1.2 + 4.0 * u_golpe) * smoothstep(0.02, 0.10, vida) * (1.0 - smoothstep(0.94, 0.99, vida));
		float fin = 315.0 * vida + 130.0 + ola;
		bool bisel = m.r > 0.11;
		float u = clamp((x - 130.0) / max(1.0, fin - 130.0), 0.0, 1.0);
		vec3 base = bf ? mix(vec3(0.12, 0.24, 0.99), vec3(0.28, 0.95, 1.0), u)
				: mix(vec3(0.0, 0.57, 0.63), vec3(0.41, 1.0, 0.81), u);
		// Energia viva: vetas claras y oscuras que corren hacia la punta, a dos velocidades.
		float veta = ruido(vec2(x * 0.045 - u_tiempo * 2.6, y * 2.2 + u_tiempo * 0.5));
		float hilo = 1.0 - abs(ruido(vec2(x * 0.030 - u_tiempo * 1.5, y * 1.6 - u_tiempo * 0.35)) * 2.0 - 1.0);
		base *= 0.62 + 0.80 * veta;
		base += vec3(0.45, 0.80, 1.0) * pow(hilo, 9.0) * 0.55;
		// Carga completa: otra barra, dorada, sube encima de la normal desde el icono hasta la punta.
		float sube = 1.0 - smoothstep(-10.0, 10.0, (x - 130.0) - (super * 345.0 - 15.0));
		vec3 oro = mix(vec3(1.0, 0.52, 0.04), vec3(1.0, 0.93, 0.48), clamp(0.15 + 0.95 * veta, 0.0, 1.0)) + vec3(1.0, 0.95, 0.75) * pow(hilo, 7.0) * 0.7;
		base = mix(base, oro, sube);
		base += vec3(1.0, 0.95, 0.8) * exp(-pow((x - 130.0 - (super * 345.0 - 15.0)) / 9.0, 2.0)) * step(0.01, super) * (1.0 - step(0.99, super));
		vec3 carga = mix(base, vec3(0.88, 1.0, 1.0), bisel ? 0.19 : 0.03);
		if (bisel) {
			carga *= 0.57 + 0.57 * sin(y * 3.14159);
			carga += vec3(0.34) * exp(-abs(y - 0.29) * 10.0);
		} else {
			carga *= 1.13 - 0.4 * y;
			if (y < 0.16) {
				carga += 0.27;
			}
		}
		carga += 0.36 * smoothstep(fin - 4.0, fin, x);
		// Energia que corre por lo lleno hacia la punta, y la punta que late.
		float corre = fract((x - u_tiempo * 140.0) / 90.0);
		carga += vec3(0.55, 0.85, 1.0) * 0.22 * exp(-pow((corre - 0.5) * 6.0, 2.0)) * u;
		carga += vec3(0.8, 1.0, 1.0) * 0.35 * (0.5 + 0.5 * sin(u_tiempo * 9.0)) * smoothstep(fin - 14.0, fin, x);
		carga += vec3(0.63, 0.90, 1.0) * (bf ? u_brillo : 0.0);
		carga *= 1.0 + 0.35 * u_golpe;
		if (bf) {
			float late = u_peligro * (0.5 + 0.5 * sin(u_tiempo * 10.0));
			carga = mix(carga, vec3(1.0, 0.18, 0.25) * (0.7 + 0.5 * u), clamp(u_rojo + late * 0.6, 0.0, 1.0));
		} else {
			carga += vec3(0.75, 1.0, 0.95) * u_drena * 0.8;
		}
		vec3 vacio = vec3(0.025, 0.062, 0.11) + base * 0.095 * (1.0 - y);
		// Lo que se acaba de perder queda encendido un instante y se consume hacia la punta.
		float antes = 130.0 + 315.0 * (bf ? u_antes : 1.0 - u_antes);
		vacio = mix(vacio, mix(vec3(1.0, 0.20, 0.22), vec3(1.0, 0.95, 0.9), smoothstep(antes - 26.0, antes, x)) * (0.75 + 0.5 * veta), 1.0 - smoothstep(antes - 0.5, antes + 0.5, x));
		m.rgb = mix(vacio, carga, 1.0 - smoothstep(fin - 0.5, fin + 0.5, x));
		if (mod(x - 129.0, 31.5) < 1.5) {
			m.rgb *= bisel ? 0.82 : 0.39;
		}
	}
	float destello = p.x > 560.0 ? u_panel.y : u_panel.x;
	// El marco del jugador se tine de rojo con el golpe y con la vida baja.
	if (p.x > 560.0 && m.a > 0.0) {
		m.rgb = mix(m.rgb, m.rgb * vec3(1.6, 0.45, 0.5), clamp(u_rojo * 0.6 + u_peligro * 0.25 * (0.5 + 0.5 * sin(u_tiempo * 10.0)), 0.0, 1.0));
	}
	m.rgb = mix(m.rgb, vec3(0.57, 0.89, 1.0), destello);
	// Destellos metalicos: una luz inclinada recorre el marco desde el icono hasta la punta, primero en una
	// mitad y luego en la otra, y al pasar deja una chispa de cuatro puntas en el aro y en la punta.
	vec2 q = vec2(min(p.x, 1120.0 - p.x), p.y);
	float ciclo = fract(u_tiempo / 3.6 + (p.x > 560.0 ? 0.5 : 0.0));
	float d = q.x + 0.6 * (q.y - 56.0) - (ciclo * 2300.0 - 60.0);
	float luz = exp(-d * d / 420.0) + 0.5 * exp(-(d + 40.0) * (d + 40.0) / 60.0);
	// El marco late con el bombo; con la carga completa se pone de oro y la barra arde.
	float llena = p.x > 560.0 ? u_llena.y : u_llena.x;
	bool fuera = !(x >= 130.0 && x < 445.0 && y >= 0.0 && y < 1.0);
	float mitad = p.x > 560.0 ? u_novio : 1.0 - u_novio;
	if (fuera) {
		float luz_marco = dot(m.rgb, vec3(0.3, 0.59, 0.11));
		m.rgb += vec3(0.45, 0.85, 1.0) * luz_marco * 0.55 * u_golpe;
		m.rgb = mix(m.rgb, vec3(1.25, 0.86, 0.30) * (luz_marco * 1.25 + 0.05), 0.80 * llena * step(0.02, m.a));
	}
	// Llamas: suben desde el filo de arriba del marco, solo sobre lo lleno.
	float filo = q.x < 232.0 ? mix(32.0, 39.0, smoothstep(216.0, 232.0, q.x)) : 39.0;
	float alto = (filo - q.y) / (17.0 + 17.0 * ruido(vec2(q.x * 0.06, u_tiempo * 2.2)) + 6.0 * u_golpe);
	if (llena > 0.0 && alto > 0.0 && alto < 1.0 && q.x > 104.0 && q.x < 486.0) {
		float fuego = ruido(vec2(q.x * 0.11 + u_tiempo * 0.7, q.y * 0.13 + u_tiempo * 5.0)) * 0.65 + ruido(vec2(q.x * 0.24 - u_tiempo, q.y * 0.22 + u_tiempo * 8.0)) * 0.35;
		float llama = smoothstep(alto * 0.95, alto * 0.95 + 0.22, fuego * 1.15) * smoothstep(104.0, 126.0, q.x) * smoothstep(486.0, 462.0, q.x) * llena * (1.0 - alto);
		vec3 color_llama = mix(vec3(1.0, 0.36, 0.0), vec3(1.0, 0.98, 0.70), smoothstep(0.25, 0.85, llama));
		llama = min(1.0, llama * 1.7);
		m.rgb = mix(m.rgb, color_llama, max(llama, step(m.a, 0.02)));
		m.a = max(m.a, llama);
	}
	// Chispas de energia: pocas siempre, muchas con la carga completa.
	if (q.y < 50.0 && q.x > 112.0) {
		float ch = clamp(chispas(q, 130.0 + 315.0 * mitad + 20.0, 0.35 + 0.65 * llena) * (0.9 + 0.6 * u_golpe), 0.0, 1.0);
		m.rgb = mix(m.rgb, mix(vec3(0.70, 0.96, 1.0), vec3(1.0, 0.94, 0.62), llena), max(ch, step(m.a, 0.02)));
		m.a = max(m.a, ch);
	}
	bool carril = x >= 130.0 && x < 445.0 && y >= 0.0 && y < 1.0;
	float claro = dot(m.rgb, vec3(0.3, 0.59, 0.11));
	m.rgb += vec3(0.82, 0.96, 1.0) * luz * (0.18 + 1.2 * claro) * (carril ? 0.35 : 1.0);
	vec2 e1 = abs(q - vec2(34.0, 20.0));
	vec2 e2 = abs(q - vec2(472.0, 46.0));
	float s1 = exp(-pow((ciclo - 0.045) * 28.0, 2.0));
	float s2 = exp(-pow((ciclo - 0.235) * 28.0, 2.0));
	float chispa = s1 * (exp(-e1.x * 0.9 - e1.y * 0.16) + exp(-e1.y * 0.9 - e1.x * 0.16))
			+ s2 * (exp(-e2.x * 0.9 - e2.y * 0.16) + exp(-e2.y * 0.9 - e2.x * 0.16));
	chispa = clamp(chispa, 0.0, 1.0);
	m.rgb = mix(m.rgb, vec3(1.0), chispa);
	m.a = max(m.a, chispa);
	COLOR = m * tinte;
}
