# Leonida Viva 2.1: um estado vivo, com clima real, gente com vida própria e notícias

> Baixou o **Pacote Completo**? Comece pelo `INSTALAR-TUDO.ps1`. Os arquivos citados neste manual ficam na pasta `1-leonida-viva`.

> English version: [README.en.md](README.en.md). Lista de mudanças: [MUDANCAS.md](MUDANCAS.md).
>
> Mod de fã. Não tem ligação com a Rockstar Games nem com a Take-Two Interactive e não traz nenhum arquivo do jogo.

Mod em **Luau para o VISE** (GTA VI 1.0.2.1). Leonida é a Flórida, então tudo aqui segue a Flórida de verdade: o clima de Miami mês a mês, os ingredientes que o serviço de meteorologia dos EUA usa para prever tornado, os bichos de cada lugar, os feriados, o preço da gasolina e a rotina de quem mora ali.

## Instalação

Feito para qualquer launcher com o **VISE 0.9.5 ou mais novo**: VIctory Suspect, Vodka, Tequila, Anachronic, Kelvaroq, Coroq e outros. Foi desenvolvido no VIctory Suspect 2.4.0, com o VISE 1.1.0.

1. Feche o jogo e o launcher.
2. Descompacte o pacote em qualquer pasta, clique com o botão direito em `instalar.ps1` e escolha **Executar com o PowerShell**. Ele acha o launcher sozinho, copia só os arquivos do mod e confere um por um.
3. Abra o jogo. No celular do jogo aparecem dois apps: **Tempo** e **Notícias**. Não há HUD novo na tela.

**À mão:** copie a pasta `scripts` do pacote para dentro da pasta do launcher, a que tem o arquivo `vise.ini`, juntando com a pasta `scripts` que já existe. No VIctory Suspect ela fica em `%LOCALAPPDATA%\VIctorySuspect\versions\v2.4.0`.

**Atualizou o launcher?** Cada versão dele usa uma pasta nova: rode o `instalar.ps1` de novo. Ele traz sozinho o que o mod já tinha guardado na versão anterior. O VISE aceita até 32 scripts na pasta `scripts`; o Leonida Viva usa 20.

**Para tirar:** rode o `desinstalar.ps1`. Ele apaga só o que o Leonida Viva instalou.

**Ajustes e inglês:** no celular do jogo, abra o app **Tempo** e vá até a última página, **Ajustes**. ↑ e ↓ escolhem, **A** muda. Os textos em inglês valem ao reabrir o jogo.

## Clima e previsão

| Parte | Como funciona |
|---|---|
| **App Tempo no celular** | Dez páginas: agora; próximas 24 horas; 7 dias; sol e ar; praia, maré e lua; **tempestades** (o que falta para nascer um tornado e a nota dos últimos); a estação do ano; o **oceano Pacífico**; alertas; **ajustes**. É o mesmo clima que vai acontecer no jogo, com o erro de uma previsão de verdade: quase nenhum amanhã, bem maior daqui a 6 dias. |
| **O roteiro do dia** | Cada data do jogo tem o seu tempo: sol, pancadas de fim de tarde no verão, dia chuvoso, frente fria no inverno (o vento gira para o norte e a temperatura cai), neblina de madrugada, furacão. O céu muda em degraus suaves. |
| **Temperatura** | Médias de Miami por mês e hora, com nuvem, chuva, frente fria e altitude. A pancada de verão refresca alguns graus na hora e deixa a noite mais fresca. |
| **Estações e anos** | Verão de pancadas e umidade, inverno seco com frentes frias, primavera de mato seco. |
| **El Niño e La Niña** | O Pacífico é simulado mês a mês, com os cinco casos da vida real: neutro, El Niño, La Niña e, bem raros, o super El Niño e a super La Niña. El Niño traz inverno mais frio, chuvoso e com mais tornados; La Niña, inverno mais quente e seco, mais queimada e mais furacões. Quanto mais forte, maior o efeito. Nos Ajustes dá para deixar a vida real decidir ou fixar um caso. |
| **Trovão** | Chega depois do clarão, 3 segundos por quilômetro: seco quando cai perto, ronco comprido quando cai longe, abafado dentro de casa ou do carro. |
| **Mar** | A maré sobe e desce de verdade na areia. Ondas conforme o vento, ressaca com água batendo nos muros, bandeira da praia (a roxa avisa caravela e água-viva) e temperatura da água de cada mês. No outono vem a **maré-rei**, que alaga as ruas baixas com sol. |

