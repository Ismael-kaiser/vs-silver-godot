shader_type canvas_item;
render_mode blend_disabled;
// Modo fijo: calcula UNA vez el desenfoque de la ciudad del juego libre (libre_ciudad.gdshader lo hacia en cada
// cuadro con 9 lecturas por pixel; si cambia alla, cambiar aqui). u_que = 0: la ciudad suavizada; u_que = 1: su halo.
uniform sampler2D bitmap : repeat_disable;
uniform float u_que = 0.0;

vec4 tex_pre(sampler2D t, vec2 p) {
	vec4 k = texture(t, p);
	return vec4(k.rgb * k.a, k.a);
}

void fragment() {
  vec2 uv = UV;
  vec2 d = vec2(12.0, 10.0) / vec2(textureSize(bitmap, 0));
  if (u_que < 0.5) {
    COLOR = .24 * tex_pre(bitmap, uv)
        + .13 * tex_pre(bitmap, uv+vec2(d.x,0.0))
        + .13 * tex_pre(bitmap, uv-vec2(d.x,0.0))
        + .13 * tex_pre(bitmap, uv+vec2(0.0,d.y))
        + .13 * tex_pre(bitmap, uv-vec2(0.0,d.y));
  } else {
    COLOR = .25 * (tex_pre(bitmap,uv+d) + tex_pre(bitmap,uv-d)
        + tex_pre(bitmap,uv+vec2(d.x,-d.y)) + tex_pre(bitmap,uv+vec2(-d.x,d.y)));
  }
}

// Para Ale: la ciudad se apaga; tu no. Isra.
