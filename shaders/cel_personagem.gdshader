// Cel-shading dos personagens (referencia cartoon).
//
// Diferenca em relacao ao cel_shading.gdshader do mundo:
// - a sombra e colorida (puxada para roxo/azul), em vez de so escurecer;
// - a luz quente entra nas bandas claras;
// - a saturacao do albedo sobe um pouco para o visual de desenho;
// - o contorno continua sendo o next_pass com cel_outline.gdshader.
//
// O albedo aceita textura (base color do Quaternius) e a cor serve de
// tingimento: branco = textura original; tom = inimigo/raridade.
shader_type spatial;
render_mode diffuse_lambert;

uniform vec4 albedo : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D textura : source_color, hint_default_white;
uniform bool usar_textura = false;

// 3 ou 4 bandas largas; suavidade baixa mantem o corte do cartoon.
uniform float bandas : hint_range(2.0, 8.0, 1.0) = 3.0;
uniform float suavidade : hint_range(0.0, 1.0) = 0.18;
uniform float saturacao : hint_range(0.0, 2.0) = 1.2;

// A sombra nao e preta: e uma cor fria por raca.
uniform vec4 cor_sombra : source_color = vec4(0.42, 0.30, 0.56, 1.0);
uniform float forca_sombra : hint_range(0.0, 1.0) = 0.35;

// A luz quente entra nas bandas claras.
uniform vec4 cor_luz : source_color = vec4(1.0, 0.93, 0.78, 1.0);
uniform float forca_luz : hint_range(0.0, 1.0) = 0.12;

// Rim light separa o personagem do cenario.
uniform vec4 cor_rim : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float forca_rim : hint_range(0.0, 2.0) = 0.35;

// Brilho opcional para cristais/magia.
uniform vec4 brilho : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float forca_brilho : hint_range(0.0, 8.0) = 0.0;


vec3 ajustar_saturacao(vec3 cor, float fator) {
	float cinza = dot(cor, vec3(0.299, 0.587, 0.114));
	return mix(vec3(cinza), cor, fator);
}


void fragment() {
	vec3 cor_base = albedo.rgb;
	if (usar_textura) {
		cor_base *= texture(textura, UV).rgb;
	}
	cor_base = ajustar_saturacao(cor_base, saturacao);
	ALBEDO = cor_base;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;

	// Fresnel suave para o rim light da referencia.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = cor_rim.rgb * rim * forca_rim + brilho.rgb * forca_brilho;
}


void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);

	// Quantiza a luz em bandas largas.
	float passo = 1.0 / max(bandas, 1.0);
	float quantizado = floor(ndl / passo) * passo;
	float difusa = mix(quantizado, ndl, suavidade);

	// A sombra puxa para a cor fria da raca; a luz clara puxa para o creme.
	vec3 cor_sombra_final = mix(vec3(1.0), cor_sombra.rgb, forca_sombra);
	vec3 cor_difusa = mix(cor_sombra_final, cor_luz.rgb, difusa * forca_luz);

	DIFFUSE_LIGHT += difusa * ATTENUATION * LIGHT_COLOR * cor_difusa;
}
