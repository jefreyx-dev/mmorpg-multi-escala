# Marco 47: decide o modo de combate por contexto.
# A regra do GDD v4.5 é fixa: masmorra, ascensão, núcleo e arena são turnos;
# mundo aberto é ação em tempo real (hack-and-slash). O sistema é puro para
# que main.gd, dungeon.gd e os testes usem a mesma verdade.
extends RefCounted

const MODO_ACAO := "acao"
const MODO_TURNOS := "turnos"

const CONTEXTOS_TURNOS := [
	"masmorra", "masmorra_infinita", "ascensao", "nucleo", "arena", "treino", "supremo",
]


static func modo_para_contexto(contexto: String) -> String:
	var chave := contexto.strip_edges().to_lower()
	if CONTEXTOS_TURNOS.has(chave):
		return MODO_TURNOS
	return MODO_ACAO


static func e_turnos(contexto: String) -> bool:
	return modo_para_contexto(contexto) == MODO_TURNOS


static func rotulo_modo(contexto: String) -> String:
	return "Turnos" if e_turnos(contexto) else "Ação em tempo real"


static func descricao(contexto: String) -> String:
	if e_turnos(contexto):
		return "Combate tático por turnos: iniciativa, ações e posicionamento."
	return "Combate em tempo real: ataque em arco, perseguição e esquiva."


# A cena de combate por turnos só deve receber encontros que pertencem a ela.
static func deve_abrir_cena_turnos(contexto: String) -> bool:
	return e_turnos(contexto)
