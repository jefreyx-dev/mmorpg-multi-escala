extends RefCounted

# Leitura e regras da árvore de habilidades. Nomes e descrições vivem no JSON.
const ARQUIVO_DADOS := "res://data/habilidades.json"
const ARQUIVO_TRILHAS := "res://data/trilhas_classes.json"
const Equipamento = preload("res://scripts/equipment_system.gd")
const MAXIMO_RANK := 10
const BONUS_POR_RANK := 0.08
const BONUS_AFINIDADE := 0.10
# Cinco escolhas sucessivas: classe inicial e mais quatro evoluções.
const NIVEIS_TRILHA := [10, 30, 50, 70, 90]
const ESTAGIOS_TOTAIS := 5
# Cada melhoria de habilidade soma +30% de poder (X do equilíbrio).
const MELHORIA_ESTAGIO := 1.30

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

# Sexta habilidade de cada foco, entregue no último estágio da árvore.
const FOCOS_FINAIS := {
	"dano": {"nome": "Golpe do Fim", "tipo": "dano", "efeito": "dano", "custo_mana": 34, "recarga": 3, "poder": 3.40, "alvo": "inimigo", "descricao": "Um golpe que encerra a batalha de uma vez."},
	"defesa": {"nome": "Fortaleza Absoluta", "tipo": "defesa", "efeito": "defesa", "custo_mana": 30, "recarga": 3, "poder": 1.10, "alvo": "proprio", "descricao": "Torna o corpo uma fortaleza impossível de derrubar."},
	"cura": {"nome": "Ressurreição", "tipo": "cura", "efeito": "cura", "custo_mana": 36, "recarga": 3, "poder": 3.60, "alvo": "proprio", "descricao": "Devolve a vida que parecia perdida."},
	"magia": {"nome": "Singularidade", "tipo": "dano", "efeito": "dano", "custo_mana": 40, "recarga": 3, "poder": 3.80, "alvo": "inimigo", "descricao": "Abre um ponto de pura destruição arcana."},
	"controle": {"nome": "Aprisionamento Eterno", "tipo": "dano", "efeito": "dano", "custo_mana": 34, "recarga": 3, "poder": 2.90, "alvo": "inimigo", "descricao": "Prende o alvo fora do tempo e do espaço."},
	"suporte": {"nome": "Hino dos Heróis", "tipo": "cura", "efeito": "cura", "custo_mana": 32, "recarga": 3, "poder": 3.00, "alvo": "proprio", "descricao": "Um hino que transforma aliados em lendas."}
}

