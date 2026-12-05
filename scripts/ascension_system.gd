# Ascensão (Marco 22).
# No nível 100 o personagem enfrenta o deus NPC da sua raça. Ao vencer, vira
# Deus e o personagem da Fase 1 vira uma estátua com o nick do jogador na
# praça da cidade (seção 4 e 8 do GDD).
# Sem cena e sem UI: o altar e a estátua vivem em ascension_altar.gd e
# ascension_statue.gd; o painel e o combate ficam no main.gd e no combat.gd.
extends RefCounted

const ARQUIVO_DADOS := "res://data/deuses.json"
const CENA_RETORNO := "res://scenes/Main.tscn"
const NIVEL_ASCENSAO := 100

static var _cache: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/deuses.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("Os dados dos deuses contêm JSON inválido.")
	return _cache


static func deuses(dados: Dictionary) -> Array:
	var lista: Array = dados.get("deuses", [])
	return lista


static func deus_da_raca(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var dados_deuses := dados if not dados.is_empty() else carregar_dados()
	var raca_id := str(personagem.get("raca_id", ""))
	for entrada in deuses(dados_deuses):
		if entrada is Dictionary and str(entrada.get("raca_id", "")) == raca_id:
			return entrada
	return {}


# Garante o estado da ascensão em qualquer save, inclusive nos anteriores.
static func normalizar_personagem(personagem: Dictionary) -> void:
	if personagem.is_empty():
		return
	var bruto: Variant = personagem.get("ascensao", {})
	var estado: Dictionary = bruto.duplicate(true) if bruto is Dictionary else {}
	estado["concluida"] = bool(estado.get("concluida", false))
	estado["raca_id"] = str(estado.get("raca_id", personagem.get("raca_id", "")))
	estado["deus"] = str(estado.get("deus", ""))
	estado["em"] = int(estado.get("em", 0))
	# Nível do deus (Marco 25): começa em 1 e escala os poderes climáticos.
	# A árvore dos deuses (Marco 25A) será responsável por evoluí-lo.
	estado["nivel_deus"] = maxi(1, int(estado.get("nivel_deus", 1)))
	personagem["ascensao"] = estado
	if bool(estado["concluida"]):
		personagem["deus"] = true
	else:
		personagem["deus"] = bool(personagem.get("deus", false))


static func concluida(personagem: Dictionary) -> bool:
	var bruto: Variant = personagem.get("ascensao", {})
	if not bruto is Dictionary:
		return false
	return bool((bruto as Dictionary).get("concluida", false))


# Nível do deus (Marco 25). Começa em 1; a árvore dos deuses (25A) evolui.
static func nivel_deus(personagem: Dictionary) -> int:
	var bruto: Variant = personagem.get("ascensao", {})
	if bruto is Dictionary:
		return maxi(1, int((bruto as Dictionary).get("nivel_deus", 1)))
	return 1


static func deus_nome(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var bruto: Variant = personagem.get("ascensao", {})
	var estado: Dictionary = bruto if bruto is Dictionary else {}
	var salvo := str(estado.get("deus", ""))
	if not salvo.is_empty():
		return salvo
	var deus := deus_da_raca(personagem, dados)
	return str(deus.get("nome", "Deus"))


# Monta o encontro de combate da Ascensão. O combate consome a meta ao abrir.
static func config_encontro(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var deus := deus_da_raca(personagem, dados)
	if deus.is_empty():
		return {}
	return {
		"nome": str(deus.get("nome", "Deus NPC")),
		"vida": maxi(1, int(deus.get("vida", 6000))),
		"dano": maxi(1, int(deus.get("dano", 140))),
		"recompensa_xp": 0,
		"escala": clampf(float(deus.get("escala", 2.0)), 0.5, 5.0),
		"id": "ascensao_" + str(personagem.get("raca_id", "")),
		"tipo": "ascensao",
		"cena_retorno": CENA_RETORNO,
		"nivel": NIVEL_ASCENSAO,
	}


# Marca a Ascensão como concluída. Chamado pelo combate na vitória.
static func concluir(personagem: Dictionary, nome_deus: String) -> Dictionary:
	if personagem.is_empty():
		return {}
	var bruto: Variant = personagem.get("ascensao", {})
	var estado: Dictionary = bruto.duplicate(true) if bruto is Dictionary else {}
	estado["concluida"] = true
	estado["raca_id"] = str(personagem.get("raca_id", ""))
	estado["deus"] = nome_deus
	estado["em"] = int(Time.get_unix_time_from_system())
	personagem["ascensao"] = estado
	personagem["deus"] = true
	return estado


# Texto curto usado no painel do altar e na ficha.
static func texto_status(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var deus := deus_da_raca(personagem, dados)
	var nome := str(deus.get("nome", "o deus da sua raça"))
	if concluida(personagem):
		return "Ascensão concluída. Você é %s." % deus_nome(personagem, dados)
	var nivel := int(personagem.get("nivel", 1))
	if nivel < NIVEL_ASCENSAO:
		return "Alcance o nível %d para enfrentar %s. Nível atual: %d." % [
			NIVEL_ASCENSAO, nome, nivel
		]
	return "Nível %d. Enfrente %s para virar Deus." % [NIVEL_ASCENSAO, nome]
