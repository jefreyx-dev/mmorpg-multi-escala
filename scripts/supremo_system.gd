# Árvore interna do Supremo NPC (Marco 28A, Fase 3).
# O Supremo é uma entidade única, invencível e não jogável. Esta árvore
# define os ranks, os custos em Glória/cosmos/poeira estelar, a frequência e
# a escala dos eventos galácticos (armas supremas, mobs, decretos, armadilhas
# e o Cometa Destruidor). O jogador não controla a árvore: ela é alimentada
# pela Glória do Supremo e pelos recursos que os Deuses entregam, e o próprio
# Supremo decide sozinho quando evoluir e quando disparar um evento.
# Sem cena e sem UI de compra: o painel do reino mostra apenas um resumo
# read-only e a Sala de Log registra as ações do Supremo.
extends RefCounted

const ARQUIVO_DADOS := "res://data/supremo.json"
const LogSystem = preload("res://scripts/log_system.gd")

static var _cache: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/supremo.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("Os dados do Supremo contêm JSON inválido.")
	return _cache


static func supremo(dados: Dictionary) -> Dictionary:
	var bruto: Variant = dados.get("supremo", {})
	var resultado: Dictionary = bruto if bruto is Dictionary else {}
	return resultado


static func regra(dados: Dictionary, chave: String, padrao: float = 0.0) -> float:
	var regras: Dictionary = supremo(dados).get("regras", {})
	return float(regras.get(chave, padrao))


static func texto(dados: Dictionary, chave: String) -> String:
	var textos: Dictionary = supremo(dados).get("textos", {})
	return str(textos.get(chave, ""))


static func ramos(dados: Dictionary) -> Array:
	var lista: Array = supremo(dados).get("ramos", [])
	return lista


static func ramo_por_id(dados: Dictionary, ramo_id: String) -> Dictionary:
	for entrada in ramos(dados):
		if entrada is Dictionary and str((entrada as Dictionary).get("id", "")) == ramo_id:
			return entrada
	return {}


static func ranks_do_ramo(ramo: Dictionary) -> Array:
	var lista: Array = ramo.get("ranks", [])
	return lista


static func rank_info(ramo: Dictionary, rank: int) -> Dictionary:
	for entrada in ranks_do_ramo(ramo):
		if entrada is Dictionary and int((entrada as Dictionary).get("rank", 0)) == rank:
			return entrada
	return {}


static func eventos(dados: Dictionary) -> Array:
	var lista: Array = supremo(dados).get("eventos", [])
	return lista


static func evento_por_id(dados: Dictionary, evento_id: String) -> Dictionary:
	for entrada in eventos(dados):
		if entrada is Dictionary and str((entrada as Dictionary).get("id", "")) == evento_id:
			return entrada
	return {}


static func perfil_furia_bencao(dados: Dictionary) -> Dictionary:
	var bruto: Variant = supremo(dados).get("perfil_furia_bencao", {})
	var perfil: Dictionary = bruto if bruto is Dictionary else {}
	return perfil


# --- Estado persistido ---

