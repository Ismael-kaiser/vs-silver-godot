shader_type canvas_item;
// Filtro de pantalla de las canciones ocultas (Vs Var Overhaul): color, vineta, separacion de colores,
// grano, destello, barras de cine, resplandor, pelicula vieja y fundido a negro, todo en una sola pasada.
// Para Ale: tu eres mi filtro favorito, todo se ve mejor contigo. Isra.
uniform sampler2D pantalla : hint_screen_texture, filter_linear, repeat_disable;
uniform float u_saturacion = 1.0;
uniform float u_contraste = 1.0;
uniform vec3 u_tinte = vec3(1.0);
uniform float u_vineta = 0.0;
uniform vec3 u_color_vineta = vec3(0.0);
uniform float u_aberracion = 0.0;
uniform float u_barras = 0.0;
uniform float u_destello = 0.0;
uniform vec3 u_color_destello = vec3(1.0);
uniform float u_grano = 0.0;
// Onda de choque: un anillo que se abre desde un punto y dobla la imagen a su paso (0 a 1; menos de 0, apagada).
uniform float u_anillo = -1.0;
uniform vec2 u_centro_anillo = vec2(0.5, 0.5);
uniform float u_negro = 0.0;
// Resplandor de cine: lo muy claro se desborda un poco a su alrededor.
uniform float u_halo = 0.0;
// Golpes epicos: desenfoque hacia el centro (como un empujon de camara), cuadro de impacto (un instante en
// blanco y negro duro, invertido) y tajo (una franja negra en diagonal que cruza la pantalla; menos de 0, apagado).
uniform float u_radial = 0.0;
uniform float u_impacto = 0.0;
uniform float u_tajo = -1.0;
// La imagen se ladea (en radianes) y se acerca lo justo para que no asomen las esquinas.
uniform float u_giro = 0.0;
// Pelicula vieja: curva de pelicula, parpadeo del proyector, temblor del cuadro, rayas y motas de polvo.
uniform float u_pelicula = 0.0;
uniform float u_tiempo = 0.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float cuadro = floor(u_tiempo * 24.0);
	if (u_giro != 0.0) {
		vec2 p = (uv - 0.5) * vec2(1.7778, 1.0);
		float co = cos(u_giro);
		float si = sin(u_giro);
		p = vec2(p.x * co - p.y * si, p.x * si + p.y * co) / (1.0 + 2.2 * abs(si));
		uv = p / vec2(1.7778, 1.0) + 0.5;
	}
	uv.y += (azar(vec2(cuadro, 1.0)) - 0.5) * 0.0016 * u_pelicula;
	if (u_anillo >= 0.0) {
		vec2 al_centro = (uv - u_centro_anillo) * vec2(1.7778, 1.0);
		float radio = length(al_centro);
		float frente = radio - u_anillo * 1.25;
		float paso = exp(-frente * frente * 260.0) * (1.0 - u_anillo);
		uv -= normalize(al_centro + vec2(0.0001)) * paso * 0.045 / vec2(1.7778, 1.0);
	}
	vec2 d = (uv - 0.5) * u_aberracion;
	vec3 c = vec3(texture(pantalla, uv + d).r, texture(pantalla, uv).g, texture(pantalla, uv - d).b);
	if (u_radial > 0.0) {
		vec3 junta = c;
		for (int i = 1; i < 6; i++) {
			junta += texture(pantalla, mix(uv, vec2(0.5), float(i) * 0.02 * u_radial)).rgb;
		}
		c = junta / 6.0;
	}
	if (u_halo > 0.0) {
		vec3 suma = vec3(0.0);
		// Cada punto gira y estira su rueda de muestras a su manera: asi el resplandor sale suave y no en copias.
		float propio = azar(SCREEN_UV * 311.0 + fract(u_tiempo) * 17.0);
		for (int i = 0; i < 8; i++) {
			float giro = float(i) * 0.7854 + propio * 6.2832;
			vec2 lado = vec2(cos(giro), sin(giro)) * vec2(0.0105, 0.0187) * (0.35 + 1.25 * fract(propio * 7.0 + float(i) * 0.37));
			suma += max(texture(pantalla, uv + lado).rgb - 0.62, vec3(0.0));
		}
		c += suma * 0.32 * u_halo * vec3(1.0, 0.93, 0.9);
	}
	float gris = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(gris), c, u_saturacion);
	c = (c - 0.5) * u_contraste + 0.5;
	c *= u_tinte;
	if (u_pelicula > 0.0) {
		// Curva de pelicula: mas contraste en medio, negros con un poco de aire y blancos que no se queman.
		vec3 recto = clamp(c, 0.0, 1.0);
		vec3 curva = recto * recto * (3.0 - 2.0 * recto);
		c = mix(c, mix(curva, recto, 0.35) * 0.93 + 0.04, u_pelicula);
		// Parpadeo del proyector.
		c *= 1.0 - 0.07 * u_pelicula * azar(vec2(cuadro, 3.0));
		// Una raya vertical fina que aparece y se va.
		float turno = floor(u_tiempo * 3.0);
		float raya = smoothstep(0.0016, 0.0, abs(SCREEN_UV.x - azar(vec2(turno, 7.0)))) * step(0.55, azar(vec2(turno, 11.0)));
		c += raya * 0.16 * u_pelicula * (0.5 + 0.5 * azar(vec2(floor(SCREEN_UV.y * 40.0), cuadro)));
		// Motas de polvo: hasta tres por cuadro.
		for (int i = 0; i < 3; i++) {
			vec2 donde = vec2(azar(vec2(cuadro, float(i) + 21.0)), azar(vec2(cuadro, float(i) + 37.0)));
			float mota = smoothstep(0.006, 0.002, length((SCREEN_UV - donde) * vec2(1.7778, 1.0)));
			c -= mota * 0.5 * u_pelicula * step(0.6, azar(vec2(cuadro, float(i) + 53.0)));
		}
	}
	if (u_impacto > 0.0) {
		float claro = dot(c, vec3(0.299, 0.587, 0.114));
		c = mix(c, vec3(1.0 - smoothstep(0.34, 0.40, claro)), u_impacto);
	}
	float lejos = length((SCREEN_UV - 0.5) * vec2(1.3, 1.0));
	c = mix(c, u_color_vineta, smoothstep(0.32, 0.92, lejos) * u_vineta);
	c += (azar(SCREEN_UV * 733.0 + fract(u_tiempo) * 91.0) - 0.5) * u_grano;
	c = mix(c, u_color_destello, clamp(u_destello, 0.0, 1.0));
	if (u_tajo >= 0.0) {
		float corre = SCREEN_UV.x * 0.82 + SCREEN_UV.y * 0.36;
		float frente = u_tajo * 1.9 - 0.35;
		float franja = smoothstep(frente - 0.34, frente - 0.30, corre) * smoothstep(frente + 0.02, frente - 0.02, corre);
		float filo = smoothstep(0.03, 0.0, abs(corre - frente));
		c = mix(c, vec3(0.0), franja);
		c = mix(c, vec3(1.0), filo);
	}
	c *= 1.0 - u_negro;
	c *= 1.0 - min(1.0, step(SCREEN_UV.y, u_barras) + step(1.0 - u_barras, SCREEN_UV.y));
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}
