# Reino do Deus — planeta em estilo RTS e NPCs coletores (Marco 23).
# O Deus cria coletores de madeira, comida, ouro e mana. Eles produzem em
# tempo real, aumentam o bônus de farm e abastecem a forja do reino.
# Sem cena e sem UI: o painel RTS fica no main.gd e o visual dos coletores
# no collector_npc.gd.
extends RefCounted

const ARQUIVO_DADOS := "res://data/coletores.json"
# Só estes recursos vão para o estoque da forja. A comida sustenta a população.
const RECURSOS_FORJA := ["madeira", "ouro", "mana"]
# O medo dos NPCs (Marco 24) acelera a produção destes recursos.
const RECURSOS_MEDO := ["madeira", "comida", "ouro"]

static var _cache: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/coletores.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("Os dados dos coletores contêm JSON inválido.")
	return _cache


static func regra(dados: Dictionary, chave: String, padrao: float) -> float:
	var regras: Dictionary = dados.get("regras", {})
	return float(regras.get(chave, padrao))


static func recursos(dados: Dictionary) -> Array:
	var lista: Array = dados.get("recursos", [])
	return lista


static func recurso(dados: Dictionary, recurso_id: String) -> Dictionary:
	for entrada in recursos(dados):
		if entrada is Dictionary and str(entrada.get("id", "")) == recurso_id:
			return entrada
	return {}


static func nome_recurso(dados: Dictionary, recurso_id: String) -> String:
	return str(recurso(dados, recurso_id).get("nome", recurso_id))


static func coletores_disponiveis(dados: Dictionary) -> Array:
	var lista: Array = dados.get("coletores", [])
	return lista


static func coletor_tipo(dados: Dictionary, tipo_id: String) -> Dictionary:
	for entrada in coletores_disponiveis(dados):
		if entrada is Dictionary and str(entrada.get("id", "")) == tipo_id:
			return entrada
	return {}


# Garante o reino em qualquer save, inclusive nos anteriores ao Marco 23.
# O primeiro reino recebe recursos iniciais para o Deus criar os primeiros
# coletores; depois disso, só a produção os repõe.
static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if personagem.is_empty():
		return
	var dados_reino := dados if not dados.is_empty() else carregar_dados()
	var bruto: Variant = personagem.get("reino", {})
	var reino: Dictionary = bruto if bruto is Dictionary else {}

	var regras: Dictionary = dados_reino.get("regras", {})
	var iniciais_variant: Variant = regras.get("recursos_iniciais", {})
	var iniciais: Dictionary = iniciais_variant if iniciais_variant is Dictionary else {}

	var atuais_variant: Variant = reino.get("recursos", {})
	var atuais: Dictionary = atuais_variant if atuais_variant is Dictionary else {}
	for info in recursos(dados_reino):
		if not info is Dictionary:
			continue
		var info_dict: Dictionary = info
		var rid := str(info_dict.get("id", ""))
		if rid.is_empty():
			continue
		atuais[rid] = maxf(0.0, float(atuais.get(rid, iniciais.get(rid, 0.0))))
	reino["recursos"] = atuais

	var forja_variant: Variant = reino.get("forja", {})
	var forja: Dictionary = forja_variant if forja_variant is Dictionary else {}
	for rid in RECURSOS_FORJA:
		forja[rid] = maxf(0.0, float(forja.get(rid, 0.0)))
	reino["forja"] = forja

	var lista_variant: Variant = reino.get("coletores", [])
	var lista: Array = lista_variant if lista_variant is Array else []
	var limpos: Array = []
	for entrada in lista:
		if not entrada is Dictionary:
			continue
		var c: Dictionary = entrada
		var tipo := str(c.get("tipo", ""))
		if tipo.is_empty():
			continue
		limpos.append({
			"id": str(c.get("id", "%s_%d" % [tipo, limpos.size() + 1])),
			"tipo": tipo,
			"nivel": maxi(1, int(c.get("nivel", 1))),
			"criado_em": int(c.get("criado_em", 0)),
		})
	reino["coletores"] = limpos
	reino["populacao_maxima"] = maxi(
		1, int(reino.get("populacao_maxima", int(regra(dados_reino, "populacao_base", 6.0))))
	)
	reino["total_criados"] = maxi(0, int(reino.get("total_criados", limpos.size())))
	# Servos divinos (Marco 25A): NPCs criados pela árvore dos deuses.
	var divinos_variant: Variant = reino.get("npcs_divinos", [])
	var divinos: Array = divinos_variant if divinos_variant is Array else []
	var divinos_limpos: Array = []
	for entrada in divinos:
		if not entrada is Dictionary:
			continue
		var s: Dictionary = entrada
		var nome_servo := str(s.get("nome", ""))
		if nome_servo.is_empty():
			continue
		divinos_limpos.append({
			"id": str(s.get("id", "servo_%d" % (divinos_limpos.size() + 1))),
			"nome": nome_servo,
			"rank": maxi(1, int(s.get("rank", 1))),
			"bonus_farm": maxf(0.0, float(s.get("bonus_farm", 0.0))),
			"bonus_forja": maxf(0.0, float(s.get("bonus_forja", 0.0))),
		})
	reino["npcs_divinos"] = divinos_limpos
	reino["ultima_producao"] = float(reino.get("ultima_producao", 0.0))
	if float(reino["ultima_producao"]) <= 0.0:
		reino["ultima_producao"] = float(Time.get_unix_time_from_system())
	personagem["reino"] = reino


