shader_type canvas_item;
render_mode blend_premul_alpha;
// Una capa del escenario ya dibujada en la computadora (modo fijo): se muestra tal cual. Su color viene ya
// multiplicado por su transparencia. Lleva la vineta en la misma capa (ver retoque.gdshaderinc).
uniform float u_vineta = 0.0;
// Rayos de sol dentro de la misma capa (modo fijo, con el fondo plano): la luz de los rayos se suma aqui en vez
// de pintarse en una capa aparte del tamano de la pantalla. u_rayos es su imagen, tal como se ve en pantalla.
uniform sampler2D u_rayos : filter_linear, repeat_disable, hint_default_transparent;
uniform float u_rayos_fuerza = 0.0;

varying vec4 tinte;

void vertex() {
	tinte = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (u_vineta > 0.0) {
		c.rgb *= 1.0 - u_vineta * smoothstep(0.28, 0.78, length((SCREEN_UV - 0.5) * vec2(1.0, 0.92)));
	}
	if (u_rayos_fuerza > 0.0) {
		// El color de esta capa ya viene multiplicado por su transparencia: la luz entra en la misma medida.
		vec4 luz = texture(u_rayos, SCREEN_UV);
		c.rgb += luz.rgb * luz.a * u_rayos_fuerza * c.a;
	}
	COLOR = vec4(c.rgb * tinte.rgb * tinte.a, c.a * tinte.a);
}
