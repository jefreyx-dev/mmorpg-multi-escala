# Marco 32: equipamento visível no modelo.
#
# O pacote Quaternius não traz armas/anéis no corpo, então montamos as peças
# com malhas procedurais presas aos ossos hand_r, hand_l e spine_03. A cor
# segue a raridade do item; nada aqui depende de arte externa, então o jogo
# continua funcionando se os SVGs/GLBs de arma faltarem.
extends RefCounted

const Equipamento = preload("res://scripts/equipment_system.gd")

const PREFIXO := "EquipVisual_"
const OSSO_ARMA := "hand_r"
const OSSO_ESCUDO := "hand_l"
const OSSO_TORSO := "spine_03"

# Cores das peças por raridade. O metal base muda de tom, mas o contraste
# continua legível no cel-shading.
const COR_METAL := {
	"Comum": Color("9a9a9a"),
	"Normal": Color("c7c9cf"),
	"Raro": Color("6fb7ff"),
	"Único": Color("c58cff"),
	"Superior": Color("ffd25e"),
	"Lendário": Color("ff9b4a"),
	"Supremo": Color("ff5f8f"),
	"Ferramenta": Color("b0895a"),
}


static func aplicar(visual: Node3D, personagem: Dictionary, catalogo: Dictionary) -> Dictionary:
	if visual == null:
		return {}
	var esqueleto := visual.find_child("Skeleton3D", true, false) as Skeleton3D
	if esqueleto == null:
		return {}
	_limpar(esqueleto)
	var equipamento := Equipamento.equipamento(personagem)
	var arma := Equipamento.item_equipado(personagem, "arma", catalogo)
	var armadura := Equipamento.item_equipado(personagem, "armadura", catalogo)
	var acessorio := Equipamento.item_equipado(personagem, "acessorio", catalogo)
	var resultado := {
		"arma": "", "arma_id": "", "escudo": false,
		"armadura": false, "acessorio": false,
	}
	if not arma.is_empty():
		var tipo := tipo_visual_arma(arma)
		var cor := cor_item(arma)
		_montar_arma(esqueleto, tipo, cor, arma)
		resultado["arma"] = tipo
		resultado["arma_id"] = str(arma.get("id", ""))
		# Armas mágicas de duas mãos ganham um selo na mão esquerda em vez de escudo.
		if tipo == "cajado" or tipo == "machado":
			_montar_escudo(esqueleto, cor, "selo")
			resultado["escudo"] = true
	if not armadura.is_empty():
		_montar_armadura(esqueleto, cor_item(armadura), str(armadura.get("raridade", "")))
		resultado["armadura"] = true
	if not acessorio.is_empty():
		_montar_acessorio(esqueleto, cor_item(acessorio))
		resultado["acessorio"] = true
	resultado["slot_arma"] = str(equipamento.get("arma", ""))
	return resultado


# O catálogo atual usa tipo_arma "corpo"/"magia" para tudo. O formato visual
# vem do nome/id, que é o que o jogador enxerga.
static func tipo_visual_arma(item: Dictionary) -> String:
	var chave := (str(item.get("id", "")) + " " + str(item.get("nome", ""))).to_lower()
	if chave.contains("machado") or chave.contains("clava"):
		return "machado"
	if chave.contains("cetro") or chave.contains("cajado") or chave.contains("regador"):
		return "cajado"
	if chave.contains("arco") or chave.contains("besta"):
		return "arco"
	if chave.contains("adaga") or chave.contains("faca"):
		return "adaga"
	if chave.contains("picareta") or chave.contains("foice") or chave.contains("vara"):
		return "ferramenta"
	return "espada"


static func cor_item(item: Dictionary) -> Color:
	var raridade := str(item.get("raridade", "Comum"))
	return COR_METAL.get(raridade, Color("9a9a9a")) as Color


static func _limpar(esqueleto: Skeleton3D) -> void:
	for filho in esqueleto.get_children():
		if str(filho.name).begins_with(PREFIXO):
			esqueleto.remove_child(filho)
			filho.queue_free()


