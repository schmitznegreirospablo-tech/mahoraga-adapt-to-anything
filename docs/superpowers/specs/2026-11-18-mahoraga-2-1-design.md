# Mahoraga 2.1 — Design

Status: rascunho para aprovação do usuário. Nada foi implementado.

## 1. Intenção e porquê

Na 2.0, o Mahoraga do modo Adaptativo aprendeu a responder a cada causa com uma solução específica. Mas das 83
adaptações, quase todas só dão imunidade, e só umas 35 mudam algo nele. Para a 2.1, o usuário quer três coisas:

1. **Mais adaptações, entre 30 e 50, criativas.** Boa parte delas deve mudar o Mahoraga, não só deixá-lo imune. O
   usuário escolheu o caminho mais completo:
   - adaptações novas;
   - peças novas que mudam o corpo e o comportamento dele;
   - 6 ataques novos com arte própria.
2. **Adaptação por etapas, como no anime.** A roda gira um número de vezes que depende da dificuldade de cada
   adaptação. Cada giro faz um som e cura 50% da vida dele. No último giro ele se adapta e cura tudo.
3. **A volta dos multiplicadores, bem menores.** A cada adaptação completa:
   - ×1,1 no dano;
   - ×1,1 na vida;
   - ×1,1 no raio das explosões dos ataques dele.

## 2. Metas, não-metas e anti-metas

**Metas**
- 40 adaptações novas (seção 6).
- 10 peças novas (seção 5). Peça é um efeito que uma adaptação pode dar ao Mahoraga.
- 6 ataques novos com desenho próprio (seção 7).
- Giros com cura parcial (seção 3).
- Multiplicadores por adaptação (seção 4).

**Não-metas**
- **Modo Clássico (1.x):** continua igual. Nada desta versão vale para ele.
- **Resistência parcial entre os giros:** decisão do usuário. Os giros só curam. A imunidade e as outras peças só
  chegam no último giro.
- **Adaptações novas para o jogador:** quase todas as linhas novas trazem peças só para o Mahoraga. O jogador com
  Adapt to Anything ganha nelas apenas a imunidade que fizer sentido.

**Anti-metas** (o que faria a versão fracassar mesmo funcionando)
- **Ele ficar imortal.** A cura de 50% por giro, somada a várias adaptações ao mesmo tempo, não pode deixá-lo
  impossível de matar. Os números ficam em planilha para o usuário ajustar junto com os sliders.
- **A luta virar caos ilegível.** Auras, rastros e ataques novos precisam ser fáceis de ver e de entender.

## 3. Adaptação por etapas

**Quantos giros cada adaptação precisa**
- A coluna `spins` substitui `adapt_seconds` em `sheets/adaptations_v2.json`. É o número de giros daquela
  adaptação, de 1 a 6.
- As linhas atuais são convertidas com `spins = ceil(adapt_seconds / 2)`:

  | Tempo de hoje | Giros |
  |---|---|
  | 2 s | 1 |
  | 3–4 s | 2 |
  | 5–6 s | 3 |
  | 7–8 s | 4 |
  | 10 s | 5 |
  | 12 s | 6 |

  O tempo total fica praticamente igual ao de hoje.
- As respostas automáticas (`mh2_fallback`) ganham `spins` = 2.
- O intervalo entre giros é uma linha nova em `world.json`: `v2_spin_seconds` = 2. Ele é multiplicado pelo slider
  de tempo de adaptação (`mh_adapt_time_factor`), como o tempo é hoje.

**O que acontece a cada giro, menos o último**
- Toca o som da roda, o mesmo de hoje (`animals/statue/appear`).
- A roda gira na tela (`wheel_spin`).
- Aparece a mensagem "Mahoraga's wheel turns (2/4): fire...".
- Só no Mahoraga (boss e invocado): ele cura `v2_spin_heal` = 0,5 da vida máxima, sem passar do máximo.

**O último giro**
- Acontece o mesmo que hoje (`mh2_apply`), inclusive a cura completa.

**Detalhes**
- **Várias adaptações ao mesmo tempo:** cada uma tem seus próprios giros, e cada giro de cada uma cura.
- **Estado salvo:** `v2_pending` passa a guardar, para cada adaptação, o frame do próximo giro e quantos giros
  faltam, no formato `key=frame,restantes`.
- **Saves antigos:** uma linha antiga, sem `,restantes`, conta como 1 giro restante. Assim um save salvo no meio
  de uma luta continua funcionando.
- **Jogador com Adapt to Anything:** também passa pelos giros, com som, mas não se cura. A decisão é minha: a cura
  de 50% foi pedida para o Mahoraga, e no jogador ela seria forte demais.

## 4. Multiplicadores por adaptação (só no modo Adaptativo)

