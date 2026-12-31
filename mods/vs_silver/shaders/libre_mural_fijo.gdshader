shader_type canvas_item;
render_mode blend_premul_alpha;
// Modo fijo (telefono y efectos ligeros): el mural del juego libre con el brillo de ojos y brazaletes, su halo y su
// malla ya calculados en dos imagenes (libre_mural_horno.gdshader). Se ve igual que libre_mural.gdshader, leyendo la
// imagen 3 veces por pixel en vez de 34.
uniform sampler2D bitmap : repeat_disable;
uniform sampler2D u_luces : repeat_disable, filter_linear;
uniform sampler2D u_malla : repeat_disable, filter_linear;
uniform float uTiempo = 0.0;
uniform float uPulso = 0.0;
uniform float uOscuro = 1.0;

void fragment() {
  vec2 uv = UV;
  vec4 k = texture(bitmap, uv);
  vec4 mural = vec4(k.rgb * k.a, k.a);
  vec4 l = texture(u_luces, uv);
  vec2 aqui = l.rg;
  vec2 halo = l.ba * l.ba * 1.08;
  vec3 malla = texture(u_malla, uv).rgb;
  float respira = 0.70 + 0.30 * sin(uTiempo * 2.3);
  float onda = 0.70 + 0.30 * sin(uv.y * 14.0 - uTiempo * 2.6);
  float destello = pow(max(0.0, sin((uv.x * 1.6 + uv.y) * 26.0 - uTiempo * 3.2)), 14.0);
  vec3 luz = vec3(1.0, 0.84, 0.22) * (aqui.x * (0.95 + 1.6 * destello) + halo.x * 4.2) * (respira + 0.9 * uPulso)
      + vec3(0.25, 0.92, 1.0) * (aqui.y * 0.40 + halo.y * 1.5) * (onda + 0.6 * uPulso);
  mural.rgb = mural.rgb * uOscuro + (luz + malla * (1.9 + 0.8 * uPulso)) * mural.a;
  float orilla = uv.x - .035 * uv.y;
  float mezcla = smoothstep(.012, .20, orilla);
  COLOR = mural * mezcla;
}

// Para Ale: mismo brillo, menos esfuerzo; asi me pasa contigo. Isra.
