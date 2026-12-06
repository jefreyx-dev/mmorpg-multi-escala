# Configurações centrais do jogo (constantes e utilitários).
# Fica em data/ para ajustarmos números sem mexer na lógica.
extends RefCounted

# --- Camadas de colisão (valores de bit: 1, 2, 4...) ---
const CAMADA_CHAO := 1          # Só o terreno; o clique do mouse enxerga apenas esta camada
const CAMADA_OBSTACULOS := 2    # Árvores e pedras
const CAMADA_JOGADOR := 4       # Personagem

# --- Mundo ---
# Mapa procedural (Opção B): o terreno plano de 320 m foi substituído
# pelo planeta gerado por seed (1024 m). POSICAO_INICIAL continua como
# fallback, mas o spawn de verdade é o centro da cidade inicial, que o
# gerador escolhe — o main.gd usa _posicao_inicial, não esta constante.
const TAMANHO_TERRENO := 1024.0
const POSICAO_INICIAL := Vector3(0.0, 0.05, 0.0)

# --- Planeta procedural (Opção B) ---
const PLANETA_SEED_PADRAO := 20261204   # Seed do planeta inicial (Vale de Aether)
const PLANETA_SEED_MIGRACAO := 12345    # Seed dada a saves antigos (versão 1)
const NIVEL_MAR := 0.0                  # y = 0 é o nível do mar
const ALTURA_MAXIMA_MONTANHA := 16.0
const GRADE_TERRENO := 256              # 256 divisões = 257×257 vértices

# --- Jogador ---
const VELOCIDADE_JOGADOR := 7.0
const ACELERACAO_JOGADOR := 50.0
# Teste de exploração: V liga/desliga a super velocidade (×4).
const VELOCIDADE_TESTE_MULTIPLICADOR := 4.0
const GRAVIDADE := 25.0
const VELOCIDADE_GIRO := 12.0

# --- Câmera ---
const CAMERA_GUINADA := 45.0      # Giro fixo em Y (visão isométrica)
const CAMERA_FOV := 50.0
const ALTURA_FOCO := 1.0          # A câmera mira um pouco acima dos pés
const SUAVIDADE_SEGUIR := 6.0     # Maior = segue mais rápido
const SUAVIDADE_ZOOM := 7.0       # Maior = zoom mais rápido

# Níveis de zoom: 0 = próximo (interior), 1 = médio (base), 2 = afastado (exploração), 3 = mapa (planeta)
const NIVEL_ZOOM_INICIAL := 1
const NIVEIS_ZOOM = [
	{"nome": "Próximo (interior)", "distancia": 7.0, "angulo": 30.0},
	{"nome": "Médio (base)", "distancia": 16.0, "angulo": 45.0},
	{"nome": "Afastado (exploração)", "distancia": 38.0, "angulo": 55.0},
	{"nome": "Mapa (planeta)", "distancia": 70.0, "angulo": 60.0},
]

# --- Zoom de perfil (Marco 10) ---
# Só a tela de atributos (C) usa este zoom. Ao fechar, a câmera volta
# exatamente ao nível de zoom que o jogador tinha escolhido antes.
const NIVEL_ZOOM_PERFIL := 0
const DESLOCAMENTO_PERFIL := 3.2   # Afasta o foco para a esquerda; o painel fica à direita
const SUAVIDADE_ZOOM_PERFIL := 5.0 # Um pouco mais lento que o zoom normal, para dar peso


# --- Estilo visual (Marco 18) ---
# Um único material cel-shading com contorno para tudo que é opaco.
# O contorno vai no next_pass (inverted hull) e o shader quantiza a luz.
const SHADER_CEL = preload("res://shaders/cel_shading.gdshader")
const SHADER_CONTORNO = preload("res://shaders/cel_outline.gdshader")
const SHADER_AGUA = preload("res://shaders/agua.gdshader")

# Cache por cor: evita criar centenas de materiais iguais (grama, pedra...).
static var _materiais: Dictionary = {}
static var _materiais_modelos: Dictionary = {}
static var _materiais_agua: Dictionary = {}
static var _materiais_brilhantes: Dictionary = {}


# Cria (ou reaproveita) o material cel-shading de uma cor chapada.
static func criar_material(cor: Color) -> ShaderMaterial:
	var chave := cor.to_html()
	if _materiais.has(chave):
		return _materiais[chave] as ShaderMaterial
	var material := ShaderMaterial.new()
	material.shader = SHADER_CEL
	material.set_shader_parameter("albedo", cor)
	var contorno := ShaderMaterial.new()
	contorno.shader = SHADER_CONTORNO
	material.next_pass = contorno
	_materiais[chave] = material
	return material


# Material cel-shading para modelos importados (animais e inimigos).
# Mantém a textura original quando ela existe e ajusta a largura do
# contorno para a escala do modelo: o shader de contorno cresce em
# unidades locais, então dividimos pela escala para o traço ficar
# constante no mundo.
static func criar_material_modelo(cor: Color, escala: float,
		textura: Texture2D = null) -> ShaderMaterial:
	var caminho_textura := ""
	if textura != null:
		caminho_textura = textura.resource_path
	var chave := "%s|%.4f|%s" % [cor.to_html(), escala, caminho_textura]
	if _materiais_modelos.has(chave):
		return _materiais_modelos[chave] as ShaderMaterial
	var material := ShaderMaterial.new()
	material.shader = SHADER_CEL
	material.set_shader_parameter("albedo", cor)
	material.set_shader_parameter("usar_textura", textura != null)
	if textura != null:
		material.set_shader_parameter("textura", textura)
	var contorno := ShaderMaterial.new()
	contorno.shader = SHADER_CONTORNO
	contorno.set_shader_parameter("largura", 0.018 / maxf(0.01, escala))
	material.next_pass = contorno
	_materiais_modelos[chave] = material
	return material


# Água: shader próprio, transparente e com ondulação leve. Não recebe
# contorno (o next_pass do cel-shading deixaria a superfície suja).
static func criar_material_agua(cor: Color) -> ShaderMaterial:
	var chave := cor.to_html()
	if _materiais_agua.has(chave):
		return _materiais_agua[chave] as ShaderMaterial
	var material := ShaderMaterial.new()
	material.shader = SHADER_AGUA
	material.set_shader_parameter("albedo", cor)
	_materiais_agua[chave] = material
	return material


# Material cel-shading que também emite luz (cristais, tochas, magia).
static func criar_material_brilhante(cor: Color, forca: float = 1.5) -> ShaderMaterial:
	var chave := "%s|%.2f" % [cor.to_html(), forca]
	if _materiais_brilhantes.has(chave):
		return _materiais_brilhantes[chave] as ShaderMaterial
	var material := criar_material(cor).duplicate() as ShaderMaterial
	material.set_shader_parameter("brilho", cor)
	material.set_shader_parameter("forca_brilho", forca)
	_materiais_brilhantes[chave] = material
	return material
