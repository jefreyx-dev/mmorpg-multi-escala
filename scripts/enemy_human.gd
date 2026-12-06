# Inimigo humanoide do combate por turnos (placeholders de múmia, golem e
# yeti enquanto assets/enemies não existe). Usa o mesmo componente do
# jogador, com a Universal Animation Library e o tingimento por cor.
extends "res://scripts/animated_character.gd"

const Cfg = preload("res://data/game_config.gd")

@export var genero_visual := "Masculino"
@export var escala_visual := 1.0
@export var tom_visual := Color(1.0, 0.55, 0.55)
@export var tingir_visual := true


func _ready() -> void:
	if not configurar(genero_visual, escala_visual, tom_visual, tingir_visual):
		push_warning("Inimigo humanoide usando fallback visual: %s" % name)
		_criar_fallback()


func _criar_fallback() -> void:
	var caixa := MeshInstance3D.new()
	var malha := BoxMesh.new()
	malha.size = Vector3(0.8, 1.7, 0.5)
	caixa.mesh = malha
	caixa.position.y = 0.85
	caixa.material_override = Cfg.criar_material(tom_visual)
	add_child(caixa)