# Garante o estado do Supremo em qualquer save, inclusive nos anteriores ao
# Marco 28A. Em multiplayer este estado seria do servidor; aqui ele vive no
# save do personagem para o protótipo continuar simples.
static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if personagem.is_empty():
		return
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	var bruto: Variant = personagem.get("supremo", {})
	var estado_dados: Dictionary = bruto.duplicate(true) if bruto is Dictionary else {}

	estado_dados["gloria"] = maxf(
		0.0, float(estado_dados.get("gloria", regra(dados_sup, "gloria_inicial", 0.0)))
	)
	estado_dados["cosmos"] = maxf(
		0.0, float(estado_dados.get("cosmos", regra(dados_sup, "cosmos_inicial", 0.0)))
	)
	estado_dados["poeira"] = maxf(
		0.0, float(estado_dados.get("poeira", regra(dados_sup, "poeira_inicial", 0.0)))
	)
	estado_dados["dia"] = maxi(0, int(estado_dados.get("dia", 0)))
	estado_dados["armas_hoje"] = maxi(0, int(estado_dados.get("armas_hoje", 0)))
	estado_dados["gloria_tributo_hoje"] = maxf(
		0.0, float(estado_dados.get("gloria_tributo_hoje", 0.0))
	)
	estado_dados["ultima_decisao"] = maxf(0.0, float(estado_dados.get("ultima_decisao", 0.0)))

	var ranks_bruto: Variant = estado_dados.get("ranks", {})
	var ranks: Dictionary = ranks_bruto if ranks_bruto is Dictionary else {}
	for entrada in ramos(dados_sup):
		if not entrada is Dictionary:
			continue
		var ramo: Dictionary = entrada
		var rid := str(ramo.get("id", ""))
		if rid.is_empty():
			continue
		ranks[rid] = clampi(int(ranks.get(rid, 0)), 0, ranks_do_ramo(ramo).size())
	estado_dados["ranks"] = ranks

	var eventos_bruto: Variant = estado_dados.get("eventos", {})
	var eventos_estado: Dictionary = eventos_bruto if eventos_bruto is Dictionary else {}
	var eventos_limpos: Dictionary = {}
	for chave in eventos_estado.keys():
		eventos_limpos[str(chave)] = maxf(0.0, float(eventos_estado[chave]))
	estado_dados["eventos"] = eventos_limpos

	var hist_bruto: Variant = estado_dados.get("historico", [])
	var historico: Array = hist_bruto if hist_bruto is Array else []
	var hist_limpo: Array = []
	for item in historico:
		if not item is Dictionary:
			continue
		var h: Dictionary = item
		hist_limpo.append({
			"em": maxi(0, int(h.get("em", 0))),
			"evento": str(h.get("evento", "")),
			"texto": str(h.get("texto", "")),
		})
	var maximo := int(regra(dados_sup, "historico_maximo", 20.0))
	if hist_limpo.size() > maximo:
		hist_limpo = hist_limpo.slice(hist_limpo.size() - maximo, hist_limpo.size())
	estado_dados["historico"] = hist_limpo

	personagem["supremo"] = estado_dados


static func estado(personagem: Dictionary) -> Dictionary:
	var bruto: Variant = personagem.get("supremo", {})
	if bruto is Dictionary:
		return bruto
	return {}


static func rank_atual(personagem: Dictionary, ramo_id: String) -> int:
	var ranks_bruto: Variant = estado(personagem).get("ranks", {})
	if ranks_bruto is Dictionary:
		return maxi(0, int((ranks_bruto as Dictionary).get(ramo_id, 0)))
	return 0


static func total_ranks(personagem: Dictionary) -> int:
	var ranks_bruto: Variant = estado(personagem).get("ranks", {})
	if not ranks_bruto is Dictionary:
		return 0
	var total := 0
	var ranks: Dictionary = ranks_bruto
	for chave in ranks.keys():
		total += maxi(0, int(ranks[chave]))
	return total


static func gloria(personagem: Dictionary) -> float:
	return maxf(0.0, float(estado(personagem).get("gloria", 0.0)))


static func cosmos(personagem: Dictionary) -> float:
	return maxf(0.0, float(estado(personagem).get("cosmos", 0.0)))


static func poeira(personagem: Dictionary) -> float:
	return maxf(0.0, float(estado(personagem).get("poeira", 0.0)))


static func armas_hoje(personagem: Dictionary) -> int:
	return maxi(0, int(estado(personagem).get("armas_hoje", 0)))


static func armas_por_dia(personagem: Dictionary, dados: Dictionary = {}) -> int:
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	var base := int(regra(dados_sup, "armas_por_dia", 10.0))
	var rank := rank_atual(personagem, "forja_suprema")
	if rank <= 0:
		return base
	var info := rank_info(ramo_por_id(dados_sup, "forja_suprema"), rank)
	return maxi(base, int(info.get("valor", base)))


# --- Dia e acumulação de Glória/recursos ---

static func _dia_atual(agora: float) -> int:
	return int(floor(maxf(0.0, agora) / 86400.0))


# Zera os contadores diários quando o dia muda. Devolve true se zerou.
static func _verificar_dia(personagem: Dictionary, agora: float) -> bool:
	var estado_dados := estado(personagem).duplicate(true)
	var dia := _dia_atual(agora)
	if int(estado_dados.get("dia", 0)) == dia:
		return false
	estado_dados["dia"] = dia
	estado_dados["armas_hoje"] = 0
	estado_dados["gloria_tributo_hoje"] = 0.0
	personagem["supremo"] = estado_dados
	return true


