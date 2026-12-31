shader_type canvas_item;
// Modo fijo (telefono): dibuja UNA vez las grietas del piso, ya abiertas, para guardarlas en una imagen.
// Es la misma cuenta que piso.gdshader (si cambian alla, cambiar aqui), sin fallos, sin golpe y sin escombros.
uniform float uNovio = 0.5;

vec2 azar2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 4375.85); }
float ruido(vec2 p)
{
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(azar2(i).x, azar2(i + vec2(1.0, 0.0)).x, f.x), mix(azar2(i + vec2(0.0, 1.0)).x, azar2(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

void fragment() {
  vec2 p = UV;
  float hondo = (p.y - 0.34);
  float lente = 1.0 / (1.0 + max(hondo, -0.2) * 0.9);
  vec2 centro = vec2(uNovio, 0.72);
  vec2 q = vec2((p.x - centro.x) * 4.5 * lente, hondo * 2.7);
  float r = length(q);
  float abre = centro.y * 0.95;
  float a = 0.0;
  if (r < abre && p.y > 0.14)
  {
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
    float hoyo = exp(-r * r * 9.0) * 0.40;
    a = max(raja * min(1.0, borra * 2.2), hoyo);
  }
  COLOR = vec4(a, a, a, 1.0);
}

// Para Ale: hasta el piso roto lo cuido, para que tu juego corra bonito. Isra.