**Valores e contagem**
- Linhas novas em `sheets/boss.json`, todas com 1,1: `v2_hp_mult`, `v2_damage_mult` e `v2_radius_mult`.
- `adapt_count` já sobe a cada adaptação completa em `mh_wheel_turn`. Cada multiplicador vale `mult ^ adapt_count`.

**Onde cada um entra**
- **Vida:** em `mh_wheel_turn`, a vida máxima é multiplicada por `v2_hp_mult` antes da cura completa, como o
  Clássico faz com `adapt_hp_mult`. O slider de vida continua funcionando, porque reescala proporcionalmente.
- **Dano:** `mh_power` volta a crescer no modo Adaptativo, usando `v2_damage_mult ^ adapt_count` em vez de 1.
- **Raio de explosão:** em `shoot_file` (`boss_ai.lua`), depois de `mh_scale_projectile`, o `explosion_radius` do
  `config_explosion` é multiplicado por `v2_radius_mult ^ adapt_count`. Isso cobre os ataques dele e os feitiços
  copiados.
  - Os ataques que criam a explosão sem passar por `shoot_file` também precisam ser escalados. O builder acha e
    cobre todos.
  - No invocado, o `blast_radius` guardado usa o raio já escalado.

**Quem cresce e o que muda além disso**
- Crescem o boss e o Mahoraga invocado. O invocado já recebe as adaptações por `mh2_apply`, então cresce sozinho.
- A mensagem de adaptação volta a mostrar o multiplicador, como no Clássico: "health, damage and blasts up (x1.3)".
- `tests/mode_test.lua` precisa mudar, porque hoje exige que o poder não cresça no modo Adaptativo.

## 5. Peças novas

- Cada peça é uma função em `MH2_PIECES` (`v2/pieces.lua`) e precisa ser aceita pelo preflight do `gen.ps1`.
- Quando a mesma peça vem de várias adaptações, os valores se somam até um teto, guardado em `world.json`.

| Peça | O que faz no Mahoraga | Teto |
|---|---|---|
| `regen:<fração/s>` | Cura essa fração da vida máxima por segundo | 0,02/s somado |
| `thorns:<fração>` | Devolve essa fração do dano recebido a quem o causou, inclusive aliados do jogador | 0,5 |
| `aura:<tipo>` | A cada 30 frames, atinge quem estiver a até 50 px dele. Os tipos estão logo abaixo da tabela | uma de cada tipo |
| `cooldown:<mult>` | Multiplica a espera entre ataques | 0,5 |
| `extra_shots:<n>` | Ataques que já disparam vários projéteis em leque ou anel ganham n a mais | +4 |
| `grow:<escala>` | Aumenta o tamanho dele, sprite e hitbox. O builder escolhe como fazer (`special_scale` do SpriteComponent e limites do HitboxComponent) | 1,6× |
| `trail:<material>` | Deixa um pouco do material onde pisa, a cada 10 frames | um material por vez; o último vence |
| `reflect:<chance>` | Projéteis inimigos que chegam perto têm essa chance de voltar | 0,6 |
| `homing` | Os projéteis dele perseguem o alvo de leve (HomingComponent) | — |
| `hit_effect:<EFEITO>` | Os golpes e projéteis dele aplicam esse efeito por alguns segundos | — |

Os quatro tipos de aura, cada um com partículas da sua cor em volta dele:

| Tipo | Efeito em quem está perto |
|---|---|
| `fire` | ON_FIRE |
| `freeze` | MOVEMENT_SLOWER e um pouco de dano de gelo |
| `electric` | ELECTROCUTION |
| `poison` | POISON |

## 6. As 40 adaptações novas

**Como é cada linha nova**
- Colunas: `name`, `message`, `pieces`, `player_pieces` e `spins`.
- A `message` é uma frase em inglês que descreve o que mudou nele, no estilo das atuais.
- Os giros de cada linha são proposta minha. O builder pode ajustar.
- Se o preflight recusar uma chave (por exemplo, um arquivo de feitiço que não é o que realmente causa o dano), o
  builder troca pelo arquivo certo ou pela adaptação mais próxima e anota a troca.

**Situações novas (4).** Cada uma precisa de detecção nova em `v2/perceive.lua`.

| Chave | Quando acontece | Peças | Giros |
|---|---|---|---|
| `situation:above` | Você fica mais de 80 px acima dele por 4 s seguidos | `attack:sky_fall`, `jump:1.3` | 3 |
| `situation:allies` | Ele leva dano de algo que não é você: um aliado, um inimigo encantado ou uma invocação | `attack:spinning_cut`, `thorns:0.15` | 3 |
| `situation:teleport` | Você se move mais de 120 px de uma vez, 3 vezes em 20 s | `attack:wheel_chain`, `blink_chase:40` | 3 |
| `situation:healing` | Sua vida sobe pelo menos 5% da máxima, 3 vezes em 30 s | `attack:sealed_wound`, `regen:0.005` | 3 |