static func reino(personagem: Dictionary) -> Dictionary:
	var bruto: Variant = personagem.get("reino", {})
	if bruto is Dictionary:
		return bruto
	return {}


static func recursos_atuais(personagem: Dictionary) -> Dictionary:
	var bruto: Variant = reino(personagem).get("recursos", {})
	if bruto is Dictionary:
		return bruto
	return {}


static func forja(personagem: Dictionary) -> Dictionary:
	var bruto: Variant = reino(personagem).get("forja", {})
	if bruto is Dictionary:
		return bruto
	return {}


static func lista_coletores(personagem: Dictionary) -> Array:
	var bruto: Variant = reino(personagem).get("coletores", [])
	if bruto is Array:
		return bruto
	return []


static func populacao(personagem: Dictionary) -> int:
	return lista_coletores(personagem).size()


static func populacao_maxima(personagem: Dictionary) -> int:
	return maxi(1, int(reino(personagem).get("populacao_maxima", 6)))


# Cada coletor aumenta o farm do jogador. O bônus entra no multiplicador de
# coleta das profissões (profession_system.gd). Os servos divinos (Marco 25A)
# somam um bônus fixo por servo.
static func bonus_farm(personagem: Dictionary, dados: Dictionary = {}) -> float:
	var dados_reino := dados if not dados.is_empty() else carregar_dados()
	var total := float(lista_coletores(personagem).size()) \
		* regra(dados_reino, "bonus_farm_por_coletor", 0.02)
	var divinos_variant: Variant = reino(personagem).get("npcs_divinos", [])
	if divinos_variant is Array:
		for entrada in (divinos_variant as Array):
			if entrada is Dictionary:
				total += maxf(0.0, float((entrada as Dictionary).get("bonus_farm", 0.0)))
	return total


# Bônus de forja dos servos divinos: aumenta a fração da produção que vai
# para o estoque da forja (Marco 25A).
static func bonus_forja_divina(personagem: Dictionary) -> float:
	var divinos_variant: Variant = reino(personagem).get("npcs_divinos", [])
	if not divinos_variant is Array:
		return 0.0
	var total := 0.0
	for entrada in (divinos_variant as Array):
		if entrada is Dictionary:
			total += maxf(0.0, float((entrada as Dictionary).get("bonus_forja", 0.0)))
	return total


# Produção somada de cada recurso por minuto, com o nível do coletor.
# O bônus de medo (Marco 24) vale só para madeira, comida e ouro.
static func producao_por_minuto(personagem: Dictionary, dados: Dictionary = {},
		bonus_medo: float = 0.0) -> Dictionary:
	var dados_reino := dados if not dados.is_empty() else carregar_dados()
	var fator_medo := 1.0 + maxf(0.0, bonus_medo)
	var resultado: Dictionary = {}
	for info in recursos(dados_reino):
		if not info is Dictionary:
			continue
		var info_dict: Dictionary = info
		var rid := str(info_dict.get("id", ""))
		if not rid.is_empty():
			resultado[rid] = 0.0
	for entrada in lista_coletores(personagem):
		if not entrada is Dictionary:
			continue
		var c: Dictionary = entrada
		var tipo := coletor_tipo(dados_reino, str(c.get("tipo", "")))
		if tipo.is_empty():
			continue
		var rid := str(tipo.get("recurso", ""))
		if rid.is_empty():
			continue
		var nivel := maxi(1, int(c.get("nivel", 1)))
		var multiplicador := 1.0 + 0.25 * float(nivel - 1)
		if RECURSOS_MEDO.has(rid):
			multiplicador *= fator_medo
		resultado[rid] = float(resultado.get(rid, 0.0)) \
			+ float(tipo.get("producao", 0.0)) * multiplicador
	return resultado


