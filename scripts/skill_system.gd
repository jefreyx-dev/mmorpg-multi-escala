extends RefCounted

# Leitura e regras da árvore de habilidades. Nomes e descrições vivem no JSON.
const ARQUIVO_DADOS := "res://data/habilidades.json"
const ARQUIVO_TRILHAS := "res://data/trilhas_classes.json"
const Equipamento = preload("res://scripts/equipment_system.gd")
const MAXIMO_RANK := 10
const BONUS_POR_RANK := 0.08
const BONUS_AFINIDADE := 0.10
const NIVEIS_TRILHA := [10, 30, 60]

# Marco 14 revisado: cada ramo tem um foco. O estágio 2 melhora duas
# habilidades antigas e adiciona duas novas; o estágio 3 melhora mais três
# e adiciona três, fechando o percurso com 9 habilidades ativas.
const FOCOS := {
	"dano": {
		"estagio2": [
			{"nome": "Golpe Brutal", "tipo": "dano", "efeito": "dano", "custo_mana": 14, "recarga": 1, "poder": 1.35, "alvo": "inimigo", "descricao": "Explora a abertura do inimigo com um golpe pesado."},
			{"nome": "Sede de Sangue", "tipo": "dano", "efeito": "dano", "custo_mana": 18, "recarga": 2, "poder": 1.55, "alvo": "inimigo", "descricao": "Sacrifica a guarda para causar dano brutal."}
		],
		"estagio3": [
			{"nome": "Execução", "tipo": "dano", "efeito": "dano", "custo_mana": 22, "recarga": 2, "poder": 2.10, "alvo": "inimigo", "descricao": "Um golpe pensado para encerrar a luta."},
			{"nome": "Fúria Imparável", "tipo": "dano", "efeito": "dano", "custo_mana": 24, "recarga": 2, "poder": 2.35, "alvo": "inimigo", "descricao": "Avança sem recuar, atropelando a defesa inimiga."},
			{"nome": "Golpe Cataclísmico", "tipo": "dano", "efeito": "dano", "custo_mana": 30, "recarga": 3, "poder": 2.80, "alvo": "inimigo", "descricao": "Concentra toda a força em um único impacto devastador."}
		]
	},
	"defesa": {
		"estagio2": [
			{"nome": "Muralha de Aço", "tipo": "defesa", "efeito": "defesa", "custo_mana": 14, "recarga": 2, "poder": 0.60, "alvo": "proprio", "descricao": "Ergue uma guarda difícil de romper."},
			{"nome": "Contra-Ataque", "tipo": "defesa", "efeito": "defesa", "custo_mana": 16, "recarga": 2, "poder": 0.50, "alvo": "proprio", "descricao": "Prepara a defesa e o próximo golpe."}
		],
		"estagio3": [
			{"nome": "Bastião Inabalável", "tipo": "defesa", "efeito": "defesa", "custo_mana": 20, "recarga": 2, "poder": 0.85, "alvo": "proprio", "descricao": "Torna o corpo uma fortaleza viva."},
			{"nome": "Pele de Pedra", "tipo": "defesa", "efeito": "defesa", "custo_mana": 22, "recarga": 2, "poder": 0.75, "alvo": "proprio", "descricao": "Endurece a pele contra qualquer impacto."},
			{"nome": "Retaliação", "tipo": "dano", "efeito": "dano", "custo_mana": 24, "recarga": 2, "poder": 1.80, "alvo": "inimigo", "descricao": "Devolve o ataque com força redobrada."}
		]
	},
	"cura": {
		"estagio2": [
			{"nome": "Bênção Restauradora", "tipo": "cura", "efeito": "cura", "custo_mana": 14, "recarga": 1, "poder": 1.15, "alvo": "proprio", "descricao": "Uma bênção que fecha feridas rapidamente."},
			{"nome": "Seiva Vital", "tipo": "cura", "efeito": "cura", "custo_mana": 16, "recarga": 2, "poder": 0.95, "alvo": "proprio", "descricao": "Canaliza a energia da vida para se recuperar."}
		],
		"estagio3": [
			{"nome": "Cura Ancestral", "tipo": "cura", "efeito": "cura", "custo_mana": 22, "recarga": 1, "poder": 2.10, "alvo": "proprio", "descricao": "Invoca a memória dos antigos para restaurar a vida."},
			{"nome": "Regeneração", "tipo": "cura", "efeito": "cura", "custo_mana": 24, "recarga": 2, "poder": 1.55, "alvo": "proprio", "descricao": "Acelera a recuperação natural do corpo."},
			{"nome": "Milagre", "tipo": "cura", "efeito": "cura", "custo_mana": 30, "recarga": 3, "poder": 3.00, "alvo": "proprio", "descricao": "Um milagre que devolve quase toda a vitalidade."}
		]
	},
	"magia": {
		"estagio2": [
			{"nome": "Explosão Arcana", "tipo": "dano", "efeito": "dano", "custo_mana": 16, "recarga": 1, "poder": 1.40, "alvo": "inimigo", "descricao": "Concentra mana em uma explosão precisa."},
			{"nome": "Raio Elemental", "tipo": "dano", "efeito": "dano", "custo_mana": 18, "recarga": 2, "poder": 1.30, "alvo": "inimigo", "descricao": "Um raio carregado do elemento do conjurador."}
		],
		"estagio3": [
			{"nome": "Tempestade Arcana", "tipo": "dano", "efeito": "dano", "custo_mana": 24, "recarga": 2, "poder": 1.95, "alvo": "inimigo", "descricao": "Uma tempestade de energia arcana cai sobre o alvo."},
			{"nome": "Cataclismo", "tipo": "dano", "efeito": "dano", "custo_mana": 28, "recarga": 2, "poder": 2.45, "alvo": "inimigo", "descricao": "Rasga o espaço e despeja destruição."},
			{"nome": "Aniquilação", "tipo": "dano", "efeito": "dano", "custo_mana": 34, "recarga": 3, "poder": 3.10, "alvo": "inimigo", "descricao": "Apaga a existência do alvo em um clarão."}
		]
	},
	"controle": {
		"estagio2": [
			{"nome": "Grilhões de Gelo", "tipo": "dano", "efeito": "dano", "custo_mana": 14, "recarga": 2, "poder": 1.10, "alvo": "inimigo", "descricao": "Prende o inimigo e causa dano com o frio."},
			{"nome": "Nevoeiro", "tipo": "defesa", "efeito": "defesa", "custo_mana": 15, "recarga": 2, "poder": 0.55, "alvo": "proprio", "descricao": "Esconde a posição e dificulta o próximo golpe."}
		],
		"estagio3": [
			{"nome": "Prisão Dimensional", "tipo": "dano", "efeito": "dano", "custo_mana": 22, "recarga": 2, "poder": 1.85, "alvo": "inimigo", "descricao": "Aprisiona o alvo em uma fenda dimensional."},
			{"nome": "Silêncio", "tipo": "defesa", "efeito": "defesa", "custo_mana": 24, "recarga": 2, "poder": 0.90, "alvo": "proprio", "descricao": "Cala o inimigo e ergue uma barreira de silêncio."},
			{"nome": "Dominação", "tipo": "dano", "efeito": "dano", "custo_mana": 28, "recarga": 3, "poder": 2.30, "alvo": "inimigo", "descricao": "Assume o controle da vontade do alvo por um instante."}
		]
	},
	"suporte": {
		"estagio2": [
			{"nome": "Aura de Vigor", "tipo": "cura", "efeito": "cura", "custo_mana": 13, "recarga": 1, "poder": 0.85, "alvo": "proprio", "descricao": "Uma aura que revitaliza quem está por perto."},
			{"nome": "Canção de Guerra", "tipo": "defesa", "efeito": "defesa", "custo_mana": 15, "recarga": 2, "poder": 0.55, "alvo": "proprio", "descricao": "Inspira o grupo a resistir ao próximo golpe."}
		],
		"estagio3": [
			{"nome": "Inspiração Suprema", "tipo": "cura", "efeito": "cura", "custo_mana": 20, "recarga": 1, "poder": 1.65, "alvo": "proprio", "descricao": "Renova as forças com uma inspiração inesquecível."},
			{"nome": "Bênção do Grupo", "tipo": "defesa", "efeito": "defesa", "custo_mana": 22, "recarga": 2, "poder": 0.90, "alvo": "proprio", "descricao": "Estende a proteção a todos os aliados."},
			{"nome": "Lenda Viva", "tipo": "cura", "efeito": "cura", "custo_mana": 28, "recarga": 3, "poder": 2.45, "alvo": "proprio", "descricao": "A própria lenda do herói o mantém de pé."}
		]
	}
}