## Tornados F1 a F5

Um tornado **só nasce quando tudo está de acordo**, como na vida real: ar úmido e instável, base da nuvem baixa, um gatilho (frente fria, brisa do mar, furacão) e, para os fortes, vento que gira com a altura. O app Tempo mostra cada ingrediente, com um ponto verde no que já está pronto.

| Origem | Quando | Como anda |
|---|---|---|
| Frente fria | Outono, inverno e primavera | De sudoeste para nordeste, rápido |
| Dia de tempo severo | Principalmente na primavera | Para nordeste |
| Brisa do mar | Tardes de verão | Fraco e lento, da costa para dentro da terra |
| Faixa de furacão | Enquanto o furacão passa | Rápido, para noroeste, escondido na chuva |
| Tromba-d'água | De maio a outubro, de manhã e no fim da tarde, com vento fraco | Sobre as baías e as Keys; morre ao entrar em terra |

Ele prefere campo, pântano e bairros. Quase nunca passa no meio dos prédios altos ou no morro. A maioria das tempestades não faz tornado nenhum.

**De onde ele desce:** de uma cumulonimbo feita com a nuvem do próprio jogo, a mesma que as missões da Rockstar colocam no céu: torre, bigorna no alto, a faixa de chuva ao lado e a nuvem-parede baixando e girando. A poeira gira no chão antes de o funil chegar, e o tornado amadurece, encolhe, vira corda e se desfaz. Alguns vêm escondidos na chuva. O funil é feito com o vapor e a poeira do próprio jogo.

| Nota | Vento | O que ele faz |
|---|---|---|
| **F1** | 138 a 177 km/h | Tira carro da pista, quebra vidros, derruba galhos e pessoas |
| **F2** | 178 a 217 km/h | Tira carro do chão e rola |
| **F3** | 218 a 266 km/h | Joga carros longe |
| **F4** | 267 a 322 km/h | Arremessa carros; ficar dentro de casa já protege pouco |
| **F5** | mais de 322 km/h | Carros voam muito longe; é o tornado mais raro |

**A nota sai depois**, como na vida real: a vistoria olha os estragos do caminho e diz a força, o vento, o percurso, a largura e quantas construções, árvores e carros foram atingidos. Fica guardada no app Tempo. Um tornado forte que só passou no campo pode receber uma nota menor.

**Para ver agora:** aperte **Num7** (ou **Alt + 7**). Cada aperto mostra o próximo, de F1 a F5. Apertar com um na tela encerra. Olhando para o mar, vem uma tromba-d'água. Para desligar essa tecla, use `teclas_de_teste = false` no começo de `scripts/leonida_viva.luau`.

## Furacões

Acontecem na temporada (junho a novembro), com o mar quente. O furacão aparece na previsão 5 dias antes e pode desviar. Na véspera o alerta toca em todos os celulares, há fila e falta de combustível, a praia fecha e os barcos param. Nas horas antes a rua esvazia. Depois vêm chuva e vento crescendo, céu fechado, coisas leves arrastadas, mar que sobe e alaga as ruas baixas, tornados nas faixas, apagão e o olho: o sol volta, as pessoas saem para olhar, e logo o vento chega do outro lado. Na manhã seguinte há galhos, sujeira e equipes na rua, por vários dias. No fim ganha a **categoria de 1 a 5** (escala Saffir-Simpson: a partir de 119, 154, 178, 209 e 252 km/h). A escala F é só dos tornados.

## Natureza de cada época

