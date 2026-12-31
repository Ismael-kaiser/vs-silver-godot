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

uniform float uAvance;

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec4 base = flixel_texture2D(bitmap, uv);
  float posicion = -0.25 + 1.5 * uAvance;
  float distancia = (uv.x + 0.14 * uv.y - posicion) * 12.0;
  float canto = 1.0 - smoothstep(0.025, 0.23, min(uv.y, 1.0 - uv.y));
  float reflejo = exp(-distancia * distancia) * (0.08 + 0.19 * canto);
  return vec4(min(base.rgb + vec3(0.54, 0.83, 0.87) * base.a * reflejo, vec3(base.a)), base.a);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
