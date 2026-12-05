# Árvore dos deuses (Marco 25A, Fase 2).
# Três ramos evoluídos com Adoração: Servos Divinos (mais farm e forja),
# Forja Divina (armas únicas e lendárias) e Mobs Globais (até 18 mobs, 2 por
# raça ascendida). Cada rank comprado também sobe o nível do deus, que escala
# os poderes climáticos do Marco 25.
# Sem cena e sem UI: o painel do reino em main.gd mostra os ramos e o mundo
# recebe os servos e os mobs globais.
extends RefCounted

const ARQUIVO_DADOS := "res://data/arvore_deuses.json"

const Ascensao = preload("res://scripts/ascension_system.gd")
const Divino = preload("res://scripts/divine_system.gd")
const Reino = preload("res://scripts/reino_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")

static var _cache: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/arvore_deuses.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("Os dados da árvore dos deuses contêm JSON inválido.")
	return _cache


static func regra(dados: Dictionary, chave: String, padrao: float) -> float:
	var regras: Dictionary = dados.get("regras", {})
	return float(regras.get(chave, padrao))


static func ramos(dados: Dictionary) -> Array:
	var lista: Array = dados.get("ramos", [])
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


static func mobs_globais(dados: Dictionary) -> Array:
	var lista: Array = dados.get("mobs_globais", [])
	return lista


static func template_por_id(dados: Dictionary, template_id: String) -> Dictionary:
	for entrada in mobs_globais(dados):
		if entrada is Dictionary and str((entrada as Dictionary).get("id", "")) == template_id:
			return entrada
	return {}


# Garante o estado da árvore em qualquer save, inclusive nos anteriores ao
# Marco 25A. Também mantém o nível do deus sincronizado com os ranks.
static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if personagem.is_empty():
		return
	var dados_arvore := dados if not dados.is_empty() else carregar_dados()
	var bruto: Variant = personagem.get("arvore_deuses", {})
	var estado_dados: Dictionary = bruto if bruto is Dictionary else {}

	var ranks_variant: Variant = estado_dados.get("ranks", {})
	var ranks: Dictionary = ranks_variant if ranks_variant is Dictionary else {}
	for entrada in ramos(dados_arvore):
		if not entrada is Dictionary:
			continue
		var ramo: Dictionary = entrada
		var rid := str(ramo.get("id", ""))
		if rid.is_empty():
			continue
		var total := ranks_do_ramo(ramo).size()
		ranks[rid] = clampi(int(ranks.get(rid, 0)), 0, total)
	estado_dados["ranks"] = ranks

	var mobs_variant: Variant = estado_dados.get("mobs_globais", [])
	var mobs: Array = mobs_variant if mobs_variant is Array else []
	var mobs_limpos: Array = []
	for entrada in mobs:
		if not entrada is Dictionary:
			continue
		var m: Dictionary = entrada
		var template_id := str(m.get("template_id", ""))
		if template_id.is_empty():
			continue
		mobs_limpos.append({
			"id": str(m.get("id", "global_%d" % (mobs_limpos.size() + 1))),
			"template_id": template_id,
			"x": float(m.get("x", 0.0)),
			"z": float(m.get("z", 0.0)),
		})
	estado_dados["mobs_globais"] = mobs_limpos

	var armas_variant: Variant = estado_dados.get("armas_forjadas", [])
	var armas: Array = armas_variant if armas_variant is Array else []
	var armas_limpas: Array = []
	for arma in armas:
		var arma_id := str(arma)
		if not arma_id.is_empty() and not armas_limpas.has(arma_id):
			armas_limpas.append(arma_id)
	estado_dados["armas_forjadas"] = armas_limpas

	personagem["arvore_deuses"] = estado_dados
	_sincronizar_nivel(personagem, dados_arvore)


static func estado(personagem: Dictionary) -> Dictionary:
	var bruto: Variant = personagem.get("arvore_deuses", {})
	if bruto is Dictionary:
		return bruto
	return {}