- **Queimada:** de março a maio o mato seco pega fogo. A coluna de fumaça se vê de longe, o fogo anda com o vento, para na estrada, espanta os bichos e só acaba com chuva, com os bombeiros ou quando não há mais o que queimar.
- **Queima da cana** em Ambrosia, nas manhãs de dia útil de outubro a março, e queima controlada pelos guardas florestais no inverno.
- **Poeira do Saara:** de maio a setembro, mais em junho e julho, uma nuvem de pó cruza o mar. Por 2 a 4 dias o céu fica leitoso, o ar seca e quase não chove.
- **Sargaço:** mais em junho e julho, em ondas de uma a duas semanas, o mar traz a alga até a linha da maré, com moscas. De manhã a prefeitura limpa. Há anos bem piores que outros.
- **Insetos da época:** vaga-lumes, borboletas, libélulas, mosquitos ao entardecer e os *lovebugs* de maio e setembro.

## Datas especiais

O mod usa o calendário do próprio jogo. Natal (enfeites de 1º de dezembro a 6 de janeiro), Ano-Novo com contagem, 4 de julho, Halloween, Ação de Graças, Black Friday, Páscoa, Dia das Mães e dos Pais, Dia dos Namorados, Super Bowl, o carnaval de rua de Little Cuba e os feriados prolongados.

Cada data muda o movimento de gente e de carros. No 4 de julho e na virada do ano há **fogos em cima da água**, com o estouro chegando atrasado, como o som de verdade; quem está na rua para, olha para o céu e filma. Tempestade cancela a festa.

## Socorro

- **Depois de um tornado:** os bombeiros chegam com a sirene, vasculham os escombros monte por monte, tiram quem ficou preso, e a ambulância atende e leva para o hospital. Só depois entra a limpeza.
- **Depois de um furacão:** eles vão de casa em casa.
- **Faltou luz:** a companhia para no poste, isola com cones, conserta, e a luz só volta quando ela termina.
- **Carro pegando fogo:** os bombeiros chegam, afastam os curiosos, apagam com extintores e chamam o guincho.
- **Alguém passou mal com o calor na rua:** a ambulância vem.

## Quem limpa depois

Depois de um tornado, de um furacão ou de um acidente, quando a polícia e o socorro já foram embora, chega uma equipe:

- o caminhão vem dirigindo pela rua, para perto, e a equipe desce e põe cones;
- recolhe os destroços **um por um**, varre, sopra as folhas e lava as manchas do asfalto;
- o carro destruído vai embora puxado pelo **guincho**;
- enquanto isso o trânsito passa devagar ao lado, um sentido de cada vez, e quem largou o carro com medo volta para ele quando tudo acalma;
- depois de tornado vem também a **vistoria**, com prancheta e fotos.

Se houver tiro por perto, a equipe foge e volta outra hora. Ela não trabalha durante missão nem com a polícia atrás de você.

## Bichos

São 56 espécies, cada uma no seu lugar, na sua hora, na sua estação e no seu clima:

- **praia:** gaivotas, maçaricos correndo com a onda, pelicanos em fila, fragatas, golfinhos e, nas noites de maio a outubro, tartaruga marinha desovando;
- **pântano e canais:** garças pescando, colhereiros, jacarés ao sol, lontras, cobras à noite, peixe-boi no inverno;
- **cidade:** pombos, pardais, gatos ao anoitecer, cachorros de rua, iguanas ao sol, guaxinins à noite;
- **campo e mata:** veados e javalis ao amanhecer, perus, coelhos, tatus, coiotes; onça-parda e urso são raros.

O bando levanta voo quando você corre e volta a pousar quando você para. Bicho morto atrai urubus. Frio de verdade derruba as iguanas até esquentar. Antes do tornado, as aves passam fugindo por cima de você. O mod não mexe nos bichos do próprio jogo.

## Gente com vida própria

**Moradores.** São 1.407, em 275 casas. Cada um tem nome e sobrenome, idade, casa, família, um de 25 empregos com turno e folga, um gosto e um jeito de ser. Fome, sede, sono e lazer mudam o que cada um faz, e a vida deles continua longe de você. Quem você cumprimenta sempre passa a te chamar. Se alguém morre, a casa sente falta, e um dia outra pessoa vem morar.

**Casais, famílias e avós.** Casais andam lado a lado, no mesmo passo, de mãos dadas, param na vitrine, jantam fora, se abraçam e dão um beijo no rosto. Pais levam o filho para a escola, para a praça e para a praia, e avós passeiam com o neto. Criança só aparece de dia, com a família, e nada a machuca: ao menor sinal de perigo a família vai embora.

