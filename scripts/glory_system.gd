# Glória — moeda premium (Marco 20B).
# Ainda não é vendida por dinheiro real: o campo existe no save e no HUD
# para o sistema futuro de loja premium. O ouro comum continua separado.
extends RefCounted

const GLORIA_INICIAL := 0


static func normalizar_personagem(personagem: Dictionary) -> void:
	if personagem.is_empty():
		return
	var valor: Variant = personagem.get("gloria", null)
	if not (valor is int or valor is float):
		personagem["gloria"] = GLORIA_INICIAL
	else:
		personagem["gloria"] = maxi(0, int(valor))


static func gloria(personagem: Dictionary) -> int:
	normalizar_personagem(personagem)
	return int(personagem.get("gloria", 0))


static func adicionar(personagem: Dictionary, quantidade: int) -> int:
	normalizar_personagem(personagem)
	personagem["gloria"] = gloria(personagem) + maxi(0, quantidade)
	return int(personagem["gloria"])


static func gastar(personagem: Dictionary, quantidade: int) -> bool:
	normalizar_personagem(personagem)
	var custo := maxi(0, quantidade)
	if gloria(personagem) < custo:
		return false
	personagem["gloria"] = gloria(personagem) - custo
	return true


static func texto(personagem: Dictionary) -> String:
	return "Glória: %d" % gloria(personagem)
