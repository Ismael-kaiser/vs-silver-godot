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

// Proyeccion del carril de BF sobre un plano que se aleja. El receptor queda en primer plano.
uniform float uProfundidad;
uniform float uDireccion;
uniform float uPulso;
uniform float uCerca;
uniform float uDesvio;
uniform vec2 uReceptor;
uniform vec4 uTransforma;

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec2 medida = openfl_TextureSize;
  vec2 px = uv * medida;
  if (uTransforma.x != 1.0 || uTransforma.y != 0.0)
  {
    vec2 centro = medida * 0.5;
    vec2 local = px - centro;
    mat2 giro = mat2(vec2(uTransforma.x, -uTransforma.y), vec2(uTransforma.y, uTransforma.x));
    px = centro + giro * local + uTransforma.zw;
  }
  float d = (px.y - uReceptor.y) * uDireccion;
  float cerca = uCerca;
  float aparece = 1.0;
  if (uProfundidad > 0.0 && d > cerca)
  {
    float recorrido = d - cerca;
    float divisor = 1.0 - recorrido * (0.86 * uProfundidad) / 530.0;
    if (divisor < 0.20)
    {
      return vec4(0.0);
    }
    // A lo lejos las notas nacen poco a poco, no de golpe.
    aparece = smoothstep(0.20, 0.34, divisor);
    float profundidad = recorrido / divisor;
    // La curva cambia con la figura musical, pero se aplana al llegar al receptor.
    float lejos = smoothstep(0.0, 435.0, profundidad);
    float desvio = sin(uPulso - profundidad * 0.0069) * lejos * uDesvio;
    px.x = uReceptor.x + (px.x - uReceptor.x - desvio) / divisor;
    px.y = uReceptor.y + uDireccion * (cerca + profundidad);
  }
  uv = px / medida;
  if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0)
  {
    return vec4(0.0);
  }
  return tex_pre(bitmap, uv) * aparece;
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
