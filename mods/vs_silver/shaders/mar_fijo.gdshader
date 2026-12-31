shader_type canvas_item;
// Mar ya dibujado (telefono y efectos ligeros; pedido del usuario): las olas no se calculan en cada cuadro.
// Se dibujaron antes en varias imagenes seguidas y aqui solo se funden dos de ellas, asi el mar se sigue
// moviendo. Arriba del horizonte no hay agua: sale la pintura tal cual.
uniform sampler2D u_a : filter_linear, repeat_disable;
uniform sampler2D u_b : filter_linear, repeat_disable;
uniform float u_mezcla = 0.0;
// Franja de la imagen que cubren las olas dibujadas: desde u_franja.x hasta u_franja.y del alto.
uniform vec2 u_franja = vec2(0.0, 1.0);
#include "res://mods/vs_silver/shaders/retoque.gdshaderinc"

void fragment() {
	if (UV.y < u_franja.x) {
		COLOR = texture(TEXTURE, UV);
	} else {
		vec2 p = vec2(UV.x, (UV.y - u_franja.x) / (u_franja.y - u_franja.x));
		COLOR = mix(texture(u_a, p), texture(u_b, p), u_mezcla);
	}
	COLOR.rgb = retoque(COLOR.rgb);
}
