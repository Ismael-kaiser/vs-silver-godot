shader_type canvas_item;
render_mode blend_disabled;
// Modo fijo (telefono y efectos ligeros): calcula UNA vez, al abrir el juego libre, lo que el mural de Silver
// calculaba en cada cuadro leyendo su imagen 34 veces por pixel (libre_mural.gdshader; si cambia alla, cambiar aqui).
// u_que = 0: rojo y verde = cuanto amarillo y celeste vivo hay aqui; azul y alfa = su halo (guardado con raiz, para
// que no se le noten escalones). u_que = 1: la malla fina del dibujo.
uniform sampler2D bitmap : repeat_disable;
uniform float u_que = 0.0;

vec2 luces(vec3 c) {
  float amarillo = smoothstep(0.22, 0.48, min(c.r, c.g) - c.b) * smoothstep(0.55, 0.80, c.r);
  float celeste = smoothstep(0.22, 0.45, min(c.g, c.b) - c.r) * smoothstep(0.62, 0.90, c.b);
  return vec2(amarillo, celeste);
}

void fragment() {
  vec2 uv = UV;
  vec3 aqui_c = texture(bitmap, uv).rgb;
  vec2 paso = 1.0 / vec2(textureSize(bitmap, 0));
  vec2 halo = vec2(0.0);
  vec3 cerca = vec3(0.0);
  for (int i = 0; i < 8; i++) {
    float giro = float(i) * 0.7854;
    vec2 lado = vec2(cos(giro), sin(giro)) * paso;
    vec3 a = texture(bitmap, uv + lado * 3.0).rgb;
    cerca += a * 0.125;
    halo += luces(texture(bitmap, uv + lado * 7.0).rgb) * 0.060 + luces(texture(bitmap, uv + lado * 16.0).rgb) * 0.045
        + luces(texture(bitmap, uv + lado * 30.0).rgb) * 0.030;
  }
  if (u_que < 0.5) {
    COLOR = vec4(luces(aqui_c), sqrt(clamp(halo / 1.08, vec2(0.0), vec2(1.0))));
  } else {
    COLOR = vec4(max(aqui_c - cerca, vec3(0.0)), 1.0);
  }
}

// Para Ale: lo que brilla una vez contigo, brilla siempre. Isra.
