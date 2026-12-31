shader_type canvas_item;
// Acero pulido para la pausa: tonos de metal y un destello que lo recorre. Sirve para letras y para lineas.
// u_medio y u_alto: centro y media altura de las letras. Con u_alto = 0 los tonos van a lo largo de la linea.
uniform float u_medio = 27.0;
uniform float u_alto = 0.0;
// Direccion en que viaja el destello, cuanto recorre, su ancho y cada cuantos segundos pasa.
uniform vec2 u_rumbo = vec2(1.0, 0.0);
uniform float u_desde = 0.0;
uniform float u_hasta = 740.0;
uniform float u_ancho = 26.0;
uniform float u_paso = 2.6;
varying vec2 lugar;

void vertex() {
	lugar = VERTEX;
}

void fragment() {
	float tono;
	if (u_alto > 0.0) {
		// Letras: claro arriba, oscuro al centro y un corte de luz, como cromo.
		float t = clamp((lugar.y - u_medio) / u_alto, -1.0, 1.0);
		tono = t < 0.0 ? mix(1.0, 0.60, t + 1.0) : mix(0.84, 1.0, t);
	} else {
		tono = 0.80 + 0.14 * sin(lugar.y * 0.021) + 0.06 * sin(lugar.y * 0.057 + 1.3);
	}
	float frente = mix(u_desde - u_ancho * 3.0, u_hasta + u_ancho * 3.0, min(1.0, fract(TIME / u_paso) / 0.55));
	float d = (dot(lugar, u_rumbo) - frente) / u_ancho;
	tono += exp(-d * d) * 0.55;
	COLOR.rgb = min(vec3(0.95, 0.975, 1.0) * tono, vec3(1.0));
}