# Habilidade básica racial, disponível antes da primeira classe.
const HABILIDADE_BASICA := {
	"nome": "Golpe Básico", "tipo": "dano", "efeito": "dano",
	"custo_mana": 8, "recarga": 1, "poder": 1.0, "alvo": "inimigo",
	"descricao": "Um ataque simples que todo aventureiro aprende com a sua raça."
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


# Marco 14 revisado: cada linhagem é uma árvore binária de 5 estágios.
# Nível 10: 1 classe inicial; 30: 2; 50: 4; 70: 8; 90: 16 formas finais.
static func _expandir_trilhas(dados: Dictionary) -> void:
	var trilhas := _ler_json(ARQUIVO_TRILHAS)
	if trilhas.is_empty():
		return
	var classes: Array = dados.get("classes", [])
	var mapa: Dictionary = {}
	var racas: Dictionary = trilhas.get("racas", {})
	var niveis: Array = _niveis_trilha(trilhas)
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
			var base: Array = _habilidade_basica_lista(raca_id, escala)
			var foco := str(linhagem.get("foco", "dano"))
			_expandir_no(linhagem, raca_id, linhagem, 0, "", "", base, foco, escala, atributos, classes, niveis)
			ids_iniciais.append(str(linhagem.get("id", "")))
		mapa[raca_id] = ids_iniciais
	dados["classes"] = classes
	dados["classes_por_raca"] = mapa
	dados["trilhas_racas"] = racas
	dados["niveis_trilha"] = niveis


static func _niveis_trilha(trilhas: Dictionary) -> Array:
	var niveis: Array = trilhas.get("niveis", {}).get("estagios", [])
	if niveis.size() != ESTAGIOS_TOTAIS:
		return NIVEIS_TRILHA.duplicate()
	var lista: Array = []
	for nivel in niveis:
		lista.append(int(nivel))
	return lista


# Expande um nó da árvore e desce recursivamente pelos dois filhos.
static func _expandir_no(
	no: Dictionary, raca_id: String, linhagem: Dictionary, estagio: int,
	pai_id: String, ramo_id: String, habilidades_pai: Array, foco_pai: String,
	escala: String, atributos: Array, classes: Array, niveis: Array
) -> void:
	var id := str(no.get("id", ""))
	var foco := str(no.get("foco", foco_pai))
	if foco.is_empty():
		foco = foco_pai
	if foco.is_empty():
		foco = "dano"
	var ramo_atual := ramo_id
	if estagio == 1:
		ramo_atual = id
	var habilidades: Array = []
	if estagio == 0:
		habilidades = _habilidades_iniciais(habilidades_pai, foco, id, escala, int(niveis[0]))
	else:
		habilidades = _habilidades_estagio(
			habilidades_pai, foco, id, escala, estagio,
			int(niveis[mini(estagio, niveis.size() - 1)])
		)
	var filhos: Array = no.get("filhos", [])
	var ids_filhos: Array = []
	for filho in filhos:
		if filho is Dictionary:
			ids_filhos.append(str(filho.get("id", "")))
	var proximo_nivel := 0
	if estagio + 1 < niveis.size():
		proximo_nivel = int(niveis[estagio + 1])
	var classe := _montar_classe(
		id, str(no.get("nome", "Classe")), raca_id, linhagem, estagio,
		int(niveis[mini(estagio, niveis.size() - 1)]), pai_id, ramo_atual,
		foco, habilidades, _bonus_estagio(atributos, estagio), ids_filhos, proximo_nivel
	)
	if estagio == 1:
		classe["final_antigo"] = str(no.get("final_antigo", {}).get("id", ""))
	classes.append(classe)
	for filho in filhos:
		if filho is Dictionary:
			_expandir_no(
				filho, raca_id, linhagem, estagio + 1, id, ramo_atual,
				habilidades, foco, escala, atributos, classes, niveis
			)


static func _atributo_escala(atributos: Array, arquetipo: Dictionary) -> String:
	if not atributos.is_empty():
		return str(atributos[0])
	var principais: Array = arquetipo.get("atributos_principais", [])
	if not principais.is_empty():
		return str(principais[0])
	return "forca"


# Habilidade básica racial, única e compartilhada por toda a raça.
static func _habilidade_basica_lista(raca_id: String, escala: String) -> Array:
	var base: Dictionary = HABILIDADE_BASICA.duplicate(true)
	base["id"] = "%s_basico" % raca_id
	base["atributos"] = [escala]
	base["escala"] = escala
	base["nivel_desbloqueio"] = 1
	base["em_combate"] = true
	base["afinidade_racial"] = true
	return [base]


static func _montar_classe(
	id: String, nome: String, raca_id: String, linhagem: Dictionary,
	estagio: int, nivel: int, pai_id: String, ramo: String, foco: String,
	habilidades: Array, bonus: Dictionary, ids_filhos: Array, proximo_nivel: int
) -> Dictionary:
	return {
		"id": id,
		"nome": nome,
		"tipo": "evolutiva",
		"atributos_principais": linhagem.get("atributos_principais", []).duplicate(true),
		"raca": raca_id,
		"linhagem": str(linhagem.get("id", "")),
		"linhagem_nome": str(linhagem.get("nome", "")),
		"pai_id": pai_id,
		"ramo": ramo,
		"foco": foco,
		"estagio": estagio,
		"total_estagios": ESTAGIOS_TOTAIS,
		"nivel": nivel,
		"bonus_atributos": bonus,
		"evolucao": str(ids_filhos[0]) if not ids_filhos.is_empty() else "",
		"proximo_nivel": proximo_nivel,
		"opcoes_evolucao": ids_filhos.duplicate(),
		"habilidades": habilidades,
		"habilidades_substituidas": [],
	}


# Cada estágio soma mais atributos. O primeiro já entrega +2 no principal.
static func _bonus_estagio(atributos: Array, estagio: int) -> Dictionary:
	var bonus: Dictionary = {}
	if atributos.is_empty():
		return bonus
	bonus[str(atributos[0])] = 2 + estagio
	if atributos.size() > 1:
		bonus[str(atributos[1])] = 1 + int(estagio / 2)
	return bonus


# Lista plana de 6 habilidades do foco: 2 iniciais + 3 do meio + 1 final.
static func _habilidades_foco_lista(foco: String) -> Array:
	var bloco: Dictionary = FOCOS.get(foco, FOCOS["dano"])
	var lista: Array = []
	for chave in ["estagio2", "estagio3"]:
		for modelo in bloco.get(chave, []):
			if modelo is Dictionary:
				lista.append(modelo)
	var final: Dictionary = FOCOS_FINAIS.get(foco, FOCOS_FINAIS["dano"])
	lista.append(final)
	return lista


# Primeira classe: mantém a básica racial e ganha 2 habilidades do foco.
static func _habilidades_iniciais(base: Array, foco: String, classe_id: String, escala: String, nivel: int) -> Array:
	var ativas: Array = base.duplicate(true)
	ativas.append(_nova_habilidade_foco(foco, 0, classe_id, escala, nivel))
	ativas.append(_nova_habilidade_foco(foco, 1, classe_id, escala, nivel))
	return ativas


# Evoluções seguintes: +1 habilidade e melhora a habilidade mais antiga
# que ainda não foi aprimorada (base, depois as da classe 1, e assim por diante).
static func _habilidades_estagio(
	anteriores: Array, foco: String, classe_id: String, escala: String,
	estagio: int, nivel: int
) -> Array:
	var ativas: Array = anteriores.duplicate(true)
	var indice_foco := estagio + 1
	if indice_foco < _habilidades_foco_lista(foco).size():
		ativas.append(_nova_habilidade_foco(foco, indice_foco, classe_id, escala, nivel))
	var indice_melhoria := estagio - 1
	if indice_melhoria >= 0 and indice_melhoria < ativas.size():
		ativas[indice_melhoria] = _melhorar_habilidade(ativas[indice_melhoria], classe_id, estagio, nivel)
	return ativas


static func _nova_habilidade_foco(foco: String, indice: int, classe_id: String, escala: String, nivel: int) -> Dictionary:
	var lista := _habilidades_foco_lista(foco)
	var modelo: Dictionary = HABILIDADE_BASICA
	if indice >= 0 and indice < lista.size():
		modelo = lista[indice]
	var habilidade: Dictionary = modelo.duplicate(true)
	habilidade["id"] = "%s_f%d" % [classe_id, indice]
	habilidade["atributos"] = [escala]
	habilidade["escala"] = escala
	habilidade["nivel_desbloqueio"] = nivel
	habilidade["em_combate"] = true
	return habilidade


static func _melhorar_habilidade(habilidade: Dictionary, classe_id: String, estagio: int, nivel: int) -> Dictionary:
	var nova: Dictionary = habilidade.duplicate(true)
	var id_original := str(habilidade.get("id", ""))
	nova["id"] = "%s_up%d_%s" % [classe_id, estagio, id_original]
	var nome_base := str(habilidade.get("nome", "Habilidade"))
	nome_base = nome_base.trim_suffix(" II")
	nova["nome"] = nome_base + " II"
	nova["poder"] = float(habilidade.get("poder", 1.0)) * MELHORIA_ESTAGIO
	nova["custo_mana"] = maxi(1, roundi(float(habilidade.get("custo_mana", 1)) * 1.10))
	nova["nivel_desbloqueio"] = nivel
	nova["substitui"] = id_original
	nova["substitui_nome"] = str(habilidade.get("nome", ""))
	nova["descricao"] = str(habilidade.get("descricao", "")) + " Versão aprimorada."
	return nova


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
# _1 vira a raiz, _2 o primeiro ramo e _3 o antigo final preservado.
static func _classe_legada(dados: Dictionary, id: String) -> Dictionary:
	var base := id
	var estagio := -1
	if id.ends_with("_1"):
		base = id.left(id.length() - 2)
		estagio = 0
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
	var final_antigo := str(ramo.get("final_antigo", ""))
	if not final_antigo.is_empty():
		var final := obter_classe_interno(dados.get("classes", []), final_antigo)
		if not final.is_empty():
			return final
	return {}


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
	if int(classe.get("estagio", 0)) != 0:
		return "Esta classe não é uma linhagem inicial."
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


# Próximos estágios disponíveis quando o nível exigido foi alcançado.
static func opcoes_evolucao(dados: Dictionary, personagem: Dictionary) -> Array:
	var atual := obter_classe(dados, str(personagem.get("classe_id", "")))
	if atual.is_empty():
		return []
	var ids: Array = atual.get("opcoes_evolucao", [])
	if ids.is_empty():
		return []
	var proximo_nivel := int(atual.get("proximo_nivel", 0))
	if proximo_nivel > 0 and int(personagem.get("nivel", 1)) < proximo_nivel:
		return []
	var lista: Array = []
	for opcao_id in ids:
		var classe := obter_classe(dados, str(opcao_id))
		if not classe.is_empty():
			lista.append(classe)
	return lista


static func evolucao_pendente(dados: Dictionary, personagem: Dictionary) -> bool:
	return not opcoes_evolucao(dados, personagem).is_empty()


# Escolha manual em qualquer um dos 5 estágios. Devolve "" quando aceita.
static func evoluir_classe(personagem: Dictionary, dados: Dictionary, classe_id: String) -> String:
	var atual := obter_classe(dados, str(personagem.get("classe_id", "")))
	if atual.is_empty():
		return "Classe atual inválida."
	if atual.get("opcoes_evolucao", []).is_empty():
		return "Esta é a forma final da linhagem."
	var opcoes := opcoes_evolucao(dados, personagem)
	if opcoes.is_empty():
		return "A próxima evolução fica disponível no nível %d." % int(atual.get("proximo_nivel", 0))
	var alvo: Dictionary = {}
	for opcao in opcoes:
		if opcao is Dictionary and str(opcao.get("id", "")) == classe_id:
			alvo = opcao
	if alvo.is_empty():
		return "Este estágio não está disponível para a sua linhagem."
	_aplicar_bonus_classe(personagem, alvo)
	personagem["classe_id"] = classe_id
	personagem["ramo_id"] = str(alvo.get("ramo", ""))
	personagem["aviso_ramo_mostrado"] = false
	return ""


# Caminho percorrido da raiz até a classe atual (até 5 nós).
static func caminho_linhagem(dados: Dictionary, classe_id: String) -> Array:
	var classe := obter_classe(dados, classe_id)
	if classe.is_empty():
		return []
	var caminho: Array = []
	var atual := classe
	var guarda := 0
	while not atual.is_empty() and guarda <= ESTAGIOS_TOTAIS:
		caminho.push_front(atual)
		var pai_id := str(atual.get("pai_id", ""))
		if pai_id.is_empty():
			break
		atual = obter_classe(dados, pai_id)
		guarda += 1
	if caminho.is_empty():
		return [classe]
	return caminho


# Árvore completa da linhagem: 5 níveis, 31 nós por linhagem.
static func arvore_linhagem(dados: Dictionary, linhagem_id: String) -> Dictionary:
	var inicial := obter_classe(dados, linhagem_id)
	if inicial.is_empty():
		return {}
	var niveis: Array = []
	var atual: Array = [inicial]
	while not atual.is_empty() and niveis.size() < ESTAGIOS_TOTAIS:
		niveis.append(atual)
		var proximo: Array = []
		for classe in atual:
			if not classe is Dictionary:
				continue
			for filho_id in classe.get("opcoes_evolucao", []):
				var filho := obter_classe(dados, str(filho_id))
				if not filho.is_empty():
					proximo.append(filho)
		atual = proximo
	var total := 0
	for nivel in niveis:
		total += nivel.size()
	return {"inicial": inicial, "niveis": niveis, "total": total}


static func _classe_da_linhagem(dados: Dictionary, linhagem_id: String, estagio: int) -> Dictionary:
	for entrada in dados.get("classes", []):
		if entrada is Dictionary and str(entrada.get("linhagem", "")) == linhagem_id \
				and int(entrada.get("estagio", -1)) == estagio:
			return entrada
	return {}


# Evolução automática apenas se existir um único caminho (compatibilidade).
static func proxima_evolucao(dados: Dictionary, personagem: Dictionary) -> Dictionary:
	var atual := obter_classe(dados, str(personagem.get("classe_id", "")))
	if atual.is_empty():
		return {}
	var ids: Array = atual.get("opcoes_evolucao", [])
	if ids.size() != 1:
		return {}
	var proximo := obter_classe(dados, str(ids[0]))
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


# Atributo racial usado pela habilidade básica. Usa o maior multiplicador
# racial; se não houver, cai para o maior atributo atual.
static func atributo_racial(personagem: Dictionary) -> String:
	var multiplicadores: Dictionary = personagem.get("multiplicadores", {})
	var melhor := ""
	var maior := 0.0
	for atributo in multiplicadores:
		var valor := float(multiplicadores[atributo])
		if valor > maior:
			maior = valor
			melhor = str(atributo)
	if not melhor.is_empty():
		return melhor
	var atributos: Dictionary = personagem.get("atributos", {})
	for atributo in atributos:
		var valor := float(atributos[atributo])
		if valor > maior:
			maior = valor
			melhor = str(atributo)
	return melhor if not melhor.is_empty() else "forca"


# A habilidade básica existe desde o nível 1, antes de qualquer classe.
static func habilidade_basica(personagem: Dictionary, dados: Dictionary) -> Dictionary:
	var raca_id := str(personagem.get("raca_id", ""))
	if raca_id.is_empty():
		return {}
	var escala := atributo_racial(personagem)
	var base: Dictionary = HABILIDADE_BASICA.duplicate(true)
	base["id"] = "%s_basico" % raca_id
	base["atributos"] = [escala]
	base["escala"] = escala
	base["nivel_desbloqueio"] = 1
	base["em_combate"] = true
	base["afinidade_racial"] = true
	return base


# Habilidades já desbloqueadas e utilizáveis em combate.
# Sem classe: só a básica racial. Classe evolutiva: a lista exata do estágio.
# Arquétipos antigos mantêm as habilidades raciais para não quebrar saves.
static func habilidades_de_combate(personagem: Dictionary, dados: Dictionary) -> Array:
	var lista: Array = []
	var nivel := int(personagem.get("nivel", 1))
	var classe := obter_classe(dados, str(personagem.get("classe_id", "")))
	if classe.is_empty():
		var basica := habilidade_basica(personagem, dados)
		if not basica.is_empty():
			lista.append({"habilidade": basica, "tipo": "classe", "classe": {}})
	elif str(classe.get("tipo", "")) == "evolutiva":
		for habilidade in classe.get("habilidades", []):
			if bool(habilidade.get("em_combate", false)) and nivel >= int(habilidade.get("nivel_desbloqueio", 1)):
				lista.append({"habilidade": habilidade, "tipo": "classe", "classe": classe})
	else:
		var raca: Dictionary = dados.get("racas", {}).get(str(personagem.get("raca_id", "")), {})
		for habilidade in raca.get("habilidades", []):
			if bool(habilidade.get("em_combate", false)) and nivel >= int(habilidade.get("nivel_desbloqueio", 1)):
				lista.append({"habilidade": habilidade, "tipo": "racial", "classe": {}})
		for habilidade in classe.get("habilidades", []):
			if bool(habilidade.get("em_combate", false)) and nivel >= int(habilidade.get("nivel_desbloqueio", 1)):
				lista.append({"habilidade": habilidade, "tipo": "classe", "classe": classe})

	# Habilidades de itens equipados (únicos, lendários e supremos).
	lista.append_array(Equipamento.habilidades_equipamento(
		personagem, Equipamento.carregar_catalogo()))
	return lista