**Todo mundo sente.** As pessoas da rua suam, andam mais devagar no calor e mais depressa no frio, procuram sombra, sentam, bebem água, cruzam os braços e correm da chuva para um lugar coberto. Cada uma aguenta mais ou menos.

**Cada um reage do seu jeito.** O alerta do tempo toca nos celulares da rua e as pessoas param para ler. Diante de um tornado ao longe, uma filma, outra corre, outra trava de medo; perto, todo mundo foge. Raio que cai ao lado assusta, ventania faz andar encolhido, sol bom depois de dias fechados faz sorrir, e quando a luz volta alguém comemora. Coragem, curiosidade e humor mudam de pessoa para pessoa. Rosto, gesto e voz são os do próprio jogo, e valem também para Jason e Lucia.

**Roupa conforme o tempo.** São 388 tipos de pessoa, cada um com os trajes que já tem no jogo: regata, bermuda e vestido no calor; calça, moletom e jaqueta na frente fria. Uns sentem mais frio que outros, então a rua nunca fica igual. Quem usa uniforme continua de uniforme. Jason e Lucia recebem um aviso quando a roupa não combina com o tempo e se trocam sozinhos ao acordar ou ao ficar em casa, com o que têm no guarda-roupa deles.

**Praia.** Gente chega, passa protetor, toma sol, lê, entra no mar, come e vai embora. Com raio, chuva ou bandeira vermelha, todo mundo sai da água.

**Trabalho de rua.** Coleta de lixo, obra na pista, jardineiros, companhia de energia, entrega de encomenda, carteiro, mudança, carro do sorvete com fila, vendedor de carrinho, placa giratória na calçada, fiscal multando e equipe de TV, que vai atrás de tornado, queimada e batida feia. Cada um no seu horário.

**Situações.** São 32, uma por vez, com hora, lugar e motivo: amigos que se reencontram, turista pedindo informação, pedido de casamento, aniversário, briga na porta do bar, batida leve, carro enguiçado, furto de bolsa, cachorro que foge, gaivota que rouba o lanche, protesto contra o aluguel, fila no caixa em dia de pagamento...

O mod não mexe em atendentes, na polícia nem em gente de missão.

## Economia

Todo dia tem preço de gasolina, de mercado, de hotel e de aluguel, desemprego, turistas e bolsa. Eles sobem e descem por um motivo: anos bons e ruins, alta temporada, feriado, geada, furacão.

E aparecem na rua: sacolas no dia de pagamento, corrida ao mercado antes de um furacão, prateleira vazia depois, mais pedintes quando o desemprego sobe, preço diferente em cada posto.

**O seu dinheiro não entra nessa conta.** Nada aqui cobra, paga ou mexe no save.

## App Notícias

O jornal **noticia o que acontece no seu mundo**: o tornado com a nota da vistoria, a queimada, o resgate, a luz que voltou, a festa, o protesto, o preço da gasolina e até a sua fuga da polícia. Em dia parado, traz matérias de serviço da época. Tem capa, mais notícias, dinheiro (com o gráfico de 30 dias da gasolina), trabalho e casa, agenda e a matéria inteira. À noite o fundo fica escuro.

| Botão | No app Notícias |
|---|---|
| ↑ ↓ | Escolhe a notícia |
| A | Abre a matéria |
| ← → ou LB / RB | Muda de página ou de matéria |
| B | Volta; na capa, fecha |

## Sons do mundo

Sino de igreja nas horas, apito de navio no porto (e a cada dois minutos na neblina), cigarras no verão, sapos à noite e depois da chuva, irrigador de manhã, cortador de grama ao longe, música do carro do sorvete, gerador e motosserra depois do furacão, alarme de carro com trovão em cima. Dentro de casa e do carro tudo chega abafado. Os arquivos de som foram criados para o mod; o alarme é o do próprio jogo.

## O corpo e as ruas

