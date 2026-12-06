extends RefCounted

# Regras de progressão da Fase 1. Os métodos são estáticos para poderem ser
# chamados pelo mundo, combate e missões sem duplicar fórmulas.
const NIVEL_MAXIMO := 100
const PONTOS_POR_NIVEL := 5
const ATRIBUTOS := ["forca", "destreza", "inteligencia", "vitalidade", "sabedoria", "carisma"]
# Redistribuição paga (Marco 21): custo em ouro, a calibrar. A morte
# (seção 9 do GDD) continua sendo a única redistribuição gratuita.
const CUSTO_REDISTRIBUICAO_BASE := 50
const CUSTO_REDISTRIBUICAO_POR_NIVEL := 15
const SistemaRacas = preload("res://scripts/raca_system.gd")
const Equipamento = preload("res://scripts/equipment_system.gd")
const Conjuntos = preload("res://scripts/set_bonus_system.gd")


# XP exigido para avançar do nível informado para o próximo.
static func xp_para_proximo_nivel(nivel: int) -> int:
	return roundi(100.0 * pow(float(maxi(nivel, 1)), 1.5))


# Completa quantos níveis forem possíveis com o XP recebido; retorna níveis ganhos.
static func conceder_xp(personagem: Dictionary, quantidade: int) -> int:
	if quantidade <= 0:
		return 0
	# Adaptação Humana: toda a experiência recebida aumenta 10%.
	var raca_id := str(personagem.get("raca_id", ""))
	var xp_recebido := roundi(float(quantidade) * SistemaRacas.multiplicador_xp(raca_id))

	var nivel := int(personagem.get("nivel", 1))
	var xp_atual := int(personagem.get("xp_atual", 0))
	var xp_restante := xp_recebido
	var niveis_ganhos := 0

	personagem["xp_total"] = int(personagem.get("xp_total", 0)) + xp_recebido
	while nivel < NIVEL_MAXIMO:
		var falta := xp_para_proximo_nivel(nivel) - xp_atual
		if xp_restante < falta:
			xp_atual += xp_restante
			xp_restante = 0
			break

		xp_restante -= falta
		nivel += 1
		xp_atual = 0
		niveis_ganhos += 1
		personagem["pontos_atributo"] = int(personagem.get("pontos_atributo", 0)) + PONTOS_POR_NIVEL
		# Adaptação Humana também concede um ponto extra a cada 10 níveis.
		if nivel % 10 == 0:
			personagem["pontos_atributo"] = int(personagem.get("pontos_atributo", 0)) \
				+ SistemaRacas.pontos_extra_por_dez_niveis(raca_id)
		# O GDD concede 1 ponto de habilidade a cada dois níveis.
		if nivel % 2 == 0:
			personagem["pontos_habilidade"] = int(personagem.get("pontos_habilidade", 0)) + 1

	personagem["nivel"] = nivel
	personagem["xp_atual"] = 0 if nivel >= NIVEL_MAXIMO else xp_atual
	return niveis_ganhos


# Total de pontos de atributo que o personagem deveria ter recebido até o nível atual.
# Usado pela migração do Marco 10 para devolver pontos a personagens antigos.
static func pontos_totais_ganhos(personagem: Dictionary) -> int:
	var nivel := maxi(1, int(personagem.get("nivel", 1)))
	var total := PONTOS_POR_NIVEL * (nivel - 1)
	# A passiva humana também dá 1 ponto extra a cada 10 níveis.
	total += SistemaRacas.pontos_extra_por_dez_niveis(str(personagem.get("raca_id", ""))) * (nivel / 10)
	return maxi(0, total)


# Gasta um ponto livre e aumenta o atributo pelo multiplicador da raça.
static func distribuir_ponto(personagem: Dictionary, atributo: String) -> bool:
	if not ATRIBUTOS.has(atributo) or int(personagem.get("pontos_atributo", 0)) <= 0:
		return false

	var valores: Dictionary = personagem.get("atributos", {}).duplicate(true)
	var multiplicadores: Dictionary = personagem.get("multiplicadores", {})
	var ganho := float(multiplicadores.get(atributo, 1.0))
	valores[atributo] = float(valores.get(atributo, 0.0)) + ganho
	personagem["atributos"] = valores
	personagem["pontos_atributo"] = int(personagem.get("pontos_atributo", 0)) - 1
	return true


