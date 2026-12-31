shader_type canvas_item;
// Linea de metal de los nombres en la presentacion: plata limpia con un brillo que la recorre.
void fragment() {
	float pasa = fract(TIME * 0.55) * 1.8 - 0.4;
	float brillo = smoothstep(0.16, 0.0, abs(UV.x - pasa));
	float orilla = smoothstep(1.0, 0.82, UV.x);
	COLOR = vec4(mix(vec3(0.70, 0.76, 0.84), vec3(1.0), brillo), orilla * COLOR.a);
}