static func rank_atual(personagem: Dictionary, ramo_id: String) -> int:
	var ranks_variant: Variant = estado(personagem).get("ranks", {})
	if ranks_variant is Dictionary:
		return maxi(0, int((ranks_variant as Dictionary).get(ramo_id, 0)))
	return 0


static func total_ranks(personagem: Dictionary) -> int:
	var ranks_variant: Variant = estado(personagem).get("ranks", {})
	if not ranks_variant is Dictionary:
		return 0
	var total := 0
	var ranks: Dictionary = ranks_variant
	for chave in ranks.keys():
		total += maxi(0, int(ranks[chave]))
	return total


# Nível do deus: base + um por rank comprado. É o mesmo valor lido pelos
# poderes climáticos (Marco 25), então a árvore fortalece o clima.
static func nivel_deus(personagem: Dictionary, dados: Dictionary = {}) -> int:
	var dados_arvore := dados if not dados.is_empty() else carregar_dados()
	var base := int(regra(dados_arvore, "nivel_deus_base", 1.0))
	var por_rank := int(regra(dados_arvore, "nivel_por_rank", 1.0))
	return maxi(1, base + total_ranks(personagem) * por_rank)


static func _sincronizar_nivel(personagem: Dictionary, dados: Dictionary) -> void:
	if personagem.is_empty():
		return
	var bruto: Variant = personagem.get("ascensao", {})
	var ascensao: Dictionary = bruto if bruto is Dictionary else {}
	ascensao["nivel_deus"] = nivel_deus(personagem, dados)
	personagem["ascensao"] = ascensao


# --- Custos e compra de ranks ---

static func custo_adoracao(info: Dictionary) -> float:
	return maxf(0.0, float(info.get("custo_adoracao", 0.0)))


static func custo_forja(info: Dictionary) -> Dictionary:
	var bruto: Variant = info.get("custo_forja", {})
	if bruto is Dictionary:
		return bruto
	return {}


static func texto_custo(dados: Dictionary, info: Dictionary) -> String:
	var dados_reino := Reino.carregar_dados()
	var partes: PackedStringArray = []
	var adoracao := custo_adoracao(info)
	if adoracao > 0.0:
		partes.append("%s de Adoração" % Divino.formatar(adoracao))
	var forja := custo_forja(info)
	for rid in forja:
		partes.append("%s %s" % [
			Reino.formatar_quantidade(float(forja[rid])),
			Reino.nome_recurso(dados_reino, str(rid)),
		])
	return ", ".join(partes)


