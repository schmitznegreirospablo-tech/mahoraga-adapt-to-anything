# Mahoraga 2.0 — Design

Status: rascunho para aprovação do usuário. Nada foi implementado.

## 1. Intenção e porquê

Uma pessoa que leu o guia (`docs/HOW_MAHORAGA_WORKS.md`) sugeriu que a adaptação fosse menos "pré-feita". Hoje, o
Mahoraga só conhece uma lista fixa: 15 tipos de dano e 5 defesas, cada um com um resultado fixo (imunidade, ×1,5 em
vida e dano, às vezes um ataque novo).

Na 2.0, o usuário quer que ele **leia o que causou o problema e crie uma adaptação específica para aquilo**, para
"literalmente qualquer coisa": dano, situações, ambiente e efeitos de status. Os exemplos do usuário:

- **Afogamento:** como no anime, ele cria guelras.
- **Fuga:** o jogador voa rápido para longe.
- **Preso:** ele fica preso em magia de gravidade ou entre paredes e plataformas.
- **Alvo imune:** ele ataca um inimigo que está com um efeito de imunidade a dano.
- **Líquidos mágicos:** como o Flummoxium, que confunde.

A forma escolhida pelo usuário é uma **lista enorme** de adaptações (chegando às centenas), cada uma com uma solução
pensada para combinar com o jogo. Quase sempre basta uma mensagem dizendo o que mudou nele, sem sprites novos.

Junto, um **item mágico de invocação** deixa o jogador escolher onde lutar.

## 2. Metas, não-metas e anti-metas

**Metas**
- Um modo de adaptação novo, que convive com o antigo. O jogador escolhe em Mod settings.
- Adaptações específicas por causa, cada uma com mensagem e solução.
- Uma resposta automática para qualquer coisa fora da lista, para que nada fique sem adaptação.
- As soluções são a principal fonte de perigo.
- Os ataques de hoje continuam, cada um ligado a uma adaptação que faça sentido.
- A perk Adapt to Anything e o Mahoraga invocado também usam o sistema novo.
- Um item de invocação no lugar do Mahoraga aparecer sozinho na arena.

**Não-metas**
- Sprites novos para cada adaptação (só mensagens). Exceção: o item e o pedestal.
- Mudar o comportamento do sistema antigo.
- Mudar o modo fuga além do que está na seção 6.

**Anti-metas** (falhou, mesmo funcionando)
- Ele fica **invencível**.
- Ele fica **sem graça** de enfrentar na prática.
- Ele fica **fraco demais**.

## 3. Restrições

- **Plataforma:** Noita, Lua 5.1 (LuaJIT), API de modding do jogo. Sem Melty.
- **Padrão do projeto:** tabelas em `sheets/*.json` → `tools/gen.ps1` gera os arquivos → scripts em Lua. As
  adaptações novas devem ser linhas de tabela, não código por adaptação.
- **Sistema antigo:** precisa continuar funcionando exatamente como na 1.5.2 quando estiver escolhido.
- **Verificações sem abrir o jogo:** luacheck, preflight do gen.ps1. Quem testa dentro do jogo é o usuário.
- **Publicação como sempre:** GitHub, Steam Workshop (item 3820434703) e cópia local, sem publicar os dados do jogo
  (`vanilla/`). Seção 2.0 na descrição da Workshop.

## 4. Decisões do usuário

1. **Escolha de sistema:** uma opção em Mod settings escolhe o sistema **antigo** ou o **novo**.
2. **Sem multiplicador:** no sistema novo, adaptar **não** multiplica vida nem dano.
3. **Cura:** ao se adaptar, ele **se cura** por completo, como hoje.
4. **Ataques:** os ataques atuais continuam. Os que hoje são liberados por adaptação passam a ser liberados por
   adaptações novas que façam sentido.
5. **O que ele percebe:**
   - dano de qualquer fonte;
   - defesas que tornam os ataques dele inúteis;
   - situações (fuga do jogador, ficar preso, alvo imune);
   - ambiente (afogamento, líquidos);
   - efeitos de status (confusão, polimorfo, teletransporte, etc.).
6. **Como responde:** com métodos variados. Exemplos: ganhar uma perk que resolve o problema, mudar o corpo (guelras),
   mudar os ataques, imunidades.
7. **Os três exemplos de situação**, aprovados como estão:

   | Situação | Mensagem | Solução | Ataque liberado |
   |---|---|---|---|
   | O jogador foge rápido para longe | *"As pernas de Mahoraga se adaptam: ele não perde mais você de vista."* | Saltos enormes ou teleporte até o jogador quando está longe | Phantom Step |
   | Ele fica preso (gravidade, paredes, plataformas) | *"O corpo de Mahoraga endurece: nada mais o segura."* | Atravessa terreno e paredes; gravidade e empurrões não o puxam mais | Giant Slash (e o Charge já cava) |
   | Ataca um alvo imune | *"A lâmina de Mahoraga aprende a cortar proteções."* | Os golpes removem efeitos de proteção de quem acertam, inclusive do jogador | Cursed Wheel |

