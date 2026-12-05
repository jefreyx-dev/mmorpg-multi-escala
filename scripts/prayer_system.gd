# Prece aos Deuses — Opção B.
# Regras puras da prece (oferenda, devoção, canalização, bênção e maldição),
# sem cena e sem UI. O fluxo é controlado pelo main.gd; o altar do mundo vive
# em sanctuary.gd e a barra de canalização em prayer_channel_bar.gd.
#
# Regras do marco:
# - 1 santuário na Floresta Sombria, 1 deusa (Natureza).
# - Oferenda de 1 item de mana; a força da oferenda define a dificuldade da
#   canalização (zona verde menor e bolinha mais rápida).
# - Bênção base: +30% de mana máxima, vale até o fim do próximo combate ou
#   5 minutos, o que vier primeiro.
# - Devoção 1–5 por deus; cada prece bem-sucedida soma +1.
# - Devoção 5 libera a oferenda rara (núcleo arcano / estrela de mana) e a
#   bênção rara: reviver 1×/dia com metade da mana.
# - Oferenda imprópria (item que não é de mana) ou oferenda rara antes da
#   devoção 5 dá maldição: −20% de mana máxima por 5 minutos.
extends RefCounted

const DEUS_ID := "deusa_natureza"
const DEUS_NOME := "Deusa da Natureza"
const SANTUARIO_ID := "santuario_floresta"
const AREA_ID := "floresta"

const ALCANCE_SANTUARIO := 3.4
const DEVOCAO_MAXIMA := 5
const DURACAO_BENCAO := 300.0
const DURACAO_MALDICAO := 300.0
const BONUS_MANA_BASE := 0.30
const PENALIDADE_MALDICAO := 0.20
const INTERVALO_REVIVER := 86400.0

# Canalização: a bolinha sobe e desce; soltar no verde conclui a prece.
const CANALIZACAO_VELOCIDADE := 0.80
const CANALIZACAO_ZONA_INICIO := 0.42
const CANALIZACAO_ZONA_FIM := 0.62


# Dados do santuário da Opção B. O main.gd escolhe a posição dentro da área
# gerada da Floresta Sombria; o resto vem daqui.
static func santuarios() -> Array:
	return [
		{
			"id": SANTUARIO_ID,
			"nome": "Santuário da Deusa da Natureza",
			"deus_id": DEUS_ID,
			"deus_nome": DEUS_NOME,
			"area_id": AREA_ID,
			"cor": "7adf8a",
			"descricao": "Pedra antiga coberta de musgo, onde a Floresta Sombria sussurra.",
		},
	]


# Oferendas por tier. A dificuldade cresce com a força: a zona verde fica
# menor e a bolinha corre mais rápido.
static func ofertas() -> Array:
	return [
		{
			"item_id": "cristal_mana_pequeno", "nome": "Cristal de Mana",
			"tier": "fraca", "forca": 1, "rara": false,
			"velocidade": 0.55, "zona_inicio": 0.34, "zona_fim": 0.66,
		},
		{
			"item_id": "mana_concentrada", "nome": "Mana Concentrada",
			"tier": "média", "forca": 2, "rara": false,
			"velocidade": 0.65, "zona_inicio": 0.38, "zona_fim": 0.62,
		},
		{
			"item_id": "fragmento_arcano", "nome": "Fragmento Arcano",
			"tier": "forte", "forca": 3, "rara": false,
			"velocidade": 0.75, "zona_inicio": 0.41, "zona_fim": 0.59,
		},
		{
			"item_id": "nucleo_arcano", "nome": "Núcleo Arcano",
			"tier": "rara", "forca": 4, "rara": true,
			"velocidade": 0.70, "zona_inicio": 0.40, "zona_fim": 0.60,
		},
		{
			"item_id": "estrela_de_mana", "nome": "Estrela de Mana",
			"tier": "rara", "forca": 4, "rara": true,
			"velocidade": 0.70, "zona_inicio": 0.40, "zona_fim": 0.60,
		},
	]


