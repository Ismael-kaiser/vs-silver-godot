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

// Intro de Chaotic Zone (pedido de Damon): pequeno destello en los ojos de Silver justo antes de que entre el escenario.
// No es una estrella: son los mismos ojos que se encienden mas, con un halo de luz alrededor, como en Spatial Power.
// ISRA Y ALE. Para Alejandra Fulguera, mi amor: te extrano.
uniform float uFuerza;

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec2 px = 1.0 / openfl_TextureSize;
  float a = tex_pre(bitmap, uv).a;
  // Halo: la forma del ojo desenfocada en dos anillos.
  float halo = 0.0;
  for (int i = 0; i < 12; i++)
  {
    float ang = float(i) * 0.5236;
    vec2 d = vec2(cos(ang), sin(ang));
    halo += tex_pre(bitmap, uv + d * px * 5.0).a + tex_pre(bitmap, uv + d * px * 10.0).a * 0.7;
  }
  halo /= 20.4;
  float brillo = (halo * 1.5 + a * 0.6) * uFuerza;
  vec3 color = mix(vec3(0.62, 0.88, 1.0), vec3(1.0), a) * brillo;
  return vec4(color, min(brillo, 1.0)) * openfl_Alphav;
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = vec4(r.rgb, 1.0);
}
