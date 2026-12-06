# Desafios dos Deuses e encontro de resistência com o Supremo (Marco 28B).
# Reúne as provas divinas semanais, o ranking por Adoração/Bênção/população,
# os templos e relíquias disputáveis, a coleta de cosmos e poeira estelar e
# a prova de resistência no núcleo. O Supremo continua NPC/mob invencível:
# o encontro não o derrota, apenas o afasta temporariamente.
# Sem cena própria: o painel do reino e o mapa galáctico chamam este sistema,
# e a Sala de Log registra as ações na categoria "desafios".
extends RefCounted

const ARQUIVO_DADOS := "res://data/desafios.json"
const ARQUIVO_DEUSES := "res://data/deuses.json"
const Ascensao = preload("res://scripts/ascension_system.gd")
const Divino = preload("res://scripts/divine_system.gd")
const Furia = preload("res://scripts/furia_system.gd")
const Gloria = preload("res://scripts/glory_system.gd")
const Mercado = preload("res://scripts/market_system.gd")
const Nave = preload("res://scripts/ship_system.gd")
const Reino = preload("res://scripts/reino_system.gd")
const Supremo = preload("res://scripts/supremo_system.gd")
const LogSystem = preload("res://scripts/log_system.gd")

static var _cache: Dictionary = {}
static var _cache_deuses: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/desafios.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("Os dados dos desafios contêm JSON inválido.")
	return _cache


static func carregar_deuses() -> Dictionary:
	if _cache_deuses.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DEUSES, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/deuses.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache_deuses = dados
		else:
			push_error("Os dados dos Deuses contêm JSON inválido.")
	return _cache_deuses


static func desafios_dados(dados: Dictionary) -> Dictionary:
	var bruto: Variant = dados.get("desafios", {})
	return bruto if bruto is Dictionary else {}


static func regra(dados: Dictionary, chave: String, padrao: float = 0.0) -> float:
	var regras: Dictionary = desafios_dados(dados).get("regras", {})
	return float(regras.get(chave, padrao))


static func texto(dados: Dictionary, chave: String) -> String:
	var textos: Dictionary = desafios_dados(dados).get("textos", {})
	return str(textos.get(chave, ""))


static func provas(dados: Dictionary) -> Array:
	var lista: Array = desafios_dados(dados).get("provas", [])
	return lista


static func prova_por_id(dados: Dictionary, prova_id: String) -> Dictionary:
	for entrada in provas(dados):
		if entrada is Dictionary and str((entrada as Dictionary).get("id", "")) == prova_id:
			return entrada
	return {}


static func templos(dados: Dictionary) -> Array:
	var lista: Array = desafios_dados(dados).get("templos", [])
	return lista


static func templo_por_id(dados: Dictionary, templo_id: String) -> Dictionary:
	for entrada in templos(dados):
		if entrada is Dictionary and str((entrada as Dictionary).get("id", "")) == templo_id:
			return entrada
	return {}


static func deuses(dados: Dictionary) -> Array:
	var lista: Array = dados.get("deuses", [])
	return lista


# --- Semana e estado persistido ---

static func semana_atual(agora: float, dados: Dictionary = {}) -> int:
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	var dias := maxf(1.0, regra(dados_d, "temporada_dias", 7.0))
	return int(floor(maxf(0.0, agora) / (dias * 86400.0)))