const HABILIDADES_GENERICAS := [
	{"nome": "Golpe Firmado", "tipo": "dano", "efeito": "dano", "custo_mana": 10, "recarga": 1, "poder": 1.0, "alvo": "inimigo", "descricao": "Um ataque simples e confiável."},
	{"nome": "Guarda Prática", "tipo": "defesa", "efeito": "defesa", "custo_mana": 12, "recarga": 2, "poder": 0.40, "alvo": "proprio", "descricao": "Assume uma postura defensiva."},
	{"nome": "Respiração Controlada", "tipo": "cura", "efeito": "cura", "custo_mana": 14, "recarga": 2, "poder": 0.70, "alvo": "proprio", "descricao": "Recupera o fôlego e um pouco de vida."},
	{"nome": "Ataque Certeiro", "tipo": "dano", "efeito": "dano", "custo_mana": 13, "recarga": 1, "poder": 1.15, "alvo": "inimigo", "descricao": "Mira um ponto fraco do inimigo."}
]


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


# Marco 14 revisado: as trilhas ramificadas viram classes comuns para o resto
# do jogo. Cada linhagem tem 1 inicial, 2 ramos e 2 formas finais.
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
			var arquetipo: Dictionary = obter_classe_interno(classes, str(linhagem.get("arquetipo", "")))
			var atributos: Array = linhagem.get("atributos_principais", arquetipo.get("atributos_principais", [])).duplicate(true)
			var escala := _atributo_escala(atributos, arquetipo)
			var base: Array = _habilidades_base(arquetipo, escala)
			var inicial: Dictionary = _montar_classe(
				str(linhagem.get("id", "")), str(linhagem.get("nome", "Classe")),
				raca_id, linhagem, 0, 10, "", "", base, {}, []
			)
			inicial["opcoes_evolucao"] = []
			classes.append(inicial)
			ids_iniciais.append(str(inicial.get("id", "")))
			for ramo_entrada in linhagem.get("ramos", []):
				if not ramo_entrada is Dictionary:
					continue
				var ramo: Dictionary = ramo_entrada
				var foco := str(ramo.get("foco", "dano"))
				var ramo_id := str(ramo.get("id", ""))
				var dados_ramo: Dictionary = _habilidades_ramo(base, foco, ramo_id, escala)
				var habilidades_ramo: Array = dados_ramo.get("habilidades", [])
				var classe_ramo: Dictionary = _montar_classe(
					ramo_id, str(ramo.get("nome", "Ramo")),
					raca_id, linhagem, 1, 30, ramo_id, foco, habilidades_ramo,
					_bonus_ramo(atributos, 2, 1), dados_ramo.get("substituidas", [])
				)
				var final_entrada: Dictionary = ramo.get("final", {})
				var final_id := str(final_entrada.get("id", ""))
				var habilidades_final: Array = _habilidades_final(habilidades_ramo, foco, final_id, escala)
				var classe_final: Dictionary = _montar_classe(
					final_id, str(final_entrada.get("nome", "Forma Final")),
					raca_id, linhagem, 2, 60, ramo_id, foco, habilidades_final,
					_bonus_ramo(atributos, 4, 2), []
				)
				classe_ramo["evolucao"] = final_id
				classe_ramo["proximo_nivel"] = 60
				classe_final["evolucao"] = ""
				classe_final["proximo_nivel"] = 0
				inicial["opcoes_evolucao"].append(ramo_id)
				classes.append(classe_ramo)
				classes.append(classe_final)
		mapa[raca_id] = ids_iniciais
	dados["classes"] = classes
	dados["classes_por_raca"] = mapa
	dados["trilhas_racas"] = racas