static func oferta_por_item(item_id: String) -> Dictionary:
	for oferta in ofertas():
		if str(oferta.get("item_id", "")) == item_id:
			return oferta.duplicate(true)
	return {}


static func eh_oferta(item_id: String) -> bool:
	return not oferta_por_item(item_id).is_empty()


# Garante os campos novos em qualquer save, sem apagar o que já existe.
static func normalizar_personagem(personagem: Dictionary) -> void:
	if personagem.is_empty():
		return
	if not personagem.get("devocao") is Dictionary:
		personagem["devocao"] = {}
	if not personagem.get("preces") is Dictionary:
		personagem["preces"] = {}
	if not personagem.get("bencao") is Dictionary:
		personagem["bencao"] = {}
	personagem["maldicao_expira_em"] = float(personagem.get("maldicao_expira_em", 0.0))
	personagem["bencao_usada_em"] = float(personagem.get("bencao_usada_em", 0.0))

	var devocao: Dictionary = personagem.get("devocao", {})
	devocao[DEUS_ID] = clampi(int(devocao.get(DEUS_ID, 0)), 0, DEVOCAO_MAXIMA)
	personagem["devocao"] = devocao

	var bencao: Dictionary = personagem.get("bencao", {})
	if not bencao.is_empty():
		bencao["expira_em"] = float(bencao.get("expira_em", 0.0))
		bencao["combates_restantes"] = maxi(0, int(bencao.get("combates_restantes", 1)))
		personagem["bencao"] = bencao


static func devocao(personagem: Dictionary) -> int:
	var valores: Dictionary = personagem.get("devocao", {})
	return clampi(int(valores.get(DEUS_ID, 0)), 0, DEVOCAO_MAXIMA)


static func definir_devocao(personagem: Dictionary, valor: int) -> void:
	var valores: Dictionary = personagem.get("devocao", {}).duplicate(true)
	valores[DEUS_ID] = clampi(valor, 0, DEVOCAO_MAXIMA)
	personagem["devocao"] = valores


# Avalia o item antes de consumir. Nunca remove nada: quem chama decide.
# Devolve { ok, motivo, oferta, texto, maldicao }.
static func avaliar_oferta(personagem: Dictionary, item_id: String) -> Dictionary:
	normalizar_personagem(personagem)
	var inventario: Dictionary = personagem.get("inventario", {})
	if int(inventario.get(item_id, 0)) <= 0:
		return {
			"ok": false, "motivo": "sem_item", "oferta": {}, "maldicao": false,
			"texto": "Você não tem esse item no inventário.",
		}
	var oferta := oferta_por_item(item_id)
	if oferta.is_empty():
		return {
			"ok": false, "motivo": "oferenda_errada", "oferta": {}, "maldicao": true,
			"texto": "O altar recusa essa oferenda. A Deusa da Natureza só aceita mana.",
		}
	if bool(oferta.get("rara", false)) and devocao(personagem) < DEVOCAO_MAXIMA:
		return {
			"ok": false, "motivo": "rara_bloqueada", "oferta": oferta, "maldicao": false,
			"texto": "A oferenda rara exige devoção 5. A Deusa ainda não confia em você.",
		}
	return {
		"ok": true, "motivo": "", "oferta": oferta, "maldicao": false,
		"texto": "Oferenda aceita: %s (%s)." % [
			str(oferta.get("nome", "oferenda")), str(oferta.get("tier", "fraca"))
		],
	}


static func parametros_canalizacao(oferta: Dictionary) -> Dictionary:
	return {
		"velocidade": float(oferta.get("velocidade", CANALIZACAO_VELOCIDADE)),
		"zona_inicio": float(oferta.get("zona_inicio", CANALIZACAO_ZONA_INICIO)),
		"zona_fim": float(oferta.get("zona_fim", CANALIZACAO_ZONA_FIM)),
	}


