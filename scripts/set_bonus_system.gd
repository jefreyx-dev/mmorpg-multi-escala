# Marco 33: conjuntos e sinergias de equipamento.
#
# O jogador não ganha bônus por "ter" as peças, e sim por estar com elas
# equipadas. Kit de ferramenta conta as ferramentas equipadas no slot de arma
# ao longo da conta (o jogo só tem um slot, então o conjunto de ferramentas é
# medido pelo conjunto de ferramentas desbloqueadas na mochila/equipamento).
extends RefCounted

const Equipamento = preload("res://scripts/equipment_system.gd")
const ARQUIVO := "res://data/conjuntos.json"


static func carregar_dados() -> Dictionary:
	if not FileAccess.file_exists(ARQUIVO):
		return {"conjuntos": []}
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.READ)
	if arquivo == null:
		return {"conjuntos": []}
	var bruto = JSON.parse_string(arquivo.get_as_text())
	if not bruto is Dictionary:
		return {"conjuntos": []}
	var dados: Dictionary = bruto
	if not dados.get("conjuntos") is Array:
		dados["conjuntos"] = []
	return dados


# Conjuntos não gravam estado: são derivados do equipamento atual. Mantemos a
# função para o main chamar a normalização junto dos outros sistemas.
static func normalizar_personagem(_personagem: Dictionary, _dados: Dictionary = {}) -> void:
	pass


static func _ids_equipados(personagem: Dictionary, catalogo: Dictionary, tipo: String) -> Array:
	var ids: Array = []
	if tipo == "ferramenta":
		# Ferramentas podem estar no slot de arma ou na mochila; o conjunto é
		# uma vitrine de logística, não uma arma de combate.
		var arma := Equipamento.item_equipado(personagem, "arma", catalogo)
		if not arma.is_empty() and str(arma.get("raridade", "")) == "Ferramenta":
			ids.append(str(arma.get("id", "")))
		var inventario: Dictionary = personagem.get("inventario", {}) if personagem.get("inventario") is Dictionary else {}
		for chave in inventario:
			if int(inventario[chave]) <= 0:
				continue
			var item := Equipamento.buscar(catalogo, str(chave))
			if str(item.get("raridade", "")) == "Ferramenta":
				ids.append(str(chave))
	else:
		for slot in Equipamento.SLOTS:
			var item := Equipamento.item_equipado(personagem, slot, catalogo)
			if not item.is_empty():
				ids.append(str(item.get("id", "")))
	return ids


static func ativos(personagem: Dictionary, catalogo: Dictionary, dados: Dictionary = {}) -> Array:
	if dados.is_empty():
		dados = carregar_dados()
	var resultado: Array = []
	for conjunto in dados.get("conjuntos", []):
		if not conjunto is Dictionary:
			continue
		var tipo := str(conjunto.get("tipo", "equipamento"))
		var equipados := _ids_equipados(personagem, catalogo, tipo)
		var pecas: Array = conjunto.get("pecas", [])
		var contagem := 0
		var faltando: Array = []
		for peca in pecas:
			if equipados.has(str(peca)):
				contagem += 1
			else:
				faltando.append(str(peca))
		if contagem <= 0:
			continue
		var bonus_ativos: Array = []
		for bonus in conjunto.get("bonus", []):
			if bonus is Dictionary and contagem >= int(bonus.get("requisitos", 99)):
				bonus_ativos.append(bonus)
		resultado.append({
			"id": str(conjunto.get("id", "")),
			"nome": str(conjunto.get("nome", "")),
			"contagem": contagem,
			"total": pecas.size(),
			"faltando": faltando,
			"bonus_ativos": bonus_ativos,
			"completo": contagem >= pecas.size(),
		})
	return resultado


static func bonus_total(personagem: Dictionary, catalogo: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var total := {
		"defesa": 0.0, "dano_corpo": 0.0, "dano_magico": 0.0,
		"vida_max": 0.0, "coleta": 0.0, "fe": 0.0,
	}
	for conjunto in ativos(personagem, catalogo, dados):
		for bonus in conjunto.get("bonus_ativos", []):
			for chave in total.keys():
				total[chave] = float(total[chave]) + float(bonus.get(chave, 0.0))
	return total


# Texto curto para o detalhe do item: mostra em quais conjuntos o item entra
# e quanto falta para ativar o próximo bônus.
static func texto_item(personagem: Dictionary, item: Dictionary, catalogo: Dictionary,
		dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	var item_id := str(item.get("id", ""))
	var linhas: PackedStringArray = []
	for conjunto in dados.get("conjuntos", []):
		if not conjunto is Dictionary:
			continue
		var pecas: Array = conjunto.get("pecas", [])
		if not pecas.has(item_id):
			continue
		var ativo := {}
		for entrada in ativos(personagem, catalogo, dados):
			if str(entrada.get("id", "")) == str(conjunto.get("id", "")):
				ativo = entrada
				break
		var contagem := int(ativo.get("contagem", 1))
		var proximo := 99
		var texto_proximo := ""
		for bonus in conjunto.get("bonus", []):
			if bonus is Dictionary and int(bonus.get("requisitos", 99)) > contagem and int(bonus.get("requisitos", 99)) < proximo:
				proximo = int(bonus.get("requisitos", 99))
				texto_proximo = str(bonus.get("texto", ""))
		var linha := "Conjunto %s (%d/%d)" % [str(conjunto.get("nome", "")), contagem, pecas.size()]
		if proximo < 99:
			linha += " — próximo em %d peças: %s" % [proximo, texto_proximo]
		else:
			linha += " — completo"
		linhas.append(linha)
	if linhas.is_empty():
		return ""
	return "\n".join(linhas)


static func texto_painel(personagem: Dictionary, catalogo: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	var lista := ativos(personagem, catalogo, dados)
	if lista.is_empty():
		return "Nenhum conjunto de equipamento ativo."
	var linhas: PackedStringArray = []
	for conjunto in lista:
		var linha := "%s (%d/%d)" % [
			str(conjunto.get("nome", "")), int(conjunto.get("contagem", 0)), int(conjunto.get("total", 0))
		]
		for bonus in conjunto.get("bonus_ativos", []):
			linha += "\n  • " + str(bonus.get("texto", ""))
		linhas.append(linha)
	var total := bonus_total(personagem, catalogo, dados)
	var resumo: PackedStringArray = []
	for chave in ["defesa", "dano_corpo", "dano_magico", "vida_max", "coleta", "fe"]:
		var valor := float(total.get(chave, 0.0))
		if not is_zero_approx(valor):
			resumo.append("%s +%s" % [chave.capitalize(), str(snappedf(valor, 0.1))])
	if not resumo.is_empty():
		linhas.append("Total dos conjuntos: " + ", ".join(resumo))
	return "\n".join(linhas)