# Custo em ouro para redistribuir todos os pontos de atributo.
static func custo_redistribuicao(personagem: Dictionary) -> int:
	return CUSTO_REDISTRIBUICAO_BASE \
		+ CUSTO_REDISTRIBUICAO_POR_NIVEL * maxi(0, int(personagem.get("nivel", 1)) - 1)


# Quantos pontos livres já foram gastos: atributos atuais menos a base racial
# (a base já inclui os bônus de classe, que não são redistribuíveis).
static func pontos_gastos(personagem: Dictionary) -> int:
	var valores: Dictionary = personagem.get("atributos", {})
	var multiplicadores: Dictionary = personagem.get("multiplicadores", {})
	var bases: Dictionary = personagem.get("atributos_base", {})
	var gastos := 0
	for atributo in ATRIBUTOS:
		var base := float(bases.get(atributo, valores.get(atributo, 0.0)))
		var multiplicador := maxf(float(multiplicadores.get(atributo, 1.0)), 0.01)
		gastos += maxi(0, roundi((float(valores.get(atributo, base)) - base) / multiplicador))
	return gastos


# Devolve todos os pontos gastos e restaura os atributos à base racial.
# Retorna quantos pontos voltaram para o saldo livre.
static func redistribuir_pontos(personagem: Dictionary) -> int:
	if personagem.is_empty():
		return 0
	var bases: Dictionary = personagem.get("atributos_base", {})
	if bases.is_empty():
		return 0
	var valores: Dictionary = personagem.get("atributos", {}).duplicate(true)
	var multiplicadores: Dictionary = personagem.get("multiplicadores", {})
	var devolvidos := 0
	for atributo in ATRIBUTOS:
		var base := float(bases.get(atributo, valores.get(atributo, 0.0)))
		var multiplicador := maxf(float(multiplicadores.get(atributo, 1.0)), 0.01)
		devolvidos += maxi(0, roundi((float(valores.get(atributo, base)) - base) / multiplicador))
		valores[atributo] = base
	personagem["atributos"] = valores
	personagem["pontos_atributo"] = int(personagem.get("pontos_atributo", 0)) + devolvidos
	return devolvidos


# Valores derivados definidos na seção 8 do GDD, incluindo equipamento.
static func calcular_derivados(personagem: Dictionary) -> Dictionary:
	var atributos: Dictionary = personagem.get("atributos", {})
	var catalogo := Equipamento.carregar_catalogo()
	var bonus: Dictionary = Equipamento.bonus_total(personagem, catalogo)
	# Marco 33: os conjuntos equipados entram nas mesmas fórmulas de combate,
	# não ficam só como texto no inventário.
	var bonus_conjunto := Conjuntos.bonus_total(personagem, catalogo)
	var extras: Dictionary = bonus["atributos"]
	var nivel := int(personagem.get("nivel", 1))
	var forca := float(atributos.get("forca", 0.0)) + float(extras.get("forca", 0.0))
	var destreza := float(atributos.get("destreza", 0.0)) + float(extras.get("destreza", 0.0))
	var inteligencia := float(atributos.get("inteligencia", 0.0)) + float(extras.get("inteligencia", 0.0))
	var vitalidade := float(atributos.get("vitalidade", 0.0)) + float(extras.get("vitalidade", 0.0))
	var sabedoria := float(atributos.get("sabedoria", 0.0)) + float(extras.get("sabedoria", 0.0))
	return {
		"vida_maxima": 50.0 + vitalidade * 10.0 + float(nivel) * 5.0 + float(bonus_conjunto.get("vida_max", 0.0)),
		"mana_maxima": 20.0 + inteligencia * 6.0 + sabedoria * 4.0 + float(nivel) * 2.0,
		"dano_corpo_a_corpo": forca * 2.0 + float(bonus["dano_corpo"]) + float(bonus_conjunto.get("dano_corpo", 0.0)),
		"dano_distancia": destreza * 2.0 + float(bonus["dano_distancia"]),
		"dano_magico": inteligencia * 2.0 + float(bonus["dano_magico"]) + float(bonus_conjunto.get("dano_magico", 0.0)),
		"defesa": vitalidade * 1.5 + float(bonus["defesa"]) + float(bonus_conjunto.get("defesa", 0.0)),
		"esquiva": minf(destreza * 0.2, 40.0),
		"cura": sabedoria * 2.0
	}