static func _osso(esqueleto: Skeleton3D, nome: String) -> BoneAttachment3D:
	var presilha := BoneAttachment3D.new()
	presilha.name = PREFIXO + nome + "_" + str(Time.get_ticks_usec())
	presilha.bone_name = nome
	esqueleto.add_child(presilha)
	return presilha


static func _material(cor: Color, metalico: float = 0.45) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.metallic = metalico
	material.roughness = 0.45
	return material


static func _caixa(pai: Node3D, tamanho: Vector3, cor: Color, posicao: Vector3,
		rotacao: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	var malha := BoxMesh.new()
	malha.size = tamanho
	no.mesh = malha
	no.material_override = _material(cor)
	no.position = posicao
	no.rotation_degrees = rotacao
	pai.add_child(no)
	return no


static func _cilindro(pai: Node3D, raio: float, altura: float, cor: Color,
		posicao: Vector3, rotacao: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	var malha := CylinderMesh.new()
	malha.top_radius = raio
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = 8
	no.mesh = malha
	no.material_override = _material(cor)
	no.position = posicao
	no.rotation_degrees = rotacao
	pai.add_child(no)
	return no


static func _montar_arma(esqueleto: Skeleton3D, tipo: String, cor: Color, item: Dictionary) -> void:
	var presilha := _osso(esqueleto, OSSO_ARMA)
	var suporte := Node3D.new()
	suporte.name = PREFIXO + "arma"
	# A mão do Quaternius aponta para baixo; giramos o suporte para a lâmina
	# ficar para frente, longe do corpo.
	suporte.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	presilha.add_child(suporte)
	var metal := cor
	var cabo := Color("3a2a1c")
	match tipo:
		"machado":
			_cilindro(suporte, 0.035, 1.05, cabo, Vector3(0.0, 0.5, 0.0))
			_caixa(suporte, Vector3(0.34, 0.34, 0.07), metal, Vector3(0.16, 0.98, 0.0))
			_caixa(suporte, Vector3(0.1, 0.42, 0.06), metal, Vector3(0.26, 0.98, 0.0), Vector3(0.0, 0.0, -22.0))
		"cajado":
			_cilindro(suporte, 0.026, 1.55, cabo, Vector3(0.0, 0.62, 0.0))
			var gema := MeshInstance3D.new()
			var esfera := SphereMesh.new()
			esfera.radius = 0.11
			esfera.height = 0.22
			esfera.radial_segments = 10
			esfera.rings = 6
			gema.mesh = esfera
			gema.material_override = _material(metal, 0.2)
			gema.position = Vector3(0.0, 1.43, 0.0)
			suporte.add_child(gema)
		"arco":
			_caixa(suporte, Vector3(0.05, 0.95, 0.05), cabo, Vector3(0.0, 0.52, 0.0))
			_caixa(suporte, Vector3(0.04, 0.55, 0.04), metal, Vector3(-0.08, 0.82, 0.0), Vector3(0.0, 0.0, 28.0))
			_caixa(suporte, Vector3(0.04, 0.55, 0.04), metal, Vector3(0.08, 0.82, 0.0), Vector3(0.0, 0.0, -28.0))
			_caixa(suporte, Vector3(0.008, 1.0, 0.008), Color("e8e2cf"), Vector3(0.0, 0.82, 0.0))
		"adaga":
			_caixa(suporte, Vector3(0.03, 0.34, 0.06), metal, Vector3(0.0, 0.3, 0.0))
			_caixa(suporte, Vector3(0.14, 0.035, 0.07), cabo, Vector3(0.0, 0.11, 0.0))
			_cilindro(suporte, 0.022, 0.16, cabo, Vector3(0.0, 0.02, 0.0))
		"ferramenta":
			_cilindro(suporte, 0.03, 0.9, cabo, Vector3(0.0, 0.42, 0.0))
			_caixa(suporte, Vector3(0.28, 0.07, 0.05), metal, Vector3(0.13, 0.86, 0.0), Vector3(0.0, 0.0, -18.0))
		_:
			# Espada: cabo, guarda e lâmina.
			_cilindro(suporte, 0.025, 0.2, cabo, Vector3(0.0, 0.03, 0.0))
			_caixa(suporte, Vector3(0.22, 0.04, 0.06), metal, Vector3(0.0, 0.15, 0.0))
			_caixa(suporte, Vector3(0.055, 0.78, 0.018), metal, Vector3(0.0, 0.56, 0.0))
			_caixa(suporte, Vector3(0.018, 0.1, 0.01), Color("f4f0dd"), Vector3(0.0, 0.99, 0.0))
	# Nome legível para testes e para a UI de depuração.
	suporte.set_meta("tipo_arma", tipo)
	suporte.set_meta("item_id", str(item.get("id", "")))


static func _montar_escudo(esqueleto: Skeleton3D, cor: Color, tipo: String = "escudo") -> void:
	var presilha := _osso(esqueleto, OSSO_ESCUDO)
	var suporte := Node3D.new()
	suporte.name = PREFIXO + "escudo"
	suporte.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	presilha.add_child(suporte)
	if tipo == "selo":
		var anel := MeshInstance3D.new()
		var malha := TorusMesh.new()
		malha.inner_radius = 0.07
		malha.outer_radius = 0.1
		malha.rings = 10
		malha.ring_segments = 8
		anel.mesh = malha
		anel.material_override = _material(cor, 0.2)
		anel.position = Vector3(0.0, 0.18, 0.0)
		anel.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		suporte.add_child(anel)
	else:
		_caixa(suporte, Vector3(0.5, 0.62, 0.06), Color("6b4a2f"), Vector3(0.0, 0.3, 0.0))
		_caixa(suporte, Vector3(0.34, 0.44, 0.03), cor, Vector3(0.0, 0.3, 0.045))
	suporte.set_meta("tipo_arma", tipo)


static func _montar_armadura(esqueleto: Skeleton3D, cor: Color, raridade: String) -> void:
	var presilha := _osso(esqueleto, OSSO_TORSO)
	var suporte := Node3D.new()
	suporte.name = PREFIXO + "armadura"
	presilha.add_child(suporte)
	# Ombreiras e peitoral discreto; não escondem o corpo do Quaternius.
	_caixa(suporte, Vector3(0.2, 0.12, 0.24), cor, Vector3(-0.25, 0.05, 0.0), Vector3(0.0, 0.0, 18.0))
	_caixa(suporte, Vector3(0.2, 0.12, 0.24), cor, Vector3(0.25, 0.05, 0.0), Vector3(0.0, 0.0, -18.0))
	match raridade:
		"Único", "Superior", "Lendário", "Supremo":
			_caixa(suporte, Vector3(0.34, 0.34, 0.06), cor, Vector3(0.0, -0.16, 0.13))
	suporte.set_meta("raridade", raridade)


static func _montar_acessorio(esqueleto: Skeleton3D, cor: Color) -> void:
	var presilha := _osso(esqueleto, OSSO_ARMA)
	var suporte := Node3D.new()
	suporte.name = PREFIXO + "acessorio"
	presilha.add_child(suporte)
	var anel := MeshInstance3D.new()
	var malha := TorusMesh.new()
	malha.inner_radius = 0.028
	malha.outer_radius = 0.042
	malha.rings = 10
	malha.ring_segments = 8
	anel.mesh = malha
	anel.material_override = _material(cor, 0.7)
	anel.position = Vector3(0.0, 0.02, 0.0)
	anel.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	suporte.add_child(anel)


# Contagem usada no teste e na UI para não depender de nomes internos.
static func contar_pecas(visual: Node3D) -> int:
	if visual == null:
		return 0
	var esqueleto := visual.find_child("Skeleton3D", true, false) as Skeleton3D
	if esqueleto == null:
		return 0
	var total := 0
	for filho in esqueleto.get_children():
		if str(filho.name).begins_with(PREFIXO):
			total += 1
	return total
