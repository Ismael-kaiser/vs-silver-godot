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

// Atlas de Damon: cada celda guarda tres cuadros monocromos, uno por canal.
uniform float uCanal;
uniform float uTiempo;
uniform float uZoom;
uniform float uDistorsion;

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 tabla = vec2(10.0, 8.0);
  vec2 celda = openfl_TextureCoordv * tabla;
  vec2 pantalla = (fract(celda) * 1.625 - 1.25) * uZoom + 0.5;
  vec2 uv = pantalla / 0.64;
  float mascara = (1.0 - smoothstep(0.73, 1.0, uv.x)) * (1.0 - smoothstep(0.82, 1.0, uv.y));
  if (mascara <= 0.0)
  {
    return vec4(0.0);
  }

  // Ondas radiales sobre el aro y corrientes paralelas al plano del disco.
  vec2 centro = (uv - vec2(0.04, 0.30)) * vec2(1.77778, 1.0);
  float radio = length(centro);
  float aro = smoothstep(0.32, 0.46, radio) * (1.0 - smoothstep(0.58, 0.91, radio));
  float eje = uv.y - 0.37 - 0.43 * uv.x;
  float disco = (1.0 - smoothstep(0.025, 0.15, abs(eje))) * (1.0 - smoothstep(0.68, 0.95, uv.x));
  float onda = sin(radio * 34.0 - uTiempo * 4.8 + centro.y * 3.0);
  vec2 flujo = vec2(centro.x * 0.5625, centro.y) * onda * aro * 0.024;
  flujo += vec2(0.009, 0.006) * sin(uv.x * 22.0 + eje * 35.0 + uTiempo * 5.0) * disco;
  vec2 muestra = clamp(uv + flujo * uDistorsion, vec2(0.001, 0.0015), vec2(0.999, 0.9985));
  vec3 cuadros = tex_pre(bitmap, (floor(celda) + muestra) / tabla).rgb;
  float gris = uCanal < 0.5 ? cuadros.r : (uCanal < 1.5 ? cuadros.g : cuadros.b);
  float halo = aro * (0.042 + 0.016 * onda) * uDistorsion;
  float alfa = mascara * openfl_Alphav;
  return vec4(vec3(min(1.0, gris + halo)) * alfa, alfa);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
