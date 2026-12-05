# Profissões e farm (Marco 13A).
# Afinidades raciais, ferramenta equipada, chance de achado raro e a
# "proteção contra azar" (a chance sobe a cada tentativa sem achado).
extends RefCounted

const ARQUIVO_DADOS := "res://data/profissoes.json"
const Inventario = preload("res://scripts/inventory_system.gd")
const Treinador = preload("res://scripts/profession_training_system.gd")
const Reino = preload("res://scripts/reino_system.gd")

static var _cache: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/profissoes.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("O catálogo de profissões contém JSON inválido.")
	return _cache


static func regra(dados: Dictionary, chave: String, padrao: float) -> float:
	var regras: Dictionary = dados.get("regras", {})
	return float(regras.get(chave, padrao))


static func obter_profissao(dados: Dictionary, prof_id: String) -> Dictionary:
	for prof in dados.get("profissoes", []):
		if prof is Dictionary and str(prof.get("id", "")) == prof_id:
			return prof
	return {}


static func bloco_raca(dados: Dictionary, raca_id: String) -> Dictionary:
	var racas: Dictionary = dados.get("racas", {})
	var bloco: Dictionary = racas.get(raca_id, {})
	return bloco


static func profissoes_coletaveis(dados: Dictionary) -> Array:
	var lista: Array = []
	for prof in dados.get("profissoes", []):
		if prof is Dictionary and bool(prof.get("coletavel", false)):
			lista.append(prof)
	return lista


# 1.25 principal, 1.10 secundária, 1.0 neutra e 0.75/0.85 fraca (valores do JSON).
static func afinidade(dados: Dictionary, raca_id: String, prof_id: String) -> float:
	var bloco := bloco_raca(dados, raca_id)
	if bloco.is_empty():
		return 1.0
	if str(bloco.get("principal", "")) == prof_id:
		return 1.0 + regra(dados, "bonus_principal", 0.25)
	if str(bloco.get("secundaria", "")) == prof_id:
		return 1.0 + regra(dados, "bonus_secundaria", 0.10)
	var fracas: Dictionary = bloco.get("fracas", {})
	if fracas.has(prof_id):
		return maxf(0.1, 1.0 + float(fracas[prof_id]))
	return 1.0


static func ferramenta_da_profissao(dados: Dictionary, prof_id: String) -> String:
	return str(obter_profissao(dados, prof_id).get("ferramenta", ""))


static func ferramenta_equipada(personagem: Dictionary, dados: Dictionary, prof_id: String) -> bool:
	var ferramenta := ferramenta_da_profissao(dados, prof_id)
	if ferramenta.is_empty():
		return false
	var equipamento: Dictionary = personagem.get("equipamento", {})
	return str(equipamento.get("arma", "")) == ferramenta


# Afinidade racial × bônus da ferramenta equipada × nível de profissão.
# Marco 23: cada coletor do reino do Deus também aumenta o farm.
static func multiplicador_coleta(personagem: Dictionary, dados: Dictionary, prof_id: String) -> float:
	var multiplicador := afinidade(dados, str(personagem.get("raca_id", "")), prof_id)
	if ferramenta_equipada(personagem, dados, prof_id):
		multiplicador *= 1.0 + regra(dados, "bonus_ferramenta", 0.20)
	multiplicador *= Treinador.multiplicador_nivel(personagem, prof_id)
	multiplicador *= 1.0 + Reino.bonus_farm(personagem)
	return multiplicador


# Preparado para os estados negativos que serão adicionados mais adiante.
# Basta preencher personagem["estados"] com sangramento, envenenado, cansado
# ou sono, ou usar a lista personagem["estados_negativos"].
static func tem_estado_negativo(personagem: Dictionary) -> bool:
	var estados: Dictionary = personagem.get("estados", {})
	for chave in ["sangramento", "envenenado", "cansado", "sono"]:
		if bool(estados.get(chave, false)):
			return true
	var lista: Array = personagem.get("estados_negativos", [])
	return not lista.is_empty()


