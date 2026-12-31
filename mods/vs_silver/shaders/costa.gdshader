shader_type canvas_item;
render_mode blend_premul_alpha;
// Port de costa.frag: olas, espuma y reflejo del cielo en el mar; ventanas encendidas en los edificios.
uniform float uTiempo = 0.0;
uniform float uNoche = 0.0;
uniform float uCiudad = 0.0;
uniform float uFuerza = 0.0;
// Cielo que se refleja en el mar (lo pone mar-silver.hxc). Sin el, se usa un degradado de atardecer.
uniform sampler2D uCielo : hint_default_black, repeat_disable;
uniform float uConCielo = 0.0;
// x, y: u del cielo = x + u * y. z, w: v del cielo = z + (2 * horizonte - v) * w.
uniform vec4 uMapaCielo = vec4(0.0, 1.0, 0.0, 1.0);

// La hoja se lee con el color ya multiplicado por su alfa, como en el original.
vec4 pre(sampler2D t, vec2 p)
{
  vec4 k = texture(t, p);
  return vec4(k.rgb * k.a, k.a);
}

// Olas en el plano del agua: altura y su pendiente. Cuatro trenes de olas que cruzan en distintas direcciones.
vec3 olas(vec2 w, float t)
{
  vec3 r = vec3(0.);
  vec4 d1 = vec4(.96, .28, 1.0, 1.3);
  vec4 d2 = vec4(-.70, .71, 1.7, 1.7);
  vec4 d3 = vec4(.34, .94, 2.9, 2.3);
  vec4 d4 = vec4(-.94, .34, 4.6, 3.1);
  float f;
  f = dot(d1.xy, w) * d1.z + t * d1.w; r += vec3(sin(f), cos(f) * d1.z * d1.xy) * .50;
  f = dot(d2.xy, w) * d2.z + t * d2.w; r += vec3(sin(f), cos(f) * d2.z * d2.xy) * .30;
  f = dot(d3.xy, w) * d3.z + t * d3.w; r += vec3(sin(f), cos(f) * d3.z * d3.xy) * .14;
  f = dot(d4.xy, w) * d4.z + t * d4.w; r += vec3(sin(f), cos(f) * d4.z * d4.xy) * .07;
  return r;
}

vec3 cieloEn(vec2 q, float alto)
{
  if (uConCielo > .5)
    return texture(uCielo, clamp(q, vec2(.002), vec2(.998))).rgb;
  vec3 bajo = mix(vec3(1., .58, .34), vec3(.55, .34, .62), uNoche);
  vec3 alto3 = mix(vec3(.98, .80, .52), vec3(.18, .22, .45), uNoche);
  return mix(bajo, alto3, clamp(alto * 4., 0., 1.));
}

float luzVentana(vec4 t)
{
  float brillo = max(t.r, max(t.g, t.b));
  // Las ventanas son color durazno (verde alto); las montanas, vino (casi sin verde): sin esto de noche
  // las montanas se prendian a cuadros como si fueran ventanas.
  float verde = smoothstep(.26, .40, t.g / max(t.a, .001));
  return smoothstep(.29,.73,brillo) * clamp(t.a*1.4,0.,1.) * verde;
}