static func _atributo_escala(atributos: Array, arquetipo: Dictionary) -> String:
	if not atributos.is_empty():
		return str(atributos[0])
	var principais: Array = arquetipo.get("atributos_principais", [])
	if not principais.is_empty():
		return str(principais[0])
	return "forca"


# Habilidades de combate do arquétipo. Arquétipos sem combate recebem um
# conjunto genérico para que a linhagem sempre comece com 4 habilidades.
static func _habilidades_base(arquetipo: Dictionary, escala: String) -> Array:
	var lista: Array = []
	for habilidade in arquetipo.get("habilidades", []):
		if habilidade is Dictionary and bool(habilidade.get("em_combate", false)) \
				and str(habilidade.get("efeito", "")) != "utilidade":
			lista.append(habilidade.duplicate(true))
	var indice := 0
	while lista.size() < 4 and indice < HABILIDADES_GENERICAS.size():
		var modelo: Dictionary = HABILIDADES_GENERICAS[indice]
		var generica: Dictionary = modelo.duplicate(true)
		generica["id"] = "%s_base_%d" % [str(arquetipo.get("id", "classe")), indice]
		generica["atributos"] = [escala]
		generica["escala"] = escala
		generica["nivel_desbloqueio"] = 10
		generica["em_combate"] = true
		lista.append(generica)
		indice += 1
	return lista


