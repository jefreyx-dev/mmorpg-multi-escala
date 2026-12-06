# Relatorio de personagens e rig

Gerado por `tools/validar_personagens.py`.

## Resumo

| Modelo | Tris | Vertices | Ossos | Materiais | Texturas | Altura (m) | Peso (MB) | Status |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| humano Masculino | 14318 | 8483 | 65 | 3 | 7 | 1.82 | 0.05 | OK |
| humano Feminino | 15060 | 8844 | 65 | 3 | 7 | 1.77 | 0.05 | OK |
| elfo Masculino | 13153 | 7955 | 65 | 3 | 8 | 1.90 | 9.92 | OK |
| elfo Feminino | 12990 | 7731 | 65 | 3 | 8 | 1.81 | 10.95 | OK |
| orc Masculino | 12704 | 7738 | 65 | 3 | 7 | 1.85 | 10.71 | OK |
| orc Feminino | 13407 | 8254 | 65 | 3 | 7 | 1.75 | 11.45 | OK |
| UAL | 13744 | 8546 | 65 | 2 | 0 | 1.83 | 7.27 | OK |

## Detalhes

### humano Masculino

- Arquivo: `assets\characters\Superhero_Male_FullBody.gltf`
- Triangulos: 14318
- Vertices: 8483
- Caixa (X, Y, Z): [1.859, 1.82, 0.291]
- Ossos: 65 (contrato OK; ordem OK)
- Malhas skinnadas: Eyebrows, Eyes, SuperHero_Male
- Materiais: 3 | Texturas: 7
- Animacoes: 0
- Peso: 0.05 MB
- Rest pose vs referencia: media 0.01°, maxima 0.04°, translacao maxima 0.0 m, 0 ossos acima de 10°
- Texturas: textura 2048x2048, textura 2048x2048, textura 256x256, textura 256x256, textura 2048x2048, textura 2048x2048, textura 2048x2048

### humano Feminino

- Arquivo: `assets\characters\Superhero_Female_FullBody.gltf`
- Triangulos: 15060
- Vertices: 8844
- Caixa (X, Y, Z): [1.669, 1.775, 0.303]
- Ossos: 65 (contrato OK; ordem OK)
- Malhas skinnadas: Eyebrows, Eyes, Superhero_Female
- Materiais: 3 | Texturas: 7
- Animacoes: 0
- Peso: 0.05 MB
- Rest pose vs referencia: media 2.32°, maxima 13.07°, translacao maxima 0.0647 m, 4 ossos acima de 10°
- Texturas: textura 2048x2048, textura 2048x2048, textura 256x256, textura 256x256, textura 2048x2048, textura 2048x2048, textura 2048x2048

### elfo Masculino

- Arquivo: `assets\characters\characters - fantasy races kit Quaternius\Elf_Male.glb`
- Triangulos: 13153
- Vertices: 7955
- Caixa (X, Y, Z): [1.864, 1.895, 0.375]
- Ossos: 65 (contrato OK; ordem OK)
- Malhas skinnadas: Elf_Male_Body, Elf_Male_Eyes, Elf_Male_Hair, Elf_Male_Horns
- Materiais: 3 | Texturas: 8
- Animacoes: 0
- Peso: 9.92 MB
- Rest pose vs referencia: media 3.66°, maxima 16.85°, translacao maxima 0.0425 m, 7 ossos acima de 10°
- Texturas: T_Elf_Male_Normal 2048x2048, T_Elf_Male_BaseColor_1 2048x2048, T_Elf_Male_Roughness 2048x2048, T_Eye_Normal 256x256, T_Eye_Green 256x256, T_FantasyHair_Normal.png 2048x2048, T_FantasyHair_BaseColor_1.png 2048x2048, T_FantasyHair_Roughness.png 2048x2048

### elfo Feminino

- Arquivo: `assets\characters\characters - fantasy races kit Quaternius\Elf_Female.glb`
- Triangulos: 12990
- Vertices: 7731
- Caixa (X, Y, Z): [1.504, 1.812, 0.296]
- Ossos: 65 (contrato OK; ordem OK)
- Malhas skinnadas: Elf_Female_Body, Elf_Female_Eyes, Elf_Female_Hair, Elf_Male_Horns
- Materiais: 3 | Texturas: 8
- Animacoes: 0
- Peso: 10.95 MB
- Rest pose vs referencia: media 3.99°, maxima 18.92°, translacao maxima 0.0746 m, 6 ossos acima de 10°
- Texturas: T_Elf_Female_Normal 2048x2048, T_Elf_Female_BaseColor_1.png 2048x2048, T_Elf_Female_Roughness.png 2048x2048, T_Eye_Normal.png 256x256, T_Eye_Green 256x256, T_FantasyHair_Normal.png 2048x2048, T_FantasyHair_BaseColor_1.png 2048x2048, T_FantasyHair_Roughness.png 2048x2048

