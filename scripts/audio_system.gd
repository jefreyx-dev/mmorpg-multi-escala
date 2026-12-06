# Marco 71: áudio e música adaptativa.
# A seleção de faixas, camadas, volumes e efeitos é data-driven. O sistema
# também configura os buses do Godot quando eles existem, mas funciona
# headless e não depende de arquivos de áudio de terceiros.
extends RefCounted

const ARQUIVO := "res://data/audio.json"
const CANAIS := ["Master", "Musica", "Efeitos", "Ambiente", "Interface"]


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


static func _limites(dados: Dictionary) -> Dictionary:
	return dados.get("limites", {}) if dados.get("limites") is Dictionary else {}


static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if dados.is_empty():
		dados = carregar_dados()
	var audio: Dictionary = personagem.get("audio", {}) if personagem.get("audio") is Dictionary else {}
	var canais: Dictionary = audio.get("canais", {}) if audio.get("canais") is Dictionary else {}
	for canal in dados.get("canais", {}):
		if not canais.has(canal):
			canais[canal] = _numero(dados["canais"][canal])
	audio["canais"] = canais
	audio["mudo"] = bool(audio.get("mudo", false))
	audio["faixa"] = str(audio.get("faixa", "mundo_campo"))
	audio["intensidade"] = clampf(_numero(audio.get("intensidade", 0.0)), 0.0, 1.0)
	audio["sfx"] = audio.get("sfx", {}) if audio.get("sfx") is Dictionary else {}
	audio["historico"] = audio.get("historico", []) if audio.get("historico") is Array else []
	personagem["audio"] = audio


static func faixa_para_estado(fase: String, bioma: String = "", em_combate: bool = false) -> String:
	if em_combate:
		return "combate"
	match fase:
		"cosmos", "refugio", "observatorio":
			return "refugio" if fase == "refugio" else "cosmos"
		"reino", "rts":
			return "reino"
		"masmorra", "masmorra_infinita":
			return "masmorra"
	var faixa := "mundo_%s" % bioma
	var dados := carregar_dados()
	if dados.get("faixas", {}).has(faixa):
		return faixa
	return "mundo_campo"


static func faixa(personagem: Dictionary) -> String:
	normalizar_personagem(personagem)
	return str(personagem["audio"].get("faixa", "mundo_campo"))


static func camadas_ativas(personagem: Dictionary, dados: Dictionary = {}) -> Array:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var faixa_id := faixa(personagem)
	var modelo: Dictionary = dados.get("faixas", {}).get(faixa_id, {}) if dados.get("faixas", {}).get(faixa_id) is Dictionary else {}
	var camadas: Array = modelo.get("camadas", ["base"]) if modelo.get("camadas") is Array else ["base"]
	var intensidade := _numero(personagem["audio"].get("intensidade", 0.0))
	var ativas: Array = ["base"]
	if camadas.size() > 1 and intensidade >= 0.4:
		ativas.append(camadas[1])
	if camadas.size() > 2 and intensidade >= 0.75:
		ativas.append(camadas[2])
	return ativas


static func atualizar_ambiente(personagem: Dictionary, fase: String, bioma: String,
		em_combate: bool, perigo: float = 0.0, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var audio: Dictionary = personagem["audio"]
	var nova := faixa_para_estado(fase, bioma, em_combate)
	var mudou := str(audio.get("faixa", "")) != nova
	audio["faixa"] = nova
	var alvo := 1.0 if em_combate else clampf(perigo, 0.0, 1.0)
	audio["intensidade"] = maxf(_numero(audio.get("intensidade", 0.0)), alvo)
	if em_combate:
		audio["intensidade"] = 1.0
	personagem["audio"] = audio
	if mudou:
		var historico: Array = audio.get("historico", [])
		historico.push_front({"faixa": nova, "em": Time.get_unix_time_from_system()})
		while historico.size() > 20:
			historico.pop_back()
		audio["historico"] = historico
	return {
		"faixa": nova, "mudou": mudou, "intensidade": audio["intensidade"],
		"camadas": camadas_ativas(personagem, dados),
		"nome": str(dados.get("faixas", {}).get(nova, {}).get("nome", nova)),
	}


static func ajustar_canal(personagem: Dictionary, canal: String, delta: float,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var audio: Dictionary = personagem["audio"]
	var canais: Dictionary = audio["canais"]
	if not canais.has(canal):
		return {"ok": false, "texto": "Canal de áudio desconhecido."}
	var limites := _limites(dados)
	var valor := clampf(
		_numero(canais.get(canal, 0.0)) + delta,
		_numero(limites.get("volume_min", -40.0)),
		_numero(limites.get("volume_max", 6.0))
	)
	canais[canal] = valor
	audio["canais"] = canais
	personagem["audio"] = audio
	aplicar_buses(personagem, dados)
	return {"ok": true, "canal": canal, "volume": valor, "texto": "Volume de %s: %d dB." % [canal, roundi(valor)]}


static func definir_volume(personagem: Dictionary, canal: String, valor: float,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var atual := _numero(personagem["audio"]["canais"].get(canal, 0.0))
	return ajustar_canal(personagem, canal, valor - atual, dados)


static func alternar_mudo(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var audio: Dictionary = personagem["audio"]
	audio["mudo"] = not bool(audio.get("mudo", false))
	personagem["audio"] = audio
	aplicar_buses(personagem, dados)
	return {"ok": true, "mudo": audio["mudo"], "texto": "Áudio silenciado." if audio["mudo"] else "Áudio reativado."}


static func aplicar_buses(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var audio: Dictionary = personagem["audio"]
	var mudo := bool(audio.get("mudo", false))
	var canais: Dictionary = audio["canais"]
	for canal in CANAIS:
		var indice := AudioServer.get_bus_index(canal)
		if indice < 0:
			AudioServer.add_bus()
			indice = AudioServer.bus_count - 1
			AudioServer.set_bus_name(indice, canal)
			if canal != "Master":
				AudioServer.set_bus_send(indice, "Master")
		AudioServer.set_bus_volume_db(indice, _numero(canais.get(canal, 0.0)))
		AudioServer.set_bus_mute(indice, mudo)


static func registrar_sfx(personagem: Dictionary, tipo: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var modelo: Dictionary = dados.get("sfx", {}).get(tipo, {}) if dados.get("sfx", {}).get(tipo) is Dictionary else {}
	if modelo.is_empty():
		return {"ok": false, "texto": "Efeito desconhecido."}
	var audio: Dictionary = personagem["audio"]
	var contadores: Dictionary = audio.get("sfx", {})
	contadores[tipo] = int(contadores.get(tipo, 0)) + 1
	audio["sfx"] = contadores
	personagem["audio"] = audio
	return {
		"ok": true, "tipo": tipo, "canal": str(modelo.get("canal", "Efeitos")),
		"volume": _numero(modelo.get("volume", 0.0)),
		"descricao": str(modelo.get("descricao", "")),
	}


static func texto_status(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var audio: Dictionary = personagem["audio"]
	var modelo: Dictionary = dados.get("faixas", {}).get(audio.get("faixa", ""), {})
	return "Faixa: %s | Intensidade: %d%% | Camadas: %s | Mudo: %s" % [
		str(modelo.get("nome", audio.get("faixa", ""))),
		roundi(_numero(audio.get("intensidade", 0.0)) * 100.0),
		", ".join(camadas_ativas(personagem, dados)),
		"sim" if bool(audio.get("mudo", false)) else "não",
	]
