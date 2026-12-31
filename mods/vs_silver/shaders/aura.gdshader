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

// Energia de Silver en Spatial Power: resplandor, hilos de luz que se quedan atras y particulas que se sueltan.
uniform float uTiempo;
uniform float uFuerza;

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec4 principal(vec2 openfl_TextureCoordv)
{
  float a = flixel_texture2D(bitmap, openfl_TextureCoordv).a;
  // x de -1.4 a 1.4, y de -1 a 1; Silver esta en el centro y mira a la derecha.
  vec2 q = (openfl_TextureCoordv - 0.5) * vec2(2.8, 2.0);
  float t = uTiempo;
  float orilla = (1.0 - smoothstep(0.75, 1.0, abs(q.y))) * (1.0 - smoothstep(1.05, 1.4, abs(q.x)));

  float d = length(q * vec2(1.7, 1.0));
  vec3 col = vec3(0.16, 0.55, 1.0) * exp(-d * d * 3.6) * 0.62 + vec3(0.45, 0.90, 1.0) * exp(-d * d * 11.0) * 0.30;

  // Estela: hilos que nacen en el cuerpo y se abren hacia atras, ondulando.
  float x = 0.15 - q.x;
  if (x > 0.0)
  {
    float largo = exp(-x * 1.5) * smoothstep(0.0, 0.22, x);
    for (int i = 0; i < 7; i++)
    {
      float k = float(i);
      float y = -0.62 + k * 0.19 + (0.05 + 0.13 * x) * sin(x * 5.5 - t * 4.2 + k * 1.9) - 0.10 * x;
      float hilo = exp(-abs(q.y - y) * (34.0 - 14.0 * min(x, 1.0)));
      col += mix(vec3(0.25, 0.80, 1.0), vec3(0.58, 0.36, 1.0), fract(k * 0.37)) * hilo * largo * (0.45 + 0.25 * sin(x * 9.0 - t * 7.0 + k * 2.6));
    }
  }

  // Particulas en dos capas, suben y se van hacia atras.
  for (int i = 0; i < 2; i++)
  {
    float k = float(i);
    vec2 g = (q + vec2(t * (0.30 + 0.22 * k), t * (0.34 + 0.16 * k))) * (6.0 + 3.0 * k) + k * 13.0;
    vec2 c = floor(g);
    float h = azar(c);
    if (h > 0.62)
    {
      vec2 f = fract(g) - 0.5 - (vec2(azar(c + 3.1), azar(c + 7.7)) - 0.5) * 0.6;
      float brillo = smoothstep(0.17, 0.0, length(f)) * (0.55 + 0.45 * sin(t * 5.0 + h * 50.0));
      col += mix(vec3(0.60, 0.95, 1.0), vec3(0.75, 0.62, 1.0), azar(c + 1.7)) * brillo * exp(-d * 1.15) * 1.5;
    }
  }
  return vec4(min(col * orilla * uFuerza, 1.0) * a, a * 0.0);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = vec4(r.rgb, 1.0);
}
