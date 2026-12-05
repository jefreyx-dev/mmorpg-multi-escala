# Poderes climáticos dos 9 deuses (Marco 25, Fase 2).
# Cada deus tem dois modos do mesmo poder: o desastre reduz a população e
# gera medo; a bênção aumenta a população e remove medo. Os dois gastam mana
# divina e têm recarga por planeta. Dano, população e largura crescem com o
# nível do deus (seção 6 do GDD).
#
# Sem cena e sem UI: o painel do reino em main.gd mostra os poderes e o
# climate_effect.gd desenha a área do poder no mundo.
extends RefCounted

const ARQUIVO_DADOS := "res://data/poderes_climaticos.json"
const MODOS := ["desastre", "bencao"]

const Ascensao = preload("res://scripts/ascension_system.gd")
const Divino = preload("res://scripts/divine_system.gd")
const Reino = preload("res://scripts/reino_system.gd")

static var _cache: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/poderes_climaticos.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("Os dados dos poderes climáticos contêm JSON inválido.")
	return _cache


static func regra(dados: Dictionary, chave: String, padrao: float) -> float:
	var regras: Dictionary = dados.get("regras", {})
	return float(regras.get(chave, padrao))


static func poderes(dados: Dictionary) -> Array:
	var lista: Array = dados.get("poderes", [])
	return lista


static func poder_por_id(dados: Dictionary, poder_id: String) -> Dictionary:
	for entrada in poderes(dados):
		if entrada is Dictionary and str((entrada as Dictionary).get("id", "")) == poder_id:
			return entrada
	return {}