static func registrar_arma_suprema(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_sup)
	_verificar_dia(personagem, agora)
	var estado_dados := estado(personagem).duplicate(true)
	var limite := int(regra(dados_sup, "armas_por_dia", 10.0))
	if int(estado_dados.get("armas_hoje", 0)) >= limite:
		return {"ok": false, "texto": texto(dados_sup, "teto_armas")}
	var ganho := maxf(0.0, regra(dados_sup, "gloria_por_arma", 25.0))
	estado_dados["armas_hoje"] = int(estado_dados.get("armas_hoje", 0)) + 1
	estado_dados["gloria"] = maxf(0.0, float(estado_dados.get("gloria", 0.0)) + ganho)
	personagem["supremo"] = estado_dados
	var mensagem := texto(dados_sup, "arma") % formatar(ganho)
	LogSystem.registrar(personagem, "supremo", mensagem)
	return {
		"ok": true,
		"texto": mensagem,
		"gloria": float(estado_dados["gloria"]),
		"armas_hoje": int(estado_dados["armas_hoje"]),
	}


static func registrar_tributo(personagem: Dictionary, valor: float, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_sup)
	_verificar_dia(personagem, agora)
	var estado_dados := estado(personagem).duplicate(true)
	var taxa := maxf(0.0, regra(dados_sup, "gloria_por_tributo", 0.1))
	var teto := maxf(0.0, regra(dados_sup, "teto_gloria_tributo_dia", 200.0))
	var restante := maxf(0.0, teto - float(estado_dados.get("gloria_tributo_hoje", 0.0)))
	var ganho := minf(maxf(0.0, valor) * taxa, restante)
	if ganho <= 0.0:
		return {"ok": false, "texto": texto(dados_sup, "teto_tributo")}
	estado_dados["gloria_tributo_hoje"] = float(estado_dados.get("gloria_tributo_hoje", 0.0)) + ganho
	estado_dados["gloria"] = float(estado_dados.get("gloria", 0.0)) + ganho
	personagem["supremo"] = estado_dados
	var mensagem := texto(dados_sup, "tributo") % formatar(ganho)
	LogSystem.registrar(personagem, "supremo", mensagem)
	return {"ok": true, "texto": mensagem, "ganho": ganho, "gloria": float(estado_dados["gloria"])}


# Gasta cosmos e poeira estelar do estoque do Supremo. Usado pelas
# relíquias dos templos (Marco 28B).
static func gastar_recursos(personagem: Dictionary, cosmos_quantidade: float,
		poeira_quantidade: float, dados: Dictionary = {}) -> bool:
	if personagem.is_empty():
		return false
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_sup)
	var estado_dados := estado(personagem).duplicate(true)
	var cosmos_qtd := maxf(0.0, cosmos_quantidade)
	var poeira_qtd := maxf(0.0, poeira_quantidade)
	if float(estado_dados.get("cosmos", 0.0)) < cosmos_qtd:
		return false
	if float(estado_dados.get("poeira", 0.0)) < poeira_qtd:
		return false
	estado_dados["cosmos"] = float(estado_dados.get("cosmos", 0.0)) - cosmos_qtd
	estado_dados["poeira"] = float(estado_dados.get("poeira", 0.0)) - poeira_qtd
	personagem["supremo"] = estado_dados
	return true


static func registrar_coleta(personagem: Dictionary, cosmos_quantidade: float,
		poeira_quantidade: float, dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_sup)
	var estado_dados := estado(personagem).duplicate(true)
	var cosmos_ganho := maxf(0.0, cosmos_quantidade)
	var poeira_ganho := maxf(0.0, poeira_quantidade)
	estado_dados["cosmos"] = float(estado_dados.get("cosmos", 0.0)) + cosmos_ganho
	estado_dados["poeira"] = float(estado_dados.get("poeira", 0.0)) + poeira_ganho
	personagem["supremo"] = estado_dados
	var mensagem := texto(dados_sup, "coleta") % [formatar(cosmos_ganho), formatar(poeira_ganho)]
	LogSystem.registrar(personagem, "supremo", mensagem)
	return {
		"ok": true,
		"texto": mensagem,
		"cosmos": float(estado_dados["cosmos"]),
		"poeira": float(estado_dados["poeira"]),
	}


# --- Árvore: custos e evolução ---

static func custo_rank(info: Dictionary) -> Dictionary:
	return {
		"gloria": maxf(0.0, float(info.get("custo_gloria", 0.0))),
		"cosmos": maxf(0.0, float(info.get("custo_cosmos", 0.0))),
		"poeira": maxf(0.0, float(info.get("custo_poeira", 0.0))),
	}


