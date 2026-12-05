# Divino — Mana, Adoração e Medo (Marco 24, Fase 2).
# Regras puras, sem cena e sem UI: o painel do reino em main.gd mostra os
# medidores e os botões de desastre/bênção.
#
# Regras do GDD (seção 6):
# - Todo desastre gera medo nos NPCs.
# - O medo aumenta a produção de madeira, comida e ouro, mas reduz a
#   Adoração (admiração pelo deus) e, com ela, a mana recebida.
# - Os NPCs só perdem medo depois das bênçãos.
# - A mana vem da Adoração e é compartilhada entre os planetas do deus.
# - Adoração e medo são separados por planeta: a penalidade só vale no
#   planeta onde o desastre foi usado.
#
# A Glória continua sendo a moeda premium (glory_system.gd); a admiração da
# Fase 2 usa o nome Adoração para não conflitar com ela.
extends RefCounted

const ARQUIVO_DADOS := "res://data/divino.json"
const PLANETA_PADRAO := "planeta_vale"

static var _cache: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/divino.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("Os dados divinos contêm JSON inválido.")
	return _cache


static func regra(dados: Dictionary, chave: String, padrao: float) -> float:
	var regras: Dictionary = dados.get("regras", {})
	return float(regras.get(chave, padrao))


# --- Planeta e estado persistido ---

static func planeta_id(personagem: Dictionary) -> String:
	var bruto: Variant = personagem.get("planeta", {})
	if bruto is Dictionary:
		var planeta: Dictionary = bruto
		var id := str(planeta.get("id", ""))
		if not id.is_empty():
			return id
	return PLANETA_PADRAO


static func divino(personagem: Dictionary) -> Dictionary:
	var bruto: Variant = personagem.get("divino", {})
	if bruto is Dictionary:
		return bruto
	return {}


static func planetas(personagem: Dictionary) -> Dictionary:
	var bruto: Variant = divino(personagem).get("planetas", {})
	if bruto is Dictionary:
		return bruto
	return {}


# Estado de um planeta. Sem id, usa o planeta atual do personagem.
static func estado_planeta(personagem: Dictionary, planeta: String = "") -> Dictionary:
	var pid := planeta if not planeta.is_empty() else planeta_id(personagem)
	var bruto: Variant = planetas(personagem).get(pid, {})
	if bruto is Dictionary:
		return bruto
	return {}


static func contar_coletores(personagem: Dictionary) -> int:
	var reino_variant: Variant = personagem.get("reino", {})
	if not reino_variant is Dictionary:
		return 0
	var reino: Dictionary = reino_variant
	var lista_variant: Variant = reino.get("coletores", [])
	if lista_variant is Array:
		var lista: Array = lista_variant
		return lista.size()
	return 0


static func mana_maxima(personagem: Dictionary, dados: Dictionary = {}) -> float:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	return regra(dados_divinos, "mana_base_maxima", 100.0) \
		+ regra(dados_divinos, "mana_por_coletor", 20.0) * float(contar_coletores(personagem))


