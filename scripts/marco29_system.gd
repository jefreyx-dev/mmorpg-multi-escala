# Camada local do Marco 29: NPC automático offline (IDLE), súplicas ao
# Supremo e mercado entre jogadores simulado. O multiplayer online real
# depende de servidor (Godot multiplayer ou Nakama) e não é falsificado aqui:
# o sistema apenas documenta a pendência e entrega o que funciona em uma
# build single-player.
# Sem cena própria: o painel do reino mostra o NPC offline, as súplicas e o
# mercado, e a Sala de Log registra as ações na categoria "marco29".
extends RefCounted

const ARQUIVO_DADOS := "res://data/marco29.json"
const Divino = preload("res://scripts/divine_system.gd")
const Furia = preload("res://scripts/furia_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
const Mercado = preload("res://scripts/market_system.gd")
const Progressao = preload("res://scripts/character_progression.gd")
const Reino = preload("res://scripts/reino_system.gd")
const LogSystem = preload("res://scripts/log_system.gd")

static var _cache: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/marco29.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("Os dados do Marco 29 contêm JSON inválido.")
	return _cache


static func marco_dados(dados: Dictionary) -> Dictionary:
	var bruto: Variant = dados.get("marco29", {})
	return bruto if bruto is Dictionary else {}


static func regra(dados: Dictionary, chave: String, padrao: float = 0.0) -> float:
	var regras: Dictionary = marco_dados(dados).get("regras", {})
	return float(regras.get(chave, padrao))


static func texto(dados: Dictionary, chave: String) -> String:
	var textos: Dictionary = marco_dados(dados).get("textos", {})
	return str(textos.get(chave, ""))


static func suplicas(dados: Dictionary) -> Array:
	var lista: Array = marco_dados(dados).get("suplicas", [])
	return lista


static func suplica_por_id(dados: Dictionary, suplica_id: String) -> Dictionary:
	for entrada in suplicas(dados):
		if entrada is Dictionary and str((entrada as Dictionary).get("id", "")) == suplica_id:
			return entrada
	return {}


static func vendedores(dados: Dictionary) -> Array:
	var lista: Array = marco_dados(dados).get("vendedores", [])
	return lista


# --- Estado persistido ---

static func _dia_atual(agora: float) -> int:
	return int(floor(maxf(0.0, agora) / 86400.0))


static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if personagem.is_empty():
		return
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	var bruto: Variant = personagem.get("marco29", {})
	var estado: Dictionary = bruto.duplicate(true) if bruto is Dictionary else {}
	estado["dia"] = maxi(0, int(estado.get("dia", 0)))
	estado["suplicas_hoje"] = maxi(0, int(estado.get("suplicas_hoje", 0)))
	estado["vendas_hoje"] = maxi(0, int(estado.get("vendas_hoje", 0)))
	estado["ultima_atualizacao"] = maxf(0.0, float(estado.get("ultima_atualizacao", 0.0)))
	estado["total_offline"] = maxf(0.0, float(estado.get("total_offline", 0.0)))

	var pendente_variant: Variant = estado.get("pendente", {})
	var pendente: Dictionary = pendente_variant.duplicate(true) if pendente_variant is Dictionary else {}
	pendente["segundos"] = maxf(0.0, float(pendente.get("segundos", 0.0)))
	pendente["ouro"] = maxi(0, int(pendente.get("ouro", 0)))
	pendente["xp"] = maxi(0, int(pendente.get("xp", 0)))
	pendente["madeira"] = maxf(0.0, float(pendente.get("madeira", 0.0)))
	pendente["comida"] = maxf(0.0, float(pendente.get("comida", 0.0)))
	pendente["mana"] = maxf(0.0, float(pendente.get("mana", 0.0)))
	estado["pendente"] = pendente

	var mercado_variant: Variant = estado.get("mercado", {})
	var mercado: Dictionary = mercado_variant.duplicate(true) if mercado_variant is Dictionary else {}
	mercado["dia"] = maxi(0, int(mercado.get("dia", 0)))
	mercado["ultima_geracao"] = maxf(0.0, float(mercado.get("ultima_geracao", 0.0)))
	var ofertas_variant: Variant = mercado.get("ofertas", [])
	var ofertas: Array = ofertas_variant if ofertas_variant is Array else []
	mercado["ofertas"] = ofertas
	estado["mercado"] = mercado

	estado["historico"] = _normalizar_historico(
		estado.get("historico", []), int(regra(dados_m, "historico_maximo", 20.0))
	)
	personagem["marco29"] = estado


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
	var bruto: Variant = personagem.get("marco29", {})
	return bruto if bruto is Dictionary else {}


static func pendente(personagem: Dictionary) -> Dictionary:
	var bruto: Variant = estado(personagem).get("pendente", {})
	return bruto if bruto is Dictionary else {}


static func _registrar_log(personagem: Dictionary, mensagem: String) -> void:
	LogSystem.registrar(personagem, "marco29", mensagem)


static func _registrar_historico(personagem: Dictionary, mensagem: String,
		agora: float, dados: Dictionary) -> void:
	var estado_atual := estado(personagem).duplicate(true)
	var historico: Array = estado_atual.get("historico", [])
	historico.append({"em": int(maxf(0.0, agora)), "texto": mensagem})
	var maximo := int(regra(dados, "historico_maximo", 20.0))
	if historico.size() > maximo:
		historico = historico.slice(historico.size() - maximo, historico.size())
	estado_atual["historico"] = historico
	personagem["marco29"] = estado_atual


static func _verificar_dia(personagem: Dictionary, agora: float) -> void:
	var estado_atual := estado(personagem).duplicate(true)
	var dia := _dia_atual(agora)
	if int(estado_atual.get("dia", 0)) == dia:
		return
	estado_atual["dia"] = dia
	estado_atual["suplicas_hoje"] = 0
	estado_atual["vendas_hoje"] = 0
	var mercado: Dictionary = estado_atual.get("mercado", {})
	mercado["ofertas"] = []
	mercado["dia"] = dia
	estado_atual["mercado"] = mercado
	personagem["marco29"] = estado_atual


# --- NPC automático offline (IDLE) ---

static func registrar_entrada(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_m)
	_verificar_dia(personagem, agora)
	var estado_atual := estado(personagem).duplicate(true)
	var resultado: Dictionary = {"ok": true, "novo": false, "pendente": false}
	var pendente_atual: Dictionary = estado_atual.get("pendente", {})
	if float(pendente_atual.get("segundos", 0.0)) > 0.0:
		resultado["pendente"] = true
		resultado["texto"] = _texto_pendente(personagem, dados_m)
		estado_atual["ultima_atualizacao"] = agora
		personagem["marco29"] = estado_atual
		return resultado
	var ultima := float(estado_atual.get("ultima_atualizacao", 0.0))
	if ultima <= 0.0:
		estado_atual["ultima_atualizacao"] = agora
		personagem["marco29"] = estado_atual
		return resultado
	var decorrido := maxf(0.0, agora - ultima)
	var minimo := regra(dados_m, "offline_minimo_segundos", 600.0)
	if decorrido < minimo:
		estado_atual["ultima_atualizacao"] = agora
		personagem["marco29"] = estado_atual
		return resultado
	var limite := maxf(1.0, regra(dados_m, "offline_limite_horas", 8.0)) * 3600.0
	var segundos := minf(decorrido, limite)
	var horas := segundos / 3600.0
	pendente_atual = {
		"segundos": segundos,
		"ouro": maxi(0, roundi(regra(dados_m, "offline_ouro_por_hora", 20.0) * horas)),
		"xp": maxi(0, roundi(regra(dados_m, "offline_xp_por_hora", 30.0) * horas)),
		"madeira": regra(dados_m, "offline_madeira_por_hora", 4.0) * horas,
		"comida": regra(dados_m, "offline_comida_por_hora", 4.0) * horas,
		"mana": regra(dados_m, "offline_mana_por_hora", 2.0) * horas,
	}
	estado_atual["pendente"] = pendente_atual
	estado_atual["total_offline"] = float(estado_atual.get("total_offline", 0.0)) + segundos
	estado_atual["ultima_atualizacao"] = agora
	personagem["marco29"] = estado_atual
	resultado["novo"] = true
	resultado["pendente"] = true
	resultado["texto"] = _texto_pendente(personagem, dados_m)
	return resultado


# Marca a última vez em que o jogador esteve online. Chamado ao salvar para
# que a próxima entrada calcule o tempo realmente ausente.
static func marcar_online(personagem: Dictionary, agora: float) -> void:
	if personagem.is_empty():
		return
	normalizar_personagem(personagem)
	var estado_atual := estado(personagem).duplicate(true)
	estado_atual["ultima_atualizacao"] = agora
	personagem["marco29"] = estado_atual


static func _texto_pendente(personagem: Dictionary, dados: Dictionary) -> String:
	var p := pendente(personagem)
	var partes := _partes_recompensa(p)
	var segundos := float(p.get("segundos", 0.0))
	return texto(dados, "offline_pronto") % [_formatar_duracao(segundos), ", ".join(partes)]


static func _partes_recompensa(p: Dictionary) -> PackedStringArray:
	var partes := PackedStringArray()
	if int(p.get("ouro", 0)) > 0:
		partes.append("%d de ouro" % int(p.get("ouro", 0)))
	if int(p.get("xp", 0)) > 0:
		partes.append("%d de XP" % int(p.get("xp", 0)))
	for chave in ["madeira", "comida", "mana"]:
		if float(p.get(chave, 0.0)) > 0.0:
			partes.append("%s de %s" % [formatar(float(p.get(chave, 0.0))), chave])
	return partes


static func _formatar_duracao(segundos: float) -> String:
	var total := maxi(0, roundi(segundos))
	var horas := total / 3600
	var minutos := (total % 3600) / 60
	if horas > 0:
		return "%d h %d min" % [horas, minutos]
	return "%d min" % minutos


static func pode_coletar_offline(personagem: Dictionary) -> Dictionary:
	var p := pendente(personagem)
	if float(p.get("segundos", 0.0)) <= 0.0:
		return {"ok": false, "texto": "Nenhuma recompensa offline pendente."}
	return {"ok": true, "texto": _texto_pendente(personagem, carregar_dados())}


static func coletar_offline(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_m)
	var p := pendente(personagem)
	if float(p.get("segundos", 0.0)) <= 0.0:
		return {"ok": false, "texto": texto(dados_m, "offline_nada")}
	var partes := _partes_recompensa(p)
	if int(p.get("ouro", 0)) > 0:
		Mercado.adicionar_ouro(personagem, int(p.get("ouro", 0)))
	if int(p.get("xp", 0)) > 0:
		Progressao.conceder_xp(personagem, int(p.get("xp", 0)))
	var recursos := {"madeira": float(p.get("madeira", 0.0)),
		"comida": float(p.get("comida", 0.0)), "mana": float(p.get("mana", 0.0))}
	var tem_recurso := false
	for chave in recursos:
		if float(recursos[chave]) > 0.0:
			tem_recurso = true
	if tem_recurso:
		Reino.normalizar_personagem(personagem)
		var reino: Dictionary = personagem.get("reino", {}).duplicate(true)
		var atuais: Dictionary = reino.get("recursos", {}).duplicate(true)
		for chave in recursos:
			atuais[chave] = float(atuais.get(chave, 0.0)) + float(recursos[chave])
		reino["recursos"] = atuais
		personagem["reino"] = reino
	var estado_atual := estado(personagem).duplicate(true)
	estado_atual["pendente"] = {"segundos": 0.0, "ouro": 0, "xp": 0,
		"madeira": 0.0, "comida": 0.0, "mana": 0.0}
	estado_atual["ultima_atualizacao"] = agora
	personagem["marco29"] = estado_atual
	var mensagem := texto(dados_m, "offline_coletado") % ", ".join(partes)
	_registrar_log(personagem, mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_m)
	return {"ok": true, "texto": mensagem, "recompensa": p}


static func texto_offline(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	var p := pendente(personagem)
	if float(p.get("segundos", 0.0)) <= 0.0:
		return texto(dados_m, "offline_nada")
	return _texto_pendente(personagem, dados_m)


# --- Súplicas ao Supremo ---

static func pode_suplicar(personagem: Dictionary, suplica_id: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_m)
	_verificar_dia(personagem, agora)
	var suplica := suplica_por_id(dados_m, suplica_id)
	if suplica.is_empty():
		return {"ok": false, "texto": texto(dados_m, "suplica_desconhecida")}
	var limite := int(regra(dados_m, "suplica_limite_dia", 3.0))
	if int(estado(personagem).get("suplicas_hoje", 0)) >= limite:
		return {"ok": false, "texto": texto(dados_m, "suplica_teto")}
	var custo := int(suplica.get("custo_ouro", regra(dados_m, "suplica_custo_ouro", 150.0)))
	if Mercado.ouro(personagem) < custo:
		return {"ok": false, "texto": texto(dados_m, "suplica_sem_ouro")}
	return {"ok": true, "texto": "Súplica pronta.", "custo": custo, "suplica": suplica}


static func suplicar(personagem: Dictionary, suplica_id: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	var checagem := pode_suplicar(personagem, suplica_id, agora, dados_m)
	if not bool(checagem.get("ok", false)):
		return checagem
	var suplica: Dictionary = checagem.get("suplica", {})
	var custo := int(checagem.get("custo", 150))
	if not Mercado.gastar_ouro(personagem, custo):
		return {"ok": false, "texto": texto(dados_m, "suplica_sem_ouro")}
	var efeito := str(suplica.get("efeito", ""))
	var detalhe := ""
	match efeito:
		"clemencia":
			var reducao := regra(dados_m, "suplica_clemencia_furia", 5.0)
			var resultado := Furia.reduzir_furia(personagem, reducao, agora)
			detalhe = "Fúria -%s" % Furia.formatar(reducao)
			if not bool(resultado.get("ok", false)):
				detalhe = str(resultado.get("texto", ""))
		"prosperidade":
			Reino.normalizar_personagem(personagem)
			var reino: Dictionary = personagem.get("reino", {}).duplicate(true)
			var atuais: Dictionary = reino.get("recursos", {}).duplicate(true)
			var madeira := regra(dados_m, "suplica_prosperidade_madeira", 20.0)
			var comida := regra(dados_m, "suplica_prosperidade_comida", 20.0)
			var mana := regra(dados_m, "suplica_prosperidade_mana", 10.0)
			atuais["madeira"] = float(atuais.get("madeira", 0.0)) + madeira
			atuais["comida"] = float(atuais.get("comida", 0.0)) + comida
			atuais["mana"] = float(atuais.get("mana", 0.0)) + mana
			reino["recursos"] = atuais
			personagem["reino"] = reino
			detalhe = "+%s madeira, +%s comida, +%s mana" % [
				formatar(madeira), formatar(comida), formatar(mana)
			]
		"protecao":
			var adoracao := regra(dados_m, "suplica_protecao_adoracao", 5.0)
			Divino.aplicar_efeito(personagem, 0.0, adoracao, Divino.planeta_id(personagem))
			detalhe = "+%s de Adoração" % formatar(adoracao)
		_:
			return {"ok": false, "texto": texto(dados_m, "suplica_desconhecida")}
	var estado_atual := estado(personagem).duplicate(true)
	estado_atual["suplicas_hoje"] = int(estado_atual.get("suplicas_hoje", 0)) + 1
	estado_atual["ultima_atualizacao"] = agora
	personagem["marco29"] = estado_atual
	var mensagem := texto(dados_m, "suplica") % [str(suplica.get("nome", suplica_id)), detalhe]
	_registrar_log(personagem, mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_m)
	return {"ok": true, "texto": mensagem, "detalhe": detalhe, "custo": custo}


static func texto_suplicas(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> String:
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_m)
	_verificar_dia(personagem, agora)
	var limite := int(regra(dados_m, "suplica_limite_dia", 3.0))
	var linhas := PackedStringArray()
	linhas.append("Súplicas hoje: %d/%d" % [int(estado(personagem).get("suplicas_hoje", 0)), limite])
	for entrada in suplicas(dados_m):
		if not entrada is Dictionary:
			continue
		var suplica: Dictionary = entrada
		var custo := int(suplica.get("custo_ouro", regra(dados_m, "suplica_custo_ouro", 150.0)))
		linhas.append("%s — %d de ouro: %s" % [
			str(suplica.get("nome", "")), custo, str(suplica.get("descricao", ""))
		])
	return "\n".join(linhas)


# --- Mercado entre jogadores simulado ---

static func _candidatos_mercado(catalogo: Dictionary) -> Array:
	var lista: Array = []
	for entrada in catalogo.get("itens", []):
		if not entrada is Dictionary:
			continue
		var item: Dictionary = entrada
		var preco := Mercado.preco_compra(item)
		if preco <= 0:
			continue
		lista.append(item)
	return lista


static func _gerar_ofertas(personagem: Dictionary, agora: float, dados: Dictionary,
		catalogo: Dictionary) -> Array:
	var candidatos := _candidatos_mercado(catalogo)
	if candidatos.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = _dia_atual(agora) * 1000 + absi(hash(str(personagem.get("nome", "jogador"))))
	var quantidade := mini(int(regra(dados, "mercado_ofertas", 4.0)), candidatos.size())
	var usados: Dictionary = {}
	var ofertas: Array = []
	var nomes := vendedores(dados)
	var markup := maxf(1.0, regra(dados, "mercado_markup", 1.15))
	while ofertas.size() < quantidade:
		var indice := rng.randi_range(0, candidatos.size() - 1)
		var item: Dictionary = candidatos[indice]
		var item_id := str(item.get("id", ""))
		if usados.has(item_id):
			continue
		usados[item_id] = true
		var qtd := rng.randi_range(1, 3)
		var preco := maxi(1, roundi(float(Mercado.preco_compra(item)) * markup * float(qtd)))
		var vendedor := "Jogador"
		if not nomes.is_empty():
			vendedor = str(nomes[rng.randi_range(0, nomes.size() - 1)])
		ofertas.append({
			"item_id": item_id,
			"nome": str(item.get("nome", item_id)),
			"quantidade": qtd,
			"preco": preco,
			"vendedor": vendedor,
		})
	return ofertas


static func atualizar_mercado(personagem: Dictionary, agora: float,
		dados: Dictionary = {}, catalogo: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {}
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	var cat := catalogo if not catalogo.is_empty() else Inventario.carregar_catalogo()
	normalizar_personagem(personagem, dados_m)
	_verificar_dia(personagem, agora)
	var estado_atual := estado(personagem).duplicate(true)
	var mercado: Dictionary = estado_atual.get("mercado", {}).duplicate(true)
	var ofertas: Array = mercado.get("ofertas", [])
	var recarga := regra(dados_m, "mercado_recarga", 1800.0)
	var precisa := ofertas.is_empty() \
		or agora - float(mercado.get("ultima_geracao", 0.0)) >= recarga
	if precisa:
		ofertas = _gerar_ofertas(personagem, agora, dados_m, cat)
		mercado["ofertas"] = ofertas
		mercado["ultima_geracao"] = agora
		mercado["dia"] = _dia_atual(agora)
		estado_atual["mercado"] = mercado
		personagem["marco29"] = estado_atual
	return mercado


static func comprar_oferta(personagem: Dictionary, indice: int, agora: float,
		dados: Dictionary = {}, catalogo: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	var cat := catalogo if not catalogo.is_empty() else Inventario.carregar_catalogo()
	var mercado := atualizar_mercado(personagem, agora, dados_m, cat)
	var ofertas: Array = mercado.get("ofertas", [])
	if indice < 0 or indice >= ofertas.size():
		return {"ok": false, "texto": texto(dados_m, "mercado_oferta_invalida")}
	var oferta: Dictionary = ofertas[indice]
	var preco := int(oferta.get("preco", 0))
	if not Mercado.gastar_ouro(personagem, preco):
		return {"ok": false, "texto": texto(dados_m, "mercado_sem_ouro")}
	Inventario.adicionar_item(personagem, str(oferta.get("item_id", "")),
		int(oferta.get("quantidade", 1)), cat)
	ofertas.remove_at(indice)
	var estado_atual := estado(personagem).duplicate(true)
	var mercado_novo: Dictionary = estado_atual.get("mercado", {}).duplicate(true)
	mercado_novo["ofertas"] = ofertas
	estado_atual["mercado"] = mercado_novo
	estado_atual["ultima_atualizacao"] = agora
	personagem["marco29"] = estado_atual
	var mensagem := texto(dados_m, "mercado_compra") % [
		str(oferta.get("nome", "")), str(oferta.get("vendedor", "Jogador")), preco
	]
	_registrar_log(personagem, mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_m)
	return {"ok": true, "texto": mensagem, "custo": preco, "oferta": oferta}


static func preco_venda_simulado(item: Dictionary, dados: Dictionary = {}) -> int:
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	var taxa := maxf(0.1, regra(dados_m, "mercado_taxa_venda", 0.9))
	return maxi(1, roundi(float(Mercado.preco_venda(item)) * taxa))


static func vender_item(personagem: Dictionary, item_id: String, agora: float,
		dados: Dictionary = {}, catalogo: Dictionary = {}) -> Dictionary:
	if personagem.is_empty() or item_id.is_empty():
		return {"ok": false, "texto": "Item inválido."}
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	var cat := catalogo if not catalogo.is_empty() else Inventario.carregar_catalogo()
	normalizar_personagem(personagem, dados_m)
	_verificar_dia(personagem, agora)
	var limite := int(regra(dados_m, "mercado_limite_dia", 5.0))
	if int(estado(personagem).get("vendas_hoje", 0)) >= limite:
		return {"ok": false, "texto": texto(dados_m, "venda_teto")}
	var item := Inventario.buscar_item(cat, item_id)
	if item.is_empty() or int(personagem.get("inventario", {}).get(item_id, 0)) <= 0:
		return {"ok": false, "texto": texto(dados_m, "venda_sem_item")}
	if not Inventario.remover_item(personagem, item_id, 1):
		return {"ok": false, "texto": texto(dados_m, "venda_sem_item")}
	var preco := preco_venda_simulado(item, dados_m)
	Mercado.adicionar_ouro(personagem, preco)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(agora) + absi(hash(item_id)) + absi(hash(str(personagem.get("nome", ""))))
	var nomes := vendedores(dados_m)
	var comprador := "Jogador"
	if not nomes.is_empty():
		comprador = str(nomes[rng.randi_range(0, nomes.size() - 1)])
	var estado_atual := estado(personagem).duplicate(true)
	estado_atual["vendas_hoje"] = int(estado_atual.get("vendas_hoje", 0)) + 1
	estado_atual["ultima_atualizacao"] = agora
	personagem["marco29"] = estado_atual
	var mensagem := texto(dados_m, "venda") % [str(item.get("nome", item_id)), comprador, preco]
	_registrar_log(personagem, mensagem)
	_registrar_historico(personagem, mensagem, agora, dados_m)
	return {"ok": true, "texto": mensagem, "preco": preco, "comprador": comprador}


static func texto_mercado(personagem: Dictionary, agora: float,
		dados: Dictionary = {}, catalogo: Dictionary = {}) -> String:
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	var cat := catalogo if not catalogo.is_empty() else Inventario.carregar_catalogo()
	var mercado := atualizar_mercado(personagem, agora, dados_m, cat)
	var ofertas: Array = mercado.get("ofertas", [])
	if ofertas.is_empty():
		return texto(dados_m, "mercado_vazio")
	var linhas := PackedStringArray()
	var i := 1
	for entrada in ofertas:
		if not entrada is Dictionary:
			continue
		var oferta: Dictionary = entrada
		linhas.append(texto(dados_m, "mercado_linha") % [
			i, str(oferta.get("nome", "")), int(oferta.get("preco", 0)),
			str(oferta.get("vendedor", "Jogador")),
		])
		i += 1
	return texto(dados_m, "mercado") % "\n".join(linhas)


# --- Multiplayer online (pendente de servidor) ---

static func multiplayer_online() -> bool:
	return false


static func texto_multiplayer(dados: Dictionary = {}) -> String:
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	return texto(dados_m, "multiplayer")


# --- Textos ---

static func texto_status(personagem: Dictionary, agora: float,
		dados: Dictionary = {}) -> String:
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_m)
	_verificar_dia(personagem, agora)
	var limite := int(regra(dados_m, "suplica_limite_dia", 3.0))
	var limite_vendas := int(regra(dados_m, "mercado_limite_dia", 5.0))
	var p := pendente(personagem)
	var offline := "pendente" if float(p.get("segundos", 0.0)) > 0.0 else "em dia"
	return texto(dados_m, "status") % [
		offline,
		int(estado(personagem).get("suplicas_hoje", 0)), limite,
		int(estado(personagem).get("vendas_hoje", 0)), limite_vendas,
	]


static func texto_hud(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_m := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_m)
	var limite := int(regra(dados_m, "suplica_limite_dia", 3.0))
	var p := pendente(personagem)
	var offline := "pendente" if float(p.get("segundos", 0.0)) > 0.0 else "em dia"
	return texto(dados_m, "hud") % [
		offline, int(estado(personagem).get("suplicas_hoje", 0)), limite
	]


static func formatar(valor_entrada: float) -> String:
	var v := maxf(0.0, valor_entrada)
	if v >= 10.0:
		return "%d" % roundi(v)
	return "%.1f" % v
