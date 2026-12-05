# Mana — Prece aos Deuses (rascunho para escolha, não enviado ao repo)

Data: 2026-12-04. Origem: Jeferson pediu ideias para aprofundar a mana como
prece aos deuses (2026-12-04T20:42 UTC). A pesca já foi integrada e enviada
(commit 325668137bbc6507782dfd0af3e372a31096a0ad); este é o próximo sistema,
no mesmo esquema: Kaiju cria, integra e envia; Jeferson só testa depois.

## O que já existe (verificado no repo local, espelho da main)

- Profissão `extracao_mana` (`data/profissoes.json`): coletável, sem
  ferramenta, recarga 24 s. Materiais: `cristal_mana_pequeno`,
  `mana_concentrada`, `fragmento_arcano`. Achados raros: `nucleo_arcano`,
  `estrela_de_mana`. Magos: principal alquimia, secundária extração de mana.
- Áreas reais (`data/areas.json`): Campos do Vale (0, 0, nv 1–4),
  Floresta Sombria (0, −90, nv 4–8), Deserto Escaldante (95, 0, nv 6–10),
  Pântano Nebuloso (−100, 75, nv 6–10), Montanhas Geladas (−95, −95, nv 10–15).
- Mana máxima (`scripts/character_progression.gd:93`):
  `20 + inteligência×6 + sabedoria×4 + nível×2`.
- Regen de mana só existe em combate (`scripts/combat.gd:18,435-437`):
  6% da mana máxima por turno, mínimo 2. Não há regen fora de combate.
- Não existe no jogo, hoje: nenhum deus, santuário, altar, prece, devoção
  ou bênção. Os nomes "Deus da Guerra" / "Deus Menor da Magia" aparecem só
  como nomes de habilidades em `trilhas_classes.json`, não como divindades.
  Não há ciclo de dia/noite no código — "1 prece por dia de jogo" ainda
  não tem definição; o desenho abaixo usa recarga em minutos reais.

## O desenho (igual à pesca, só muda o ritual)

1. **Santuário:** um altar por área, como o `fishing_spot.gd` é um ponto
   na água. Perto, apertar E ajoelha o personagem **de frente para o
   altar** (o oposto da pesca, de costas para a câmera).
2. **Oferenda:** entrega 1 item de mana. Cristal pequeno = prece fraca,
   mana concentrada = média, fragmento arcano = forte; núcleo arcano /
   estrela de mana = oferenda rara, só para bênção rara.
3. **Canalização:** segurar o botão; uma barra sobe e desce. Soltar no
   verde = prece forte. Se um mob bater, a prece quebra (mesma regra
   sugerida na ideia inicial).
4. **Bênção (só vale em combate, onde a mana existe):** dura até o fim
   do combate seguinte ou 5 min, o que vier primeiro.
5. **Devoção 1–5 por deus:** cada prece +1. Nv 5 desbloqueia a bênção rara.
6. **Risco:** rezar com a oferenda errada (ex.: item de fogo — não há
   item de fogo catalogado; a regra precisa ser definida por deus, não
   por elemento do item) ou no altar de um deus rival dá maldição
   temporária: −20% de mana máxima por 5 min. A definir na escolha.

## Os 4 santuários propostos (nomes dos deuses são sugestão nova)

| Santuário | Área / centro | Nv | Deus (sugestão) | Bênção base | Bênção rara (devoção 5) |
|---|---|---|---|---|---|
| Floresta Sombria | (0, −90) | 4–8 | Deusa da Natureza | +30% mana máx. | Reviver 1×/dia com metade da mana |
| Pântano Nebuloso | (−100, 75) | 6–10 | Deus das Águas Paradas | +50% regen de mana/turno | Achado garantido na próxima extração |
| Deserto Escaldante | (95, 0) | 6–10 | Deus do Sol | +20% poder das magias | Dano mágico +20% no próximo combate |
| Montanhas Geladas | (−95, −95) | 10–15 | Deus do Gelo | −20% custo de mana | Congelar 1 inimigo no início do combate |

Falta um santuário inicial: nenhuma das 4 áreas é nv 1–4. Campos do Vale
(0, 0) não tem deus na ideia inicial — decidir se o primeiro santuário
fica lá (acessível no início) ou se a Floresta é o primeiro.

## Escolha — responder só A, B ou C

- **A — Os 4 santuários de uma vez:** a visão completa. Maior trabalho,
  4 deuses, 4 bênçãos + 4 raras, devoção por deus.
- **B — Começar com 1 só (recomendado):** 1 santuário na Floresta
  Sombria, 1 deusa, 1 bênção + devoção 1–5. Mesmo ritmo da pesca
  (Lago do Vale + Pântano depois). Testa rápido, expande depois.
- **C — 1 santuário, oferenda escolhe a bênção:** sem viajar entre áreas;
  o item ofertado define se a bênção é de natureza, gelo, água ou sol.

## Arquivos previstos (espelho da pesca, só após a escolha)

- `scripts/prayer_system.gd` (regras: oferenda, canalização, bênção, devoção)
- `scripts/sanctuary.gd` (o altar no mapa, como `fishing_spot.gd`)
- Integração em `main.gd` + `camera_rig.gd` (zoom de frente para o altar)
  — nada disso foi criado nem enviado ainda.
