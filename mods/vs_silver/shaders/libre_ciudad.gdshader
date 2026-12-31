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

uniform float uTiempo;

float encendido(float edificio, float piso)
{
  float fase = fract(edificio*.618033);
  float vuelta = fract(uTiempo*(.28+.29*fase) + fase - piso*.49);
  return smoothstep(.04,.29,vuelta) * (1.0-smoothstep(.53,.94,vuelta));
}

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec2 d = vec2(12.0, 10.0) / openfl_TextureSize;
  vec4 texel = .24 * tex_pre(bitmap, uv)
             + .13 * tex_pre(bitmap, uv+vec2(d.x,0.0))
             + .13 * tex_pre(bitmap, uv-vec2(d.x,0.0))
             + .13 * tex_pre(bitmap, uv+vec2(0.0,d.y))
             + .13 * tex_pre(bitmap, uv-vec2(0.0,d.y));
  vec4 halo = .25 * (tex_pre(bitmap,uv+d) + tex_pre(bitmap,uv-d)
             + tex_pre(bitmap,uv+vec2(d.x,-d.y)) + tex_pre(bitmap,uv+vec2(-d.x,d.y)));
  texel += halo*.24;
  float borde = uv.x + .09 * uv.y;
  float alfa = texel.a * openfl_Alphav * (1.0-smoothstep(.68,.99,borde));
  float cielo = 1.0-smoothstep(.20,.45,uv.y);
  float torre = uv.x * 13.0;
  float edificio = floor(torre);
  float luz = mix(encendido(edificio,uv.y),encendido(edificio+1.0,uv.y),
                  smoothstep(.72,.99,fract(torre)));
  float letrero = smoothstep(.045,.35,max(texel.g,texel.b));
  float cian = .56 + .44 * sin(uTiempo*1.24);
  float magenta = .56 + .44 * sin(uTiempo*1.07+1.8);
  vec3 neones = vec3(.02,.38,.57)*cian*(1.0-uv.x) + vec3(.42,.025,.29)*magenta*uv.x;
  vec3 derrame = halo.rgb * (.28 + 1.45*luz) + letrero*neones*(.20+.95*luz);
  vec3 color = texel.rgb * mix(.48,.19,cielo) + derrame*(1.0-cielo);
  return vec4(min(color,vec3(1.0)) * alfa, alfa);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
