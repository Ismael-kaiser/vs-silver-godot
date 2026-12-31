shader_type canvas_item;
render_mode blend_add, unshaded;
// Luna detras de una ventana: un disco de luz con su halo que solo se ve a traves del vidrio.
// Para Ale: si la luna se asoma por la ventana es para verte a ti. Isra.
uniform vec4 u_region = vec4(0.0, 0.0, 1.0, 1.0);
uniform float u_fuerza = 0.0;
uniform vec2 u_centro = vec2(0.5, 0.36);
uniform float u_radio = 0.2;
uniform float u_rojo = 0.0;
uniform vec2 u_desliz = vec2(0.0);

void fragment() {
	vec2 local = (UV / TEXTURE_PIXEL_SIZE - u_region.xy) / max(u_region.zw, vec2(1.0));
	vec4 c = texture(TEXTURE, UV);
	float mayor = max(c.r, max(c.g, c.b));
	float menor = min(c.r, min(c.g, c.b));
	float de_color = smoothstep(0.22, 0.45, mayor - menor) * smoothstep(0.35, 0.6, mayor);
	float de_rojo = smoothstep(0.55, 0.8, c.r) * smoothstep(0.45, 0.2, c.g);
	float vidrio = mix(de_color, de_rojo, u_rojo);
	vec2 d = (local - u_centro - u_desliz) * vec2(u_region.z / u_region.w, 1.0);
	float r = length(d);
	float disco = smoothstep(u_radio, u_radio * 0.93, r);
	float halo = exp(-r * 3.4);
	// El resplandor se apaga hacia las orillas del recorte, para que no se note un cuadro cortado.
	float orilla = smoothstep(0.0, 0.10, local.x) * smoothstep(1.0, 0.90, local.x) * smoothstep(0.0, 0.08, local.y) * smoothstep(1.0, 0.92, local.y);
	COLOR = vec4(vec3(0.86, 0.93, 1.0), (disco * 0.85 + halo * 0.5) * vidrio * orilla * u_fuerza);
}
