# Pesca aprofundada.
# Regras da pesca (espera, mordida, peixes por ponto e luta), sem cena e sem UI.
# O fluxo é controlado pelo main.gd e a luta em si vive em
# fishing_minigame_duplo.gd. O saque reaproveita Profissoes / Inventario:
# afinidade racial, vara equipada, achado raro com proteção contra azar e
# desgaste da vara. Nada aqui mexe nos arquivos existentes.
extends RefCounted

const Profissoes = preload("res://scripts/profession_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")

const PROFISSAO_ID := "pesca"
const FERRAMENTA_ID := "vara_pesca"

# --- Alcance e pontos de pesca ---
# O jogador fica na margem, sem entrar na água. O ponto é o centro do disco
# de água (raio 4.0), por isso o alcance é maior que o da coleta (2.9).
const ALCANCE_PESCA := 5.8
const RECARGA_PADRAO := 18.0

# Lago perto do spawn (fácil) e Pântano Nebuloso (avançado, mais peixe gordo
# e mais raro). As posições são o centro da água; o jogador pesca da borda.
# O lago fica a (14, 12): fora do círculo dos nós de farm (raio ~8 do spawn)
# e dentro dos Campos do Vale (centro 0, 0, raio 70). O pântano usa o centro
# da área em areas.json: [-100, 75].
static func pontos_pesca() -> Array:
	return [
		{
			"id": "lago_inicio", "nome": "Lago do Vale", "tipo_ponto": "lago",
			"posicao": Vector3(14.0, 0.0, 12.0), "cor": "3d8fd1",
			"recarga": 18.0, "raio_agua": 4.0,
		},
		{
			"id": "pantano", "nome": "Pântano Nebuloso", "tipo_ponto": "pantano",
			"posicao": Vector3(-100.0, 0.0, 75.0), "cor": "50685a",
			"recarga": 18.0, "raio_agua": 5.0,
		},
	]

# --- Espera e mordida ---
const ESPERA_MINIMA := 2.0
const ESPERA_MAXIMA := 6.0

# --- Luta: rampa da deriva (regra confirmada pelo Jeferson) ---
# A bolinha da puxada começa a ir para a ponta DEVAGAR e acelera com o
# tempo de luta. Se chegar ao fim (1.0), o peixe escapa. A deriva em cada
# instante é: lerp(DERIVA_INICIAL, DERIVA_FINAL, tempo_luta / TEMPO_DERIVA_MAXIMA).
# Com os valores abaixo, quem não aperta nada perde o peixe em ~10 s no
# começo da luta, e bem mais rápido se a luta se arrastar.
const DERIVA_INICIAL := 0.05
const DERIVA_FINAL := 0.24
const TEMPO_DERIVA_MAXIMA := 8.0
# Cada toque no Espaço empurra a bolinha da puxada de volta para o centro.
# O toque nunca passa de PUXADA_MINIMA: apertar demais não joga a bolinha
# para a outra ponta, só tira ela do centro (e o progresso para de encher).
const IMPULSO_TOQUE := 0.085
const PUXADA_MINIMA := 0.15
# Quando as duas barras estão no centro, o progresso enche; fora do centro,
# ele cai devagar (não zera de uma vez).
const DECAIMENTO_CAPTURA := 0.05

# --- Peixes ---
# velocidade_peixe: quanto da barra o peixe atravessa por segundo (0.55 = lento).
# tempo_captura: segundos com as duas barras no centro para pegar o peixe.
# meia_faixa_central: metade da largura da zona verde (0.125 = centro de 25%).
# janela_fisgada: segundos para apertar E/Espaço depois do "!" da mordida.
# peso_lago / peso_pantano: chance relativa de cada peixe comum em cada ponto.
static func tabela_peixes() -> Array:
	return [
		{
			"item_id": "peixe_pequeno", "nome": "Peixe Pequeno",
			"velocidade_peixe": 0.55, "tempo_captura": 1.5,
			"meia_faixa_central": 0.14, "janela_fisgada": 1.2,
			"peso_lago": 0.55, "peso_pantano": 0.35,
		},
		{
			"item_id": "peixe_gordo", "nome": "Peixe Gordo",
			"velocidade_peixe": 0.85, "tempo_captura": 2.0,
			"meia_faixa_central": 0.125, "janela_fisgada": 1.0,
			"peso_lago": 0.30, "peso_pantano": 0.40,
		},
		{
			"item_id": "escama_comum", "nome": "Escama Comum",
			"velocidade_peixe": 0.70, "tempo_captura": 1.8,
			"meia_faixa_central": 0.125, "janela_fisgada": 1.0,
			"peso_lago": 0.15, "peso_pantano": 0.25,
		},
	]