**Feitiços (21).** As chaves seguem o formato `damage:projectile:data/entities/projectiles/deck/<arquivo>`.

| Arquivo | Ideia | Peças | Giros |
|---|---|---|---|
| rocket.xml | Mísseis o ensinam a perseguir | immune:explosion, homing | 2 |
| rocket_tier_2.xml | Mísseis maiores: ele responde com mais | immune:explosion, extra_shots:1 | 3 |
| megalaser.xml | Feixes gigantes: ele aprende o próprio feixe e devolve a luz | reflect:0.25, attack:wheel_ray | 4 |
| thunder_blast.xml | O trovão vira aura | immune:electricity, aura:electric | 3 |
| flamethrower.xml | O fogo passa a viver em volta dele | immune:fire, aura:fire | 3 |
| firebomb.xml | Ele anda deixando chamas | immune:fire, trail:fire | 2 |
| nuke.xml | A bomba o faz crescer | immune:explosion, grow:1.2 | 5 |
| pipe_bomb.xml | Bombas plantadas: ele devolve o golpe | immune:explosion, thorns:0.2 | 2 |
| mine.xml | Minas: o corpo aprende a se refazer | immune:explosion, regen:0.005 | 2 |
| spitter.xml | Rajadas o ensinam a disparar mais | extra_shots:1 | 2 |
| buckshot_player.xml | Chumbo espalhado: ele espalha mais | extra_shots:2 | 3 |
| spiral_shot.xml | Espirais: tiros que perseguem e passos mais rápidos | homing, speed:1.1 | 2 |
| disc_bullet_bigger.xml | Serras gigantes: ele fica maior que elas | immune:slice, grow:1.15 | 4 |
| lance_holy.xml | Lanças sagradas batem nele e voltam | immune:holy, reflect:0.2 | 3 |
| bouncy_orb.xml | Orbes que quicam: ele também os faz voltar | reflect:0.2 | 2 |
| bloodtentacle.xml | Tentáculos de sangue: as feridas se fecham | regen:0.005, thorns:0.1 | 3 |
| glitter_bomb.xml | Distração não funciona: ele ataca mais rápido | immune:explosion, cooldown:0.9 | 2 |
| bubbleshot.xml | Bolhas: guelras e ritmo mais rápido | gills, cooldown:0.9 | 2 |
| black_hole_big.xml | Gravidade forte: ele fica pesado e maior | heavy, grow:1.1 | 4 |
| swarm_firebug.xml | Enxames de fogo viram aura | immune:fire, aura:fire | 2 |
| swarm_wasp.xml | Ferroadas: espinhos no corpo | thorns:0.15 | 2 |

**Linhas atuais que ganham ataque novo.** Elas não contam nas 40.
- `damage:projectile:.../laser.xml` ganha `attack:wheel_ray`.
- `damage:ice` ganha `attack:ice_lances`.
- `damage:projectile:.../iceball.xml` também ganha `attack:ice_lances`.

**Efeitos (7).** Cada um dá `immune_effect:<EFEITO>` e também:

| Efeito | Peças extras | Giros |
|---|---|---|
| ON_FIRE | trail:fire | 2 |
| INTERNAL_FIRE | aura:fire | 3 |
| INTERNAL_ICE | aura:freeze | 3 |
| LEVITATION | jump:1.2 | 2 |
| BERSERK | cooldown:0.85 | 3 |
| WET | hit_effect:WET (molhado, você toma mais choque) | 1 |
| FARTS | trail:poo_gas (humor, e o gás machuca) | 1 |

**Materiais (8).** Cada um dá `immune_material:<material>` e também:

| Material | Peças extras | Giros |
|---|---|---|
| blood_cold_vapour | aura:freeze | 3 |
| radioactive_gas_static | aura:poison | 3 |
| ice_radioactive_static | regen:0.003 | 3 |
| ice_radioactive_glass | regen:0.003 | 3 |
| ice_acid_glass | hit_effect:POISON | 2 |
| gold_radioactive | grow:1.1 | 3 |
| rock_static_cursed_green | reflect:0.15 | 4 |
| magic_gas_hp_regeneration | regen:0.005 | 2 |

**O jogador com Adapt to Anything**
- Nas linhas novas de dano, material e efeito, `player_pieces` traz só a imunidade correspondente, como nas linhas
  atuais.
- Nas situações novas, `player_pieces` fica vazio.

## 7. Os 6 ataques novos

**Como cada ataque é feito**
- **Planilha:** uma linha em `attacks.json` com `unlock` vazio. O ataque é liberado pela peça `attack:<id>`.
- **Código:** um comportamento novo em `boss_ai.lua`, e linhas em `projectiles.json` quando o ataque precisa de
  projétil.
