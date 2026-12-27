<div align="center">

# 🌴 Leonida Viva

### O mundo do GTA VI, vivo de verdade.
### GTA VI's world, truly alive.

<a href="https://discord.gg/portheon"><img src="imagens/botao_discord.png" width="300" alt="Entrar no Discord: discord.gg/portheon"></a>
<a href="https://github.com/XAndromedaXR/leonida-viva/releases/latest"><img src="imagens/botao_baixar.png" width="300" alt="Baixar a versão mais nova"></a>

**[🇧🇷 Português](#portugues)** · **[🇺🇸 English](#english)**

Manual: [português](LEIA-ME.md) · [English](README.en.md) | [O que mudou / Changelog](MUDANCAS.md)

</div>

<a id="portugues"></a>

## 🇧🇷 Português

Mod para o **modo história do GTA VI** que deixa Leonida viva: clima de verdade, tornados e furacões, moradores com nome e rotina e um jornal que conta o que acontece no seu mundo.

![Tornado F3 perto da cidade](imagens/tornado_f3.jpg)

> Mod de fã, gratuito e sem ligação com a Rockstar Games ou a Take-Two. Não traz arquivos do jogo.

### Do que você precisa

- GTA VI **1.0.2.1** no PC
- Qualquer launcher com **VISE 0.9.5 ou mais novo** (recomendado: 1.1.0)

**Feito para todos os launchers com VISE:** VIctory Suspect, Vodka, Tequila, Anachronic, Kelvaroq, Coroq e outros. Foi desenvolvido no VIctory Suspect 2.4.0. Usa outro? Conte como foi no [Discord](https://discord.gg/portheon).

### Como instalar

1. Faça uma cópia do seu save. Feche o jogo e o launcher.
2. Baixe `LeonidaViva-2.1-Completo.zip` na [página da versão](https://github.com/XAndromedaXR/leonida-viva/releases/latest) e extraia.
3. Clique com o botão direito em `INSTALAR-TUDO.ps1` e escolha **Executar com o PowerShell**. Ele acha sozinho o VIctory Suspect e o Vodka.
4. O Leonida Viva é instalado primeiro. Depois aparecem os outros mods, um por um: responda **S** nos que quiser e **N** nos que não quiser.
5. Abra o jogo. No celular aparecem dois apps novos: **Tempo** e **Notícias**.

**Em outro launcher**, abra o PowerShell na pasta do pacote e indique a pasta que tem o arquivo `vise.ini`:

```powershell
powershell -ExecutionPolicy Bypass -File .\INSTALAR-TUDO.ps1 -Pasta "C:\pasta\do\launcher"
```

**Só o Leonida Viva:** use `1-leonida-viva\instalar.ps1`. **Para tirar:** `1-leonida-viva\desinstalar.ps1`.

### Como ligar e desligar as opções

<img src="imagens/opcoes_en.jpg" width="100%" alt="Página Ajustes do app Tempo, com os textos em inglês">

Tudo pelo celular do jogo:

1. Abra o celular e entre no app **Tempo**.
2. Vá até a última página, **Ajustes**. **← →** ou **LB / RB** trocam de página.
3. Escolha a opção com **↑ ↓** e aperte **A** para ligar ou desligar. **B** fecha o app.

No teclado: setas, **Enter** e **Backspace**. Na imagem, a página está com os textos em inglês.

A mudança vale na hora e fica guardada. Só o idioma pede para reabrir o jogo.

| Opção | O que ela controla |
|---|---|
| El Niño e La Niña | **A** passa pelos casos. *Vida real* muda sozinho, ao longo dos anos |
| Clima do Leonida Viva | O clima de Miami. Desligado, o jogo escolhe o tempo |
| Tempestades, tornados e granizo | Tempo severo |
| Furacões | Furacões na temporada, de junho a novembro |
| Maré que sobe e desce | Maré e ondas |
| Pista molhada e vento no carro | Pista lisa, aquaplanagem e vento de lado |
| Alertas do tempo no celular | Alertas e o panorama do dia |
| Sol forte e mosquitos | Queimadura ao meio-dia e mosquitos no fim da tarde |
| Modo sobrevivência | Fome, sede, energia e temperatura do corpo |
| Sono, gripe e ressaca | Noites sem dormir, gripe, café e álcool |
| Morrer de fome, sede, calor ou frio | Vem desligado |
| Vibração do controle | Vibração leve, como a do trovão perto |
| Roupa conforme o tempo | Jason e Lucia se vestem conforme o tempo |
| Inglês (ao reabrir o jogo) | Textos do mod em inglês |

**As outras partes do mod:** cada uma é um arquivo separado. Para desligar uma, feche o jogo e mova o arquivo dela de `scripts` para `scripts\disabled`. Para ligar de novo, traga o arquivo de volta para `scripts`.

| Arquivo | Parte |
|---|---|
| `leonida_moradores.luau` | Moradores e gente na praia |
| `leonida_familias.luau` | Casais, famílias e avós |
| `leonida_trabalho.luau` | Trabalho de rua |
| `leonida_situacoes.luau` | As 32 situações de rua |
| `leonida_reacoes.luau` | Reações ao tempo e ao que acontece |
| `leonida_bichos.luau` | Bichos |
| `leonida_natureza.luau` | Queimadas, sargaço e insetos |
| `leonida_limpeza.luau` | Equipes de limpeza, vistoria e guincho |
| `leonida_socorro.luau` | Bombeiros, ambulância e companhia de luz |
| `leonida_ferimentos.luau` | Ferimentos, curativo e hospital |
| `leonida_carro.luau` | Pneu furado, motor quente e bateria |
| `leonida_festas.luau` | Datas comemorativas e fogos |
| `leonida_economia.luau` | Preços, emprego e bolsa |
| `leonida_sons.luau` | Sons do mundo |

### O que tem no Leonida Viva

#### 🌦️ Clima
- App **Tempo** no celular, com dez páginas: agora, 24 horas, 7 dias, sol e ar, praia e maré, tempestades, estação, Pacífico, alertas e ajustes
- Clima de Miami mês a mês: pancadas de verão, frente fria, neblina e estações
- El Niño, La Niña, os dois "super" e ano neutro
- Raios, e trovão que chega atrasado conforme a distância
- Maré, ondas, ressaca, maré-rei e bandeiras na praia

#### 🌪️ Tornados F1 a F5
- Só nascem quando o tempo favorece: ar úmido e instável, nuvem baixa, um gatilho e vento que gira com a altura
- Descem da nuvem do próprio jogo. Alguns vêm escondidos na chuva; no mar, formam tromba-d'água
- A nota sai depois, na vistoria do estrago, como na vida real
- Para ver um na hora: **Num7** ou **Alt + 7**

#### 🌀 Furacões de categoria 1 a 5
- Aparecem na previsão 5 dias antes e podem desviar
- Na véspera, alerta no celular, fila no posto e praia fechada
- Depois, vento, mar subindo, apagão, o olho e dias de limpeza

#### 🌿 Natureza
- 56 espécies de bichos, cada uma no seu lugar, hora e estação
- Queimadas, queima da cana, poeira do Saara, sargaço e insetos da época

#### 👥 Gente
- 1.407 moradores em 275 casas, com nome, família, emprego, gosto e jeito próprio
- Casais, famílias, avós com netos e gente na praia
- Reações com rosto, gesto e voz ao calor, ao frio, à chuva, ao raio, ao tornado e ao alerta no celular, também em Jason e Lucia
- 388 tipos de pessoa com roupa conforme o tempo
- Trabalhadores: lixo, obra, jardim, luz, entregas, correio, mudança, sorvete, vendedores, fiscal e TV
- 32 situações de rua: pedido de casamento, turista perdido, batida leve, furto, protesto e outras

#### 🏙️ Cidade
- App **Notícias**: um jornal com o que acontece no seu mundo
- Economia que muda todo dia (gasolina, mercado, hotel, aluguel, emprego e bolsa), sem mexer no seu dinheiro
- Bombeiros, ambulância, companhia de luz, limpeza, vistoria e guincho
- Ano-Novo e 4 de julho com fogos, Natal, Halloween, carnaval de rua e outras datas
- Sinos, navios, cigarras, sapos, irrigador e outros sons

#### ❤️ Corpo, carro e ar livre
- Fome, sede, sono, calor e frio nas barras do próprio jogo, sem HUD novo
- Ferimentos no lugar certo, curativo automático e hospital
- Passos e tiros sentidos no controle, com eco
- Pista molhada, aquaplanagem, pneu furado, motor quente, bateria fraca e guincho de graça
- Combustível, carregador elétrico e lava-rápido
- Acampar, fogueira, caçar, pescar e binóculo

Textos em **português e inglês**. Os ajustes ficam na última página do app Tempo. Todas as teclas e detalhes: [manual em português](LEIA-ME.md) | [English manual](README.en.md).

| | |
|---|---|
| ![Tromba-d'água vista da praia](imagens/tromba_dagua.jpg) | ![Tornado F5](imagens/tornado_f5.jpg) |
| ![Tempestade no pôr do sol](imagens/tempestade.jpg) | ![App Notícias](imagens/noticias.jpg) |

### Os outros mods do pacote

O Leonida Viva funciona sozinho. Os mods abaixo são de outros autores e **não vêm dentro do zip**: o instalador baixa cada um da página oficial, só se você quiser, e confere se o arquivo chegou igual ao original.

| Mod | O que faz | Instalação | Versão testada junto |
|---|---|---|---|
| [Native First Person](https://github.com/0xAuro/NativeFirstPerson) | Primeira pessoa | Automática | 0.6.1 |
| [Open All Interiors](https://github.com/AvixWinner/open-all-interiors) | Abre prédios fechados | Automática | 1 |
| [Hair Control](https://github.com/Vausito/hair-control) | Cabelo solto ou preso | Automática | 1.0.0 |
| [Sorry Officer](https://github.com/keiranross/SorryOfficer) | Multas de trânsito | Automática | veja o aviso abaixo |
| [Surfnida](https://github.com/xuzxultue/Surfnida) | Surfe | Instalador do autor | 0.81 |
| [Real Florida Overhaul](https://github.com/ZBGC/Real-Florida-Overhaul) | Nomes, marcas e lugares reais | Instalador do autor | 3.0.0 |
| [Vice Living](https://github.com/pictoe/vice-living) | Casas, móveis, carros e negócios | Instalador do autor | 1.20 |
| [GTA 6 Custom Radio](https://github.com/kunaiss/GTA-6-Custom-Radio-Station) | A sua música no rádio | Instalador do autor | 2.0.2 |
| [WheelBridge](https://github.com/maruyamajin/wheel-bridge) com [ViceHook](https://github.com/0x000NULL/vicehook) | Volante, como o G29 | Siga o LEIA-ME do autor | 0.9.3 |

- **Versões novas:** o instalador baixa sempre a mais recente. Quando ela for mais nova que a testada, ele avisa.
- **Real Florida e Surfnida:** depois de instalar um deles, rode `2-outros-mods\ajustes_outros_mods.ps1`. Com isso, o bar do Real Florida fecha no furacão e esvazia no temporal, o céu que você escolhe no menu do surfe não é trocado pelo clima do mod, e o surfe deixa de apagar os barcos vazios do jogo.
- **Sorry Officer:** a versão atual ainda não foi testada junto. Uma versão antiga deixava viaturas demais na cidade, e as equipes do Leonida Viva paravam de aparecer. As multas saem do seu dinheiro no jogo; para desligar, use `pay_tickets = false` no arquivo dele.
- **Limite do VISE:** cabem 32 scripts na pasta `scripts`. O Leonida Viva usa 20; com todos os mods da lista, nas versões testadas, são 31.

### Limites conhecidos

- O mod não derruba prédios nem casas. Esse estrago aparece na vistoria e no jornal.
- No furacão, os guarda-sóis fixos da praia ficam no lugar, e algumas janelas continuam acesas no apagão.
- O mesmo morador pode voltar com outro rosto.
- Com versões antigas do VISE, o salvamento automático do jogo travou algumas vezes nos testes. Com o VISE 1.1.0 isso não aconteceu, mas os testes nele foram curtos: guarde a cópia do seu save.
- O jogo fechou sozinho uma vez, durante uma frente fria, e a causa não foi encontrada.

### Se algo der errado

- **Não apareceu nada?** No VIctory Suspect, deixe ligado o botão "Menu de mods no jogo", na aba Mods: é ele que liga o VISE.
- O arquivo `vise.log`, na pasta do launcher, conta o que aconteceu. Copie esse arquivo antes de abrir o jogo de novo e mande no [Discord](https://discord.gg/portheon) ou em [Issues](https://github.com/XAndromedaXR/leonida-viva/issues).
- Atualizou o launcher? Rode o instalador de novo.

### Créditos

- **Leonida Viva:** licença MIT.
- **VISE:** [letilav0](https://github.com/letilav0/VISE).
- **Dados do mapa:** ViceNet (MIT) e *GTA VI Landmarks Data*, do [gtadb.org](https://map.gtadb.org) (CC BY 4.0).
- **Nomes de modelos e comandos:** ScriptHook VI NativeDB (modpapi, CC BY 4.0) e [ragetools](https://github.com/ragetools/vi-data).
- **Os outros mods** pertencem aos seus autores, com a licença de cada um.

A lista completa de créditos está no manual. O código está na pasta [codigo-fonte](codigo-fonte); para instalar, use o zip da versão, que já traz as imagens e os sons.

---

<a id="english"></a>

## 🇺🇸 English

A mod for **GTA VI's story mode** that brings Leonida to life: real weather, tornadoes and hurricanes, residents with names and routines, and a newspaper that reports what happens in your world.

> Free fan-made mod, not affiliated with Rockstar Games or Take-Two. It contains no game files.

![Weather, News and Settings on the in-game phone](imagens/telas_en.jpg)

### What you need

- GTA VI **1.0.2.1** on PC
- Any launcher with **VISE 0.9.5 or newer** (1.1.0 recommended)

**Made for every launcher with VISE:** VIctory Suspect, Vodka, Tequila, Anachronic, Kelvaroq, Coroq and others. It was developed on VIctory Suspect 2.4.0. Using another one? Tell us how it went on [Discord](https://discord.gg/portheon).

### How to install

1. Back up your save. Close the game and the launcher.
2. Download `LeonidaViva-2.1-Completo.zip` from the [release page](https://github.com/XAndromedaXR/leonida-viva/releases/latest) and extract it.
3. Right-click `INSTALAR-TUDO.ps1` and choose **Run with PowerShell**. It finds VIctory Suspect and Vodka by itself.
4. Leonida Viva goes in first. Then the other mods show up, one by one: answer **S** (yes) for the ones you want and **N** (no) for the rest.
5. Start the game. Two new apps show up on the phone: **Tempo** (Weather) and **Notícias** (News).

**English texts:** the mod starts in Portuguese. Open the **Tempo** app, go to the last page, turn on *Inglês (ao reabrir o jogo)* and restart the game.

**On another launcher**, open PowerShell in the package folder and point to the folder that has the `vise.ini` file:

```powershell
powershell -ExecutionPolicy Bypass -File .\INSTALAR-TUDO.ps1 -Pasta "C:\path\to\launcher"
```

**Leonida Viva only:** use `1-leonida-viva\instalar.ps1`. **To remove it:** `1-leonida-viva\desinstalar.ps1`.

### How to turn things on or off

<img src="imagens/opcoes_en.jpg" width="100%" alt="The Settings page of the Weather app">

Right on the in-game phone:

1. Open the phone and start the **Weather** app.
2. Go to the last page, **Settings**. **← →** or **LB / RB** change pages.
3. Pick an option with **↑ ↓** and press **A** to turn it on or off. **B** closes the app.

On the keyboard: arrow keys, **Enter** and **Backspace**.

Changes apply right away and are saved. Only the language needs a restart.

| Option | What it controls |
|---|---|
| El Niño and La Niña | **A** goes through the cases. *Real life* changes by itself over the years |
| Leonida Viva weather | Miami's weather. When off, the game picks the weather |
| Storms, tornadoes and hail | Severe weather |
| Hurricanes | Hurricanes in season, from June to November |
| Rising and falling tides | Tides and waves |
| Wet roads and wind on the car | Slippery roads, hydroplaning and crosswind |
| Weather alerts on the phone | Alerts and the outlook of the day |
| Strong sun and mosquitoes | Midday sunburn and mosquitoes at dusk |
| Survival mode | Hunger, thirst, energy and body temperature |
| Sleep, flu and hangover | Sleepless nights, flu, coffee and alcohol |
| Die of hunger, thirst, heat or cold | Starts off |
| Controller vibration | Light vibration, such as nearby thunder |
| Dress for the weather | Jason and Lucia dress for the weather |
| English (after a restart) | The mod's texts in English |

**Other parts of the mod:** each one is a separate file. To turn one off, close the game and move its file from `scripts` to `scripts\disabled`. To bring it back, move it to `scripts` again.

| File | Part |
|---|---|
| `leonida_moradores.luau` | Residents and people at the beach |
| `leonida_familias.luau` | Couples, families and grandparents |
| `leonida_trabalho.luau` | Street jobs |
| `leonida_situacoes.luau` | The 32 street situations |
| `leonida_reacoes.luau` | Reactions to the weather and to what happens |
| `leonida_bichos.luau` | Animals |
| `leonida_natureza.luau` | Wildfires, sargassum and insects |
| `leonida_limpeza.luau` | Cleanup crews, damage survey and tow truck |
| `leonida_socorro.luau` | Firefighters, ambulance and power company |
| `leonida_ferimentos.luau` | Injuries, bandages and hospital |
| `leonida_carro.luau` | Flat tires, overheating and battery |
| `leonida_festas.luau` | Holidays and fireworks |
| `leonida_economia.luau` | Prices, jobs and stocks |
| `leonida_sons.luau` | World sounds |

### What's in Leonida Viva

#### 🌦️ Weather
- **Weather** app on the phone, with ten pages: now, 24 hours, 7 days, sun and air, beach and tide, storms, season, Pacific, alerts and settings
- Miami's weather month by month: summer showers, cold fronts, fog and seasons
- El Niño, La Niña, both "super" versions and the neutral year
- Lightning, with thunder that arrives late depending on the distance
- Tides, waves, rough surf, king tides and beach flags

#### 🌪️ F1 to F5 tornadoes
- They only form when the weather favors them: humid and unstable air, low clouds, a trigger and wind that turns with height
- They come down from the game's own clouds. Some are hidden in the rain; over the sea, they become waterspouts
- The rating comes later, from the damage survey, like in real life
- To see one right away: **Num7** or **Alt + 7**

#### 🌀 Category 1 to 5 hurricanes
- They show up in the forecast 5 days ahead and may change course
- The day before: an alert on the phone, lines at gas stations and closed beaches
- Then wind, rising sea, blackouts, the eye and days of cleanup

#### 🌿 Nature
- 56 animal species, each in its own place, time and season
- Wildfires, sugarcane burning, Saharan dust, sargassum and seasonal insects

#### 👥 People
- 1,407 residents in 275 homes, with a name, family, job, tastes and personality
- Couples, families, grandparents with grandkids and people at the beach
- Reactions with face, gesture and voice to heat, cold, rain, lightning, tornadoes and phone alerts, for Jason and Lucia too
- 388 types of people dressed for the weather
- Workers: garbage, road work, gardening, power, deliveries, mail, moving, ice cream, street vendors, inspectors and TV
- 32 street situations: a marriage proposal, a lost tourist, a fender bender, a theft, a protest and others

#### 🏙️ City
- **News** app: a newspaper about what happens in your world
- An economy that changes every day (gas, groceries, hotels, rent, jobs and stocks) without touching your money
- Firefighters, ambulance, power company, cleanup, damage survey and tow trucks
- New Year's and July 4 with fireworks, Christmas, Halloween, street carnival and other dates
- Bells, ships, cicadas, frogs, sprinklers and other sounds

#### ❤️ Body, car and outdoors
- Hunger, thirst, sleep, heat and cold on the game's own bars, with no new HUD
- Injuries in the right place, automatic bandages and hospital
- Footsteps and gunshots you can feel on the controller, with echo
- Wet roads, hydroplaning, flat tires, overheating, weak battery and free towing
- Fuel, electric charger and car wash
- Camping, campfires, hunting, fishing and binoculars

Texts in **English and Portuguese**. Every key and detail: [English manual](README.en.md).

### The other mods in the package

Leonida Viva works on its own. The mods below are by other authors and are **not inside the zip**: the installer downloads each one from its official page, only if you want it, and checks that the file matches the original.

| Mod | What it does | Install | Version tested together |
|---|---|---|---|
| [Native First Person](https://github.com/0xAuro/NativeFirstPerson) | First person view | Automatic | 0.6.1 |
| [Open All Interiors](https://github.com/AvixWinner/open-all-interiors) | Opens closed buildings | Automatic | 1 |
| [Hair Control](https://github.com/Vausito/hair-control) | Hair down or tied up | Automatic | 1.0.0 |
| [Sorry Officer](https://github.com/keiranross/SorryOfficer) | Traffic tickets | Automatic | see the note below |
| [Surfnida](https://github.com/xuzxultue/Surfnida) | Surfing | Author's installer | 0.81 |
| [Real Florida Overhaul](https://github.com/ZBGC/Real-Florida-Overhaul) | Real names, brands and places | Author's installer | 3.0.0 |
| [Vice Living](https://github.com/pictoe/vice-living) | Homes, furniture, cars and businesses | Author's installer | 1.20 |
| [GTA 6 Custom Radio](https://github.com/kunaiss/GTA-6-Custom-Radio-Station) | Your own music on the radio | Author's installer | 2.0.2 |
| [WheelBridge](https://github.com/maruyamajin/wheel-bridge) with [ViceHook](https://github.com/0x000NULL/vicehook) | Steering wheel, such as the G29 | Follow the author's guide | 0.9.3 |

- **New versions:** the installer always gets the latest one. If it is newer than the tested one, it tells you.
- **Real Florida and Surfnida:** after installing either one, run `2-outros-mods\ajustes_outros_mods.ps1`. With it, the Real Florida bar closes for hurricanes and empties in storms, the sky you pick in the surf menu is not replaced by the mod's weather, and the surf mod no longer removes the game's empty boats.
- **Sorry Officer:** the current version was not tested together yet. An older one left too many police cars in the city, and the Leonida Viva crews stopped showing up. The tickets come out of your in-game money; to turn that off, use `pay_tickets = false` in its file.
- **VISE limit:** the `scripts` folder takes 32 scripts. Leonida Viva uses 20; with every mod on the list, in the tested versions, it is 31.

### Known limits

- Buildings and houses do not collapse. That damage shows up in the survey and in the newspaper.
- In a hurricane, the fixed beach umbrellas stay in place, and some windows stay lit during the blackout.
- The same resident may come back with a different face.
- With older VISE versions, the game's autosave froze a few times in tests. That did not happen with VISE 1.1.0, but those tests were short: keep your save backup.
- The game closed by itself once, during a cold front, and the cause was not found.

### If something goes wrong

- **Nothing shows up?** On VIctory Suspect, keep the in-game mod menu button on, in the Mods tab: it is what turns VISE on.
- The `vise.log` file, in the launcher folder, tells what happened. Copy it before starting the game again and send it on [Discord](https://discord.gg/portheon) or in [Issues](https://github.com/XAndromedaXR/leonida-viva/issues).
- Updated the launcher? Run the installer again.

### Credits

- **Leonida Viva:** MIT license.
- **VISE:** [letilav0](https://github.com/letilav0/VISE).
- **Map data:** ViceNet (MIT) and *GTA VI Landmarks Data*, from [gtadb.org](https://map.gtadb.org) (CC BY 4.0).
- **Model names and commands:** ScriptHook VI NativeDB (modpapi, CC BY 4.0) and [ragetools](https://github.com/ragetools/vi-data).
- **The other mods** belong to their authors, each with its own license.

The full credits are in the manual. The code is in the [codigo-fonte](codigo-fonte) folder; to install, use the release zip, which already has the images and sounds.