# Marco 13A revisado: parâmetros da barra de precisão.
# A velocidade usa uma escala de 1 a 7 (7 é impossível):
#   4.5 com afinidade de coleta, 5.0 neutra, 6.0 fraca (sem ferramenta)
#   e 6.8 quando o personagem estiver sob algum estado negativo.
# A base 1.5 com referência 3.0 deixa a velocidade neutra real em 2.5.
# A fragilidade não mexe mais na velocidade; ela pesa no desgaste e na quebra.
static func parametros_minigame(personagem: Dictionary, dados: Dictionary, prof_id: String, catalogo: Dictionary) -> Dictionary:
	var multiplicador := multiplicador_coleta(personagem, dados, prof_id)
	var ferramenta := ferramenta_da_profissao(dados, prof_id)
	var equipada := ferramenta_equipada(personagem, dados, prof_id)
	var fragilidade := 0.0
	var nome_ferramenta := "Mãos nuas"
	if equipada:
		var item := Inventario.buscar_item(catalogo, ferramenta)
		fragilidade = maxf(0.0, float(item.get("fragilidade", 0.10)))
		nome_ferramenta = str(item.get("nome", ferramenta))
	var valor_afinidade := afinidade(dados, str(personagem.get("raca_id", "")), prof_id)
	var tem_afinidade := valor_afinidade > 1.0
	var fraco := valor_afinidade < 1.0 or not equipada
	var estado_negativo := tem_estado_negativo(personagem)
	var escala := regra(dados, "minigame_velocidade_neutra", 5.0)
	if tem_afinidade:
		escala = regra(dados, "minigame_velocidade_afinidade", 4.5)
	elif fraco:
		escala = regra(dados, "minigame_velocidade_fraca", 6.0)
	if estado_negativo:
		escala = regra(dados, "minigame_velocidade_negativa", 6.8)
	escala = clampf(escala, 1.0, regra(dados, "minigame_velocidade_maxima", 6.99))
	# Converte a escala exibida para a velocidade real da bolinha.
	# A referência fixa (3.0) mantém a proporção e a base 1.5 deixa a
	# velocidade neutra (escala 5.0) em 2.5.
	var referencia := maxf(0.01, regra(dados, "minigame_velocidade_referencia", 3.0))
	var velocidade_barra := regra(dados, "minigame_velocidade_barra_base", 1.5) * escala / referencia
	var desgaste := desgaste_ferramenta(personagem, ferramenta) if equipada else 0.0
	var incremento := 0.0
	var chance_quebra := 0.0
	if equipada:
		incremento = regra(dados, "minigame_desgaste_minimo", 5.0) \
			+ fragilidade * regra(dados, "minigame_desgaste_por_fragilidade", 50.0)
		chance_quebra = regra(dados, "minigame_chance_quebra_base", 0.05) \
			+ fragilidade * regra(dados, "minigame_multiplicador_fragilidade", 0.60) \
			+ (desgaste / 100.0) * 0.25
		chance_quebra = clampf(chance_quebra, 0.05, regra(dados, "minigame_chance_quebra_maxima", 0.90))
	return {
		"multiplicador": multiplicador,
		"ferramenta": ferramenta,
		"ferramenta_nome": nome_ferramenta,
		"usa_ferramenta": equipada,
		"fragilidade": fragilidade,
		"tem_afinidade": tem_afinidade,
		"estado_negativo": estado_negativo,
		"velocidade": escala,
		"velocidade_barra": velocidade_barra,
		"meia_faixa_central": regra(dados, "minigame_meia_faixa_central", 0.125),
		"limite_erro": regra(dados, "minigame_limite_erro", 0.25),
		"acertos_parciais": int(regra(dados, "minigame_acertos_parciais", 3.0)),
		"desgaste_atual": desgaste,
		"desgaste_incremento": incremento,
		"chance_quebra": chance_quebra,
	}


static func desgaste_ferramenta(personagem: Dictionary, ferramenta: String) -> float:
	if ferramenta.is_empty():
		return 0.0
	var desgastes: Dictionary = personagem.get("desgaste_ferramentas", {})
	return clampf(float(desgastes.get(ferramenta, 0.0)), 0.0, 100.0)