# Conclui a prece depois que o jogador solta o botão. A oferenda já deve ter
# sido removida do inventário por quem chamou. Só o sucesso soma devoção e
# concede bênção; a falha apenas consome a oferenda.
# Devolve { ok, sucesso, texto, devocao, bencao }.
static func concluir_prece(personagem: Dictionary, oferta: Dictionary, sucesso: bool, agora: float = -1.0) -> Dictionary:
	normalizar_personagem(personagem)
	var instante := _agora(agora)
	if not sucesso:
		return {
			"ok": false, "sucesso": false, "bencao": {},
			"devocao": devocao(personagem),
			"texto": "A canalização falhou. A oferenda se desfez sem bênção.",
		}

	var nova_devocao := mini(DEVOCAO_MAXIMA, devocao(personagem) + 1)
	definir_devocao(personagem, nova_devocao)

	var preces: Dictionary = personagem.get("preces", {}).duplicate(true)
	var registro: Dictionary = preces.get(DEUS_ID, {}).duplicate(true)
	registro["total"] = int(registro.get("total", 0)) + 1
	registro["ultima_em"] = instante
	preces[DEUS_ID] = registro
	personagem["preces"] = preces

	var rara := bool(oferta.get("rara", false)) and nova_devocao >= DEVOCAO_MAXIMA
	var bencao := {
		"tipo": "rara" if rara else "base",
		"deus_id": DEUS_ID,
		"expira_em": instante + DURACAO_BENCAO,
		"combates_restantes": 1,
	}
	personagem["bencao"] = bencao

	var texto := ""
	if rara:
		texto = "A Deusa da Natureza concede a bênção rara: reviver 1×/dia com metade da mana. Devoção %d/5." % nova_devocao
	else:
		texto = "A Deusa da Natureza concede +30%% de mana máxima. Devoção %d/5." % nova_devocao
	return {
		"ok": true, "sucesso": true, "texto": texto,
		"devocao": nova_devocao, "bencao": bencao,
	}


static func aplicar_maldicao(personagem: Dictionary, agora: float = -1.0) -> Dictionary:
	normalizar_personagem(personagem)
	var instante := _agora(agora)
	personagem["maldicao_expira_em"] = maxf(
		float(personagem.get("maldicao_expira_em", 0.0)),
		instante + DURACAO_MALDICAO
	)
	return {
		"expira_em": float(personagem["maldicao_expira_em"]),
		"texto": "Maldição da Deusa: −20% de mana máxima por 5 minutos.",
	}


static func maldicao_ativa(personagem: Dictionary, agora: float = -1.0) -> bool:
	return float(personagem.get("maldicao_expira_em", 0.0)) > _agora(agora)


static func bencao_ativa(personagem: Dictionary, agora: float = -1.0) -> Dictionary:
	var bencao: Dictionary = personagem.get("bencao", {})
	if bencao.is_empty():
		return {}
	if float(bencao.get("expira_em", 0.0)) <= _agora(agora):
		return {}
	if int(bencao.get("combates_restantes", 1)) <= 0:
		return {}
	return bencao


static func limpar_expirados(personagem: Dictionary, agora: float = -1.0) -> void:
	normalizar_personagem(personagem)
	var bencao: Dictionary = personagem.get("bencao", {})
	if bencao.is_empty():
		return
	if float(bencao.get("expira_em", 0.0)) <= _agora(agora):
		personagem["bencao"] = {}
	elif int(bencao.get("combates_restantes", 1)) <= 0:
		personagem["bencao"] = {}


# Multiplicador de mana máxima para o combate: +30% com bênção e −20% com
# maldição. O piso de 50% evita mana negativa se as duas coisas se somarem.
static func multiplicador_mana_maxima(personagem: Dictionary, agora: float = -1.0) -> float:
	var multiplicador := 1.0
	if not bencao_ativa(personagem, agora).is_empty():
		multiplicador += BONUS_MANA_BASE
	if maldicao_ativa(personagem, agora):
		multiplicador -= PENALIDADE_MALDICAO
	return maxf(0.5, multiplicador)


