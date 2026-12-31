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

// Piso roto por la gravedad: grietas negras y pedazos de madera que saltan y vuelven a caer. Va debajo de los personajes.
uniform float uTiempo;
uniform float uFuerza;
// Segundos desde el ultimo golpe.
uniform float uGolpe;
// Donde esta parado cada quien, de 0 a 1 a lo ancho de la pieza.
uniform float uSilver;
uniform float uNovio;
// Cuanto fallan las grietas (menos si el jugador apago los destellos).
uniform float uFalla = 1.0;

vec2 azar2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 4375.85); }
float ruido(vec2 p)
{
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(azar2(i).x, azar2(i + vec2(1.0, 0.0)).x, f.x), mix(azar2(i + vec2(0.0, 1.0)).x, azar2(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

vec4 principal(vec2 openfl_TextureCoordv)
{
  float base = flixel_texture2D(bitmap, openfl_TextureCoordv).a;
  vec2 p = openfl_TextureCoordv;
  // Pedido del usuario: la parte agrietada falla, con saltos de lado.
  float paso_f = floor(uTiempo * 15.0);
  vec2 renglon = azar2(vec2(floor(p.y * 38.0), paso_f));
  float rafaga = step(0.62, azar2(vec2(floor(uTiempo * 2.6), 7.0)).x);
  p.x += step(0.70, renglon.x) * (renglon.y - 0.5) * 0.020 * rafaga * uFalla;
  // La pieza mide 2800 x 620; los pies quedan a 0.34 de alto. Hacia abajo el piso se acerca y todo se ve mas grande.
  float hondo = (p.y - 0.34);
  float lente = 1.0 / (1.0 + max(hondo, -0.2) * 0.9);
  vec2 centro = abs(p.x - uSilver) < abs(p.x - uNovio) ? vec2(uSilver, 1.0) : vec2(uNovio, 0.72);
  vec2 q = vec2((p.x - centro.x) * 4.5 * lente, hondo * 2.7);
  float r = length(q);
  float abre = min(1.0, 0.45 + uGolpe * 5.0) * centro.y * 0.95;
  vec3 col = vec3(0.0);
  float a = 0.0;

  if (r < abre && p.y > 0.14)
  {
    // Mas cuarteado cerca de los pies. Distancia exacta a la orilla de cada pedazo: rajas finas y parejas.
    vec2 z = q * (5.4 - 1.6 * min(r, 1.0)) + (ruido(q * 9.0) - 0.5) * 0.35 + centro.x * 9.0;
    vec2 i = floor(z);
    vec2 f = fract(z);
    vec2 cerca_c = vec2(0.0);
    vec2 cerca_o = vec2(0.0);
    float d1 = 8.0;
    for (int y = -1; y <= 1; y++)
      for (int x = -1; x <= 1; x++)
      {
        vec2 o = vec2(float(x), float(y));
        vec2 v = o + azar2(i + o) - f;
        float d = dot(v, v);
        if (d < d1) { d1 = d; cerca_c = v; cerca_o = o; }
      }
    float orilla = 8.0;
    for (int y = -2; y <= 2; y++)
      for (int x = -2; x <= 2; x++)
      {
        vec2 o = cerca_o + vec2(float(x), float(y));
        vec2 v = o + azar2(i + o) - f;
        vec2 dif = v - cerca_c;
        if (dot(dif, dif) > 0.0001) orilla = min(orilla, dot(0.5 * (cerca_c + v), normalize(dif)));
      }
    float borra = 1.0 - smoothstep(abre * 0.35, abre * (0.75 + 0.25 * ruido(q * 5.0 + 3.0)), r);
    float gordo = (0.018 + 0.060 * borra * borra) * step(0.02, borra);
    float raja = 1.0 - smoothstep(gordo, gordo + 0.018, orilla);
    // Pedido del usuario: grietas negras, sin nada de luz. Solo una sombra suave bajo sus pies.
    float hoyo = exp(-r * r * 9.0) * 0.40;
    a = max(raja * min(1.0, borra * 2.2), hoyo);
  }

  // Escombros: tirados en el piso; con cada golpe saltan y caen.
  for (int n = 0; n < 2; n++)
  {
    float k = float(n);
    vec2 c = vec2(p.x * (34.0 - 12.0 * k), 0.0);
    float id = floor(c.x) + k * 91.0;
    vec2 h = azar2(vec2(id, 4.7 + k));
    if (h.x > 0.45)
    {
      float suelo = 0.30 + 0.42 * h.y + 0.10 * k;
      float vuelo = uGolpe * 2.6 * (0.8 + 0.5 * h.x);
      float salto = max(0.0, vuelo * (1.0 - vuelo)) * (0.5 + 0.9 * h.y) * step(vuelo, 1.0);
      vec2 e = vec2((fract(c.x) - 0.5 - (h.y - 0.5) * 0.4) / (34.0 - 12.0 * k) * 2800.0, (p.y - suelo + salto) * 620.0);
      float tam = (6.0 + 13.0 * h.x) * (0.8 + suelo);
      float giro = h.x * 6.0 + salto * 9.0;
      vec2 g = vec2(e.x * cos(giro) - e.y * sin(giro), e.x * sin(giro) + e.y * cos(giro));
      float piedra = 1.0 - smoothstep(tam - 1.5, tam, max(abs(g.x) * 0.75 + abs(g.y) * 0.35, abs(g.y) * 1.25));
      float cerca = 1.0 - smoothstep(0.10, 0.24, min(abs(p.x - uSilver), abs(p.x - uNovio) * 1.3));
      piedra *= cerca;
      // Cara de arriba clara, la de abajo oscura, y su sombra cuando esta en el aire.
      vec3 tono = mix(vec3(0.10, 0.04, 0.09), vec3(0.78, 0.44, 0.52), smoothstep(0.15, -0.35, e.y / tam));
      float sombra = (1.0 - smoothstep(0.5, 1.0, length(vec2(e.x / tam, (p.y - suelo) * 620.0 / (tam * 0.4) - 1.6)))) * 0.45 * cerca;
      col = mix(col * a, vec3(0.0), sombra) ;
      a = max(a, sombra);
      col = a > 0.0 ? col / a : col;
      col = mix(col, tono, piedra);
      a = max(a, piedra);
    }
  }
  a *= uFuerza * base;
  return vec4(min(col, 1.0) * a, a);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
