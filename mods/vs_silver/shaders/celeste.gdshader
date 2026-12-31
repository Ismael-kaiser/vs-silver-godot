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

// Extraer el trazo de la tiza sin conservar el relleno del dibujo.
uniform float uTiempo;
uniform float uGolpe;
uniform float uPrisma;
uniform float uFirma;
float valor(vec2 uv)
{
  vec4 m = tex_pre(bitmap,uv);
  return dot(m.rgb,vec3(0.31,0.51,0.18)) + m.a * 0.12;
}
float trazo(vec2 uv, vec2 d)
{
  vec2 e = vec2(d.x,-d.y);
  return length(vec2(valor(uv+d)-valor(uv-d),valor(uv+e)-valor(uv-e)));
}
vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec2 px = (1.0 + 0.75*uFirma)/openfl_TextureSize;
  float polvo = fract(52.982 * fract(dot(floor(uv*openfl_TextureSize),vec2(.06711,.00584))));
  float filo = trazo(uv,px*1.18);
  float linea = smoothstep(.18,.81,filo)*(.73+.27*polvo);
  float halo = trazo(uv,px*3.8);
  float haz = fract(uv.x*.63 + uv.y*.24 - uTiempo*.155)*10.0-5.0;
  float pulso = exp(-haz*haz) + .38*uGolpe + .8*uPrisma;
  vec3 tiza = mix(vec3(.94,.98,1.),vec3(.39,.94,1.),min(pulso,.9));
  vec3 color = linea*tiza + vec3(.05,.74,1.)*(.10+pulso*.43)*(halo+.36*filo);
  color += color.b * vec3(.06,.21,.25) * uFirma;
  float a = mix(1.,clamp(color.b+tex_pre(bitmap,uv).a*.77,0.,1.),uFirma);
  return vec4(min(color,vec3(a)),a)*openfl_Alphav;
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