static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if personagem.is_empty():
		return
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	var bruto: Variant = personagem.get("desafios", {})
	var estado: Dictionary = bruto.duplicate(true) if bruto is Dictionary else {}
	estado["semana"] = int(estado.get("semana", -1))
	estado["recompensa_semana"] = int(estado.get("recompensa_semana", -1))
	estado["coleta_ultima"] = maxf(0.0, float(estado.get("coleta_ultima", 0.0)))
	estado["ultima_atualizacao"] = maxf(0.0, float(estado.get("ultima_atualizacao", 0.0)))

	var provas_estado: Dictionary = {}
	var bruto_provas: Variant = estado.get("provas", {})
	if bruto_provas is Dictionary:
		provas_estado = (bruto_provas as Dictionary).duplicate(true)
	for entrada in provas(dados_d):
		if not entrada is Dictionary:
			continue
		var prova: Dictionary = entrada
		var pid := str(prova.get("id", ""))
		if pid.is_empty():
			continue
		var meta := maxi(1, int(prova.get("meta", 1)))
		provas_estado[pid] = clampi(int(provas_estado.get(pid, 0)), 0, meta)
	estado["provas"] = provas_estado

	var concluidas: Array = []
	var bruto_concluidas: Variant = estado.get("concluidas", [])
	if bruto_concluidas is Array:
		for item in (bruto_concluidas as Array):
			var texto_id := str(item)
			if not texto_id.is_empty() and not concluidas.has(texto_id):
				concluidas.append(texto_id)
	estado["concluidas"] = concluidas

	var templos_estado: Dictionary = {}
	var bruto_templos: Variant = estado.get("templos", {})
	if bruto_templos is Dictionary:
		templos_estado = (bruto_templos as Dictionary).duplicate(true)
	for entrada in templos(dados_d):
		if not entrada is Dictionary:
			continue
		var templo: Dictionary = entrada
		var tid := str(templo.get("id", ""))
		if tid.is_empty():
			continue
		var t: Dictionary = {}
		var bruto_t: Variant = templos_estado.get(tid, {})
		if bruto_t is Dictionary:
			t = (bruto_t as Dictionary).duplicate(true)
		t["construido"] = bool(t.get("construido", false))
		t["reliquia"] = bool(t.get("reliquia", false))
		t["controle"] = str(t.get("controle", ""))
		t["construido_em"] = maxf(0.0, float(t.get("construido_em", 0.0)))
		t["disputa_ate"] = maxf(0.0, float(t.get("disputa_ate", 0.0)))
		templos_estado[tid] = t
	estado["templos"] = templos_estado

	var nucleo: Dictionary = {}
	var bruto_nucleo: Variant = estado.get("nucleo", {})
	if bruto_nucleo is Dictionary:
		nucleo = (bruto_nucleo as Dictionary).duplicate(true)
	nucleo["tentativas"] = maxi(0, int(nucleo.get("tentativas", 0)))
	nucleo["vitorias"] = maxi(0, int(nucleo.get("vitorias", 0)))
	nucleo["ultima"] = maxf(0.0, float(nucleo.get("ultima", 0.0)))
	nucleo["afastamento_ate"] = maxf(0.0, float(nucleo.get("afastamento_ate", 0.0)))
	nucleo["resistencia"] = maxi(0, int(nucleo.get("resistencia", 0)))
	estado["nucleo"] = nucleo

	estado["historico"] = _normalizar_historico(
		estado.get("historico", []), int(regra(dados_d, "historico_maximo", 20.0))
	)
	personagem["desafios"] = estado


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
	var bruto: Variant = personagem.get("desafios", {})
	return bruto if bruto is Dictionary else {}


static func progresso(personagem: Dictionary, prova_id: String) -> int:
	var bruto: Variant = estado(personagem).get("provas", {})
	if bruto is Dictionary:
		return maxi(0, int((bruto as Dictionary).get(prova_id, 0)))
	return 0


static func concluida(personagem: Dictionary, prova_id: String) -> bool:
	var lista: Variant = estado(personagem).get("concluidas", [])
	return lista is Array and (lista as Array).has(prova_id)


static func concluidas_na_semana(personagem: Dictionary) -> int:
	var lista: Variant = estado(personagem).get("concluidas", [])
	return (lista as Array).size() if lista is Array else 0


static func estado_templo(personagem: Dictionary, templo_id: String,
		dados: Dictionary = {}) -> Dictionary:
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var bruto: Variant = estado(personagem).get("templos", {})
	if bruto is Dictionary:
		var t_variant: Variant = (bruto as Dictionary).get(templo_id, {})
		if t_variant is Dictionary:
			return t_variant
	return {}


# --- Atualização semanal e disputas ---