- **Passos no controle:** cada pé que toca o chão vibra na hora certa, com o peso do personagem e o piso (areia, madeira, metal...). Subida, areia fofa e roupa encharcada pesam no andar.
- **Tiro:** tranco na câmera, eco diferente em campo aberto, entre prédios e em lugar fechado, mira que balança com cansaço e susto, zumbido depois de muito tiro num lugar fechado.
- **Queda:** o tranco é do tamanho da altura. Se o personagem cair por dentro do chão, volta ao último lugar firme.
- **Sono, café, álcool, gripe e comida estragada** têm efeito no corpo. Carro parado no sol vira forno.
- **Pista molhada:** pior nos primeiros minutos de chuva; aquaplana acima de uns 85 km/h. Vento forte de lado empurra o carro.
- **Raios** caem de verdade nas tempestades. Perto de você é raro, e o carro fechado protege.

**Ferimentos.** Tiro, batida, queda, briga, mordida e fogo deixam marca no lugar certo do corpo. Corte sangra: o pequeno para sozinho, o grande precisa de curativo. Perna machucada manca e leva dias para sarar. O curativo é automático: fique parado alguns segundos em casa, na farmácia, no mercado ou no posto, ou use o kit médico do jogo. No hospital, uma enfermeira vem até você. Ferido feio na rua, alguém chama a ambulância. Nada é cobrado.

**Carro que dá problema.** Raro, cerca de um por hora ao volante: pneu fura, motor ferve no calor, bateria fraca na manhã fria. Desça e fique parado ao lado da roda para trocar o pneu. Se ficar na mão, espere perto do carro: o guincho vem e conserta ali mesmo, de graça.

## Sobrevivência

Fome, sede, sono e temperatura do corpo **aparecem nas barras que o jogo já tem**, sem HUD novo:

- **Vida:** bem alimentado, ela volta mais depressa; com fome, volta devagar e para no meio; sangrando, não volta.
- **Fôlego:** cansado ou com sede, enche devagar e não chega ao fim; no calor, no frio, encharcado ou mancando, acaba antes.
- **Rosto e corpo:** suor, cara de cansaço, vapor da boca no frio e uma dica curta do jogo quando passa do ponto.
- **Sol e sombra contam:** no sol direto o corpo sente até 5 graus a mais. Calor extremo por tempo demais pode dar desmaio.

**Liga e desliga no jogo:** segure **← e → juntos por 2 s**, ou aperte **Num \*** (ou **Alt + S**). A escolha fica salva. Com ela desligada, o clima e o resto continuam.

**Comer, beber e trocar de roupa não têm botão.** Contam:

- os lugares do próprio jogo: geladeira, máquinas, bebedouro, bar, comer sentado ou em pé;
- os itens do inventário do jogo, quando o personagem usa um;
- a comida assada na fogueira, que ele come sozinho quando está com fome;
- a roupa que ele está vestindo (leve, média ou pesada), lida do jogo.

O mod nunca põe itens na sua mochila e nunca mexe no seu dinheiro.

**Vida ao ar livre:** acampar no mato com fogueira, assar comida, dormir ao relento, seguir rastros e caçar, pescar com os peixes e as leis da Flórida, binóculo, sujeira no corpo e no carro, combustível, carregador elétrico e lava-rápido.

## Controles

| Controle | Ação |
|---|---|
| ↓ | Mostra no canto, por 10 s, o que dá para fazer no lugar |
| Segurar ↓ (1 s) | Ação do lugar: acampar (mato), dormir (perto da fogueira) ou pescar (beira da água) |
| Segurar ← | Interagir com o lugar mais perto (sentar, encostar). De novo para levantar. **Perto da fogueira: apaga** |
| Segurar → | Binóculo |
| **Segurar ← e → juntos por 2 s** | **Liga ou desliga o modo sobrevivência** |

Essas ações só valem a pé, parado, sem mirar, com o celular fechado e fora de menus. No carro as setas ficam com o jogo, e ↑ continua abrindo o celular.

