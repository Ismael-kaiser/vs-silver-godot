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


// Pedido del usuario: los ojos amarillos de Silver y sus partes azules brillan, con un halo que respira
// y late con la musica.
uniform float uTiempo = 0.0;
uniform float uPulso = 0.0;
// Cuanto se apaga el dibujo para que las letras se lean encima (los ojos y lo azul siguen brillando).
uniform float uOscuro = 1.0;

// Cuanto tiene un color de amarillo vivo (x) y de celeste vivo (y).
vec2 luces(vec3 c) {
  float amarillo = smoothstep(0.22, 0.48, min(c.r, c.g) - c.b) * smoothstep(0.55, 0.80, c.r);
  float celeste = smoothstep(0.22, 0.45, min(c.g, c.b) - c.r) * smoothstep(0.62, 0.90, c.b);
  return vec2(amarillo, celeste);
}

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 uv = openfl_TextureCoordv;
  vec4 mural = flixel_texture2D(bitmap, uv);
  vec3 aqui_c = texture(bitmap, uv).rgb;
  // Halo: lo encendido de alrededor, a tres distancias. De paso sale el color promedio de cerca.
  vec2 paso = 1.0 / openfl_TextureSize;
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
  vec2 aqui = luces(aqui_c);
  float respira = 0.70 + 0.30 * sin(uTiempo * 2.3);
  float onda = 0.70 + 0.30 * sin(uv.y * 14.0 - uTiempo * 2.6);
  // Un destello recorre el oro del brazalete y los ojos, como metal pulido.
  float destello = pow(max(0.0, sin((uv.x * 1.6 + uv.y) * 26.0 - uTiempo * 3.2)), 14.0);
  vec3 luz = vec3(1.0, 0.84, 0.22) * (aqui.x * (0.95 + 1.6 * destello) + halo.x * 4.2) * (respira + 0.9 * uPulso)
      + vec3(0.25, 0.92, 1.0) * (aqui.y * 0.40 + halo.y * 1.5) * (onda + 0.6 * uPulso);
  // La malla del dibujo (su trama fina) se queda encendida aunque el dibujo se apague.
  vec3 malla = max(aqui_c - cerca, vec3(0.0));
  mural.rgb = mural.rgb * uOscuro + (luz + malla * (1.9 + 0.8 * uPulso)) * mural.a;
  // La ilustracion se mezcla con la ciudad que queda por debajo.
  float orilla = uv.x - .035 * uv.y;
  float mezcla = smoothstep(.012, .20, orilla);
  return mural * mezcla;
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
