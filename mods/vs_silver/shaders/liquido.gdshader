shader_type canvas_item;
// Liquido (Absolution): la imagen entera, con las notas, se deforma como vista a traves de agua que corre de
// lado, con imagen doble. La barra de vida y las placas quedan quietas (pedido del usuario).
uniform sampler2D pantalla : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear, repeat_enable;
uniform float u_fuerza = 0.0;
uniform float u_tiempo = 0.0;
// Ancho visible en unidades de la interfaz (alto 720), altura y largo de las barras, y si estan a la vista.
uniform float u_ancho = 1280.0;
uniform float u_barra_y = 633.0;
uniform float u_barra_fin = 480.0;
uniform float u_fijo = 1.0;
// Telefono: sin el estirado de las orillas (tres muestras menos).
uniform float u_ligero = 0.0;

void fragment() {
	vec2 px = SCREEN_UV * vec2(u_ancho, 720.0);
	float lado = min(px.x, u_ancho - px.x);
	float medio = abs(px.x - u_ancho * 0.5);
	float barra = max(lado - u_barra_fin, abs(px.y - u_barra_y) - 58.0);
	float reloj = max(medio - 92.0, px.y - 46.0);
	float placa = max(abs(medio - 564.5) - 77.0, px.y - 24.0);
	float libre = smoothstep(2.0, 40.0, min(barra, min(reloj, placa)));
	float fuerza = u_fuerza * mix(1.0, libre, u_fijo);
	// Vetas de agua alargadas; una segunda capa mas lenta evita que se note la repeticion.
	vec2 p = px / 720.0;
	float n1 = texture(ruido, vec2(p.x * 0.55 - u_tiempo * 0.11, p.y * 1.5 + u_tiempo * 0.015)).r;
	float n2 = texture(ruido, vec2(p.x * 0.38 - u_tiempo * 0.06, p.y * 1.1 - u_tiempo * 0.03) + 0.37).r;
	float veta = n1 * 0.65 + n2 * 0.35 - 0.42;
	vec2 mueve = vec2(veta * 0.034, veta * 0.044) * fuerza;
	vec3 a = texture(pantalla, clamp(SCREEN_UV + mueve, 0.001, 0.999)).rgb;
	vec3 b = texture(pantalla, clamp(SCREEN_UV + mueve * 0.45, 0.001, 0.999)).rgb;
	vec3 col = mix(a, b, 0.5);
	if (u_ligero < 0.5) {
		// Las orillas se estiran hacia afuera, como al marearse.
		vec2 sale = (0.5 - SCREEN_UV) * 0.022 * fuerza * smoothstep(0.12, 0.62, length(SCREEN_UV - 0.5));
		vec2 base = SCREEN_UV + mueve * 0.7;
		col = (col * 1.4 + texture(pantalla, clamp(base + sale * 0.33, 0.001, 0.999)).rgb
				+ texture(pantalla, clamp(base + sale * 0.66, 0.001, 0.999)).rgb * 0.8
				+ texture(pantalla, clamp(base + sale, 0.001, 0.999)).rgb * 0.6) / 3.8;
	}
	// Pierde color y gana un poco de contraste conforme crece el trance.
	col = mix(col, vec3(dot(col, vec3(0.299, 0.587, 0.114))), 0.34 * fuerza);
	col = clamp((col - 0.5) * (1.0 + 0.08 * fuerza) + 0.5, 0.0, 1.0);
	COLOR = vec4(col, 1.0);
}