8. **Jogador e invocação:**
   - A perk Adapt to Anything e o Mahoraga invocado usam o sistema novo.
   - O jogador ganha soluções no lugar dos +50%.
   - O invocado copia as adaptações do jogador.
9. **Item de invocação:**
   - A arena tem um **pedestal com um item mágico** no lugar do Mahoraga aparecer sozinho.
   - O jogador leva o item e, ao usá-lo, invoca o Mahoraga ali, com a frase *"With this treasure, I summon..."*.
   - Se o item nunca for usado, o Mahoraga não luta.
   - Ao morrer, ele deixa as perks onde a luta aconteceu.
   - Cada arena de mundo paralelo tem o seu item, e o Mahoraga invocado com ele é mais forte, como hoje.
   - Vale nos dois sistemas de adaptação.
10. **Modo fuga:**
    - Não muda: o Mahoraga aparece no começo e vem atrás do jogador.
    - Quando o Mahoraga da fuga morre, aparece **o pedestal com o item** na arena. Ele não fica mais esperando lá.
11. **Tamanho:** é uma versão 2.0. Uma primeira versão com o sistema completo e parte da lista; a lista cresce nas
    atualizações seguintes.

## 5. O sistema de adaptação novo

### 5.1 Como ele funciona (visão geral)

```
percebe um problema  →  identifica a causa (uma "chave")  →  procura a adaptação na lista
      →  achou: usa a adaptação daquela linha
      →  não achou: monta uma adaptação automática
  →  conta um tempo  →  adapta: aplica as peças da solução, mostra a mensagem, cura-se por completo
```

### 5.2 Percepção (o que ele observa)

Cada tipo de percepção gera uma **chave**: um texto que identifica a causa do jeito mais específico possível.

| Percepção | Como detectar (técnica) | Exemplo de chave |
|---|---|---|
| Dano | `damage_received`: mensagem, projétil (`EntityGetFilename`), material (`$mat_…`), quem causou | `dano:material:lava`, `dano:projetil:…/spark_bolt.xml`, `dano:fogo` |
| Defesa do jogador | A lógica de hoje (o "relógio de inutilidade" e as perks do jogador) | `defesa:escudo` |
| Fuga | O jogador fica longe e se afasta mais rápido do que ele por alguns segundos | `situacao:fuga` |
| Preso | Ele quer se mover até o alvo, mas a posição quase não muda por alguns segundos | `situacao:preso` |
| Alvo imune | Ele acerta um alvo e o alvo não perde vida porque está com efeito de proteção | `situacao:alvo_imune` |
| Afogamento / líquido | Sem ar; em contato com um líquido | `ambiente:afogamento`, `ambiente:liquido:<material>` |
| Efeito de status | Um filho com `GameEffectComponent` aparece nele | `efeito:CONFUSION`, `efeito:POLYMORPH` |

As chaves têm níveis do específico ao geral (ex.: `dano:projetil:<arquivo>` → `dano:<tipo>`). A busca na lista tenta
do mais específico ao mais geral.

### 5.3 A lista de adaptações (nova tabela)

Uma nova tabela, por exemplo `sheets/adaptations_v2.json`, com uma linha por adaptação. Colunas sugeridas:

- **chave:** o que ela responde.
- **nome:** por exemplo "Guelras".
- **mensagem.**
- **peças da solução:** uma lista de peças com parâmetros.
- **tempo de adaptação.**
- **ataque liberado:** opcional.
- **vale para o jogador:** sim/não, e qual versão da solução ele recebe.

### 5.4 Peças de solução

Cada adaptação é montada com peças reutilizáveis. Candidatas:

- **Imunidades:** a um tipo de dano, a um material, a um efeito de status.
- **Perks do jogo para inimigos:** 47 perks do jogo têm `usable_by_enemies`, e há `func_enemy` em
  `data/scripts/game_helpers.lua`.
- **Corpo:**
  - velocidade e pulo;
  - voar/levitar;
  - peso (gravidade e empurrões não o movem);
  - atravessar terreno (CellEater);
  - nadar e respirar debaixo d'água (guelras = `air_needed` falso + nado bom, o que já existe).
- **Movimento contra a fuga:** saltos longos ou teleporte até o alvo.
- **Ataques:**
  - liberar um ataque existente;
  - projéteis mais rápidos;
  - atravessar campos;
  - dano extra de maldição contra proteções (o que já existe);
  - remover efeitos de proteção ao acertar.
