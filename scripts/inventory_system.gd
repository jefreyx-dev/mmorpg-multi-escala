extends RefCounted

# Inventário simples em pilhas. Quantidades são salvas como item_id: quantidade.
const ARQUIVO_ITENS := "res://data/itens.json"


static func carregar_catalogo() -> Dictionary:
	var arquivo := FileAccess.open(ARQUIVO_ITENS, FileAccess.READ)
	if arquivo == null:
		push_error("Não foi possível abrir res://data/itens.json")
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if dados is Dictionary:
		return dados
	push_error("O catálogo de itens contém JSON inválido.")
	return {}


static func buscar_item(catalogo: Dictionary, item_id: String) -> Dictionary:
	for item in catalogo.get("itens", []):
		if item is Dictionary and str(item.get("id", "")) == item_id:
			return item
	return {}


static func adicionar_item(personagem: Dictionary, item_id: String, quantidade: int, catalogo: Dictionary) -> bool:
	if quantidade <= 0 or buscar_item(catalogo, item_id).is_empty():
		return false
	var inventario: Dictionary = personagem.get("inventario", {}).duplicate(true)
	inventario[item_id] = maxi(0, int(inventario.get(item_id, 0))) + quantidade
	personagem["inventario"] = inventario
	return true


static func remover_item(personagem: Dictionary, item_id: String, quantidade: int) -> bool:
	if quantidade <= 0:
		return false
	var inventario: Dictionary = personagem.get("inventario", {}).duplicate(true)
	var atual := int(inventario.get(item_id, 0))
	if atual < quantidade:
		return false
	var restante := atual - quantidade
	if restante <= 0:
		inventario.erase(item_id)
	else:
		inventario[item_id] = restante
	personagem["inventario"] = inventario
	return true


static func listar_itens(personagem: Dictionary, catalogo: Dictionary) -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	var inventario: Dictionary = personagem.get("inventario", {})
	for item_id in inventario:
		var item := buscar_item(catalogo, str(item_id))
		var quantidade := int(inventario[item_id])
		if not item.is_empty() and quantidade > 0:
			var linha := item.duplicate(true)
			linha["quantidade"] = quantidade
			resultado.append(linha)
	resultado.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("nome", "")) < str(b.get("nome", "")))
	return resultado
