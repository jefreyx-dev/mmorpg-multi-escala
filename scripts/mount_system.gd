# Estábulo e montaria (Marco 20).
# Regras puras de compra, ativação e velocidade das montarias. O painel
# vive no main.gd e a montaria visual vive no player.gd.
extends RefCounted

const ARQUIVO_DADOS := "res://data/montarias.json"
const Mercado = preload("res://scripts/market_system.gd")

static var _cache: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/montarias.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("data/montarias.json inválido")
	return _cache


static func obter_montaria(dados: Dictionary, montaria_id: String) -> Dictionary:
	for entrada in dados.get("montarias", []):
		if entrada is Dictionary and str(entrada.get("id", "")) == montaria_id:
			return entrada
	return {}


static func normalizar_personagem(personagem: Dictionary) -> void:
	if personagem.is_empty():
		return
	var montarias: Dictionary = personagem.get("montarias", {}) if personagem.get("montarias") is Dictionary else {}
	var limpas := {}
	for chave in montarias.keys():
		if bool(montarias[chave]):
			limpas[str(chave)] = true
	personagem["montarias"] = limpas
	var ativa := str(personagem.get("montaria_ativa", ""))
	if not ativa.is_empty() and not limpas.has(ativa):
		ativa = ""
	personagem["montaria_ativa"] = ativa


static func possui(personagem: Dictionary, montaria_id: String) -> bool:
	var montarias: Variant = personagem.get("montarias", {})
	if not montarias is Dictionary:
		return false
	return bool(montarias.get(montaria_id, false))


static func ativa(personagem: Dictionary) -> String:
	return str(personagem.get("montaria_ativa", ""))


static func definir_ativa(personagem: Dictionary, montaria_id: String, dados: Dictionary) -> Dictionary:
	normalizar_personagem(personagem)
	if montaria_id.is_empty():
		personagem["montaria_ativa"] = ""
		return {"ok": true, "texto": "Nenhuma montaria ativa.", "ativa": ""}
	if obter_montaria(dados, montaria_id).is_empty():
		return {"ok": false, "texto": "Montaria desconhecida.", "ativa": ativa(personagem)}
	if not possui(personagem, montaria_id):
		return {"ok": false, "texto": "Você ainda não comprou essa montaria.", "ativa": ativa(personagem)}
	personagem["montaria_ativa"] = montaria_id
	var nome := str(obter_montaria(dados, montaria_id).get("nome", montaria_id))
	return {"ok": true, "texto": "%s agora é a sua montaria ativa." % nome, "ativa": montaria_id}


# Compra uma montaria com o ouro do personagem. A primeira comprada já
# vira a ativa para o jogador poder montar na hora.
static func comprar(personagem: Dictionary, montaria_id: String, dados: Dictionary) -> Dictionary:
	normalizar_personagem(personagem)
	var montaria := obter_montaria(dados, montaria_id)
	if montaria.is_empty():
		return {"ok": false, "texto": "O estábulo não vende essa montaria.", "ouro": Mercado.ouro(personagem)}
	if possui(personagem, montaria_id):
		return {"ok": false, "texto": "Você já tem essa montaria.", "ouro": Mercado.ouro(personagem)}
	var preco := int(montaria.get("preco", 0))
	var saldo := Mercado.ouro(personagem)
	if saldo < preco:
		return {
			"ok": false,
			"texto": "Ouro insuficiente. Você tem %d e a montaria custa %d." % [saldo, preco],
			"ouro": saldo,
		}
	personagem["ouro"] = saldo - preco
	var montarias: Dictionary = (personagem.get("montarias", {}) as Dictionary).duplicate(true)
	montarias[montaria_id] = true
	personagem["montarias"] = montarias
	if ativa(personagem).is_empty():
		personagem["montaria_ativa"] = montaria_id
	return {
		"ok": true,
		"texto": "Comprou %s por %d de ouro." % [str(montaria.get("nome", montaria_id)), preco],
		"ouro": int(personagem["ouro"]),
		"montaria_id": montaria_id,
	}


static func multiplicador_velocidade(personagem: Dictionary, dados: Dictionary) -> float:
	var montaria := obter_montaria(dados, ativa(personagem))
	if montaria.is_empty():
		return 1.0
	return maxf(1.0, float(montaria.get("velocidade", 1.0)))


static func cor_ativa(personagem: Dictionary, dados: Dictionary) -> Color:
	var montaria := obter_montaria(dados, ativa(personagem))
	return Color(str(montaria.get("cor", "8a5a33")))


static func nome_ativa(personagem: Dictionary, dados: Dictionary) -> String:
	var montaria := obter_montaria(dados, ativa(personagem))
	return str(montaria.get("nome", ""))


static func texto_hud(personagem: Dictionary, dados: Dictionary) -> String:
	var nome := nome_ativa(personagem, dados)
	if nome.is_empty():
		return "Montaria: nenhuma — visite o estábulo"
	return "Montaria: %s (×%.2f) — M para montar" % [nome, multiplicador_velocidade(personagem, dados)]
