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

// Fondo negro: otra galaxia, con un mar de estrellas, estrellas fugaces y un agujero negro que curva la luz.
uniform float uTiempo;
uniform float uZoom;
uniform float uFuerza;
// Aurora boreal de las partes con particulas: cortinas azules que caen como cascada sobre el negro.
uniform float uAurora;
// Altura del piso en esta pieza: la aurora es fondo y termina antes de llegar a el.
uniform float uPiso;
// Viaje a la velocidad de la luz antes de pasar al fondo blanco: de 0 a 1.
uniform float uSalto;

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p)
{
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}
float nube(vec2 p) { return ruido(p) * 0.55 + ruido(p * 2.1 + 3.7) * 0.28 + ruido(p * 4.3 + 9.1) * 0.17; }

vec3 aurora(vec2 q, float t)
{
  vec3 col = vec3(0.0);
  for (int i = 0; i < 3; i++)
  {
    float k = float(i);
    // El borde de abajo de cada cortina serpentea.
    float x = q.x + 0.16 * sin(q.y * 2.2 + t * 0.5 + k * 2.0);
    float orilla = 0.10 - k * 0.24 + 0.20 * sin(x * 1.5 + t * 0.42 + k * 2.1) + 0.10 * sin(x * 3.7 - t * 0.6 + k);
    float alto = orilla - q.y;
    float cae = smoothstep(-0.05, 0.10, alto) * exp(-max(alto, 0.0) * (1.25 + k * 0.25));
    // Hebras verticales, con brillo que escurre hacia abajo.
    float hebra = 0.30 + 0.70 * ruido(vec2(x * 15.0 + k * 7.0 + t * 0.25, 2.0 + k));
    float agua = 0.45 + 0.85 * ruido(vec2(x * 8.0 + k * 3.0, q.y * 2.6 - t * 1.7));
    vec3 tono = mix(vec3(0.16, 0.95, 0.86), vec3(0.14, 0.40, 1.0), smoothstep(0.0, 0.45, alto));
    tono = mix(tono, vec3(0.48, 0.20, 0.95), smoothstep(0.45, 1.15, alto));
    col += tono * cae * hebra * agua * (0.85 - k * 0.18);
  }
  return col;
}

// Cortinas de luz plateada, detras del planeta. Dos pliegues comparten las hebras.
float auroraOscura(vec2 uv, float t)
{
  float x = uv.x + uv.y * 0.075 + 0.019 * sin(uv.y * 5.0 + t * 0.47);
  float onda = sin(x * 13.0 - t * 0.53);
  float pliegue = sin(x * 29.0 + 2.4 * onda + t * 0.37);
  float borde = 0.327 + 0.077 * onda + 0.032 * pliegue;
  float h = borde - uv.y;
  float h2 = h - 0.104 + 0.064 * sin(x * 21.0 + t * 0.6);
  float luz = smoothstep(-0.018, 0.014, h) * (1.0 - smoothstep(0.0, 0.22, h));
  luz += 0.58 * smoothstep(-0.012, 0.009, h2) * (1.0 - smoothstep(0.0, 0.16, h2));
  float hilo = x * 312.0 + 8.0 * pliegue + t * 2.0;
  float hebras = 0.77 + 0.14 * sin(hilo) + 0.09 * sin(2.31 * hilo);
  return luz * hebras * (0.122 + 0.045 * pliegue) * smoothstep(0.38, 0.65, uv.x);
}

// El suelo se dibuja aparte. Las ultimas filas de cielo se pierden en negro.
float foto_de(vec2 uv)
{
  float alto = 1.0 - smoothstep(0.63, 0.72, uv.y);
  return tex_pre(bitmap, clamp(uv, 0.001, 0.999)).r * alto;
}

// El borde izquierdo del planeta recibe la luz de TON 618.
float planeta(float fondo, vec2 p, float t)
{
  float r2 = dot(p, p);
  if (r2 >= 1.0) return fondo;
  vec3 normal = vec3(p, sqrt(1.0 - r2));
  float sol = max(0.0, dot(normal, vec3(-0.90, -0.28, -0.32)));
  float relieve = nube(vec2(atan(normal.x, normal.z) * 4.0 - t * 0.16, p.y * 8.0));
  float filo = smoothstep(0.83, 0.99, r2);
  float gris = 0.005 + sol * (0.04 + 0.21 * relieve + 0.34 * filo);
  return mix(fondo, gris, 1.0 - smoothstep(0.95, 1.0, r2));
}

// Filas diagonales con estrellas a distintas distancias y tiempos de caida.
float lluvia(vec2 q, float t, float filas, float semilla)
{
  vec2 rumbo = vec2(-0.83205, 0.55470);
  float v = dot(q, vec2(-rumbo.y, rumbo.x)) * filas;
  float pista = abs(fract(v) - 0.5) / filas;
  if (pista >= 0.006) return 0.0;
  float id = floor(v);
  float h = azar(vec2(id, semilla));
  float paso = fract(t * (0.24 + h * 0.19) + h * 19.0);
  float largo = (paso - 0.5) * 4.6 - dot(q, rumbo);
  float cabeza = (1.0 - smoothstep(0.0, 0.009, abs(largo))) * (1.0 - smoothstep(0.0, 0.005, pista));
  float cola = (1.0 - smoothstep(0.0, 0.095 + 0.22 * h, largo)) * step(0.0, largo);
  cola *= 1.0 - smoothstep(0.0, 0.0043, pista);
  return (0.90 * cabeza + 0.72 * cola) * (0.35 + 0.65 * h);
}