static func texto_custo(info: Dictionary) -> String:
	var custo := custo_rank(info)
	return "%s de Glória, %s de cosmos e %s de poeira estelar" % [
		formatar(float(custo.get("gloria", 0.0))),
		formatar(float(custo.get("cosmos", 0.0))),
		formatar(float(custo.get("poeira", 0.0))),
	]


static func pode_avancar_rank(personagem: Dictionary, ramo_id: String,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	var ramo := ramo_por_id(dados_sup, ramo_id)
	if ramo.is_empty():
		return {"ok": false, "texto": "Ramo desconhecido."}
	var atual := rank_atual(personagem, ramo_id)
	var total := ranks_do_ramo(ramo).size()
	if atual >= total:
		return {
			"ok": false,
			"texto": texto(dados_sup, "rank_maximo") % str(ramo.get("nome", ramo_id)),
			"completo": true,
		}
	var info := rank_info(ramo, atual + 1)
	if info.is_empty():
		return {"ok": false, "texto": "Próximo rank indisponível."}
	var custo := custo_rank(info)
	if gloria(personagem) < float(custo.get("gloria", 0.0)):
		return {
			"ok": false,
			"texto": texto(dados_sup, "gloria_insuficiente") % [
				formatar(gloria(personagem)), formatar(float(custo.get("gloria", 0.0))),
			],
		}
	if cosmos(personagem) < float(custo.get("cosmos", 0.0)):
		return {
			"ok": false,
			"texto": texto(dados_sup, "cosmos_insuficiente") % [
				formatar(cosmos(personagem)), formatar(float(custo.get("cosmos", 0.0))),
			],
		}
	if poeira(personagem) < float(custo.get("poeira", 0.0)):
		return {
			"ok": false,
			"texto": texto(dados_sup, "poeira_insuficiente") % [
				formatar(poeira(personagem)), formatar(float(custo.get("poeira", 0.0))),
			],
		}
	return {
		"ok": true,
		"texto": "Pronto para evoluir %s." % str(info.get("nome", ramo_id)),
		"ramo": ramo,
		"info": info,
		"rank": atual + 1,
		"custo": custo,
	}


static func avancar_rank(personagem: Dictionary, ramo_id: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_sup)
	_verificar_dia(personagem, agora)
	var checagem := pode_avancar_rank(personagem, ramo_id, dados_sup)
	if not bool(checagem.get("ok", false)):
		return checagem

	var info_variant: Variant = checagem.get("info", {})
	var info: Dictionary = info_variant if info_variant is Dictionary else {}
	var custo_variant: Variant = checagem.get("custo", {})
	var custo: Dictionary = custo_variant if custo_variant is Dictionary else {}
	var estado_dados := estado(personagem).duplicate(true)
	estado_dados["gloria"] = maxf(
		0.0, float(estado_dados.get("gloria", 0.0)) - float(custo.get("gloria", 0.0))
	)
	estado_dados["cosmos"] = maxf(
		0.0, float(estado_dados.get("cosmos", 0.0)) - float(custo.get("cosmos", 0.0))
	)
	estado_dados["poeira"] = maxf(
		0.0, float(estado_dados.get("poeira", 0.0)) - float(custo.get("poeira", 0.0))
	)
	var ranks_bruto: Variant = estado_dados.get("ranks", {})
	var ranks: Dictionary = ranks_bruto if ranks_bruto is Dictionary else {}
	var novo_rank := int(checagem.get("rank", 1))
	ranks[ramo_id] = novo_rank
	estado_dados["ranks"] = ranks
	personagem["supremo"] = estado_dados

	var ramo_variant: Variant = checagem.get("ramo", {})
	var ramo: Dictionary = ramo_variant if ramo_variant is Dictionary else {}
	var mensagem := texto(dados_sup, "rank") % [
		str(ramo.get("nome", ramo_id)), novo_rank, str(info.get("nome", "")),
	]
	LogSystem.registrar(personagem, "supremo", mensagem)
	return {
		"ok": true,
		"texto": mensagem,
		"ramo_id": ramo_id,
		"rank": novo_rank,
		"info": info,
	}


# Escolhe o rank mais barato que o Supremo consegue pagar. É a decisão da IA
# interna; o jogador não chama isto pela UI.
static func melhor_ramo(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	var melhor: Dictionary = {}
	var melhor_custo := 1.0e30
	for entrada in ramos(dados_sup):
		if not entrada is Dictionary:
			continue
		var ramo: Dictionary = entrada
		var rid := str(ramo.get("id", ""))
		var checagem := pode_avancar_rank(personagem, rid, dados_sup)
		if not bool(checagem.get("ok", false)):
			continue
		var custo_variant: Variant = checagem.get("custo", {})
		var custo: Dictionary = custo_variant if custo_variant is Dictionary else {}
		var total := float(custo.get("gloria", 0.0)) \
			+ float(custo.get("cosmos", 0.0)) + float(custo.get("poeira", 0.0))
		if total < melhor_custo:
			melhor_custo = total
			melhor = checagem.duplicate(true)
			melhor["ramo_id"] = rid
	return melhor


# --- Eventos ---

static func escala_evento(personagem: Dictionary, evento: Dictionary,
		dados: Dictionary = {}) -> float:
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	var rank := rank_atual(personagem, str(evento.get("ramo", "")))
	return 1.0 + maxf(0.0, regra(dados_sup, "escala_por_rank", 0.15)) * float(rank)


static func recarga_evento(personagem: Dictionary, evento: Dictionary,
		dados: Dictionary = {}) -> float:
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	var base := maxf(0.0, float(evento.get("recarga", 3600.0)))
	var rank := rank_atual(personagem, str(evento.get("ramo", "")))
	var fator := clampf(
		1.0 - regra(dados_sup, "frequencia_por_rank", 0.1) * float(rank), 0.25, 1.0
	)
	return maxf(regra(dados_sup, "recarga_minima", 300.0), base * fator)


static func restante_evento(personagem: Dictionary, evento: Dictionary, agora: float,
		dados: Dictionary = {}) -> float:
	var eventos_bruto: Variant = estado(personagem).get("eventos", {})
	var eventos_estado: Dictionary = eventos_bruto if eventos_bruto is Dictionary else {}
	var evento_id := str(evento.get("id", ""))
	var ultimo := float(eventos_estado.get(evento_id, 0.0))
	if ultimo <= 0.0:
		return 0.0
	return maxf(0.0, recarga_evento(personagem, evento, dados) - maxf(0.0, agora - ultimo))


static func pode_disparar_evento(personagem: Dictionary, evento_id: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	var evento := evento_por_id(dados_sup, evento_id)
	if evento.is_empty():
		return {"ok": false, "texto": "Evento desconhecido."}
	var rank_minimo := int(evento.get("rank_minimo", 0))
	if rank_atual(personagem, str(evento.get("ramo", ""))) < rank_minimo:
		return {
			"ok": false,
			"texto": texto(dados_sup, "evento_bloqueado") % str(evento.get("nome", evento_id)),
		}
	var restante := restante_evento(personagem, evento, agora, dados_sup)
	if restante > 0.0:
		return {
			"ok": false,
			"texto": texto(dados_sup, "recarga_evento") % [
				str(evento.get("nome", evento_id)), restante,
			],
			"restante": restante,
		}
	return {
		"ok": true,
		"texto": "Evento pronto.",
		"evento": evento,
		"escala": escala_evento(personagem, evento, dados_sup),
	}


static func disparar_evento(personagem: Dictionary, evento_id: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_sup)
	_verificar_dia(personagem, agora)
	var checagem := pode_disparar_evento(personagem, evento_id, agora, dados_sup)
	if not bool(checagem.get("ok", false)):
		return checagem

	var evento_variant: Variant = checagem.get("evento", {})
	var evento: Dictionary = evento_variant if evento_variant is Dictionary else {}
	var escala := float(checagem.get("escala", 1.0))
	var estado_dados := estado(personagem).duplicate(true)

	var eventos_bruto: Variant = estado_dados.get("eventos", {})
	var eventos_estado: Dictionary = eventos_bruto if eventos_bruto is Dictionary else {}
	eventos_estado[evento_id] = maxf(0.0, agora)
	estado_dados["eventos"] = eventos_estado

	var hist_bruto: Variant = estado_dados.get("historico", [])
	var historico: Array = hist_bruto if hist_bruto is Array else []
	var mensagem := texto(dados_sup, "evento") % [str(evento.get("nome", evento_id)), escala]
	historico.append({
		"em": int(maxf(0.0, agora)),
		"evento": evento_id,
		"texto": mensagem,
	})
	var maximo := int(regra(dados_sup, "historico_maximo", 20.0))
	if historico.size() > maximo:
		historico = historico.slice(historico.size() - maximo, historico.size())
	estado_dados["historico"] = historico
	personagem["supremo"] = estado_dados

	LogSystem.registrar(personagem, "supremo", mensagem)
	return {"ok": true, "texto": mensagem, "evento": evento_id, "escala": escala}


static func evento_pronto(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	for entrada in eventos(dados_sup):
		if not entrada is Dictionary:
			continue
		var evento: Dictionary = entrada
		var checagem := pode_disparar_evento(
			personagem, str(evento.get("id", "")), agora, dados_sup
		)
		if bool(checagem.get("ok", false)):
			return checagem
	return {}


# Decisão autônoma do Supremo: a cada intervalo, tenta evoluir a árvore com o
# rank mais barato; se não houver recursos, tenta disparar o primeiro evento
# pronto. O jogador nunca controla esta decisão.
static func tomar_decisao(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_sup)
	_verificar_dia(personagem, agora)

	var estado_dados := estado(personagem).duplicate(true)
	var ultima := float(estado_dados.get("ultima_decisao", 0.0))
	var intervalo := maxf(1.0, regra(dados_sup, "intervalo_decisao", 300.0))
	if ultima <= 0.0:
		estado_dados["ultima_decisao"] = maxf(0.0, agora)
		personagem["supremo"] = estado_dados
		return {"ok": false, "texto": texto(dados_sup, "aguardando")}
	if agora - ultima < intervalo:
		return {
			"ok": false,
			"texto": texto(dados_sup, "aguardando"),
			"restante": intervalo - (agora - ultima),
		}
	estado_dados["ultima_decisao"] = maxf(0.0, agora)
	personagem["supremo"] = estado_dados

	var melhor := melhor_ramo(personagem, dados_sup)
	if not melhor.is_empty():
		return avancar_rank(personagem, str(melhor.get("ramo_id", "")), agora, dados_sup)

	var pronto := evento_pronto(personagem, agora, dados_sup)
	if not pronto.is_empty():
		var evento_variant: Variant = pronto.get("evento", {})
		var evento: Dictionary = evento_variant if evento_variant is Dictionary else {}
		return disparar_evento(personagem, str(evento.get("id", "")), agora, dados_sup)

	return {"ok": false, "texto": texto(dados_sup, "sem_recurso")}


# --- Textos read-only ---

static func texto_status(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_sup)
	return texto(dados_sup, "status") % [
		formatar(gloria(personagem)),
		formatar(cosmos(personagem)),
		formatar(poeira(personagem)),
		total_ranks(personagem),
		armas_hoje(personagem),
		armas_por_dia(personagem, dados_sup),
	]


static func texto_hud(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_sup)
	return texto(dados_sup, "hud") % [
		total_ranks(personagem),
		formatar(gloria(personagem)),
		armas_hoje(personagem),
		armas_por_dia(personagem, dados_sup),
	]


static func texto_perfil(dados: Dictionary = {}) -> String:
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	var perfil := perfil_furia_bencao(dados_sup)
	var furia: Array = perfil.get("furia", [])
	var bencao: Array = perfil.get("bencao", [])
	var partes_furia := PackedStringArray()
	for item in furia:
		partes_furia.append(str(item))
	var partes_bencao := PackedStringArray()
	for item in bencao:
		partes_bencao.append(str(item))
	return texto(dados_sup, "perfil") % [
		str(supremo(dados_sup).get("perfil_raca", "supremo")),
		", ".join(partes_furia),
		", ".join(partes_bencao),
	]


static func texto_arvore(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_sup := dados if not dados.is_empty() else carregar_dados()
	var partes := PackedStringArray()
	for entrada in ramos(dados_sup):
		if not entrada is Dictionary:
			continue
		var ramo: Dictionary = entrada
		var rid := str(ramo.get("id", ""))
		partes.append("%s %d/%d" % [
			str(ramo.get("nome", rid)), rank_atual(personagem, rid),
			ranks_do_ramo(ramo).size(),
		])
	return (texto(dados_sup, "arvore") % total_ranks(personagem)) + " " + ", ".join(partes)


static func formatar(valor: float) -> String:
	var v := maxf(0.0, valor)
	if v >= 10.0:
		return "%d" % roundi(v)
	return "%.1f" % v
