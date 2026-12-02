extends RefCounted

# Leitura e regras da árvore de habilidades. Nomes e descrições vivem no JSON.
const ARQUIVO_DADOS := "res://data/habilidades.json"
const ARQUIVO_TRILHAS := "res://data/trilhas_classes.json"
const Equipamento = preload("res://scripts/equipment_system.gd")
const MAXIMO_RANK := 10
const BONUS_POR_RANK := 0.08
const BONUS_AFINIDADE := 0.10


static func carregar_dados() -> Dictionary:
	var dados := _ler_json(ARQUIVO_DADOS)
	if dados.is_empty():
		push_error("Não foi possível abrir res://data/habilidades.json")
		return {}
	_expandir_trilhas(dados)
	return dados


static func _ler_json(caminho: String) -> Dictionary:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		push_error("Não foi possível abrir " + caminho)
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if dados is Dictionary:
		return dados
	push_error("JSON inválido em " + caminho)
	return {}


# Marco 14 revisado: as trilhas evolutivas viram classes comuns para o resto
# do jogo. Cada estágio herda as habilidades do arquétipo e ganha bônus próprio.
static func _expandir_trilhas(dados: Dictionary) -> void:
	var trilhas := _ler_json(ARQUIVO_TRILHAS)
	if trilhas.is_empty():
		return
	var classes: Array = dados.get("classes", [])
	var mapa: Dictionary = {}
	var racas: Dictionary = trilhas.get("racas", {})
	for raca_id in racas.keys():
		var linhagens: Array = racas[raca_id]
		var ids_iniciais: Array = []
		for entrada in linhagens:
			if not entrada is Dictionary:
				continue
			var linhagem: Dictionary = entrada
			var arquetipo := obter_classe_interno(classes, str(linhagem.get("arquetipo", "")))
			var estagios: Array = linhagem.get("estagios", [])
			var criadas: Array = []
			for i in estagios.size():
				if not estagios[i] is Dictionary:
					continue
				var estagio: Dictionary = estagios[i]
				var habilidades: Array = arquetipo.get("habilidades", []).duplicate(true)
				for extra in estagio.get("habilidades_extra", []):
					if extra is Dictionary:
						habilidades.append(extra)
				var classe: Dictionary = {
					"id": str(estagio.get("id", "")),
					"nome": str(estagio.get("nome", "Classe")),
					"tipo": "evolutiva",
					"atributos_principais": linhagem.get("atributos_principais", arquetipo.get("atributos_principais", [])).duplicate(true),
					"raca": str(raca_id),
					"linhagem": str(linhagem.get("id", "")),
					"linhagem_nome": str(linhagem.get("nome", "")),
					"estagio": i,
					"total_estagios": estagios.size(),
					"nivel": int(estagio.get("nivel", [10, 30, 60][mini(i, 2)])),
					"bonus_atributos": estagio.get("bonus_atributos", {}).duplicate(true),
					"evolucao": "",
					"proximo_nivel": 0,
					"habilidades": habilidades
				}
				classes.append(classe)
				criadas.append(classe)
				if i == 0:
					ids_iniciais.append(str(classe.get("id", "")))
			for i in maxi(0, criadas.size() - 1):
				var atual: Dictionary = criadas[i]
				var proxima: Dictionary = criadas[i + 1]
				atual["evolucao"] = str(proxima.get("id", ""))
				atual["proximo_nivel"] = int(proxima.get("nivel", 0))
		mapa[raca_id] = ids_iniciais
	dados["classes"] = classes
	dados["classes_por_raca"] = mapa
	dados["trilhas_racas"] = racas


static func obter_classe_interno(classes: Array, id: String) -> Dictionary:
	for classe in classes:
		if classe is Dictionary and str(classe.get("id", "")) == id:
			return classe
	return {}


static func obter_classe(dados: Dictionary, id: String) -> Dictionary:
	return obter_classe_interno(dados.get("classes", []), id)


# Marco 14: a raça escolhe entre 3 linhagens no nível 10.
static func classes_da_raca(dados: Dictionary, raca_id: String) -> Array:
	var mapa: Dictionary = dados.get("classes_por_raca", {})
	var ids: Array = mapa.get(raca_id, [])
	if not ids.is_empty():
		return ids
	# Sem mapeamento (save antigo ou teste): libera todas.
	var todas: Array = []
	for classe in dados.get("classes", []):
		if classe is Dictionary:
			todas.append(str(classe.get("id", "")))
	return todas


