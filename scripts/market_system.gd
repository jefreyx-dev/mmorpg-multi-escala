# Mercado da cidade (Marco 18).
# Regras puras de compra e venda, sem cena e sem UI. O painel vive no
# main.gd e a prefeitura (city.gd) é quem abre o mercado.
#
# O jogo ainda não tinha moeda. Este marco cria o campo "ouro" no save:
# personagens novos e saves antigos recebem OURO_INICIAL na primeira vez.
# A loja vende poções, equipamentos básicos e ferramentas; a lista de venda
# usa tudo o que estiver na mochila, com preço por raridade.
extends RefCounted

const Inventario = preload("res://scripts/inventory_system.gd")

const OURO_INICIAL := 120
const FRACAO_VENDA := 0.40
# Negociação por Carisma (Marco 16): 1% de desconto por ponto, até 25%.
const DESCONTO_POR_CARISMA := 0.01
const DESCONTO_MAXIMO := 0.25

# Preços fixos do estoque. Itens fora desta lista não são vendidos pela loja,
# mas ainda podem ser vendidos pelo jogador.
const PRECOS_ESTOQUE := {
	"pocao_menor": 25,
	"espada_ferro": 70,
	"armadura_couro": 65,
	"anel_ferro": 45,
	"lamina_prata": 180,
	"cota_malha": 170,
	"amuleto_foco": 160,
	"vara_pesca": 35,
	"picareta": 35,
	"kit_alquimia": 35,
	"lanca_caca": 35,
	"regador_encantado": 35,
	"bolsa_mercador": 35,
	"machado_lenha": 35,
	"cesto_foice": 35,
	"cajado_pastor": 35,
}

const ESTOQUE := [
	"pocao_menor",
	"espada_ferro",
	"armadura_couro",
	"anel_ferro",
	"lamina_prata",
	"cota_malha",
	"amuleto_foco",
	"vara_pesca",
	"picareta",
	"kit_alquimia",
	"lanca_caca",
	"regador_encantado",
	"bolsa_mercador",
	"machado_lenha",
	"cesto_foice",
	"cajado_pastor",
]

# Preço base para vender itens que não estão no estoque da loja.
const PRECO_BASE_RARIDADE := {
	"Comum": 10,
	"Normal": 24,
	"Raro": 60,
	"Superior": 110,
	"Lendário": 220,
	"Supremo": 420,
	"Único": 600,
	"Ferramenta": 35,
}


static func normalizar_ouro(personagem: Dictionary) -> void:
	if personagem.is_empty():
		return
	var valor: Variant = personagem.get("ouro", null)
	if not (valor is int or valor is float):
		personagem["ouro"] = OURO_INICIAL
	else:
		personagem["ouro"] = maxi(0, int(valor))


static func ouro(personagem: Dictionary) -> int:
	normalizar_ouro(personagem)
	return int(personagem.get("ouro", 0))


static func preco_compra(item: Dictionary) -> int:
	var item_id := str(item.get("id", ""))
	if PRECOS_ESTOQUE.has(item_id):
		return int(PRECOS_ESTOQUE[item_id])
	var raridade := str(item.get("raridade", "Comum"))
	return int(PRECO_BASE_RARIDADE.get(raridade, 10))


# Desconto de negociação: 1% por ponto de Carisma, limitado a 25%.
static func desconto_negociacao(personagem: Dictionary) -> float:
	var atributos: Dictionary = personagem.get("atributos", {})
	var carisma := float(atributos.get("carisma", 0.0))
	return clampf(carisma * DESCONTO_POR_CARISMA, 0.0, DESCONTO_MAXIMO)


static func preco_compra_negociado(item: Dictionary, personagem: Dictionary) -> int:
	var desconto := desconto_negociacao(personagem)
	return maxi(1, floori(float(preco_compra(item)) * (1.0 - desconto)))


static func adicionar_ouro(personagem: Dictionary, quantidade: int) -> int:
	normalizar_ouro(personagem)
	personagem["ouro"] = ouro(personagem) + maxi(0, quantidade)
	return int(personagem["ouro"])


static func gastar_ouro(personagem: Dictionary, quantidade: int) -> bool:
	normalizar_ouro(personagem)
	var custo := maxi(0, quantidade)
	if ouro(personagem) < custo:
		return false
	personagem["ouro"] = ouro(personagem) - custo
	return true