static func _montar_classe(
	id: String, nome: String, raca_id: String, linhagem: Dictionary,
	estagio: int, nivel: int, ramo: String, foco: String, habilidades: Array,
	bonus: Dictionary, substituidas: Array
) -> Dictionary:
	return {
		"id": id,
		"nome": nome,
		"tipo": "evolutiva",
		"atributos_principais": linhagem.get("atributos_principais", []).duplicate(true),
		"raca": raca_id,
		"linhagem": str(linhagem.get("id", "")),
		"linhagem_nome": str(linhagem.get("nome", "")),
		"ramo": ramo,
		"foco": foco,
		"estagio": estagio,
		"total_estagios": 3,
		"nivel": nivel,
		"bonus_atributos": bonus,
		"evolucao": "",
		"proximo_nivel": 30 if estagio == 0 else (60 if estagio == 1 else 0),
		"opcoes_evolucao": [],
		"habilidades": habilidades,
		"habilidades_substituidas": substituidas
	}


static func _bonus_ramo(atributos: Array, principal: int, secundario: int) -> Dictionary:
	var bonus: Dictionary = {}
	if atributos.is_empty():
		return bonus
	bonus[str(atributos[0])] = principal
	if atributos.size() > 1:
		bonus[str(atributos[1])] = secundario
	return bonus


# Estágio 2: melhora 2 habilidades antigas e adiciona 2 do foco.
static func _habilidades_ramo(base: Array, foco: String, classe_id: String, escala: String) -> Dictionary:
	var ativas: Array = base.duplicate(true)
	var substituidas: Array = []
	for i in mini(2, ativas.size()):
		var antiga: Dictionary = ativas[i]
		substituidas.append({"id": str(antiga.get("id", "")), "nome": str(antiga.get("nome", ""))})
		ativas[i] = _melhorar_habilidade(antiga, 2, classe_id)
	ativas.append_array(_habilidades_foco(foco, classe_id, escala, 30, 1))
	return {"habilidades": ativas, "substituidas": substituidas}


# Estágio 3: todas as 4 habilidades herdadas viram III (nenhuma versão fraca
# continua ativa), as 2 do foco anterior permanecem e entram 3 novas.
static func _habilidades_final(ramo: Array, foco: String, classe_id: String, escala: String) -> Array:
	var ativas: Array = ramo.duplicate(true)
	for i in mini(4, ativas.size()):
		ativas[i] = _melhorar_habilidade(ativas[i], 3, classe_id)
	ativas.append_array(_habilidades_foco(foco, classe_id, escala, 60, 2))
	return ativas