# Cada erro total desgasta a ferramenta de 5% até 100%. Ao chegar a 100%,
# ou ao cair na taxa mínima de quebra, a ferramenta é destruída.
static func aplicar_desgaste(personagem: Dictionary, dados: Dictionary, prof_id: String, catalogo: Dictionary, chance_forcada: float = -1.0) -> Dictionary:
	var ferramenta := ferramenta_da_profissao(dados, prof_id)
	var equipamento: Dictionary = personagem.get("equipamento", {})
	if ferramenta.is_empty() or str(equipamento.get("arma", "")) != ferramenta:
		return {
			"quebrou": false, "nome": "Mãos nuas", "desgaste": 0.0,
			"incremento": 0.0, "chance": 0.0
		}
	var item := Inventario.buscar_item(catalogo, ferramenta)
	var fragilidade := maxf(0.0, float(item.get("fragilidade", 0.10)))
	var incremento := regra(dados, "minigame_desgaste_minimo", 5.0) \
		+ fragilidade * regra(dados, "minigame_desgaste_por_fragilidade", 50.0)
	var desgastes: Dictionary = personagem.get("desgaste_ferramentas", {}).duplicate(true)
	var atual := clampf(float(desgastes.get(ferramenta, 0.0)), 0.0, 100.0)
	var novo := minf(regra(dados, "minigame_desgaste_quebra", 100.0), atual + incremento)
	desgastes[ferramenta] = novo
	personagem["desgaste_ferramentas"] = desgastes
	var chance := regra(dados, "minigame_chance_quebra_base", 0.05) \
		+ fragilidade * regra(dados, "minigame_multiplicador_fragilidade", 0.60) \
		+ (novo / 100.0) * 0.25
	chance = clampf(chance, 0.05, regra(dados, "minigame_chance_quebra_maxima", 0.90))
	if chance_forcada >= 0.0:
		chance = clampf(chance_forcada, 0.0, 1.0)
	var quebrou := novo >= regra(dados, "minigame_desgaste_quebra", 100.0)
	if not quebrou:
		if chance_forcada >= 0.0:
			quebrou = chance_forcada >= 1.0
		else:
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			quebrou = rng.randf() < chance
	var nome := str(item.get("nome", ferramenta))
	if quebrou:
		_remover_ferramenta(personagem, ferramenta)
		desgastes[ferramenta] = 0.0
		personagem["desgaste_ferramentas"] = desgastes
	return {
		"quebrou": quebrou, "nome": nome, "desgaste": novo,
		"incremento": incremento, "chance": chance
	}


static func _remover_ferramenta(personagem: Dictionary, ferramenta: String) -> void:
	var equipamento: Dictionary = personagem.get("equipamento", {}).duplicate(true)
	if str(equipamento.get("arma", "")) != ferramenta:
		return
	equipamento["arma"] = ""
	personagem["equipamento"] = equipamento
	personagem["ferramentas_quebradas"] = int(personagem.get("ferramentas_quebradas", 0)) + 1
	personagem["ultima_ferramenta_quebrada"] = ferramenta


# Usado pelos testes e por efeitos que forçam a quebra.
static func quebrar_ferramenta(personagem: Dictionary, dados: Dictionary, prof_id: String, catalogo: Dictionary) -> String:
	var ferramenta := ferramenta_da_profissao(dados, prof_id)
	if ferramenta.is_empty():
		return ""
	var equipamento: Dictionary = personagem.get("equipamento", {})
	if str(equipamento.get("arma", "")) != ferramenta:
		return ""
	var item := Inventario.buscar_item(catalogo, ferramenta)
	_remover_ferramenta(personagem, ferramenta)
	var desgastes: Dictionary = personagem.get("desgaste_ferramentas", {}).duplicate(true)
	desgastes[ferramenta] = 0.0
	personagem["desgaste_ferramentas"] = desgastes
	return str(item.get("nome", ferramenta))


static func sorte_atual(personagem: Dictionary, prof_id: String) -> int:
	var sorte: Dictionary = personagem.get("sorte_profissao", {})
	return maxi(0, int(sorte.get(prof_id, 0)))


# Chance final de achado raro, já com o bônus de principal e a sorte acumulada.
static func chance_achado(personagem: Dictionary, dados: Dictionary, prof_id: String) -> float:
	var prof := obter_profissao(dados, prof_id)
	var achados: Array = prof.get("achados", [])
	if prof.is_empty() or achados.is_empty():
		return 0.0
	var chance := regra(dados, "chance_achado_base", 0.06)
	var bloco := bloco_raca(dados, str(personagem.get("raca_id", "")))
	if str(bloco.get("principal", "")) == prof_id:
		chance *= regra(dados, "multiplicador_achado_principal", 2.0)
	chance += float(sorte_atual(personagem, prof_id)) * regra(dados, "bonus_sorte_por_tentativa", 0.03)
	chance += Treinador.bonus_achado(personagem, prof_id)
	return minf(chance, regra(dados, "chance_achado_maxima", 0.60))


# Filtra os achados que a raça pode encontrar (ex.: diamante só de anão).
static func achados_elegiveis(dados: Dictionary, prof_id: String, raca_id: String, catalogo: Dictionary) -> Array:
	var prof := obter_profissao(dados, prof_id)
	var lista: Array = []
	for item_id in prof.get("achados", []):
		var item := Inventario.buscar_item(catalogo, str(item_id))
		if item.is_empty():
			continue
		var exclusiva := str(item.get("exclusivo_raca", ""))
		if not exclusiva.is_empty() and exclusiva != raca_id:
			continue
		lista.append(item)
	return lista


