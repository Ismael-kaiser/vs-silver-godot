shader_type canvas_item;
render_mode blend_add;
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

uniform float uPulso;

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec4 mascara = flixel_texture2D(bitmap, openfl_TextureCoordv);
  float metal = clamp((mascara.r - mascara.b) * 4.0, 0.0, 1.0);
  float nucleo = clamp((mascara.a - 0.68) * 2.5, 0.0, 0.8);
  vec3 halo = mix(vec3(0.04, 0.55, 1.0), vec3(1.0, 0.48, 0.03), metal);
  vec3 luz = mix(halo, vec3(1.0, 0.96, 0.81), nucleo);
  float fuerza = mascara.a * uPulso;
  return vec4(luz * fuerza, fuerza);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = vec4(r.rgb, 1.0);
}