static func _melhorar_habilidade(habilidade: Dictionary, nivel_melhoria: int, classe_id: String) -> Dictionary:
	var nova: Dictionary = habilidade.duplicate(true)
	var id_original := str(habilidade.get("id", ""))
	nova["id"] = "%s_up%d_%s" % [classe_id, nivel_melhoria, id_original]
	var nome_base := str(habilidade.get("nome", "Habilidade"))
	nome_base = nome_base.trim_suffix(" III").trim_suffix(" II")
	nova["nome"] = nome_base + (" III" if nivel_melhoria >= 3 else " II")
	nova["poder"] = float(habilidade.get("poder", 1.0)) * (1.35 if nivel_melhoria == 2 else 1.80)
	nova["custo_mana"] = maxi(1, roundi(float(habilidade.get("custo_mana", 1)) * 1.10))
	nova["nivel_desbloqueio"] = int(habilidade.get("nivel_desbloqueio", 1))
	nova["substitui"] = id_original
	nova["substitui_nome"] = str(habilidade.get("nome", ""))
	nova["descricao"] = str(habilidade.get("descricao", "")) + " Versão aprimorada."
	return nova


static func _habilidades_foco(foco: String, classe_id: String, escala: String, nivel: int, estagio: int) -> Array:
	var bloco: Dictionary = FOCOS.get(foco, FOCOS["dano"])
	var chave := "estagio2" if estagio == 1 else "estagio3"
	var lista: Array = []
	var indice := 0
	for modelo_entrada in bloco.get(chave, []):
		if not modelo_entrada is Dictionary:
			continue
		var modelo: Dictionary = modelo_entrada
		var habilidade: Dictionary = modelo.duplicate(true)
		habilidade["id"] = "%s_foco_%s_%d_%d" % [classe_id, foco, estagio, indice]
		habilidade["atributos"] = [escala]
		habilidade["escala"] = escala
		habilidade["nivel_desbloqueio"] = nivel
		habilidade["em_combate"] = true
		lista.append(habilidade)
		indice += 1
	return lista


static func obter_classe_interno(classes: Array, id: String) -> Dictionary:
	for classe in classes:
		if classe is Dictionary and str(classe.get("id", "")) == id:
			return classe
	return {}


static func obter_classe(dados: Dictionary, id: String) -> Dictionary:
	var classe := obter_classe_interno(dados.get("classes", []), id)
	if not classe.is_empty():
		return classe
	return _classe_legada(dados, id)


# Compatibilidade com saves lineares antigos (id_1, id_2, id_3).
# O ramo antigo vira o primeiro ramo da nova árvore.
static func _classe_legada(dados: Dictionary, id: String) -> Dictionary:
	var base := id
	var estagio := 0
	if id.ends_with("_1"):
		base = id.left(id.length() - 2)
	elif id.ends_with("_2"):
		base = id.left(id.length() - 2)
		estagio = 1
	elif id.ends_with("_3"):
		base = id.left(id.length() - 2)
		estagio = 2
	else:
		return {}
	var inicial := obter_classe_interno(dados.get("classes", []), base)
	if inicial.is_empty() or int(inicial.get("estagio", -1)) != 0:
		return {}
	if estagio == 0:
		return inicial
	var opcoes: Array = inicial.get("opcoes_evolucao", [])
	if opcoes.is_empty():
		return {}
	var ramo := obter_classe_interno(dados.get("classes", []), str(opcoes[0]))
	if estagio == 1:
		return ramo
	return obter_classe_interno(dados.get("classes", []), str(ramo.get("evolucao", "")))