### orc Masculino

- Arquivo: `assets\characters\characters - fantasy races kit Quaternius\Orc_Male.glb`
- Triangulos: 12704
- Vertices: 7738
- Caixa (X, Y, Z): [1.864, 1.848, 0.411]
- Ossos: 65 (contrato OK; ordem OK)
- Malhas skinnadas: Orc_Male_Body, Orc_Male_Eyes, Orc_Male_Hair
- Materiais: 3 | Texturas: 7
- Animacoes: 0
- Peso: 10.71 MB
- Rest pose vs referencia: media 3.66°, maxima 16.85°, translacao maxima 0.0425 m, 7 ossos acima de 10°
- Texturas: T_Orc_Male_Normal 2048x2048, T_Orc_Male_BaseColor_1 2048x2048, T_Orc_Male_Roughness 2048x2048, T_Eye_Orc 2048x2048, T_FantasyHair_Normal.png 2048x2048, T_FantasyHair_BaseColor_1.png 2048x2048, T_FantasyHair_Roughness.png 2048x2048

### orc Feminino

- Arquivo: `assets\characters\characters - fantasy races kit Quaternius\Orc_Female.glb`
- Triangulos: 13407
- Vertices: 8254
- Caixa (X, Y, Z): [1.504, 1.747, 0.508]
- Ossos: 65 (contrato OK; ordem OK)
- Malhas skinnadas: Orc_Female_Body, Orc_Female_Eyes, Orc_Female_Hair
- Materiais: 3 | Texturas: 7
- Animacoes: 0
- Peso: 11.45 MB
- Rest pose vs referencia: media 3.99°, maxima 18.92°, translacao maxima 0.0746 m, 6 ossos acima de 10°
- Texturas: T_Orc_Female_Normal 2048x2048, T_Orc_Female_BaseColor_1 2048x2048, T_Orc_Female_Roughness 2048x2048, T_Eye_Orc 2048x2048, T_FantasyHair_Normal.png 2048x2048, T_FantasyHair_BaseColor_1.png 2048x2048, T_FantasyHair_Roughness.png 2048x2048

### UAL

- Arquivo: `assets\animations\UAL1_Standard.glb`
- Triangulos: 13744
- Vertices: 8546
- Caixa (X, Y, Z): [1.944, 1.829, 0.37]
- Ossos: 65 (contrato OK; ordem OK)
- Malhas skinnadas: Mannequin
- Materiais: 2 | Texturas: 0
- Animacoes: 43
- Peso: 7.27 MB

## Animacoes da UAL

Total: 43

`A_TPose`, `Crouch_Fwd_Loop`, `Crouch_Idle_Loop`, `Dance_Loop`, `Death01`, `Driving_Loop`, `Fixing_Kneeling`, `Hit_Chest`, `Hit_Head`, `Idle_Loop`, `Idle_Talking_Loop`, `Idle_Torch_Loop`, `Interact`, `Jog_Fwd_Loop`, `Jump_Land`, `Jump_Loop`, `Jump_Start`, `PickUp_Table`, `Pistol_Aim_Down`, `Pistol_Aim_Neutral`, `Pistol_Aim_Up`, `Pistol_Idle_Loop`, `Pistol_Reload`, `Pistol_Shoot`, `Punch_Cross`, `Punch_Jab`, `Push_Loop`, `Roll`, `Sitting_Enter`, `Sitting_Exit`, `Sitting_Idle_Loop`, `Sitting_Talking_Loop`, `Spell_Simple_Enter`, `Spell_Simple_Exit`, `Spell_Simple_Idle_Loop`, `Spell_Simple_Shoot`, `Sprint_Loop`, `Swim_Fwd_Loop`, `Swim_Idle_Loop`, `Sword_Attack`, `Sword_Idle`, `Walk_Formal_Loop`, `Walk_Loop`