| Teclado numérico | Notebook | Ação |
|---|---|---|
| Alt | Alt | Mostra o que dá para fazer no lugar |
| Num3 | Alt + 3 | Descansar |
| Num5 / Num6 | Alt + 5 / Alt + 6 | Comprar ou vender a casa onde você está (não cobra dinheiro) |
| Num7 | Alt + 7 | Tornado de teste, de F1 a F5 |
| Num8 | Alt + 8 | Boletim completo do tempo, com os alertas |
| Num + / Num − | Alt + = / Alt + − | Acampar ou dormir / pescar |
| Num , | Alt + . | Binóculo |
| Num / | Alt + / | Apagar a fogueira |
| **Num \*** | **Alt + S** | **Liga ou desliga o modo sobrevivência** |
| Home | | Interagir com o lugar mais perto |

## Opções

**No celular do jogo** (app Tempo, última página, **Ajustes**; ↑ ↓ escolhe, **A** muda): clima do mod; tempestades, tornados e granizo; furacões; maré; pista molhada e vento no carro; alertas no celular; sol forte e mosquitos; modo sobrevivência; sono, gripe e ressaca; morrer de fome, sede, calor ou frio; vibração do controle; roupa conforme o tempo; El Niño e La Niña; textos em inglês. O que você escolher lá vale mais que o arquivo.

**Nos arquivos**, no bloco `CFG` do começo de cada um:

| Arquivo | O que dá para mudar |
|---|---|
| `leonida_viva.luau` | Idioma, clima, tornados, furacões, combustível e o resto |
| `leonida_sentidos.luau` | Força da vibração, tranco da arma, eco, sons de vento e mar |
| `leonida_moradores.luau` | `por_perto` (8), `na_praia` (9), `na_rua` (6): menos gente deixa o jogo mais leve |
| `leonida_limpeza.luau` | Ligar ou desligar cada tipo de equipe e o guincho |
| `leonida_bichos.luau` | `bichos` (12 no máximo) e `grandes` (jacaré, javali, urso...) |
| `leonida_familias.luau` | `grupos` (2 ao mesmo tempo), `criancas`, `maos` (mãos dadas) |
| `leonida_situacoes.luau` | `pausa` (segundos entre uma e outra) e `ligadas` |
| `leonida_trabalho.luau` | Equipes, quem trabalha sozinho e TV |
| `leonida_carro.luau` | `frequencia` (0.5 = metade dos problemas) e cada tipo de problema |
| `leonida_ferimentos.luau` | Ferimentos, ambulância, enfermeira e dias para a perna sarar |
| `leonida_sons.luau` | `volume` e cada grupo de sons |
| `leonida_mar.luau` | Ondas na praia, água no muro, céu de furacão, coisas arrastadas |
| `leonida_natureza.luau`, `leonida_festas.luau`, `leonida_socorro.luau` | Ligar ou desligar cada parte |

## Limites, com franqueza

- **O tornado é feito com as peças que o jogo tem:** nuvem, vapor, poeira e destroços. Não dá para esculpir a nuvem do jogo livremente nem derrubar prédios e casas. Esse estrago aparece na vistoria, não na construção.
- **O mesmo morador pode aparecer com outro rosto** quando você volta mais tarde. A roupa ele escolhe pelo tempo.
- **No furacão,** os guarda-sóis e as cadeiras fixos da praia não podem ser recolhidos, e as janelas de alguns prédios continuam acesas no apagão: fazem parte do mapa.
- **O rosto da criança se repete:** o jogo tem praticamente um só modelo de criança. O carro do sorvete é o *food truck* do jogo, porque não existe outro.
- **As folhas das árvores não mudam com a estação.** O que muda é o céu, o mato seco, os bichos, os insetos, o mar e as pessoas.
- **Um mod destes não consegue** trocar o som original das armas, trocar a animação da mão na geladeira nem consertar erros internos do jogo e do launcher.
- **Comandos do jogo sem confirmação são testados na hora.** Se um falhar, só aquela parte desliga sozinha, e o `vise.log` diz qual foi.
- Não neva. Na Flórida real também quase nunca.

## Se algo der errado

1. O arquivo `vise.log`, na pasta do launcher, conta o que aconteceu. Copie antes de abrir o jogo de novo, porque ele recomeça a cada partida.
2. O mod vigia cada parte nova. Se o jogo fechar duas vezes logo depois de usar uma delas, só aquela parte fica desligada, e o log mostra `DISJUNTOR` com o nome.
3. Cada parte é um arquivo separado. Para desligar uma, mova o arquivo dela de `scripts` para `scripts\disabled`. Por exemplo: tirar `leonida_bichos.luau` desliga só os bichos.