static func pode_comprar(personagem: Dictionary, ramo_id: String,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_arvore := dados if not dados.is_empty() else carregar_dados()
	if not Ascensao.concluida(personagem):
		return {"ok": false, "texto": "Apenas um Deus pode evoluir a árvore."}
	var ramo := ramo_por_id(dados_arvore, ramo_id)
	if ramo.is_empty():
		return {"ok": false, "texto": "Ramo desconhecido."}
	var atual := rank_atual(personagem, ramo_id)
	var total := ranks_do_ramo(ramo).size()
	if atual >= total:
		return {"ok": false, "texto": "Este ramo já está completo.", "completo": true}
	var info := rank_info(ramo, atual + 1)
	if info.is_empty():
		return {"ok": false, "texto": "Próximo rank indisponível."}

	var custo_ad := custo_adoracao(info)
	var adoracao := Divino.adoracao(personagem)
	if adoracao < custo_ad:
		return {
			"ok": false,
			"texto": "Adoração insuficiente: %s de %s." % [
				Divino.formatar(adoracao), Divino.formatar(custo_ad),
			],
		}

	var estoque := Reino.forja(personagem)
	var faltando: PackedStringArray = []
	var custo_f := custo_forja(info)
	var dados_reino := Reino.carregar_dados()
	for rid in custo_f:
		var id := str(rid)
		var atual_recurso := float(estoque.get(id, 0.0))
		var necessario := float(custo_f[rid])
		if atual_recurso < necessario:
			faltando.append("%s (faltam %s)" % [
				Reino.nome_recurso(dados_reino, id),
				Reino.formatar_quantidade(necessario - atual_recurso),
			])
	if not faltando.is_empty():
		return {"ok": false, "texto": "Forja insuficiente: " + ", ".join(faltando)}

	return {
		"ok": true,
		"texto": "Pronto para comprar %s." % str(info.get("nome", ramo_id)),
		"ramo": ramo,
		"info": info,
		"rank": atual + 1,
	}


static func comprar_rank(personagem: Dictionary, ramo_id: String, agora: float,
		dados: Dictionary = {}, catalogo: Dictionary = {}) -> Dictionary:
	var dados_arvore := dados if not dados.is_empty() else carregar_dados()
	var cat := catalogo if not catalogo.is_empty() else Inventario.carregar_catalogo()
	normalizar_personagem(personagem, dados_arvore)
	var dados_divinos := Divino.carregar_dados()
	Divino.atualizar(personagem, agora, dados_divinos)
	var checagem := pode_comprar(personagem, ramo_id, dados_arvore)
	if not bool(checagem.get("ok", false)):
		return checagem

	var info_variant: Variant = checagem.get("info", {})
	var info: Dictionary = info_variant if info_variant is Dictionary else {}
	var custo_ad := custo_adoracao(info)
	var custo_f := custo_forja(info)

	# Paga a Adoração e os recursos da forja do reino.
	if custo_ad > 0.0:
		Divino.aplicar_efeito(personagem, 0.0, -custo_ad, "", dados_divinos)
	var reino_dados := Reino.reino(personagem)
	var estoque_variant: Variant = reino_dados.get("forja", {})
	var estoque: Dictionary = estoque_variant if estoque_variant is Dictionary else {}
	for rid in custo_f:
		var id := str(rid)
		estoque[id] = maxf(0.0, float(estoque.get(id, 0.0)) - float(custo_f[rid]))
	reino_dados["forja"] = estoque
	personagem["reino"] = reino_dados

	# Sobe o rank antes de montar os textos do ramo.
	var estado_dados := estado(personagem)
	var ranks_variant: Variant = estado_dados.get("ranks", {})
	var ranks: Dictionary = ranks_variant if ranks_variant is Dictionary else {}
	var novo_rank := rank_atual(personagem, ramo_id) + 1
	ranks[ramo_id] = novo_rank
	estado_dados["ranks"] = ranks
	personagem["arvore_deuses"] = estado_dados

	var texto := ""
	match ramo_id:
		"servos":
			var servo := _criar_servo(personagem, info)
			texto = "%s criado. Farm +%d%% e forja +%d%%." % [
				str(servo.get("nome", "Servo Divino")),
				roundi(float(servo.get("bonus_farm", 0.0)) * 100.0),
				roundi(float(servo.get("bonus_forja", 0.0)) * 100.0),
			]
		"forja":
			var arma_id := str(info.get("arma_id", ""))
			var arma := Inventario.buscar_item(cat, arma_id)
			if not arma.is_empty() and Inventario.adicionar_item(personagem, arma_id, 1, cat):
				_registrar_arma(personagem, arma_id)
				texto = "%s forjada e guardada na mochila." % str(arma.get("nome", arma_id))
			else:
				texto = "Rank da forja adquirido."
		"mobs":
			texto = "Mobs globais liberados: até %d no mundo." % \
				capacidade_mobs(personagem, dados_arvore)
		_:
			texto = "Rank adquirido."

	_sincronizar_nivel(personagem, dados_arvore)
	return {
		"ok": true,
		"texto": texto,
		"ramo_id": ramo_id,
		"rank": novo_rank,
		"info": info,
		"nivel_deus": nivel_deus(personagem, dados_arvore),
	}


static func _criar_servo(personagem: Dictionary, info: Dictionary) -> Dictionary:
	var reino_dados := Reino.reino(personagem)
	var lista_variant: Variant = reino_dados.get("npcs_divinos", [])
	var lista: Array = lista_variant.duplicate(true) if lista_variant is Array else []
	var servo := {
		"id": "servo_%d" % (lista.size() + 1),
		"nome": str(info.get("nome", "Servo Divino")),
		"rank": int(info.get("rank", 1)),
		"bonus_farm": maxf(0.0, float(info.get("bonus_farm", 0.05))),
		"bonus_forja": maxf(0.0, float(info.get("bonus_forja", 0.10))),
	}
	lista.append(servo)
	reino_dados["npcs_divinos"] = lista
	personagem["reino"] = reino_dados
	return servo


static func _registrar_arma(personagem: Dictionary, arma_id: String) -> void:
	var estado_dados := estado(personagem)
	var armas_variant: Variant = estado_dados.get("armas_forjadas", [])
	var armas: Array = armas_variant if armas_variant is Array else []
	if not armas.has(arma_id):
		armas.append(arma_id)
	estado_dados["armas_forjadas"] = armas
	personagem["arvore_deuses"] = estado_dados


# --- Servos divinos ---

static func lista_servos(personagem: Dictionary) -> Array:
	var bruto: Variant = Reino.reino(personagem).get("npcs_divinos", [])
	if bruto is Array:
		return bruto
	return []


static func bonus_farm(personagem: Dictionary) -> float:
	var total := 0.0
	for entrada in lista_servos(personagem):
		if entrada is Dictionary:
			total += maxf(0.0, float((entrada as Dictionary).get("bonus_farm", 0.0)))
	return total


static func bonus_forja(personagem: Dictionary) -> float:
	var total := 0.0
	for entrada in lista_servos(personagem):
		if entrada is Dictionary:
			total += maxf(0.0, float((entrada as Dictionary).get("bonus_forja", 0.0)))
	return total


# --- Mobs globais ---

static func lista_mobs_globais(personagem: Dictionary) -> Array:
	var bruto: Variant = estado(personagem).get("mobs_globais", [])
	if bruto is Array:
		return bruto
	return []


static func mobs_criados(personagem: Dictionary) -> int:
	return lista_mobs_globais(personagem).size()


static func racas_desbloqueadas(personagem: Dictionary, dados: Dictionary = {}) -> int:
	var dados_arvore := dados if not dados.is_empty() else carregar_dados()
	var rank := rank_atual(personagem, "mobs")
	if rank <= 0:
		return 0
	var ramo := ramo_por_id(dados_arvore, "mobs")
	var info := rank_info(ramo, rank)
	return maxi(0, int(info.get("racas", 0)))


static func capacidade_mobs(personagem: Dictionary, dados: Dictionary = {}) -> int:
	var dados_arvore := dados if not dados.is_empty() else carregar_dados()
	var por_raca := int(regra(dados_arvore, "mobs_por_raca", 2.0))
	var maximo := int(regra(dados_arvore, "max_mobs_globais", 18.0))
	return mini(maximo, racas_desbloqueadas(personagem, dados_arvore) * por_raca)


# Modelos liberados pelo rank atual. A raça do Deus vem primeiro para que ele
# sempre possa criar mobs da própria raça; o resto segue a ordem do arquivo.
static func templates_disponiveis(personagem: Dictionary, dados: Dictionary = {}) -> Array:
	var dados_arvore := dados if not dados.is_empty() else carregar_dados()
	var limite := racas_desbloqueadas(personagem, dados_arvore)
	if limite <= 0:
		return []
	var raca := str(personagem.get("raca_id", ""))
	var resultado: Array = []
	for entrada in mobs_globais(dados_arvore):
		if entrada is Dictionary and str((entrada as Dictionary).get("raca_id", "")) == raca:
			resultado.append(entrada)
	for entrada in mobs_globais(dados_arvore):
		if entrada is Dictionary and str((entrada as Dictionary).get("raca_id", "")) != raca:
			resultado.append(entrada)
	return resultado.slice(0, mini(limite, resultado.size()))


static func pode_criar_mob(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_arvore := dados if not dados.is_empty() else carregar_dados()
	if not Ascensao.concluida(personagem):
		return {"ok": false, "texto": "Apenas um Deus pode criar mobs globais."}
	if rank_atual(personagem, "mobs") <= 0:
		return {"ok": false, "texto": "Compre o primeiro rank de Mobs Globais."}
	var capacidade := capacidade_mobs(personagem, dados_arvore)
	if mobs_criados(personagem) >= capacidade:
		return {"ok": false, "texto": "Limite de mobs globais atingido (%d)." % capacidade}
	var templates := templates_disponiveis(personagem, dados_arvore)
	if templates.is_empty():
		return {"ok": false, "texto": "Nenhum modelo de mob disponível."}
	var indice := mobs_criados(personagem) % templates.size()
	var template_variant: Variant = templates[indice]
	var template: Dictionary = template_variant if template_variant is Dictionary else {}
	return {
		"ok": true,
		"texto": "Pronto para criar %s." % str(template.get("nome", "mob global")),
		"template": template,
	}


# Registra um mob global no estado e devolve o modelo e a instância para o
# main.gd colocar no mundo. A posição é [x, z], escolhida pelo main.
static func criar_mob_global(personagem: Dictionary, dados: Dictionary = {},
		posicao: Array = []) -> Dictionary:
	var dados_arvore := dados if not dados.is_empty() else carregar_dados()
	var checagem := pode_criar_mob(personagem, dados_arvore)
	if not bool(checagem.get("ok", false)):
		return checagem
	var template_variant: Variant = checagem.get("template", {})
	var template: Dictionary = template_variant if template_variant is Dictionary else {}
	var estado_dados := estado(personagem)
	var lista_variant: Variant = estado_dados.get("mobs_globais", [])
	var lista: Array = lista_variant if lista_variant is Array else []
	var instancia := {
		"id": "global_%d" % (lista.size() + 1),
		"template_id": str(template.get("id", "")),
		"x": float(posicao[0]) if posicao.size() > 0 else 0.0,
		"z": float(posicao[1]) if posicao.size() > 1 else 0.0,
	}
	lista.append(instancia)
	estado_dados["mobs_globais"] = lista
	personagem["arvore_deuses"] = estado_dados
	return {
		"ok": true,
		"texto": "%s criado no mundo. Mobs globais: %d/%d." % [
			str(template.get("nome", "Mob global")),
			lista.size(),
			capacidade_mobs(personagem, dados_arvore),
		],
		"instancia": instancia,
		"template": template,
	}


# --- Textos de UI ---

static func texto_status(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_arvore := dados if not dados.is_empty() else carregar_dados()
	return "Árvore dos deuses — Deus nível %d (%d ranks). Servos: +%d%% farm, +%d%% forja. Mobs globais: %d/%d." % [
		nivel_deus(personagem, dados_arvore),
		total_ranks(personagem),
		roundi(bonus_farm(personagem) * 100.0),
		roundi(bonus_forja(personagem) * 100.0),
		mobs_criados(personagem),
		capacidade_mobs(personagem, dados_arvore),
	]


static func texto_botao(personagem: Dictionary, ramo_id: String,
		dados: Dictionary = {}) -> String:
	var dados_arvore := dados if not dados.is_empty() else carregar_dados()
	var ramo := ramo_por_id(dados_arvore, ramo_id)
	if ramo.is_empty():
		return "Ramo indisponível"
	var nome := str(ramo.get("nome", ramo_id))
	var atual := rank_atual(personagem, ramo_id)
	var total := ranks_do_ramo(ramo).size()
	if atual >= total:
		return "%s — completo (%d/%d)" % [nome, atual, total]
	var info := rank_info(ramo, atual + 1)
	var detalhe := str(info.get("nome", ""))
	var arma_id := str(info.get("arma_id", ""))
	if not arma_id.is_empty():
		var arma := Inventario.buscar_item(Inventario.carregar_catalogo(), arma_id)
		if not arma.is_empty():
			detalhe = "%s (%s)" % [str(arma.get("nome", arma_id)), str(arma.get("raridade", ""))]
	return "%s — rank %d/%d: %s (%s)" % [
		nome, atual + 1, total,
		detalhe,
		texto_custo(dados_arvore, info),
	]
