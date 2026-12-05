# Equipamentos e raridades (Marco 13).
# Slots: arma, armadura e acessório. O item equipado sai do inventário e volta
# para ele ao ser desequipado, então nada é duplicado.
extends RefCounted

const Inventario = preload("res://scripts/inventory_system.gd")

const SLOTS := ["arma", "armadura", "acessorio"]
const NOMES_SLOTS := {"arma": "Arma", "armadura": "Armadura", "acessorio": "Acessório"}
# Do mais fraco ao mais forte (usado em cor e ordenação).
const ORDEM_RARIDADE := ["Comum", "Normal", "Raro", "Único", "Superior", "Lendário", "Supremo"]
# GDD 13.1: a ferramenta de profissão conta como arma improvisada de +2.
const DANO_FERRAMENTA := 2.0

static var _cache_catalogo: Dictionary = {}


static func carregar_catalogo() -> Dictionary:
	if _cache_catalogo.is_empty():
		_cache_catalogo = Inventario.carregar_catalogo()
	return _cache_catalogo


static func buscar(catalogo: Dictionary, item_id: String) -> Dictionary:
	return Inventario.buscar_item(catalogo, item_id)


static func eh_equipavel(item: Dictionary) -> bool:
	return item.has("slot")


# Garante o dicionário de equipamento no personagem.
static func equipamento(personagem: Dictionary) -> Dictionary:
	if not personagem.has("equipamento") or not personagem["equipamento"] is Dictionary:
		personagem["equipamento"] = {"arma": "", "armadura": "", "acessorio": ""}
	var equipamento_atual: Dictionary = personagem["equipamento"]
	for slot in SLOTS:
		if not equipamento_atual.has(slot):
			equipamento_atual[slot] = ""
	return equipamento_atual


static func item_equipado(personagem: Dictionary, slot: String, catalogo: Dictionary) -> Dictionary:
	var id := str(equipamento(personagem).get(slot, ""))
	if id.is_empty():
		return {}
	return buscar(catalogo, id)


# Equipa um item do inventário. Devolve "" em caso de sucesso ou a mensagem de erro.
static func equipar(personagem: Dictionary, item_id: String, catalogo: Dictionary) -> String:
	var item := buscar(catalogo, item_id)
	if item.is_empty() or not eh_equipavel(item):
		return "Este item não pode ser equipado."
	if int(personagem.get("nivel", 1)) < int(item.get("requisito_nivel", 1)):
		return "Precisa de nível %d para equipar." % int(item.get("requisito_nivel", 1))
	if int(personagem.get("inventario", {}).get(item_id, 0)) < 1:
		return "O item não está na mochila."

	var slot := str(item.get("slot", ""))
	if not SLOTS.has(slot):
		return "Slot de equipamento inválido."

	var equipamento_atual := equipamento(personagem)
	var anterior := str(equipamento_atual.get(slot, ""))
	if not anterior.is_empty():
		# Devolve o item anterior para a mochila antes de trocar.
		if not Inventario.adicionar_item(personagem, anterior, 1, catalogo):
			return "Não foi possível devolver o item anterior à mochila."
	if not Inventario.remover_item(personagem, item_id, 1):
		return "Não foi possível remover o item da mochila."
	equipamento_atual[slot] = item_id
	personagem["equipamento"] = equipamento_atual
	return ""


static func desequipar(personagem: Dictionary, slot: String, catalogo: Dictionary) -> bool:
	var equipamento_atual := equipamento(personagem)
	var item_id := str(equipamento_atual.get(slot, ""))
	if item_id.is_empty():
		return false
	if not Inventario.adicionar_item(personagem, item_id, 1, catalogo):
		return false
	equipamento_atual[slot] = ""
	personagem["equipamento"] = equipamento_atual
	return true


# Soma de dano, defesa e atributos de todos os itens equipados.
static func bonus_total(personagem: Dictionary, catalogo: Dictionary) -> Dictionary:
	var bonus := {
		"dano_corpo": 0.0,
		"dano_distancia": 0.0,
		"dano_magico": 0.0,
		"defesa": 0.0,
		"atributos": {}
	}
	for slot in SLOTS:
		var item := item_equipado(personagem, slot, catalogo)
		if item.is_empty():
			continue
		# Ferramenta equipada no slot de arma: arma improvisada de +2 fixo,
		# sem raridade de combate e sem habilidades (GDD 13.1). O dano do
		# próprio item é ignorado para não contar o +2 duas vezes.
		if slot == "arma" and str(item.get("raridade", "")) == "Ferramenta":
			bonus["dano_corpo"] += DANO_FERRAMENTA
		else:
			var dano := float(item.get("dano", 0.0))
			match str(item.get("tipo_arma", "corpo")):
				"distancia":
					bonus["dano_distancia"] += dano
				"magia":
					bonus["dano_magico"] += dano
				_:
					bonus["dano_corpo"] += dano
		bonus["defesa"] += float(item.get("defesa", 0.0))
		var atributos: Dictionary = item.get("bonus_atributos", {})
		for atributo in atributos:
			bonus["atributos"][atributo] = float(bonus["atributos"].get(atributo, 0.0)) + float(atributos[atributo])
	return bonus


# Habilidades vindas de itens equipados (só únicos, lendários e supremos têm).
static func habilidades_equipamento(personagem: Dictionary, catalogo: Dictionary) -> Array:
	var lista: Array = []
	for slot in SLOTS:
		var item := item_equipado(personagem, slot, catalogo)
		for habilidade in item.get("habilidades", []):
			if habilidade is Dictionary and bool(habilidade.get("em_combate", false)):
				lista.append({"habilidade": habilidade, "tipo": "equipamento", "classe": {}})
	return lista


static func ferramenta_da_raca(raca_id: String, catalogo: Dictionary) -> Dictionary:
	for item in catalogo.get("itens", []):
		if item is Dictionary and str(item.get("ferramenta_de", "")) == raca_id:
			return item
	return {}


# Entrega e já equipa a ferramenta da profissão principal da raça (uma vez só).
static func garantir_ferramenta_inicial(personagem: Dictionary, catalogo: Dictionary) -> bool:
	if bool(personagem.get("ferramenta_inicial_entregue", false)):
		return false
	var ferramenta := ferramenta_da_raca(str(personagem.get("raca_id", "")), catalogo)
	if ferramenta.is_empty():
		return false
	var equipamento_atual := equipamento(personagem)
	if str(equipamento_atual.get("arma", "")).is_empty():
		equipamento_atual["arma"] = str(ferramenta.get("id", ""))
		personagem["equipamento"] = equipamento_atual
	else:
		Inventario.adicionar_item(personagem, str(ferramenta.get("id", "")), 1, catalogo)
	personagem["ferramenta_inicial_entregue"] = true
	return true


static func cor_raridade(raridade: String) -> Color:
	match raridade:
		"Comum":
			return Color("b8b8b8")
		"Normal":
			return Color("f0f0f0")
		"Raro":
			return Color("5aa9ff")
		"Único":
			return Color("c07cff")
		"Superior":
			return Color("ff9f43")
		"Lendário":
			return Color("ffd23f")
		"Supremo":
			return Color("ff5c5c")
	return Color("c9c9c9")
