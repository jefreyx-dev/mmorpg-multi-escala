# Marco 79: localização PT/EN/ES, tutorial contextual e acessibilidade.
# Os textos vivem em data/localizacao.json. O tutorial avança por fase e é
# persistido no save; as opções de acessibilidade também.
extends RefCounted

const ARQUIVO := "res://data/localizacao.json"
const IDIOMAS := ["pt", "en", "es"]


static func carregar_dados() -> Dictionary:
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.READ)
	if arquivo == null:
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	return dados if dados is Dictionary else {}


static func _numero(valor: Variant, padrao: float = 0.0) -> float:
	if valor is int or valor is float:
		return float(valor)
	return padrao


static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if dados.is_empty():
		dados = carregar_dados()
	var config: Dictionary = personagem.get("configuracoes", {}) if personagem.get("configuracoes") is Dictionary else {}
	if not config.has("idioma") or not IDIOMAS.has(str(config.get("idioma", ""))):
		config["idioma"] = "pt"
	var padrao: Dictionary = dados.get("acessibilidade", {}) if dados.get("acessibilidade") is Dictionary else {}
	var acess: Dictionary = config.get("acessibilidade", {}) if config.get("acessibilidade") is Dictionary else {}
	acess["escala_ui"] = clampf(
		_numero(acess.get("escala_ui", padrao.get("escala_ui", 1.0))),
		_numero(padrao.get("escala_min", 0.75)),
		_numero(padrao.get("escala_max", 1.5))
	)
	acess["alto_contraste"] = bool(acess.get("alto_contraste", padrao.get("alto_contraste", false)))
	acess["reduzir_movimento"] = bool(acess.get("reduzir_movimento", padrao.get("reduzir_movimento", false)))
	acess["modo_daltonico"] = bool(acess.get("modo_daltonico", padrao.get("modo_daltonico", false)))
	var remapeamento: Dictionary = acess.get("remapeamento", {}) if acess.get("remapeamento") is Dictionary else {}
	var padrao_teclas: Dictionary = padrao.get("remapeamento", {}) if padrao.get("remapeamento") is Dictionary else {}
	for acao in padrao_teclas:
		if not remapeamento.has(acao):
			remapeamento[acao] = padrao_teclas[acao]
	acess["remapeamento"] = remapeamento
	config["acessibilidade"] = acess
	var tutorial: Dictionary = config.get("tutorial", {}) if config.get("tutorial") is Dictionary else {}
	tutorial["concluidos"] = tutorial.get("concluidos", []) if tutorial.get("concluidos") is Array else []
	tutorial["atual"] = str(tutorial.get("atual", ""))
	tutorial["fase"] = str(tutorial.get("fase", ""))
	config["tutorial"] = tutorial
	personagem["configuracoes"] = config


static func idioma(personagem: Dictionary) -> String:
	normalizar_personagem(personagem)
	return str(personagem["configuracoes"].get("idioma", "pt"))


static func t(chave: String, idioma_alvo: String = "pt", parametros: Dictionary = {}) -> String:
	var dados := carregar_dados()
	var idiomas: Dictionary = dados.get("idiomas", {})
	var tabela: Dictionary = idiomas.get(idioma_alvo, idiomas.get("pt", {})) if idiomas.get(idioma_alvo, idiomas.get("pt")) is Dictionary else {}
	var texto := str(tabela.get(chave, ""))
	if texto.is_empty():
		var base: Dictionary = idiomas.get("pt", {}) if idiomas.get("pt") is Dictionary else {}
		texto = str(base.get(chave, chave))
	for parametro in parametros:
		texto = texto.replace("{%s}" % str(parametro), str(parametros[parametro]))
	return texto


static func tp(personagem: Dictionary, chave: String, parametros: Dictionary = {}) -> String:
	return t(chave, idioma(personagem), parametros)


static func plural(chave: String, n: int, idioma_alvo: String = "pt") -> String:
	var singular := t(chave, idioma_alvo, {"n": n})
	if n == 1:
		return singular
	return t(chave + "_plural", idioma_alvo, {"n": n})


static func formatar_numero(valor: float, idioma_alvo: String = "pt") -> String:
	var inteiro := roundi(valor)
	var texto := str(absi(inteiro))
	var separador := "," if idioma_alvo == "en" else "."
	var resultado := ""
	while texto.length() > 3:
		resultado = separador + texto.substr(texto.length() - 3) + resultado
		texto = texto.substr(0, texto.length() - 3)
	resultado = texto + resultado
	var sinal := "-" if inteiro < 0 else ""
	return sinal + resultado


