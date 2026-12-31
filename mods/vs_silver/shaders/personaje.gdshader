shader_type canvas_item;
render_mode blend_premul_alpha;
// Port de personaje.frag. Contraluz: el sol esta detras, asi que el frente queda en sombra
// y brilla el borde que mira al sol. Trabaja con color premultiplicado, como el original.
uniform vec3 u_borde = vec3(1.0, 0.84, 0.50);
uniform vec3 u_sombra = vec3(0.47, 0.38, 0.47);
uniform vec2 u_hacia = vec2(0.0, -14.0);
uniform float u_fuerza = 1.0;
uniform float u_entrada_caotica = 0.0;
uniform float u_galaxia = 0.0;
uniform float u_izquierda = -1.0;
// Cuanto se aclara el frente de quien esta cantando.
uniform float u_frente = 0.0;
uniform vec3 u_luz_piso = vec3(0.0);
uniform float u_ola = 0.0;
uniform float u_aura = 0.0;
uniform float u_tiempo = 0.0;
uniform vec3 u_color_aura = vec3(0.35, 0.85, 1.0);
uniform float u_celeste = 0.0;
uniform sampler2D u_ojos : hint_default_transparent;
uniform float u_reloj = 0.0;
uniform vec4 u_recorte_galaxia = vec4(0.0, 0.0, 1.0, 1.0);
// Fluidez (pedido del usuario): los dibujos van a 24 cuadros por segundo; entre un cuadro y el siguiente se
// mezclan segun el tiempo que paso, para que el movimiento se vea continuo. Cuadro actual y siguiente en la hoja:
// x, y = esquina del recorte; z, w = margen (donde cae el recorte dentro del cuadro completo). Todo en pixeles.
uniform vec4 u_actual = vec4(0.0);
uniform vec4 u_siguiente = vec4(0.0);
uniform vec2 u_siguiente_tam = vec2(0.0);
uniform float u_mezcla = 0.0;

varying vec4 tinte;

void vertex() {
	tinte = COLOR;
}

// Solo se lee dentro del recorte del cuadro en la hoja (r = esquina y medida, en UV); fuera de el no hay nada.
// Sin esto, al leer corrido (luz de borde, olas, mezcla con el cuadro siguiente) se colaba el cuadro vecino de
// la hoja y salian lineas negras en las orillas del personaje al cambiar de cuadro.
vec4 leer(sampler2D t, vec4 r, vec2 p) {
	vec2 fin = r.xy + abs(r.zw);
	if (p.x < r.x || p.y < r.y || p.x > fin.x || p.y > fin.y) {
		return vec4(0.0);
	}
	vec2 medio = 0.5 / vec2(textureSize(t, 0));
	return texture(t, clamp(p, r.xy + medio, fin - medio));
}

vec4 pre(sampler2D t, vec4 r, vec2 p) {
	vec4 k = leer(t, r, p);
	return vec4(k.rgb * k.a, k.a);
}

float hueco(sampler2D t, vec4 r, vec2 p) {
	return 1.0 - leer(t, r, p).a;
}

float cian_en(sampler2D t, vec4 r, vec2 p) {
	vec4 k = leer(t, r, p);
	if (k.a < 0.05) {
		return 0.0;
	}
	vec3 o = k.rgb;
	return smoothstep(0.22, 0.42, min(o.g, o.b) - o.r) * smoothstep(0.45, 0.6, max(o.g, o.b)) * k.a;
}

// Llamas tipo ultra instinto: suben del celeste de los guantes, se mecen y parpadean.
vec4 llamas(sampler2D t, vec4 r, vec2 uv, vec2 medida) {
	vec2 px = 1.0 / medida;
	float f = 0.0;
	float lateral = 0.5 * sin(uv.x * medida.x * 0.07 + u_reloj * 6.0);
	float fase = uv.y * medida.y * 0.05 - u_reloj * 9.0;
	for (int i = 1; i <= 9; i++) {
		float k = float(i);
		float meneo = sin(fase + k * 1.3) + lateral;
		f += cian_en(t, r, uv + vec2(meneo * 2.2 * k, 7.0 * k) * px) * (1.0 - k / 10.0);
	}
	f = clamp(f * 3.45, 0.0, 1.0);
	f *= 0.82 + 0.18 * sin(u_reloj * 14.0 + uv.x * 90.0 + uv.y * 40.0);
	vec3 color = mix(vec3(0.14, 0.64, 1.0), vec3(0.84, 0.98, 1.0), smoothstep(0.35, 0.9, f));
	return vec4(color * f, f * 0.8);
}

