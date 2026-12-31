shader_type canvas_item;
render_mode unshaded;
// Ventanales del castillo rojo de noche: en lugar del vidrio rojo se ve el cielo, con nubes que pasan
// despacio y una luna llena grande detras. Pintado en tonos planos, como dibujo.
// Para Ale: cada luna llena me acuerdo de ti. Isra.
uniform vec4 u_region = vec4(0.0, 0.0, 1.0, 1.0);
uniform float u_ver = 1.0;
uniform float u_brillo = 1.0;
uniform float u_tiempo = 0.0;
uniform vec2 u_centro = vec2(0.5, 0.40);
uniform float u_radio = 0.19;
// La luna y las nubes estan lejos: al moverse la camara se quedan casi quietas y es la ventana la que pasa.
uniform vec2 u_desliz = vec2(0.0);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

float capas(vec2 p) {
	return ruido(p) * 0.55 + ruido(p * 2.1 + 7.3) * 0.30 + ruido(p * 4.3 + 1.7) * 0.15;
}

void fragment() {
	vec2 local = (UV / TEXTURE_PIXEL_SIZE - u_region.xy) / max(u_region.zw, vec2(1.0));
	vec4 c = texture(TEXTURE, UV);
	float vidrio = smoothstep(0.42, 0.62, c.r) * smoothstep(0.45, 0.22, c.g);
	float ancho = u_region.z / u_region.w;
	vec2 d = (local - u_centro - u_desliz) * vec2(ancho, 1.0);
	float r = length(d);
	// Cielo: azul pizarra, mas claro cerca de la luna.
	vec3 cielo = mix(vec3(0.16, 0.19, 0.30), vec3(0.07, 0.08, 0.15), smoothstep(0.0, 1.0, local.y));
	cielo += vec3(0.34, 0.38, 0.50) * exp(-r * 2.4);
	// Estrellas chiquitas, lejos de la luna.
	vec2 celda = floor((local - u_desliz) * vec2(ancho, 1.0) * 230.0);
	cielo += vec3(0.8, 0.85, 1.0) * step(0.9965, azar(celda)) * smoothstep(u_radio * 1.3, u_radio * 2.2, r);
	// Luna llena con sus manchas en un tono plano.
	float disco = smoothstep(u_radio, u_radio - 0.006, r);
	float mancha = smoothstep(0.55, 0.58, capas(d * 7.0 + vec2(3.1, 8.4)));
	vec3 luna = mix(vec3(0.96, 0.97, 1.0), vec3(0.76, 0.79, 0.88), mancha * 0.9);
	luna *= 1.0 - 0.10 * smoothstep(u_radio * 0.6, u_radio, r);
	vec3 col = mix(cielo, luna, disco);
	// Nubes en dos tonos planos que pasan despacio; frente a la luna se ven mas claras y dejan pasar su luz.
	float banda = capas(vec2((local.x - u_desliz.x) * ancho * 1.8 + u_tiempo * 0.012, (local.y - u_desliz.y) * 4.6 + 2.0));
	float nube = smoothstep(0.53, 0.56, banda);
	float nube_clara = smoothstep(0.63, 0.66, banda);
	vec3 gris = mix(vec3(0.24, 0.27, 0.38), vec3(0.40, 0.44, 0.57), nube_clara) + vec3(0.30, 0.32, 0.38) * exp(-r * 3.0);
	col = mix(col, gris, nube * mix(0.92, 0.45, disco));
	COLOR = vec4(col * u_brillo, vidrio * u_ver);
}