# Garante o estado divino em qualquer save, inclusive nos anteriores ao
# Marco 24. A mana é compartilhada; Adoração e medo ficam por planeta.
static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if personagem.is_empty():
		return
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	var bruto: Variant = personagem.get("divino", {})
	var div: Dictionary = bruto if bruto is Dictionary else {}
	var maximo := mana_maxima(personagem, dados_divinos)
	div["mana"] = clampf(
		float(div.get("mana", regra(dados_divinos, "mana_inicial", 40.0))), 0.0, maximo
	)
	if float(div.get("ultima_atualizacao", 0.0)) <= 0.0:
		div["ultima_atualizacao"] = float(Time.get_unix_time_from_system())

	var planetas_variant: Variant = div.get("planetas", {})
	var planetas_dados: Dictionary = planetas_variant if planetas_variant is Dictionary else {}
	var pid := planeta_id(personagem)
	if not planetas_dados.has(pid):
		planetas_dados[pid] = _estado_novo(dados_divinos)
	var adoracao_maxima := regra(dados_divinos, "adoracao_maxima", 100.0)
	var medo_maximo := regra(dados_divinos, "medo_maximo", 100.0)
	for chave in planetas_dados.keys():
		var entrada_variant: Variant = planetas_dados[chave]
		var entrada: Dictionary = entrada_variant if entrada_variant is Dictionary else {}
		entrada["adoracao"] = clampf(
			float(entrada.get("adoracao", regra(dados_divinos, "adoracao_inicial", 50.0))),
			0.0, adoracao_maxima
		)
		entrada["medo"] = clampf(float(entrada.get("medo", 0.0)), 0.0, medo_maximo)
		entrada["ultimo_desastre"] = maxf(0.0, float(entrada.get("ultimo_desastre", 0.0)))
		entrada["ultima_bencao"] = maxf(0.0, float(entrada.get("ultima_bencao", 0.0)))
		entrada["ultimo_clima_desastre"] = maxf(
			0.0, float(entrada.get("ultimo_clima_desastre", 0.0))
		)
		entrada["ultimo_clima_bencao"] = maxf(
			0.0, float(entrada.get("ultimo_clima_bencao", 0.0))
		)
		planetas_dados[chave] = entrada
	div["planetas"] = planetas_dados
	personagem["divino"] = div


static func _estado_novo(dados: Dictionary) -> Dictionary:
	return {
		"adoracao": regra(dados, "adoracao_inicial", 50.0),
		"medo": 0.0,
		"ultimo_desastre": 0.0,
		"ultima_bencao": 0.0,
		"ultimo_clima_desastre": 0.0,
		"ultimo_clima_bencao": 0.0,
	}


# --- Medidores ---

static func mana(personagem: Dictionary) -> float:
	return maxf(0.0, float(divino(personagem).get("mana", 0.0)))


static func adoracao(personagem: Dictionary, planeta: String = "") -> float:
	return maxf(0.0, float(estado_planeta(personagem, planeta).get("adoracao", 0.0)))


static func medo(personagem: Dictionary, planeta: String = "") -> float:
	return maxf(0.0, float(estado_planeta(personagem, planeta).get("medo", 0.0)))


static func adoracao_maxima(dados: Dictionary = {}) -> float:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	return regra(dados_divinos, "adoracao_maxima", 100.0)


static func medo_maximo(dados: Dictionary = {}) -> float:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	return regra(dados_divinos, "medo_maximo", 100.0)


# Fração do bônus máximo de produção, de 0 a 1. Vale para madeira, comida e
# ouro; a mana não recebe bônus do medo.
static func fracao_medo(personagem: Dictionary, planeta: String = "", dados: Dictionary = {}) -> float:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	var maximo := medo_maximo(dados_divinos)
	if maximo <= 0.0:
		return 0.0
	return clampf(medo(personagem, planeta) / maximo, 0.0, 1.0)


# Bônus de produção por medo: até +50% com medo 100.
static func bonus_producao(personagem: Dictionary, planeta: String = "",
		dados: Dictionary = {}) -> float:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	return fracao_medo(personagem, planeta, dados_divinos) \
		* regra(dados_divinos, "medo_bonus_producao_maximo", 0.5)


# Penalidade de mana por medo: até -50% com medo 100.
static func penalidade_mana(personagem: Dictionary, planeta: String = "",
		dados: Dictionary = {}) -> float:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	return fracao_medo(personagem, planeta, dados_divinos) \
		* regra(dados_divinos, "medo_penalidade_mana", 0.5)


# --- Regeneração ---

static func adoracao_por_minuto(personagem: Dictionary, planeta: String = "",
		dados: Dictionary = {}) -> float:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	var base := regra(dados_divinos, "adoracao_regen_minuto", 2.0)
	var por_coletor := regra(dados_divinos, "adoracao_por_coletor_minuto", 0.5)
	var penalidade := regra(dados_divinos, "medo_penalidade_adoracao", 0.05)
	return base + por_coletor * float(contar_coletores(personagem)) \
		- penalidade * medo(personagem, planeta)


