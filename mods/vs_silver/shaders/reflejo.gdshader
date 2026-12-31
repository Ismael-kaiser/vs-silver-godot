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

// Reflejo de un personaje en el suelo del modo de particulas, como en agua.
// La pieza es la copia volteada del personaje (la misma de su sombra): arriba quedan los pies.
uniform float uTiempo;
// Cuadro de la animacion en la hoja: x, y (arriba), z, w (abajo).
uniform vec4 uMarco;
// Tinte del agua.
uniform vec3 uTinte;
// Capas de particulas: fila de la hoja que toca el suelo. En 0 la pieza es un personaje.
uniform float uCorte;

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  if (uCorte > 0.0)
  {
    // Copia volteada de una capa de particulas: solo se ve lo que en la original esta sobre el suelo.
    if (uv.y > uCorte)
    {
      return vec4(0.0);
    }
    float h = clamp((uCorte - uv.y) * 3.0, 0.0, 1.0);
    float o = sin(h * 40.0 - uTiempo * 2.6) + 0.5 * sin(h * 85.0 + uTiempo * 1.9 + uv.x * 60.0);
    vec4 k = flixel_texture2D(bitmap, vec2(uv.x + o * (0.0015 + 0.006 * h), uv.y));
    float f = 0.85 + 0.15 * sin(h * 150.0 - uTiempo * 4.0 + o);
    return k * f * pow(1.0 - h, 1.3);
  }
  float alto = max(uMarco.w - uMarco.y, 0.0001);
  // 0 en los pies (donde toca el agua), 1 en la cabeza (lo mas hondo del reflejo).
  float hondo = clamp((uMarco.w - uv.y) / alto, 0.0, 1.0);
  // Ondas que corren y se abren con la profundidad.
  float onda = sin(hondo * 46.0 - uTiempo * 3.1) + 0.55 * sin(hondo * 93.0 + uTiempo * 2.2 + uv.x * 140.0);
  float ancho = uMarco.z - uMarco.x;
  vec2 q = vec2(uv.x + onda * (0.004 + 0.016 * hondo) * ancho, uv.y);
  q.x = clamp(q.x, uMarco.x, uMarco.z);
  vec4 c = flixel_texture2D(bitmap, q);
  // Lineas claras de la superficie del agua.
  float franja = 0.86 + 0.14 * sin(hondo * 170.0 - uTiempo * 4.3 + onda * 1.5);
  vec3 col = mix(c.rgb, uTinte * c.a, 0.18) * franja;
  float desvanece = pow(1.0 - hondo, 1.1);
  return vec4(col, c.a) * desvanece;
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
