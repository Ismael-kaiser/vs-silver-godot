shader_type canvas_item;
// Reflejo de un personaje en el piso: su mismo dibujo volteado, que se desvanece al alejarse de los pies y
// se ondula un poco, como en un piso pulido. Se mide en el espacio del dibujo, asi no parpadea.
// Para Ale: hasta en el reflejo se nota cuando sonries. Isra.
uniform float u_pie = 1.0;
uniform float u_alto = 1.0;
uniform float u_fuerza = 0.3;
uniform float u_silueta = 0.0;
uniform vec3 u_color = vec3(1.0);
uniform vec3 u_tinte = vec3(1.0);
uniform float u_onda = 1.5;
uniform float u_tiempo = 0.0;
varying vec2 v_local;

void vertex() {
	v_local = VERTEX;
}

void fragment() {
	float lejos = clamp((u_pie - v_local.y) / max(1.0, u_alto), 0.0, 1.0);
	vec2 uv = UV + vec2(sin(v_local.y * 0.09 + u_tiempo * 1.6) * u_onda * lejos, 0.0) * TEXTURE_PIXEL_SIZE;
	vec4 c = texture(TEXTURE, uv);
	vec3 col = mix(c.rgb, u_color, u_silueta) * u_tinte;
	COLOR = vec4(col, c.a * u_fuerza * smoothstep(0.95, 0.10, lejos) * step(v_local.y, u_pie + 2.0));
}
