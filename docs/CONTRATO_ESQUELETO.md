# Contrato do esqueleto dos personagens

Fonte: rig Quaternius Universal Base Characters + Universal Animation Library
(UAL1_Standard). Todos os corpos do jogo usam este esqueleto, na mesma ordem,
para as animações tocarem sem retarget.

Arquivo de máquina: `data/contrato_esqueleto.json`.

## 1. Regras

- 65 ossos, com os nomes exatamente como abaixo.
- A ordem dos 65 é a do GLB original. Reexportações no Blender podem
  reordenar os ossos; isso é aceitável porque o Godot referencia cada osso
  pelo nome (`Armature/Skeleton3D:nome`), não pelo índice.
- `root` na origem; personagem em pé; frente para +Z no GLB (o código gira
  `PI` para a convenção -Z do projeto).
- 1 unidade = 1 metro. Altura de referência: 1,75-1,95 m.
- Não renomear, reordenar, remover ou fundir ossos.
- Ossos extras (cauda, asas, nadadeiras) só como folhas, com animação
  procedimental no Godot; não alteram a ordem dos 65 originais.
- Sockets de arma/capa/quiver são `BoneAttachment3D` no Godot, não ossos.

## 2. Ossos

### Raiz e tronco

| # | Osso |
|---:|---|
| 0 | `root` |
| 1 | `pelvis` |
| 2 | `spine_01` |
| 3 | `spine_02` |
| 4 | `spine_03` |
| 5 | `neck_01` |
| 6 | `Head` |

### Braço esquerdo

`clavicle_l`, `upperarm_l`, `lowerarm_l`, `hand_l`, `index_01_l`, `index_02_l`,
`index_03_l`, `index_04_leaf_l`, `middle_01_l`, `middle_02_l`, `middle_03_l`,
`middle_04_leaf_l`, `pinky_01_l`, `pinky_02_l`, `pinky_03_l`,
`pinky_04_leaf_l`, `ring_01_l`, `ring_02_l`, `ring_03_l`, `ring_04_leaf_l`,
`thumb_01_l`, `thumb_02_l`, `thumb_03_l`, `thumb_04_leaf_l`.

### Braço direito

Os mesmos nomes com sufixo `_r`: `clavicle_r`, `upperarm_r`, `lowerarm_r`,
`hand_r`, `index_*_r`, `middle_*_r`, `pinky_*_r`, `ring_*_r`, `thumb_*_r`.

### Pernas

| Lado | Ossos |
|---|---|
| Esquerdo | `thigh_l`, `calf_l`, `foot_l`, `ball_l`, `ball_leaf_l` |
| Direito | `thigh_r`, `calf_r`, `foot_r`, `ball_r`, `ball_leaf_r` |

## 3. Sockets

| Socket | Osso pai | Uso |
|---|---|---|
| `socket_mao_d` | `hand_r` | arma principal |
| `socket_mao_e` | `hand_l` | escudo/off-hand |
| `socket_costas` | `spine_03` | arco, cajado, capa |
| `socket_cintura` | `pelvis` | bolsa, machado |
| `socket_cabeca` | `Head` | elmo, chapéu |
| `socket_peito` | `spine_02` | amuleto, insígnia |

Offsets por raça ficam em `data/sockets.json` (a ser criado na Fase 3).

## 4. Animações da UAL

43 clipes, incluindo:

- Locomoção: `Idle_Loop`, `Walk_Loop`, `Sprint_Loop`, `Jog_Fwd_Loop`,
  `Crouch_Idle_Loop`, `Crouch_Fwd_Loop`, `Jump_Start`, `Jump_Loop`,
  `Jump_Land`, `Roll`, `Swim_Idle_Loop`, `Swim_Fwd_Loop`.
- Combate: `Sword_Idle`, `Sword_Attack`, `Punch_Jab`, `Punch_Cross`,
  `Hit_Chest`, `Hit_Head`, `Death01`.
- Magia: `Spell_Simple_Enter`, `Spell_Simple_Idle_Loop`,
  `Spell_Simple_Exit`, `Spell_Simple_Shoot`.
- Interação: `Interact`, `PickUp_Table`, `Sitting_*`, `Idle_Talking_Loop`,
  `Idle_Torch_Loop`, `Dance_Loop`, `Push_Loop`, `Fixing_Kneeling`,
  `Driving_Loop`, `Pistol_*`, `A_TPose`.

O importador do Godot remove o sufixo `_Loop`, então no jogo os clipes
aparecem como `Idle`, `Walk`, `Sprint`, `Crouch_Idle`, etc.

## 5. Verificação

```
python tools/validar_personagens.py
godot --headless --path . --script res://tests/teste_personagens_rig.gd
```

O primeiro confere o contrato nos GLBs; o segundo confere o mesmo contrato
já importado no Godot, além do estilo e da UAL.
