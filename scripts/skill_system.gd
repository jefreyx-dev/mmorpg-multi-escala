extends RefCounted

# Leitura e regras da árvore de habilidades. Nomes e descrições vivem no JSON.
const ARQUIVO_DADOS := "res://data/habilidades.json"
const Equipamento = preload("res://scripts/equipment_system.gd")
const MAXIMO_RANK := 10
const BONUS_POR_RANK := 0.08
const BONUS_AFINIDADE := 0.10


static func carregar_dados() -> Dictionary:
	var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
	if arquivo == null:
		push_error("Não foi possível abrir res://data/habilidades.json")
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if dados is Dictionary:
		return dados
	push_error("O arquivo habilidades.json contém JSON inválido.")
	return {}


static func obter_classe(dados: Dictionary, id: String) -> Dictionary:
	for classe in dados.get("classes", []):
		if classe is Dictionary and str(classe.get("id", "")) == id:
			return classe
	return {}


# Marco 14: cada raça começa com 3 classes disponíveis entre as 14.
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
