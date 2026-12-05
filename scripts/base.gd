# Base do jogador e fazenda (Marco 19).
# StaticBody3D com casa, cerca e 4 canteiros. A lógica de plantio/colheita
# fica em base_system.gd; o painel fica no main.gd. A base é colocada perto
# da cidade inicial e usa o zoom médio quando o painel abre.
extends StaticBody3D

const Cfg = preload("res://data/game_config.gd")
const Estilo = preload("res://scripts/visual_style.gd")
const BaseSystem = preload("res://scripts/base_system.gd")

var _canteiros: Array[Dictionary] = []
var _rotulo: Label3D


func _ready() -> void:
	collision_layer = Cfg.CAMADA_OBSTACULOS
	collision_mask = 0
	_construir_visual()
	_construir_colisao()
	_construir_rotulo()


func definir_rotulo_visivel(visivel: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = visivel


# Atualiza o visual dos canteiros a partir do save e do relógio atual.
func atualizar(personagem: Dictionary, agora: float) -> void:
	var lista := BaseSystem.canteiros(personagem)
	var dados := BaseSystem.carregar_dados()
	for i in mini(lista.size(), _canteiros.size()):
		var estado := BaseSystem.estado_canteiro(personagem, i, agora)
		var partes: Dictionary = _canteiros[i]
		var planta: Node3D = partes.get("planta") as Node3D
		var fruto: MeshInstance3D = partes.get("fruto") as MeshInstance3D
		var brilho: MeshInstance3D = partes.get("brilho") as MeshInstance3D
		if planta == null or fruto == null or brilho == null:
			continue
		var estado_txt := str(estado.get("estado", "vazio"))
		if estado_txt == "vazio":
			planta.visible = false
			continue
		var info := BaseSystem.cultura(dados, str(estado.get("cultura", "")))
		var cor := Color(str(info.get("cor", "e3c15a")))
		fruto.material_override = Cfg.criar_material(cor)
		var progresso := clampf(float(estado.get("progresso", 0.0)), 0.0, 1.0)
		planta.visible = true
		planta.scale = Vector3(1.0, 0.35 + 0.65 * progresso, 1.0)
		brilho.visible = estado_txt == "pronto"


func _construir_visual() -> void:
	# Casa ao fundo, com porta, janela e chaminé.
	var casa := Node3D.new()
	casa.name = "Casa"
	add_child(casa)
	Estilo.caixa(casa, Vector3(4.4, 0.35, 3.6), Color("8a6a44"), Vector3(0.0, 0.18, -2.6))
	Estilo.caixa(casa, Vector3(3.8, 2.2, 3.0), Color("d9c9a0"), Vector3(0.0, 1.35, -2.6))
	Estilo.cone(casa, 3.1, 1.7, Color("9e4a3a"), Vector3(0.0, 3.25, -2.6), Vector3.ZERO, 4)
	Estilo.caixa(casa, Vector3(0.9, 1.5, 0.12), Color("5a3a25"), Vector3(0.0, 0.9, -1.06))
	Estilo.caixa(casa, Vector3(0.7, 0.6, 0.12), Color("8fd4ff"), Vector3(1.1, 1.6, -1.06))
	Estilo.caixa(casa, Vector3(0.45, 1.2, 0.45), Color("8d8d95"), Vector3(1.2, 3.3, -3.2))

	# Cerca simples em volta dos canteiros.
	var xs := PackedFloat32Array([-3.4, 3.4])
	var zs := PackedFloat32Array([-0.4, 4.9])
	for x in xs:
		for z in zs:
			Estilo.caixa(casa, Vector3(0.16, 1.0, 0.16), Color("7a4e2d"), Vector3(x, 0.5, z))
	for z in zs:
		Estilo.caixa(casa, Vector3(6.9, 0.12, 0.12), Color("7a4e2d"), Vector3(0.0, 0.8, z))

	# Quatro canteiros em 2×2. O solo fica sempre visível; a planta só
	# aparece quando há cultura e cresce com o progresso.
	var posicoes: Array[Vector3] = [
		Vector3(-1.4, 0.0, 1.2), Vector3(1.4, 0.0, 1.2),
		Vector3(-1.4, 0.0, 3.5), Vector3(1.4, 0.0, 3.5),
	]
	for pos in posicoes:
		var raiz := Node3D.new()
		raiz.position = pos
		add_child(raiz)
		Estilo.caixa(raiz, Vector3(2.3, 0.12, 2.1), Color("7a4e2d"), Vector3(0.0, 0.04, 0.0))
		Estilo.caixa(raiz, Vector3(2.1, 0.18, 1.9), Color("5a3f2a"), Vector3(0.0, 0.09, 0.0))

		var planta := Node3D.new()
		planta.position.y = 0.18
		planta.visible = false
		raiz.add_child(planta)
		Estilo.cilindro(planta, 0.045, 0.55, Color("4f9e4f"), Vector3(0.0, 0.28, 0.0), Vector3.ZERO, 5)
		var fruto := Estilo.esfera(planta, 0.14, Color("e3c15a"), Vector3(0.0, 0.62, 0.0))
		var brilho := Estilo.esfera(planta, 0.10, Color("ffe08a"), Vector3(0.0, 0.95, 0.0))
		brilho.material_override = Cfg.criar_material_brilhante(Color("ffe08a"), 1.6)
		brilho.visible = false
		_canteiros.append({
			"raiz": raiz, "planta": planta, "fruto": fruto, "brilho": brilho,
		})


func _construir_colisao() -> void:
	var colisao := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(4.4, 3.2, 3.6)
	colisao.shape = forma
	colisao.position = Vector3(0.0, 1.6, -2.6)
	add_child(colisao)


func _construir_rotulo() -> void:
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.pixel_size = 0.01
	_rotulo.font_size = 40
	_rotulo.outline_size = 10
	_rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_rotulo.position = Vector3(0.0, 4.4, 0.0)
	_rotulo.text = "Sua base\nE — cuidar da fazenda"
	add_child(_rotulo)
