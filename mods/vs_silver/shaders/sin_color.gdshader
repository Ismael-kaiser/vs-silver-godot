shader_type canvas_item;
// En los tramos en blanco y negro nada tiene color (pedido del usuario): ni notas, ni receptores, ni colas,
// ni destellos, ni la interfaz. Esta pieza va encima de todo y deja la pantalla en grises.
uniform sampler2D pantalla : hint_screen_texture, filter_nearest, repeat_disable;
uniform float u_fuerza = 0.0;

void fragment() {
	vec3 c = texture(pantalla, SCREEN_UV).rgb;
	COLOR = vec4(mix(c, vec3(dot(c, vec3(0.299, 0.587, 0.114))), u_fuerza), 1.0);
}
