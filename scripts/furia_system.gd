# Fúria dos Deuses, Adoração e tributo de clemência (Marco 28, Fase 3).
# A Adoração continua por planeta em divine_system.gd. A Fúria é um medidor
# do servidor: acumula com mortes (mobs, jogadores e NPCs), com a falta de
# Adoração e com o envio de Glória aos Deuses; enviar Glória ao Supremo
# reduz a Fúria. O Supremo é o único que pode lançar o Cometa Destruidor,
# e só quando a Fúria supera a Adoração do planeta pelo limiar configurado.
# Sem cena e sem UI: o painel do reino e o HUD mostram os medidores, e a
# Sala de Log registra as ações na categoria "furia".
extends RefCounted

const ARQUIVO_DADOS := "res://data/furia.json"
const Divino = preload("res://scripts/divine_system.gd")
const Gloria = preload("res://scripts/glory_system.gd")
const Mercado = preload("res://scripts/market_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
const Progressao = preload("res://scripts/character_progression.gd")
const Supremo = preload("res://scripts/supremo_system.gd")
const GeradorPlaneta = preload("res://scripts/planet_generator.gd")
const LogSystem = preload("res://scripts/log_system.gd")

static var _cache: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/furia.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("Os dados da Fúria contêm JSON inválido.")
	return _cache


static func furia_dados(dados: Dictionary) -> Dictionary:
	var bruto: Variant = dados.get("furia", {})
	return bruto if bruto is Dictionary else {}


static func regra(dados: Dictionary, chave: String, padrao: float = 0.0) -> float:
	var regras: Dictionary = furia_dados(dados).get("regras", {})
	return float(regras.get(chave, padrao))


static func texto(dados: Dictionary, chave: String) -> String:
	var textos: Dictionary = furia_dados(dados).get("textos", {})
	return str(textos.get(chave, ""))


static func perfis(dados: Dictionary) -> Array:
	var lista: Array = furia_dados(dados).get("perfis", [])
	return lista


static func perfil_por_raca(dados: Dictionary, raca_id: String) -> Dictionary:
	for entrada in perfis(dados):
		if entrada is Dictionary and str((entrada as Dictionary).get("raca_id", "")) == raca_id:
			return entrada
	if not perfis(dados).is_empty() and perfis(dados)[0] is Dictionary:
		return perfis(dados)[0]
	return {}


static func perfil_personagem(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	var raca_id := str(personagem.get("raca_id", ""))
	if raca_id.is_empty():
		var ascensao_variant: Variant = personagem.get("ascensao", {})
		if ascensao_variant is Dictionary:
			raca_id = str((ascensao_variant as Dictionary).get("raca_id", ""))
	return perfil_por_raca(dados_f, raca_id)


# --- Estado persistido ---

static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if personagem.is_empty():
		return
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	var bruto: Variant = personagem.get("furia", {})
	var estado: Dictionary = bruto.duplicate(true) if bruto is Dictionary else {}
	var furia_max := maxf(1.0, regra(dados_f, "furia_maxima", 100.0))
	var bencao_max := maxf(1.0, regra(dados_f, "bencao_maxima", 100.0))
	estado["valor"] = clampf(
		float(estado.get("valor", regra(dados_f, "furia_inicial", 20.0))), 0.0, furia_max
	)
	estado["bencao"] = clampf(
		float(estado.get("bencao", regra(dados_f, "bencao_inicial", 0.0))), 0.0, bencao_max
	)
	estado["ultima_atualizacao"] = maxf(0.0, float(estado.get("ultima_atualizacao", 0.0)))
	estado["ultimo_cometa"] = maxf(0.0, float(estado.get("ultimo_cometa", 0.0)))
	estado["dia"] = maxi(0, int(estado.get("dia", 0)))
	estado["tributos_hoje"] = maxi(0, int(estado.get("tributos_hoje", 0)))
	estado["gloria_deus"] = maxf(0.0, float(estado.get("gloria_deus", 0.0)))
	estado["gloria_supremo"] = maxf(0.0, float(estado.get("gloria_supremo", 0.0)))
	estado["cometa"] = _normalizar_cometa(estado.get("cometa", {}))
	estado["historico"] = _normalizar_historico(
		estado.get("historico", []), int(regra(dados_f, "historico_maximo", 20.0))
	)
	personagem["furia"] = estado


static func _normalizar_cometa(bruto: Variant) -> Dictionary:
	var cometa: Dictionary = bruto.duplicate(true) if bruto is Dictionary else {}
	cometa["ativo"] = bool(cometa.get("ativo", false))
	cometa["alvo"] = str(cometa.get("alvo", ""))
	cometa["inicio"] = maxf(0.0, float(cometa.get("inicio", 0.0)))
	cometa["fim"] = maxf(0.0, float(cometa.get("fim", 0.0)))
	cometa["forca"] = maxf(0.0, float(cometa.get("forca", 0.0)))
	cometa["dano_extra"] = maxf(0.0, float(cometa.get("dano_extra", 0.0)))
	cometa["salvo"] = bool(cometa.get("salvo", false))
	cometa["parcial"] = bool(cometa.get("parcial", false))
	cometa["resultado"] = str(cometa.get("resultado", ""))
	return cometa


static func _normalizar_historico(bruto: Variant, maximo: int) -> Array:
	var lista: Array = bruto if bruto is Array else []
	var limpos: Array = []
	for item in lista:
		if not item is Dictionary:
			continue
		var h: Dictionary = item
		var mensagem := str(h.get("texto", "")).strip_edges()
		if mensagem.is_empty():
			continue
		limpos.append({"em": maxi(0, int(h.get("em", 0))), "texto": mensagem})
	if limpos.size() > maximo:
		limpos = limpos.slice(limpos.size() - maximo, limpos.size())
	return limpos


static func estado(personagem: Dictionary) -> Dictionary:
	var bruto: Variant = personagem.get("furia", {})
	return bruto if bruto is Dictionary else {}


static func valor(personagem: Dictionary) -> float:
	return maxf(0.0, float(estado(personagem).get("valor", 0.0)))


static func bencao(personagem: Dictionary) -> float:
	return maxf(0.0, float(estado(personagem).get("bencao", 0.0)))


static func furia_maxima(dados: Dictionary = {}) -> float:
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	return maxf(1.0, regra(dados_f, "furia_maxima", 100.0))


static func bencao_maxima(dados: Dictionary = {}) -> float:
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	return maxf(1.0, regra(dados_f, "bencao_maxima", 100.0))


static func adoracao(personagem: Dictionary, planeta: String = "") -> float:
	return Divino.adoracao(personagem, planeta)


static func _gravar_estado(personagem: Dictionary, estado_novo: Dictionary) -> void:
	personagem["furia"] = estado_novo


static func _registrar_historico(personagem: Dictionary, texto_entrada: String,
		agora: float, dados: Dictionary) -> void:
	var estado_atual := estado(personagem).duplicate(true)
	var historico: Array = estado_atual.get("historico", [])
	historico.append({"em": int(maxf(0.0, agora)), "texto": texto_entrada})
	var maximo := int(regra(dados, "historico_maximo", 20.0))
	if historico.size() > maximo:
		historico = historico.slice(historico.size() - maximo, historico.size())
	estado_atual["historico"] = historico
	personagem["furia"] = estado_atual


static func _registrar_log(personagem: Dictionary, mensagem: String) -> void:
	LogSystem.registrar(personagem, "furia", mensagem)


# --- Dia e acumulação ---

static func _dia_atual(agora: float) -> int:
	return int(floor(maxf(0.0, agora) / 86400.0))


static func _verificar_dia(personagem: Dictionary, agora: float) -> void:
	var estado_atual := estado(personagem).duplicate(true)
	var dia := _dia_atual(agora)
	if int(estado_atual.get("dia", 0)) == dia:
		return
	estado_atual["dia"] = dia
	estado_atual["tributos_hoje"] = 0
	personagem["furia"] = estado_atual


# Atualiza a Fúria com o tempo: a falta de Adoração empurra a Fúria para cima,
# a Adoração acima da base de proteção decai devagar, o cometa em rota é
# recalculado e o Supremo lança sozinho quando o limiar é atingido.
static func atualizar(personagem: Dictionary, agora: float, dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	_verificar_dia(personagem, agora)
	var estado_atual := estado(personagem).duplicate(true)
	var ultima := float(estado_atual.get("ultima_atualizacao", 0.0))
	var resultado: Dictionary = {"ok": true, "novo_cometa": false, "cometa_resolvido": false}
	if ultima <= 0.0:
		estado_atual["ultima_atualizacao"] = agora
		personagem["furia"] = estado_atual
		return resultado
	var decorrido := minf(
		maxf(0.0, agora - ultima), regra(dados_f, "limite_offline_segundos", 28800.0)
	)
	if decorrido > 0.0:
		var ador := Divino.adoracao(personagem)
		var atual := float(estado_atual.get("valor", 0.0))
		if ador < atual:
			var ganho := regra(dados_f, "furia_por_falta_adoracao_minuto", 0.02) \
				* ((atual - ador) / furia_maxima(dados_f)) * decorrido / 60.0
			estado_atual["valor"] = clampf(
				atual + ganho, 0.0, furia_maxima(dados_f)
			)
		var base := regra(dados_f, "adoracao_base_protecao", 50.0)
		if ador > base:
			var perda := minf(
				ador - base, regra(dados_f, "adoracao_decaimento_minuto", 0.02) * decorrido / 60.0
			)
			if perda > 0.0:
				Divino.aplicar_efeito(personagem, 0.0, -perda, Divino.planeta_id(personagem))
		estado_atual["ultima_atualizacao"] = agora
		personagem["furia"] = estado_atual

	var status := status_cometa(personagem, agora, dados_f)
	if bool(status.get("ativo", false)):
		var resolucao := atualizar_cometa(personagem, agora, dados_f)
		resultado["cometa_resolvido"] = bool(resolucao.get("resolvido", false))
		if bool(resolucao.get("resolvido", false)):
			resultado["texto"] = str(resolucao.get("texto", ""))
			resultado["resultado"] = str(resolucao.get("resultado", ""))
	else:
		var pronto := pode_lancar_cometa(personagem, agora, dados_f)
		if bool(pronto.get("ok", false)):
			var lancamento := lancar_cometa(personagem, agora, dados_f)
			if bool(lancamento.get("ok", false)):
				resultado["novo_cometa"] = true
				resultado["texto"] = str(lancamento.get("texto", ""))
	return resultado


# --- Mortes e ações ---

static func registrar_morte(personagem: Dictionary, tipo: String, agora: float,
		alvo: String = "", dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	_verificar_dia(personagem, agora)
	var tipo_limpo := tipo if not tipo.is_empty() else "mob"
	var base := regra(dados_f, "furia_por_morte_%s" % tipo_limpo, 0.5)
	var perfil := perfil_personagem(personagem, dados_f)
	var alvo_limpo := alvo if not alvo.is_empty() else tipo_limpo
	var mortes_furia: Array = perfil.get("mortes_furia", [])
	var mortes_bencao: Array = perfil.get("mortes_bencao", [])
	var alinhada_furia := mortes_furia.has(tipo_limpo) or mortes_furia.has(alvo_limpo)
	var alinhada_bencao := mortes_bencao.has(tipo_limpo) or mortes_bencao.has(alvo_limpo)
	if alinhada_furia:
		base += regra(dados_f, "furia_extra_perfil", 0.5)
	var estado_atual := estado(personagem).duplicate(true)
	estado_atual["valor"] = clampf(
		float(estado_atual.get("valor", 0.0)) + base, 0.0, furia_maxima(dados_f)
	)
	if alinhada_bencao:
		estado_atual["bencao"] = clampf(
			float(estado_atual.get("bencao", 0.0)) + regra(dados_f, "bencao_por_morte_alinhada", 0.5),
			0.0, bencao_maxima(dados_f)
		)
	personagem["furia"] = estado_atual
	var nome_perfil := str(perfil.get("nome", "os Deuses"))
	var mensagem := texto(dados_f, "morte") % [alvo_limpo, formatar(base)]
	if alinhada_bencao:
		mensagem = texto(dados_f, "morte_bencao") % [
			alvo_limpo, nome_perfil,
			formatar(regra(dados_f, "bencao_por_morte_alinhada", 0.5)),
		]
	_registrar_log(personagem, mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_f)
	return {"ok": true, "texto": mensagem, "furia": valor(personagem), "bencao": bencao(personagem)}


static func registrar_acao(personagem: Dictionary, acao: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty() or acao.is_empty():
		return {"ok": false, "texto": "Ação inválida."}
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	var perfil := perfil_personagem(personagem, dados_f)
	var acoes_furia: Array = perfil.get("acoes_furia", [])
	var acoes_bencao: Array = perfil.get("acoes_bencao", [])
	var estado_atual := estado(personagem).duplicate(true)
	var mensagem := ""
	if acoes_bencao.has(acao):
		var ganho := regra(dados_f, "bencao_por_acao", 1.0)
		estado_atual["bencao"] = clampf(
			float(estado_atual.get("bencao", 0.0)) + ganho, 0.0, bencao_maxima(dados_f)
		)
		mensagem = texto(dados_f, "acao_bencao") % [
			acao, str(perfil.get("nome", "os Deuses")), formatar(ganho)
		]
	elif acoes_furia.has(acao):
		var ganho_f := regra(dados_f, "furia_por_acao", 1.0)
		estado_atual["valor"] = clampf(
			float(estado_atual.get("valor", 0.0)) + ganho_f, 0.0, furia_maxima(dados_f)
		)
		mensagem = texto(dados_f, "acao_furia") % [
			acao, str(perfil.get("nome", "os Deuses")), formatar(ganho_f)
		]
	else:
		return {"ok": false, "texto": "A ação não altera Fúria nem Bênção."}
	personagem["furia"] = estado_atual
	_registrar_log(personagem, mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_f)
	return {"ok": true, "texto": mensagem, "furia": valor(personagem), "bencao": bencao(personagem)}


static func adicionar_bencao(personagem: Dictionary, quantidade: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	var estado_atual := estado(personagem).duplicate(true)
	estado_atual["bencao"] = clampf(
		float(estado_atual.get("bencao", 0.0)) + maxf(0.0, quantidade),
		0.0, bencao_maxima(dados_f)
	)
	personagem["furia"] = estado_atual
	return {"ok": true, "bencao": bencao(personagem)}


# Reduz a Fúria diretamente (súplica de clemência do Marco 29). Não mexe na
# Glória: o custo da súplica é cobrado em ouro por quem chama.
static func reduzir_furia(personagem: Dictionary, quantidade: float, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	var estado_atual := estado(personagem).duplicate(true)
	var reducao := maxf(0.0, quantidade)
	estado_atual["valor"] = clampf(
		float(estado_atual.get("valor", 0.0)) - reducao, 0.0, furia_maxima(dados_f)
	)
	personagem["furia"] = estado_atual
	var mensagem := "A clemência do Supremo reduziu a Fúria em %s." % formatar(reducao)
	_registrar_log(personagem, mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_f)
	_atualizar_forca_cometa(personagem, agora, dados_f)
	return {"ok": true, "texto": mensagem, "furia": valor(personagem)}


# --- Glória e tributo ---

static func enviar_gloria(personagem: Dictionary, quantidade: int, destino: String,
		agora: float, dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	var qtd := maxi(1, quantidade)
	if not Gloria.gastar(personagem, qtd):
		return {"ok": false, "texto": texto(dados_f, "sem_gloria")}
	var estado_atual := estado(personagem).duplicate(true)
	var mensagem := ""
	if destino == "supremo":
		var reducao := float(qtd) * regra(dados_f, "furia_reducao_por_gloria_supremo", 0.5)
		estado_atual["valor"] = clampf(
			float(estado_atual.get("valor", 0.0)) - reducao, 0.0, furia_maxima(dados_f)
		)
		estado_atual["gloria_supremo"] = float(estado_atual.get("gloria_supremo", 0.0)) + float(qtd)
		mensagem = texto(dados_f, "gloria_supremo") % [qtd, formatar(reducao)]
	else:
		var aumento := float(qtd) * regra(dados_f, "furia_por_gloria_deus", 0.5)
		estado_atual["valor"] = clampf(
			float(estado_atual.get("valor", 0.0)) + aumento, 0.0, furia_maxima(dados_f)
		)
		estado_atual["gloria_deus"] = float(estado_atual.get("gloria_deus", 0.0)) + float(qtd)
		var perfil := perfil_personagem(personagem, dados_f)
		mensagem = texto(dados_f, "gloria_deus") % [
			qtd, str(perfil.get("nome", "os Deuses")), formatar(aumento)
		]
	personagem["furia"] = estado_atual
	_registrar_log(personagem, mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_f)
	_atualizar_forca_cometa(personagem, agora, dados_f)
	return {"ok": true, "texto": mensagem, "furia": valor(personagem), "destino": destino}


static func pode_doar_tributo(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	var estado_atual := estado(personagem)
	var limite := int(regra(dados_f, "limite_tributo_dia", 3.0))
	if int(estado_atual.get("tributos_hoje", 0)) >= limite:
		return {"ok": false, "texto": texto(dados_f, "teto_tributo")}
	var custo := int(regra(dados_f, "tributo_ouro", 100.0))
	if Mercado.ouro(personagem) < custo:
		return {"ok": false, "texto": texto(dados_f, "sem_ouro")}
	return {"ok": true, "texto": "Tributo pronto.", "custo": custo}


static func registrar_tributo_clemencia(personagem: Dictionary, ouro: int, agora: float,
		dados: Dictionary = {}, catalogo: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	_verificar_dia(personagem, agora)
	var checagem := pode_doar_tributo(personagem, agora, dados_f)
	if not bool(checagem.get("ok", false)):
		return checagem
	var custo := maxi(1, ouro if ouro > 0 else int(regra(dados_f, "tributo_ouro", 100.0)))
	if not Mercado.gastar_ouro(personagem, custo):
		return {"ok": false, "texto": texto(dados_f, "sem_ouro")}
	var adoracao_ganho := float(custo) * regra(dados_f, "adoracao_por_ouro_tributo", 0.02)
	Divino.aplicar_efeito(personagem, 0.0, adoracao_ganho, Divino.planeta_id(personagem))
	# Parte do tributo abastece a Glória interna do Supremo, com teto diário.
	Supremo.registrar_tributo(personagem, float(custo), agora)
	var estado_atual := estado(personagem).duplicate(true)
	estado_atual["tributos_hoje"] = int(estado_atual.get("tributos_hoje", 0)) + 1
	personagem["furia"] = estado_atual
	var mensagem := texto(dados_f, "tributo") % [custo, formatar(adoracao_ganho)]
	_registrar_log(personagem, mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_f)
	_atualizar_forca_cometa(personagem, agora, dados_f)
	return {
		"ok": true,
		"texto": mensagem,
		"adoracao": Divino.adoracao(personagem),
		"furia": valor(personagem),
		"custo": custo,
	}


# --- Cometa Destruidor ---

static func _escala_destruicao(personagem: Dictionary, dados_sup: Dictionary) -> float:
	var rank := Supremo.rank_atual(personagem, "destruicao")
	return 1.0 + maxf(0.0, Supremo.regra(dados_sup, "escala_por_rank", 0.15)) * float(rank)


static func _forca_cometa(personagem: Dictionary, dados: Dictionary = {}) -> float:
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	var ador := maxf(1.0, Divino.adoracao(personagem))
	var atual := maxf(0.0, valor(personagem))
	var base := regra(dados_f, "cometa_forca_base", 100.0)
	var escala := _escala_destruicao(personagem, Supremo.carregar_dados())
	var cometa := _normalizar_cometa(estado(personagem).get("cometa", {}))
	var bruta := base * (atual / ador) * escala - float(cometa.get("dano_extra", 0.0))
	if ador >= atual:
		return 0.0
	return maxf(0.0, bruta)


static func pode_lancar_cometa(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	var estado_atual := estado(personagem)
	var cometa := _normalizar_cometa(estado_atual.get("cometa", {}))
	if bool(cometa.get("ativo", false)):
		return {"ok": false, "texto": "O cometa já está em rota."}
	var ultimo := float(estado_atual.get("ultimo_cometa", 0.0))
	var recarga := regra(dados_f, "cometa_recarga", 3600.0)
	if ultimo > 0.0 and agora - ultimo < recarga:
		return {
			"ok": false,
			"restante": recarga - (agora - ultimo),
			"texto": texto(dados_f, "cometa_cooldown") % (recarga - (agora - ultimo)),
		}
	var ador := Divino.adoracao(personagem)
	var atual := valor(personagem)
	var limiar := regra(dados_f, "limiar_cometa", 1.25)
	if atual < ador * limiar:
		return {"ok": false, "texto": texto(dados_f, "cometa_nao_liberado")}
	var alvo := Divino.planeta_id(personagem)
	return {
		"ok": true,
		"texto": "O Supremo pode lançar o Cometa Destruidor.",
		"alvo": alvo,
		"forca": _forca_cometa(personagem, dados_f),
		"adoracao": ador,
		"furia": atual,
	}


static func lancar_cometa(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	var checagem := pode_lancar_cometa(personagem, agora, dados_f)
	if not bool(checagem.get("ok", false)):
		return checagem
	var estado_atual := estado(personagem).duplicate(true)
	var alvo := str(checagem.get("alvo", Divino.planeta_id(personagem)))
	var duracao := maxf(10.0, regra(dados_f, "cometa_duracao", 600.0))
	estado_atual["cometa"] = {
		"ativo": true,
		"alvo": alvo,
		"inicio": agora,
		"fim": agora + duracao,
		"forca": float(checagem.get("forca", 0.0)),
		"dano_extra": 0.0,
		"salvo": false,
		"parcial": false,
		"resultado": "",
	}
	estado_atual["ultimo_cometa"] = agora
	personagem["furia"] = estado_atual
	var mensagem := texto(dados_f, "cometa") % [
		alvo, str(roundi(duracao)), formatar(float(checagem.get("forca", 0.0)))
	]
	_registrar_log(personagem, mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_f)
	return {"ok": true, "texto": mensagem, "cometa": estado_atual["cometa"]}


static func status_cometa(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	var cometa := _normalizar_cometa(estado(personagem).get("cometa", {}))
	if not bool(cometa.get("ativo", false)):
		return {
			"ativo": false,
			"resultado": str(cometa.get("resultado", "")),
			"salvo": bool(cometa.get("salvo", false)),
			"texto": texto(dados_f, "cometa_inativo"),
		}
	var restante := maxf(0.0, float(cometa.get("fim", 0.0)) - agora)
	var forca := _forca_cometa(personagem, dados_f)
	return {
		"ativo": true,
		"alvo": str(cometa.get("alvo", "")),
		"restante": restante,
		"forca": forca,
		"texto": texto(dados_f, "cometa") % [
			str(cometa.get("alvo", "")), str(roundi(restante)), formatar(forca)
		],
	}


static func _atualizar_forca_cometa(personagem: Dictionary, agora: float,
		dados: Dictionary) -> void:
	var estado_atual := estado(personagem).duplicate(true)
	var cometa := _normalizar_cometa(estado_atual.get("cometa", {}))
	if not bool(cometa.get("ativo", false)):
		return
	cometa["forca"] = _forca_cometa(personagem, dados)
	estado_atual["cometa"] = cometa
	personagem["furia"] = estado_atual


static func atualizar_cometa(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	var estado_atual := estado(personagem).duplicate(true)
	var cometa := _normalizar_cometa(estado_atual.get("cometa", {}))
	if not bool(cometa.get("ativo", false)):
		return {"ok": false, "resolvido": false, "texto": texto(dados_f, "cometa_inativo")}
	var forca := _forca_cometa(personagem, dados_f)
	cometa["forca"] = forca
	if forca <= 0.0 or Divino.adoracao(personagem) >= valor(personagem):
		cometa["ativo"] = false
		cometa["salvo"] = true
		cometa["resultado"] = "salvo"
		estado_atual["cometa"] = cometa
		personagem["furia"] = estado_atual
		var mensagem := texto(dados_f, "cometa_salvo") % str(cometa.get("alvo", ""))
		_registrar_log(personagem, mensagem)
		_registrar_historico(personagem, mensagem, agora, dados_f)
		return {"ok": true, "resolvido": true, "resultado": "salvo", "texto": mensagem}
	if agora < float(cometa.get("fim", 0.0)):
		estado_atual["cometa"] = cometa
		personagem["furia"] = estado_atual
		return {"ok": true, "resolvido": false, "texto": status_cometa(personagem, agora, dados_f).get("texto", "")}
	var parcial := forca < regra(dados_f, "cometa_limiar_parcial", 50.0)
	cometa["ativo"] = false
	cometa["parcial"] = parcial
	cometa["resultado"] = "parcial" if parcial else "destruido"
	estado_atual["cometa"] = cometa
	personagem["furia"] = estado_atual
	var destruicao := destruir_planeta(personagem, agora, parcial, dados_f)
	var mensagem := str(destruicao.get("texto", ""))
	_registrar_log(personagem, mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_f)
	return {
		"ok": true,
		"resolvido": true,
		"resultado": "parcial" if parcial else "destruido",
		"texto": mensagem,
		"destruicao": destruicao,
	}


static func atacar_cometa(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	var cometa := _normalizar_cometa(estado(personagem).get("cometa", {}))
	if not bool(cometa.get("ativo", false)):
		return {"ok": false, "texto": texto(dados_f, "cometa_inativo")}
	var custo := regra(dados_f, "cometa_custo_mana_ataque", 20.0)
	if not Divino.consumir_mana(personagem, custo):
		return {"ok": false, "texto": "Mana divina insuficiente."}
	var dano := regra(dados_f, "cometa_dano_ataque", 10.0)
	cometa["dano_extra"] = float(cometa.get("dano_extra", 0.0)) + dano
	var estado_atual := estado(personagem).duplicate(true)
	estado_atual["cometa"] = cometa
	personagem["furia"] = estado_atual
	_atualizar_forca_cometa(personagem, agora, dados_f)
	var mensagem := texto(dados_f, "ataque_cometa") % formatar(dano)
	_registrar_log(personagem, mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_f)
	return {"ok": true, "texto": mensagem, "forca": _forca_cometa(personagem, dados_f)}


# --- Destruição e migração ---

static func destruir_planeta(personagem: Dictionary, agora: float, parcial: bool,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	var catalogo := Inventario.carregar_catalogo()
	var planeta_antes: Dictionary = personagem.get("planeta", {}).duplicate(true)
	var nome_antes := str(planeta_antes.get("nome", planeta_antes.get("id", "planeta")))
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var nova_seed := rng.randi_range(1, 2147483000)
	var resultado := GeradorPlaneta.destruir_planeta(
		personagem, catalogo, nova_seed, parcial, int(agora)
	)
	var devolvidos := Progressao.redistribuir_pontos(personagem)
	var perda_variant: Variant = resultado.get("perda", {})
	var perda: Dictionary = perda_variant if perda_variant is Dictionary else {}
	var planeta_depois: Dictionary = personagem.get("planeta", {})
	var nome_depois := str(planeta_depois.get("nome", "Refúgio de Aether"))
	var mensagem := texto(dados_f, "cometa_parcial" if parcial else "cometa_destruido") % [
		nome_antes, int(perda.get("ouro_perdido", 0)), int(perda.get("itens_removidos", 0))
	]
	mensagem += " " + (texto(dados_f, "migracao") % [nome_antes, nome_depois, nova_seed])
	mensagem += " Atributos devolvidos: %d ponto(s)." % devolvidos
	var estado_atual := estado(personagem).duplicate(true)
	estado_atual["ultima_destruicao"] = agora
	estado_atual["planeta_destruido"] = nome_antes
	personagem["furia"] = estado_atual
	return {
		"ok": true,
		"texto": mensagem,
		"perda": perda,
		"devolvidos": devolvidos,
		"nova_seed": nova_seed,
		"planeta_antes": nome_antes,
		"planeta_depois": nome_depois,
	}


# --- Textos ---

static func texto_status(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	return texto(dados_f, "status") % [
		formatar(valor(personagem)), formatar(furia_maxima(dados_f)),
		formatar(bencao(personagem)), formatar(bencao_maxima(dados_f)),
		formatar(Divino.adoracao(personagem)),
	]


static func texto_hud(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_f)
	return texto(dados_f, "hud") % [
		formatar(valor(personagem)), formatar(furia_maxima(dados_f)),
		formatar(bencao(personagem)), formatar(Divino.adoracao(personagem)),
	]


static func texto_cometa(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> String:
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	return str(status_cometa(personagem, agora, dados_f).get("texto", ""))


static func texto_cometa_hud(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> String:
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	var status := status_cometa(personagem, agora, dados_f)
	if not bool(status.get("ativo", false)):
		return ""
	return texto(dados_f, "cometa_hud") % [
		str(roundi(float(status.get("restante", 0.0)))),
		formatar(float(status.get("forca", 0.0))),
	]


static func texto_perfil(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_f := dados if not dados.is_empty() else carregar_dados()
	var perfil := perfil_personagem(personagem, dados_f)
	var partes_furia := PackedStringArray()
	for item in perfil.get("furia", []):
		partes_furia.append(str(item))
	var partes_bencao := PackedStringArray()
	for item in perfil.get("bencao", []):
		partes_bencao.append(str(item))
	return texto(dados_f, "perfil") % [
		str(perfil.get("nome", "os Deuses")),
		", ".join(partes_furia),
		", ".join(partes_bencao),
	]


static func formatar(valor_entrada: float) -> String:
	var v := maxf(0.0, valor_entrada)
	if v >= 10.0:
		return "%d" % roundi(v)
	return "%.1f" % v