# Marco 14: a raça escolhe entre 3 linhagens no nível 10.
static func classes_da_raca(dados: Dictionary, raca_id: String) -> Array:
	var mapa: Dictionary = dados.get("classes_por_raca", {})
	if mapa.is_empty():
		# Sem trilhas carregadas (teste isolado): libera todas.
		var todas: Array = []
		for classe in dados.get("classes", []):
			if classe is Dictionary:
				todas.append(str(classe.get("id", "")))
		return todas
	return mapa.get(raca_id, [])


static func classe_disponivel(dados: Dictionary, raca_id: String, classe_id: String) -> bool:
	return classes_da_raca(dados, raca_id).has(classe_id)


# Devolve "" quando a escolha é aceita; senão, a mensagem de erro.
static func escolher_classe(personagem: Dictionary, dados: Dictionary, classe_id: String) -> String:
	if int(personagem.get("nivel", 1)) < 10:
		return "A escolha de classe fica disponível no nível 10."
	var atual_id := str(personagem.get("classe_id", ""))
	if not atual_id.is_empty() and not obter_classe(dados, atual_id).is_empty():
		return "A classe já foi escolhida e não pode ser trocada."
	var classe := obter_classe(dados, classe_id)
	if classe.is_empty():
		return "Classe inválida."
	if not classe_disponivel(dados, str(personagem.get("raca_id", "")), classe_id):
		return "Esta classe não está disponível para a sua raça."
	if not atual_id.is_empty():
		# Save de uma árvore antiga com id desconhecido: recomeça o caminho.
		personagem["historico_classes"] = []
		personagem["evolucoes_classe"] = []
	personagem["classe_id"] = classe_id
	personagem["ramo_id"] = ""
	personagem["aviso_ramo_mostrado"] = false
	_registrar_historico(personagem, classe)
	return ""


# Ramos disponíveis no nível 30 para quem ainda está na classe inicial.
static func opcoes_evolucao(dados: Dictionary, personagem: Dictionary) -> Array:
	var atual := obter_classe(dados, str(personagem.get("classe_id", "")))
	if atual.is_empty() or int(atual.get("estagio", 0)) != 0:
		return []
	if int(personagem.get("nivel", 1)) < 30:
		return []
	var lista: Array = []
	for opcao_id in atual.get("opcoes_evolucao", []):
		var classe := obter_classe(dados, str(opcao_id))
		if not classe.is_empty():
			lista.append(classe)
	return lista


static func evolucao_pendente(dados: Dictionary, personagem: Dictionary) -> bool:
	return not opcoes_evolucao(dados, personagem).is_empty()


# Escolha do ramo no nível 30. Devolve "" quando aceita.
static func evoluir_classe(personagem: Dictionary, dados: Dictionary, classe_id: String) -> String:
	var atual := obter_classe(dados, str(personagem.get("classe_id", "")))
	if atual.is_empty():
		return "Classe atual inválida."
	if int(atual.get("estagio", 0)) != 0:
		return "A escolha de ramo já foi feita."
	if int(personagem.get("nivel", 1)) < 30:
		return "A escolha de ramo fica disponível no nível 30."
	var alvo: Dictionary = {}
	for opcao in opcoes_evolucao(dados, personagem):
		if opcao is Dictionary and str(opcao.get("id", "")) == classe_id:
			alvo = opcao
	if alvo.is_empty():
		return "Este ramo não está disponível para a sua linhagem."
	_aplicar_bonus_classe(personagem, alvo)
	personagem["classe_id"] = classe_id
	personagem["ramo_id"] = str(alvo.get("ramo", ""))
	personagem["aviso_ramo_mostrado"] = false
	return ""


# Caminho percorrido: inicial -> ramo escolhido -> forma final.
static func caminho_linhagem(dados: Dictionary, classe_id: String) -> Array:
	var classe := obter_classe(dados, classe_id)
	if classe.is_empty():
		return []
	var estagio := int(classe.get("estagio", 0))
	var linhagem := str(classe.get("linhagem", ""))
	if estagio <= 0 or linhagem.is_empty():
		return [classe]
	var caminho: Array = []
	var inicial := _classe_da_linhagem(dados, linhagem, 0)
	if not inicial.is_empty():
		caminho.append(inicial)
	if estagio >= 1:
		var ramo := obter_classe(dados, str(classe.get("ramo", "")))
		if not ramo.is_empty():
			caminho.append(ramo)
	if estagio >= 2:
		caminho.append(classe)
	return caminho