## Arquivos do mod

| Arquivo | O que tem |
|---|---|
| `scripts/leonida_viva.luau` | O principal: clima, sobrevivência, lojas, casas, combustível |
| `scripts/leonida_tempo.luau` | Os apps Tempo e Notícias do celular |
| `scripts/leonida_noticias.luau` | A redação do jornal |
| `scripts/leonida_sentidos.luau` | Passos, peso, queda, tiro, eco, vento e mar |
| `scripts/leonida_moradores.luau` | Moradores com rotina, gente da rua e praia |
| `scripts/leonida_reacoes.luau` | Como as pessoas reagem ao tempo e ao que acontece |
| `scripts/leonida_roupas.luau` | Cada um se veste conforme o tempo |
| `scripts/leonida_mar.luau` | Ondas, água no muro e o furacão em volta de você |
| `scripts/leonida_limpeza.luau` | Equipes de limpeza, vistoria e guincho |
| `scripts/leonida_bichos.luau` | Os bichos |
| `scripts/leonida_familias.luau` | Casais, famílias, avós com netos e amigos |
| `scripts/leonida_trabalho.luau` | Trabalho de rua |
| `scripts/leonida_situacoes.luau` | As 32 situações |
| `scripts/leonida_economia.luau` | Preços, emprego, turismo e bolsa |
| `scripts/leonida_socorro.luau` | Bombeiros, ambulância e companhia de luz |
| `scripts/leonida_ferimentos.luau` | Ferimentos, curativo e hospital |
| `scripts/leonida_carro.luau` | Pneu, motor, bateria e guincho |
| `scripts/leonida_natureza.luau` | Queimada, sargaço e insetos |
| `scripts/leonida_festas.luau` | Datas especiais e fogos |
| `scripts/leonida_sons.luau` | Sons do mundo |
| `scripts/lib/leonida_*.luau` | Previsão, Pacífico, tornado, nuvem e funil, trânsito, gestos e rostos, trajes, corpo, realismo, vida ao ar livre, dados do mapa, textos em inglês e letras |
| `scripts/leonida_viva/` | Imagens e sons |
| `plugins/LeonidaMotor.*` | Peça pequena e opcional: cria carros já com dono e leva o volante (lido pelo mod WheelBridge) direto para o carro. O código está em `motor/`. Ajuste do volante: `plugins/LeonidaMotor.ini` |

## Créditos

- **Dados do mapa** (lojas, postos, casas, ruas, bairros, cenários, lava-rápidos, carregadores): ViceNet, licença MIT, © 2026 the ViceNet contributors.
- **Hospitais, oficinas, praças, parques, igrejas e portos:** *GTA VI Landmarks Data*, [gtadb.org](https://map.gtadb.org) e colaboradores, licença [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). As posições foram arredondadas e reorganizadas.
- **Nomes de modelos e formato dos comandos:** ScriptHook VI NativeDB (modpapi/scripthook-vi, CC BY 4.0), ragetools/vi-natives, [ragetools/vi-data](https://github.com/ragetools/vi-data) e o catálogo público [rage.tools](https://rage.tools).
- **Criação de pessoas e carros:** biblioteca `npc_director`, que vem com o VISE (MIT).
- **Como desenhar na tela do celular do jogo:** técnica descoberta por vise-trailer (bagelshootingvertigo) e Palmshift (Piixell), usada também pelo phone-kit (dazacode, MIT) e pelo Vice Living. O código daqui foi escrito para o Leonida Viva.
- **Portas de prédios:** se o mod *Open All Interiors* estiver instalado, os moradores usam a lista de portas dele. É opcional.
- **Ideias:** *Basic Needs* e *Dynamic Seasons*, do RDR2.
- **Meteorologia:** serviços de meteorologia dos EUA (NWS, SPC e NHC).

## Licença

MIT (veja [LICENSE](LICENSE)). Os dados de terceiros mantêm a licença deles (veja Créditos).