static func definir_idioma(personagem: Dictionary, idioma_alvo: String) -> Dictionary:
	normalizar_personagem(personagem)
	if not IDIOMAS.has(idioma_alvo):
		return {"ok": false, "texto": "Idioma indisponível."}
	personagem["configuracoes"]["idioma"] = idioma_alvo
	return {"ok": true, "idioma": idioma_alvo, "texto": "Idioma alterado para %s." % t("nome", idioma_alvo)}


static func definir_acessibilidade(personagem: Dictionary, chave: String, valor: Variant,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var acess: Dictionary = personagem["configuracoes"]["acessibilidade"]
	var padrao: Dictionary = dados.get("acessibilidade", {})
	if chave == "escala_ui":
		var numero := _numero(valor, 1.0)
		acess["escala_ui"] = clampf(numero, _numero(padrao.get("escala_min", 0.75)), _numero(padrao.get("escala_max", 1.5)))
	elif chave in ["alto_contraste", "reduzir_movimento", "modo_daltonico"]:
		acess[chave] = bool(valor)
	else:
		return {"ok": false, "texto": "Opção de acessibilidade desconhecida."}
	personagem["configuracoes"]["acessibilidade"] = acess
	return {"ok": true, "texto": "Opção %s atualizada." % chave}


static func escala_ui(personagem: Dictionary) -> float:
	normalizar_personagem(personagem)
	return _numero(personagem["configuracoes"]["acessibilidade"].get("escala_ui", 1.0), 1.0)


static func remapear(personagem: Dictionary, acao: String, tecla: String) -> Dictionary:
	normalizar_personagem(personagem)
	var acess: Dictionary = personagem["configuracoes"]["acessibilidade"]
	var remapeamento: Dictionary = acess.get("remapeamento", {})
	if not remapeamento.has(acao):
		return {"ok": false, "texto": "Ação desconhecida."}
	if tecla.strip_edges().is_empty():
		return {"ok": false, "texto": "Tecla inválida."}
	remapeamento[acao] = tecla.strip_edges().to_upper()
	acess["remapeamento"] = remapeamento
	personagem["configuracoes"]["acessibilidade"] = acess
	return {"ok": true, "texto": "%s agora usa %s." % [acao, remapeamento[acao]]}


static func tecla(personagem: Dictionary, acao: String) -> String:
	normalizar_personagem(personagem)
	var acess: Dictionary = personagem["configuracoes"]["acessibilidade"]
	return str(acess.get("remapeamento", {}).get(acao, ""))


static func tutorial_passo(personagem: Dictionary, fase: String = "mundo", dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var tutorial: Dictionary = personagem["configuracoes"]["tutorial"]
	var concluidos: Array = tutorial.get("concluidos", [])
	var candidatos: Array = []
	for entrada in dados.get("tutorial", []):
		if entrada is Dictionary and str(entrada.get("fase", "")) == fase and not concluidos.has(str(entrada.get("id", ""))):
			candidatos.append(entrada)
	candidatos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("ordem", 0)) < int(b.get("ordem", 0))
	)
	if candidatos.is_empty():
		tutorial["atual"] = ""
		tutorial["fase"] = fase
		personagem["configuracoes"]["tutorial"] = tutorial
		return {}
	var passo: Dictionary = candidatos[0]
	tutorial["atual"] = str(passo.get("id", ""))
	tutorial["fase"] = fase
	personagem["configuracoes"]["tutorial"] = tutorial
	return passo


static func concluir_passo(personagem: Dictionary, passo_id: String) -> Dictionary:
	normalizar_personagem(personagem)
	var tutorial: Dictionary = personagem["configuracoes"]["tutorial"]
	var concluidos: Array = tutorial.get("concluidos", [])
	if concluidos.has(passo_id):
		return {"ok": true, "texto": "Passo já concluído."}
	concluidos.append(passo_id)
	tutorial["concluidos"] = concluidos
	if str(tutorial.get("atual", "")) == passo_id:
		tutorial["atual"] = ""
	personagem["configuracoes"]["tutorial"] = tutorial
	return {"ok": true, "texto": "Passo do tutorial concluído."}


