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

// Intro de Chaotic Zone (pedido de Damon): luz blanca como si estuvieras debajo del mar.
// Varios rayos bajan desde la superficie del agua, se mecen y titilan; arriba brilla el oleaje
// y en el piso se dibuja la red de luz (causticas) que deja el agua. Nada de cono de lampara.
// ISRA Y ALE. Para Alejandra Fulguera, mi amor: te extrano.
uniform float uFuerza;
uniform float uTiempo;

float ruido(vec2 p)
{
  return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float niebla(vec2 p)
{
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(ruido(i), ruido(i + vec2(1.0, 0.0)), f.x), mix(ruido(i + vec2(0.0, 1.0)), ruido(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Red de causticas: lineas brillantes donde dos ondas se cruzan.
float causticas(vec2 p, float t)
{
  float c = 0.0;
  vec2 q = p;
  for (int i = 0; i < 3; i++)
  {
    float k = float(i);
    q += vec2(sin(q.y * 1.3 + t * (0.6 + 0.2 * k)), cos(q.x * 1.1 - t * (0.5 + 0.15 * k))) * 0.55;
    c += 1.0 / (1.0 + 18.0 * abs(sin(q.x + q.y * 0.7) * cos(q.y - q.x * 0.4)));
  }
  return c / 3.0;
}

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  float t = uTiempo;
  float piso = 0.93;
  float altura = clamp(uv.y / piso, 0.0, 1.0);

  // Los rayos salen de un punto por encima del cuadro, como el sol visto desde abajo del agua.
  vec2 origen = vec2(0.5 + 0.06 * sin(t * 0.21), -0.55);
  vec2 d = uv - origen;
  float angulo = atan(d.x, d.y);
  // Cada rayo es una franja de angulo; el ruido los hace aparecer, ensancharse y apagarse despacio.
  float franjas = niebla(vec2(angulo * 26.0 + t * 0.35, t * 0.18)) * 0.62
                + niebla(vec2(angulo * 61.0 - t * 0.55, t * 0.31 + 4.0)) * 0.38;
  float rayos = pow(smoothstep(0.38, 0.95, franjas), 1.6);
  // Abanico mas fuerte al centro (sobre el personaje) y suave a los lados.
  float abanico = 1.0 - smoothstep(0.05, 0.34, abs(angulo));
  // Los rayos se desvanecen al bajar, como en el agua profunda; no llegan con fuerza al piso.
  float caida = mix(1.0, 0.35, altura) * (1.0 - smoothstep(piso - 0.04, piso + 0.01, uv.y));
  float haz = rayos * abanico * caida * 0.55;
  // Velo general de luz alrededor de los rayos.
  haz += abanico * caida * 0.07;

  // Oleaje brillante arriba: la superficie del mar vista desde abajo.
  float superficie = (1.0 - smoothstep(0.0, 0.22, uv.y)) * abanico;
  float ola = causticas(vec2(uv.x * 9.0, uv.y * 14.0), t * 1.4);
  haz += superficie * (0.10 + 0.45 * ola);

  // Particulas (plancton) flotando dentro de la luz.
  vec2 celda = vec2(uv.x * 70.0, uv.y * 90.0 + t * 1.2);
  vec2 ci = floor(celda);
  vec2 cf = fract(celda) - 0.5;
  float suerte = ruido(ci);
  float mota = step(0.965, suerte) * (1.0 - smoothstep(0.05, 0.22, length(cf)));
  haz += mota * abanico * caida * (0.5 + 0.5 * sin(t * 2.0 + suerte * 30.0)) * 0.6;

  // Piso: ovalo de luz con la red de causticas moviendose encima.
  vec2 pp = (uv - vec2(0.5, piso)) / vec2(0.40, 0.040);
  float dp = length(pp);
  float ovalo = 1.0 - smoothstep(0.2, 1.0, dp);
  float red = causticas(vec2(uv.x * 22.0, (uv.y - piso) * 120.0), t * 1.7);
  float mancha = ovalo * (0.20 + 0.75 * red) * 0.55;

  // Se enciende con un fundido suave (no parpadea como foco).
  float fuerza = uFuerza * uFuerza * (3.0 - 2.0 * uFuerza);
  float brillo = (haz + mancha) * fuerza;
  // Blanco, con un toque frio apenas perceptible.
  vec3 color = vec3(0.94, 0.98, 1.0) * brillo;
  return vec4(color, min(brillo, 1.0)) * openfl_Alphav;
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = vec4(r.rgb, 1.0);
}
