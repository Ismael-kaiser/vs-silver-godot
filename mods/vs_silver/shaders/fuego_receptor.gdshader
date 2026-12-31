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

// Spatial Power (pedido de Damon): los marcos azules que rodean a los receptores arden con fuego azul y brillan fuerte.
// El marco (aura) queda quieto; solo el fuego se mueve.
// ISRA Y ALE. Para Alejandra Fulguera, mi amor: te extrano.
uniform float uTiempo;
uniform float uPulso;
// Agarre: 1 en el instante en que el jugador acierta la nota de ese receptor, y baja a 0. Cada receptor lleva el suyo.
instance uniform float uAgarre = 0.0;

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

// Turbulencia de tres octavas: da lenguas grandes con detalle fino, como fuego de verdad.
float turbulencia(vec2 p)
{
  return niebla(p) * 0.55 + niebla(p * 2.1 + 7.3) * 0.30 + niebla(p * 4.3 + 19.1) * 0.15;
}

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec2 px = 1.0 / openfl_TextureSize;
  // Al agarrar la nota, marco y llama se retuercen como un puno que aprieta; en reposo (0) no cambia nada.
  float g = uAgarre;
  vec2 q0 = uv * openfl_TextureSize;
  uv += px * g * 9.0 * vec2(sin(q0.y * 0.085 + uTiempo * 46.0), 0.6 * sin(q0.x * 0.085 + uTiempo * 39.0));
  vec2 q = uv * openfl_TextureSize;
  float a = tex_pre(bitmap, uv).a;

  // El calor sube: se busca el marco hacia abajo; mientras mas arriba, mas se tuerce el camino con la turbulencia.
  float t = uTiempo;
  float tuerce = turbulencia(vec2(q.x * 0.022, q.y * 0.016 + t * 1.9)) - 0.5;
  float fino = turbulencia(vec2(q.x * 0.060 + 31.0, q.y * 0.040 + t * 3.6)) - 0.5;
  float calor = 0.0;
  // Cada punto empieza a buscar a una altura un poco distinta: asi la llama sale lisa, sin anillos.
  float inicio = ruido(q + fract(t) * 17.0);
  for (int i = 1; i <= 18; i++)
  {
    float k = float(i) - inicio;
    vec2 d = vec2((tuerce * 2.7 + fino * 1.0) * k, 3.5 * k);
    calor += tex_pre(bitmap, uv + d * px).a * (1.0 - k / 19.0);
  }
  calor *= 0.235;
  // Ahorro sin cambio de imagen: sin marco aqui ni debajo no hay llama, chispas ni filo; todo da cero.
  if (calor <= 0.0 && a <= 0.0)
  {
    return vec4(0.0);
  }
  // La llama se rompe en lenguas: donde la turbulencia es baja se apaga antes y deja puntas.
  float lengua = turbulencia(vec2(q.x * 0.034, q.y * 0.024 + t * 2.7));
  float forma = calor * (0.35 + 1.35 * lengua) - 0.16 * (1.0 - lengua);
  // La llama crece y se llena mientras aprieta.
  forma += 0.20 * g * smoothstep(0.0, 0.12, calor);
  float llama = smoothstep(0.10, 0.62, forma);
  float nucleo = smoothstep(0.50, 1.05, forma);
  llama *= 0.90 + 0.10 * sin(t * 23.0 + q.x * 0.03);

  // Chispas que suben y se apagan.
  vec2 celda = vec2(q.x / 15.0, (q.y + t * 105.0) / 24.0);
  vec2 ci = floor(celda);
  vec2 cf = fract(celda) - 0.5;
  float suerte = ruido(ci);
  cf.x += (ruido(ci + 3.7) - 0.5) * 0.6;
  float chispa = step(0.86, suerte) * (1.0 - smoothstep(0.03, 0.17, length(cf * vec2(1.0, 0.55))));
  chispa *= smoothstep(0.02, 0.18, calor) * (0.5 + 0.5 * sin(t * 30.0 + suerte * 40.0));

  // Rampa de color del fuego azul: orilla azul profundo, cuerpo celeste, corazon casi blanco.
  vec3 fuego = mix(vec3(0.0, 0.10, 0.85), vec3(0.05, 0.48, 1.0), smoothstep(0.0, 0.55, llama));
  fuego = mix(fuego, vec3(0.45, 0.86, 1.0), nucleo);
  // Mientras aprieta, el corazon no llega a blanco: la llama se queda azul intenso.
  fuego = mix(fuego, vec3(0.92, 0.98, 1.0), smoothstep(0.75, 1.0, nucleo) * 0.8 * (1.0 - 0.75 * g));
  vec3 col = fuego * llama * (1.25 + 0.30 * g);
  col += vec3(0.6, 0.9, 1.0) * chispa;

  // El marco: quieto, muy brillante, con el filo casi blanco.
  float marco = a * (1.7 + 0.6 * uPulso + 0.5 * g);
  vec3 colorMarco = mix(vec3(0.0, 0.30, 1.0), vec3(0.30, 0.78, 1.0), smoothstep(0.25, 0.8, a));
  colorMarco = mix(colorMarco, vec3(0.90, 0.98, 1.0), smoothstep(0.72, 1.0, a));
  col += colorMarco * marco;

  col *= mix(vec3(1.0), vec3(0.40, 0.78, 1.10), g);
  float fuerza = clamp(max(max(col.r, col.g), col.b), 0.0, 1.0);
  return vec4(min(col, 1.6), fuerza) * openfl_Alphav;
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = vec4(r.rgb, 1.0);
}
