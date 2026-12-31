shader_type canvas_item;
// Capas del escenario que no llevan otro sombreador (cielo, nubes, arena): solo el retoque de color.
#include "res://mods/vs_silver/shaders/retoque.gdshaderinc"

void fragment() {
	COLOR.rgb = con_rayos(vineta(retoque(COLOR.rgb), SCREEN_UV), SCREEN_UV);
}