# Acumula a produção desde a última chamada. O tempo offline é limitado para
# a produção não crescer sem controle. Parte da madeira, do ouro e da mana
# vai para a forja. O bônus de medo é aplicado antes da divisão da forja.
static func produzir(personagem: Dictionary, agora: float, dados: Dictionary = {},
		bonus_medo: float = 0.0) -> Dictionary:
	if personagem.is_empty():
		return {}
	var dados_reino := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_reino)
	var reino_dados := reino(personagem)
	var ultima := float(reino_dados.get("ultima_producao", 0.0))
	if ultima <= 0.0:
		reino_dados["ultima_producao"] = agora
		return {"ok": false, "texto": "Produção iniciada."}
	var decorrido := agora - ultima
	if decorrido <= 0.0:
		return {"ok": false, "texto": "Ainda não há tempo para produzir."}
	decorrido = minf(decorrido, regra(dados_reino, "limite_offline_segundos", 28800.0))
	var por_minuto := producao_por_minuto(personagem, dados_reino, bonus_medo)
	var fracao := regra(dados_reino, "fracao_forja", 0.25) \
		* (1.0 + bonus_forja_divina(personagem))
	fracao = clampf(fracao, 0.0, 1.0)
	var atuais := recursos_atuais(personagem)
	var estoque := forja(personagem)
	var ganhos: Dictionary = {}
	for rid in por_minuto:
		var quantidade := float(por_minuto[rid]) * decorrido / 60.0
		if quantidade <= 0.0:
			continue
		var para_forja := quantidade * fracao if RECURSOS_FORJA.has(rid) else 0.0
		atuais[rid] = float(atuais.get(rid, 0.0)) + quantidade - para_forja
		if para_forja > 0.0:
			estoque[rid] = float(estoque.get(rid, 0.0)) + para_forja
		ganhos[rid] = quantidade
	reino_dados["recursos"] = atuais
	reino_dados["forja"] = estoque
	reino_dados["ultima_producao"] = agora
	personagem["reino"] = reino_dados
	return {"ok": true, "ganhos": ganhos, "segundos": decorrido}


static func pode_criar(personagem: Dictionary, tipo_id: String, dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_reino := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_reino)
	var tipo := coletor_tipo(dados_reino, tipo_id)
	if tipo.is_empty():
		return {"ok": false, "texto": "Coletor desconhecido."}
	var maximo := populacao_maxima(personagem)
	if populacao(personagem) >= maximo:
		return {
			"ok": false,
			"texto": "Limite de população do planeta atingido (%d)." % maximo,
		}
	var atuais := recursos_atuais(personagem)
	var custo_variant: Variant = tipo.get("custo", {})
	var custo: Dictionary = custo_variant if custo_variant is Dictionary else {}
	var faltando: PackedStringArray = []
	for rid in custo:
		var id := str(rid)
		var necessario := float(custo[rid])
		var atual := float(atuais.get(id, 0.0))
		if atual < necessario:
			faltando.append("%s (faltam %s)" % [
				nome_recurso(dados_reino, id), formatar_quantidade(necessario - atual),
			])
	if not faltando.is_empty():
		return {
			"ok": false,
			"texto": "Recursos insuficientes: " + ", ".join(faltando),
		}
	return {
		"ok": true,
		"texto": "Pronto para criar %s." % str(tipo.get("nome", tipo_id)),
		"tipo": tipo,
		"custo": custo,
	}


static func criar_coletor(personagem: Dictionary, tipo_id: String, agora: float,
		dados: Dictionary = {}, bonus_medo: float = 0.0) -> Dictionary:
	var dados_reino := dados if not dados.is_empty() else carregar_dados()
	produzir(personagem, agora, dados_reino, bonus_medo)
	var checagem := pode_criar(personagem, tipo_id, dados_reino)
	if not bool(checagem.get("ok", false)):
		return checagem
	var tipo_variant: Variant = checagem.get("tipo", {})
	var tipo: Dictionary = tipo_variant if tipo_variant is Dictionary else {}
	var custo_variant: Variant = tipo.get("custo", {})
	var custo: Dictionary = custo_variant if custo_variant is Dictionary else {}
	var atuais := recursos_atuais(personagem)
	for rid in custo:
		var id := str(rid)
		atuais[id] = maxf(0.0, float(atuais.get(id, 0.0)) - float(custo[rid]))
	var reino_dados := reino(personagem)
	var lista_variant: Variant = reino_dados.get("coletores", [])
	var lista: Array = lista_variant if lista_variant is Array else []
	var total := int(reino_dados.get("total_criados", 0)) + 1
	var coletor := {
		"id": "%s_%d" % [tipo_id, total],
		"tipo": tipo_id,
		"nivel": 1,
		"criado_em": int(agora),
	}
	lista.append(coletor)
	reino_dados["coletores"] = lista
	reino_dados["total_criados"] = total
	reino_dados["recursos"] = atuais
	personagem["reino"] = reino_dados
	return {
		"ok": true,
		"texto": "%s criado. O reino agora tem %d/%d coletores." % [
			str(tipo.get("nome", tipo_id)), populacao(personagem), populacao_maxima(personagem),
		],
		"coletor": coletor,
		"tipo": tipo,
	}