static func poder_por_raca(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var dados_clima := dados if not dados.is_empty() else carregar_dados()
	var raca_id := str(personagem.get("raca_id", ""))
	for entrada in poderes(dados_clima):
		if entrada is Dictionary and str((entrada as Dictionary).get("raca_id", "")) == raca_id:
			return entrada
	return {}


static func nome_modo(poder: Dictionary, modo: String) -> String:
	var bruto: Variant = poder.get(modo, {})
	if bruto is Dictionary:
		var info: Dictionary = bruto
		return str(info.get("nome", poder.get("nome", "Poder")))
	return str(poder.get("nome", "Poder"))


static func descricao_modo(poder: Dictionary, modo: String) -> String:
	var bruto: Variant = poder.get(modo, {})
	if bruto is Dictionary:
		var info: Dictionary = bruto
		return str(info.get("descricao", poder.get("descricao", "")))
	return str(poder.get("descricao", ""))


static func cor_poder(poder: Dictionary) -> Color:
	var texto := str(poder.get("cor", "d9b45a"))
	if Color.html_is_valid(texto):
		return Color(texto)
	return Color("d9b45a")


static func nivel_deus(personagem: Dictionary) -> int:
	var bruto: Variant = personagem.get("ascensao", {})
	if bruto is Dictionary:
		return maxi(1, int((bruto as Dictionary).get("nivel_deus", 1)))
	return 1


# Dano do desastre: habitantes removidos. Cresce 0,5 por nível do deus.
static func dano(personagem: Dictionary, dados: Dictionary = {}) -> int:
	var dados_clima := dados if not dados.is_empty() else carregar_dados()
	var poder := poder_por_raca(personagem, dados_clima)
	if poder.is_empty():
		return 0
	var base := float(poder.get("dano_base", 1.0))
	var nivel := nivel_deus(personagem)
	return maxi(0, roundi(base + regra(dados_clima, "dano_por_nivel", 0.5) * float(nivel - 1)))


# População devolvida pela bênção. Cresce 0,5 por nível do deus.
static func populacao_bencao(personagem: Dictionary, dados: Dictionary = {}) -> int:
	var dados_clima := dados if not dados.is_empty() else carregar_dados()
	var poder := poder_por_raca(personagem, dados_clima)
	if poder.is_empty():
		return 0
	var base := float(poder.get("populacao_base", 1.0))
	var nivel := nivel_deus(personagem)
	return maxi(0, roundi(base + regra(dados_clima, "populacao_por_nivel", 0.5) * float(nivel - 1)))


# Largura da área do poder, em metros. Cresce 2 m por nível do deus.
static func largura(personagem: Dictionary, dados: Dictionary = {}) -> float:
	var dados_clima := dados if not dados.is_empty() else carregar_dados()
	var poder := poder_por_raca(personagem, dados_clima)
	if poder.is_empty():
		return 0.0
	var base := float(poder.get("largura_base", 12.0))
	var nivel := nivel_deus(personagem)
	return maxf(1.0, base + regra(dados_clima, "largura_por_nivel", 2.0) * float(nivel - 1))


static func custo_mana(personagem: Dictionary, modo: String, dados: Dictionary = {}) -> float:
	var dados_clima := dados if not dados.is_empty() else carregar_dados()
	var poder := poder_por_raca(personagem, dados_clima)
	var chave_poder := "custo_desastre" if modo == "desastre" else "custo_bencao"
	if poder.has(chave_poder):
		return maxf(0.0, float(poder.get(chave_poder, 0.0)))
	var chave := "custo_mana_desastre" if modo == "desastre" else "custo_mana_bencao"
	return maxf(0.0, regra(dados_clima, chave, 40.0 if modo == "desastre" else 30.0))


static func recarga(personagem: Dictionary, modo: String, dados: Dictionary = {}) -> float:
	var dados_clima := dados if not dados.is_empty() else carregar_dados()
	var poder := poder_por_raca(personagem, dados_clima)
	var chave_poder := "recarga_desastre" if modo == "desastre" else "recarga_bencao"
	if poder.has(chave_poder):
		return maxf(1.0, float(poder.get(chave_poder, 1.0)))
	var chave := "recarga_desastre" if modo == "desastre" else "recarga_bencao"
	return maxf(1.0, regra(dados_clima, chave, 90.0))


static func medo_do_modo(modo: String, dados: Dictionary = {}) -> float:
	var dados_clima := dados if not dados.is_empty() else carregar_dados()
	if modo == "desastre":
		return regra(dados_clima, "medo_por_desastre", 35.0)
	return -regra(dados_clima, "medo_removido_bencao", 35.0)


static func adoracao_do_modo(modo: String, dados: Dictionary = {}) -> float:
	var dados_clima := dados if not dados.is_empty() else carregar_dados()
	if modo == "desastre":
		return -regra(dados_clima, "adoracao_por_desastre", 15.0)
	return regra(dados_clima, "adoracao_por_bencao", 10.0)


# Verifica se o poder está pronto no planeta atual. O cooldown é por planeta
# e por modo; a mana é compartilhada entre todos os planetas.
static func disponivel(personagem: Dictionary, modo: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {"ok": false, "texto": "Personagem inválido."}
	var dados_clima := dados if not dados.is_empty() else carregar_dados()
	if not Ascensao.concluida(personagem):
		return {"ok": false, "texto": "Apenas um Deus pode usar poderes climáticos."}
	if not MODOS.has(modo):
		return {"ok": false, "texto": "Modo climático desconhecido."}
	var poder := poder_por_raca(personagem, dados_clima)
	if poder.is_empty():
		return {"ok": false, "texto": "Este deus ainda não tem poder climático."}
	var custo := custo_mana(personagem, modo, dados_clima)
	var espera := recarga(personagem, modo, dados_clima)
	var restante := Divino.restante_cooldown_clima(personagem, modo, agora, espera)
	if restante > 0.0:
		return {
			"ok": false,
			"restante": restante,
			"texto": "%s em recarga (%.0f s)." % [nome_modo(poder, modo), restante],
		}
	if Divino.mana(personagem) < custo:
		return {
			"ok": false,
			"texto": "Mana insuficiente: %s de %s." % [
				Divino.formatar(Divino.mana(personagem)), Divino.formatar(custo),
			],
		}
	return {
		"ok": true,
		"texto": "%s pronto." % nome_modo(poder, modo),
		"poder": poder,
		"custo": custo,
		"recarga": espera,
	}


# Usa o poder no planeta atual. Aplica medo/Adoração, gasta mana e altera a
# população do reino (coletores). Retorna o resultado para o log e a UI.
static func usar(personagem: Dictionary, modo: String, agora: float,
		dados: Dictionary = {}) -> Dictionary:
	var dados_clima := dados if not dados.is_empty() else carregar_dados()
	var dados_divinos := Divino.carregar_dados()
	# Atualiza a mana/Adoração antes de conferir o custo.
	Divino.atualizar(personagem, agora, dados_divinos)
	var checagem := disponivel(personagem, modo, agora, dados_clima)
	if not bool(checagem.get("ok", false)):
		return checagem
	var poder_variant: Variant = checagem.get("poder", {})
	var poder: Dictionary = poder_variant if poder_variant is Dictionary else {}
	var custo := float(checagem.get("custo", 0.0))
	if not Divino.consumir_mana(personagem, custo, dados_divinos):
		return {"ok": false, "texto": "Mana insuficiente."}

	var nivel := nivel_deus(personagem)
	var largura_poder := largura(personagem, dados_clima)
	var medo_delta := medo_do_modo(modo, dados_clima)
	var adoracao_delta := adoracao_do_modo(modo, dados_clima)
	Divino.aplicar_efeito(personagem, medo_delta, adoracao_delta, "", dados_divinos)

	var populacao_antes := Reino.populacao(personagem)
	var populacao_depois := populacao_antes
	var removidos: Array = []
	var adicionados: Array = []
	var texto := ""
	if modo == "desastre":
		var dano_poder := dano(personagem, dados_clima)
		var remocao := Reino.remover_populacao(personagem, dano_poder)
		var removidos_variant: Variant = remocao.get("removidos", [])
		removidos = removidos_variant if removidos_variant is Array else []
		populacao_depois = int(remocao.get("populacao", populacao_antes))
		texto = "%s atingiu o planeta: -%d habitantes, +%s de medo, -%s de Adoração. Área: %s m." % [
			nome_modo(poder, modo), removidos.size(),
			Divino.formatar(medo_delta), Divino.formatar(absf(adoracao_delta)),
			Divino.formatar(largura_poder),
		]
	else:
		var ganho := populacao_bencao(personagem, dados_clima)
		var adicao := Reino.adicionar_populacao(personagem, ganho, agora)
		var adicionados_variant: Variant = adicao.get("adicionados", [])
		adicionados = adicionados_variant if adicionados_variant is Array else []
		populacao_depois = int(adicao.get("populacao", populacao_antes))
		texto = "%s abençoou o planeta: +%d habitantes, -%s de medo, +%s de Adoração. Área: %s m." % [
			nome_modo(poder, modo), adicionados.size(),
			Divino.formatar(absf(medo_delta)), Divino.formatar(adoracao_delta),
			Divino.formatar(largura_poder),
		]
		if bool(adicao.get("limitado", false)):
			texto += " A população já está no máximo."

	Divino.marcar_cooldown_clima(personagem, modo, agora)
	return {
		"ok": true,
		"texto": texto,
		"modo": modo,
		"poder": poder,
		"nivel": nivel,
		"largura": largura_poder,
		"custo": custo,
		"medo": medo_delta,
		"adoracao": adoracao_delta,
		"mana": Divino.mana(personagem),
		"populacao_antes": populacao_antes,
		"populacao_depois": populacao_depois,
		"removidos": removidos,
		"adicionados": adicionados,
	}


# Texto do painel do reino: nome do poder, nível do deus e os dois modos.
static func texto_status(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_clima := dados if not dados.is_empty() else carregar_dados()
	var poder := poder_por_raca(personagem, dados_clima)
	if poder.is_empty():
		return "Poder climático indisponível para esta raça."
	var nivel := nivel_deus(personagem)
	return "Poder climático: %s — %s (Deus nível %d)\n%s\nDesastre: %s (-%d hab., %s m)  |  Bênção: %s (+%d hab., %s m)" % [
		str(poder.get("nome", "Poder")), str(poder.get("titulo", "")), nivel,
		str(poder.get("descricao", "")),
		nome_modo(poder, "desastre"), dano(personagem, dados_clima),
		Divino.formatar(largura(personagem, dados_clima)),
		nome_modo(poder, "bencao"), populacao_bencao(personagem, dados_clima),
		Divino.formatar(largura(personagem, dados_clima)),
	]


static func texto_botao(personagem: Dictionary, modo: String, dados: Dictionary = {}) -> String:
	var dados_clima := dados if not dados.is_empty() else carregar_dados()
	var poder := poder_por_raca(personagem, dados_clima)
	if poder.is_empty():
		return "Poder climático indisponível"
	var custo := custo_mana(personagem, modo, dados_clima)
	var largura_poder := largura(personagem, dados_clima)
	if modo == "desastre":
		return "Desastre: %s (-%d hab., %s m, %s mana)" % [
			nome_modo(poder, modo), dano(personagem, dados_clima),
			Divino.formatar(largura_poder), Divino.formatar(custo),
		]
	return "Bênção: %s (+%d hab., %s m, %s mana)" % [
		nome_modo(poder, modo), populacao_bencao(personagem, dados_clima),
		Divino.formatar(largura_poder), Divino.formatar(custo),
	]
