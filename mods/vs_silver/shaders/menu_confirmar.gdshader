shader_type canvas_item;

// Generado por herramientas/frag2godot.py a partir del sombreador original del mod.
uniform sampler2D bitmap : hint_screen_texture, repeat_disable, filter_linear;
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

uniform vec2 uCentro;
uniform float uZoom;
uniform float uFlash;
uniform float uNegativo;
uniform float uNegro;

vec4 imagen(vec2 p)
{
  return tex_pre(bitmap, clamp(p, vec2(.001), vec2(.999)));
}

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 radial = openfl_TextureCoordv - uCentro;
  vec2 cerca = uCentro + radial * (1.0 - .46*uZoom);
  vec2 aberracion = radial * (.022*uFlash + .105*uZoom);
  vec4 fuente = imagen(cerca);
  vec3 separada = vec3(imagen(cerca+aberracion).r, fuente.g, imagen(cerca-aberracion).b);
  vec3 barrido = .34*separada + .19*imagen(cerca-radial*.09*uZoom).rgb
               + .19*imagen(cerca-radial*.17*uZoom).rgb
               + .16*imagen(cerca+radial*.14*uZoom).rgb
               + .12*imagen(cerca+radial*.26*uZoom).rgb;
  vec3 color = mix(fuente.rgb, barrido, max(uZoom, .65*uFlash));
  float luz = max(color.r,max(color.g,color.b));
  vec3 resplandor = vec3(.79,.89,1.0) * luz * (1.5 + 2.0*luz);
  color = min(vec3(1.0), color + resplandor*uFlash);
  vec3 negativo = 1.0 - clamp(color*.91,0.0,1.0);
  color = mix(color, negativo, uNegativo);
  return vec4(color * (1.0-uNegro),max(fuente.a,max(uNegro,uNegativo)));
}

void fragment() {
	vec4 r = principal(SCREEN_UV);
	COLOR = vec4(r.rgb, 1.0);
}
