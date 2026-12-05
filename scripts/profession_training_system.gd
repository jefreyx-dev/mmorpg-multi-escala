# Treinador de Profissão (Marco 19).
# Regras puras dos níveis de profissão. O treinador da cidade cobra ouro
# para render XP; coletar no mundo também rende XP. Cada nível acima do 1
# dá +5% de coleta e +0,5 ponto percentual de chance de achado raro.
# Sem cena e sem UI: o painel vive no main.gd.
extends RefCounted

const Mercado = preload("res://scripts/market_system.gd")

const NIVEL_MAX := 10
const XP_BASE_COLETA := 12
const BONUS_COLETA_POR_NIVEL := 0.05
const BONUS_ACHADO_POR_NIVEL := 0.005


static func normalizar_personagem(personagem: Dictionary) -> void:
	if personagem.is_empty():
		return
	var niveis: Dictionary = personagem.get("profissoes_nivel", {}) if personagem.get("profissoes_nivel") is Dictionary else {}
	var xps: Dictionary = personagem.get("profissoes_xp", {}) if personagem.get("profissoes_xp") is Dictionary else {}
	var niveis_limpos := {}
	for chave in niveis.keys():
		niveis_limpos[str(chave)] = clampi(int(niveis[chave]), 1, NIVEL_MAX)
	var xps_limpos := {}
	for chave in xps.keys():
		xps_limpos[str(chave)] = maxi(0, int(xps[chave]))
	personagem["profissoes_nivel"] = niveis_limpos
	personagem["profissoes_xp"] = xps_limpos


static func nivel(personagem: Dictionary, prof_id: String) -> int:
	var niveis: Variant = personagem.get("profissoes_nivel", {})
	if not niveis is Dictionary:
		return 1
	return clampi(int(niveis.get(prof_id, 1)), 1, NIVEL_MAX)


static func xp(personagem: Dictionary, prof_id: String) -> int:
	var xps: Variant = personagem.get("profissoes_xp", {})
	if not xps is Dictionary:
		return 0
	return maxi(0, int(xps.get(prof_id, 0)))


# XP necessário para sair do nível informado.
static func xp_para_nivel(nivel_atual: int) -> int:
	if nivel_atual >= NIVEL_MAX:
		return 0
	return 100 + 50 * (clampi(nivel_atual, 1, NIVEL_MAX) - 1)


static func multiplicador_nivel(personagem: Dictionary, prof_id: String) -> float:
	return 1.0 + BONUS_COLETA_POR_NIVEL * float(nivel(personagem, prof_id) - 1)


static func bonus_achado(personagem: Dictionary, prof_id: String) -> float:
	return BONUS_ACHADO_POR_NIVEL * float(nivel(personagem, prof_id) - 1)


# Soma XP e sobe quantos níveis couberem. Devolve o estado final.
static func adicionar_xp(personagem: Dictionary, prof_id: String, quantidade: int) -> Dictionary:
	normalizar_personagem(personagem)
	var nivel_antes := nivel(personagem, prof_id)
	var nivel_atual := nivel_antes
	var xp_atual := xp(personagem, prof_id) + maxi(0, quantidade)
	var niveis_ganhos := 0
	while nivel_atual < NIVEL_MAX:
		var necessario := xp_para_nivel(nivel_atual)
		if xp_atual < necessario:
			break
		xp_atual -= necessario
		nivel_atual += 1
		niveis_ganhos += 1
	if nivel_atual >= NIVEL_MAX:
		xp_atual = 0
	var niveis: Dictionary = (personagem.get("profissoes_nivel", {}) as Dictionary).duplicate(true)
	var xps: Dictionary = (personagem.get("profissoes_xp", {}) as Dictionary).duplicate(true)
	niveis[prof_id] = nivel_atual
	xps[prof_id] = xp_atual
	personagem["profissoes_nivel"] = niveis
	personagem["profissoes_xp"] = xps
	return {
		"profissao": prof_id,
		"nivel_anterior": nivel_antes,
		"nivel": nivel_atual,
		"xp": xp_atual,
		"xp_necessario": xp_para_nivel(nivel_atual),
		"subiu": niveis_ganhos > 0,
		"niveis_ganhos": niveis_ganhos,
	}


static func custo_treino(nivel_atual: int) -> int:
	if nivel_atual >= NIVEL_MAX:
		return 0
	return 25 + 25 * clampi(nivel_atual, 1, NIVEL_MAX)


static func xp_treino(nivel_atual: int) -> int:
	if nivel_atual >= NIVEL_MAX:
		return 0
	return 50 + 25 * clampi(nivel_atual, 1, NIVEL_MAX)


static func _nome_profissao(dados: Dictionary, prof_id: String) -> String:
	for entrada in dados.get("profissoes", []):
		if not entrada is Dictionary:
			continue
		if str(entrada.get("id", "")) == prof_id:
			return str(entrada.get("nome", prof_id))
	return prof_id


# Uma sessão de treino: cobra ouro e rende XP. Devolve o resultado pronto
# para a UI: { ok, texto, ouro, custo, nivel, xp, subiu }.
static func treinar(personagem: Dictionary, prof_id: String, dados: Dictionary) -> Dictionary:
	normalizar_personagem(personagem)
	var nome := _nome_profissao(dados, prof_id)
	var nivel_atual := nivel(personagem, prof_id)
	if nivel_atual >= NIVEL_MAX:
		return {
			"ok": false, "texto": "%s já está no nível máximo." % nome,
			"ouro": Mercado.ouro(personagem), "custo": 0, "nivel": nivel_atual,
			"xp": xp(personagem, prof_id), "subiu": false,
		}
	var custo := custo_treino(nivel_atual)
	var saldo := Mercado.ouro(personagem)
	if saldo < custo:
		return {
			"ok": false,
			"texto": "Ouro insuficiente para treinar %s. Você tem %d e precisa de %d." % [nome, saldo, custo],
			"ouro": saldo, "custo": custo, "nivel": nivel_atual,
			"xp": xp(personagem, prof_id), "subiu": false,
		}
	personagem["ouro"] = saldo - custo
	var ganho := xp_treino(nivel_atual)
	var resultado := adicionar_xp(personagem, prof_id, ganho)
	var texto := "Treinou %s: +%d XP." % [nome, ganho]
	if bool(resultado.get("subiu", false)):
		texto += " Subiu para o nível %d!" % int(resultado.get("nivel", nivel_atual))
	return {
		"ok": true, "texto": texto, "ouro": int(personagem["ouro"]),
		"custo": custo, "nivel": int(resultado.get("nivel", nivel_atual)),
		"xp": int(resultado.get("xp", 0)), "subiu": bool(resultado.get("subiu", false)),
	}


# Linha curta usada no painel de profissões e no treinador.
static func texto_progresso(personagem: Dictionary, prof_id: String) -> String:
	var nivel_atual := nivel(personagem, prof_id)
	if nivel_atual >= NIVEL_MAX:
		return "Nível %d (máximo)  |  coleta ×%.2f" % [
			nivel_atual, multiplicador_nivel(personagem, prof_id)
		]
	return "Nível %d  |  XP %d / %d  |  coleta ×%.2f  |  achado +%.1f%%" % [
		nivel_atual, xp(personagem, prof_id), xp_para_nivel(nivel_atual),
		multiplicador_nivel(personagem, prof_id), bonus_achado(personagem, prof_id) * 100.0
	]
