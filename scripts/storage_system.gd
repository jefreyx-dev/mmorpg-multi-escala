# Marco 34: baús, peso e logística.
#
# Os baús são dicionários item_id -> quantidade no save. Guardar/retirar é
# transacional: primeiro validamos capacidade e posse, depois mexemos na
# mochila, por último no baú. Assim uma falha nunca duplica item.
extends RefCounted

const Inventario = preload("res://scripts/inventory_system.gd")
const ARQUIVO := "res://data/armazenamento.json"


static func carregar_dados() -> Dictionary:
	if not FileAccess.file_exists(ARQUIVO):
		return {"baus": [], "peso_por_categoria": {}, "peso_padrao": 0.1, "limite_peso": 0}
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.READ)
	if arquivo == null:
		return {"baus": [], "peso_por_categoria": {}, "peso_padrao": 0.1, "limite_peso": 0}
	var bruto = JSON.parse_string(arquivo.get_as_text())
	if not bruto is Dictionary:
		return {"baus": [], "peso_por_categoria": {}, "peso_padrao": 0.1, "limite_peso": 0}
	var dados: Dictionary = bruto
	if not dados.get("baus") is Array:
		dados["baus"] = []
	return dados


static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if dados.is_empty():
		dados = carregar_dados()
	if not personagem.get("armazenamento") is Dictionary:
		personagem["armazenamento"] = {}
	var armazenamento: Dictionary = personagem["armazenamento"]
	if not armazenamento.get("baus") is Dictionary:
		armazenamento["baus"] = {}
	var baus: Dictionary = armazenamento["baus"]
	for definicao in dados.get("baus", []):
		if not definicao is Dictionary:
			continue
		var id := str(definicao.get("id", ""))
		if id.is_empty():
			continue
		if not baus.get(id) is Dictionary:
			baus[id] = {}
	# Preserva o flag opcional de limite de peso; o padrão é desligado.
	if not armazenamento.has("limite_peso_ativo"):
		armazenamento["limite_peso_ativo"] = false
	if not armazenamento.get("caravanas") is Array:
		armazenamento["caravanas"] = []
	personagem["armazenamento"] = armazenamento


static func definicao(dados: Dictionary, bau_id: String) -> Dictionary:
	for entrada in dados.get("baus", []):
		if entrada is Dictionary and str(entrada.get("id", "")) == bau_id:
			return entrada
	return {}


static func itens_bau(personagem: Dictionary, bau_id: String) -> Dictionary:
	normalizar_personagem(personagem)
	var armazenamento: Dictionary = personagem["armazenamento"]
	var baus: Dictionary = armazenamento.get("baus", {})
	return baus.get(bau_id, {}) if baus.get(bau_id) is Dictionary else {}


static func unidades_bau(personagem: Dictionary, bau_id: String) -> int:
	var total := 0
	for item_id in itens_bau(personagem, bau_id):
		total += maxi(0, int(itens_bau(personagem, bau_id)[item_id]))
	return total


static func capacidade(dados: Dictionary, bau_id: String) -> int:
	return int(definicao(dados, bau_id).get("capacidade", 0))


static func aceita_categoria(dados: Dictionary, bau_id: String, item: Dictionary) -> bool:
	var compartimentos: Array = definicao(dados, bau_id).get("compartimentos", [])
	if compartimentos.is_empty():
		return true
	var categoria := str(item.get("categoria", "")).to_lower()
	if categoria == "arma" and str(item.get("raridade", "")) == "Ferramenta":
		categoria = "ferramenta"
	if categoria == "armadura" or categoria == "acessório":
		categoria = categoria.replace("ó", "o")
	if categoria == "acessorio":
		categoria = "acessorio"
	return compartimentos.has(categoria)