static func classe_disponivel(dados: Dictionary, raca_id: String, classe_id: String) -> bool:
	return classes_da_raca(dados, raca_id).has(classe_id)


# Devolve "" quando a escolha é aceita; senão, a mensagem de erro.
static func escolher_classe(personagem: Dictionary, dados: Dictionary, classe_id: String) -> String:
	if int(personagem.get("nivel", 1)) < 10:
		return "A escolha de classe fica disponível no nível 10."
	if not str(personagem.get("classe_id", "")).is_empty():
		return "A classe já foi escolhida e não pode ser trocada."
	if obter_classe(dados, classe_id).is_empty():
		return "Classe inválida."
	if not classe_disponivel(dados, str(personagem.get("raca_id", "")), classe_id):
		return "Esta classe não está disponível para a sua raça."
	personagem["classe_id"] = classe_id
	return ""


# Caminho completo da linhagem (inicial -> evolução 2 -> evolução 3).
static func caminho_linhagem(dados: Dictionary, classe_id: String) -> Array:
	var classe := obter_classe(dados, classe_id)
	if classe.is_empty():
		return []
	var linhagem := str(classe.get("linhagem", ""))
	if linhagem.is_empty():
		return [classe]
	var lista: Array = []
	for entrada in dados.get("classes", []):
		if entrada is Dictionary and str(entrada.get("linhagem", "")) == linhagem:
			lista.append(entrada)
	# Ordena manualmente os 3 estágios, sem depender de lambda.
	for i in lista.size():
		for j in range(i + 1, lista.size()):
			var atual: Dictionary = lista[i]
			var proximo: Dictionary = lista[j]
			if int(proximo.get("estagio", 0)) < int(atual.get("estagio", 0)):
				lista[i] = proximo
				lista[j] = atual
	return lista


static func proxima_evolucao(dados: Dictionary, personagem: Dictionary) -> Dictionary:
	var atual := obter_classe(dados, str(personagem.get("classe_id", "")))
	if atual.is_empty():
		return {}
	var proximo_id := str(atual.get("evolucao", ""))
	if proximo_id.is_empty():
		return {}
	var proximo := obter_classe(dados, proximo_id)
	if proximo.is_empty() or int(personagem.get("nivel", 1)) < int(proximo.get("nivel", 999)):
		return {}
	return proximo


# Aplica a evolução automaticamente ao alcançar o nível exigido.
# Devolve os nomes das classes alcançadas (para aviso no HUD).
static func evoluir_se_possivel(personagem: Dictionary, dados: Dictionary) -> Array:
	var nomes: Array = []
	var guarda := 0
	while guarda < 5:
		var proximo := proxima_evolucao(dados, personagem)
		if proximo.is_empty():
			break
		_aplicar_bonus_classe(personagem, proximo)
		personagem["classe_id"] = str(proximo.get("id", ""))
		nomes.append(str(proximo.get("nome", "")))
		guarda += 1
	return nomes


static func _aplicar_bonus_classe(personagem: Dictionary, classe: Dictionary) -> void:
	var bonus: Dictionary = classe.get("bonus_atributos", {})
	if bonus.is_empty():
		return
	var atributos: Dictionary = personagem.get("atributos", {}).duplicate(true)
	var bases: Dictionary = personagem.get("atributos_base", {}).duplicate(true)
	for atributo in bonus:
		var ganho := float(bonus[atributo])
		var anterior := float(atributos.get(atributo, 0.0))
		atributos[atributo] = anterior + ganho
		if not bases.is_empty():
			bases[atributo] = float(bases.get(atributo, anterior)) + ganho
	personagem["atributos"] = atributos
	if not bases.is_empty():
		personagem["atributos_base"] = bases
	var evolucoes: Array = personagem.get("evolucoes_classe", []).duplicate(true)
	evolucoes.append(str(classe.get("id", "")))
	personagem["evolucoes_classe"] = evolucoes


static func tem_afinidade(personagem: Dictionary, classe: Dictionary) -> bool:
	var multiplicadores: Dictionary = personagem.get("multiplicadores", {})
	for atributo in classe.get("atributos_principais", []):
		if float(multiplicadores.get(atributo, 1.0)) > 1.0:
			return true
	return false


