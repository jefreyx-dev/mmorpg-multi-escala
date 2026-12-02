# Passivas inatas das 9 raças (Marco 12).
# Os números são iniciais e ficam todos aqui para calibrar sem mexer no combate.
extends RefCounted

const HUMANOS := "humanos"
const ORCS := "orcs"
const ELFOS := "elfos"
const DRUIDAS := "druidas"
const MAGOS := "magos"
const ANOES := "anoes"
const SEREIAS := "sereias"
const FADAS := "fadas"
const LAGARTOS := "povo_lagarto"


# Adaptação Humana: +10% de experiência.
static func multiplicador_xp(raca_id: String) -> float:
	return 1.10 if raca_id == HUMANOS else 1.0


# Adaptação Humana: +1 ponto de atributo a cada 10 níveis.
static func pontos_extra_por_dez_niveis(raca_id: String) -> int:
	return 1 if raca_id == HUMANOS else 0


# Canalizar Mana: reserva e recuperação maiores.
static func multiplicador_mana_maxima(raca_id: String) -> float:
	return 1.15 if raca_id == MAGOS else 1.0


static func multiplicador_regen_mana(raca_id: String) -> float:
	return 1.30 if raca_id == MAGOS else 1.0


# Cura da Terra / perfil de druida: cura 15% mais forte.
static func multiplicador_cura(raca_id: String) -> float:
	return 1.15 if raca_id == DRUIDAS else 1.0


# Voo das fadas: deslocamento mais rápido no mundo.
static func multiplicador_velocidade(raca_id: String) -> float:
	return 1.12 if raca_id == FADAS else 1.0


# Fúria Orc (vida baixa) e Visão Élfica (dano à distância).
static func multiplicador_dano(raca_id: String, distancia: bool, vida_atual: float, vida_maxima: float) -> float:
	var multiplicador := 1.0
	if raca_id == ORCS and vida_maxima > 0.0 and vida_atual <= vida_maxima * 0.35:
		multiplicador *= 1.25
	if raca_id == ELFOS and distancia:
		multiplicador *= 1.10
	return multiplicador


# Regeneração passiva por turno, em fração da vida máxima.
static func regeneracao_turno(raca_id: String) -> float:
	match raca_id:
		LAGARTOS:
			return 0.03
		SEREIAS:
			return 0.02
	return 0.0


# Texto curto do efeito mecânico, mostrado na tela de habilidades.
static func efeito_texto(raca_id: String) -> String:
	match raca_id:
		HUMANOS:
			return "+10% de XP e +1 ponto de atributo a cada 10 níveis."
		ORCS:
			return "Com 35% de vida ou menos, causa +25% de dano."
		ELFOS:
			return "+10% de dano à distância."
		DRUIDAS:
			return "+15% de cura."
		MAGOS:
			return "+15% de mana máxima e +30% de recuperação de mana por turno."
		ANOES:
			return "Mineração: +25% de coleta e achados exclusivos (diamante bruto e minério estelar)."
		SEREIAS:
			return "Recupera 2% da vida máxima por turno."
		FADAS:
			return "+12% de velocidade de movimento."
		LAGARTOS:
			return "Recupera 3% da vida máxima por turno."
	return "Efeito ainda não definido."