vec4 costa(sampler2D hoja, vec2 uv, vec2 medida)
{
  
  if (uCiudad > .5)
  {
    vec4 t = pre(hoja, uv);
    // Rendimiento: con la luz apagada (fondos lisos, eclipse) la pintura sale tal cual.
    if (uFuerza <= 0.001) return t;
    // Donde el dibujo es transparente y no cae reflejo, el resultado es cero: se ahorra todo el calculo.
    if (t.a < 0.004 && uv.y <= .508) return vec4(0.0);
    vec2 paso = mix(4.0, 2.7, uNoche) / medida;
    // El dibujo del atardecer trae las ventanas doradas y las fachadas violetas.
    float ventanas = mix(smoothstep(.08,.30,t.r-t.b)*luzVentana(t), luzVentana(t), uNoche);
    if (uv.y > .508)
    {
      // La franja violeta bajo el muelle es la silueta reflejada del propio atlas.
      float profundidad = uv.y-.508;
      float ola = sin(uv.y*185.+uTiempo*.82+uv.x*4.)+.24*sin(uv.y*310.-uTiempo*1.13+uv.x*10.);
      vec2 espejo = vec2(uv.x+ola*(.0007+.0082*profundidad),
                         .508-profundidad*1.82+.00085*ola);
      vec4 edificio = pre(hoja,clamp(espejo,vec2(.001),vec2(.999)));
      float ventana = smoothstep(.08,.36,edificio.r-edificio.b*mix(1.,.65,uNoche))*edificio.a
                    * smoothstep(.26, .40, edificio.g / max(edificio.a, .001));
      float reflejada = .88*ventana*smoothstep(.0,.003,profundidad)*exp(-profundidad*6.)
                      *(.78+.22*smoothstep(-.85,.9,ola))*uFuerza*clamp(t.a*4.,0.,1.);
      vec3 reflejo = mix(vec3(1.,.78,.44),vec3(1.,.65,.77),uNoche)*reflejada;
      return vec4(t.rgb*(1.-reflejada)+reflejo, t.a+(1.-t.a)*reflejada);
    }
    // Rendimiento: el halo de las ventanas sale de dos muestras en diagonal (antes cuatro); el filtro lineal
    // de la textura ya promedia a los lados.
    float alrededor = .5 * (luzVentana(pre(hoja,uv+paso*.75)) + luzVentana(pre(hoja,uv-paso*.75)));
    float arriba = 1.0-smoothstep(.49,.57,uv.y);
    float sector = floor(uv.x*72.)+13.0*floor(uv.y*19.);
    float pulso = .79+.21*sin(uTiempo*1.4+sector*2.63);
    vec3 oro = vec3(1.,.78,.39);
    vec3 tono = mix(oro,vec3(.72,.86,1.),uNoche * fract(sector*.618));
    vec3 col = mix(t.rgb, tono * t.a, ventanas*.64*arriba*pulso*uFuerza);
    float nucleo = ventanas * ventanas;
    float emision = mix(.29*alrededor + .31*ventanas + .28*nucleo, .12*alrededor + .26*ventanas, uNoche);
    col += tono * emision * arriba*t.a*pulso*uFuerza;
    return vec4(min(col,vec3(t.a)),t.a);
  }
  float horizonte = mix(.235,.26,uNoche);
  float agua = smoothstep(horizonte,horizonte+.028,uv.y);
  // Arriba del horizonte no hay agua: la pintura sale tal cual.
  if (agua <= 0.0) return pre(hoja, uv);
  float prof = max(0.,uv.y-horizonte);
  // Perspectiva: cerca del horizonte las olas se juntan; abajo se ven grandes.
  // Lo que se ve del mar (sobre la arena y el muelle) es la parte cercana al horizonte: la perspectiva va suave.
  float lejos = 1.0/(prof*3.0+.12);
  vec2 plano = vec2((uv.x-.5)*lejos*1.6, lejos*1.5);
  vec3 o = olas(plano, uTiempo);
  float cerca = smoothstep(.0,.12,prof);
  // Pendiente en pantalla: se apaga al fondo para que no tiemble en el horizonte.
  vec2 pend = o.yz*(.15+.85*cerca)*agua*uFuerza;
  // La pintura del mar se mece con las olas.
  vec2 q = uv + vec2(pend.x*.0045, pend.y*.0024);
  vec4 t = pre(hoja,q);
  // Reflejo del cielo: el punto del cielo que queda en espejo sobre el horizonte, movido por las olas.
  float espejoV = 2.*horizonte - uv.y;
  vec2 c = vec2(uMapaCielo.x + (uv.x + pend.x*.010)*uMapaCielo.y,
                uMapaCielo.z + (espejoV - abs(pend.y)*.010)*uMapaCielo.w);
  vec3 cielo = cieloEn(c, prof);
  // Fresnel: al fondo el agua es casi espejo; cerca se ve mas el agua honda.
  float fres = mix(.40, .18, smoothstep(.0,.30,prof));
  fres *= .80 + .20*clamp(o.x*.5+.5, 0., 1.);
  vec3 col = mix(t.rgb, cielo*t.a, fres*agua*uFuerza);
  // Crestas con brillo del cielo y valles mas oscuros: asi se ven las olas.
  float altura = o.x/1.01;
  float cresta = smoothstep(.40,.95,altura)*(.65+.35*cerca);
  float valle = smoothstep(.0,-.9,altura)*(.60+.40*cerca);
  col += mix(cielo, vec3(1.), .35)*cresta*.36*agua*uFuerza*t.a;
  col *= 1. - valle*.32*agua*uFuerza;
  // Lineas de ola dibujadas: filas en perspectiva que se menean y avanzan, con su sombra abajo.
  float filas = lejos*1.6;
  float fila = floor(filas);
  float fr = fract(filas);
  float azar = fract(sin(fila*12.9898)*43758.5453);
  float meneo = .22*sin(uv.x*(9.+azar*7.)*lejos*1.1 + uTiempo*(1.1+azar) + azar*6.28);
  float linea = 1. - smoothstep(.0,.16, abs(fr - .5 - meneo*.5));
  float tramo = smoothstep(.30,.70, .5+.5*sin(uv.x*lejos*2.6 + azar*9. - uTiempo*(.5+azar*.4)));
  float espuma = linea*tramo*agua*uFuerza*(.70+.30*cerca);
  col = mix(col, mix(cielo, vec3(1.), .70)*t.a, espuma*.75);
  float bajo = 1. - smoothstep(.0,.22, abs(fr - .68 - meneo*.5));
  col = mix(col, col*vec3(.55,.68,.85), bajo*tramo*.55*agua*uFuerza);
  // Destellos del sol sobre las olas (como antes, ahora siguen la forma de las olas).
  float fase = uv.y*96.+uv.x*7.+uTiempo*1.18;
  float onda = sin(fase)+.32*sin(uv.y*152.-uv.x*11.-uTiempo*.92);
  float brillo = smoothstep(.15,1.19,max(onda, altura*1.3));
  float franjas = .54+.46*sin(uv.x*74.+sin(fase*.14)*2.+uTiempo);
  float ondas = brillo*franjas*agua*exp(-prof*5.3);
  float dx = (uv.x-.5+pend.x*.010)/(0.108+.44*prof);
  float reflejo = exp(-dx*dx*2.6)*ondas;
  float lados = smoothstep(.17,.37,abs(uv.x-.5));
  float destellos = smoothstep(.40,.78,sin(uv.x*129.+sin(fase)*.9+uTiempo*.65));
  vec3 sol = mix(vec3(1.,.72,.46),vec3(.81,.42,.67),uNoche);
  vec3 ciudad = mix(vec3(.97,.64,.30),vec3(.80,.48,.65),uNoche);
  vec3 luz = sol*reflejo*.87 + ciudad*ondas*lados*destellos*.13 + vec3(.50,.71,.79)*ondas*.12;
  return vec4(min(col+luz*t.a*uFuerza,vec3(t.a)),t.a);
}

#include "res://mods/vs_silver/shaders/retoque.gdshaderinc"

void fragment()
{
  vec4 r = costa(TEXTURE, UV, 1.0 / TEXTURE_PIXEL_SIZE);
  // El color viene multiplicado por su alfa: se retoca el color verdadero.
  if (u_retoque > 0.0 && r.a > 0.004) {
    r.rgb = retoque(r.rgb / r.a) * r.a;
  }
  COLOR = r;
}
