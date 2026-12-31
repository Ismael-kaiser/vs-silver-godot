shader_type canvas_item;
// Modo fijo (telefono): la pantalla partida de la gravedad de Spatial Power, con lo minimo. Hace lo mismo que
// luz.gdshader en ese momento (cada mitad de cerca, la sombra sobre Boyfriend, la grieta que brilla), pero la forma
// de la grieta ya viene dibujada en una imagen (grieta_horno.gdshader) en vez de calcularse en cada cuadro.
uniform sampler2D pantalla : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D u_grieta : repeat_disable, filter_linear;
uniform vec2 u_franja = vec2(0.26, 0.48);
uniform float u_tiempo = 0.0;
uniform vec4 u_impacto = vec4(0.0);
uniform float u_flash_entrada = 0.0;
uniform float u_negro = 0.0;
uniform float u_peso = 0.0;
uniform float u_peso_golpe = 9.0;
uniform float u_partida = 0.0;
uniform vec3 u_lado_silver = vec3(0.25, 0.5, 1.0);
uniform vec3 u_lado_bf = vec3(0.75, 0.5, 1.0);
uniform vec2 u_tiembla_bf = vec2(0.0);

float azar_grieta(float n) { return fract(sin(n * 78.233) * 4375.85); }
float quiebre(float y, float pasos, float semilla) {
	float i = floor(y * pasos);
	return mix(azar_grieta(i + semilla), azar_grieta(i + 1.0 + semilla), fract(y * pasos)) - 0.5;
}

void fragment() {
	vec2 p = SCREEN_UV;
	float en_franja = (p.x - u_franja.x) / u_franja.y;
	bool cerca_grieta = en_franja > 0.0 && en_franja < 1.0;
	vec4 k = vec4(1.0, 1.0, step(0.5, p.x), 0.0);
	if (cerca_grieta) {
		k = textureLod(u_grieta, vec2(en_franja, p.y), 0.0);
	}
	float lado_bf = step(0.5, k.b);
	vec3 de_quien = mix(u_lado_silver, u_lado_bf, lado_bf);
	vec2 cuadro = de_quien.xy + (p - vec2(mix(0.25, 0.75, lado_bf), 0.5)) / de_quien.z + u_tiembla_bf * lado_bf;
	vec2 uv = mix(p, cuadro, u_partida);
	vec3 col = textureLod(pantalla, clamp(uv, 0.001, 0.999), 0.0).rgb;
	col = mix(col, u_impacto.rgb, u_impacto.a);
	col = mix(col, vec3(1.0), u_flash_entrada);
	col *= 1.0 - u_negro;
	col = min(col, vec3(1.0));
	if (u_peso * lado_bf > 0.0) {
		float golpe_p = exp(-max(u_peso_golpe, 0.0) * 3.0);
		float columna = exp(-pow((p.x - 0.75) / 0.17, 2.0));
		float baja = 1.0 - smoothstep(0.05, 0.62 + 0.16 * golpe_p, p.y);
		col *= 1.0 - (0.46 + 0.20 * golpe_p) * u_peso * columna * baja;
	}
	if (cerca_grieta) {
		float golpe = 1.0 - smoothstep(0.0, 0.35, max(0.0, u_peso_golpe));
		float cerca0 = k.r < 0.995 ? k.r * 0.05 - 0.0125 : 0.25 * k.g * k.g;
		// El tronco late y se ensancha con el golpe; mientras la grieta se abre, todo empieza mas cerrado.
		float cerca = cerca0 - (0.0030 * sin(u_tiempo * 5.0 + p.y * 8.0) + 0.012 * golpe) * u_partida * (1.0 - k.a) + 0.02 * (1.0 - u_partida);
		float corre = 0.5 + 0.5 * sin(p.y * 17.0 - u_tiempo * 6.0 + quiebre(p.y, 9.0, 5.0) * 7.0);
		float chispa = pow(0.5 + 0.5 * sin(p.y * 6.0 - u_tiempo * 9.0), 14.0);
		float fuerza = (0.72 + 0.28 * corre + 0.55 * chispa + 0.9 * golpe) * u_partida;
		float fuera = max(cerca, 0.0);
		float lejos = 1.0 - smoothstep(0.15, 0.245, cerca0 + 0.02);
		col *= 1.0 - 0.60 * u_partida * exp(-fuera * 60.0) * lejos;
		col += vec3(0.05, 0.40, 1.0) * fuerza * lejos * (0.50 * exp(-fuera * 22.0) + 0.80 * exp(-fuera * 120.0));
		float dentro = 1.0 - smoothstep(-0.0008, 0.0008, cerca);
		float hondo = smoothstep(0.0, 0.0115, -cerca);
		vec3 energia = mix(vec3(0.10, 0.62, 1.0), vec3(0.90, 1.0, 1.0), clamp(hondo * (0.55 + 0.45 * corre) + 0.5 * chispa + 0.5 * golpe, 0.0, 1.0));
		col = min(mix(col, energia, dentro * u_partida), vec3(1.0));
	}
	COLOR = vec4(col, 1.0);
}

// Para Ale: partida la pantalla, pero nunca nosotros. Isra.
