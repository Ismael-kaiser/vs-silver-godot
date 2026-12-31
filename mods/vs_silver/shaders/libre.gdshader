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

uniform float uModo;
uniform float uReflejo;
uniform float uTiempo;
vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec4 texel = tex_pre(bitmap, uv);
  float a = texel.a * openfl_Alphav;
  vec3 col;
  if (uModo < 0.5)
  {
    vec2 p = uv * openfl_TextureSize;
    // Trama de imprenta con trazos de velocidad y un pulso de luz.
    float v = p.x + p.y * 0.46;
    float luz = exp(-abs(uv.y - 0.55)*3.0);
    col = mix(vec3(0.014,0.053,0.103),vec3(0.025,0.34,0.41),luz);
    vec2 punto = fract(p / 7.0) - 0.5;
    col *= 1.0 - (1.0 - smoothstep(0.16,0.31,length(punto))) * 0.29;
    float banda = fract(v/140.0 - 0.12*uTiempo);
    col += vec3(0.03,0.26,0.34)*(1.0-smoothstep(0.0,0.08,banda))*0.46;
    col += vec3(0.013,0.086,0.105)*step(0.80,banda);
    col += vec3(0.10,0.68,0.81)*smoothstep(0.72,1.0,uv.x)*0.4;
  }
  else if (uModo < 1.5)
  {
    col = texel.rgb / max(texel.a, 0.001);
    float frente = -0.40 + 1.88 * uReflejo;
    float dx = (uv.x + (uv.y - 0.5) * 0.24 - frente) * 16.0;
    col = mix(col,vec3(0.89,1.0,1.0),0.67*exp(-dx*dx));
  }
  else if (uModo < 2.5)
  {
    col = vec3(0.79,0.96,1.0);
  }
  else if (uModo < 3.5)
  {
    // Banda luminosa detras de la mesa del DJ.
    float borde = abs(uv.y - 0.5);
    col = mix(vec3(0.03,0.39,0.52),vec3(0.34,0.96,0.97),smoothstep(0.42,0.49,borde));
    col += 0.11 * step(0.7,fract(uv.x*19.0+uv.y*1.5-uTiempo*0.7));
    a *= .26;
  }
  else if (uModo < 4.5)
  {
    float borde = uv.x + .09 * uv.y;
    a *= 1.0-smoothstep(.59,.99,borde);
    float rayo = fract(uv.x*.65+uv.y*.45-uTiempo*.09)-.5;
    float luz = .6+.3*sin(2.*uTiempo) + .65*exp(-rayo*rayo*390.);
    vec3 luces = texel.rgb * smoothstep(.50,.87,max(texel.g,texel.b));
    float cielo = 1.0-smoothstep(.26,.51,uv.y);
    col = texel.rgb * (.57-.24*cielo) + luces * ((.34 + .16*luz)*(1.-.56*cielo));
    float arco = uv.y - (.17 + .085*sin(uv.x*4.0 + uTiempo*.25));
    col += vec3(.12,.27,.35)*exp(-arco*arco*2700.)*(.35+.20*sin(uv.x*28.+uTiempo));
  }
  else if (uModo < 5.5)
  {
    vec3 original = texel.rgb / max(texel.a,.001);
    float cian = smoothstep(.08,.52,min(original.b,original.g)-original.r);
    float barrido = .08*sin(uTiempo*.85 + uv.x*9. + uv.y*5.);
    col = original * (1.0 - cian*(.48+barrido));
  }
  else
  {
    vec3 original = texel.rgb / max(texel.a,.001);
    float valor = max(original.r,max(original.g,original.b));
    float pulso = .5+.5*sin(uTiempo*1.6+uv.y*7.);
    vec3 reflejo = mix(vec3(.16,.21,.54),vec3(.13,.48,.56),pulso);
    col = original * .85 + reflejo * (.17 + .16 * pulso) * valor;
  }
  return vec4(col * a, a);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
