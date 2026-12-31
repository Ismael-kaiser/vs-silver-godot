shader_type canvas_item;
// Reflejo de un personaje en el piso brillante del escenario de particulas (pedido de Damon: el piso refleja).
// Es el mismo dibujo de cabeza, con sus colores: fuerte junto a los pies, se desvanece al alejarse y tiembla como sobre agua.
uniform vec3 u_color = vec3(1.0);
uniform float u_fuerza = 0.0;
uniform float u_tiempo = 0.0;
// v de arriba (cabeza) y de abajo (pies) del cuadro dentro de la hoja.
uniform vec2 u_v = vec2(0.0, 1.0);
// u de la izquierda y de la derecha del cuadro: el temblor no lee los cuadros vecinos de la hoja.
uniform vec2 u_u = vec2(0.0, 1.0);

void fragment() {
	float k = clamp((UV.y - u_v.x) / max(u_v.y - u_v.x, 0.0001), 0.0, 1.0);
	vec2 uv = UV;
	uv.x += sin(k * 36.0 + u_tiempo * 3.0) * 0.0022 * (1.0 - k);
	uv.x = clamp(uv.x, u_u.x, u_u.y);
	vec4 dibujo = texture(TEXTURE, uv);
	float a = dibujo.a;
	// Se desvanece cerca de las orillas del cuadro: sin cortes rectos en el piso.
	float orilla = min(UV.x - u_u.x, u_u.y - UV.x) / max(u_u.y - u_u.x, 0.0001);
	a *= smoothstep(0.0, 0.06, orilla);
	// Reflejo de verdad: los colores del personaje, banados por la luz del piso, mas nitido junto a los pies.
	vec3 tono = mix(dibujo.rgb, dibujo.rgb * u_color * 1.5 + u_color * 0.12, 0.55);
	COLOR = vec4(tono, a * pow(k, 1.5) * u_fuerza);
}
