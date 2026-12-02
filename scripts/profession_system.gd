# Profissões e farm (Marco 13A).
# Afinidades raciais, ferramenta equipada, chance de achado raro e a
# "proteção contra azar" (a chance sobe a cada tentativa sem achado).
extends RefCounted

const ARQUIVO_DADOS := "res://data/profissoes.json"
const Inventario = preload("res://scripts/inventory_system.gd")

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


# Afinidade racial × bônus da ferramenta equipada.
static func multiplicador_coleta(personagem: Dictionary, dados: Dictionary, prof_id: String) -> float:
	var multiplicador := afinidade(dados, str(personagem.get("raca_id", "")), prof_id)
	if ferramenta_equipada(personagem, dados, prof_id):
		multiplicador *= 1.0 + regra(dados, "bonus_ferramenta", 0.20)
	return multiplicador


# Marco 13A revisado: parâmetros da barra de precisão.
# Mais proficiência deixa a bolinha mais lenta; fragilidade da ferramenta
# acelera e aumenta a chance de quebra no erro total.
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
	var velocidade := regra(dados, "minigame_velocidade_base", 0.50)
	velocidade /= maxf(0.5, multiplicador)
	velocidade *= 1.0 + fragilidade
	if not equipada:
		velocidade *= regra(dados, "minigame_penalidade_maos_nuas", 1.35)
	var faixa := regra(dados, "minigame_faixa_acerto", 0.075)
	if not equipada:
		faixa *= regra(dados, "minigame_faixa_maos_nuas", 0.75)
	var chance_quebra := 0.0
	if equipada:
		chance_quebra = regra(dados, "minigame_chance_quebra_base", 0.10) \
			+ fragilidade * regra(dados, "minigame_multiplicador_fragilidade", 1.20)
		chance_quebra = clampf(chance_quebra, 0.0, regra(dados, "minigame_chance_quebra_maxima", 0.65))
	return {
		"multiplicador": multiplicador,
		"ferramenta": ferramenta,
		"ferramenta_nome": nome_ferramenta,
		"usa_ferramenta": equipada,
		"fragilidade": fragilidade,
		"velocidade": velocidade,
		"faixa_acerto": faixa,
		"chance_quebra": chance_quebra,
	}


# Erro total com ferramenta equipada pode destruí-la de vez.
static func quebrar_ferramenta(personagem: Dictionary, dados: Dictionary, prof_id: String, catalogo: Dictionary) -> String:
	var ferramenta := ferramenta_da_profissao(dados, prof_id)
	if ferramenta.is_empty():
		return ""
	var equipamento: Dictionary = personagem.get("equipamento", {})
	if str(equipamento.get("arma", "")) != ferramenta:
		return ""
	var item := Inventario.buscar_item(catalogo, ferramenta)
	equipamento["arma"] = ""
	personagem["equipamento"] = equipamento
	personagem["ferramentas_quebradas"] = int(personagem.get("ferramentas_quebradas", 0)) + 1
	personagem["ultima_ferramenta_quebrada"] = ferramenta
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
