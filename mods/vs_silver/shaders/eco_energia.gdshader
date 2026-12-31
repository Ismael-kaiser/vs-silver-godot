shader_type canvas_item;
render_mode blend_add;
// Eco del trance de Spatial Power: la silueta no se queda como recorte plano, se deshace en energia que sube.
uniform vec3 u_color = vec3(0.6, 0.8, 1.0);
// De 0 (recien salido) a 1 (ya se fue).
uniform float u_vida = 0.0;
uniform float u_semilla = 0.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

float forma(sampler2D tex, vec2 uv, vec4 zona) {
	vec2 f = (uv - zona.xy) / zona.zw;
	if (f.x < 0.0 || f.y < 0.0 || f.x > 1.0 || f.y > 1.0) {
		return 0.0;
	}
	return texture(tex, uv).a;
}

void fragment() {
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	float t = TIME;
	float n = ruido(vec2(px.x * 0.020 + u_semilla, px.y * 0.016 + t * 2.6));
	float n2 = ruido(vec2(px.x * 0.050 + 5.3, px.y * 0.036 + t * 4.8 + u_semilla));
	// Las orillas ondean como llama, mas conforme se va.
	vec2 mueve = vec2((n - 0.5) * 34.0, n2 * 40.0) * (0.35 + 0.9 * u_vida);
	float a = forma(TEXTURE, UV + mueve * TEXTURE_PIXEL_SIZE, REGION_RECT);
	float dentro = forma(TEXTURE, UV + (mueve + vec2(0.0, 26.0)) * TEXTURE_PIXEL_SIZE, REGION_RECT);
	// Vetas que suben y un filo mas claro; el centro queda casi hueco.
	float vetas = smoothstep(0.30, 0.80, n * 0.6 + n2 * 0.5);
	float filo = a * (1.0 - dentro);
	float queda = smoothstep(u_vida * 1.15 - 0.25, u_vida * 1.15 + 0.10, n * 0.55 + n2 * 0.45);
	float luz = (a * (0.22 + 0.60 * vetas) + filo * 0.55) * queda * (1.0 - u_vida * u_vida);
	COLOR = vec4(mix(u_color, vec3(0.85, 0.96, 1.0), filo * 0.5) * luz * COLOR.a, 1.0);
}


// Para Ale: hasta mi eco dice tu nombre. Isra.
