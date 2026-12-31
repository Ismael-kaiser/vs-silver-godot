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


vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  float altura = clamp(uv.y / 0.92, 0.0, 1.0);
  float eje = 0.5 - 0.20 * pow(1.0 - altura, 1.65);
  float ancho = mix(0.023, 0.453, pow(altura, 0.84));
  float lateral = abs(uv.x - eje) / ancho;
  float cono = (1.0 - smoothstep(0.56, 1.0, lateral))
    * smoothstep(0.02, 0.22, uv.y) * (1.0 - smoothstep(0.896, 0.955, uv.y));
  vec2 piso = (uv - vec2(0.5, 0.92)) / vec2(0.38, 0.053);
  float mancha = (1.0 - smoothstep(0.18, 1.0, length(piso))) * 0.46;
  float a = flixel_texture2D(bitmap, uv).a;
  float brillo = (cono * (0.24 + 0.28 * altura) + mancha) * a;
  return vec4(vec3(brillo), brillo);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = vec4(r.rgb, 1.0);
}