static func guardar(personagem: Dictionary, bau_id: String, item_id: String, quantidade: int,
		catalogo: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if quantidade <= 0:
		return {"ok": false, "texto": "Quantidade inválida."}
	var item := Inventario.buscar_item(catalogo, item_id)
	if item.is_empty():
		return {"ok": false, "texto": "Item desconhecido."}
	var definicao_bau := definicao(dados, bau_id)
	if definicao_bau.is_empty():
		return {"ok": false, "texto": "Baú desconhecido."}
	if not aceita_categoria(dados, bau_id, item):
		return {"ok": false, "texto": "Este compartimento não aceita %s." % str(item.get("categoria", "esse item")).to_lower()}
	if int(personagem.get("inventario", {}).get(item_id, 0)) < quantidade:
		return {"ok": false, "texto": "Você não tem essa quantidade na mochila."}
	var total := unidades_bau(personagem, bau_id) + quantidade
	if total > capacidade(dados, bau_id):
		return {"ok": false, "texto": "O baú está cheio (%d/%d)." % [unidades_bau(personagem, bau_id), capacidade(dados, bau_id)]}
	if not Inventario.remover_item(personagem, item_id, quantidade):
		return {"ok": false, "texto": "Não foi possível remover da mochila."}
	var armazenamento: Dictionary = personagem["armazenamento"]
	var baus: Dictionary = armazenamento["baus"]
	var itens: Dictionary = baus.get(bau_id, {}).duplicate(true)
	itens[item_id] = int(itens.get(item_id, 0)) + quantidade
	baus[bau_id] = itens
	armazenamento["baus"] = baus
	personagem["armazenamento"] = armazenamento
	return {"ok": true, "texto": "Guardado: %d× %s em %s." % [quantidade, str(item.get("nome", item_id)), str(definicao_bau.get("nome", bau_id))]}


static func retirar(personagem: Dictionary, bau_id: String, item_id: String, quantidade: int,
		catalogo: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if quantidade <= 0:
		return {"ok": false, "texto": "Quantidade inválida."}
	var item := Inventario.buscar_item(catalogo, item_id)
	if item.is_empty():
		return {"ok": false, "texto": "Item desconhecido."}
	var itens := itens_bau(personagem, bau_id)
	if int(itens.get(item_id, 0)) < quantidade:
		return {"ok": false, "texto": "O baú não tem essa quantidade."}
	if not Inventario.adicionar_item(personagem, item_id, quantidade, catalogo):
		return {"ok": false, "texto": "Não foi possível adicionar à mochila."}
	var armazenamento: Dictionary = personagem["armazenamento"]
	var baus: Dictionary = armazenamento["baus"]
	var copia: Dictionary = baus.get(bau_id, {}).duplicate(true)
	var restante := int(copia.get(item_id, 0)) - quantidade
	if restante <= 0:
		copia.erase(item_id)
	else:
		copia[item_id] = restante
	baus[bau_id] = copia
	armazenamento["baus"] = baus
	personagem["armazenamento"] = armazenamento
	return {"ok": true, "texto": "Retirado: %d× %s de %s." % [quantidade, str(item.get("nome", item_id)), bau_id]}


static func transferir(personagem: Dictionary, origem: String, destino: String, item_id: String,
		quantidade: int, catalogo: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var saida := retirar(personagem, origem, item_id, quantidade, catalogo, dados)
	if not bool(saida.get("ok", false)):
		return saida
	var entrada := guardar(personagem, destino, item_id, quantidade, catalogo, dados)
	if not bool(entrada.get("ok", false)):
		# Desfaz a retirada para não perder o item entre baús.
		guardar(personagem, origem, item_id, quantidade, catalogo, dados)
		return entrada
	return {"ok": true, "texto": "Transferido: %d× %s." % [quantidade, item_id]}


static func peso_item(item: Dictionary, dados: Dictionary) -> float:
	var categoria := str(item.get("categoria", "")).to_lower()
	if str(item.get("raridade", "")) == "Ferramenta":
		categoria = "ferramenta"
	var mapa: Dictionary = dados.get("peso_por_categoria", {})
	return float(mapa.get(categoria, dados.get("peso_padrao", 0.1)))


static func peso_mochila(personagem: Dictionary, catalogo: Dictionary, dados: Dictionary = {}) -> float:
	if dados.is_empty():
		dados = carregar_dados()
	var total := 0.0
	var inventario: Dictionary = personagem.get("inventario", {})
	for item_id in inventario:
		var item := Inventario.buscar_item(catalogo, str(item_id))
		if item.is_empty():
			continue
		total += peso_item(item, dados) * float(maxi(0, int(inventario[item_id])))
	return snappedf(total, 0.1)


static func texto_painel(personagem: Dictionary, catalogo: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var linhas: PackedStringArray = []
	for definicao_bau in dados.get("baus", []):
		if not definicao_bau is Dictionary:
			continue
		var id := str(definicao_bau.get("id", ""))
		var itens := itens_bau(personagem, id)
		var nomes: PackedStringArray = []
		for item_id in itens:
			var item := Inventario.buscar_item(catalogo, str(item_id))
			if not item.is_empty():
				nomes.append("%d× %s" % [int(itens[item_id]), str(item.get("nome", item_id))])
		var texto := "%s (%d/%d)" % [str(definicao_bau.get("nome", id)), unidades_bau(personagem, id), capacidade(dados, id)]
		if not nomes.is_empty():
			texto += ": " + ", ".join(nomes)
		linhas.append(texto)
	linhas.append("Peso da mochila: %s" % str(peso_mochila(personagem, catalogo, dados)))
	return "\n".join(linhas)
