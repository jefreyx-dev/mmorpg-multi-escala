# Mana — Prece aos Deuses — integração (Opção B)

Marco 17. Implementa a Opção B do `MANA_PRECE_DESIGN.md`: **1 santuário na
Floresta Sombria, 1 deusa, 1 bênção base + rara e devoção 1–5**. O fluxo é o
mesmo da pesca: ponto no mundo, câmera de interação, painel e minigame.

## Como jogar

1. Vá até a Floresta Sombria. O santuário é uma pedra com um cristal verde
   flutuante e um anel de runas no chão.
2. Chegue perto e aperte **E**. O personagem ajoelha **de frente para o
   altar** e a câmera fica do lado da deusa, olhando para o personagem.
3. Escolha uma oferenda no painel. Só itens de mana são aceitos.
4. Aperte e **segure E (ou Espaço)**. A bolinha sobe e desce; **solte no
   verde** para concluir a prece.
5. A bênção vale até o fim do próximo combate ou 5 minutos, o que vier
   primeiro. O HUD mostra o tempo restante.

## Oferendas

| Item | Tier | Canalização |
|---|---|---|
| `cristal_mana_pequeno` | fraca | mais lenta, verde largo |
| `mana_concentrada` | média | intermediária |
| `fragmento_arcano` | forte | mais rápida, verde estreito |
| `nucleo_arcano` / `estrela_de_mana` | rara | exige devoção 5 |

Cada prece bem-sucedida soma **+1 de devoção** (máximo 5). A oferenda é
consumida mesmo quando a canalização falha.

## Bênçãos e maldição

- **Bênção base:** +30% de mana máxima no próximo combate.
- **Bênção rara (devoção 5):** revive 1×/dia com metade da mana. O dia é
  contado em 24 horas reais (`bencao_usada_em`).
- **Maldição:** oferenda imprópria (item que não é de mana) dá −20% de mana
  máxima por 5 minutos. Oferenda rara antes da devoção 5 é recusada sem
  consumir o item.

## Arquivos

- `scripts/prayer_system.gd` — regras puras: oferta, devoção, bênção,
  maldição, expiração e revive.
- `scripts/sanctuary.gd` — altar `StaticBody3D` no mundo, no padrão de
  `fishing_spot.gd` / `city.gd`.
- `scripts/prayer_channel_bar.gd` — barra de canalização (segurar/soltar).
- `scripts/main.gd` — criação do santuário na Floresta, painel, prioridade
  do `E` (mob > pesca > cidade > prece > coleta), HUD e save.
- `scripts/camera_rig.gd` — zoom frontal da prece.
- `scripts/player.gd` — ajoelhar/levantar.
- `scripts/combat.gd` — +30% de mana máxima, −20% da maldição, fim da bênção
  no combate e revive raro.
- `tests/teste_marco17_prece.gd` — 61 verificações do marco.

## Checklist de teste no editor

1. Ache o santuário na Floresta Sombria e confira o brilho verde.
2. Aperte `E` e veja o personagem ajoelhado de frente para o altar.
3. Ofereça um cristal e solte a barra no verde.
4. Abra um combate com `B` e confira a mana máxima +30%.
5. Termine o combate e confira que a bênção sumiu.
6. Ofereça uma poção e confira a maldição −20% por 5 min.
7. Suba a devoção até 5, ofereça um núcleo arcano e teste o revive.
8. Feche e reabra o jogo: devoção, bênção, maldição e `bencao_usada_em`
   devem continuar no save.
