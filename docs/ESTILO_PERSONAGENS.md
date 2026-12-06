# Estilo dos personagens - referencia cartoon

Este documento traduz a referencia visual enviada para regras de producao.
A referencia mostra criaturas redondas tipo gema/slime, com:

- cores muito saturadas, em pares ou trios por personagem;
- contorno escuro e grosso, quase preto, com tom vinho/indigo;
- sombreamento em 3-4 bandas largas, com a sombra puxada para azul/roxo;
- brilho quente e pontual, tipo rim light, separando a silhueta do fundo;
- formas simples e facetadas, sem textura realista.

## 1. Regras para os humanoides

1. **Silhueta primeiro.** A leitura a 16-70 m vem da forma, nao do detalhe.
   Cada raca precisa de uma silhueta propria (barba do anao, orelhas do elfo,
   presas do orc, cauda do lagarto, asas da fada).
2. **Cor saturada.** O albedo entra com saturacao ~1.15-1.35. Pele, cabelo e
   roupa devem ter contraste de matiz, nao so de valor.
3. **Sombra colorida.** A banda escura nao e preta: ela puxa para roxo/azul
   (`cor_sombra` por raca). Isso e o que da o "colorido" da referencia.
4. **Brilho quente.** O rim light e creme/dourado e forte o bastante para
   separar o personagem do cenario.
5. **Contorno escuro.** Largura 0.022-0.03 no modelo; cor `#1a1020`.
6. **Poucos materiais.** Corpo, olhos e cabelo. Nada de material realista.
7. **Textura so como pintura base.** Normal/roughness nao entram no cel.

## 2. Paleta por raca

As cores abaixo sao a base; a textura original do Quaternius continua
multiplicando o albedo. Use `PersonagemEstilo.cor_raca(raca_id)`.

| Raca | Pele | Sombra | Rim | Roupa/detalhe |
|---|---|---|---|---|
| humanos | `#f2b48c` | `#6b4a7a` | `#ffe2b0` | `#3b6fd4` |
| orcs | `#6fae4a` | `#2e5a3a` | `#f2c14e` | `#b84a3a` |
| elfos | `#e8c9a8` | `#5a4a8a` | `#d8f0ff` | `#4aa8a0` |
| druidas | `#c99a6b` | `#3a4a5a` | `#d8e8a8` | `#5a7a3a` |
| magos | `#d9b08c` | `#3a2a6a` | `#e8d8ff` | `#6a4ac0` |
| anoes | `#d98a5a` | `#5a3a2a` | `#ffd28a` | `#8a5a2b` |
| sereias | `#7fd8d8` | `#1a5a7a` | `#d8ffff` | `#1fa8b8` |
| fadas | `#f2c9e8` | `#6a3a8a` | `#fff2a8` | `#b86ae8` |
| povo_lagarto | `#8ab84a` | `#2e5a3a` | `#f2e6a8` | `#e87a3a` |

## 3. Material

- Shader: `shaders/cel_personagem.gdshader`.
- Contorno: `shaders/cel_outline.gdshader` como `next_pass`.
- Textura: base color original, 1024x1024 (heroi) ou 512x512 (NPC).
- `bandas = 3` ou `4`; `suavidade = 0.18`.
- `forca_sombra = 0.35`, `forca_rim = 0.35`, `saturacao = 1.2`.
- Nada de `StandardMaterial3D` em personagem do mundo.

## 4. O que evitar

- Contorno preto puro e fino demais (some a distancia).
- Sombra cinza/preta (mata a paleta da referencia).
- Texturas realistas de pele/tecido com ruido fino.
- Mais de 4 bandas de luz (vira gradiente suave, perde o cartoon).
- Mesma silhueta para racas diferentes (elfo e humano identicos, etc.).

## 5. Validacao visual

O teste `tests/teste_personagens_rig.gd` confere o contrato tecnico.
A cena `tests/preview_personagens.tscn` mostra os 6 corpos existentes com
troca de raca/genero e de animacao para revisao lado a lado.
