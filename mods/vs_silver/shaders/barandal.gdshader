shader_type canvas_item;
// Port de barandal.frag: sobre la madera del piso caen la sombra de los barrotes del barandal
// y la de cada personaje, proyectadas alejandose del sol.
#include "res://mods/vs_silver/shaders/retoque.gdshaderinc"
uniform float u_sol = 0.493;
// Version economica (telefono y efectos ligeros): fuera de la sombra de cada personaje no se lee su imagen,
// y dentro se toma una sola muestra (la sombra sale con el borde un poco mas marcado).
uniform float u_ligero = 0.0;
// Con el piso ya dibujado (modo fijo): esta pieza va encima y solo pinta donde cae la sombra de un personaje.
uniform float u_solo_sombras = 0.0;
const float proyeccion = 1.65;
uniform sampler2D u_atlas_gf : hint_default_transparent, repeat_disable;
uniform sampler2D u_atlas_silver : hint_default_transparent, repeat_disable;
uniform sampler2D u_atlas_bf : hint_default_transparent, repeat_disable;
uniform vec4 u_area_gf = vec4(0.0);
uniform vec4 u_area_silver = vec4(0.0);
uniform vec4 u_area_bf = vec4(0.0);
uniform vec4 u_marco_gf = vec4(0.0);
uniform vec4 u_marco_silver = vec4(0.0);
uniform vec4 u_marco_bf = vec4(0.0);

float silueta(sampler2D atlas, vec2 uv, vec4 area, vec4 marco) {
	vec2 p = (uv - area.xy) / max(area.zw, vec2(0.0001));
	p.x -= max(0.0, uv.y - area.y) * proyeccion * (area.x + area.z * 0.5 - u_sol) / max(area.z, 0.0001);
	vec2 dentro = step(vec2(0.0), p) * step(p, vec2(1.0));
	// Mejora sobre el original: penumbra. Cinco muestras abiertas a los lados; se abren mas lejos de los pies.
	if (u_ligero > 0.5) {
		if (dentro.x * dentro.y < 0.5 || area.z < 0.0001) {
			return 0.0;
		}
		return texture(atlas, mix(marco.xy, marco.zw, clamp(p, vec2(0.0), vec2(1.0)))).a * (1.0 - 0.22 * clamp((p.y - 0.80) * 5.0, 0.0, 1.0));
	}
	float abre = (0.012 + 0.05 * clamp(p.y, 0.0, 1.0));
	float alfa = 0.0;
	// Rendimiento: tres muestras (antes cinco); el filtro lineal suaviza entre ellas.
	for (int i = -1; i <= 1; i++) {
		vec2 pm = vec2(clamp(p.x + float(i) * abre * 0.7, 0.0, 1.0), clamp(p.y + float(i) * abre * 0.25, 0.0, 1.0));
		alfa += texture(atlas, mix(marco.xy, marco.zw, pm)).a * (i == 0 ? 0.42 : 0.29);
	}
	return step(0.0001, area.z) * dentro.x * dentro.y * alfa * (1.0 - 0.22 * clamp((p.y - 0.80) * 5.0, 0.0, 1.0));
}

void fragment() {
	vec4 piso = texture(TEXTURE, UV);
	float profundidad = max(0.0, UV.y - 0.273);
	float origen = 0.493;
	float base_x = (UV.x + proyeccion * profundidad * u_sol) / (1.0 + proyeccion * profundidad);
	float distancia = abs(fract((base_x - origen) / 0.1317 + 0.5) - 0.5);
	// La sombra de los barrotes tambien se suaviza al alejarse del barandal.
	float filo_poste = mix(62.0, 20.0, clamp(profundidad * 2.2, 0.0, 1.0));
	float poste = smoothstep(0.0, 1.0, clamp((0.055 - distancia) * filo_poste, 0.0, 1.0));
	vec3 trav = abs(UV.y - vec3(0.520, 0.675, 0.905));
	vec3 bandas = smoothstep(vec3(0.0), vec3(1.0), clamp((vec3(0.014, 0.025, 0.045) - trav) * vec3(250.0, 150.0, 90.0), 0.0, 1.0));
	float sombra = max(poste, max(bandas.x, max(bandas.y, bandas.z))) * clamp(profundidad * 170.0, 0.0, 1.0);
	float gf = silueta(u_atlas_gf, UV, u_area_gf, u_marco_gf);
	float silver = silueta(u_atlas_silver, UV, u_area_silver, u_marco_silver);
	float bf = silueta(u_atlas_bf, UV, u_area_bf, u_marco_bf);
	// Dentro de la proyeccion de las bocinas, el poste ya no tiene un borde propio.
	sombra *= 1.0 - clamp(gf * 1.6, 0.0, 1.0);
	sombra = max(sombra, max(gf, max(silver, bf)));
	if (u_solo_sombras > 0.5 && max(gf, max(silver, bf)) < 0.004) {
		COLOR = vec4(0.0);
	} else {
		COLOR = vec4(con_rayos(vineta(retoque(piso.rgb * (1.0 - 0.47 * sombra)), SCREEN_UV), SCREEN_UV), piso.a);
	}
}
