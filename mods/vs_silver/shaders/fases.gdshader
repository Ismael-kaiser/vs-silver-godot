shader_type canvas_item;
// Un efecto ya dibujado en la computadora, guardado en varias imagenes seguidas (fases): aqui solo se funden dos,
// asi se sigue moviendo sin calcular nada. u_blanco lo lleva a blanco (salto a la velocidad de la luz).
uniform sampler2D u_a : filter_linear, repeat_disable;
uniform sampler2D u_b : filter_linear, repeat_disable;
uniform float u_mezcla = 0.0;
uniform float u_blanco = 0.0;
varying vec4 tinte;

void vertex() {
	tinte = COLOR;
}

void fragment() {
	vec3 c = mix(texture(u_a, UV).rgb, texture(u_b, UV).rgb, u_mezcla);
	c = mix(c, vec3(1.0), u_blanco);
	COLOR = vec4(c * tinte.rgb, tinte.a);
}
