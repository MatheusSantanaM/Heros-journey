# Hero's Journey — Demo 2

Plataforma 2D side-scroll em Godot 4.6.

**Tema:** um herói atravessa as ruínas de um teatro abandonado (fase 1, ao crepúsculo) até o salão
principal, onde o espera a Harpista (fase 2). Os bobos da corte são os inimigos comuns; a lira é a arma do chefe.

## Controles
| Ação | Teclado | Controle |
|---|---|---|
| Mover | A / D ou setas | Analógico esquerdo |
| Pular (segure = mais alto) | Espaço ou W | A |
| Atacar | Z | X |
| Continuar nas telas de mensagem | Enter | A |

## Fluxo
Tela inicial (Jogar / Controles / Sair) → Fase 1 → Fase 2 (chefe) → Vitória. Perder todas as vidas leva ao Game Over;
tanto ele quanto a Vitória têm o botão **Voltar à Demo**.

## Regras do jogo
- 3 corações de vida e 3 vidas. Zerar os corações gasta uma vida e volta ao último checkpoint; zerar as vidas leva à tela de **Game Over**.
- Pontos: moeda +10, inimigo +100, chefe +1000. Inimigos soltam moedas (e às vezes corações).
- Fase 1 termina na porta; fase 2 termina ao derrotar a Harpista (tela de **Vitória**).
- Na tela final há o botão **Voltar à Demo**.

## Atendimento ao enunciado
| Item | Onde |
|---|---|
| 1 Cenário: TileMap + TileSet próprio, física e AutoTile | `tilesets/world.tres` (atlas `world_tiles.png`): 47 peças por terreno (Musgo e Palco) com colisão e *terrains* configurados; fases em `scenes/levels/` |
| 1b Cenário gerado por IA/código, creditado | Tela final (`scenes/ui/end_screen.tscn`) |
| 2 Jogador: CharacterBody2D, ≥3 animações, Hitbox/Hurtbox | `scenes/player/player.tscn`, `scripts/player.gd` (idle, correr, pular, atacar, dano, morte) |
| 3 Inimigos: cena externa, animados, dano, movimento | `scenes/enemies/jester.tscn` e `harpist_boss.tscn` |
| 4 Itens animados | `scenes/items/pickup.tscn` (moeda/coração), espinhos, checkpoint, porta |
| 5 Câmera 2D com limites | `Camera2D` do jogador; limites em `level.gd`; trava na arena do chefe |
| 6 Interface | `scenes/ui/hud.tscn` (corações, vidas, moedas, pontos, barra do chefe) |
| 7 Cena → classe → várias instâncias | `Pickup`, `Shockwave`, `Debris` (`class_name`) criados por código: drops de inimigos, recompensa do chefe, ondas de choque e pedras. O portão da arena é pintado em tempo de execução com AutoTile |
| Tela inicial | `scenes/ui/title_screen.tscn` — título, Jogar, painel de Controles e Sair |
| Game Over com nome e créditos | `end_screen.gd` — **edite `author_name`** |

## Estrutura
- `scenes/` levels, player, enemies, items, hazards, world, combat, ui · `scripts/` GDScript
- `tilesets/` TileSet e atlas · `sprites/` personagens, itens, efeitos, UI · `backgrounds/` · `audio/`
- `kenney_new-platformer-pack-1.1/` **não é mais usado** pelo jogo (pode apagar a pasta sem quebrar nada)

## Camadas de colisão 2D
1 world · 2 player_body · 3 enemy_body · 4 player_hurtbox · 5 player_hitbox · 6 enemy_hurtbox · 7 enemy_hitbox

## Exportar para o navegador (itch.io)
O projeto usa o renderer **Compatibility** (obrigatório para Web). Em *Projeto > Exportar > Adicionar > Web*,
exporte como `index.html`, compacte a pasta de saída em `.zip` e envie ao itch.io marcando
"This file will be played in the browser".
