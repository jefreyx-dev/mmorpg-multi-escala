# Masmorra Infinita — guia de integração

Sistema pronto para colar no projeto `mmorpg-multi-escala` (Godot 4.7).
Estilo Diablo 1: andares procedurais que descem sem fim, monstros mais
fortes a cada andar, elites, chefe a cada 5 andares e saque por raridade.

> Não testado rodando no Godot. Os arquivos foram escritos seguindo o
> código atual do repositório (lido em 2026-12-04) e verificados por
> leitura, checagem de sintaxe (parênteses/colchetes, indentação por tabs)
> e simulação em Python da lógica de geração e escala. Depois de
> extrair o zip, abra o projeto no editor e rode o checklist do passo 7.

## O que é (referências a Diablo 1)

| Ideia de Diablo 1 | Como ficou aqui |
| --- | --- |
| Andares procedurais, salas ligadas por corredores | `gerar_andar()`: 4–8 salas em grade, corredores em L entre elas, nunca o corredor fixo da cripta |
| Descer sem fim | Escada na sala final: andar + 1, novo layout, sem limite de andar |
| Mesmo andar = mesmo mapa ao voltar | Seed = hash(nome + raça) + andar × 7919; voltar ao andar gera o mesmo layout, monstros e baú |
| Monstros mais fortes descendo | Vida × (1 + 0,18/andar), dano × (1 + 0,12/andar), XP × (1 + 0,15/andar); nível exibido +1 a cada 2 andares |
| Monstros novos mais fundo | Pool de `mobs.json` liberado por nível: teto = nível do jogador + andar |
| Elites | A partir do andar 2, 15% por sala; sempre ao menos 1 elite por andar; +50% vida/dano, +100% XP |
| Chefe a cada 5 andares | Andar 5, 10, 15…: chefe na sala final, escala visual 2,2 (igual ao guardião da cripta), vida ×2, dano ×1,5, XP ×4, saque raro garantido |
| Saque por raridade | Baú do fim do andar + saque de monstro, com Raro+ cada vez mais provável fundo abaixo |

## Arquivos novos

| Arquivo | O que faz |
| --- | --- |
| `scripts/infinite_dungeon.gd` | Regras, sem cena e sem UI: geração do andar por seed, escala, elites, chefe, saque. `RefCounted`, funções `static`, como `profession_system.gd` / `planet_generator.gd`. |
| `scripts/infinite_dungeon_scene.gd` | Cena de um andar: constrói salas/corredores/piso/paredes/tochas/colunas, monstros (`world_mob.gd`), baú, escada e portal de saída; `E` para lutar/abrir/descer/sair; HUD em pt-BR. `extends Node3D`, mesmo padrão de `dungeon.gd`. |
| `scenes/InfiniteDungeon.tscn` | Cena mínima (2 passos), igual a `Dungeon.tscn` / `Combat.tscn`: só aponta para `infinite_dungeon_scene.gd`. |

## Arquivos alterados

| Arquivo | O que mudou |
| --- | --- |
| `scripts/dungeon.gd` | Só a entrada: segundo portal (roxo, "MASMORRA INFINITA") ao lado do portal de saída da cripta, na entrada. `E` perto dele entra na masmorra infinita no andar salvo (1 na primeira vez). Guardião, baú e portal da cripta continuam iguais — nada foi removido. |
| `scripts/combat.gd` | Só o destino da derrota: `config_encontro` agora aceita a chave opcional `"cena_derrota"`. Depois de uma derrota, o botão "Voltar ao mundo" leva para `cena_derrota` quando ela existe; sem ela, tudo continua como antes (vitória e derrota voltam para `cena_retorno`, e desistir no meio da luta também). |

O Godot cria os arquivos `.uid` desses scripts sozinho na primeira abertura
do projeto. Não crie `.uid` à mão.

## Entrada

