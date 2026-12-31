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

uniform float uPrisma;
uniform float uTiempo;
vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec4 m = flixel_texture2D(bitmap, uv);
  vec2 d = vec2(.012+.004*sin(uTiempo*31.),.004*cos(uTiempo*23.))*uPrisma;
  float a = m.a;
  if (uPrisma > .0) a = max(a, max(flixel_texture2D(bitmap,uv+d).a,flixel_texture2D(bitmap,uv-d).a));
  vec3 c = m.rgb + vec3(.02,.8,1.)*(a-m.a + uPrisma*m.a*.3);
  return vec4(min(c,vec3(a)),a);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
