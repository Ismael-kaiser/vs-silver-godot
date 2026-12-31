shader_type canvas_item;
render_mode blend_premul_alpha;
// Modo fijo: la ciudad del juego libre con su desenfoque ya calculado (libre_ciudad_horno.gdshader). Las luces de
// las ventanas y los neones siguen vivos. Se ve igual que libre_ciudad.gdshader con 2 lecturas por pixel en vez de 9.
uniform sampler2D bitmap : repeat_disable;
uniform sampler2D u_suave : repeat_disable, filter_linear;
uniform sampler2D u_halo : repeat_disable, filter_linear;
uniform float openfl_Alphav = 1.0;
uniform float uTiempo;

float encendido(float edificio, float piso)
{
  float fase = fract(edificio*.618033);
  float vuelta = fract(uTiempo*(.28+.29*fase) + fase - piso*.49);
  return smoothstep(.04,.29,vuelta) * (1.0-smoothstep(.53,.94,vuelta));
}

void fragment() {
  vec2 uv = UV;
  vec4 texel = texture(u_suave, uv);
  vec4 halo = texture(u_halo, uv);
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
  COLOR = vec4(min(color,vec3(1.0)) * alfa, alfa);
}

// Para Ale: menos cuentas, mas tiempo para ti. Isra.