static func pode_escolher_classe(personagem: Dictionary) -> bool:
	return int(personagem.get("nivel", 1)) >= 10 and str(personagem.get("classe_id", "")).is_empty()


static func pode_subir_rank(personagem: Dictionary, habilidade: Dictionary, tipo: String) -> bool:
	if habilidade.is_empty() or int(personagem.get("pontos_habilidade", 0)) <= 0:
		return false
	if int(personagem.get("nivel", 1)) < int(habilidade.get("nivel_desbloqueio", 1)):
		return false
	if tipo == "classe" and str(personagem.get("classe_id", "")).is_empty():
		return false
	var ranks: Dictionary = personagem.get("ranks_habilidade", {})
	return int(ranks.get(str(habilidade.get("id", "")), 0)) < MAXIMO_RANK


static func subir_rank(personagem: Dictionary, habilidade: Dictionary, tipo: String) -> bool:
	if not pode_subir_rank(personagem, habilidade, tipo):
		return false
	var ranks: Dictionary = personagem.get("ranks_habilidade", {}).duplicate(true)
	var id := str(habilidade.get("id", ""))
	ranks[id] = int(ranks.get(id, 0)) + 1
	personagem["ranks_habilidade"] = ranks
	personagem["pontos_habilidade"] = int(personagem.get("pontos_habilidade", 0)) - 1
	return true


static func efeito_percentual(personagem: Dictionary, habilidade: Dictionary, tipo: String, classe: Dictionary = {}) -> int:
	var ranks: Dictionary = personagem.get("ranks_habilidade", {})
	var rank := int(ranks.get(str(habilidade.get("id", "")), 0))
	if rank <= 0:
		return 100
	var efeito := 1.0 + float(rank - 1) * BONUS_POR_RANK
	if tipo == "classe" and tem_afinidade(personagem, classe):
		efeito *= 1.0 + BONUS_AFINIDADE
	return roundi(efeito * 100.0)


# Custo e recarga vêm do JSON; ranks só mudam o efeito.
static func custo_mana(habilidade: Dictionary) -> int:
	return maxi(0, int(habilidade.get("custo_mana", 0)))


static func recarga(habilidade: Dictionary) -> int:
	return maxi(1, int(habilidade.get("recarga", 1)))


static func poder(habilidade: Dictionary) -> float:
	return maxf(0.0, float(habilidade.get("poder", 1.0)))


# Multiplicador de efeito: rank 1 = 100%, cada rank a mais soma +8%.
# Afinidade racial de classe soma +10% em cima.
static func multiplicador_rank(personagem: Dictionary, habilidade: Dictionary, tipo: String, classe: Dictionary = {}) -> float:
	var ranks: Dictionary = personagem.get("ranks_habilidade", {})
	var rank := maxi(0, int(ranks.get(str(habilidade.get("id", "")), 0)))
	var multiplicador := 1.0 + BONUS_POR_RANK * float(maxi(rank - 1, 0))
	if tipo == "classe" and tem_afinidade(personagem, classe):
		multiplicador *= 1.0 + BONUS_AFINIDADE
	return multiplicador


# Habilidades raciais + de classe já desbloqueadas e utilizáveis em combate.
static func habilidades_de_combate(personagem: Dictionary, dados: Dictionary) -> Array:
	var lista: Array = []
	var nivel := int(personagem.get("nivel", 1))
	var raca: Dictionary = dados.get("racas", {}).get(str(personagem.get("raca_id", "")), {})
	for habilidade in raca.get("habilidades", []):
		if bool(habilidade.get("em_combate", false)) and nivel >= int(habilidade.get("nivel_desbloqueio", 1)):
			lista.append({"habilidade": habilidade, "tipo": "racial", "classe": {}})

	var classe := obter_classe(dados, str(personagem.get("classe_id", "")))
	if not classe.is_empty():
		for habilidade in classe.get("habilidades", []):
			if bool(habilidade.get("em_combate", false)) and nivel >= int(habilidade.get("nivel_desbloqueio", 1)):
				lista.append({"habilidade": habilidade, "tipo": "classe", "classe": classe})

	# Habilidades de itens equipados (únicos, lendários e supremos).
	lista.append_array(Equipamento.habilidades_equipamento(
		personagem, Equipamento.carregar_catalogo()))
	return lista