- **Dano:** passa por `mh_power`, como nos outros ataques.
- **Arte:** feita por script em lote no Aseprite, como a do item da 2.0. Os scripts ficam em `art/mahoraga_2_1/` e
  as imagens são salvas em `gfx/`.
- **Som e aviso:** cada ataque tem um som de vanilla e um aviso na tela quando é aprendido.
- **Recarga:** os valores da tabela são sugestões e podem ser ajustados.

| id | Nome | Aprende com | Como funciona | Arte nova | Recarga |
|---|---|---|---|---|---|
| wheel_ray | Wheel Ray | lasers | Um feixe de luz sai da mão dele e varre 90° em 1,5 s na direção do alvo. É feito de segmentos curtos de projétil que não colidem com o terreno. Dano sagrado | segmento de feixe | 600 |
| sky_fall | Sky Fall | situation:above | Ele salta para o alto e, se bater no teto, teleporta para 200 px acima do alvo. Cai com um rastro de luz e explode ao tocar o chão (`slam_blast` maior) | rastro de queda | 540 |
| spinning_cut | Spinning Cut | situation:allies | Um anel de 12 cortes gira em volta dele por 1 s e acerta tudo a até 70 px | lâmina giratória | 360 |
| wheel_chain | Wheel Chain | situation:teleport | Lança uma corrente na direção do alvo. Se acertar, puxa o alvo para perto dele (velocidade do CharacterData) e causa um dano pequeno | elo e ponta da corrente | 480 |
| ice_lances | Ice Lances | gelo | 8 lanças de gelo brotam do chão em fila, uma a cada 6 frames, de onde ele está até o alvo. Dano de gelo e um FROZEN curto | lança de gelo | 420 |
| sealed_wound | Sealed Wound | situation:healing | Golpe corpo a corpo que deixa uma marca no alvo: dano e NO_HEAL por 8 s | selo/marca | 600 |

**Quem é o alvo**
- No boss, o alvo é o jogador.
- No invocado, o alvo é o inimigo atual. O invocado também usa os 6 ataques, e, como já acontece hoje, os golpes
  dele nunca acertam o jogador.

## 8. Lançamento

- **Versão 2.1.0** em `mod.xml`, no README.md, no README.txt e em `docs/HOW_MAHORAGA_WORKS.md/.txt`. A documentação
  explica os giros, os multiplicadores, as peças novas, os ataques novos e a nova contagem de adaptações.
- **Descrição da Workshop:** seção nova `[h2]2.1 - ...[/h2]` no **topo** da lista de atualizações.
- **Ordem:**
  1. Testes passando (`tools/check.sh`).
  2. Cópia local para o usuário testar.
  3. Aprovação do usuário.
  4. Só então Workshop e GitHub.

## 9. Abordagens consideradas

| Abordagem | O que é | Resultado |
|---|---|---|
| A | Só linhas novas, com as peças que já existem | Barata, mas repetitiva ("imune + perk"). Recusada |
| B | Linhas novas e peças novas, sem ataques com arte | Era a minha recomendação |
| C | O B mais ataques novos com arte | **Escolhida pelo usuário.** Dá mais trabalho, mas o Mahoraga muda de forma visível e ganha técnicas novas, como no anime |

Para as etapas, o usuário escolheu "só cura" em vez de dar resistência crescente a cada giro.

## 10. Decisões minhas (o usuário pode corrigir)

- 1 giro a cada 2 s, com as linhas atuais convertidas por `ceil(adapt_seconds / 2)`.
- O jogador gira sem se curar.
- As 40 linhas, as peças de cada uma, os tetos e as recargas.
- Os limites que disparam as 4 situações novas: 80 px por 4 s; 120 px, 3 vezes; 5% da vida, 3 vezes.
- Os multiplicadores valem também para o Mahoraga invocado.
- **Invocado do jogador:**
  - aura, espinhos e `hit_effect` nunca afetam o jogador;
  - o invocado não deixa rastro (`trail`), porque o material machucaria o jogador.
- **Origem de cada ação:**
  - `situation:allies` só conta dano que tem uma entidade responsável que não é o jogador nem um Mahoraga. Dano de
    material ou de ambiente, que não tem responsável, não conta.
  - `thorns` só devolve dano quando existe um responsável.
  - `reflect` só age em projéteis que não foram disparados por um Mahoraga e que chegam a até 40 px dele.

## 11. Fica para o builder

- Achar todos os pontos em que os ataques dele geram explosão, para aplicar o raio.
- O jeito exato de aumentar a hitbox no `grow`.
- Conferir quais arquivos de feitiço realmente causam o dano. O preflight ajuda nisso.
- Os testes de cada parte nova, no padrão de `tests/*_test.lua`:
  - os giros;
  - a migração do `v2_pending`;
  - as peças novas;
  - a detecção das situações;
  - os multiplicadores.