float cielo(vec2 uv, float t)
{
  // El anillo animado de la otra capa ocupa la esquina superior izquierda.
  // Omitir solo zonas opacas. Durante el fundido vuelve a dibujarse todo.
  if (uv.y >= 0.82) return 0.0;
  if (uv.x < 0.466 && uv.y < 0.524 && uSalto == 0.0 && openfl_Alphav >= 1.0) return 0.0;
  float brillo = foto_de(uv);
  brillo *= 1.0 + 0.38 * (1.0 - smoothstep(0.07, 0.34, brillo));
  float borde = smoothstep(0.38, 0.59, uv.x) + smoothstep(0.45, 0.59, uv.y);
  brillo *= min(1.0, borde);
  if (uv.x > 0.38 && uv.y < 0.46) brillo += auroraOscura(uv, t);
  // El planeta de la foto queda al fondo. La luna cercana se desplaza por delante.
  vec2 luna = vec2(0.826 + 0.028 * sin(t * 0.27), 0.405 + 0.016 * cos(t * 0.31));
  brillo = planeta(brillo, (uv - luna) * vec2(1.77778, 1.0) / 0.077, t);
  // Dos planos de polvo oscuro a contraluz. Los bordes reciben luz a distinta altura.
  float altura = uv.y + 0.05 * sin(uv.x * 6.0 - t * 0.31);
  float franja = smoothstep(0.20, 0.53, altura) * (1.0 - smoothstep(0.62, 0.82, altura));
  if (franja > 0.0)
  {
    vec2 p = vec2(uv.x * 4.8 - t * 0.21, altura * 9.0);
    float masa = nube(p + vec2(0.0, sin(p.x + t * 0.28) * 0.45));
    float velo = ruido(vec2(uv.x * 8.0 + t * 0.13, altura * 19.0 + masa * 3.0));
    float densidad = smoothstep(0.28, 0.78, masa + 0.18 * velo);
    float hilo = 4.0 * densidad * (1.0 - densidad);
    brillo = brillo * (1.0 - franja * densidad * 0.74) + franja * hilo * (0.022 + 0.069 * velo);
  }
  vec2 q = (uv - 0.5) * vec2(3.0, 1.6875);
  // Las dos capas producen tanto trazos cortos como fugaces largas.
  float estelas = lluvia(q, t, 12.0, 17.0) + 0.62 * lluvia(q, t * 0.83, 17.0, 39.0);
  return brillo + estelas * (1.0 - smoothstep(0.48, 0.72, uv.y));
}


vec4 principal(vec2 openfl_TextureCoordv)
{
  vec4 base = flixel_texture2D(bitmap, openfl_TextureCoordv);
  if (uAurora > 0.0 && base.a > 0.0)
  {
    vec2 z = (openfl_TextureCoordv - 0.5) * vec2(1.6667, 1.0) * 2.8;
    vec3 luces = aurora(z, uTiempo) * smoothstep(0.0, 0.07, uPiso - openfl_TextureCoordv.y);
    // Bajo el suelo, la aurora se refleja como en agua: en espejo, ondulada y mas tenue hacia abajo.
    float hondo = openfl_TextureCoordv.y - uPiso;
    if (hondo > 0.0)
    {
      float onda = sin(hondo * 260.0 - uTiempo * 2.4) + 0.5 * sin(hondo * 140.0 + openfl_TextureCoordv.x * 45.0 + uTiempo * 1.5);
      // El espejo se comprime: asi la parte alta y brillante de la aurora cae dentro del poco suelo que se ve.
      vec2 espejo = vec2(openfl_TextureCoordv.x + onda * (0.002 + 0.02 * hondo), uPiso - hondo * 3.2);
      vec2 z2 = (espejo - 0.5) * vec2(1.6667, 1.0) * 2.8;
      float franja = 0.82 + 0.18 * sin(hondo * 520.0 - uTiempo * 3.5 + onda);
      luces += aurora(z2, uTiempo) * smoothstep(0.0, 0.07, uPiso - espejo.y) * 0.6 * exp(-hondo * 4.0) * franja;
    }
    return vec4(min(luces * uAurora, vec3(1.0)) * base.a, base.a);
  }
  if (uFuerza <= 0.0 || base.a <= 0.0)
  {
    return base;
  }
  float t = uTiempo;
  // Mantener el encuadre al cambiar la camara de un cantante al otro.
  vec2 f = (openfl_TextureCoordv - 0.5) * vec2(4000.0 / 1280.0, 2400.0 / 720.0) * uZoom + 0.5;
  float col = cielo(f, t);

  if (uSalto > 0.0) col = mix(col, 1.0, pow(uSalto, 5.0));
  return vec4(mix(base.rgb, vec3(min(col, 1.0)) * base.a, uFuerza), base.a);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
