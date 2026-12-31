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

// Pantalla de carga: silueta de Silver y barra con un degradado RGB que corre.
// uEje 0: el degradado baja de blanco a colores (silueta); 1: los colores corren a lo largo (barra).
uniform float uTiempo;
uniform float uEje;

vec3 arcoiris(float t) { return clamp(0.5 + 0.75 * cos(6.2832 * (t + vec3(0.0, 0.33, 0.67))), 0.0, 1.0); }

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec4 m = flixel_texture2D(bitmap, uv);
  vec3 col;
  if (uEje < 0.5)
  {
	vec3 iris = arcoiris(uv.y * 0.8 - uTiempo * 0.25);
	col = mix(vec3(1.0), iris, smoothstep(0.05, 0.75, uv.y));
	// Un brillo sube por la silueta.
	col += 0.35 * exp(-pow((fract(uTiempo * 0.35) * 1.6 - 0.3 - uv.y) * 9.0, 2.0));
  }
  else col = arcoiris(uv.x * 0.6 - uTiempo * 0.4) * 1.1;
  return vec4(min(col, 1.0) * m.a, m.a);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
