// Retoque de color del modo fijo (telefono y efectos ligeros). El filtro de pantalla le daba a la imagen un poco
// mas de color y de contraste; en modo fijo ese filtro casi siempre esta apagado, asi que cada capa del
// escenario y cada personaje se retoca aqui, al dibujarse, sin gastar un pase de pantalla.
// Con u_retoque en 0 (computadora normal) no cambia nada.
uniform float u_retoque = 0.0;

// Vineta puesta en la misma capa (modo fijo, con el fondo plano): oscurece hacia las orillas de la pantalla con la
// misma curva que la vineta de encima, que era una capa mas del tamano de la pantalla (3 ms en el telefono).
uniform float u_vineta = 0.0;

vec3 vineta(vec3 col, vec2 en_pantalla) {
	if (u_vineta <= 0.0) {
		return col;
	}
	return col * (1.0 - u_vineta * smoothstep(0.28, 0.78, length((en_pantalla - 0.5) * vec2(1.0, 0.92))));
}

// Rayos de sol dentro de la misma capa (modo fijo, con el fondo plano): la luz de los rayos se suma aqui en vez
// de pintarse en una capa aparte del tamano de la pantalla. u_rayos es su imagen, tal como se ve en pantalla.
uniform sampler2D u_rayos : filter_linear, repeat_disable, hint_default_transparent;
uniform float u_rayos_fuerza = 0.0;

vec3 con_rayos(vec3 col, vec2 en_pantalla) {
	if (u_rayos_fuerza <= 0.0) {
		return col;
	}
	vec4 luz = texture(u_rayos, en_pantalla);
	return col + luz.rgb * luz.a * u_rayos_fuerza;
}

vec3 retoque(vec3 col) {
	if (u_retoque <= 0.0) {
		return col;
	}
	float gris = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(gris), col, 1.0 + 0.10 * u_retoque);
	col = clamp(col, vec3(0.0), vec3(1.0));
	col = mix(col, col * col * (3.0 - 2.0 * col), 0.10 * u_retoque);
	return col;
}
