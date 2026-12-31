shader_type canvas_item;
// Sombra de un personaje tendida en el piso: su silueta en negro, mas marcada junto a los pies.
// Para Ale: mi sombra siempre cae hacia donde estas tu. Isra.
uniform float u_pie = 1.0;
uniform float u_alto = 1.0;
uniform float u_fuerza = 0.4;
uniform vec3 u_color = vec3(0.0);
varying vec2 v_local;

void vertex() {
	v_local = VERTEX;
}

void fragment() {
	float lejos = clamp((u_pie - v_local.y) / max(1.0, u_alto), 0.0, 1.0);
	COLOR = vec4(u_color, texture(TEXTURE, UV).a * u_fuerza * mix(1.0, 0.4, lejos) * step(v_local.y, u_pie + 2.0));
}