# Chamado no fim de qualquer combate. A bênção vale para UM combate.
static func concluir_combate(personagem: Dictionary, agora: float = -1.0) -> Dictionary:
	normalizar_personagem(personagem)
	limpar_expirados(personagem, agora)
	var bencao: Dictionary = personagem.get("bencao", {})
	if bencao.is_empty():
		return {}
	var restantes := int(bencao.get("combates_restantes", 1)) - 1
	if restantes <= 0:
		personagem["bencao"] = {}
	else:
		bencao["combates_restantes"] = restantes
		personagem["bencao"] = bencao
	return {"restantes": maxi(0, restantes)}


static func reviver_disponivel(personagem: Dictionary, agora: float = -1.0) -> bool:
	var bencao := bencao_ativa(personagem, agora)
	if bencao.is_empty() or str(bencao.get("tipo", "")) != "rara":
		return false
	return (_agora(agora) - float(personagem.get("bencao_usada_em", 0.0))) >= INTERVALO_REVIVER


# Consome a bênção rara e marca o dia. Devolve true se o revive aconteceu.
static func consumir_reviver(personagem: Dictionary, agora: float = -1.0) -> bool:
	if not reviver_disponivel(personagem, agora):
		return false
	personagem["bencao"] = {}
	personagem["bencao_usada_em"] = _agora(agora)
	return true


static func texto_prompt(personagem: Dictionary) -> String:
	return "E — rezar à %s  (devoção %d/%d)" % [
		DEUS_NOME, devocao(personagem), DEVOCAO_MAXIMA
	]


static func texto_status(personagem: Dictionary, agora: float = -1.0) -> String:
	normalizar_personagem(personagem)
	var instante := _agora(agora)
	var linhas: Array[String] = [
		"Devoção com %s: %d/%d" % [DEUS_NOME, devocao(personagem), DEVOCAO_MAXIMA],
	]
	var bencao := bencao_ativa(personagem, instante)
	if bencao.is_empty():
		linhas.append("Sem bênção ativa.")
	elif str(bencao.get("tipo", "")) == "rara":
		linhas.append("Bênção rara ativa: reviver 1×/dia com metade da mana (%s)." % _texto_tempo(float(bencao.get("expira_em", 0.0)) - instante))
	else:
		linhas.append("Bênção ativa: +30%% de mana máxima (%s)." % _texto_tempo(float(bencao.get("expira_em", 0.0)) - instante))
	if maldicao_ativa(personagem, instante):
		linhas.append("Maldição ativa: −20%% de mana máxima (%s)." % _texto_tempo(float(personagem.get("maldicao_expira_em", 0.0)) - instante))
	else:
		linhas.append("Sem maldição ativa.")
	linhas.append("Oferendas: cristal (fraca), mana concentrada (média), fragmento (forte), núcleo/estrela (rara, devoção 5).")
	return "\n".join(linhas)


# Texto curto do HUD: só bênção/maldição, ou vazio.
static func texto_estado_curto(personagem: Dictionary, agora: float = -1.0) -> String:
	var instante := _agora(agora)
	var partes: Array[String] = []
	var bencao := bencao_ativa(personagem, instante)
	if not bencao.is_empty():
		if str(bencao.get("tipo", "")) == "rara":
			partes.append("Bênção rara: reviver (%s)" % _texto_tempo(float(bencao.get("expira_em", 0.0)) - instante))
		else:
			partes.append("Bênção: +30%% mana (%s)" % _texto_tempo(float(bencao.get("expira_em", 0.0)) - instante))
	if maldicao_ativa(personagem, instante):
		partes.append("Maldição: −20%% mana (%s)" % _texto_tempo(float(personagem.get("maldicao_expira_em", 0.0)) - instante))
	return "  |  ".join(partes)


static func _agora(valor: float) -> float:
	return Time.get_unix_time_from_system() if valor < 0.0 else valor


static func _texto_tempo(segundos: float) -> String:
	var total := maxi(0, ceili(segundos))
	return "%d:%02d" % [total / 60, total % 60]
