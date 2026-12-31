shader_type canvas_item;
// Audifonos del aviso de inicio: silueta blanca plana (pedido del usuario: sin metal, brillos ni detalles).

float caja(vec2 p, vec2 c, vec2 m, float r) {
	vec2 d = abs(p - c) - m + r;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y += 0.10;
	vec2 q = vec2(abs(p.x), p.y);
	float f = fwidth(p.x);
	// Diadema: medio aro que baja recto hasta las copas.
	float aro = q.y < 0.0 ? abs(length(q) - 0.56) : length(vec2(q.x - 0.56, max(q.y - 0.30, 0.0)));
	float copa = caja(q, vec2(0.500, 0.36), vec2(0.130, 0.240), 0.100);
	float d = min(aro - 0.060, copa);
	COLOR = vec4(vec3(1.0), (1.0 - smoothstep(-f, f, d)) * COLOR.a);
}