# A mana é compartilhada: soma a Adoração de todos os planetas, já com a
# penalidade de medo de cada um.
static func mana_por_minuto(personagem: Dictionary, dados: Dictionary = {}) -> float:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	var taxa := regra(dados_divinos, "mana_por_adoracao_minuto", 0.5)
	var total := 0.0
	var planetas_dados := planetas(personagem)
	for chave in planetas_dados.keys():
		var pid := str(chave)
		var fator := 1.0 - penalidade_mana(personagem, pid, dados_divinos)
		total += adoracao(personagem, pid) * maxf(0.0, fator)
	return taxa * total


# Acumula Adoração e mana desde a última chamada. O tempo offline é limitado
# pelo mesmo teto do reino.
static func atualizar(personagem: Dictionary, agora: float, dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_divinos)
	var div := divino(personagem)
	var ultima := float(div.get("ultima_atualizacao", 0.0))
	if ultima <= 0.0:
		div["ultima_atualizacao"] = agora
		return {"ok": false, "texto": "Adoração iniciada."}
	var decorrido := agora - ultima
	if decorrido <= 0.0:
		return {"ok": false, "texto": "Ainda não há tempo para regenerar."}
	decorrido = minf(decorrido, regra(dados_divinos, "limite_offline_segundos", 28800.0))

	var planetas_dados := planetas(personagem)
	var adoracao_max := regra(dados_divinos, "adoracao_maxima", 100.0)
	# A mana do intervalo usa a Adoração do início dele; depois a Adoração
	# evolui (sobe com a devoção e cai com o medo).
	var ganho_mana := mana_por_minuto(personagem, dados_divinos) * decorrido / 60.0
	for chave in planetas_dados.keys():
		var pid := str(chave)
		var entrada_variant: Variant = planetas_dados[chave]
		var entrada: Dictionary = entrada_variant if entrada_variant is Dictionary else {}
		var ganho := adoracao_por_minuto(personagem, pid, dados_divinos) * decorrido / 60.0
		entrada["adoracao"] = clampf(float(entrada.get("adoracao", 0.0)) + ganho, 0.0, adoracao_max)
		planetas_dados[chave] = entrada
	div["planetas"] = planetas_dados

	var maximo := mana_maxima(personagem, dados_divinos)
	div["mana"] = clampf(float(div.get("mana", 0.0)) + ganho_mana, 0.0, maximo)
	div["ultima_atualizacao"] = agora
	personagem["divino"] = div
	return {
		"ok": true,
		"segundos": decorrido,
		"mana": float(div["mana"]),
		"adoracao": adoracao(personagem),
	}


# --- Poderes básicos: desastre e bênção ---

# Verifica se o poder está pronto. tipo = "desastre" ou "bencao".
static func disponivel(personagem: Dictionary, tipo: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_divinos)
	var entrada := estado_planeta(personagem)
	if tipo == "desastre":
		var custo := regra(dados_divinos, "desastre_custo_mana", 30.0)
		var restante := _restante_recarga(entrada, "ultimo_desastre", agora,
			regra(dados_divinos, "desastre_recarga", 60.0))
		if restante > 0.0:
			return {"ok": false, "restante": restante,
				"texto": "Desastre em recarga (%.0f s)." % restante}
		if mana(personagem) < custo:
			return {"ok": false, "texto": "Mana insuficiente: %s de %s." % [
				formatar(mana(personagem)), formatar(custo)]}
		return {"ok": true, "texto": "Desastre pronto.", "custo": custo}
	if tipo == "bencao":
		var custo := regra(dados_divinos, "bencao_custo_mana", 20.0)
		var restante := _restante_recarga(entrada, "ultima_bencao", agora,
			regra(dados_divinos, "bencao_recarga", 60.0))
		if restante > 0.0:
			return {"ok": false, "restante": restante,
				"texto": "Bênção em recarga (%.0f s)." % restante}
		if mana(personagem) < custo:
			return {"ok": false, "texto": "Mana insuficiente: %s de %s." % [
				formatar(mana(personagem)), formatar(custo)]}
		return {"ok": true, "texto": "Bênção pronta.", "custo": custo}
	return {"ok": false, "texto": "Poder desconhecido."}