# Peixe raro (achado): mais rápido, janela menor e mais tempo de luta.
# O nome e o item vêm de profissoes.json (perola / escama_dourada).
const VELOCIDADE_PEIXE_RARO := 1.25
const TEMPO_CAPTURA_RARO := 2.0
const MEIA_FAIXA_RARO := 0.10
const JANELA_FISGADA_RARO := 0.8


# Tempo de espera até a mordida, sorteado a cada arremesso.
static func sortear_espera(rng: RandomNumberGenerator = null) -> float:
	var gerador: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		gerador.randomize()
	return gerador.randf_range(ESPERA_MINIMA, ESPERA_MAXIMA)


# Deriva da bolinha da puxada num dado instante da luta (0.0 a 1.0 = ponta).
# Função pura, para o minigame e para os testes usarem a mesma conta.
static func deriva_atual(tempo_luta: float) -> float:
	var t := clampf(tempo_luta / maxf(0.01, TEMPO_DERIVA_MAXIMA), 0.0, 1.0)
	return lerpf(DERIVA_INICIAL, DERIVA_FINAL, t)


# Parâmetros da luta para um peixe já sorteado. O main.gd passa este
# dicionário para fishing_minigame_duplo.gd com barra.call("configurar", params).
static func parametros_luta(peixe: Dictionary) -> Dictionary:
	return {
		"velocidade_peixe": float(peixe.get("velocidade_peixe", 0.55)),
		"tempo_captura": float(peixe.get("tempo_captura", 1.5)),
		"meia_faixa_central": float(peixe.get("meia_faixa_central", 0.125)),
		"deriva_inicial": DERIVA_INICIAL,
		"deriva_final": DERIVA_FINAL,
		"tempo_deriva_maxima": TEMPO_DERIVA_MAXIMA,
		"impulso_toque": IMPULSO_TOQUE,
		"puxada_minima": PUXADA_MINIMA,
		"decaimento_captura": DECAIMENTO_CAPTURA,
	}


# Sorteia o peixe da mordida. NÃO entrega nada ao inventário e NÃO mexe na
# sorte ainda: o achado raro só é confirmado na entrega (ver entregar_peixe).
# Assim, se o peixe escapar, a proteção contra azar não é gasta à toa.
# Devolve: { item_id, nome, quantidade, velocidade_peixe, tempo_captura,
#   meia_faixa_central, janela_fisgada, achado_previsto: Dictionary (ou {}),
#   multiplicador, ferramenta_equipada }
static func sortear_peixe(personagem: Dictionary, dados_profissoes: Dictionary, catalogo: Dictionary, tipo_ponto: String, rng: RandomNumberGenerator = null) -> Dictionary:
	var gerador: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		gerador.randomize()

	# 1) O peixe é raro? Usa a mesma chance de Profissoes (base 0.06, x2 se a
	# pesca for a profissão principal, +0.03 por tentativa sem achado).
	var achado_previsto := {}
	if gerador.randf() < Profissoes.chance_achado(personagem, dados_profissoes, PROFISSAO_ID):
		var elegiveis := Profissoes.achados_elegiveis(dados_profissoes, PROFISSAO_ID, str(personagem.get("raca_id", "")), catalogo)
		if not elegiveis.is_empty():
			achado_previsto = elegiveis[gerador.randi_range(0, elegiveis.size() - 1)]

	if not achado_previsto.is_empty():
		var item_raro := Inventario.buscar_item(catalogo, str(achado_previsto.get("id", "")))
		return {
			"item_id": str(achado_previsto.get("id", "")),
			"nome": str(item_raro.get("nome", achado_previsto.get("nome", "Peixe raro"))),
			"quantidade": 1,
			"velocidade_peixe": VELOCIDADE_PEIXE_RARO,
			"tempo_captura": TEMPO_CAPTURA_RARO,
			"meia_faixa_central": MEIA_FAIXA_RARO,
			"janela_fisgada": JANELA_FISGADA_RARO,
			"achado_previsto": achado_previsto,
			"multiplicador": Profissoes.multiplicador_coleta(personagem, dados_profissoes, PROFISSAO_ID),
			"ferramenta_equipada": Profissoes.ferramenta_equipada(personagem, dados_profissoes, PROFISSAO_ID),
		}

	# 2) Peixe comum: sorteio ponderado pelo ponto (lago = mais peixe pequeno,
	# pântano = mais peixe gordo / escama).
	var tabela := tabela_peixes()
	var chave_peso := "peso_pantano" if tipo_ponto == "pantano" else "peso_lago"
	var total := 0.0
	for peixe in tabela:
		total += float(peixe.get(chave_peso, 0.0))
	var sorteio := gerador.randf() * maxf(0.01, total)
	var escolhido: Dictionary = tabela[0]
	for peixe in tabela:
		sorteio -= float(peixe.get(chave_peso, 0.0))
		if sorteio <= 0.0:
			escolhido = peixe
			break

	var multiplicador := Profissoes.multiplicador_coleta(personagem, dados_profissoes, PROFISSAO_ID)
	var quantidade := maxi(1, roundi(float(gerador.randi_range(1, 2)) * multiplicador))
	var item := Inventario.buscar_item(catalogo, str(escolhido.get("item_id", "")))
	var resultado := escolhido.duplicate(true)
	resultado["nome"] = str(item.get("nome", escolhido.get("nome", "Peixe")))
	resultado["quantidade"] = quantidade
	resultado["achado_previsto"] = {}
	resultado["multiplicador"] = multiplicador
	resultado["ferramenta_equipada"] = Profissoes.ferramenta_equipada(personagem, dados_profissoes, PROFISSAO_ID)
	return resultado