# Árvore completa da linhagem, usada na prévia do painel K.
static func arvore_linhagem(dados: Dictionary, linhagem_id: String) -> Dictionary:
	var inicial := _classe_da_linhagem(dados, linhagem_id, 0)
	if inicial.is_empty():
		return {}
	var ramos: Array = []
	for opcao_id in inicial.get("opcoes_evolucao", []):
		var ramo := obter_classe(dados, str(opcao_id))
		if ramo.is_empty():
			continue
		var final := obter_classe(dados, str(ramo.get("evolucao", "")))
		ramos.append({"ramo": ramo, "final": final})
	return {"inicial": inicial, "ramos": ramos}


static func _classe_da_linhagem(dados: Dictionary, linhagem_id: String, estagio: int) -> Dictionary:
	for entrada in dados.get("classes", []):
		if entrada is Dictionary and str(entrada.get("linhagem", "")) == linhagem_id \
				and int(entrada.get("estagio", -1)) == estagio:
			return entrada
	return {}


# Evolução automática apenas quando há um único caminho (ramo -> forma final).
static func proxima_evolucao(dados: Dictionary, personagem: Dictionary) -> Dictionary:
	var atual := obter_classe(dados, str(personagem.get("classe_id", "")))
	if atual.is_empty() or int(atual.get("estagio", 0)) != 1:
		return {}
	var proximo_id := str(atual.get("evolucao", ""))
	if proximo_id.is_empty():
		return {}
	var proximo := obter_classe(dados, proximo_id)
	if proximo.is_empty() or int(personagem.get("nivel", 1)) < int(proximo.get("nivel", 999)):
		return {}
	return proximo


static func evoluir_se_possivel(personagem: Dictionary, dados: Dictionary) -> Array:
	var nomes: Array = []
	var proximo := proxima_evolucao(dados, personagem)
	if proximo.is_empty():
		return nomes
	_aplicar_bonus_classe(personagem, proximo)
	personagem["classe_id"] = str(proximo.get("id", ""))
	personagem["ramo_id"] = str(proximo.get("ramo", ""))
	personagem["aviso_ramo_mostrado"] = false
	nomes.append(str(proximo.get("nome", "")))
	return nomes


static func _registrar_historico(personagem: Dictionary, classe: Dictionary) -> void:
	var historico: Array = personagem.get("historico_classes", []).duplicate(true)
	historico.append({
		"id": str(classe.get("id", "")),
		"nome": str(classe.get("nome", "")),
		"nivel": int(classe.get("nivel", 0)),
		"estagio": int(classe.get("estagio", 0)),
		"ramo": str(classe.get("ramo", ""))
	})
	personagem["historico_classes"] = historico


static func _aplicar_bonus_classe(personagem: Dictionary, classe: Dictionary) -> void:
	var bonus: Dictionary = classe.get("bonus_atributos", {})
	if not bonus.is_empty():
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
	_registrar_historico(personagem, classe)
	var evolucoes: Array = personagem.get("evolucoes_classe", []).duplicate(true)
	evolucoes.append(str(classe.get("id", "")))
	personagem["evolucoes_classe"] = evolucoes


static func tem_afinidade(personagem: Dictionary, classe: Dictionary) -> bool:
	var multiplicadores: Dictionary = personagem.get("multiplicadores", {})
	for atributo in classe.get("atributos_principais", []):
		if float(multiplicadores.get(atributo, 1.0)) > 1.0:
			return true
	return false


static func pode_escolher_classe(personagem: Dictionary, dados: Dictionary = {}) -> bool:
	if int(personagem.get("nivel", 1)) < 10:
		return false
	var classe_id := str(personagem.get("classe_id", ""))
	if classe_id.is_empty():
		return true
	if dados.is_empty():
		return false
	return obter_classe(dados, classe_id).is_empty()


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