# Remove habitantes (coletores) do planeta. Usado pelo desastre climático.
static func remover_populacao(personagem: Dictionary, quantidade: int,
		dados: Dictionary = {}) -> Dictionary:
	var dados_reino := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_reino)
	var reino_dados := reino(personagem)
	var lista_variant: Variant = reino_dados.get("coletores", [])
	var lista: Array = lista_variant.duplicate(true) if lista_variant is Array else []
	var qtd := clampi(quantidade, 0, lista.size())
	var removidos: Array = []
	for _i in qtd:
		removidos.append(lista.pop_back())
	reino_dados["coletores"] = lista
	personagem["reino"] = reino_dados
	return {
		"ok": qtd > 0,
		"removidos": removidos,
		"quantidade": qtd,
		"populacao": lista.size(),
	}


# Acrescenta habitantes (coletores) ao planeta. Usado pela bênção climática.
# Os novos coletores são de nível 1 e se alternam entre os tipos disponíveis.
static func adicionar_populacao(personagem: Dictionary, quantidade: int, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	var dados_reino := dados if not dados.is_empty() else carregar_dados()
	normalizar_personagem(personagem, dados_reino)
	var reino_dados := reino(personagem)
	var lista_variant: Variant = reino_dados.get("coletores", [])
	var lista: Array = lista_variant.duplicate(true) if lista_variant is Array else []
	var maximo := populacao_maxima(personagem)
	var espaco := maxi(0, maximo - lista.size())
	var pedido := maxi(0, quantidade)
	var qtd := mini(pedido, espaco)
	var tipos: Array = []
	for info in coletores_disponiveis(dados_reino):
		if not info is Dictionary:
			continue
		var tipo_id := str((info as Dictionary).get("id", ""))
		if not tipo_id.is_empty():
			tipos.append(tipo_id)
	if tipos.is_empty():
		tipos = ["lenhador", "fazendeiro", "garimpeiro", "canalizador"]
	var total := int(reino_dados.get("total_criados", lista.size()))
	var adicionados: Array = []
	for i in qtd:
		var tipo_id := str(tipos[(total + i) % tipos.size()])
		var numero := total + i + 1
		var coletor := {
			"id": "%s_%d" % [tipo_id, numero],
			"tipo": tipo_id,
			"nivel": 1,
			"criado_em": int(agora),
		}
		lista.append(coletor)
		adicionados.append(coletor)
	reino_dados["coletores"] = lista
	reino_dados["total_criados"] = total + qtd
	personagem["reino"] = reino_dados
	return {
		"ok": qtd > 0,
		"adicionados": adicionados,
		"quantidade": qtd,
		"populacao": lista.size(),
		"maximo": maximo,
		"limitado": qtd < pedido,
	}


static func texto_custo(dados: Dictionary, tipo: Dictionary) -> String:
	var custo_variant: Variant = tipo.get("custo", {})
	var custo: Dictionary = custo_variant if custo_variant is Dictionary else {}
	var partes: PackedStringArray = []
	for rid in custo:
		var id := str(rid)
		partes.append("%s %s" % [formatar_quantidade(float(custo[rid])), nome_recurso(dados, id)])
	return ", ".join(partes)


static func texto_status(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_reino := dados if not dados.is_empty() else carregar_dados()
	var atuais := recursos_atuais(personagem)
	var partes: PackedStringArray = []
	for info in recursos(dados_reino):
		if not info is Dictionary:
			continue
		var info_dict: Dictionary = info
		var rid := str(info_dict.get("id", ""))
		if rid.is_empty():
			continue
		partes.append("%s: %s" % [
			str(info_dict.get("nome", rid)), formatar_quantidade(float(atuais.get(rid, 0.0))),
		])
	var bonus := roundi(bonus_farm(personagem, dados_reino) * 100.0)
	return "Coletores: %d/%d  |  Bônus de farm: +%d%%  |  %s" % [
		populacao(personagem), populacao_maxima(personagem), bonus, ", ".join(partes),
	]


static func texto_forja(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_reino := dados if not dados.is_empty() else carregar_dados()
	var estoque := forja(personagem)
	var partes: PackedStringArray = []
	for rid in RECURSOS_FORJA:
		partes.append("%s %s" % [
			formatar_quantidade(float(estoque.get(rid, 0.0))), nome_recurso(dados_reino, rid),
		])
	return "Forja do reino: " + ", ".join(partes)


static func formatar_quantidade(valor: float) -> String:
	var v := maxf(0.0, valor)
	if v >= 100.0:
		return "%d" % roundi(v)
	if v >= 10.0:
		return "%.0f" % v
	return "%.1f" % v
