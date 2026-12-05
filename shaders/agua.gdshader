// Água estilizada (Marco 18).
// Substitui o antigo StandardMaterial3D transparente do mar e dos lagos.
// Mantém a transparência, um brilho suave nas bordas e uma ondulação leve
// no vértice — sem depender de textura.
shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_disabled;

uniform vec4 albedo : source_color = vec4(0.24, 0.56, 0.82, 0.78);
uniform float forca_rim : hint_range(0.0, 1.0) = 0.35;
uniform float amplitude_onda : hint_range(0.0, 0.5) = 0.06;
uniform float velocidade_onda : hint_range(0.0, 4.0) = 1.2;

void vertex() {
	// Ondulação discreta: desloca só o Y, preservando a superfície plana.
	VERTEX.y += sin(VERTEX.x * 0.35 + TIME * velocidade_onda)
		* cos(VERTEX.z * 0.35 + TIME * velocidade_onda * 0.8) * amplitude_onda;
}

void fragment() {
	ALBEDO = albedo.rgb;
	ALPHA = albedo.a;
	ROUGHNESS = 0.2;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = vec3(0.45, 0.75, 0.95) * rim * forca_rim;
}