static func registrar_falha(personagem: Dictionary, prof_id: String) -> void:
	var sorte: Dictionary = personagem.get("sorte_profissao", {}).duplicate(true)
	sorte[prof_id] = sorte_atual(personagem, prof_id) + 1
	personagem["sorte_profissao"] = sorte


static func registrar_achado(personagem: Dictionary, prof_id: String) -> void:
	var sorte: Dictionary = personagem.get("sorte_profissao", {}).duplicate(true)
	sorte[prof_id] = 0
	personagem["sorte_profissao"] = sorte


# Sorteia um achado raro. Sempre atualiza a proteção contra azar.
static func sortear_achado(personagem: Dictionary, dados: Dictionary, prof_id: String, catalogo: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if rng.randf() < chance_achado(personagem, dados, prof_id):
		var elegiveis := achados_elegiveis(dados, prof_id, str(personagem.get("raca_id", "")), catalogo)
		if not elegiveis.is_empty():
			var escolhido: Dictionary = elegiveis[rng.randi_range(0, elegiveis.size() - 1)]
			registrar_achado(personagem, prof_id)
			return escolhido
	registrar_falha(personagem, prof_id)
	return {}


# Coleta em um nó: material comum + chance de achado raro.
static func coletar(personagem: Dictionary, dados: Dictionary, prof_id: String, catalogo: Dictionary, rng: RandomNumberGenerator = null) -> Dictionary:
	var prof := obter_profissao(dados, prof_id)
	if prof.is_empty() or not bool(prof.get("coletavel", false)):
		return {"ok": false, "mensagem": "Esta profissão não tem nó de coleta."}
	var materiais: Array = prof.get("materiais", [])
	if materiais.is_empty():
		return {"ok": false, "mensagem": "Esta profissão ainda não tem materiais."}

	var gerador: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		gerador.randomize()

	var multiplicador := multiplicador_coleta(personagem, dados, prof_id)
	var quantidade := maxi(1, roundi(float(gerador.randi_range(1, 3)) * multiplicador))
	var material_id := str(materiais[gerador.randi_range(0, materiais.size() - 1)])
	if not Inventario.adicionar_item(personagem, material_id, quantidade, catalogo):
		return {"ok": false, "mensagem": "Não foi possível guardar o material."}

	var achado := sortear_achado(personagem, dados, prof_id, catalogo, gerador)
	if not achado.is_empty():
		Inventario.adicionar_item(personagem, str(achado.get("id", "")), 1, catalogo)

	var coletas: Dictionary = personagem.get("coletas_profissao", {}).duplicate(true)
	coletas[prof_id] = int(coletas.get(prof_id, 0)) + 1
	personagem["coletas_profissao"] = coletas

	return {
		"ok": true,
		"profissao": prof_id,
		"material_item": Inventario.buscar_item(catalogo, material_id),
		"quantidade": quantidade,
		"multiplicador": multiplicador,
		"achado": achado,
	}


# Texto usado no painel P e no aviso do mundo.
static func texto_afinidade(dados: Dictionary, raca_id: String, prof_id: String) -> String:
	var bloco := bloco_raca(dados, raca_id)
	if bloco.is_empty():
		return "Neutra"
	if str(bloco.get("principal", "")) == prof_id:
		return "Principal (+%d%%)" % roundi(regra(dados, "bonus_principal", 0.25) * 100.0)
	if str(bloco.get("secundaria", "")) == prof_id:
		return "Secundária (+%d%%)" % roundi(regra(dados, "bonus_secundaria", 0.10) * 100.0)
	var fracas: Dictionary = bloco.get("fracas", {})
	if fracas.has(prof_id):
		return "Fraca (%d%%)" % roundi(float(fracas[prof_id]) * 100.0)
	return "Neutra"


static func cor_afinidade(dados: Dictionary, raca_id: String, prof_id: String) -> Color:
	var bloco := bloco_raca(dados, raca_id)
	if str(bloco.get("principal", "")) == prof_id:
		return Color("8ee06a")
	if str(bloco.get("secundaria", "")) == prof_id:
		return Color("6cc7ff")
	var fracas: Dictionary = bloco.get("fracas", {})
	if fracas.has(prof_id):
		return Color("ff8080")
	return Color("cfcfcf")
