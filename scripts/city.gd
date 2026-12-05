# Cidade do mundo (Opção B do mapa procedural).
# Segue o padrão de farm_node.gd / fishing_spot.gd: StaticBody3D com
# configurar(), rótulo flutuante e definir_rotulo_visivel(). A prefeitura
# é o ponto de interação (E); o painel com nome, povo e serviços vive no
# main.gd. Fase 1: só o painel — mercado, treinador e estábulo são texto
# por enquanto, sem sistema de loja. O estábulo já é o gancho da montaria.
extends StaticBody3D

const Cfg = preload("res://data/game_config.gd")

var cidade_id := ""
var nome_cidade := "Cidade"
var tipo_cidade := "capital_inicial"
var raca_povo := "humanos"
var raio_cidade := 28.0
var servicos: Array = []
var descricao_cidade := ""

var _rotulo: Label3D


func configurar(dados: Dictionary) -> void:
	cidade_id = str(dados.get("id", ""))
	nome_cidade = str(dados.get("nome", "Cidade"))
	tipo_cidade = str(dados.get("tipo", "capital_inicial"))
	raca_povo = str(dados.get("raca_povo", "humanos"))
	raio_cidade = float(dados.get("raio", 28.0))
	servicos = (dados.get("servicos", []) as Array).duplicate()
	descricao_cidade = str(dados.get("descricao", ""))


func _ready() -> void:
	collision_layer = Cfg.CAMADA_OBSTACULOS
	collision_mask = 0
	_construir_visual()
	_construir_rotulo()
	_construir_colisao()


# Texto do painel da prefeitura, no mesmo formato dos outros painéis.
func texto_painel() -> String:
	var nomes_servicos := {
		"mercado": "Mercado — comprar e vender itens (em breve)",
		"treinador_profissao": "Treinador de Profissão — profissões do povo daqui (em breve)",
		"estabulo": "Estábulo — guardar montarias (gancho para a montaria)",
	}
	var linhas: PackedStringArray = []
	for servico in servicos:
		linhas.append("• " + str(nomes_servicos.get(str(servico), str(servico))))
	if linhas.is_empty():
		linhas.append("• Nenhum serviço por enquanto.")
	return "%s\nPovo: %s  |  Tipo: %s\n%s\n\nServiços:\n%s" % [
		nome_cidade, raca_povo, tipo_cidade, descricao_cidade, "\n".join(linhas)
	]


# Esconde o rótulo enquanto um painel está aberto (evita texto sobre a UI).
func definir_rotulo_visivel(visivel: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = visivel


func _construir_colisao() -> void:
	# Só a prefeitura colide; as casas são decoração.
	var colisao := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(5.0, 3.5, 4.0)
	colisao.shape = forma
	colisao.position = Vector3(0.0, 1.75, 0.0)
	add_child(colisao)


func _construir_rotulo() -> void:
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.pixel_size = 0.01
	_rotulo.font_size = 48
	_rotulo.outline_size = 10
	_rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_rotulo.position = Vector3(0.0, 5.6, 0.0)
	_rotulo.text = "%s\nPrefeitura — E: entrar" % nome_cidade
	add_child(_rotulo)


func _construir_visual() -> void:
	# Praça: disco de pedra no chão, para a cidade ser fácil de achar.
	var praca := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 10.0
	disco.bottom_radius = 10.0
	disco.height = 0.06
	disco.radial_segments = 32
	disco.rings = 1
	praca.mesh = disco
	praca.material_override = Cfg.criar_material(Color("b8a88a"))
	praca.position.y = 0.03
	add_child(praca)

	# Prefeitura: caixa de pedra com telhado em pirâmide e porta.
	_caixa(Vector3(5.0, 3.5, 4.0), Color("b8a88a"), Vector3(0.0, 1.75, 0.0))
	_cone(Vector3(0.0, 4.5, 0.0), 4.2, 2.0, Color("8a4a3a"))
	_caixa(Vector3(1.2, 2.0, 0.2), Color("5e3a20"), Vector3(0.0, 1.0, -2.05))

	# Quatro casas ao redor da praça, com telhado.
	var angulos := [45.0, 135.0, 225.0, 315.0]
	for angulo in angulos:
		var rad := deg_to_rad(angulo)
		var base := Vector3(cos(rad) * 9.0, 0.0, sin(rad) * 9.0)
		_caixa(Vector3(3.0, 2.5, 3.0), Color("c9b896"), base + Vector3(0.0, 1.25, 0.0))
		_cone(base + Vector3(0.0, 3.25, 0.0), 2.8, 1.5, Color("7a4a3a"))


func _caixa(tamanho: Vector3, cor: Color, pos: Vector3) -> MeshInstance3D:
	var instancia := MeshInstance3D.new()
	var malha := BoxMesh.new()
	malha.size = tamanho
	instancia.mesh = malha
	instancia.material_override = Cfg.criar_material(cor)
	instancia.position = pos
	add_child(instancia)
	return instancia


# Telhado em pirâmide: cone de 4 lados, girado 45° para alinhar com a caixa.
func _cone(pos: Vector3, raio: float, altura: float, cor: Color) -> MeshInstance3D:
	var instancia := MeshInstance3D.new()
	var malha := CylinderMesh.new()
	malha.top_radius = 0.0
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = 4
	malha.rings = 1
	instancia.mesh = malha
	instancia.material_override = Cfg.criar_material(cor)
	instancia.position = pos
	instancia.rotation.y = deg_to_rad(45.0)
	add_child(instancia)
	return instancia
