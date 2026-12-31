shader_type canvas_item;
// Recorta una imagen cuadrada en circulo (retratos de la intro que no traen fondo transparente).
void fragment() {
	COLOR = texture(TEXTURE, UV);
	COLOR.a *= smoothstep(0.5, 0.485, distance(UV, vec2(0.5)));
}
