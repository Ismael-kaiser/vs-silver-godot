// Metal cepillado del panel de linea de tiempo. p va en pixeles del panel; grano 0 lo deja liso (visto tras vidrio).
uniform vec2 u_panel = vec2(1280.0, 400.0);
uniform vec2 u_luz = vec2(400.0, 0.0);

float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

vec3 metal(vec2 p, float grano) {
	vec2 q = p / u_panel;
	// Lamina oscura, casi lisa: que mande la imagen.
	float banda = q.x * 1.7 + q.y * 0.55;
	float brillo = 0.5 + 0.5 * sin(banda * 6.2831);
	vec3 col = mix(vec3(0.112, 0.116, 0.130), vec3(0.158, 0.163, 0.178), brillo * brillo * (1.0 - 0.6 * q.y));
	// Rayitas del cepillado, a lo largo.
	float fila = floor(p.y);
	float hebra = mix(azar(vec2(fila, floor(p.x / 90.0))), azar(vec2(fila, floor(p.x / 90.0) + 1.0)), smoothstep(0.0, 1.0, fract(p.x / 90.0)));
	col *= 1.0 + (hebra - 0.5) * 0.16 * grano;
	// La luz sigue al raton.
	vec2 d = (p - u_luz) / vec2(420.0, 170.0);
	col += vec3(0.060, 0.055, 0.035) * exp(-dot(d, d));
	return col;
}
