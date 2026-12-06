// Cel-shading principal do jogo (Marco 18).
// Um único shader para todos os materiais opacos: quantiza a luz em bandas,
// mantém o albedo chapado e adiciona um rim suave. O contorno é um next_pass
// separado (cel_outline.gdshader), no estilo inverted hull.
shader_type spatial;
render_mode diffuse_lambert;

uniform vec4 albedo : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Textura opcional para os modelos importados que já vêm com pintura à mão.
// O albedo continua funcionando como cor de tingimento (branco = original).
uniform sampler2D textura : source_color, hint_default_white;
uniform bool usar_textura = false;
uniform float bandas : hint_range(2.0, 8.0, 1.0) = 4.0;
uniform float suavidade : hint_range(0.0, 1.0) = 0.15;
uniform float forca_rim : hint_range(0.0, 1.0) = 0.18;
uniform vec4 cor_rim : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform vec4 brilho : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float forca_brilho : hint_range(0.0, 8.0) = 0.0;

void fragment() {
	vec3 cor_base = albedo.rgb;
	if (usar_textura) {
		cor_base *= texture(textura, UV).rgb;
	}
	ALBEDO = cor_base;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = cor_rim.rgb * rim * forca_rim + brilho.rgb * forca_brilho;
}

void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float passo = 1.0 / max(bandas, 1.0);
	float quantizado = floor(ndl / passo) * passo;
	float difusa = mix(quantizado, ndl, suavidade);
	DIFFUSE_LIGHT += difusa * ATTENUATION * LIGHT_COLOR;
}
