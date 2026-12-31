shader_type canvas_item;
render_mode blend_add;
// Brillo azul de los ojos de Boyfriend en el Free Play: nucleo blanco, halo azul y un destello en cruz.
uniform float u_fuerza = 0.0;
uniform float u_tiempo = 0.0;
// 1: en vez de un ojo pinta una ceja, una barra de luz a lo largo.
uniform float u_ceja = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float nucleo = exp(-r * r * 26.0);
	float halo = exp(-r * r * 5.0) * 0.34;
	float raya = exp(-p.y * p.y * 300.0) * exp(-abs(p.x) * 2.8) * 0.9;
	float cruz = exp(-p.x * p.x * 300.0) * exp(-abs(p.y) * 5.5) * 0.4;
	float titila = 0.86 + 0.14 * sin(u_tiempo * 17.0);
	vec3 col = vec3(0.08, 0.42, 1.0) * (halo + raya + cruz) + vec3(0.50, 0.80, 1.0) * nucleo;
	float orilla = smoothstep(1.0, 0.8, r);
	if (u_ceja > 0.5) {
		float punta = smoothstep(1.0, 0.62, abs(p.x));
		col = vec3(0.08, 0.42, 1.0) * exp(-p.y * p.y * 9.0) * 0.50 * punta + vec3(0.45, 0.78, 1.0) * exp(-p.y * p.y * 60.0) * punta;
		orilla = smoothstep(1.0, 0.7, abs(p.y));
	}
	COLOR = vec4(col, u_fuerza * titila * orilla);
}