static func atualizar(personagem: Dictionary, agora: float, dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var estado_atual := estado(personagem).duplicate(true)
	var semana := semana_atual(agora, dados_d)
	var resultado: Dictionary = {"ok": true, "nova_semana": false, "recompensa": {}}
	if int(estado_atual.get("semana", -1)) != semana:
		if int(estado_atual.get("semana", -1)) >= 0 \
				and int(estado_atual.get("recompensa_semana", -1)) < int(estado_atual.get("semana", -1)):
			var posicao := posicao_jogador(personagem, dados_d, agora)
			resultado["recompensa"] = _conceder_recompensa_temporada(
				personagem, posicao, agora, dados_d
			)
			# A recompensa grava Glória/histórico no personagem; relê o
			# estado para não sobrescrever o histórico recém-criado.
			estado_atual = estado(personagem).duplicate(true)
			estado_atual["recompensa_semana"] = int(estado_atual.get("semana", -1))
		estado_atual["semana"] = semana
		estado_atual["provas"] = {}
		estado_atual["concluidas"] = []
		personagem["desafios"] = estado_atual
		resultado["nova_semana"] = true
		var mensagem := texto(dados_d, "nova_semana")
		LogSystem.registrar(personagem, "desafios", mensagem)
		_registrar_historico(personagem, mensagem, agora, dados_d)

	# Templos: depois de uma hora sob controle do jogador, os rivais abrem
	# uma disputa; se o jogador não defender até o prazo, eles tomam o templo
	# e a relíquia é perdida.
	var templos_estado: Dictionary = estado(personagem).get("templos", {})
	var mudou := false
	for entrada in templos(dados_d):
		if not entrada is Dictionary:
			continue
		var templo: Dictionary = entrada
		var tid := str(templo.get("id", ""))
		var t_variant: Variant = templos_estado.get(tid, {})
		if not t_variant is Dictionary:
			continue
		var t: Dictionary = t_variant
		if not bool(t.get("construido", false)):
			continue
		if str(t.get("controle", "")) != "jogador":
			continue
		var construido_em := float(t.get("construido_em", 0.0))
		var disputa_ate := float(t.get("disputa_ate", 0.0))
		if disputa_ate <= 0.0 and construido_em > 0.0 and agora - construido_em >= 3600.0:
			t["disputa_ate"] = agora + regra(dados_d, "disputa_horas", 24.0) * 3600.0
			templos_estado[tid] = t
			mudou = true
		elif disputa_ate > 0.0 and agora >= disputa_ate:
			t["controle"] = "rivais"
			t["reliquia"] = false
			t["disputa_ate"] = 0.0
			templos_estado[tid] = t
			mudou = true
			var mensagem_perda := texto(dados_d, "templo_perdido") % str(templo.get("nome", tid))
			LogSystem.registrar(personagem, "desafios", mensagem_perda)
			_registrar_historico(personagem, mensagem_perda, agora, dados_d)
	if mudou:
		var estado_novo := estado(personagem).duplicate(true)
		estado_novo["templos"] = templos_estado
		estado_novo["ultima_atualizacao"] = agora
		personagem["desafios"] = estado_novo
	return resultado


static func _registrar_historico(personagem: Dictionary, mensagem: String,
		agora: float, dados: Dictionary) -> void:
	var estado_atual := estado(personagem).duplicate(true)
	var historico: Array = estado_atual.get("historico", [])
	historico.append({"em": int(maxf(0.0, agora)), "texto": mensagem})
	var maximo := int(regra(dados, "historico_maximo", 20.0))
	if historico.size() > maximo:
		historico = historico.slice(historico.size() - maximo, historico.size())
	estado_atual["historico"] = historico
	personagem["desafios"] = estado_atual


# --- Provas semanais ---

static func registrar_progresso(personagem: Dictionary, tipo: String, quantidade: float,
		agora: float, dados: Dictionary = {}, alvo: String = "") -> Dictionary:
	if personagem.is_empty() or tipo.is_empty() or quantidade <= 0.0:
		return {"ok": false, "texto": "Progresso inválido."}
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var estado_atual := estado(personagem).duplicate(true)
	var provas_estado: Dictionary = estado_atual.get("provas", {})
	var concluidas: Array = estado_atual.get("concluidas", [])
	var novas: Array = []
	for entrada in provas(dados_d):
		if not entrada is Dictionary:
			continue
		var prova: Dictionary = entrada
		var pid := str(prova.get("id", ""))
		if pid.is_empty() or concluidas.has(pid):
			continue
		if str(prova.get("tipo", "")) != tipo:
			continue
		var alvo_prova := str(prova.get("alvo", ""))
		if not alvo_prova.is_empty() and not alvo.is_empty() and alvo_prova != alvo:
			continue
		var meta := maxi(1, int(prova.get("meta", 1)))
		var atual := int(provas_estado.get(pid, 0))
		var novo := mini(meta, atual + int(round(quantidade)))
		provas_estado[pid] = novo
		if novo >= meta:
			concluidas.append(pid)
			_conceder_recompensa_prova(personagem, prova, agora, dados_d)
			novas.append(pid)
	estado_atual["provas"] = provas_estado
	estado_atual["concluidas"] = concluidas
	personagem["desafios"] = estado_atual
	if novas.is_empty():
		return {"ok": true, "concluidas": [], "texto": "Progresso registrado."}
	var partes := PackedStringArray()
	for item in novas:
		partes.append(str(item))
	return {"ok": true, "concluidas": novas, "texto": "Prova(s) concluída(s): %s" % ", ".join(partes)}


static func _conceder_recompensa_prova(personagem: Dictionary, prova: Dictionary,
		agora: float, dados: Dictionary) -> void:
	var recompensa_variant: Variant = prova.get("recompensa", {})
	var recompensa: Dictionary = recompensa_variant if recompensa_variant is Dictionary else {}
	var gloria := maxi(0, int(recompensa.get("gloria", 0)))
	var adoracao := maxf(0.0, float(recompensa.get("adoracao", 0.0)))
	var cosmos := maxf(0.0, float(recompensa.get("cosmos", 0.0)))
	var poeira := maxf(0.0, float(recompensa.get("poeira", 0.0)))
	var bencao := maxf(0.0, float(recompensa.get("bencao", 0.0)))
	if gloria > 0:
		Gloria.adicionar(personagem, gloria)
	if adoracao > 0.0:
		Divino.aplicar_efeito(personagem, 0.0, adoracao, Divino.planeta_id(personagem))
	if cosmos > 0.0 or poeira > 0.0:
		Supremo.registrar_coleta(personagem, cosmos, poeira)
	if bencao > 0.0:
		Furia.adicionar_bencao(personagem, bencao, carregar_dados_furia())
	var partes := PackedStringArray()
	if gloria > 0:
		partes.append("%d Glória" % gloria)
	if adoracao > 0.0:
		partes.append("%s Adoração" % formatar(adoracao))
	if cosmos > 0.0:
		partes.append("%s cosmos" % formatar(cosmos))
	if poeira > 0.0:
		partes.append("%s poeira" % formatar(poeira))
	if bencao > 0.0:
		partes.append("%s Bênção" % formatar(bencao))
	var mensagem := texto(dados, "prova_concluida") % [
		str(prova.get("nome", prova.get("id", "Prova"))), ", ".join(partes)
	]
	LogSystem.registrar(personagem, "desafios", mensagem)
	_registrar_historico(personagem, mensagem, agora, dados)


static func carregar_dados_furia() -> Dictionary:
	return Furia.carregar_dados()


# --- Ranking divino ---

static func ranking_divino(personagem: Dictionary, dados: Dictionary = {},
		agora: float = 0.0) -> Array:
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var semana := semana_atual(agora, dados_d)
	var peso_ador := regra(dados_d, "peso_adoracao", 1.0)
	var peso_bencao := regra(dados_d, "peso_bencao", 1.0)
	var peso_pop := regra(dados_d, "peso_populacao", 2.0)
	var lista: Array = []
	var indice := 0
	for entrada in deuses(carregar_deuses()):
		if not entrada is Dictionary:
			continue
		var deus: Dictionary = entrada
		var rng := RandomNumberGenerator.new()
		rng.seed = semana * 1000 + indice * 97 + absi(hash(str(deus.get("nome", ""))))
		var ador := 30.0 + rng.randf_range(0.0, 50.0)
		var benc := 10.0 + rng.randf_range(0.0, 40.0)
		var pop := 2 + rng.randi_range(0, 6)
		var pontos := ador * peso_ador + benc * peso_bencao + float(pop) * peso_pop
		lista.append({
			"nome": str(deus.get("nome", "Deus")),
			"raca_id": str(deus.get("raca_id", "")),
			"adoracao": ador,
			"bencao": benc,
			"populacao": pop,
			"pontuacao": pontos,
			"jogador": false,
		})
		indice += 1
	var ador_p := Divino.adoracao(personagem)
	var benc_p := Furia.bencao(personagem)
	var pop_p := Reino.populacao(personagem)
	var pontos_p := ador_p * peso_ador + benc_p * peso_bencao + float(pop_p) * peso_pop
	lista.append({
		"nome": str(personagem.get("nome", "Você")),
		"raca_id": str(personagem.get("raca_id", "")),
		"adoracao": ador_p,
		"bencao": benc_p,
		"populacao": pop_p,
		"pontuacao": pontos_p,
		"jogador": true,
	})
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("pontuacao", 0.0)) > float(b.get("pontuacao", 0.0))
	)
	for i in lista.size():
		(lista[i] as Dictionary)["posicao"] = i + 1
	return lista


