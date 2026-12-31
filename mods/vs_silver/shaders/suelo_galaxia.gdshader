shader_type canvas_item;
render_mode blend_premul_alpha;
// Generado por herramientas/frag2godot.py a partir del sombreador original del mod.
uniform sampler2D bitmap : repeat_disable;
uniform float openfl_Alphav = 1.0;
#define openfl_TextureSize vec2(textureSize(bitmap, 0))

// En Flixel las texturas llegan con el color ya multiplicado por su alfa.
vec4 tex_pre(sampler2D t, vec2 p) {
	vec4 k = texture(t, p);
	return vec4(k.rgb * k.a, k.a);
}

vec4 flixel_texture2D(sampler2D t, vec2 p) {
	return tex_pre(t, p) * openfl_Alphav;
}

// La textura se apaga a los lados y debajo de los pies, sin una orilla rectangular.
vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  // La franja inferior del PNG transparente de Damon contiene la roca.
  vec4 base = flixel_texture2D(bitmap, vec2(uv.x, 0.776 + 0.206 * uv.y));
  float ancho = smoothstep(0.0, 0.26, min(uv.x, 1.0 - uv.x));
  float alto = smoothstep(0.0, 0.25, uv.y) * (1.0 - smoothstep(0.55, 1.0, uv.y));
  float gris = base.r * mix(0.51, 0.28, uv.x);
  return vec4(vec3(gris), base.a) * ancho * alto;
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