#include "res://mods/vs_silver/shaders/retoque.gdshaderinc"

void fragment() {
	vec2 medida = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 uv = UV;
	if (u_celeste > 0.0) {
		vec2 pixel = uv * medida - u_recorte_galaxia.xy;
		vec2 local = pixel / max(u_recorte_galaxia.zw, vec2(1.0));
		vec2 muro = min(pixel, u_recorte_galaxia.zw - pixel);
		float margen = smoothstep(2.0, 24.0, min(muro.x, muro.y));
		float fase = u_reloj * 8.1;
		float x = 7.5 * sin(local.y * 13.0 - fase) + 2.3 * sin(local.y * 28.0 + fase * 0.54);
		float y = 3.0 * sin(local.x * 11.0 + local.y * 5.0 - fase * 0.77);
		uv += vec2(x, y) * margen * u_celeste / medida;
	}
	if (u_ola > 0.0) {
		vec2 px = uv * medida;
		uv.x += (sin(px.y * 0.045 - u_tiempo * 7.0) + 0.5 * sin(px.y * 0.11 + u_tiempo * 11.0)) * u_ola / medida.x;
	}
	vec4 c = pre(TEXTURE, REGION_RECT, uv);
	if (u_mezcla > 0.0) {
		// El mismo punto del cuadro completo, buscado en el recorte del cuadro que sigue.
		vec2 local = uv * medida - u_actual.xy + u_actual.zw;
		vec2 en_siguiente = local - u_siguiente.zw;
		vec4 sig = vec4(0.0);
		if (en_siguiente.x >= 0.0 && en_siguiente.y >= 0.0 && en_siguiente.x < u_siguiente_tam.x && en_siguiente.y < u_siguiente_tam.y) {
			sig = pre(TEXTURE, vec4(u_siguiente.xy / medida, u_siguiente_tam / medida), (en_siguiente + u_siguiente.xy) / medida);
		}
		c = mix(c, sig, u_mezcla);
	}
	c *= tinte.a;
	vec4 salida;
	vec3 silueta = vec3(0.0);
	if (u_entrada_caotica > 0.0 && c.a > 0.004) {
		vec2 px = vec2(6.0) / medida;
		float borde = max(max(hueco(TEXTURE, REGION_RECT, uv + vec2(px.x, 0.0)), hueco(TEXTURE, REGION_RECT, uv - vec2(px.x, 0.0))),
				max(hueco(TEXTURE, REGION_RECT, uv + vec2(0.0, px.y)), hueco(TEXTURE, REGION_RECT, uv - vec2(0.0, px.y))));
		silueta = vec3(0.82 * smoothstep(0.15, 0.87, borde) * c.a);
	}
	vec4 fuego = u_celeste > 0.0 ? llamas(TEXTURE, REGION_RECT, uv, medida) * u_celeste * tinte.a : vec4(0.0);
	if (u_entrada_caotica >= 1.0) {
		salida = vec4(silueta, c.a);
	} else if (c.a < 0.004 || (u_fuerza <= 0.0 && u_galaxia <= 0.0)) {
		salida = c + fuego * (1.0 - c.a);
	} else {
		vec2 d = mix(u_hacia, vec2(9.0 * u_izquierda, -7.0), u_galaxia) / medida;
		vec2 lado = vec2(-d.y, d.x) * 0.55;
		float sol = 0.0;
		float opuesto = 0.0;
		// Mejora sobre el original: ocho muestras en vez de tres, para que el borde de luz sea un degradado
		// continuo y no tres escalones dentados.
		for (int i = 1; i <= 5; i++) {
			float k = float(i) * 0.2;
			sol += hueco(TEXTURE, REGION_RECT, uv + d * k);
			opuesto += hueco(TEXTURE, REGION_RECT, uv - d * k);
		}
		sol *= 0.2;
		opuesto *= 0.2;
		// Un hilo de luz que tambien asoma por los costados.
		float hilo = max(hueco(TEXTURE, REGION_RECT, uv + lado * 0.6), hueco(TEXTURE, REGION_RECT, uv - lado * 0.6)) * 0.5 * (1.0 - opuesto);
		float borde = max(smoothstep(0.0, 0.55, sol), hilo);

		float gris = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		vec3 frente = mix(c.rgb, vec3(gris), 0.12) * mix(u_sombra, vec3(1.0), u_frente);
		frente *= 1.0 - 0.45 * opuesto;
		vec3 luz = mix(c.rgb * u_borde * 1.35, u_borde * c.a, 0.78);
		vec3 col = mix(frente, luz, borde);
		col = mix(c.rgb, col, u_fuerza);
		if (u_galaxia > 0.0) {
			float cara = gris * (0.39 + 0.46 * u_frente) + 0.025 * c.a;
			float filo = max(sol, hilo * 0.52);
			float plata = mix(cara, c.a * 0.94, filo);
			col = mix(col, vec3(plata), u_galaxia);
		}
		if (u_aura > 0.0) {
			vec2 a = vec2(9.0) / medida;
			float orilla = (hueco(TEXTURE, REGION_RECT, uv + vec2(a.x, 0.0)) + hueco(TEXTURE, REGION_RECT, uv - vec2(a.x, 0.0)) + hueco(TEXTURE, REGION_RECT, uv + vec2(0.0, a.y)) + hueco(TEXTURE, REGION_RECT, uv - vec2(0.0, a.y))) * 0.5;
			float corre = 0.75 + 0.25 * sin(uv.y * medida.y * 0.03 + u_tiempo * 4.0);
			// Rediseno (pedido del usuario): antes se sumaba blanco a todo el cuerpo y Silver se veia lavado.
			// Ahora solo su contorno toma el azul de la llama, y una franja de luz sube despacio por el.
			float pasa = exp(-pow(fract(uv.y * medida.y / 620.0 + u_tiempo * 0.55) * 5.0 - 2.5, 2.0));
			col = mix(col, vec3(0.12, 0.62, 1.0) * c.a, min(orilla, 1.0) * corre * 0.55 * u_aura);
			col += vec3(0.30, 0.70, 1.0) * c.a * pasa * 0.10 * u_aura;
			// El cuerpo brilla, como antes, pero en azul plata y sin quemarse en blanco.
			float clara = dot(c.rgb, vec3(0.3, 0.59, 0.11));
			col += vec3(0.62, 0.84, 1.0) * clara * (0.26 + 0.34 * pasa) * u_aura;
		}
		if (u_celeste > 0.0) {
			col += vec3((0.38 * gris + 0.105 * c.a) * u_celeste);
			vec3 o = leer(TEXTURE, REGION_RECT, uv).rgb;
			float cian = smoothstep(0.22, 0.42, min(o.g, o.b) - o.r) * smoothstep(0.45, 0.6, max(o.g, o.b));
			float blanco = smoothstep(0.54, 0.94, max(o.g, o.b));
			vec3 encendido = mix(vec3(0.04, 0.64, 1.0), vec3(0.58, 0.99, 1.0), blanco);
			col = mix(col, encendido * c.a, cian * u_celeste);
			float pupila = texture(u_ojos, uv).a;
			float foco = smoothstep(0.26, 0.72, pupila);
			float halo = smoothstep(0.012, 0.32, pupila) * (1.0 - foco);
			vec3 oro = mix(vec3(1.0, 0.91, 0.015), vec3(1.0, 1.0, 0.45), smoothstep(0.75, 1.0, pupila));
			col = mix(min(col, vec3(c.a)), oro * c.a, foco * u_celeste);
			col += vec3(0.96, 0.76, 0.012) * halo * (u_celeste * c.a);
		}
		float cerca_piso = clamp((uv.y - u_luz_piso.x) * u_luz_piso.y, 0.0, 1.0);
		col += vec3(1.0, 0.83, 0.69) * (gris * 0.60 + c.a * 0.085) * cerca_piso * cerca_piso * u_luz_piso.z;
		col = mix(min(col, vec3(c.a)), silueta, u_entrada_caotica);
		salida = vec4(col, c.a) + fuego * (1.0 - 0.6 * c.a);
	}
	if (u_retoque > 0.0 && salida.a > 0.004) {
		salida.rgb = retoque(min(salida.rgb / salida.a, vec3(1.0))) * salida.a;
	}
	COLOR = vec4(salida.rgb * tinte.rgb, salida.a);
}


// Para Ale: hasta a contraluz te reconozco. Isra.