- **Respostas às defesas de hoje:** untag, break_shield, pierce, haste.
- **Limpeza:** remover um efeito ruim nele e ficar imune a ele dali em diante.
- **Material:** curar-se ou ficar mais forte dentro de um material; espalhar um material.
- **Copiar feitiços (aprovado, ver 8.2):** ele aprende o projétil que o atingiu, mas **nunca** só o devolve do jeito
  que veio. Ele faz uma versão própria.

O conjunto final de peças fica a critério de quem construir, desde que cubra as linhas da primeira lista.

### 5.5 Adaptação automática (o que não está na lista)

Exemplos de regra:
- **Dano de um tipo conhecido sem linha específica:** imunidade àquele tipo, com uma mensagem genérica.
- **Efeito de status desconhecido:** removido, e ele fica imune a ele dali em diante.
- **Dano de origem desconhecida:** anotado no log, como hoje (`[mahoraga] unknown damage`).

### 5.6 Tempo, cura e força

- **Tempo:** cada adaptação tem um tempo antes de valer, como hoje. A barra de tempo de adaptação em Mod settings
  continua valendo.
- **Ao adaptar:** cura completa (decisão 3) e nenhum multiplicador (decisão 2).
- **Fases:** a fase 2 (abaixo de 50% de vida) continua.
- **Anti-invencível:** os números de ritmo ficam na tabela para balancear depois.

## 6. Item de invocação e pedestal

- **Pedestal e item:** cada arena ganha um pedestal com o item. O Mahoraga não aparece mais sozinho quando o jogador
  entra na arena.
- **Ao usar o item:**
  - o Mahoraga aparece perto do jogador com a frase de invocação;
  - o item é consumido;
  - o Mahoraga guarda de qual mundo o item veio, para a força dos mundos paralelos (+50% por mundo, como hoje).
- **Ao morrer:**
  - as perks (Adapt to Anything e Summon Mahoraga) e o ouro caem onde ele morreu;
  - aquele mundo fica marcado como vencido e o pedestal não volta.
- **Modo fuga:** quando o perseguidor morre, ainda dá a varinha e o ouro, como hoje, e o pedestal com o item aparece
  na arena do mundo principal.
- **Arte:** o item e o pedestal precisam de sprite (Aseprite).

## 7. Jogador e Mahoraga invocado (sistema novo)

- **Jogador:**
  - mesma percepção e mesma lista, nas linhas marcadas "vale para o jogador";
  - recebe a versão para jogador da solução (ex.: guelras = não precisa de ar);
  - sem os +50% de vida e dano.
- **Mahoraga invocado:** copia as adaptações do jogador e também se adapta sozinho quando é atingido, como hoje.

## 8. Escolhas minhas (marcadas para revisão)

1. **Primeira versão:** o sistema completo e umas **60 a 100** adaptações específicas, cobrindo:
   - os exemplos do usuário;
   - os tipos de dano de hoje;
   - os líquidos mágicos e efeitos de status principais;
   - as defesas de hoje.
2. **Copiar feitiços.**
   - **Decisão do usuário:** pode, desde que não seja ele simplesmente jogando de volta de forma simples.
   - **Como eu faria (minha escolha):** o feitiço copiado entra nos padrões de ataque dele, nunca como um tiro simples
     igual ao do jogador:
     - leque;
     - anel;
     - chuva;
     - teleporte e disparo (como no Phantom Step).
   - Ele pode também sair maior ou misturado ao elemento de uma adaptação dele.
   - **Mensagem:** algo como *"Mahoraga aprendeu o seu <feitiço> e o refez à sua maneira."*
   - **Cuidados:** feitiços estranhos ou de outros mods. Uma lista do que nunca copiar, como coisas que destroem o
     mundo inteiro ou travam o jogo.
3. **Quando a opção de sistema vale:** só em jogos novos (`MOD_SETTING_SCOPE_NEW_GAME`), para não misturar estados de
   dois sistemas na mesma partida.
4. **Jogador e dano (decisão do usuário):** no sistema novo, o jogador também fica **imune de uma vez** quando o tempo
   da adaptação termina. Não há mais as etapas de 50% e 25%. Situações e efeitos também dão a solução direto.
5. **Arquivo da tabela:** `sheets/adaptations_v2.json`, gerada pelo gen.ps1 como as outras.

## 9. O que fica para quem construir

- **Técnica de cada percepção:** os limites em segundos e pixels, e como evitar falsos positivos.
- **Peças:** o conjunto final e o código de cada uma.
- **Lista inicial:** o texto das mensagens, os tempos e quais peças cada linha usa.
- **Item:** como ele é usado no Noita (botão, arremesso...).
- **Saves antigos:** o que fazer com saves em que o Mahoraga já está vivo na arena.
- **Documentação:** atualizar o guia (`HOW_MAHORAGA_WORKS.md`/`.txt`), o README e a descrição da Workshop.
