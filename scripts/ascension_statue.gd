# Estátua da Ascensão (Marco 22).
# Quando o personagem vira Deus, a Fase 1 vira uma estátua com o nick do
# jogador na praça da cidade (seção 4 do GDD). A estátua é recriada do save
# a cada entrada no mundo; não guarda estado próprio.
extends Node3D

const Estilo = preload("res://scripts/visual_style.gd")

var nome_jogador := "Herói"
var nome_raca := ""
var nome_deus := ""

var _rotulo: Label3D
var _brilho: Node3D


func configurar(nome: String, raca: String, deus: String) -> void:
	nome_jogador = nome if not nome.strip_edges().is_empty() else "Herói"
	nome_raca = raca
	nome_deus = deus


func _ready() -> void:
	_construir_visual()
	_construir_rotulo()


func _process(delta: float) -> void:
	if _brilho != null:
		_brilho.rotation.y += delta * 0.4


func definir_rotulo_visivel(visivel: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = visivel


func _construir_visual() -> void:
	# Pedestal de pedra com placa de bronze.
	Estilo.cilindro(self, 1.25, 0.20, Color("8d8d95"), Vector3(0.0, 0.10, 0.0), Vector3.ZERO, 12)
	Estilo.cilindro(self, 0.95, 0.30, Color("6b6b73"), Vector3(0.0, 0.35, 0.0), Vector3.ZERO, 12)
	Estilo.cilindro(self, 0.78, 0.10, Color("c9a44a"), Vector3(0.0, 0.55, 0.0), Vector3.ZERO, 12)

	# Figura de bronze: corpo, cabeça, braços, capa e espada.
	var bronze := Color("c9a44a")
	var bronze_escuro := Color("9a7a2a")
	Estilo.cilindro(self, 0.34, 1.15, bronze, Vector3(0.0, 1.17, 0.0), Vector3.ZERO, 8)
	Estilo.esfera(self, 0.28, bronze, Vector3(0.0, 1.92, 0.0), 10, 6)
	Estilo.cilindro(self, 0.10, 0.85, bronze_escuro, Vector3(-0.40, 1.35, 0.0), Vector3(0.0, 0.0, deg_to_rad(18.0)), 6)
	Estilo.cilindro(self, 0.10, 0.85, bronze_escuro, Vector3(0.40, 1.35, 0.0), Vector3(0.0, 0.0, deg_to_rad(-18.0)), 6)
	Estilo.caixa(self, Vector3(0.62, 0.95, 0.10), bronze_escuro, Vector3(0.0, 1.20, -0.28))
	Estilo.caixa(self, Vector3(0.10, 1.15, 0.10), Color("e8e0c8"), Vector3(0.46, 1.35, 0.18))
	Estilo.caixa(self, Vector3(0.34, 0.08, 0.10), Color("e8e0c8"), Vector3(0.46, 1.85, 0.18))

	# Coroa e brilho divino.
	Estilo.cilindro(self, 0.20, 0.08, Color("ffd23f"), Vector3(0.0, 2.18, 0.0), Vector3.ZERO, 8)
	_brilho = Node3D.new()
	_brilho.position = Vector3(0.0, 2.45, 0.0)
	add_child(_brilho)
	for i in 4:
		var angulo := TAU * float(i) / 4.0
		Estilo.esfera(
			_brilho, 0.07, Color("ffe08a"),
			Vector3(cos(angulo) * 0.34, 0.0, sin(angulo) * 0.34)
		)
	Estilo.esfera(_brilho, 0.10, Color("fff6d0"), Vector3.ZERO)

	# Placa com o nick na frente do pedestal.
	Estilo.caixa(self, Vector3(1.0, 0.34, 0.08), Color("3a2a20"), Vector3(0.0, 0.72, 0.80))


func _construir_rotulo() -> void:
	var texto := "%s\nDeus" % nome_jogador
	if not nome_deus.strip_edges().is_empty():
		texto = "%s\n%s" % [nome_jogador, nome_deus]
	if not nome_raca.strip_edges().is_empty():
		texto += "\nAscensão dos %s" % nome_raca
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.pixel_size = 0.01
	_rotulo.font_size = 40
	_rotulo.outline_size = 10
	_rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_rotulo.position = Vector3(0.0, 3.2, 0.0)
	_rotulo.text = texto
	add_child(_rotulo)
