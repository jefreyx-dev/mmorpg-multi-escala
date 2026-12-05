// Contorno dos modelos (Marco 18).
// Técnica "inverted hull": desenha o mesmo modelo um pouco maior, virado
// para dentro (cull_front) e sem luz. É aplicado como next_pass do
// material cel-shading, então todo MeshInstance3D com Cfg.criar_material
// ganha o contorno automaticamente.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

// Largura em unidades de modelo. Modelos pequenos usam menos.
uniform float largura = 0.018;
uniform vec4 cor_contorno : source_color = vec4(0.07, 0.06, 0.09, 1.0);

void vertex() {
	VERTEX += NORMAL * largura;
}

void fragment() {
	ALBEDO = cor_contorno.rgb;
}