static func _restante_recarga(entrada: Dictionary, chave: String, agora: float,
		recarga: float) -> float:
	var ultimo := float(entrada.get(chave, 0.0))
	if ultimo <= 0.0:
		return 0.0
	return maxf(0.0, recarga - maxf(0.0, agora - ultimo))


# Desastre básico do Marco 24: +medo, -Adoração e custo de mana. Os poderes
# climáticos completos, com dano e largura por nível do deus, ficam no
# Marco 25.
static func registrar_desastre(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	var checagem := disponivel(personagem, "desastre", agora, dados_divinos)
	if not bool(checagem.get("ok", false)):
		return checagem
	atualizar(personagem, agora, dados_divinos)
	var div := divino(personagem)
	var entrada := estado_planeta(personagem)
	var medo_max := regra(dados_divinos, "medo_maximo", 100.0)
	var adoracao_max := regra(dados_divinos, "adoracao_maxima", 100.0)
	entrada["medo"] = clampf(
		float(entrada.get("medo", 0.0)) + regra(dados_divinos, "desastre_medo", 25.0),
		0.0, medo_max
	)
	entrada["adoracao"] = clampf(
		float(entrada.get("adoracao", 0.0)) - regra(dados_divinos, "desastre_adoracao", 10.0),
		0.0, adoracao_max
	)
	entrada["ultimo_desastre"] = agora
	_gravar_estado(personagem, div, entrada)
	var custo := regra(dados_divinos, "desastre_custo_mana", 30.0)
	div["mana"] = maxf(0.0, float(div.get("mana", 0.0)) - custo)
	personagem["divino"] = div
	return {
		"ok": true,
		"texto": "Desastre lançado: +%s de medo, -%s de Adoração." % [
			formatar(regra(dados_divinos, "desastre_medo", 25.0)),
			formatar(regra(dados_divinos, "desastre_adoracao", 10.0)),
		],
		"medo": float(entrada["medo"]),
		"adoracao": float(entrada["adoracao"]),
		"mana": float(div["mana"]),
	}


# Bênção básica do Marco 24: -medo, +Adoração e custo de mana. É a única
# forma de os NPCs perderem medo.
static func registrar_bencao(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	var checagem := disponivel(personagem, "bencao", agora, dados_divinos)
	if not bool(checagem.get("ok", false)):
		return checagem
	atualizar(personagem, agora, dados_divinos)
	var div := divino(personagem)
	var entrada := estado_planeta(personagem)
	var medo_max := regra(dados_divinos, "medo_maximo", 100.0)
	var adoracao_max := regra(dados_divinos, "adoracao_maxima", 100.0)
	entrada["medo"] = clampf(
		float(entrada.get("medo", 0.0)) - regra(dados_divinos, "bencao_medo", 25.0),
		0.0, medo_max
	)
	entrada["adoracao"] = clampf(
		float(entrada.get("adoracao", 0.0)) + regra(dados_divinos, "bencao_adoracao", 5.0),
		0.0, adoracao_max
	)
	entrada["ultima_bencao"] = agora
	_gravar_estado(personagem, div, entrada)
	var custo := regra(dados_divinos, "bencao_custo_mana", 20.0)
	div["mana"] = maxf(0.0, float(div.get("mana", 0.0)) - custo)
	personagem["divino"] = div
	return {
		"ok": true,
		"texto": "Bênção concedida: -%s de medo, +%s de Adoração." % [
			formatar(regra(dados_divinos, "bencao_medo", 25.0)),
			formatar(regra(dados_divinos, "bencao_adoracao", 5.0)),
		],
		"medo": float(entrada["medo"]),
		"adoracao": float(entrada["adoracao"]),
		"mana": float(div["mana"]),
	}


# Gasta mana divina compartilhada. Devolve false se não houver saldo.
static func consumir_mana(personagem: Dictionary, quantidade: float,
		dados: Dictionary = {}) -> bool:
	if personagem.is_empty():
		return false
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_divinos)
	var div := divino(personagem)
	var custo := maxf(0.0, quantidade)
	if float(div.get("mana", 0.0)) < custo:
		return false
	div["mana"] = float(div.get("mana", 0.0)) - custo
	personagem["divino"] = div
	return true


# Aplica medo e Adoração num planeta (o atual, se vazio). Usado pelos
# poderes climáticos e por qualquer evento divino futuro.
static func aplicar_efeito(personagem: Dictionary, medo_delta: float,
		adoracao_delta: float, planeta: String = "", dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {}
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_divinos)
	var div := divino(personagem)
	var entrada := estado_planeta(personagem, planeta)
	entrada["medo"] = clampf(
		float(entrada.get("medo", 0.0)) + medo_delta,
		0.0, regra(dados_divinos, "medo_maximo", 100.0)
	)
	entrada["adoracao"] = clampf(
		float(entrada.get("adoracao", 0.0)) + adoracao_delta,
		0.0, regra(dados_divinos, "adoracao_maxima", 100.0)
	)
	_gravar_estado(personagem, div, entrada, planeta)
	return {"medo": float(entrada["medo"]), "adoracao": float(entrada["adoracao"])}


static func marcar_cooldown_clima(personagem: Dictionary, modo: String, agora: float,
		planeta: String = "") -> void:
	if personagem.is_empty():
		return
	normalizar_personagem(personagem)
	var div := divino(personagem)
	var entrada := estado_planeta(personagem, planeta)
	var chave := "ultimo_clima_desastre" if modo == "desastre" else "ultimo_clima_bencao"
	entrada[chave] = maxf(0.0, agora)
	_gravar_estado(personagem, div, entrada, planeta)


static func restante_cooldown_clima(personagem: Dictionary, modo: String, agora: float,
		recarga: float, planeta: String = "") -> float:
	var entrada := estado_planeta(personagem, planeta)
	var chave := "ultimo_clima_desastre" if modo == "desastre" else "ultimo_clima_bencao"
	var ultimo := float(entrada.get(chave, 0.0))
	if ultimo <= 0.0:
		return 0.0
	return maxf(0.0, recarga - maxf(0.0, agora - ultimo))


static func _gravar_estado(personagem: Dictionary, div: Dictionary,
		entrada: Dictionary, planeta: String = "") -> void:
	var planetas_dados := planetas(personagem)
	var pid := planeta if not planeta.is_empty() else planeta_id(personagem)
	planetas_dados[pid] = entrada
	div["planetas"] = planetas_dados
	personagem["divino"] = div


# --- Textos de UI ---

static func texto_status(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	return "Adoração: %s/%s  |  Medo: %s/%s  |  Mana divina: %s/%s" % [
		formatar(adoracao(personagem)), formatar(adoracao_maxima(dados_divinos)),
		formatar(medo(personagem)), formatar(medo_maximo(dados_divinos)),
		formatar(mana(personagem)), formatar(mana_maxima(personagem, dados_divinos)),
	]


static func texto_efeito(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_divinos := dados if not dados.is_empty() else carregar_dados()
	var bonus := roundi(bonus_producao(personagem, "", dados_divinos) * 100.0)
	var penalidade := roundi(penalidade_mana(personagem, "", dados_divinos) * 100.0)
	return "Efeito do medo: +%d%% em madeira, comida e ouro; -%d%% na mana recebida." % [
		bonus, penalidade,
	]


static func formatar(valor: float) -> String:
	var v := maxf(0.0, valor)
	if v >= 10.0:
		return "%d" % roundi(v)
	return "%.1f" % v