static func preco_venda(item: Dictionary) -> int:
	return maxi(1, floori(float(preco_compra(item)) * FRACAO_VENDA))


# Lista do que o mercado vende, já com nome e preço prontos para a UI.
# Com negociar = true, aplica o desconto de Carisma do personagem.
static func estoque(catalogo: Dictionary, personagem: Dictionary = {}, negociar: bool = false) -> Array:
	var resultado: Array = []
	for item_id in ESTOQUE:
		var item := Inventario.buscar_item(catalogo, str(item_id))
		if item.is_empty():
			continue
		var preco := preco_compra(item)
		if negociar:
			preco = preco_compra_negociado(item, personagem)
		resultado.append({
			"item_id": str(item_id),
			"nome": str(item.get("nome", item_id)),
			"preco": preco,
			"categoria": str(item.get("categoria", "")),
			"raridade": str(item.get("raridade", "")),
			"descricao": str(item.get("descricao", "")),
		})
	return resultado


static func vende_item(item_id: String) -> bool:
	return ESTOQUE.has(item_id)


# Compra uma unidade. Devolve { ok, texto, ouro, preco, item_id }.
# Com negociar = true, aplica o desconto de Carisma (Marco 16).
static func comprar(personagem: Dictionary, item_id: String, catalogo: Dictionary, quantidade: int = 1, negociar: bool = false) -> Dictionary:
	normalizar_ouro(personagem)
	var qtd := maxi(1, quantidade)
	var item := Inventario.buscar_item(catalogo, item_id)
	if item.is_empty() or not vende_item(item_id):
		return {
			"ok": false, "texto": "O mercado não vende esse item.", "ouro": ouro(personagem),
			"preco": 0, "item_id": item_id,
		}
	var preco_unitario := preco_compra(item)
	if negociar:
		preco_unitario = preco_compra_negociado(item, personagem)
	var preco_total := preco_unitario * qtd
	if ouro(personagem) < preco_total:
		return {
			"ok": false, "texto": "Ouro insuficiente. Você tem %d e precisa de %d." % [ouro(personagem), preco_total],
			"ouro": ouro(personagem), "preco": preco_total, "item_id": item_id,
		}
	if not Inventario.adicionar_item(personagem, item_id, qtd, catalogo):
		return {
			"ok": false, "texto": "Não foi possível guardar o item.", "ouro": ouro(personagem),
			"preco": preco_total, "item_id": item_id,
		}
	personagem["ouro"] = ouro(personagem) - preco_total
	return {
		"ok": true,
		"texto": "Comprou %d× %s por %d de ouro." % [qtd, str(item.get("nome", item_id)), preco_total],
		"ouro": int(personagem["ouro"]), "preco": preco_total, "item_id": item_id,
	}


# Vende uma unidade da mochila. Devolve { ok, texto, ouro, preco, item_id }.
static func vender(personagem: Dictionary, item_id: String, catalogo: Dictionary, quantidade: int = 1) -> Dictionary:
	normalizar_ouro(personagem)
	var qtd := maxi(1, quantidade)
	var item := Inventario.buscar_item(catalogo, item_id)
	if item.is_empty():
		return {
			"ok": false, "texto": "Item desconhecido.", "ouro": ouro(personagem),
			"preco": 0, "item_id": item_id,
		}
	var inventario: Dictionary = personagem.get("inventario", {})
	if int(inventario.get(item_id, 0)) < qtd:
		return {
			"ok": false, "texto": "Você não tem %d× %s para vender." % [qtd, str(item.get("nome", item_id))],
			"ouro": ouro(personagem), "preco": 0, "item_id": item_id,
		}
	if not Inventario.remover_item(personagem, item_id, qtd):
		return {
			"ok": false, "texto": "Não foi possível retirar o item da mochila.", "ouro": ouro(personagem),
			"preco": 0, "item_id": item_id,
		}
	var preco_total := preco_venda(item) * qtd
	personagem["ouro"] = ouro(personagem) + preco_total
	return {
		"ok": true,
		"texto": "Vendeu %d× %s por %d de ouro." % [qtd, str(item.get("nome", item_id)), preco_total],
		"ouro": int(personagem["ouro"]), "preco": preco_total, "item_id": item_id,
	}


static func texto_ouro(personagem: Dictionary) -> String:
	return "Ouro: %d" % ouro(personagem)