1. No mundo, aperte `N` (como antes) para ir à cripta (`Dungeon.tscn`).
2. Na entrada da cripta, à direita do portal de saída (teal), está o
   portal roxo "MASMORRA INFINITA". Aproxime-se e aperte `E`.
3. Você nasce na sala de entrada do andar salvo em
   `personagem["masmorra_infinita"]["andar_atual"]` (1 na primeira vez).

Não há entrada direta pelo mundo (`Main.tscn` não foi tocado): a masmorra
infinita é um desafio à parte, alcançado pela cripta — de propósito, para
não mexer no mapa da Fase 1.

## Como funciona o andar

- **Layout** — 4 salas no andar 1, +1 a cada 2 andares, até 8. A sala 1 é
  sempre a entrada (origem); as outras nascem ao lado de uma sala existente
  numa das 4 direções, a 20–24 m, sem se sobrepor (distância mínima 20 m =
  soma das meias-larguras máximas). Cada sala nova liga-se à sala-mãe por
  um corredor em L de 3 m de largura. As paredes deixam um vão de 3 m
  exatamente onde o corredor sai/entra — o vão é calculado pelo trecho do
  corredor encostado na sala, não pelo delta total (usar o delta total
  errava o lado da sala de destino e trancava o jogador).
- **Monstros** — 1–2 por sala normal; a entrada não tem monstro; a sala
  final tem 1 monstro guardando o baú, ou o chefe (andar de chefe).
  Cada monstro é um `WorldMob` (mesmo visual de `world_mob.gd`, com a cor
  e o formato de `mobs.json`), com `E` para lutar via `Combat.tscn`
  (`tipo = "masmorra"`, `id = "masmorra_infinita:<andar>:mob:<indice>"`,
  `cena_retorno = InfiniteDungeon.tscn`).
- **Baú** — no meio da borda sul da sala final. `E` abre uma vez por
  andar: 1 item sorteado (+ XP do baú) ou 2 itens no andar de chefe, e
  marca `progresso_masmorra["masmorra_infinita:<andar>:bau"] = true`.
  Voltar ao andar não reabre o baú.
- **Escada** — no canto noroeste da sala final. `E` desce: andar + 1,
  `maior_andar` atualizado, cena recarregada com o novo andar. Dá para
  descer com monstros vivos (Diablo deixa), mas no andar de chefe o HUD
  avisa que descer deixa o saque do chefe para trás.
- **Portal de saída** — na sala de entrada, igual ao da cripta. `E`
  volta ao mundo (`Main.tscn`) e o andar atual fica guardado: dá para
  voltar depois pelo portal da cripta e continuar de onde parou.
- **Saque de monstro** — `combat.gd` marca o monstro como derrotado em
  `progresso_masmorra`, mas não entrega item. Ao voltar ao andar, a cena
  entrega o saque de cada monstro derrotado ainda não pago (lista
  `masmorra_infinita["saques_entregues"]`). O sorteio usa a seed do id do
  encontro, então revisitar o andar não muda o saque nem paga duas vezes.

## Regra da derrota (importante)

