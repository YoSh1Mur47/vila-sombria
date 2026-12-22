# Tower defense gótico da vila: desenho da versão 1

Data: 2026-12-22 · Estado: aprovado
Legenda: **[Tu]** = decidido por ti · **[Proposta]** = escolha minha, podes mudar

## Intenção
Um tower defense medieval 2D para iPhone, diferente do habitual: a vila é a defesa. **[Tu]**
De dia constrói-se e melhora-se; de noite aguenta-se com o que se preparou. **[Tu]**

## Objetivos e limites
- Estilo arcade, sem fim: as noites continuam até o jogador perder. **[Tu]**
- Torres com muitos níveis, sem limite máximo. **[Tu]**
- 1 vila, 5 torres, 6 inimigos. **[Tu, ao aceitar a ideia]**
- 3 bosses em rotação, um a cada 10 noites. **[Proposta: um só repetia-se demasiado num jogo sem fim]**
- Estilo sombrio e gótico. **[Tu]**
- Grátis, sem anúncios nem compras. **[Tu]**
- Telemóvel na horizontal. **[Tu, ao aceitar a ideia]**
- Funciona sem internet; textos em português. **[Proposta]**
- Fora da versão 1: mais vilas, mais de 3 bosses, tabela de recordes online, Android, multijogador, contas, herói controlável.
- Seria um falhanço se: a noite fosse só ficar a ver, ou se não se distinguissem os inimigos no escuro.

## Como se joga
### Dia (sem limite de tempo)
A vila tem 8 terrenos. O jogador pode, **só de dia [Tu]**:
- construir num terreno vazio;
- subir uma torre de nível, sem limite;
- trocar uma torre por outro tipo (devolve 70% do ouro gasto);
- substituir um aldeão morto, com ouro.

O botão "Tocar o sino" começa a noite e mostra antes que inimigos vêm.

### Noite (2 a 3 minutos)
- Os edifícios transformam-se em torres e disparam sozinhos.
- Não se constrói, melhora nem troca nada. **[Tu]**
- Cada torre tem um poder. O jogador toca na torre para o usar; depois recarrega. **[Tu: poderes das torres. Proposta: ativados por toque]**
- Os inimigos seguem um caminho até à Torre do Sino, que tem 20 vidas. Cada inimigo que chega tira 1; o boss tira todas.
- Com 0 vidas a partida acaba.

### Fim da partida e recorde **[Tu]**
- Mostra a noite alcançada, os pontos e o recorde guardado no telemóvel.
- A partida seguinte começa na noite 1, com ouro e torres a zero.
- Ganham-se almas conforme a noite alcançada. Gastam-se em melhorias permanentes: mais ouro inicial, mais dano, mais vidas no sino, recarga mais curta.
- As torres desbloqueadas ficam desbloqueadas para sempre.

### Dificuldade sem fim **[Proposta]**
- A cada noite os inimigos têm mais vida e vêm em maior número. O número para num teto, para manter os 60 fps; a vida continua a subir.
- A partir da noite 11, cada noite pode ter uma regra especial: nevoeiro (menos alcance), lua de sangue (inimigos mais rápidos, mais ouro) ou alcateia (só lobos).
- A vida dos inimigos acaba por crescer mais depressa do que o dano das torres, para cada partida ter um fim e haver um recorde a bater.

## Torres
Começa-se com arqueiros; as outras desbloqueiam-se. **[Tu: tipos e níveis. Proposta: o resto]**

| De dia | De noite | Desbloqueia | Ataque | Poder |
|---|---|---|---|---|
| Posto de vigia | Arqueiros | Noite 1 | Rápido, um alvo | Chuva de flechas numa área |
| Carpintaria | Catapulta | Noite 2 | Lento, em área, longo alcance | Pedregulho que atordoa |
| Igreja | Luz sagrada | Noite 4 | Contínuo, forte contra espectros | Clarão que trava todos ao alcance |
| Ferreiro | Canhão | Noite 6 | Muito dano, fura armadura | Tiro que atravessa a fila |
| Taberna | Barris de fogo | Noite 8 | Deixa o chão a arder | Parede de fogo no caminho |

- Cada nível aumenta o dano e custa mais do que o anterior.
- A cada 5 níveis o poder fica mais forte.
- O aspeto muda nos níveis 5, 10, 20, 35 e 50. Depois do 50 continua a subir, com o mesmo aspeto.
- Cada torre tem 1 aldeão. Se ele morrer, a torre perde metade do dano até ser substituído.
- O ouro vem dos inimigos mortos e de um prémio por noite ganha.

## Inimigos
| Inimigo | O que obriga a pensar |
|---|---|
| Esqueleto | Básico, em grupo |
| Lobo | Rápido |
| Carniçal | Para junto às torres e ataca o aldeão |
| Cavaleiro negro | Armadura: arqueiros fazem pouco dano |
| Espectro | Metade do dano, exceto da luz sagrada |
| Necromante | Levanta esqueletos caídos por perto |

### Bosses
| Noite | Boss | O que faz |
|---|---|---|
| 10 | Rei morto-vivo | Levanta os aldeões mortos nessa noite; a meio da vida cala os poderes próximos por 5 segundos |
| 20 | Gigante | Abre um caminho novo e mais curto até ao sino, só nessa noite |
| 30 | Dragão | Voa sobre o caminho e queima torres, que param 5 segundos |

A partir da noite 40 a rotação repete-se, com bosses mais fortes.

## Aspeto
- De dia: tons frios e cinzentos. De noite: nevoeiro, luar e tochas.
- Para se ler no escuro: contorno de luz nos inimigos, uma cor de olhos por tipo e o caminho mais claro do que o fundo.
- Sem sangue explícito.

```
 noite 14   recorde 22   vidas 17/20   ouro 240
+-----------------------------------------+
|  [Arq 12]*     [Cat 7]                  |
| ====>=====+               [Igr 5]*      |
|           |   [ -- ]     +=====> (SINO) |
|  [Arq 1]  +====>=========+              |
|               [Arq 3]*       [ -- ]     |
+-----------------------------------------+
 * poder pronto: toca na torre
```

## Ecrãs
Início, vila (dia e noite no mesmo ecrã), resultado da noite, fim da partida com recorde, melhorias permanentes, pausa, opções de som. As duas primeiras noites ensinam a jogar com dicas curtas. O progresso guarda-se sozinho no fim de cada noite e ao sair durante o dia.

## Abordagens consideradas
| Motor | A favor | Contra |
|---|---|---|
| **SpriteKit (escolhido)** | Vem com o Xcode, nativo, simples para 2D | Só Apple |
| Godot | Gratuito, também dá Android | Mais um programa e exportação para o Xcode |
| Unity | Muito usado, muitos recursos | Pesado para um jogo 2D deste tamanho |

## Construção
- Swift e SpriteKit, projeto Xcode.
- Regras do jogo separadas dos gráficos, com testes automáticos.
- Torres, inimigos e noites em ficheiros de dados, para afinar o equilíbrio sem mexer no código.
- Primeiro com formas simples, para provar que é divertido; a arte entra depois.
- Arte por SpriteCook ou Higgsfield; confirmar as licenças de uso antes de publicar.
- Fica ao construtor: números de dano, vida, preços e recargas, afinados a jogar.

## Pronto quando
- Dá para jogar partidas seguidas num iPhone real, incluindo os 3 bosses e a noite 40.
- Uma simulação chega à noite 200 sem erros nem números estragados.
- Mantém 60 fps na noite mais cheia.
- Fechar e reabrir a app não perde a partida, o recorde nem as melhorias permanentes.
