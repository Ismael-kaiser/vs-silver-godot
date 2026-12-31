shader_type canvas_item;
render_mode blend_add;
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

// Menu principal: el dibujo de Silver contra Boyfriend en lineas celestes.
// La hoja trae R = linea y G = resplandor. Las lineas suben y bajan de brillo, laten con la musica
// y al elegir (uPrisma) se abren en colores de prisma y brillan mas.
uniform float uTiempo;
uniform float uGolpe;
uniform float uPrisma;

vec3 arcoiris(float t) { return clamp(0.5 + 0.75 * cos(6.2832 * (t + vec3(0.0, 0.33, 0.67))), 0.0, 1.0); }

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec2 m = tex_pre(bitmap, uv).rg;
  // Un texel extra en las orillas, con el centro del trazo intacto.
  vec2 pixel = 1.25 / openfl_TextureSize;
  float bordeX = max(tex_pre(bitmap, uv - vec2(pixel.x, 0.0)).r,
                     tex_pre(bitmap, uv + vec2(pixel.x, 0.0)).r);
  float bordeY = max(tex_pre(bitmap, uv - vec2(0.0, pixel.y)).r,
                     tex_pre(bitmap, uv + vec2(0.0, pixel.y)).r);
  float linea = max(m.r, 0.72 * max(bordeX, bordeY));
  vec3 celeste = vec3(0.42, 0.88, 1.0);
  float pulso = 0.55 + 0.45 * (0.5 + 0.5 * sin(uTiempo * 2.4)) + 0.35 * uGolpe;
  // Una onda de luz recorre el dibujo de lado a lado.
  float distancia = fract(uv.x * 0.7 + uv.y * 0.3 - uTiempo * 0.18) * 8.0 - 4.0;
  float pasa = exp(-distancia * distancia);
  vec3 brillo = mix(celeste, vec3(0.8, 0.98, 1.0), 0.5 * pasa);
  vec3 col = (brillo * linea * (0.82 + 0.66 * pasa) + celeste * m.g) * pulso;
  if (uPrisma > 0.0)
  {
    // Cada color se corre hacia afuera desde el centro, y el trazo toma los tonos del arcoiris.
    vec2 d = (uv - 0.5) * 0.018 * uPrisma;
    float r = tex_pre(bitmap, uv + d).r + tex_pre(bitmap, uv + d).g * 0.8;
    float b = tex_pre(bitmap, uv - d).r + tex_pre(bitmap, uv - d).g * 0.8;
    vec3 iris = arcoiris(uv.x * 0.9 - uv.y * 0.5 - uTiempo * 0.6);
    vec3 prisma = vec3(r, m.r + m.g * 0.8, b) * mix(vec3(1.0), iris * 1.4, 0.6);
    col = mix(col, prisma * (1.0 + 1.3 * uPrisma), min(1.0, uPrisma * 1.5)) + celeste * m.g * uPrisma * 0.6;
  }
  col *= mix(.25, 1.0, smoothstep(.10,.38,uv.x));
  return vec4(min(col, 1.0), 0.0);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = vec4(r.rgb, 1.0);
}
