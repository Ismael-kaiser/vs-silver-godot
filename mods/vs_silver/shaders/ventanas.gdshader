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

// Ventanas de los edificios en la intro de Chaotic Zone, con todo a oscuras.
// La capa (capa-ventanas.py) trae cada ventana dibujada con su codigo: R = su fase, G = su velocidad.
// Cada ventana se prende, destella y se apaga a su propio ritmo.
uniform float uTiempo;
uniform float uFuerza;

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec4 c = tex_pre(bitmap, openfl_TextureCoordv);
  if (c.a < 0.5)
  {
    return vec4(0.0);
  }
  float fase = c.r / c.a;
  float vel = c.g / c.a;
  float ciclo = fract(fase * 7.3 + uTiempo * (0.08 + vel * 0.22));
  // Encendida un poco menos de la mitad del tiempo, con entrada y salida suaves.
  float prende = smoothstep(0.0, 0.08, ciclo) * (1.0 - smoothstep(0.32, 0.50, ciclo));
  float chispa = 0.75 + 0.25 * sin(uTiempo * (5.0 + vel * 7.0) + fase * 40.0);
  float k = prende * chispa * uFuerza * openfl_Alphav;
  vec3 col = mix(vec3(1.0, 0.72, 0.35), vec3(1.0, 0.93, 0.72), (chispa - 0.75) * 4.0);
  return vec4(col * k, k);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
