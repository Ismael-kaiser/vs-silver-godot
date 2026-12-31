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

// Hechizo de gravedad del segundo Let's go, al estilo de Lucifero: la escena se tine de rojo y se oscurece desde arriba.
// La imagen no se deforma. Las rayas que caen van en caida.frag y las grietas en piso.frag, pegadas al escenario.
uniform float uGravedad;
uniform float uTiempo;
uniform float uBarras;
// Donde esta parado Silver, en partes de la pantalla.
uniform vec2 uPies;
// Segundos desde el ultimo golpe.
uniform float uGolpe;

vec2 azar2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 4375.85); }
float ruido(vec2 p)
{
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(azar2(i).x, azar2(i + vec2(1.0, 0.0)).x, f.x), mix(azar2(i + vec2(0.0, 1.0)).x, azar2(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

vec4 principal(vec2 openfl_TextureCoordv)
{
  vec2 p = openfl_TextureCoordv;
  float dentro = step(uBarras, p.y) * step(p.y, 1.0 - uBarras);
  float g = uGravedad;
  vec3 col = tex_pre(bitmap, p).rgb;

  // Color de la escena: rojo magenta arriba, azul noche en el piso.
  float gris = dot(col, vec3(0.3, 0.59, 0.11));
  vec3 rojo = gris * vec3(1.45, 0.50, 0.66);
  vec3 noche = gris * vec3(0.62, 0.52, 1.25);
  float abajo = smoothstep(uPies.y - 0.22, uPies.y + 0.10, p.y);
  col = mix(col, mix(rojo, noche, abajo), 0.62 * g * (1.0 - 0.92 * smoothstep(0.50, 0.86, gris)));   // lo que brilla se queda blanco

  // Humo oscuro que baja desde el techo y cierra los lados.
  float humo = ruido(vec2(p.x * 3.2 + uTiempo * 0.10, p.y * 2.4 - uTiempo * 0.35)) * 0.6 + ruido(vec2(p.x * 7.0 - uTiempo * 0.15, p.y * 5.0 - uTiempo * 0.6)) * 0.4;
  float techo = 1.0 - smoothstep(0.02, 0.50, p.y + (humo - 0.5) * 0.30);
  float lados = smoothstep(0.30, 0.58, abs(p.x - 0.5) + (humo - 0.5) * 0.12);
  col = mix(col, vec3(0.035, 0.0, 0.015), clamp(techo * 0.86 + lados * 0.42, 0.0, 0.92) * g);

  // El golpe conserva detalle en las siluetas aun durante el destello rojo.
  float impacto = (1.0 - smoothstep(0.0, 0.115, max(0.0, uGolpe))) * g * 0.52;
  float corte = smoothstep(0.20, 0.34, gris);
  col = mix(col, mix(vec3(0.0), vec3(1.0, 0.16, 0.24), corte), impacto);
  return vec4(min(col, 1.0) * dentro, 1.0);
}

void fragment() {
	vec4 r = principal(SCREEN_UV);
	COLOR = vec4(r.rgb, 1.0);
}
