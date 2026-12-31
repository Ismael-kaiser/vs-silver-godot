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

vec3 colorEn(vec2 uv)
{
  vec4 m = tex_pre(bitmap,uv);
  return m.rgb / max(m.a,0.001);
}

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec4 texel = tex_pre(bitmap, uv);
  float alfa = texel.a * openfl_Alphav;
  vec3 original = texel.rgb / max(texel.a,0.001);
  float valor = dot(original,vec3(.29,.59,.12));
  float cian = .56 + .44 * sin(uTiempo*1.24);
  float magenta = .56 + .44 * sin(uTiempo*1.07+1.8);
  vec2 paso = vec2(5.0,2.0) / openfl_TextureSize;
  float bordeIzq = 1.0-tex_pre(bitmap,uv-paso).a;
  float bordeDer = 1.0-tex_pre(bitmap,uv+paso).a;
  float lado = smoothstep(.08,.86,uv.x);
  float forma = dot(colorEn(uv+paso)-colorEn(uv-paso),vec3(.29,.59,.12));
  float lustre = smoothstep(.10,.48,abs(forma));
  float trazoCian = uv.x + uv.y*.43 - (.35 + .16*sin(uTiempo*.92));
  float trazoRosa = uv.x - uv.y*.31 - (.50 + .14*sin(uTiempo*.83+1.8));
  float filoCian = exp(-trazoCian*trazoCian*45.0) * (.22+.78*lustre);
  float filoRosa = exp(-trazoRosa*trazoRosa*55.0) * (.20+.80*lustre);
  // El reflejo estrecho conserva el color del dibujo y se concentra en sus cambios de relieve.
  float luzIzq = (.20+.68*cian)*(.52*bordeIzq+.46*filoCian+.24*(1.0-lado));
  float luzDer = (.20+.68*magenta)*(.52*bordeDer+.46*filoRosa+.24*lado);
  vec3 luz = vec3(.06,.82,1.0)*luzIzq + vec3(1.0,.12,.66)*luzDer;
  vec3 color = original*(.83+.16*(1.0-lado)) + luz*(.38+.62*valor);
  return vec4(min(color,vec3(1.0))*alfa,alfa);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
