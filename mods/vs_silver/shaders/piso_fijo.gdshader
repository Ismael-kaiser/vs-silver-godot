shader_type canvas_item;
render_mode blend_premul_alpha;
// Modo fijo (telefono): el piso roto de la gravedad con las grietas ya dibujadas en una imagen (piso_horno.gdshader).
// Lo que se mueve sigue vivo: los fallos de lado, el golpe que las abre y los escombros que saltan.
uniform sampler2D u_grietas : repeat_disable, filter_linear;
// Pedazo de la pieza completa (2800 x 620) que cubre este cuadro, y el pedazo que cubre la imagen: origen y medida.
uniform vec4 u_region = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 u_zona = vec4(0.0, 0.0, 1.0, 1.0);
uniform float uTiempo;
uniform float uFuerza;
uniform float uGolpe;
uniform float uNovio = 0.5;
uniform float uFalla = 1.0;

vec2 azar2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 4375.85); }

void fragment() {
  vec2 p = u_region.xy + UV * u_region.zw;
  float paso_f = floor(uTiempo * 15.0);
  vec2 renglon = azar2(vec2(floor(p.y * 38.0), paso_f));
  float rafaga = step(0.62, azar2(vec2(floor(uTiempo * 2.6), 7.0)).x);
  p.x += step(0.70, renglon.x) * (renglon.y - 0.5) * 0.020 * rafaga * uFalla;
  vec3 col = vec3(0.0);
  float a = 0.0;
  vec2 g = (p - u_zona.xy) / u_zona.zw;
  if (g.x > 0.0 && g.x < 1.0 && g.y > 0.0 && g.y < 1.0)
  {
    a = texture(u_grietas, g).r;
    // Recien cae el golpe las grietas se abren desde los pies (dura una decima de segundo).
    float abre = min(1.0, 0.45 + uGolpe * 5.0);
    if (abre < 1.0)
    {
      float hondo = (p.y - 0.34);
      float lente = 1.0 / (1.0 + max(hondo, -0.2) * 0.9);
      float r = length(vec2((p.x - uNovio) * 4.5 * lente, hondo * 2.7));
      a *= 1.0 - smoothstep(abre * 0.684 * 0.55, abre * 0.684, r);
    }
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
      vec2 gg = vec2(e.x * cos(giro) - e.y * sin(giro), e.x * sin(giro) + e.y * cos(giro));
      float piedra = 1.0 - smoothstep(tam - 1.5, tam, max(abs(gg.x) * 0.75 + abs(gg.y) * 0.35, abs(gg.y) * 1.25));
      float cerca = 1.0 - smoothstep(0.10, 0.24, abs(p.x - uNovio) * 1.3);
      piedra *= cerca;
      vec3 tono = mix(vec3(0.10, 0.04, 0.09), vec3(0.78, 0.44, 0.52), smoothstep(0.15, -0.35, e.y / tam));
      float sombra = (1.0 - smoothstep(0.5, 1.0, length(vec2(e.x / tam, (p.y - suelo) * 620.0 / (tam * 0.4) - 1.6)))) * 0.45 * cerca;
      col = mix(col * a, vec3(0.0), sombra);
      a = max(a, sombra);
      col = a > 0.0 ? col / a : col;
      col = mix(col, tono, piedra);
      a = max(a, piedra);
    }
  }
  a *= uFuerza;
  COLOR = vec4(min(col, 1.0) * a, a);
}

// Para Ale: lo pesado lo cargo yo, tu solo disfruta. Isra.