static func progresso_tutorial(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var tutorial: Dictionary = personagem["configuracoes"]["tutorial"]
	var total := (dados.get("tutorial", []) as Array).size()
	var feitos := (tutorial.get("concluidos", []) as Array).size()
	return {
		"concluidos": feitos, "total": total,
		"percentual": 100.0 * float(feitos) / float(maxi(1, total)),
	}


static func dica_contextual(personagem: Dictionary, contexto: String) -> String:
	normalizar_personagem(personagem)
	match contexto:
		"masmorra":
			return tp(personagem, "combate") + ": em masmorras o tempo para e cada ação importa."
		"reino":
			return tp(personagem, "reino") + ": construa produção antes de recrutar."
		"cosmos":
			return tp(personagem, "cosmos") + ": semeie vida antes de exigir fé."
		"offline":
			return tp(personagem, "offline")
	return tp(personagem, "mundo")


static func texto_config(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var config: Dictionary = personagem["configuracoes"]
	var acess: Dictionary = config["acessibilidade"]
	var progresso := progresso_tutorial(personagem, dados)
	return "Idioma: %s | Escala: %d%% | Contraste: %s | Daltonismo: %s | Tutorial: %d/%d" % [
		str(config.get("idioma", "pt")).to_upper(), roundi(_numero(acess.get("escala_ui", 1.0)) * 100.0),
		"alto" if bool(acess.get("alto_contraste", false)) else "normal",
		"sim" if bool(acess.get("modo_daltonico", false)) else "não",
		int(progresso.get("concluidos", 0)), int(progresso.get("total", 0)),
	]




# --- Marco 36: aplicação visual da acessibilidade ---------------------
#
# A escala vira tamanho de fonte padrão e a paleta de alto contraste troca
# apenas as cores de texto/painel. Nada de reposicionar controles: âncoras e
# containers já fazem o layout responder, e cortar/esticar nós quebraria o HUD.
const CORES_DALTONISMO := {
	"Comum": Color("8f8f8f"),
	"Normal": Color("4d9fe8"),
	"Raro": Color("2f6fd0"),
	"Único": Color("f2a93b"),
	"Superior": Color("e07b1a"),
	"Lendário": Color("f25c54"),
	"Supremo": Color("d92b6b"),
	"Ferramenta": Color("b0895a"),
}


static func config_visual(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var acess: Dictionary = personagem["configuracoes"]["acessibilidade"]
	var escala := _numero(acess.get("escala_ui", 1.0), 1.0)
	var contraste := bool(acess.get("alto_contraste", false))
	var daltonico := bool(acess.get("modo_daltonico", false))
	return {
		"escala": escala,
		"fonte_base": maxi(10, roundi(16.0 * escala)),
		"alto_contraste": contraste,
		"modo_daltonico": daltonico,
		"reduzir_movimento": bool(acess.get("reduzir_movimento", false)),
		"cor_texto": Color("ffffff") if contraste else Color("e8e3d8"),
		"cor_fundo": Color("000000") if contraste else Color(0.045, 0.05, 0.055),
		"cor_destaque": Color("ffe15a") if contraste else Color("d9b45a"),
	}


static func aplicar_acessibilidade(raiz: Control, personagem: Dictionary,
		dados: Dictionary = {}) -> Dictionary:
	var config := config_visual(personagem, dados)
	if raiz == null:
		return config
	var tema := raiz.theme
	if tema == null:
		tema = Theme.new()
	tema.default_font_size = int(config.get("fonte_base", 16))
	tema.set_color("font_color", "Label", config.get("cor_texto", Color.WHITE))
	tema.set_color("font_color", "Button", config.get("cor_texto", Color.WHITE))
	tema.set_color("font_color", "LineEdit", config.get("cor_texto", Color.WHITE))
	raiz.theme = tema
	return config


static func cor_raridade_acessivel(raridade: String, personagem: Dictionary) -> Color:
	normalizar_personagem(personagem)
	var acess: Dictionary = personagem["configuracoes"]["acessibilidade"]
	if not bool(acess.get("modo_daltonico", false)):
		return Color.WHITE
	return CORES_DALTONISMO.get(raridade, Color.WHITE) as Color


# Aplica a escala no tema global do jogo (ThemeDB). É o que faz o HUD
# inteiro crescer/reduzir sem reposicionar cada painel à mão.
static func aplicar_global(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var config := config_visual(personagem, dados)
	ThemeDB.fallback_font_size = int(config.get("fonte_base", 16))
	ThemeDB.fallback_base_scale = float(config.get("escala", 1.0))
	return config