# Entrega o peixe pescado: guarda no inventário, confirma (ou não) o achado
# raro na sorte da profissão e conta a coleta. Só chamar quando a luta
# terminar em captura. Devolve { ok, texto, cor_nome, quebrou_ferramenta }.
static func entregar_peixe(personagem: Dictionary, dados_profissoes: Dictionary, catalogo: Dictionary, peixe: Dictionary) -> Dictionary:
	var item_id := str(peixe.get("item_id", ""))
	var quantidade := maxi(1, int(peixe.get("quantidade", 1)))
	if not Inventario.adicionar_item(personagem, item_id, quantidade, catalogo):
		return {"ok": false, "texto": "Não foi possível guardar o peixe.", "achado": false}
	var item := Inventario.buscar_item(catalogo, item_id)
	var texto := "Pescou %d× %s!" % [quantidade, str(item.get("nome", peixe.get("nome", "Peixe")))]
	var achado := false
	var achado_previsto: Dictionary = peixe.get("achado_previsto", {})
	if not achado_previsto.is_empty():
		# Achado confirmado: zera a sorte acumulada, como em Profissoes.
		Profissoes.registrar_achado(personagem, PROFISSAO_ID)
		achado = true
	else:
		# Sem achado, a proteção contra azar sobe para a próxima tentativa.
		Profissoes.registrar_falha(personagem, PROFISSAO_ID)
	var coletas: Dictionary = personagem.get("coletas_profissao", {}).duplicate(true)
	coletas[PROFISSAO_ID] = int(coletas.get(PROFISSAO_ID, 0)) + 1
	personagem["coletas_profissao"] = coletas
	return {"ok": true, "texto": texto, "achado": achado}


# Desgaste da vara numa falha total (peixe escapou com a linha no fim).
# Segue a regra da coleta: só a falha total desgasta; perder a mordida por
# não apertar a tempo não desgasta nada. Devolve o mesmo dicionário de
# Profissoes.aplicar_desgaste (quebrou / nome / desgaste / incremento).
static func aplicar_desgaste_falha(personagem: Dictionary, dados_profissoes: Dictionary, catalogo: Dictionary) -> Dictionary:
	return Profissoes.aplicar_desgaste(personagem, dados_profissoes, PROFISSAO_ID, catalogo)


# Texto do prompt perto da água, no mesmo formato do prompt de coleta.
static func texto_prompt(personagem: Dictionary, dados_profissoes: Dictionary, nome_ponto: String) -> String:
	var raca_id := str(personagem.get("raca_id", ""))
	var multiplicador := Profissoes.multiplicador_coleta(personagem, dados_profissoes, PROFISSAO_ID)
	return "E — pescar em %s  (%s, ×%.2f)" % [
		nome_ponto,
		Profissoes.texto_afinidade(dados_profissoes, raca_id, PROFISSAO_ID),
		multiplicador
	]
