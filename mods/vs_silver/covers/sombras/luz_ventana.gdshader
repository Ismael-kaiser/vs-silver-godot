shader_type canvas_item;
render_mode blend_add, unshaded;
// Luz de una ventana cayendo sobre el piso: el mismo vitral, volteado y tendido, que se va apagando al alejarse.
// Para Ale: tu eres la ventana por donde me entra la luz. Isra.
uniform vec4 u_region = vec4(0.0, 0.0, 1.0, 1.0);
uniform float u_fuerza = 0.3;
// Cuanto de esa luz es de luna (blanca azulada) en lugar del color del vidrio.
uniform float u_luna = 0.0;

void fragment() {
	vec2 local = (UV / TEXTURE_PIXEL_SIZE - u_region.xy) / max(u_region.zw, vec2(1.0));
	vec4 c = texture(TEXTURE, UV);
	float orilla = smoothstep(0.0, 0.10, local.x) * smoothstep(1.0, 0.90, local.x);
	float alcance = smoothstep(0.02, 0.75, local.y);
	float luz = max(c.r, max(c.g, c.b));
	COLOR = vec4(mix(c.rgb, vec3(0.80, 0.88, 1.0) * luz, u_luna), u_fuerza * orilla * alcance * smoothstep(0.25, 0.7, luz));
}
