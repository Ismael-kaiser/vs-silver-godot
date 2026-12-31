shader_type canvas_item;
// Fondo plano del modo fijo (telefono y efectos ligeros): cielo, nubes, mar y edificios ya compuestos en una sola
// imagen, dibujada en la computadora al compilar. Aqui solo se muestra. Las olas siguen moviendose: la franja
// del agua viene en varias imagenes seguidas y se funden dos. Cuando la luz del sol se apaga (luces de colores,
// blanco y negro) se funde hacia la imagen sin luz.
uniform sampler2D u_nosol : filter_linear_mipmap, repeat_disable;
uniform sampler2D u_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D u_b : filter_linear_mipmap, repeat_disable;
uniform float u_mezcla = 0.0;
uniform float u_sol = 1.0;
// Franja del agua dentro de la imagen: desde u_banda.x hasta u_banda.y del alto.
uniform vec2 u_banda = vec2(2.0, 3.0);
// Vineta en la misma capa: misma curva que la de encima (ver retoque.gdshaderinc).
uniform float u_vineta = 0.0;
// Rayos de sol dentro de la misma capa (modo fijo, con el fondo plano): la luz de los rayos se suma aqui en vez
// de pintarse en una capa aparte del tamano de la pantalla. u_rayos es su imagen, tal como se ve en pantalla.
uniform sampler2D u_rayos : filter_linear, repeat_disable, hint_default_transparent;
uniform float u_rayos_fuerza = 0.0;


void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (UV.y >= u_banda.x && UV.y < u_banda.y) {
		vec2 p = vec2(UV.x, (UV.y - u_banda.x) / (u_banda.y - u_banda.x));
		c = mix(texture(u_a, p), texture(u_b, p), u_mezcla);
	}
	if (u_sol < 0.999) {
		c = mix(texture(u_nosol, UV), c, u_sol);
	}
	if (u_vineta > 0.0) {
		c.rgb *= 1.0 - u_vineta * smoothstep(0.28, 0.78, length((SCREEN_UV - 0.5) * vec2(1.0, 0.92)));
	}
	if (u_rayos_fuerza > 0.0) {
		vec4 luz = texture(u_rayos, SCREEN_UV);
		c.rgb += luz.rgb * luz.a * u_rayos_fuerza;
	}
	COLOR = c;
}
