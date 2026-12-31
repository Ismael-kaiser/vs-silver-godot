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

// Pulido de menus (pausa y juego libre): un destello que recorre la pieza cada cierto tiempo y un filo de neon que late.
// ISRA Y ALE. Para Alejandra Fulguera, mi amor: te extrano.
uniform float uTiempo;
uniform float uFuerza;
uniform float uFilo;
uniform float uPaso;
uniform vec3 uColor;

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec4 c = flixel_texture2D(bitmap, uv);
  float crudo = tex_pre(bitmap, uv).a;
  // El destello cruza en el primer tercio de cada vuelta y descansa el resto.
  float fase = fract(uTiempo / max(uPaso, 0.1));
  float frente = -0.45 + 1.95 * min(1.0, fase / 0.34);
  float d = (uv.x + (uv.y - 0.5) * 0.30 - frente) * 9.0;
  float destello = exp(-d * d) * uFuerza;
  vec3 col = c.rgb + uColor * c.a * destello;
  if (uFilo > 0.0)
  {
    // Filo de neon en la orilla izquierda de la pieza.
    float izq = tex_pre(bitmap, uv - vec2(6.0 / openfl_TextureSize.x, 0.0)).a;
    float orilla = crudo * (1.0 - izq);
    col += uColor * orilla * uFilo * (0.55 + 0.45 * sin(uTiempo * 2.4)) * openfl_Alphav;
  }
  return vec4(col, c.a);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