static func posicao_jogador(personagem: Dictionary, dados: Dictionary = {},
		agora: float = 0.0) -> int:
	for entrada in ranking_divino(personagem, dados, agora):
		if entrada is Dictionary and bool((entrada as Dictionary).get("jogador", false)):
			return int((entrada as Dictionary).get("posicao", 0))
	return 0


static func _conceder_recompensa_temporada(personagem: Dictionary, posicao: int,
		agora: float, dados: Dictionary) -> Dictionary:
	if posicao < 1 or posicao > 3:
		return {"ok": false, "texto": texto(dados, "temporada_sem_recompensa")}
	var gloria := int(regra(dados, "recompensa_temporada_%d_gloria" % posicao, 0.0))
	var cosmos := regra(dados, "recompensa_temporada_%d_cosmos" % posicao, 0.0)
	var poeira := regra(dados, "recompensa_temporada_%d_poeira" % posicao, 0.0)
	if gloria > 0:
		Gloria.adicionar(personagem, gloria)
	if cosmos > 0.0 or poeira > 0.0:
		Supremo.registrar_coleta(personagem, cosmos, poeira)
	var mensagem := texto(dados, "temporada_recompensa") % [posicao, gloria]
	LogSystem.registrar(personagem, "desafios", mensagem)
	_registrar_historico(personagem, mensagem, agora, dados)
	return {"ok": true, "texto": mensagem, "posicao": posicao, "gloria": gloria}


