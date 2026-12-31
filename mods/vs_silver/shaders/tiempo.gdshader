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

// Piso del viaje en el tiempo: blanco, con lineas en perspectiva que corren hacia la camara.
// La pieza es el piso visto de frente: arriba esta el horizonte, abajo los pies.
uniform float uTiempo;

vec4 principal(vec2 openfl_TextureCoordv)
{
  float a = flixel_texture2D(bitmap, openfl_TextureCoordv).a;
  // Doble superficie, misma escala y mismo horizonte que el piso de 3600 x 520.
  vec2 uv = openfl_TextureCoordv * 2.0 - vec2(0.5, 0.0);
  float hondo = uv.y + 0.06;
  // Lineas que van al punto de fuga en el centro del horizonte.
  float x = (uv.x - 0.5) / hondo;
  float rieles = 1.0 - smoothstep(0.0, 0.06, abs(fract(x * 3.0) - 0.5) * hondo * 6.0);
  // Franjas que cruzan y vienen hacia ti, cada vez mas rapido.
  float z = 1.0 / hondo;
  float franja = smoothstep(0.82, 1.0, fract(z * 0.9 - uTiempo * 2.4));
  float tinta = max(rieles * 0.55, franja * 0.45) * smoothstep(0.0, 0.25, uv.y);
  // Una sombra suave bajo los personajes, en el centro.
  float distancia = (uv.x - 0.5) * 2.2;
  float sombra = exp(-distancia * distancia) * smoothstep(0.2, 0.7, uv.y) * 0.18;
  vec3 col = vec3(0.94 - 0.78 * min(tinta + sombra, 0.9));
  float alfa = a * smoothstep(0.0, 0.18, uv.y);
  return vec4(col * alfa, alfa);
}

void fragment() {
	vec4 r = principal(UV);
	COLOR = r;
}
