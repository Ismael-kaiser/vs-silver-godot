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

// El viaje se dibuja en el cielo. Los personajes, el piso y las notas tienen su propia capa.
uniform float uTiempo;

const float VUELTA = 6.2831853;

float semilla(vec2 id)
{
  vec3 p = fract(vec3(id.xyx) * vec3(0.1031, 0.1030, 0.0973));
  p += dot(p, p.yzx + 33.33);
  return fract((p.x + p.y) * p.z);
}

// La distancia logaritmica da mas velocidad a las estrellas cercanas a los bordes.
float estrellas(vec2 p, float t, float sectores, float rapidez, float capa)
{
  float r = length(p);
  float a = atan(p.y, p.x) + 0.34 * r * r / (1.0 + r);
  vec2 campo = vec2(a * sectores / VUELTA, log(r + 0.16) * 5.2 - t * rapidez);
  vec2 celda = floor(campo);
  vec2 sitio = fract(campo);
  float h = semilla(vec2(mod(celda.x, sectores) + capa, celda.y));
  float centro = 0.18 + 0.64 * semilla(celda.yx + 26.0 + capa);
  float salida = 0.33 + 0.53 * h;
  float largo = 0.08 + 0.38 * h * smoothstep(0.17, 0.98, r);
  float recorrido = (sitio.y - salida + largo) / (largo + 0.058);
  float punta = pow(clamp(recorrido, 0.0, 1.0), 0.52) * (1.0 - smoothstep(0.77, 1.0, recorrido));
  float ancho = (0.042 + 0.029 * h) / max(r, 0.42);
  float perfil = 1.0 - smoothstep(ancho * punta * 0.33, ancho * punta + 0.003, abs(sitio.x - centro));
  float cola = smoothstep(0.0, 0.40, recorrido) * (1.0 - smoothstep(0.76, 1.0, recorrido));
  return step(0.60, h) * perfil * cola * smoothstep(0.04, 0.29, r);
}

float espiral(vec2 q, vec2 centro, vec2 escala, float giro)
{
  vec2 p = q - centro;
  float c = cos(giro), s = sin(giro);
  p = vec2(p.x * c - p.y * s, p.x * s + p.y * c) * escala;
  float r = length(p);
  if (r >= 1.4) return 0.0;
  float a = atan(p.y, p.x);
  float brazo = pow(0.5 + 0.5 * cos(2.0 * a - 8.6 * log(1.0 + r)), 5.0);
  float halo = 0.40 * exp(-r * 2.8) + 0.58 * exp(-r * 9.7);
  float granos = 0.55 + 0.45 * semilla(floor(p * 88.0));
  return (halo + brazo * exp(-r * 1.10) * granos) * (1.0 - smoothstep(0.62, 1.4, r));
}

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec2 q = (uv - 0.5) * vec2(4.7, 2.8);
  vec2 fuga = vec2(0.08 * sin(uTiempo * 0.66), -0.14);
  vec2 rayo = q - fuga;
  float r2 = dot(rayo, rayo);
  // La lente curva el fondo y separa sus capas hacia afuera desde el punto de fuga.
  vec2 lente = fuga + rayo / (1.0 + 0.21 * r2);
  vec2 deriva = vec2(sin(uTiempo * 0.44), cos(uTiempo * 0.37)) * 0.033;
  vec2 mapa = vec2(lente.x / 2.6, lente.y / 1.4) + 0.5 + deriva;
  vec3 foto = tex_pre(bitmap, clamp(mapa, 0.001, 0.999)).rgb;
  float bordes = smoothstep(0.01, 0.14, mapa.x) * (1.0 - smoothstep(0.86, 0.99, mapa.x));
  bordes *= smoothstep(0.01, 0.16, mapa.y) * (1.0 - smoothstep(0.84, 0.99, mapa.y));
  float nebulosa = pow(dot(foto, vec3(0.299, 0.587, 0.114)), 0.88) * bordes * 1.32;
  vec2 boveda = q + (lente - q) * 0.40 + deriva;
  float galaxias = espiral(boveda, vec2(-0.76, -0.46), vec2(1.43, 3.13), 0.34 + 0.07 * sin(uTiempo));
  galaxias += 0.86 * espiral(boveda, vec2(0.89, -0.22), vec2(2.18, 3.72), -0.48);
  float flujo = 0.38 * estrellas(rayo, uTiempo, 76.0, 4.2, 13.0)
    + 0.65 * estrellas(rayo, uTiempo, 57.0, 6.0, 35.0)
    + 0.91 * estrellas(rayo, uTiempo, 43.0, 7.6, 63.0);
  float tinta = min(1.0, nebulosa + galaxias * 0.72 + flujo);
  float alfa = flixel_texture2D(bitmap, uv).a;
  return vec4(vec3((1.0 - tinta) * alfa), alfa);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