static func reclamar_recompensa_temporada(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var estado_atual := estado(personagem).duplicate(true)
	var semana := semana_atual(agora, dados_d)
	if int(estado_atual.get("recompensa_semana", -1)) >= semana:
		return {"ok": false, "texto": texto(dados_d, "temporada_sem_recompensa")}
	var posicao := posicao_jogador(personagem, dados_d, agora)
	var resultado := _conceder_recompensa_temporada(personagem, posicao, agora, dados_d)
	estado_atual["recompensa_semana"] = semana
	personagem["desafios"] = estado_atual
	return resultado


# --- Coleta de cosmos e poeira estelar ---

static func pode_coletar_cosmos(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var ultima := float(estado(personagem).get("coleta_ultima", 0.0))
	var recarga := regra(dados_d, "coleta_recarga", 1800.0)
	if ultima > 0.0 and agora - ultima < recarga:
		return {
			"ok": false,
			"restante": recarga - (agora - ultima),
			"texto": texto(dados_d, "coleta_recarga") % (recarga - (agora - ultima)),
		}
	return {"ok": true, "texto": "Coleta estelar pronta."}


static func coletar_cosmos(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var checagem := pode_coletar_cosmos(personagem, agora, dados_d)
	if not bool(checagem.get("ok", false)):
		return checagem
	var cosmos := regra(dados_d, "coleta_cosmos", 5.0)
	var poeira := regra(dados_d, "coleta_poeira", 5.0)
	Supremo.registrar_coleta(personagem, cosmos, poeira)
	var estado_atual := estado(personagem).duplicate(true)
	estado_atual["coleta_ultima"] = agora
	personagem["desafios"] = estado_atual
	var mensagem := texto(dados_d, "coleta") % [formatar(cosmos), formatar(poeira)]
	LogSystem.registrar(personagem, "desafios", mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_d)
	registrar_progresso(personagem, "coleta", cosmos, agora, dados_d)
	return {"ok": true, "texto": mensagem, "cosmos": cosmos, "poeira": poeira}


# --- Templos e relíquias ---

static func construir_templo(personagem: Dictionary, templo_id: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var templo := templo_por_id(dados_d, templo_id)
	if templo.is_empty():
		return {"ok": false, "texto": "Templo desconhecido."}
	var estado_t := estado_templo(personagem, templo_id, dados_d)
	if bool(estado_t.get("construido", false)):
		return {"ok": false, "texto": "Esse templo já foi construído."}
	var custo_ouro := int(regra(dados_d, "templo_custo_ouro", 500.0))
	var custo_gloria := int(regra(dados_d, "templo_custo_gloria", 10.0))
	if Mercado.ouro(personagem) < custo_ouro or Gloria.gloria(personagem) < custo_gloria:
		return {"ok": false, "texto": texto(dados_d, "templo_sem_recurso")}
	Mercado.gastar_ouro(personagem, custo_ouro)
	Gloria.gastar(personagem, custo_gloria)
	var estado_atual := estado(personagem).duplicate(true)
	var templos_estado: Dictionary = estado_atual.get("templos", {})
	templos_estado[templo_id] = {
		"construido": true,
		"reliquia": false,
		"controle": "jogador",
		"construido_em": agora,
		"disputa_ate": agora + regra(dados_d, "disputa_horas", 24.0) * 3600.0,
	}
	estado_atual["templos"] = templos_estado
	personagem["desafios"] = estado_atual
	var mensagem := texto(dados_d, "templo_construido") % str(templo.get("nome", templo_id))
	LogSystem.registrar(personagem, "desafios", mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_d)
	registrar_progresso(personagem, "templo", 1.0, agora, dados_d)
	return {"ok": true, "texto": mensagem, "templo": templo}


static func tomar_templo(personagem: Dictionary, templo_id: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var templo := templo_por_id(dados_d, templo_id)
	if templo.is_empty():
		return {"ok": false, "texto": "Templo desconhecido."}
	var estado_t := estado_templo(personagem, templo_id, dados_d)
	if not bool(estado_t.get("construido", false)):
		return {"ok": false, "texto": "Construa o templo primeiro."}
	if str(estado_t.get("controle", "")) == "jogador":
		return {"ok": false, "texto": "O templo já está sob seu controle."}
	var custo_ouro := int(regra(dados_d, "templo_custo_ouro", 500.0))
	if Mercado.ouro(personagem) < custo_ouro:
		return {"ok": false, "texto": texto(dados_d, "templo_sem_recurso")}
	Mercado.gastar_ouro(personagem, custo_ouro)
	var estado_atual := estado(personagem).duplicate(true)
	var templos_estado: Dictionary = estado_atual.get("templos", {})
	var t: Dictionary = estado_t.duplicate(true)
	t["controle"] = "jogador"
	t["reliquia"] = false
	t["disputa_ate"] = agora + regra(dados_d, "disputa_horas", 24.0) * 3600.0
	templos_estado[templo_id] = t
	estado_atual["templos"] = templos_estado
	personagem["desafios"] = estado_atual
	var mensagem := "Templo retomado: %s." % str(templo.get("nome", templo_id))
	LogSystem.registrar(personagem, "desafios", mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_d)
	return {"ok": true, "texto": mensagem, "templo": templo}


static func coletar_reliquia(personagem: Dictionary, templo_id: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var templo := templo_por_id(dados_d, templo_id)
	if templo.is_empty():
		return {"ok": false, "texto": "Templo desconhecido."}
	var estado_t := estado_templo(personagem, templo_id, dados_d)
	if not bool(estado_t.get("construido", false)):
		return {"ok": false, "texto": "Construa o templo primeiro."}
	if str(estado_t.get("controle", "")) != "jogador":
		return {"ok": false, "texto": "Os rivais controlam esse templo."}
	if bool(estado_t.get("reliquia", false)):
		return {"ok": false, "texto": "A relíquia já foi coletada."}
	var custo_cosmos := regra(dados_d, "reliquia_custo_cosmos", 5.0)
	var custo_poeira := regra(dados_d, "reliquia_custo_poeira", 5.0)
	if not Supremo.gastar_recursos(personagem, custo_cosmos, custo_poeira):
		return {"ok": false, "texto": texto(dados_d, "reliquia_sem_recurso")}
	var bonus_adoracao := maxf(0.0, float(templo.get("bonus_adoracao", 0.0)))
	var bonus_bencao := maxf(0.0, float(templo.get("bonus_bencao", 0.0)))
	if bonus_adoracao > 0.0:
		Divino.aplicar_efeito(personagem, 0.0, bonus_adoracao, Divino.planeta_id(personagem))
	if bonus_bencao > 0.0:
		Furia.adicionar_bencao(personagem, bonus_bencao, carregar_dados_furia())
	var estado_atual := estado(personagem).duplicate(true)
	var templos_estado: Dictionary = estado_atual.get("templos", {})
	var t: Dictionary = estado_t.duplicate(true)
	t["reliquia"] = true
	templos_estado[templo_id] = t
	estado_atual["templos"] = templos_estado
	personagem["desafios"] = estado_atual
	var mensagem := texto(dados_d, "reliquia_coletada") % str(templo.get("reliquia", templo_id))
	LogSystem.registrar(personagem, "desafios", mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_d)
	if bonus_adoracao > 0.0:
		registrar_progresso(personagem, "adoracao", bonus_adoracao, agora, dados_d)
	return {"ok": true, "texto": mensagem, "templo": templo}


static func defender_templo(personagem: Dictionary, templo_id: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var templo := templo_por_id(dados_d, templo_id)
	if templo.is_empty():
		return {"ok": false, "texto": "Templo desconhecido."}
	var estado_t := estado_templo(personagem, templo_id, dados_d)
	if not bool(estado_t.get("construido", false)):
		return {"ok": false, "texto": "Construa o templo primeiro."}
	if float(estado_t.get("disputa_ate", 0.0)) <= 0.0:
		return {"ok": false, "texto": "Esse templo não está em disputa."}
	var custo_ouro := int(regra(dados_d, "defesa_custo_ouro", 200.0))
	if Mercado.ouro(personagem) < custo_ouro:
		return {"ok": false, "texto": texto(dados_d, "templo_sem_recurso")}
	Mercado.gastar_ouro(personagem, custo_ouro)
	var estado_atual := estado(personagem).duplicate(true)
	var templos_estado: Dictionary = estado_atual.get("templos", {})
	var t: Dictionary = estado_t.duplicate(true)
	t["controle"] = "jogador"
	t["disputa_ate"] = 0.0
	templos_estado[templo_id] = t
	estado_atual["templos"] = templos_estado
	personagem["desafios"] = estado_atual
	var mensagem := texto(dados_d, "templo_defendido") % str(templo.get("nome", templo_id))
	LogSystem.registrar(personagem, "desafios", mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_d)
	return {"ok": true, "texto": mensagem, "templo": templo}


# --- Encontro de resistência no núcleo ---

static func config_encontro_nucleo(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	if not Ascensao.concluida(personagem):
		return {"ok": false, "texto": texto(dados_d, "nucleo_bloqueado")}
	Nave.normalizar_personagem(personagem)
	if not bool(Nave.estado(personagem).get("nucleo_alcancado", false)):
		return {"ok": false, "texto": texto(dados_d, "nucleo_bloqueado")}
	var nucleo: Dictionary = estado(personagem).get("nucleo", {})
	var afastamento := float(nucleo.get("afastamento_ate", 0.0))
	if afastamento > agora:
		return {
			"ok": false,
			"texto": texto(dados_d, "nucleo_afastado") % int(afastamento),
			"afastamento_ate": afastamento,
		}
	var nivel := maxi(1, int(personagem.get("nivel", 1)))
	var dano := int(regra(dados_d, "nucleo_dano_base", 30.0)
		+ regra(dados_d, "nucleo_dano_por_nivel", 1.5) * float(nivel))
	var turnos := maxi(1, int(regra(dados_d, "nucleo_turnos", 5.0)))
	var config := {
		"nome": "O Supremo",
		"vida": 999999,
		"dano": dano,
		"recompensa_xp": 0,
		"escala": 2.5,
		"cor": "ff8a5c",
		"visual": "supremo",
		"tipo": "nucleo",
		"invencivel": true,
		"turnos_resistencia": turnos,
		"cena_retorno": "res://scenes/Main.tscn",
		"id": "nucleo_supremo",
		"mob_id": "supremo",
	}
	return {"ok": true, "texto": texto(dados_d, "nucleo_pronto"), "config": config, "turnos": turnos}


static func registrar_vitoria_nucleo(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var estado_atual := estado(personagem).duplicate(true)
	var nucleo: Dictionary = estado_atual.get("nucleo", {})
	nucleo["vitorias"] = maxi(0, int(nucleo.get("vitorias", 0))) + 1
	nucleo["ultima"] = agora
	nucleo["resistencia"] = maxi(0, int(nucleo.get("resistencia", 0))) + 1
	var horas := regra(dados_d, "nucleo_afastamento_horas", 24.0)
	nucleo["afastamento_ate"] = agora + horas * 3600.0
	estado_atual["nucleo"] = nucleo
	personagem["desafios"] = estado_atual
	var gloria := maxi(0, int(regra(dados_d, "nucleo_recompensa_gloria", 25.0)))
	var cosmos := regra(dados_d, "nucleo_recompensa_cosmos", 10.0)
	var poeira := regra(dados_d, "nucleo_recompensa_poeira", 10.0)
	var adoracao := regra(dados_d, "nucleo_recompensa_adoracao", 5.0)
	var bencao := regra(dados_d, "nucleo_recompensa_bencao", 3.0)
	if gloria > 0:
		Gloria.adicionar(personagem, gloria)
	if cosmos > 0.0 or poeira > 0.0:
		Supremo.registrar_coleta(personagem, cosmos, poeira)
	if adoracao > 0.0:
		Divino.aplicar_efeito(personagem, 0.0, adoracao, Divino.planeta_id(personagem))
	if bencao > 0.0:
		Furia.adicionar_bencao(personagem, bencao, carregar_dados_furia())
	var mensagem := texto(dados_d, "nucleo_vitoria") % int(horas)
	LogSystem.registrar(personagem, "desafios", mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_d)
	registrar_progresso(personagem, "nucleo", 1.0, agora, dados_d)
	return {
		"ok": true,
		"texto": mensagem,
		"gloria": gloria,
		"afastamento_ate": nucleo["afastamento_ate"],
	}


static func registrar_derrota_nucleo(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var estado_atual := estado(personagem).duplicate(true)
	var nucleo: Dictionary = estado_atual.get("nucleo", {})
	nucleo["tentativas"] = maxi(0, int(nucleo.get("tentativas", 0))) + 1
	nucleo["ultima"] = agora
	estado_atual["nucleo"] = nucleo
	personagem["desafios"] = estado_atual
	var mensagem := texto(dados_d, "nucleo_derrota")
	LogSystem.registrar(personagem, "desafios", mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_d)
	return {"ok": true, "texto": mensagem}


static func status_nucleo(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	if not Ascensao.concluida(personagem):
		return {"ok": false, "texto": texto(dados_d, "nucleo_bloqueado")}
	Nave.normalizar_personagem(personagem)
	if not bool(Nave.estado(personagem).get("nucleo_alcancado", false)):
		return {"ok": false, "texto": texto(dados_d, "sem_nave")}
	var nucleo: Dictionary = estado(personagem).get("nucleo", {})
	var afastamento := float(nucleo.get("afastamento_ate", 0.0))
	if afastamento > agora:
		return {
			"ok": false,
			"texto": texto(dados_d, "nucleo_afastado") % int(afastamento),
			"afastamento_ate": afastamento,
		}
	return {
		"ok": true,
		"texto": texto(dados_d, "nucleo_pronto"),
		"vitorias": int(nucleo.get("vitorias", 0)),
		"tentativas": int(nucleo.get("tentativas", 0)),
	}


# --- Textos ---

static func texto_status(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	return texto(dados_d, "status") % [
		concluidas_na_semana(personagem),
		formatar(Supremo.cosmos(personagem)),
		formatar(Supremo.poeira(personagem)),
	]


static func texto_hud(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	return texto(dados_d, "hud") % [
		concluidas_na_semana(personagem),
		provas(dados_d).size(),
		posicao_jogador(personagem, dados_d, float(Time.get_unix_time_from_system())),
	]


static func texto_provas(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var linhas := PackedStringArray()
	for entrada in provas(dados_d):
		if not entrada is Dictionary:
			continue
		var prova: Dictionary = entrada
		var pid := str(prova.get("id", ""))
		var meta := maxi(1, int(prova.get("meta", 1)))
		var atual := progresso(personagem, pid)
		var sufixo := " — concluída" if concluida(personagem, pid) else ""
		linhas.append(texto(dados_d, "prova_linha") % [
			str(prova.get("nome", pid)), atual, meta, sufixo
		])
	return texto(dados_d, "provas") % "\n".join(linhas)


static func texto_ranking(personagem: Dictionary, dados: Dictionary = {},
		agora: float = 0.0) -> String:
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	var linhas := PackedStringArray()
	for entrada in ranking_divino(personagem, dados_d, agora):
		if not entrada is Dictionary:
			continue
		var item: Dictionary = entrada
		var sufixo := " (você)" if bool(item.get("jogador", false)) else ""
		linhas.append(texto(dados_d, "ranking_linha") % [
			int(item.get("posicao", 0)),
			str(item.get("nome", "Deus")),
			formatar(float(item.get("pontuacao", 0.0))),
			sufixo,
		])
	return texto(dados_d, "ranking") % "\n".join(linhas)


static func texto_templos(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_d := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_d)
	var linhas := PackedStringArray()
	for entrada in templos(dados_d):
		if not entrada is Dictionary:
			continue
		var templo: Dictionary = entrada
		var tid := str(templo.get("id", ""))
		var estado_t := estado_templo(personagem, tid, dados_d)
		var situacao := "não construído"
		if bool(estado_t.get("construido", false)):
			if str(estado_t.get("controle", "")) != "jogador":
				situacao = "controlado pelos rivais"
			elif bool(estado_t.get("reliquia", false)):
				situacao = "relíquia coletada"
			elif float(estado_t.get("disputa_ate", 0.0)) > 0.0:
				situacao = "em disputa"
			else:
				situacao = "sob seu controle"
		linhas.append(texto(dados_d, "templo_linha") % [
			str(templo.get("nome", tid)), situacao,
			" — relíquia: %s" % str(templo.get("reliquia", "")) if bool(estado_t.get("reliquia", false)) else "",
		])
	return texto(dados_d, "templos") % "\n".join(linhas)


static func formatar(valor_entrada: float) -> String:
	var v := maxf(0.0, valor_entrada)
	if v >= 10.0:
		return "%d" % roundi(v)
	return "%.1f" % v