Derrota na masmorra infinita **não tem penalidade de progresso**: o
jogador volta ao mundo (`Main.tscn`) **no andar em que entrou** — o
`andar_atual` não muda e o `maior_andar` não é zerado. Só o andar
corrente é perdido como posição (não há "morrer no andar 7 e voltar ao
andar 7 morto": volta-se ao mundo e reentra-se no andar 7 pelo portal).

Implementação: `config_encontro()` define `"cena_derrota": Main.tscn` e
`combat.gd` usa essa cena só quando o combate terminou em derrota. Isso
é diferente do treino (`combat.gd` já dizia "derrota sem penalidade") só
no destino: aqui a derrota tira o jogador da masmorra, em vez de
devolvê-lo ao andar.

## Save (`personagem["masmorra_infinita"]`)

```json
{
  "andar_atual": 7,
  "maior_andar": 10,
  "seed_base": 123456789,
  "saques_entregues": ["masmorra_infinita:7:mob:0"]
}
```

- `seed_base` = `hash(nome + "|" + raca_id)`. Sem `id` no save do
  personagem, a identidade é o nome + raça; dois personagens com o mesmo
  nome e a mesma raça partilham a mesma masmorra.
- `progresso_masmorra` continua guardando os monstros derrotados e o
  baú, com as chaves `masmorra_infinita:<andar>:mob:<indice>`,
  `masmorra_infinita:<andar>:chefe` e `masmorra_infinita:<andar>:bau`.

## Tabela de escala (simulação, jogador nível 5, mob base Javali 70/13/45)

| Andar | Salas | Pool (mobs) | Javali vida/dano/XP | Elite vida/dano/XP | Chefe (andar % 5 == 0) |
| --- | --- | --- | --- | --- | --- |
| 1 | 4 | 3 (até nv. 6) | 70 / 13 / 45 | — (só do andar 2) | — |
| 5 | 6 | 7 (até nv. 10) | 120 / 19 / 72 | 181 / 29 / 144 | Múmia Errante 654 / 71 / 928 |
| 10 | 8 | 9 (todos) | 183 / 27 / 106 | 275 / 41 / 211 | Yeti 1677 / 140 / 2303 |
| 20 | 8 | 9 (todos) | 309 / 43 / 173 | 464 / 64 / 346 | Yeti 2829 / 221 / 3773 |

- XP do baú: 75 (andar 1), 175 (5), 300 (10), 550 (20) — fórmula `50 + 25 × andar`.
- Monstros por andar: ~6 (andar 1), ~7 (5), ~10–11 (10 e 20), mais o chefe
  nos andares múltiplos de 5.
- Chance de um item sorteado ser Raro ou melhor: 13% (andar 1), 27% (5),
  41% (10), 57% (20). Pesos do sorteio: Comum 50, Normal 30,
  Raro 10 + 2×andar, Superior (5 + andar, só do 5), Lendário (andar, só do
  10), Supremo (andar/2, só do 20). Itens Ferramenta e Único nunca caem
  no saque aleatório; itens com `exclusivo_raca` de outra raça também não.
- Chance de saque de monstro: 20% + 1% por andar (+25% se elite, 100% se
  chefe).

## Passo 7 — Como testar no Godot

1. Abra o projeto no Godot 4.7 e rode a cena `Main.tscn` (crie um
   personagem antes, se o save estiver vazio).
2. Aperte `N` para ir à cripta. Confira que o guardião, o baú e o portal
   de saída continuam lá — e que há um segundo portal roxo à direita,
   com o letreiro "MASMORRA INFINITA".
3. Aperte `E` no portal roxo. Confira o HUD: "Masmorra Infinita —
   Andar 1", "Monstros restantes: X / Y", e as instruções
   (WASD/click, E interagir, roda zoom).
4. Ande pelas salas: confira que os corredores ligam as salas e que as
   paredes têm vão onde o corredor passa (não deve haver parede
   bloqueando um corredor, nem sala sem saída).
5. Lute com um monstro (`E` perto dele): o combate abre com o nome, a
   vida e o dano escalados do andar 1. Vença e volte: o monstro some do
   andar e a mensagem de saque aparece (quando houver saque).
6. Abra o baú da sala final (`E`): confira XP + item no inventário (`I`
   não abre aqui — confira depois, no mundo) e que o baú não reabre ao
   voltar ao andar.
7. Desça pela escada (`E`): confira que o HUD passa para "Andar 2" e que
   o layout mudou. Saia pelo portal e reentre pelo portal roxo:
   confira que volta ao andar 2, com o mesmo layout (mesma seed).
8. **Chefe:** desça até o andar 5 (ou edite o save e ponha
   `masmorra_infinita.andar_atual = 5`). Confira o aviso vermelho
   "ATENCAO — ANDAR DE CHEFE", o chefe grande na sala final (escala 2,2)
   e o baú com 2 itens ao derrotá-lo.
9. **Derrota:** perca um combate no andar. Confira que o botão "Voltar
   ao mundo" leva ao mundo (não ao andar) e que, reentrando pelo portal
   roxo, o andar continua o mesmo de antes (o progresso não foi zerado).
10. **Elite:** no andar 2+, confira que há ao menos 1 monstro "(Elite)",
    maior (escala ×1,25) e com mais vida/dano.

## Valores para ajustar

Tudo em `scripts/infinite_dungeon.gd` (constantes no topo):

| O que muda | Constante | Valor atual |
| --- | --- | --- |
| Vida por andar | `VIDA_POR_ANDAR` | +18% / andar |
| Dano por andar | `DANO_POR_ANDAR` | +12% / andar |
| XP por andar | `XP_POR_ANDAR` | +15% / andar |
| Nível exibido | `ANDARES_POR_NIVEL_EXTRA` | +1 a cada 2 andares |
| Elite (a partir de) | `ANDAR_MINIMO_ELITE` | andar 2 |
| Elite por sala | `CHANCE_ELITE_POR_SALA` | 15% |
| Elite vida/dano/XP | `MULT_VIDA_ELITE` etc. | ×1,5 / ×1,5 / ×2 |
| Chefe (intervalo) | `INTERVALO_CHEFE` | a cada 5 |
| Chefe vida/dano/XP | `MULT_VIDA_CHEFE` etc. | ×2 / ×1,5 / ×4 |
| Chefe escala visual | `ESCALA_CHEFE` | 2,2 |
| Salas | `SALAS_BASE` / `SALAS_MAXIMAS` | 4 → 8 |
| Saque de monstro | `CHANCE_SAQUE_MOB_BASE` | 20% + 1%/andar |
| XP do baú | em `_gerar_bau()` | 50 + 25 × andar |

## Limites conhecidos

- **Não testado rodando no Godot** (sem binário aqui). A verificação foi
  por leitura, checagem de sintaxe e simulação em Python da geração e da
  escala — o primeiro teste de verdade é o passo 7 acima.
- **Balanceamento não validado em jogo.** Os números do chefe no andar
  10+ são altos (Yeti com 1677 de vida no andar 10, 2829 no 20): é o
  comportamento esperado de Diablo, mas o dano do jogador também cresce
  com nível/equipamento, e só o teste em jogo dirá se está justo. Se o
  chefe estiver impossível, baixe `MULT_VIDA_CHEFE` (2,0) ou
  `VIDA_POR_ANDAR` (0,18); se estiver fácil, suba-os.
- **O andar é gerado de novo a cada entrada na cena**, a partir da seed —
  barato (só dicionários e RNG), mas monstros derrotados dependem de
  `progresso_masmorra` para sumir; se o save for apagado, o andar "reseta".
- **Sem minimapa.** A orientação é por tochas, colunas e pelo letreiro
  da escada. Um mapa do andar é um passo futuro, não incluído aqui.
- **Sem respawn dentro do andar.** Monstro derrotado some até o save ser
  apagado; revisitar o andar não traz monstros novos (só um andar novo,
  descendo, tem monstros novos). É a regra de Diablo 1 para o andar
  limpo, não um bug.
- **O pool de mobs é só `mobs.json`.** Quando houver mobs novos no jogo,
  eles entram no pool sozinhos, pelo nível — nenhum código precisa mudar.
- **A seed usa nome + raça.** Renomear o personagem (se isso existir um
  dia) mudaria a masmorra dele. Trocar `seed_base()` para usar um id
  estável do personagem resolve, quando houver um.
- **Sem ouro.** O jogo ainda não tem moeda, então o saque é só item + XP;
  nada de ouro foi inventado aqui.
