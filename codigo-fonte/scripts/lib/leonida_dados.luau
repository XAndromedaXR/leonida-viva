-- Leonida Viva: dados do mapa e do mundo do GTA VI 1.0.2.1, lidos pelo script principal.
-- Ruas, bairros, lojas, cenarios, lava-rapidos e carregadores: ViceNet (Copyright (c) 2026 the
-- ViceNet contributors, licenca MIT). Animais e veiculos: nomes dos modelos do ScriptHook VI
-- NativeDB (modpapi/scripthook-vi, CC BY 4.0). Veja o LEIA-ME.
local D = {}

-- 2.206 ruas: codigo JOAAT do nome que o jogo informa -> nome
D.ruas = [[
0007036a Corsair Key
001333f8 Eris
0016bd7a Presídio Estadual de Leonida
001e8861 Endzone
002eacc3 Eletrônicos Krystal Inc.
003490c6 Frampton Islands
00352e82 Caravel Court
0054ed3e Paradiso Circle
005e1858 Distrito Lummox (sudoeste)
0070df99 2nd Street NE
007218cc Gabriella
00784794 McClane Ventilação
0079adbf Controle da ponte
007fb5bf Posto de Gasolina Xero
0091c90a Freshlite
00956781 Winfrey Castiglione
00a47dba Prairie Court
00c85765 6th Avenue NE
00d61f43 Joalheria Adelphia
00fd0115 Centro Automotivo Emilio's
011a96df Hog House
01221f9b Megamundo
01579654 Paradigm Drive
016aa531 Condomínio Tequesta
01a8302c Vice City
01b50adc Tratamento St. Vitus
01b8f4b8 Café Mamma Cita's
01c78726 Cafeteria Mariana's
01cfebc9 The Grain of Truth
01d4ac4f Controle da ponte
021ea465 Lado Sul
02219d3d Motel Starlet
026a27b3 Levelheaded Co.
028ab0bb Joyeria Empeños
02a5346e Freddie's Outlet
02e1823c Aurora Lane
037042ee Posto de Gasolina LTD
037a867e Distrito Decor Vice
037bfe8d Aichi
03821972 Manatee Basin
038b391b Fate's Brew
03b706ef Callus
03daf957 Acampamento Moonflower
0403134a Ferruccio Tucci
042adce1 Depósito
045e4e49 Navios Shoreman
0496b93e Gellhorn Outfitters
0497b26a Shady Grove Mall
049f4498 Fabricação JD's
04cc9409 Empréstimos Payday
04fb618d Aviação Autograph
050aa494 Zak's Liquor
05169cf6 Mamey Circle
0548aa68 The Grain of Truth
056baf36 Joalheria Legendary
056d4f32 Controle da ponte
056f8628 Mariposa Avenue
0577c773 US-183
057b5444 Olsen Paper Co.
059cc2a8 One Stop Liquor
05a6b919 Leaf Links
05bfcc26 Hotel Charleston
05f9a9ce Emerald Sweets
05fcc8f5 Balcão Chacey's
0603261c Motel Starlet
060b20de Oficina Qwick-Fix
062fe228 16th Street NE
06495b0a The Thirsty Wolf
0661aa33 Chestnut Drive
067b1e24 Mezzasega Espresso
06860857 Fazendas Bunch
06fda259 Loja da Marina
070b20df Bowsprit Street
0717b18b Apto. Neo Paloma
071a47a4 Joalheria Victoria Lee
072ce0e8 Emerald
07399db4 13th Street NO
074b2844 Pista de RC de Leonida
077f32c1 Quick Buck
078f8434 El Lado Soleado
07b40bd9 Glenwood Avenue
07d277a6 Gemini Tower
07e2dd84 Terminal N. D3 do Aeroporto de Vice City
07e577d0 Cell Phone Zone
08439ed9 13th Avenue SO
085116c9 Bistrô Promenade
0861c3f9 Suprimentos de Mergulho
0870ab54 D. Taylor e Associados
08758e60 Mineradora Carter Co.
0887c285 Luxx Artemis Heights
08ada788 Bullshark Lane
08d181ac Casa dedetização
09231685 Delegacia de Hamlet
092c4024 Little Cuba
0932e620 Estacionamento Jacaré do Aeroporto Internacional de Vice City
09393d7b Old Slipway Road
09430c48 Estacionamento Peixe-boi do Aeroporto Internacional de Vice City
09942c1d Pronto Art
09b0c195 Gifts 2 Go
09d74dce Cabelo e Estética L. S.
09e2e565 Hotel Charleston
09e83370 Hyde Island
09fc5130 Fenestra Plaza
09fc8f70 Depósito
0a0d6a5c Egret Lane
0a42496a Depósito
0a5652a0 Ocean Sound Road
0a6c8091 Garagem
0a9b32cd Hotel Annabelle
0a9efc43 Vice Re:Designed
0ad4c8eb Oficina Donnie's
0ad6b548 Condomínio Vice Seven
0ad8d4a5 Controle da ponte
0b15ba80 Pollo Diablo
0b3bc88d Apto. Juliet Terrance
0b3ecee6 Controle da ponte
0b5a2ffc Layin' Ink
0b6f297b US-10
0b90dfdb Apto. Nova Avalon
0bb35a7e Tantaroba
0bc67653 Estande de Tiro Griffin
0be04804 Omega Parkway
0c250f1a Café Mamma Cita's
0c29170b 10th Street SO
0c3d38e1 Cruiser policial
0c681632 Joyeria Empeños
0c72afd5 Old Chickesaw Road
0ca40ebc Parque de Trailers Paradise
0cddb634 Fortuna Street
0d179b18 Escalera Street
0d2ad8a4 Captain's Pier
0d7a2247 Pollo Diablo
0d7fe756 Hangar da Allied Air no Aeroporto de Vice City
0d99b615 13th Avenue NO
0db4c7a3 Controle da ponte
0de9eae3 Sweetbay Inn
0e21f218 20th Street NE
0e41037b Ozius
0e446d21 Sky Garage
0e464f28 Estaleiro Breakwater
0e5c6eff Go Postal
0e5e1aba Adega Paradise
0e60ce0d Arcadia Towers
0e6501e8 Controle da ponte
0e87f19b Depósito
0ea67c04 1st Street NE
0eae435f Oficina Ziggy's
0eb0c8c9 Magic
0eca590b Banco Fleeca
0f0f15e1 Shopping Sun International
0f4ae539 Subestação LPL
0f744424 _
0f8a22ab Pan Nuestro
0f9fb4cf Aminita Road
0fd83f47 Plush
0feb99fc Flamingo Parkway
1007cb18 Spoonbill Lane
1029dea0 Condomínio A. W.
104f4235 Juice Loose
105339a0 Motel Starlet
1064da91 Aichi
10782582 Terminal Aéreo Mile Zero
10d2d0c9 New Quay Plaza
10e99564 Estação da Força Aérea de Maroon Key
115ca76b Delights Cabaret
1163224f Warwick
1181a284 Blanc & Giroux
1198981b Craw Mama!
11ad76ea Apartamentos Park
11f9b245 8th Avenue SO
1215a787 Bobcat Key
121e65d9 Centro de Pesquisa Subaquático
123da69e Blue Lobster
124c2c60 Condomínio Vice Seven
12562cd0 Depósito
1282e94f Casa de Ópera Galina
12abbb3e The Vault
12ba157f _
12e6848c 2nd Street SE
12e9da11 Posto da Guarda
12ea1ef4 Country Club Capri
130b659a Hill Bill's
13150376 Casa do Jason
131b92d7 Coral Avenue
132ddc7a Táxi Paradise
1336d87a Manatee Basin
1343f925 Depósito Gray
13789c42 Basix
139174dc Dep. penitenciário
13b5fdb5 Tallaloko Lake Road
13b904d9 Papaya Lane
13d55ad4 Suprimentos de Mergulho
13debf6c _
13ea9f78 Status Auto Imports
140fb287 Laboratório de sintéticos
1413dce7 Posto de Gasolina Xero
141e64c0 Emerald Springs Drive
1424e63d 3rd Avenue SO
143ee579 Ever Free
144653d2 Athlete's
144922e4 Corpo de Bombeiros de Vice-Dale
14735ee8 Pães Torreri
14abbcf8 Koko Boulevard
14c23246 Resort La Costa
14eee34d Ferruccio Tucci
14ff57c2 Gloriana Key
150d6f6e Armamentos Biff's
1516bbd6 Sunset Drive
159f416b Lemon Street
15a1325d Uncle Jack's Liquor
15a60c43 8th Place NO
15d5998f Apto. Shiloh
15f0418d Stacks on Stacks
16116830 Leonida Truck Stop
161bc6df Dominion Ink
162909e4 Manutenção de Barcos Brooks
163f02bf Dolphin Drive
164314ab Terminal do Porto de Vice City
1649597e Millport
165ab7f9 Tribal City
1661a540 Zenith
16e761a0 Goliath Global
16e9048c Guarda Costeira Nacional
170c5aa6 Homeslice
17577b77 Área abandonada
1757e453 Hotel Y
178dee10 Game Horde
1798a170 Mina de Ouro MacAlister
17a1e963 Loja de Conveniência Poppers
17bdd3bf Uncle Jack's Liquor
17f0c382 Prosperity Street
1811754c Snoozing Manatee
1814ede1 Timeless Peculiars
18254b2c Riverview Drive
1845c93f Empréstimos Cash Flow
186b4caa Grasshook Tattoo
18ade371 Autopeças FUPO
1920cb35 Alligator Pear Lane
195e644d Glazed & Confused
198dca68 Calypso Avenue
19a13ee8 Terminal Aéreo Mile Zero
19acafd2 Crescent Court
19aff223 Hickory Road
19dece3c Eletrônicos Best Priced
19f0e1f9 Chastity Avenue
19ff7716 Podreira
1a16a049 Marina do Brian
1a2760b4 Salão Continental
1a2e7247 Taco Bomb
1a5cb372 13th Street SO
1a9b76a3 Sound4Sound
1ab66ca1 Taco Bomb
1b0c58f7 Subestação LPL
1b2eabd1 Central de Vale Pelican
1b3b2b1a Hamlet Plaza
1b6537b3 Huevo Street
1b764108 Haymarket
1b7a7441 Presídio Estadual de Leonida
1bd3ea43 Eberstark Inn & Eatery
1c023475 Tanglewood Lane
1c1fdd7f Bar do Dunk
1c2739c9 Centro de Serviços do Willie
1c3eb529 Resort La Costa
1c6edb45 Emerald Springs
1c73940f Estação de Tratamento de Água
1c807ed1 Fazendas Land of Plenty
1c9b6a82 Arcadia Towers
1cbd0573 Subestação LPL
1cdcff04 Açaí Dreams
1cea5830 Thompson Court
1d1575e8 Vice Auto Customs
1d1bb45c Delamore Drive
1d44fa85 Barbearia Cpt. Starlings
1d4cf520 Pista de Gellhorn
1d6e4e81 Starfish Way
1da45442 Motel Starlet
1dbf2d55 Delegacia de Vice-Dale
1dcee6a6 Beaumont Avenue
1e24dbe0 Armas Tequesta
1e614a5a Hotel Kimberley
1e7b89db Marbles
1e7eeb25 Vice Soluções Administrativas
1e827cd1 _
1e9c64fc Aquário de Vice City
1ec70091 Oficina Nova
1f7085cc Artigos de Caça Richardson
1fc454ca Taco Bomb
1fd80407 Controle da ponte
1feaf65a Stock 305
20158cfa Manutenção de Barcos Brooks
20213f50 Apartamentos Ivy
2032c3fc Eco Box
20a8ddf5 Café Mamma Cita's
20af172a 10th Street NE
20babc84 Controle da ponte
20e98876 Reno Auto Choice
2105cb93 Monte Hailes
2128757a Waterway Coastal
21364ca6 17th Avenue NO
219f4bb9 Café Down Time
21b24b80 Pawn & Gun
21b6b735 Barraca de frutas de Leonida
21dd79d9 Correios dos EUA
21e039e1 Controle da ponte
21e4a8ce Depósito
22213be5 Gallery 84
22347d3e Posto de Gasolina Xero
223b74ba Cunningham Drive Sul
22417a5a Centro Médico de Capri
2252c75c Los Bollos
2290e6b8 Juice Loose
22ce82e9 Presídio Estadual de Leonida
22f5552c Sushi e Cozinha Tailandesa Chang
22f6a354 2nd Avenue NO
2342ae61 Taco Bomb
2355b5bf Ricardo's
2384c525 Waves
238a7400 Grayson
2394b50d Greenwood Tower
23cd6242 Dawghouse Tattoos
23e39b49 Estacionamento Jacaré do Aeroporto Internacional de Vice City
23f000a9 Hotel Y
24054192 Cafeteria La Madre
241a8eae Condomínio A. W.
242edded Powerstation Road
244de506 Banco Sinfrontera
245ab195 Residência
245ec27f Slinger
24743a99 Torre de telecomunicações
249e3e8d Hospital St. Vitus
24c051a4 Depósito
24ca57e6 7th Avenue SO
24e4cff0 Mariscos e Soul Uncle Otis
24ed7e2a Posto de Gasolina 247
24f6e1d5 Laboratório de sintéticos
24f96c4e Permit Keys
252fe1c6 Terminal Aéreo Mile Zero
254d5c43 Milano Causeway
25515d6b Sabal Circle
25518582 El Joven Boulevard
2553a161 Heathcliff Heights
258d5fc4 Pizzaria Skully's
25a844f6 Passarela do Aeroporto de Vice City
25c16b86 Goose Key
25c3efda Pollo Diablo
2629ff89 Depósito
266bbada 4th Street NE
266c82b0 Callus
267bea6d MAFL
26c7a76d Departamento de Tratamento de Água
26c85ab6 6th Avenue SO
27310d25 Swamp Cabbage Road
275a37f1 Cutz Transversal
276ae7c9 1st Court NE
27832076 Controle da ponte
27d36c15 Maze Bank
27d96106 Murphy's Luck Tattoos
27e48ad0 Posto de Gasolina Xero
2830af20 2nd Street SO
284d91c9 Southwind
2891fae1 Galpão abandonado
28a93977 Terminal do Porto de Vice City
2925d334 Indigo Street
293576b1 Grãos Ambrosia
293907e8 Mezzasega Espresso
294a6f0d Pigeon Plum Road
29760ad1 Centro de recuperação
29a00adf Fazenda Walker
29a17eab Baypoint Road
29baed8b Motel Starlet
29c2ee67 12th Avenue NO
29deedec Condomínio de Luxo P. B.
2a10d28c Reparos Náuticos W. M.
2a39ccf0 Oleta's Liquor
2a420a40 Tasty Temaki
2a6ca3e8 Sweetbay Inn
2a74cc7a This / That
2a997f46 Posto de Gasolina 247
2aa600b8 Penny Bun Street
2aad8a8f We Have Shoes
2ac46cd5 Lookout Lane
2adef0f3 Fazenda Shellard
2afe50fa _
2b4bea3c Barracuda Way
2ba88d00 Hotel Y
2bce8ad2 Departamento de Água de Vice-Dale
2be27398 Inkomplete Tattoo
2c02f0ff Motel Starlet
2c0852e9 MID
2c145ca4 Conglomerados Apollo
2c5864ba 14th Avenue NO
2c71da5e Apto. Harper
2c7748f7 Pegassi Residences
2cd1a01c Condomínio A. W.
2d042cf9 Motel Starlet
2d08fe55 BAWSAQ
2d2d22d2 Loja de bebidas
2d35ee0c Palladia Lane
2d586533 Galeria Origin
2d70f071 Salt Marsh Court
2d71435e Pista de Pouso Saunders
2da446c3 Estivadores do Porto de Vice City
2dda8021 247
2ddbf2a7 Santiago Avenue
2de5feaa Subestação LPL
2dec1cf3 Boliche Kingpin
2df5802e Condomínio Aurum
2e219198 Manatee's Rest
2e35477b Iscas e Peças Davey's
2e72dbf3 Apartamentos Ivy
2e977f96 Vespucci Island
2e9a2504 Laboratório de sintéticos
2e9b0f4b Depósito
2ebbdc30 12th Street SO
2ec645a8 Beach Please
2eee1bcf SR-25
2f00e83b 18th Avenue NO
2f0229fd Kahuna de Key Lento
2f4416e0 Switchback Point
2f53fd03 Langosta Street
2f60c492 Going Spare
2f7f6539 Banco Fleeca
2fa1a39a Controle da ponte
2fc5cf74 Arrow Gasoline
300ca31c Farmácia de Hamlet
307663a3 Deli Vegan VIVI'S
30fa1956 247
311edd2a Prédio da marina
31517898 Residência Privada
315939ff Hoopla Construções
3176097e Bump & Grind
31897895 Depósito da DTH
31f1fcd4 Marina Cpt. O'Malley
31f80b5e Fast Cash
32545ef6 Aeroporto Internacional de Vice City
32699b9c Apto. Beach Rose
32722a0d Hotel Sunlite
327d1f19 The Admiral's Treasure
3287211b Globe Oil
32aae6d0 Garagem do Vinnie
32c31ad7 Clube de Lama Caipiração
32d47871 Persistence Road
3320cbe9 Fazenda McKittrick
335283c8 Posto da Guarda
3396719c Rococo Rich
33b262ad Cubera Lane
33f06bca Posto de Gasolina Alpha
340061c2 Estacionamento Jacaré do Aeroporto Internacional de Vice City
3480e438 Hotel Kowaachobee
34a003b2 Hotel Chariot
34d010b9 Escritório LIC
34e2616b Podium Sports
3504590c Salão de Beleza Novia's
3509ef6e Pit Stop Dave's
35b94100 Gaivota Salgada
35bd2659 Vice Avenue Norte
35c4215f Iscas e Peças Hughie's
35d4aa15 Presídio Estadual de Leonida
35d8f379 Grand Majestic
35e49bf4 Jack & Trades
35e78490 Casa do Cal
361b31d5 Eager Beaver
366ad977 Base de Hidroavião J. F.
36b01f70 Palmis Liquor
36b3ad5b Goliath Global
36c0922b Bean Machine
36f52f75 Área Secreta da IAA
36fb544c Crowex
36ffa375 Los Bollos
370c7313 Posto de Gasolina 247
371bebc4 Bastion Street
373ba1ac Compass Marine
3757224f The Captains Cabin
376c5811 XTWN
376c6e79 Apto. Ocean Bay
378bac12 Peacock
379add19 Luxx Apollo Heights
379b88f0 7th Street SO
37b245a5 Sunbelt Highway
37d1681f Olde Stogies
3856a348 Peixaria Palmer
387e3d46 Break Inn
38907944 This / That
38b480c1 Pista de Pouso Wild Hog
38c21fb3 Controle da ponte
38c58b0c 5th Street SO
38f08633 Terminal N. do Aeroporto de Vice City
38faaf41 Presídio Estadual de Leonida
3924ad52 Ambrosia Liquors
395059a1 Olde Stogies
39508b50 Bargain World
3970113b Jackson Lane
39768bdc Terminal Aéreo Mile Zero
39790890 Departamento de Água de Vice-Dale
3987d0a1 Acampamento ilegal
39ab8c34 Zekes Gadgets
39c2f46e Portside Lane
39cc528a Suítes Waterfront
39d57eee We Have Shoes
3a13dc4c Pizza Pete
3a4507e5 Sloppy Molly's
3a56f929 Berçário Hazelwood
3ac02bd4 Righto Cash & Carry
3ae90115 Callus
3af3464a Controle da ponte
3b17db4d Controle da ponte
3b1c3cf3 Empréstimos Quick Buck
3b290f4b Motel Starlet
3b2a53c1 Ferro-velho Wyman's
3b6139d9 Bakunawa
3b8af1cd Veterinária Pet Pep
3ba0f64f Apartamentos Ivy
3bf4fc0c Motel Grayson
3c06fd04 Posto de Gasolina Xero
3c213635 Old Fort Road
3c3c6c40 Pollo Diablo
3c647389 Alpha Sports
3c64a435 Grisette Avenue
3ca00edb Arowana Street
3cad7c7b Controle da ponte
3d030a5d Rusty Town
3d1baba9 Loja de Móveis Sem Marca
3d2e602d Subestação LPL
3d680a44 Parque Nacional do Monte Kalaga
3d68ace6 Hanson Aviation Inc
3dc6f666 Glazed & Confused
3df29865 Bayview Avenue
3e451cb4 Corked Wine Bank
3e9fed48 Estádio Aqua
3ea9f527 Concessionária Sunrise
3f0915ad Tidewater Drive
3f0c2d37 Tequesta
3f0d624b Bean Machine
3f48074e Padaria Rulo
3f499b99 Serviço de coleta de lixo
3fac7e11 3rd Avenue SE
3fb8728f Artigos de Caça Rusty Willis Jr.
3fc75c94 L.C. Discount Fashions
3fcdd714 Casa flutuante do Raul
3fce5973 Banco Gibson Brothers
400698c0 Salão Pearl
400b92e3 Birch Street
4010d3a4 Apartamentos Park
401b6131 Briarwood Court
406db8f2 Posto de Gasolina Xero
407a124c Emeline Causeway
407fbfc1 Rancho Broken Oak
408684a3 Café Orquídea
40cc8919 Praça do Lado Sul
41329ecf Penny Haus
4132d831 5th Avenue NE
4142f7d6 Prédio LPL
416cd157 Fazenda McKittrick
4192ca10 Butique Marian's
419b7d5b Tidal Avenue
41a3a451 Maritime Court
41b57854 Mezzasega Espresso
41bf0bb0 Leonida Customs
41d65ac0 Controle da ponte
41f21df9 Motel Starlet
41f45f10 Estação de Tratamento de Água
41f91a22 Mahi Street
42349bb9 4th Avenue NO
423f59d3 Willow Avenue
42772ffa Barnacle Lane
4290a87c QG ShoreFront
42b041e7 Gelding
42dd28fb JDM International
42ee1373 Cruzeiros Royal Buffet
42fdc288 VYB
431cb6ac Beacon Circle
432e407b Open Water Outfitters
4334bdcb Despensa de Key Lento
43463f55 247
436443ff Sahara
436e8595 Calderone Avenue
4376c374 Torre de bombeiros
43b22ee2 The Bandana
43eb5bc7 Depósito
43f3c0ee Woodhatch
440e063c Nola
4419afa1 Super Friki Inc.
441abb35 Laboratório de sintéticos
44dfe87e 1st Street SO
454effb2 El Lado Soleado
45597896 Lombank
4576130a Endzone
45953b7f Pollock Family
45a0ce3c Laboratório de pesquisa
45da305b Maroon Key
45e81e70 Starling Port Lane
46128c88 6th Street NO
4643cf8a Iscas e Peças Hector's
4656858e Cassino de Vice City
4658dc08 Sailor's Rest
465f225c The Grain of Truth
46608215 Marina Manatee
467f80c6 Euroform Automotive
468e741d UTI St. Vitus
46de2357 Mallard Road
46f24383 Posto de Gasolina RON
479fd5e2 Brechó Hamlet
47a073b9 Circles of Hell House
47e5ed56 Madeireira Rushwood
47ff28db Lava-rápido de Hamlet
48041a41 2nd Street NO
480dfdda Domestic Timbers
48424ef0 Presídio Estadual de Leonida
4843852a Callus
487c5e29 Kowalski
489735d8 Bean Machine
48a63592 Grãos Ambrosia
48c30baa Fairview Drive
48cd0ce6 Thompson Avenue
48e88d0d Caminos Associates
490fd213 Presídio Estadual de Leonida
49124390 Farmfix
4919f125 Suítes Waterfront
492d15b5 Big Pine
49377ef4 Rideout Customs
4949c23f Telhados Diablo
495a2c6d Harbor Sound Drive
495f5181 Discovery Street
496eabd6 Pegassi Residences
49b1a707 Harmony Drive
49b1fc9c Apto. Archipelago
49bbba64 Farmacia Tu Salud
49ccb925 247
49d4c2cc Vice Presentes
4a1141e5 Catalan Key
4a2cea0c Chido!
4a42bcd3 Lojinha Edin 99
4a4636c2 Motel Plaza Island
4a610161 Delphino Circle
4a82010f Apto. Lado Del Rio
4aa64373 Defeeted
4ab6534c Tattoo Co. do Centro
4abf2e2d Loja de Penhores Avery
4ace037f Básica Living
4ad6feea Condomínio de Lofts de Bayside
4b47e441 Terminal N. D6 do Aeroporto de Vice City
4b55743c Manutenção de Barcos Brooks
4b604c97 Wash House
4b69aeac Frutaria Tangelo
4b94b584 Atlantic Court
4b9fdc68 Apto. Nova Avalon
4bea2980 Basin Drive
4c05d604 The Vault
4c0d3c78 Podium Sports
4c48d460 Shore Drive
4c621c21 Motel Starlet
4c6bcc0c Marvin's Marine
4cc8c8ac Möod
4cca617a Otaria
4ce8307c Hotel Glamis
4cfa349b Peacock Bay Ink
4d172dd6 Setaria Way
4d5aa5f8 Gabriel Wexler
4d734264 Teatro Spire
4d81a129 Coco Vie
4d83786d Catalan Way
4d85b589 Corpo de Bombeiros 9
4d8ccdac Driscoll Tower
4d97315e Laguna Lane
4db60ffe Parque de Trailers Sunrise
4dba7875 Culinária Valentín's
4e05c379 Posto de Gasolina RON
4e21ab87 9th Avenue NO
4e28a133 Alderney Joe's
4e84d7e4 Bayside Drive
4ea22586 Laboratório de sintéticos
4eacb220 Asian Fusion
4eda1805 Aeroporto Internacional de Vice City
4f0ab5b0 Sassafrass Road
4f1f9989 Goliath Global
4f355c6c La Villette
4f47315a Mango Circle
4f715cd5 Jupiter Road
4f71f4af 3rd Avenue NE
4f7abe47 Estação de Tratamento de Água
4f83ac1a Willie Caolho
4f843b72 Condomínio D. B.
4fa29cd1 Kindly Way
4fdf52ff Hog Stars
502762ad Barraco dos Kingfishers
5039fb9b Estação de Tratamento de Água
504b392f Powr Btms
505750d3 Subestação LPL
50b3d9bf Controle da ponte
50cb5209 Buckley Drive Leste
50ccfcf1 Banco Sinfrontera
50cfa389 Leroy's
50fe5cdb 4th Street SO
50febead Fresco
51449f01 Gellhorn Avenue
515364dd Batten Ilayda
517b1302 Hotel The High Life
5183b2c1 Vila Abajo
5192aa91 Tequesta Strip
51945746 El Xolo
51d53401 Goode & Wilde
520d6cd3 Apto. Nova Avalon
52305c77 Eletrônicos Belville
524f2ee5 Bogwood Road
5286a657 Tabacaria Estaleiro
528f206a Azelia Street
53246127 Vice Avenue Sul
5343b41e Depósito
535498cc Warwick
53729db4 Estação de Metrô de V. C.
53826a07 Salão Unissex Sara's
5390caef Brechó Aline's
5391bd09 Hotel Akio
53989ec5 Skala
539b139a Depósito
53b62624 9th Street SO
53ccf233 Shopping Centro
53dd41f8 Yuma Taco
53f8a8d9 Spirea Lane
540f41d7 6th Street SO
54104235 Motel Starlet
54107034 Hotel e Spa Banner
542d4b38 Depósito Black B. E.
54553ffa 9th Street NO
545b01cf Feirinha Tisha-Wocka
5465b186 Go Postal
547b332f 3rd Street NO
5497667a Presídio Estadual de Leonida
549ce670 Freshlite
54a6bbed Seafoam Drive
54c3c91d Fircroft Capital
54f46675 The Vault
5525a11a Balcão Burger Shot
552c5937 Kronos
553707c4 27th Street NO
554eb7c2 19th Street SO
5551fe94 Effluvia
5559fe36 Apartamentos Park
556bc958 Posto de Gasolina Xero
557d8652 Gabriella
557ef83f Fazendas Land of Plenty
558798c2 Bean Machine
55882951 August Lamar
558a4443 Rialto Way
55a67ece Estacionamento Jacaré do Aeroporto Internacional de Vice City
55b02bc3 6th Street NE
56072632 Northside Avenue
560b44f3 Mercadinho Ramon's
562ed6fc Ambrosia
5634391f Médium 3rd Eye
5636730f Schlott Construções
5695ce01 Peewees
56a8fd36 Posto de Gasolina Xero
56d3d095 Oficina Peterson's
56d82242 Taverna Shoreline
56fd5906 Riverbend Road
5719c72c Apto. V.C. Heights
57514c40 Alpha Sports
5776b692 Controle da ponte
5790ee23 _
57992da0 Escritório P&D Badger
57f99dd8 Estúdios Steamy
581238e2 Sipster
5821919b Depósito A. C.
58276625 Joalheria Montoya
58344214 Gulf Street
583f567d Grassrivers
586cb061 Slinger
589a8879 Centro Cellerica
589d7899 The Fitz-Gerald
59313cd4 Refinaria Xero Draper
59ad463b Centro Automotivo Emilio's
59f0b16d Ironside Bridge
59fd6446 Fazenda Shellard
5a25c3bf Featherstone Islands
5a2e1c8c Lojinha Edin 99
5a3a91c0 Aichi
5a4085f5 Trawls Deep
5a4f511e Fortuna Street
5aaf6a1d Globe Oil
5ab16897 S. P. Construções
5ab512f4 Madeireira Rushwood
5b0f3180 Sit Tight
5b6f98af Padaria Bake & Bite
5b7b5584 Mercado Blessed
5b7e60b9 Estação Climaco
5b91ac48 Platypus IV
5bbb37bd Mercearia Redshaw's
5bbc54f7 Saint Attaway Islands
5bcafbd9 Easy Inn
5bdd3fdd Harrison Harbor
5be64429 Veterinária Pet Pep
5bf6a48c Velo Fino Drive
5c2855bf Distrito Vice-Dale (sul)
5ca0d11a Goliath Global
5cc27c9b Avery Allen & Co.
5cce5137 Cedar Banks Road
5ce64f5b Stillwater Path
5d4c17fe 3rd Avenue NO
5d5a53b0 Automotiva Estaleiro
5d6f6c4a Bistrô Pompano
5d77523e 1st Avenue NO
5d7f8b93 Estação de Energia T.H.
5d87fc39 Wild Hog Point
5d92efea Carpintaria Samuel's
5d955794 Torre Litoral Sul
5d9c1b85 Boca de fumo no Lado Sul
5dbd489f 17th Street SO
5e0d2d2a Torre Kensinger
5e15538c Terminal Aéreo Mile Zero
5e25d44c Bayou
5e481b81 Suítes Waterfront
5e62d2f5 Grouper Lane
5eadf836 I-97
5ec4b159 Apto. Allapattah
5eec80d3 Ferro-velho Wyman's
5ef0ba37 Pousada abandonada
5ef8031c Snoozing Manatee
5f05701f Empréstimos Payday
5f0ce080 Pântano Buckskin
5f561071 Lombank
5f85e497 Posto de Gasolina Xero
5fb0a595 Base de radar M.
5fc666fa Apto. Vista Al Mar
6023f465 Pit Side Grill
602464b4 Arrow Gasoline
605282e1 Gemini Tower
60590cae Iscas e Armas Chuck's
60abff4a Cargo Road
613340d4 The Cheeky Mutineer
613a8067 Seabell Avenue
615e2f00 Excelsior Plaza
61acd55e The Baker's Rack
61f26182 This / That
623b45c0 In House
626ebec2 Descontos Sarena's
62873baf Banco Fleeca
62a99455 Arena Sahara
62c2f838 CBA Independent
62c4f5ae Olsen Paper Co.
630e7898 Versal Marine
63173eaa Oomph!
63188c2b Hotel Charleston
6327acec Taverna Jacob's
632d50a1 Frogswater
63328211 Serraria Stone Hills
6333af4e Armamentos Barrage
634a45cd Depósito da DTH
63d27243 Distrito Lummox
63e6e23f Alfaiataria Miller & Sons
64080934 Hangar de barcos
642ce5eb Tratores Ambrosia
644bdd5e Arrow Gasoline
64575c56 17th Street Exit NE
6481e1e0 Hamlet Traders
64ae7468 Sweetbay Road
64ca07ff Presídio Estadual de Leonida
64ca57d4 Cais Caruso
64d1d9d4 Quiosque
650173bd Posto de Gasolina RON
65061f38 Meadowlark Road
65234497 Aeroporto de Vice City, 2853
65346c52 Orlov Logistics
65571770 Barraco dos Kingfishers
6578264e Posto de Gasolina Xero
6581016f Bugners Getaways
659aff84 Hotel Y
65b60e45 Chacey's
65d0e55a Yucatan Court
65dcd620 Laboratório de sintéticos
65ffc761 Shopping Belville
6645db9d Circular do Aeroporto Internacional de Vice City
6645e37a Loggerhead Road
665cef97 Black Eagle
6699fdb2 Alpha Sports
669ddf6b Hotel Albany
66c98a1f The Vault
66da0437 Trotman's
66dd34ba Pfister Design
66eee67e Pollo Diablo
66fb4cae Marina Vista Circle
671e6f46 Alpha Sports
6725f9f0 Schlott Construções
672a1db8 Volcano Coffee Co.
6772f343 Ever Free
67790ab8 Old Reef Road
679b0a4e Joalheria Ayoka
67a686e7 Fazenda Walker
67a9e0ff Harbor View Court
67c07ff3 Azalea Street
67d2087c Posto de Gasolina Xero
67d23c44 Marlin Motors
67d5df65 G. Gemstone Plaza
680108f7 Apartamentos Ivy
686869ff Ibis Lane
68c8912c Presídio Estadual de Leonida
68cf2186 Arrow Gasoline
68d81708 Apto. Nova Avalon
68e20fbc VYB
6916901c Dale's Shopwell
692223b8 Art By Alice
693787e4 Gator Shack
69435cbf Northbrook Drive
6948f11f Minimercado Vetiver
694df01a Sharktooth Island
69c1829d Porto de Vice City
69d9f122 Distrito Vice-Dale (oeste)
6a00ae38 Fazenda McKittrick
6a27f7aa Posto de Gasolina Xero
6a46cd9c Go Postal
6a68ea6c Coconut Cove Court
6a9a3f60 Milk King
6aa559fb Delights Cabaret
6acaf9f7 Shopping Bounty Plaza
6aeeb343 1st Street SE
6af6eb8b Depósito Lado Sul
6b06ce1e Pasto Hillcroft
6b0c2aa2 Depósito
6b6369a7 Concessionária
6b69d0f7 Atlantic Avenue
6b769eb7 Burger Shot
6b9f0b53 Alderney Joe's
6bc11a50 Controle da ponte
6bc407d3 Apto. Allapattah
6bcd0234 Distrito Leonard
6bd2c7a2 Loja de Surfe A&L
6bdf9d9e Estaleiro Overkeel
6bf5ee1b Booty Road
6c006a72 Lowballers Customs
6cbf3a78 Samba Place
6ce50310 Posto de Gasolina RON
6d4a11f8 Tucker's Citrus Farms
6d6e5974 Cirque de Cuisine
6dbdde58 Hog House
6df98a31 Centro de Dados Badger
6e230eda Lock 'N' Store
6e5155d2 Psiquiatria Harper
6e5f3971 Aralia Court
6e6bf4be Laboratório de sintéticos
6ea3f5fa Loja de Penhores Buck's
6ede7595 Casa flutuante do Raul
6f220211 Depósito
6f37dbd0 Slinger
6f77bc3a Terminal Aéreo Mile Zero
6fa1dccf Pitchpole Road
6fa5efab Crude Islands
6fc984c0 Apto. Parlor
6fec67fb Depósito
7011cc87 Evoke
70207cc0 Clovis Way
706313fe Apto. Aguilar
706c7b56 Grey Matter
708c6c5b Urban Edge
70b426e6 Controle da ponte
70b9b501 Apartamentos Park
70d68ff6 Adega Paradise
7103ec8a Skeeter's
710e2a6b Reservatório Kalaga
7115a354 Cânion Manifest
7141a7af Snoozing Manatee
71be2326 Globe Oil
71d9f476 Torre de bombeiros
71f01990 Doigt d'Or
7213cb2f Hospital St. Vitus
72736800 Spectrum/Obistro
729719c3 Scarred Tattoo
72987ccb Rockledge Road
72da5b08 UTI St. Vitus
72db85e0 Cleo
72e08e0e Go Postal
72e54617 Peewees
72f05361 HotelCrastenburg
72ff9770 Salão Bellissima
7307b350 Represa
731b3232 Canoas e Caiaques de Key Lento
73290d36 We Have Shoes
735cfa38 Ocean Beach Liquor
7370a4b7 Quickscope
7371924e US-9
73738f2c Depósito
73740cf5 Empréstimos Payday
737e0ba2 Pedreira Breakwater
73baaa6f Hotel Manatee
73fddf7c Posto de guarda
74051aa0 Tribunal de Vice City
74420aea Casanova Island
74500cf5 Bean Machine
74538658 Nola
7468e3c7 Chalé Lake View
746e5c70 Globe Oil Fracking
74a299b7 Leonida Point
74c90684 Depósito Dome
74ca519c Pawn & Gun
74e37bf6 Bunker Presidencial
753b09c7 Posto de Gasolina RON
75581b26 I-297
7562e60f Canteiro de obras
759064bf Fresco
75c80636 Mortal Coils
75d61c42 Mezanino
75e29ddd Gran Calidad En Manutenção Náutica
760f560d Lagoon
761123bc Fazendas Sweet Taylor
76114366 Residência
767525c2 247
7675280b Fazenda Pierson
7677dadc Trouble & Strife
768c4a7e 4th Court NO
7697b287 Doigt d'Or
76d61217 Posto de Gasolina Alpha
76daf110 Vale Pelican
76ef0fc7 Domestic Timbers
76f6417a Apartamentos Park
77059be8 Serviço de coleta de lixo
77492d5a Country Club Capri
7754e8cd Sorrel Road
77692168 Limit Tower
776a066a Victoria Lane
776fd3c4 Taco Bomb
778d3582 Condomínio A. W.
77900dd5 Posto de Gasolina Alpha
77a3a383 Hotel Chariot
77c1f90a Club Monte Hailes
77ca1fbc June Importação e Exportação
77d889ee Slice City
781251f4 Pith Heads
78166580 Endzone
78692f48 Casa do Jason
78899890 Ancoragem de V. C.
7897adb5 Lembranças Shoreline
789f583e Alpha Tower
78a30152 Bean Machine
78b45864 Electric Boulevard
79032e92 VYB
7913f4dd Café Jakey's
793df2de 5th Street NE
796e6547 Grey Matter
797bf91d Confeitaria Poppy's
79b7af35 Hardin Road
79d7855a Harbor Cove Drive
79e3f153 Orchard Avenue
79ecfe5b Condomínios Borough
79eddeb6 Mercadinho Prince
79fff077 Baywood Road
7a0ba82c Tasty Temaki
7a4dfed4 1st Street NO
7a4e8768 Cedar Street
7a5001c8 3rd Court SO
7a85b18c Taco Bomb
7a8c2212 Aviação Autograph
7ab93050 Mariner's Highway
7adb6dc1 Lava-rápido de Gellhorn
7ae57cf4 MID
7ae7b251 Cafeteria Robusta
7aee9a22 Galpão de Lakeside Bank
7af31a28 TechPoint
7b12bf0b First Pointe
7b2a2f94 W.I.S.P.
7b2c820d Sugar Shack
7b4a9179 22nd Place NO
7b63eb59 Tim Vapid
7b6a752b Butique Moonstone
7b7157dc Thicket Lane
7bd92580 Estaleiro
7be70047 Aunt Zola's
7bf3c9ac Cospace
7c0310f4 Flamingo Island
7c0f4ab2 Oficina Qwick-Fix
7c91abb7 Hospital de Vice City
7ca270ea Bar Hoodwinks
7ca3786d Áudio Beta
7cac16f5 Apto. Hathaway
7cd8b18e MAFL
7d0ce7fc Posto de Gasolina LTD
7d7490fc Gunwale Lane
7d7c0d97 Seabreeze Lane
7d98115f Binnacle Street
7db6828a ShoreFront
7dc5a9a1 Royale Street Leste
7dce278e Key Lento
7e695463 Aviação Autograph
7e71e470 Locadora Rewind
7e73ace9 Mercadinho Quick Picks
7e76899e McClane Ventilação
7eb11495 Keelhaul Lane
7eebb53b Escritório da torre de rádio
7eff1c8b Mercado ¡Superprecios!
7f21fe8a Cospace
7f36f08e Snoozing Manatee
7f3afcaf Thorpe Aventuras
7f596557 Quadra Ondas
7f9de643 In House
7f9e29d6 Distrito Kelly
7fc985b8 Pães Torreri
7fd0781c Torre Seville
7fe9b935 Hair By Clair
7ff63d37 Presídio Estadual de Leonida
801c6cb8 Laboratório de sintéticos
802e4c58 Oficina New Wave
8033b5c6 Doigt d'Or
80729989 Powell's Construções
80731aa6 10th Avenue SO
807a6d93 Crockett Terrace
80bfd16b Central dos Grassrivers
80c17fac Woodland Whisper
80de4824 Condomínio A. W.
80fa0829 ShoreFront
811215cb Seaview Boulevard
8198a85e Apto. Venture
81b4ad7b Posto de Gasolina Xero
81dcbb60 Posto de Gasolina 247
81eb177d 19th Street Exit NE
81fe25e5 Armas Imprenta
82651cfe Controle da ponte
826be524 Chacey's
82842de4 Controle da ponte
82d53cdd 247
831e8f7f Mercadinho Ramon's
8326ff1d Lombank
8328c94f Whisler Motorsport
834c94e9 20th Street NO
835ac35a Hargrove Service Co.
83a05562 Motel Big Day
83a4cc57 Controle da ponte
83b1f550 El Lado Soleado
83c6c8b6 Vinewood Beach
83fa701c Slice City
840ec3e3 Del Rio Boulevard
8415ae38 L.S Kicks
84445f41 Zoológico Wildland
844a061f Ignatius Road
844f9f8d Canal Street Sul
845c3c5a Go Postal
84cbfbb9 Killtelligence
84e2ffe7 Depósito
8562a97a Tucker's Citrus Farms
856511f3 Tropik Haze
856f8d94 The Good Plaice
858aa203 Service Road
85af4950 Palmetto Avenue
85b3a60d Blood Sugar Tattoo
85d715c8 Culture Skateboards
85e14354 Safári Swampy Sal's
85ea43e2 Casa flutuante do Raul
866be41b Residência
86762a89 Ocala Court
8683ad29 Peacock Estates
868e1c7b 14th Street NE
86d47c89 Juice Loose
86f9bd19 Honey Honey
870cad6a Posto de Gasolina RON
870e0310 Sahara Network Data
87457e96 Loja de Roupas Lisandra's
874f2e8f Apto. Rialto Isle
87a6c40d Vice Civic Center
87c0022b Zoológico Wildland
87c54862 Armazém Cane
87cc400e Mariana Avenue Leste
87d15540 Depósito A. C.
87d4c991 Sumerian
87d7ca8d Barentine Drive
87e422ac Anderson Murphy
87e8a767 Shorebeach Road
87eff7d0 Club Monte Hailes
8803bf21 Rialto Islands
880d676a American Beauty
88219508 Milk King
8836a376 Basix
8845656f Estacionamento Jacaré do Aeroporto Internacional de Vice City
885720de Joalheria Legendary
8857ce98 Chacey's
8886cd93 Great Plain Road
88a0f006 Terminal N. do Aeroporto de Vice City
88bfeed1 Controle da ponte
88edb2e4 MID
891b0df4 Chido!
891ded62 Estação de Tratamento de Água
893bb544 Vice Print
893f1777 Globe Oil + Hucks
8945976c Pães Torreri
89465f02 247
894cbf8e Sky Garage
89566665 Estacionamento Peixe-boi do Aeroporto Internacional de Vice City
89622827 Escritório da torre de rádio
897ae939 Surfside Drive
898cc7e8 Depósito
89a67e98 Concessionária Übermacht
89ad1f3a Terminal Aéreo Mile Zero
89c44b92 Paper Boys
89d94c09 Controle da ponte
8a1354d9 Presídio Estadual de Leonida
8a19114f Urban Legendz
8a1cb3d7 Moreau Point
8a200f7b Driscoll Tower
8a46c721 Artes da comunidade de V. C.
8a513c1f Posto de Gasolina Xero
8ac481ec Archez
8acefc9d Orson Keele
8acf98ba Shopping Cipher
8ae5a3d0 Galeria Prism
8af2470b Cross My Heart
8b02c677 Lombank
8b1bbd57 Primal MMA
8b3ce47c Oficina
8b3d0645 Mercado Shoreline
8b3f4368 Rockridge
8b5aa954 Dahlia Way
8b64d4c1 VYB
8ba31291 Oleander Boulevard
8bda8097 Controle da ponte
8be15448 We Have Shoes
8c11da81 Motel Starlet
8c22468d Hidropônicos Hortigro
8c26a575 16th Street SO
8c6519b5 ShoreFront Avenue
8c7ad87f Alderney Joe's
8c8babe2 Faith Road
8ca96ce0 Apartamentos Park
8cb54edf Café Cubano da Rosita
8cb635eb Fortuna Street
8cbf46ee Hyper Ink
8cdbdbed Navio de Lixo
8ce84638 Slice City
8cfc9a3f Mercado criativo
8d0a858a Bubble Lounge
8d1ef8ef Vice Court NE
8d40c629 Loja de Penhores Ernesto's
8d5020c5 Calypso Avenue
8d5ec3ca Refinaria A. C.
8d5fbe19 Subestação LPL
8d644562 Distrito Mariana
8d7f7854 23rd Way NO
8d947864 Represa
8dc2afa9 Slinger
8de3d293 Infinity Tower
8e1adf3b Imobiliária WSK
8e2d4a8c Sahara
8e741132 Vidente
8e80ab51 19th Street NO
8e852527 Alpha Sports
8e8db0c2 Leone Street
8e987ac1 Depósito clandestino
8ea0124d Torre de celular
8eb3bbf4 Posto de Gasolina RON
8ed02cb1 US-1
8ed61a7d Gabinete de Segurança da Doca
8efe1e5e Lepiota Way
8f3522e8 Malibu Club
8f4bca91 Balsero
8f97eb2b Ray's Esportes Aquáticos
8fc3c170 Armas de Fogo Jackson
8fe0c5ce C. S. Shipping Co.
8ff8654b Balcão Marbles
9010da3f Paul Fisher & Sons
90134b31 Longship Drive
903d6374 Gabinete da pista
906463a5 Taco Bomb
906f8873 Cougar's Cave
9078ca37 Posto de Gasolina 247
9083c954 Autopeças Superior
90b2c4bf Zenith
90c5b0e2 Açaí Dreams
90db7f40 Tureaud Block Company
90dcc60e Bean Machine
91015e8e The Vault
9105c580 Laboratório de sintéticos
913a9a08 Maison Estaque
914431e7 11th Street NO
916bbf40 Apto. Eternity
917fb6a6 Viola Street
91bc26d6 Abismo Key
920a17df Apto. Allapattah
92163cd0 Prédio de manutenção
9216a00b Padaria Marianne's
923dbe3b 11th Way SO
92d45765 Lanchonete Nellie's
932c0509 3rd Street NE
935c296d Mercado e Posto de Gasolina
936b44a1 Guarda Costeira Nacional
93858f3a Hotel Boardwalk
93b25d75 Warmer Planet
93d5fd03 Ash Lane
93f73d81 Palazzo
94334b53 Bolsas Jenniflore
943fe665 Endzone
94523e53 Suítes Waterfront
94626ab7 Globe Oil
94af0394 Status Auto Imports
94f850d4 Salão Pérez
94f9e3db Hotel e Spa Banner
952951cf Martez Empeños
952a597a Six Projects
9551b064 Depósito A. C.
9569f0cd Barbearia Dollar
95bb8000 Laboratório de sintéticos
95ce35e4 Casa segura em Watson Bay
95e85415 Loja de Penhores e Armas Vice City
95ed43ba Iate Calypso
96011930 International
96218d34 Saltbank Road
96355b84 Salton
963fa367 Delegacia de Vice City
9654e86f Moreau Avenue
967065b8 Posto de Gasolina 247
9682d8f7 Capri
96d94a31 Cassia Street
96ea3d47 Zephyr Islands
96eaf033 Central dos Grassrivers
96f0b7fb De'Luge Swimwear
97042057 Tactical Outlet Guns
97123305 Lovemunch
9715e639 Estação de Metrô de V. C.
971931c7 Armas de Fogo Vice City
971c3a02 Bean Machine
973adb58 Aeroporto Internacional de Vice City
979344bc Matchweed Road
97d95b1d Galerina Street
97ed052e Aquário de Vice City
97f081fe Pegassi Residences
982ee8b4 Controle da ponte
983422d5 Terminal Central do Aeroporto de Vice City
985205cf Pine Street
9890320b Harborside Avenue
98b7c3a9 Canteiro de obras
98c60e3e Aralia Court
98ef98e6 Cirurgia Plástica H. R.
98f6c48c Regent Court
99079a16 Tribunal Anglin
9909700a VYB
990f47bb Veículos Exóticos Dolos
991c180b Coriolis Vice City
99423cce Cottonmouth Road
99500563 Steven Construções
999298a6 _
99a3d941 Catalan Island
99b80518 Andar 7
99f12987 Garagem abandonada
9a0fd2b0 Bayside Fashion
9a2a6f32 Harbor Key Loop
9a61e12b Grime Fighters
9a7eea72 Volcano Coffee Co.
9a9de692 Temner Tecnologias
9af9e08d Distrito Vice-Dale
9b2bbd74 Banco Fleeca
9b2ce681 Drive-in de Gellhorn
9b2f3487 Chalé Forest Fern
9b3893e0 Bayou
9b444f76 Atlantic Island
9b44512e Electric Fang Tattoo
9b5d50f7 Homeslice
9b8662b4 Empréstimos Payday
9b8e3628 Apartamentos Ivy
9b909ee3 Controle da ponte
9bb9f8b2 Casa dos Ardler
9bd06a3e Mercadinho Jim's
9be07309 Banco Fleeca
9be75072 Departamento de Esgoto de Vice-Dale
9beaf69b Caledonia Boulevard
9c109a94 Marina Cpt. O'Malley
9c289ae1 Residência
9c2f956e Maximo Grill
9c385d9d Loja de Penhores Dorado
9c5905e5 Ferruccio Tucci
9c81c814 Gloriana Key Road
9cb6c3b7 Canal Street Leste
9cdf5713 Academia Ajax
9cfcd3b9 12th Avenue SO
9d23d9e5 Aerostat Road
9d4c813e Depósito
9d4e4a5e Health Self Happiness
9d600ec4 Ship Shapes
9d68b61c Dominoe Street
9d6e2d87 August Lamar
9d9f4096 NINE1NINE
9dfc6125 Centro Automotivo Emilio's
9e692c96 Rattlers
9e8e6171 Bean Machine
9e8e6d92 Cunningham Drive Norte
9eac9115 Estacionamento Peixe-boi do Aeroporto Internacional de Vice City
9f1d006f Batten Delmar
9f2cdf62 Lombank
9f56545a Drip Drops
9f96a1bd Apartamentos Park
9fa38244 Motel Visitor
9fdc1607 Forest Mill Road
9fe82390 Hotel Boardwalk
a011834c Jetsam Arielle
a019aa45 Prédio Harrelson
a03b625f Depósito Keep Safe
a07b6703 Serviços Jurídicos H. S.
a0d24ff4 18th Street NO
a0f9e2fc Eletrônicos Easy
a11160e0 Thompson Avenue Norte
a128dfee Mercado ¡Superprecios!
a170ceab Gator Plaza
a1896f0c Hamlet
a1bad4b3 Aquário de Vice City
a1c23f91 Hardin Road
a1d44c65 Padaria Robinson's
a1d4a25a 3rd Street SE
a1e7dc77 Anderson Murphy
a1e8ddc0 Marina Cpt. O'Malley
a208f749 Pawn City
a2817811 Restaurante Safia
a2984592 Coontie Palm Lane
a2a2745e Starfish Island
a2a54b6f Deli Perkins
a2a8e766 Posto da Guarda
a2b4a1bf Apto. Nova Avalon
a2c6633d Slinger
a2eaa730 Depósito A. C.
a2f0d540 7th Avenue NO
a2f6d20d Rise and Roast
a329fc1d Cervejaria Leonida Co.
a3878046 Uncle Jack's Liquor
a3a52499 Shopping Jules
a3ac2849 12th Place NO
a3bd9b08 Apartamentos Park
a3e1b102 Mercado XYZ
a41f4acf Blue Pearl's Rest
a421f088 Ride & Glide
a42f4281 Pitcher Road
a4383cba Minigolfe King Gator
a4428b6d Hotéis Rico Huxley
a45a1e8a 19th Street NE
a48811b7 Apto. Nova Avalon
a4b3b601 Mirimar Drive
a521d269 Harrison Harbor
a54dd3f4 Peewees
a581edf0 Mercado Blessed
a5a9ee15 Father Scrumpy's
a5c346d1 Cabega Street
a5cffe35 Lojinha Jumbo
a5d9f170 Balcão Chacey's
a62fa1b3 Aquário de Vice City
a65207c7 Vice Vinil
a6a22c3c Suítes Waterfront
a6ba6013 Sandy Lane
a6c4dab1 3rd Street SO
a6c5f46f ¡Bienvenidos!
a6d9e5e7 Mini Shopping Morales
a6deb932 Galeria Estadual
a6e1cce9 Larry's Lagoon
a6e3f544 Lembranças Little Cuba
a6eb27aa Autopeças Watkins
a709c85d Hotel Pier
a738ebc2 Cafeteria Italiana Marzoli
a75822a7 Praça de alimentação
a7608c88 Jack of Hearts
a76e822f Shopping Crossroad Park
a7995a78 Gifts A GoGo
a7a2fb78 Escritório P&D Badger
a7b88dbb Hotel Sunlite
a804e7e9 Iate Calypso
a80e4f9f Joalheria Roval
a83b4809 Sands of Time
a890b394 Autódromo Ambrosia
a8d18854 Jetsam Iskra
a8dc4649 Bar Little Tipsea
a908c6a7 Brawls
a92c0db3 Motos Ledford
a94e9e98 Loja de Presentes Billie's
a9670c2f Nola
a96bd100 Chalé Evergreen
a96db933 Nola
a9729882 Loja de Penhores Hamlet
a9732811 Elm Street
a9813e5d Mercado Ruth & Tamar's
a9acf1e1 Hangar abandonado
a9f5c93e Marshal's
aa04766e Belpoint
aa0d626a 17th Street NO
aa144ca3 Hotel High Tide
aa1a41b8 Steal The Style
aa1affa0 Buckeye Road
aa2a4f49 Angler's Retreat
aa3b5b93 ShoreFront
aacc145f Tropik Haze
aad9434d Pollo Diablo
aade8dc6 A Better You
aadebb90 Dynamix Fitness
aaf9982e Grand Majestic
ab03335b Switchman Road
ab036d9c CR 62
ab147dd4 Mansão da Cecilia
ab32e576 Admiral Causeway
ab32f9bf Uncle Jack's Liquor
ab3def69 Distrito Kelly (leste)
ab441be6 Washed Ashore
ab470357 Aeroporto Internacional de Vice City
ab9cd282 Genoa Cargo
abf68343 Pusley Lane
ac08271d Motel Big Day
ac69618f Mezzasega Espresso
ac801fd1 Laboratório de sintéticos
ac894702 Fotografias Jet Set
aca209b9 Buckley Drive Oeste
acbf75fd Ravella Drive
acc8a8ad Cruzeiro Lazaretto
acdb5e97 Alderney Joe's
acead53e Controle da ponte
acf5f87c Motel Sky Veranda
ad23d16b Motel Starlet
ad5493b8 Vice Seven Bar
ad657a68 Douglas Drive
ad715f53 Brazzaville Bar
ad7f0b25 Hospital Henderson
ad8a19d9 US-70
adb2dcd6 Barraco dos Kingfishers
addb1399 Sacred Cow
adfa67a8 Café Alleyway
ae0c294b Podium Sports
ae228ccb Ferro-velho Lawson's
ae2c1a2d Balcão Pollo Diablo
ae44984e Wonder Way
ae638be0 Waxman Island
ae72672e Draper Island
ae8276c4 5th Avenue SO
ae9b7cd6 Terminal Aéreo Mile Zero
aebbcae0 Laboratório de sintéticos
aec78dc1 Globe Oil + Hucks
aecaf5b6 Central dos Grassrivers
aed9bd9b Hotel Manatee
af091bbb Marina Royal Bay
af6f243c Lombank
afa03516 18th Street NE
afa427dd Embarque do Aeroporto de Vice City
afa94f32 Vice Gardens Plaza
afe2c175 Laboratório de sintéticos
b0085ec7 Gable Drive
b037d886 Aquário de Vice City
b050e103 7th Street NO
b0591989 Globe Oil
b07dfa29 US-628
b0b61584 Bean Machine
b0b81095 ShoreFront
b0c1bef2 Motel Sunrise
b0ce67dc Presídio Estadual de Leonida
b0dcfc9d 21st Place NO
b104149d Hotel
b10cc449 _
b14ee8c2 Cantina Lola's
b16c51a6 Terminal S. do Aeroporto de Vice City
b180f398 Bonanza
b1828679 Club Monte Hailes
b1857db0 Salão 13
b19f4a39 247
b1ba1f83 Posto de Gasolina Xero
b1c93a6e Estacionamento Peixe-boi do Aeroporto Internacional de Vice City
b1db9500 Simply Sound
b1e5b854 Depósito
b22a0738 Materiais de Construção Kervens's
b27f860f One Stop Liquor
b288f474 Parque Estadual Richard Barebone
b2981b50 Transportadora de Cargas Frank's
b29bab15 Celeiro abandonado
b2ea212f Hangar de Vice City
b2ea3747 The Trawler
b30cb28a Centro comunitário
b3bd58bc Mercearia e posto de gasolina
b3d7d9d1 Hot Skidz Kart
b3ec911e Posto de Gasolina 247
b42fe5ea Pennywort Street
b4920407 26th Street NO
b497d4fa Swaffelaar
b4b7a1b6 Bebidas Three Sheets
b4f4bda5 Estacionamento Peixe-boi do Aeroporto Internacional de Vice City
b4fa8143 Gale Street
b50c9cac Contabilidade Augie's
b5202807 Jack of Hearts
b5d1b44a Apto. Nova Avalon
b60cd8af 5th Street NO
b6133b74 Segurança em Transportes
b61986ab Flying Whale
b634c6e8 Rancho Rodgers
b677a974 Farmers Walk
b6b6741e Hotel Chariot
b6cae47d Capri Classic
b6d98c70 Bear Hollow Drive
b7219aaa Depósito Lado Sul
b746cd3e 1st Avenue SE
b76676f2 Casa dos Calder
b768d221 Vila Elwood Lewis
b779760f Banco Fleeca
b7a9d52e Distribuidora Kirkwood
b7bf1af9 Discount Liquors
b7bf2c7b All That Glitters
b7bfd20f Prédio LPL
b86f0b83 Watson Bay Tattoo
b8761f01 Magnolia Road
b8827e2c 4th Avenue SO
b89e3ef0 Tasty Temaki
b8abda96 Loja de Penhores Centro
b8b978ea Posto Oyster Point
b8ef80f3 US-82
b8fa329c Wash Haus
b915a6f2 Delegacia de Hamlet
b9383b76 Shopping Delfin
b955f7b7 Eager Beaver
b9605ba2 Posto de Gasolina Xero
b968011f 16th Street NO
b9a6ead1 Departamento de Esgoto de Vice-Dale
b9a7fe95 Armas de Fogo Prestige
b9e413fb Eager Beaver
b9f76901 Apartamentos Park
ba097e2c Casa de Empeño
ba1d87dd West Mall Drive
ba4ec3aa Motel Big Day
ba791f8b Leonida
baa0059a Bush Court
baaaa46e Transversal
baaefa3e Brewtiful Coffee Co
babc88e7 Apartamentos Ivy
bad180e4 Ferruccio Tucci
baed63a5 Condomínio Bam1
baf58eea Motel Starlet
bb693c6f Depósito de Hamlet
bb6f1496 Lombank
bb765d44 Crespi
bb96c14d Heath
bbab1443 Hoopla Construções
bbb740b5 Blagueurs
bbbd62ef Santo Capra
bbccf13b Hotel Doyle
bbf54a65 Tratamento Elm Row
bc084bcc Estacionamento Jacaré do Aeroporto Internacional de Vice City
bc19250b Belville
bc1fb048 Brilliant Cuts
bc563681 Presentes Bayou
bc71bc0c Mula de Los Mares
bc729ca9 Mobílias Keekah's
bc826a0b _
bc9e9784 Estação da Força Aérea de Maroon Key
bcc52673 Vice Beach
bcdcbcbe Ferragens Rodrigo's
bd219130 Boundary Road
bd46266f Maven
bd4c8d63 Admiral Drive
bd574f37 Depósito
bd621235 Prédio LPL
bd630102 Banco Fleeca
bd87d8a3 Delights Cabaret
bdd2fa5c Tubbs Place
bde6b85e Royale Street Oeste
be027397 Posto Xero 247
be211c1a Antiguidades Brock's
be39cf06 Guarda Costeira Nacional
be4cb6aa Globe Oil + Randy's
be6c32ec Artes Marciais Phoenix
bec0b8f9 Banco Fleeca
bec47dee 2nd Avenue NE
bec83a1b The Vault
bedb17cd Motel Starlet
bee80f76 Harbor Street
bf170847 ACPC
bf47bd54 SR-120
bf613799 Posto de Gasolina Xero
bfad3ad3 Decor Plaza
bffeb494 Condatis
c0000f42 8th Avenue NO
c0027b4f Barlow Street
c050e192 Criollo Way
c064b35e Joalheria Richardson
c078abe3 Seagrape Lane
c07f3cc3 Calle Paraíso
c0a5a0e8 Shore Court
c0ac3c7b Museu Vice
c0bf7382 Doigt d'Or
c10dc0e0 I-404
c177843f Trailer dos Kingfishers
c1c075ed Centro Financeiro Piker
c1e7565a El Zun Zún
c21441fd Balcão Peewees
c229a737 Joalheria Marie
c2510ce3 Saguão E do Aeroporto de Vice City
c27125f2 Crafts of the Sea
c271d2ec Soldagens Cowling & Sons
c2761dd9 8th Street SO
c2b52d37 Globe Oil Fracking
c2efcb99 Dutch Courage
c31324ad Centro Willard
c317042d Adega Hillside
c3174145 Vice City Presentes
c32eefb0 Autódromo Ambrosia
c33136d7 Mariana Avenue Oeste
c35d9ce9 Nautilus Lane
c368193d Caribbean Cuisine
c371588a Andar 12
c37c16f4 Escritórios, 524
c3841676 11th Place NO
c3b67f76 La Medusa
c3c4ee84 Bruised Bones
c44db76c Naxos
c457b39f Bimyou
c4b6724e Fubar Tattoos
c52e1493 15th Avenue NO
c54d2852 Athlete's
c550131c Chez Lovelie
c5abde1a Mantra Yoga
c5b4a933 Estação de Tratamento de Água
c5c64b21 Cuidados Automotivos Coastal
c5d37181 Utensílios Cappo
c5d657a7 Keyline Painters
c60fe14a Spruce Lane
c61a0c95 7th Street NE
c6210a7a Hickston Haul
c62bc751 Gemini Tower
c64303b1 Transportadora Saber
c6503d01 Açaí Dreams
c6620c31 Genoa Cargo
c6bbbb8c US-35
c6c86eeb Depósito A. C.
c6e22991 Boneyard Tattoo
c709895d Bonita Court
c7bca8a6 Aeroporto Internacional de Vice City
c7e72370 Valentine Drive
c7ec1d6d Corpo de Bombeiros 35
c7f8ab2c Autódromo Ambrosia
c80dcb08 Central dos Grassrivers
c81a764b Apto. V.C. Heights
c869e396 Nifty Threads
c87a0296 Ski Surgeon
c8ac7987 Drive-in de Gellhorn
c8dd8589 El Lado Soleado
c8f140fb Peacock Bay
c8f3890e Depósito clandestino da San4San
c91b2eb4 Vela Rota Drive
c92425ee Swordfish Way
c92cfe24 EC Laihama
c974c4f4 Valdemar
c9876183 Fazenda McKittrick
c996bc72 Posto de Gasolina 247
c9aa88a7 Posto de Gasolina RON
c9b6b7ba Motel Sunrise
ca103d34 Bean Machine
ca15bfa6 Centro de Reciclagem
ca193a36 Oficina do Victor
ca2d2d59 Motel Starlet
ca5323e8 12th Street NO
ca82819a Seaview Circle
cab201ef Chacey's
cac4520d SR-27
cae85195 Catalan Boulevard
cb164333 Estação de Tratamento de Água
cb21b993 Benson Aluguéis
cb3b9401 Chickweed Street
cb462ae4 Oficina Nova
cb59cc88 Marina Cpt. O'Malley
cbb54d7e Leonida Carrier Ltd
cbd6a5fc 15th Street NO
cc41d3f1 Condomínio Peacock Bay
cc454b1f Cospace
cc50ccb9 Mezzasega Espresso
cc54d4b8 Posto de Gasolina RON
cc762c5a Apto. Nova Avalon
cc95b342 Motel Starlet
cc9ee670 Callus
cca9cecb Spin-itch!
cce89c91 Café Mamma Cita's
cce99af1 _
ccf357ad The Vault
ccf83db4 Loja de Penhores Zenon's
ccffd2f3 Apartamentos Ivy
cd05628b Academia Ajax
cd23d524 Rialto Causeway
cd26cf14 Aeroporto H. J. Edwards
cd74cb5a Megamundo
cd80a0d2 Depósito Chatfield
cd94c7c4 Concessionária Karin
cda854b1 Maravilhas da Wendy
cdba258d Imobiliária Vice Commercial
cdbf3b9f Washington Beach
cdd6973a Estação de Metrô de V. C.
cdd6bd9d Depósito Desgastado
cde1b58e The Cherry Popper
cdfdee76 Casa suspensa dos Kingfishers
ce1e7280 Lavanderia La Perle
ce403326 Escritório do Porto de Vice City
ce4ab6c5 Condomínio de Luxo P. B.
ce76529b The Sumerian
ce9c0b19 Sixth & Harper
cebfca48 Depósito da DTH
cec92372 Estética Automotiva Big Joe's
cedc5a3d Heat
cefdc643 Suits, Shirts & Shoes
cf6035ad Bushwack Road
cf647c5c Dirt Merchants
cf734a3c Emory Avenue
cf8f979d Vice Re:Designed
cfb7d620 Departamento de Esgoto de Vice-Dale
cfb920c2 Depósito destruído
d02bb944 Washington Island
d0380876 Academia Train 360
d0398834 Controle da ponte
d071749e Estacionamento Peixe-boi do Aeroporto Internacional de Vice City
d0940d8a Depósito
d0af7cbb Arrow Gasoline
d0bae28e Hank's Waffles
d0c3ef90 Aviadores Ambrosia
d0e3a470 Lucky Longhorn
d10e4f05 Watson Bay
d118c1cd Watches Of The World
d11e8ca8 Brewtiful Coffee Co
d127e09d Apartamentos New Shores
d13ab07d Dock Coal Co.
d1825597 Rideout Customs
d1a8c1d8 Milk King
d1be2466 Fig Street
d1e6b95a Powderhouse Road
d1f98161 Segurança em Transportes
d204fd29 Feirinha Tisha-Wocka
d22a5d63 Estande de informações
d2360fe8 Lucretia Advocacia
d27fbbf3 Taco Jonudo
d2a51f22 Café The Sweetie Pie
d2b93a21 Taco Fuel
d2f3b01e 16th Avenue NO
d2f3cb0b Salão Belle
d3058c33 Club Monte Hailes
d34d68eb The Rusty Anchor
d351b8d1 Condomínio Crimson Palms
d3727160 Bean Machine
d394ca09 El Encanto
d39bc0f6 9th Avenue SO
d3e1a91c Milk King
d3e36a62 Carla's Pantry
d3e41cd8 Salão Laurie's
d3f9c298 Freedom Tattoo
d4324974 Sunnyside
d442564d La Perle
d4703b7a Arancia Court
d4939dc8 Podium Sports
d499d994 Açaí Dreams
d4ad5d09 Jack of Hearts
d50bd8e8 Lézard
d50e3743 2nd Avenue SE
d513e8ec US-7A
d5157008 Forbes Marine
d549118c Clip & Fade
d5895c5b Paperclips
d5975e7d Two Wheel Fury Motorsports
d5b0649f Refinaria A. C.
d5ddd654 Estados Unidos da América
d6031d51 Nola
d604d499 Cirque de Cuisine
d6197fbf Apartamentos Park
d664bde2 Sorvete Gino's
d697462d Motel Starlet
d6a7c49d Pelican Lane
d6df7169 Estação de rádio
d6e01d83 Basix
d6e7cd6c Cascade Drive
d704c3a5 Mercadinho de Key Lento
d74ee9f8 Leonida Auto World
d77402a3 Estacionamento Jacaré do Aeroporto Internacional de Vice City
d77416bd Controle da ponte
d7976df7 Bean Machine
d7a7ac48 Blend Coffee
d7d8c99f Store n' Bolt
d8225bfe Polícia rodoviária
d8293fa8 Sucata Automotiva Buddy's
d829b687 ShoreFront
d8436087 Electronick
d856b02f Salão Onyx
d8917d1d Casa do Chinelo
d8a76359 Depósito
d8a8b971 ShoreFront
d8ac70dd Rickie's Tires Co.
d8ae6ab1 Newsbreak
d8e657d0 Salão Unissex Fabiola's
d9166da4 Empréstimos Payday
d9286825 Ferragens Max
d958bbf2 Autopeças Superior
d96b4c03 Túnel Porto de Vice City
d9735ddc Union Road
d99b03c8 Depósito Safe Hands
d9bee991 Transportes Cooper
d9bf6c55 Posto de Gasolina RON
da3737c7 Bluegrass
da558bf5 Lucky Stroke
da7b5031 Controle da ponte
da9bf2fe The Vault
db0f0584 TechPoint
db36be8e Exchange Towers
db613f3e Lunch Lab
db7c2274 Prefeitura de Vice City
db7ef05e August Lamar
db8539ca Freshlite
db9dc67d 10th Avenue NO
dbbb7a16 Shrimp & Save
dbd71666 1st Avenue NE
dbe7c861 Shoeless Keys
dbecda9a Three Needles
dc0dcc3e Ever Free
dc24e512 Instalação da BDC
dc37f761 Circuito Boone
dc40a50c Laboratório de sintéticos
dc512683 Top Fashion
dc585648 Lembranças Orange Tree
dc93d7e4 Vickery Drive
dcc24699 Subestação LPL
dcf42212 Depósito
dd046854 Adega Paradise
dd075bfe Delgado & Sons
dd0a53df Lembranças Lost Mines
dd0fba84 Ilha do Memorial Salton
dd15636f Posto de Gasolina Alpha
dd193887 The Wonder Whale
dd28f6d6 Sallow Springs Drive
dd29f618 Salton Street
dd3a2709 4th Street NO
dd442b0a Café Black Bear
dd4b62de Empréstimos Payday
dd6fc896 _
dd78f89a Antiqui-Tease
dd7c3376 Cirurgia Plástica H. R.
dd85fc93 Apto. Montana Verde
dda11098 Lakewood Way
de64f0e1 Milk King
de69a935 This / That
de891e0a 8th Street NO
deacd446 Trilha Longneck
dec7d872 24th Place NO
df2da795 Vice City Pawn
df46921d Apartamentos Park
df6bfae6 Posto de Gasolina Xero
df8d6ec2 Sweet Releaf
df93c011 Grape Street
dfab56c7 Wasteland Off-Road
dfbb5863 Oldby Island
dfda374a Condomínio de Luxo Jia
dfe36049 Posto de Gasolina Xero
dfecdd91 Au Courant
e031abdb Banco Estatal Druthers
e05fb634 Garagem Janjak's
e06206cb Marbles
e074ae55 Laboratório de sintéticos
e0b8f720 MAFL
e0bfb695 El Lado Soleado
e0c9161e Depósito
e0f321d9 Discount Liquors
e10b3b9f Condomínio Nauticus
e1246723 Apto. Juliet Terrance
e15470ec Goliath Global
e169efac Port Gellhorn
e185e904 Leonida Keys
e18cdaae Crow's Nest Lane
e197e307 Immaginazione
e19a2906 Apto. de Bayside
e1b8eec7 Formosa Avenue
e1c5b7d0 Slinger
e1c784d4 Bancos de areia
e1d97ec9 Life's A Beach
e21181db Guns Aplenty!
e235d80d Jasmina Boulevard
e258c849 Café Aleja's
e26202b8 Cicada Avenue
e295cd6f Golden Shiner
e2cf829b Podium Sports
e2e825b7 Hotel Manatee
e2f4fef8 Homeslice
e3291562 Motel Big Day
e345dfd0 Black Spot Tattoo
e3b62503 Sweetbay Inn
e3c5f8d4 247
e3d5aead UTI St. Vitus
e3ddf5f8 Swallow
e4050806 Materiais de Construção Irons
e449b9de Grubbies
e4798e50 Bean Machine
e488dcb7 Neptune Circle
e49d58b9 Padaria Janet's
e4a26e68 Loja de Conveniência Rico's
e4c49fcb Dogwood Street
e4d5f286 Controle da ponte
e4e8b4da Dist. Deep Sea
e5004ec4 Comida Afetiva Reggie's
e52b639b 247
e55b59ca Ocean Beach Road
e55d097e SR-73
e55e20ff Conch King
e64541dc Hotel Sapphire
e6615a57 Terminal do Porto de Vice City
e670cb9b 11th Street SO
e68890d4 Queen's Cream
e6a21a14 Slator Towing Inc
e6b81581 CBA Independent
e703b501 Iron & Oak
e7097d2b Distrito Decor
e7227d65 ICEGEM
e743bb05 Vice Noveltease
e757ac1d Hangar da Allied Air no Aeroporto de Vice City
e77ecb77 Washburn Avenue
e7d7fc4a Depósito
e807a7be Blue Hamlet
e8218c31 Passe Vice
e821e1dd Joyeria Empeños
e8369385 Atlantide
e854f6ad Loja de Penhores White Sand
e864172e Snoozing Manatee
e883bc9a Dep. penitenciário
e8a9efa8 Cangrejo Street
e8aa8527 Antiguidades Andrews
e8c38d95 Posto de Gasolina LTD
e8c436a7 Controle da ponte
e925f003 Wells Rosa
e95b7f1d Slator Towing Inc
e99d6935 Bareback Bronc
e9a1a3d5 Posto de Gasolina Xero
e9d196a7 Dep. de Ass. Social de Vice-Dale
e9d590f8 Presídio Estadual de Leonida
ea120b93 The Siren's Chest
ea30ef06 The Inked Mermaid
ea4f5110 Lewis Street
ea5f9b39 Condomínio A. W.
eac766a7 Frank's Waffles
eae6e39d Spa Y Relax
eb029ca9 Barbearia Kurt's
eb8569d4 Shoreline Drive
eb88ac94 Estação de Tratamento de Água
eb8d0223 Kingston Road
eba37b0a Oficina Náutica Grandeur
ebfaf115 Estância Orcus
ec47c4f1 Covgari
ec53e89f Mercearia Percy's
ec54d84b Garagem da pista
ecc562cb Leonida Truck Stop
ecd7baa7 Gallery Place
ed2b088a Telegraphe
ed4a74d4 Marbles
ed4ad5df Vineyard Drive
ed6a58a4 Cabana de Creaking Pine
ed76e30e Depósito
ed89984b Dankworth & Sons
ed9f3426 Aeroporto H. J. Edwards
edc16ac8 Fazenda Hornback
edd02f5b Estacionamento Peixe-boi do Aeroporto Internacional de Vice City
edd86c42 Riquezas Keys
ee0478f5 Hoopla Construções
ee3a8e33 Avery Allen & Co.
ee3acbfb Estação de Metrô de V. C.
ee41c2da Ile de Stylo
ee7975df Penmarch Isle
eead3112 Lanchonete Jeb's
eeb5c595 Mercadinho Prince
eeca5d1e Antonio
eecb9d1b Posto de Gasolina Xero
eee8ce53 Posto de Gasolina Xero
ef03dd89 Ferruccio Tucci
ef7781ce Subestação LPL
ef838d1f SR-45
efb634e3 Pizza Pete
efc701ea Little Hardin Island
f0340cce A1 Fashions
f0534e87 Vice Brechó
f056144e Arena Sahara
f06b00fe Bayside
f093cb92 Rimini Mall
f09db2e2 Gabriella
f0a77c31 25th Place NO
f0c2ecca Lembranças Coastal
f0c698d8 Residência
f0eef8ca Mayhaw Street
f0f0778e Style It Out
f0f17fb1 Cabana abandonada
f1111ea6 SR-32
f12ef680 Ammu-Nation Phil's
f13ca545 Controle da ponte
f15cecd2 Calique
f15eb749 Apartamentos Park
f17a10b8 Centro
f1b3d852 Lickety Split
f1ba9061 Areias Poentes
f20422ed Depósito
f207a9f7 Arrow Gasoline
f21e432f Laboratório de sintéticos
f2259fa5 Vinhos Arrolhados Capri's
f24102de Queen Palm Avenue
f242e985 Spin-itch!
f250baeb Acacia Street
f252784a Yellowfin Way
f26f4246 1st Avenue SO
f2940193 Bistrô Songbirds
f29ace6f Veículos Exóticos Dolos
f2b8b83f Mercadinho de Key Lento
f2bedca8 Island Dreams
f2caea59 Confeitaria Poppy's
f2de8270 Motel Big Day
f2f585c2 Aural Expert
f2fb9c11 Depósito
f31b4d38 Hospital St. Vitus
f31e8068 Condomínio Peacock Bay
f35b516c Café Sand Crab
f367e734 9th Street NE
f37e0b4f Milk King
f38e0adf Pawn Stash
f3a7e89b Aralia Court
f3ad967f We Have Shoes
f3b56be7 Madeireira Rushwood
f3c498d5 Apto. Meridian
f3ca2568 Dep. do Estado
f3cafee3 Seagull Lane
f3cef6f3 Killtelligence
f3ddbd84 4th Avenue NE
f3e73d24 Reservoir Street
f3eb133f Harrows Court
f3ee025b Jardinagem Elitas
f40f904a Depósito
f41ae985 Portuário Kingfishers
f41e7662 Mansão W. Thacker
f4360623 Donovan Banks & Co.
f48f2667 Presídio Estadual de Leonida
f4969d6b Shopping Galaxy
f4ba9e7f Alpha Sports
f4e56ffe Balcão Burger Shot
f4e7f911 13th Street NE
f4eb949d Bar Nate's
f4f8ab8e Lavanderia
f51ff88e Westbrook Drive
f5418f2b Gellhorn
f584a372 Controle da ponte
f58bd319 Depósito Big House
f5ef3b44 Barraco dos Kingfishers
f5f3557c Bareback Bronc
f5f9f988 Depósito
f610bfb1 Apartamentos Park
f611e89d Old Post Road
f611ece6 Parque Estadual de Abismo Key
f63888e0 Grand Majestic
f67002a8 Basix
f670895a Terrapin Road
f6b964c8 Laboratório de sintéticos
f6d0dfaa Arrow Gasoline
f713312a Teatro Sequoia
f75fad83 Sycamore Avenue
f776091b Condomínio de Luxo P. B.
f7c3f4e4 Tucker's Citrus Farms
f7ce9a93 Ringue de luta de quintal
f7dd1d86 Ocean Beach
f813c59a Arrow Gasoline
f81e32cb Shore Club
f8601d98 Glazed & Confused
f87646b5 15th Street NE
f87d9542 Fazendas Ambrosia
f88787ff Ockola Way
f8970e9e Butternut Road
f8a8b4fb Loja Emerald Springs
f8a95724 Estacionamento
f8b7dce7 Joalheria Caliber
f8c60ba2 Motel Starlet
f8c7e211 Acampamento Moonflower
f8df9bd3 Posto de Gasolina Xero
f8feb3e7 Laboratório de sintéticos
f9038834 Reef Street
f9226612 El Lado Soleado
f94ca3e5 Suburban
f95faf47 Controle da ponte
f97595ce Minimercado Vetiver
f97d7084 Cavalry Street
f9a212db Podium Sports
f9a5f1a0 Vila de artistas
f9fc3a9c Big Shots
f9ff33fa Florence & Co
fa4e218b Serraria Stone Hills
fa5763e1 Chuck Hapley's Resort
fa76b657 Departamento de Esgoto de Vice-Dale
faa0952a Fazendas Bunch
fac41af2 Tureaud Block Company
fae58ec0 Dr Froogal
fb074b64 Maple Lane
fb1cd731 6th Avenue NO
fb23a13d Residência
fb327afc Venus Fitness
fb3e1ac0 Tequesta Tides
fb4a3318 Moonstone Highway
fb779c12 Hugo's Quick-Mart
fb7c0a99 Grace Avenue
fb8fb32d Posto de Gasolina RON
fbc6755c Butique Moonstone
fbceaf0c Barnacle Beauties
fbd9d588 Laboratório de sintéticos
fbee36d0 Controle da ponte
fc8954c7 Laboratório de sintéticos
fc953fa4 Condomínio A. W.
fca0363a Centro de Artes de Vice City
fcc6e502 17th Street NE
fcf81e45 Shopping Evergreen
fd1939b6 Utensílios C.H.O.
fd2d962f Twa Ponya Tattoo
fd33a06a Oficina Ziggy's
fd59163e Ringue de luta de quintal
fd6fd902 Depósito
fe12907c Quarto 701
fea4b321 Depósito A. C.
febf42d2 Marbles
fed8fe9b D Street
ff0496bd Complete Tools
ff27e9e2 La Vaca Sabrosa
ff2f95ac Scuttlebutt Drive
ff3e4d8c Sweetbay Inn
ff4cbd8a Circuito Boone
ff4d194a Motel Velvet Palm
ffa92d16 Dalton Island
ffb114f2 Vine Street
ffe5560c Peach Palm Drive
ffffffff Clube Fitness Hotel Y
]]

-- 35 bairros (primeira linha: nomes separados por |) e 433 pontos de referencia "indice x y"
D.bairros = [[
Aeroporto Internacional de Vice City|Ambrosia|Areias Poentes|Balsero|Bayside|Belville|Capri|Centro|Dalton Island|Distrito Decor|Distrito Vice-Dale (oeste)|Emerald Springs|Estaleiro|Gellhorn|Grassrivers|Grayson|Hamlet|Key Lento|La Perle|Lado Sul|Little Cuba|Millport|Ocean Beach|Peacock Bay|Port Gellhorn|Pântano Buckskin|Rockridge|Salton|Sul do Distrito Kelly|Tequesta|Transversal|Washington Beach|Watson Bay|Waxman Island|West Kalaga
1 -1726 -487
1 -1625 -494
1 -1592 -666
2 -3087 4308
2 -2762 4373
2 -2704 4013
2 -2677 3249
2 -2672 4151
2 -2662 4156
2 -2660 4159
2 -2660 4159
2 -2320 3797
2 -2704 4012
3 -2770 4130
3 -322 3960
3 -321 4232
3 -307 45
3 -307 45
3 -305 4237
3 -293 3651
3 -280 3963
3 -240 3952
3 -234 4037
3 -206 4015
3 -205 3976
3 -205 3999
3 -181 4007
3 -181 4048
3 -154 3954
3 -154 4028
3 -18 4202
3 159 4041
3 159 4041
3 313 3752
3 160 4035
3 162 4024
3 312 3757
4 -4774 4433
4 -2864 781
4 -2759 917
4 -2756 917
4 -2750 918
4 -2068 1145
4 -2059 1134
4 -2032 1147
4 -1829 357
4 -1828 358
5 -425 865
5 -420 1621
5 -418 866
5 -399 1262
5 -347 1614
5 -76 1937
5 -69 1919
5 -69 1928
5 -56 1934
5 -431 1629
5 -398 1257
5 -74 1936
5 -93 1926
6 -1798 2702
6 -1424 2523
6 -1421 2523
6 -1373 2876
6 -1307 2541
6 -1274 2518
6 -798 2942
6 -798 2942
6 -781 2838
6 -321 4232
6 -1424 2518
6 -1826 2707
6 -1427 2497
7 -6960 461
7 -6935 368
7 -6934 326
7 -6934 369
7 -6892 273
7 -6865 544
7 -6860 543
7 -6843 537
7 -6808 197
7 -6798 372
7 -6536 -184
7 -6534 -189
7 -6530 -201
7 -6530 -199
7 -6477 490
7 -6409 367
7 -6960 468
7 -6849 542
7 -6807 198
7 -6795 377
8 -2780 744
8 -897 98
8 -897 106
8 -862 88
8 -841 -61
8 -768 -282
8 -762 -228
8 -723 -180
8 -721 -205
8 -666 -282
8 -632 -253
8 -586 -310
8 -565 -65
8 -529 -448
8 -501 -205
8 -387 324
8 -361 -154
8 -340 232
8 -317 243
8 -315 117
8 -307 45
8 -302 117
8 -302 156
8 -302 163
8 -283 94
8 -281 171
8 -280 51
8 -274 282
8 -217 -40
8 -204 -86
8 -168 -100
8 -161 -67
8 36 135
8 -720 -207
8 -632 -254
8 -532 -447
8 -501 -209
8 -300 156
8 -300 164
8 -204 -88
9 1772 -888
9 2024 -1266
10 -2770 4130
10 -345 2086
10 -345 2098
10 -340 2085
10 -253 2212
10 -244 2176
10 -234 2323
10 -234 2324
10 -212 2244
10 -24 2220
10 -251 2211
11 -4489 224
11 -4487 224
11 -4412 241
11 -4206 -265
11 -4484 229
11 -4486 242
12 -4194 2653
12 -3374 -3374
12 -3357 2798
12 -3359 2798
13 -444 1766
13 -256 1788
13 -254 1828
13 -250 1783
13 -444 1745
14 -7389 2202
14 -5282 3577
14 -5248 3513
14 -4489 224
14 -5281 3580
14 -5295 3565
15 -6303 -666
15 -6230 -761
15 -6228 -779
15 -4100 -2380
15 -4098 -2360
15 -3553 -2989
15 -6228 -780
15 -4099 -2371
15 -4085 -2375
16 -5767 6596
16 -5766 6620
16 -5747 6637
17 -3256 -2954
17 -3255 -2954
17 -2966 -3442
17 -2823 -3421
17 -2807 -3423
17 -2806 -3423
17 -2589 -3051
17 -2584 -3047
17 -2584 -3038
17 -2584 -3035
17 -2552 -3642
17 -2361 -3481
17 -2349 -3265
17 -2348 -3482
17 -2238 -3329
17 -2232 -3186
17 -2223 -3188
17 -2818 -3422
17 -2354 -3257
17 -2962 -3442
18 -3083 -6527
18 -2685 -6152
18 -2479 -6045
18 -2179 -5749
18 -2016 -5346
18 -2005 -5333
18 -2004 -5353
18 -2000 -5353
18 -1993 -5336
18 -3095 -6520
18 -2484 -6042
18 -2015 -5347
19 -1134 1208
19 -985 1599
19 -647 1914
19 -637 1944
19 -629 1645
19 -624 1916
19 -622 1918
19 -596 1886
19 -1134 1209
19 -597 1887
19 -648 1914
20 -1770 -2504
20 -1757 -2422
20 -1756 -2422
20 -1738 -2417
20 -1710 -1772
20 -1707 -1772
20 -1705 -2177
20 -1703 -1756
20 -1696 -1755
20 -1678 -2191
20 -1674 -2187
20 -1672 -2190
20 -1671 -2184
20 -1656 -2370
20 -1653 -2046
20 -1604 -1948
20 -1649 -2362
20 -1698 -2164
21 -1298 442
21 -1186 58
21 -1057 204
21 -1056 204
21 -1053 212
21 -1053 214
22 -1426 6359
22 -1426 6359
22 -1388 6437
22 -1276 6351
22 -1078 6522
22 -735 6164
22 -701 1156
23 -307 45
23 -307 45
23 -307 45
23 1410 354
23 1414 1273
23 1416 1259
23 1416 1273
23 1417 1259
23 1420 1321
23 1438 1292
23 1447 1316
23 1455 1294
23 1572 1225
23 1581 221
23 1585 1309
23 1585 1310
23 1587 240
23 1590 298
23 1593 1313
23 1593 1314
23 1595 293
23 1611 123
23 1620 214
23 1621 231
23 1625 133
23 1627 224
23 1630 303
23 1637 301
23 1641 276
23 1641 286
23 1649 1340
23 1649 1341
23 1655 33
23 1667 1322
23 1668 1319
23 1673 1343
23 1673 1344
23 1680 57
23 1683 1344
23 1683 1345
23 1703 -149
23 1703 -145
23 1715 179
23 1721 188
23 1727 1182
23 1732 434
23 1732 1050
23 1733 581
23 1734 1049
23 1735 580
23 1745 1317
23 1753 -144
23 1765 635
23 1766 1145
23 1776 1394
23 1777 1777
23 1780 1349
23 1781 1352
23 1796 507
23 1800 43
23 1801 311
23 1816 1315
23 1822 1349
23 1824 917
23 1858 689
23 1922 -175
23 2124 316
23 2134 -35
23 1631 304
23 1822 1350
23 1626 133
23 1806 314
23 1827 917
23 1856 689
24 -1318 -1803
24 -1305 -1612
24 -1303 -1634
24 -1294 -1640
24 -1265 -1654
24 -1264 -1698
24 -1221 -1812
24 -1219 -1813
24 -1266 -1654
25 -6585 3905
25 -6374 3861
25 -6363 3861
25 -6362 3532
25 -6361 3890
25 -6357 3532
25 -6347 3365
25 -6343 3517
25 -5613 5045
25 -6582 3906
26 -4225 923
26 -3634 751
26 -3634 751
26 -3560 834
26 -3560 834
26 -3627 737
26 -3560 831
26 -3635 750
27 -1355 801
27 -1338 528
27 -1303 986
27 -1293 1005
27 -1289 996
27 -1151 1010
27 -1306 996
28 -2320 159
28 -1985 198
28 -1980 157
28 -1980 177
28 -1980 177
28 -1978 178
28 -1573 -1630
28 -1572 -88
28 -1571 -89
28 -1568 -76
28 -1559 -62
28 -1519 -194
28 -1423 -1456
28 -1328 -424
28 -1281 -808
28 -1998 176
28 -1987 197
28 -1572 -1632
29 -5332 1098
29 -4489 224
29 -5308 1096
29 -5320 1114
30 -1162 -1192
30 -1109 -888
30 -1108 -887
30 -1082 -898
30 -1066 -1241
30 -943 -1105
30 -938 -989
30 -937 -987
30 -912 -1074
30 -912 -997
30 -911 -1074
30 -900 -1088
30 -899 -1087
30 -892 -1033
30 -820 -973
30 -686 -838
30 -821 -972
30 -1081 -896
31 -765 660
31 -760 651
31 -756 670
31 -714 1145
31 -701 1156
31 -705 1153
31 -763 663
31 -713 1147
32 -307 45
32 -307 45
32 -307 45
32 -307 45
32 937 2906
32 939 2909
32 1488 2146
32 1500 1812
32 1647 1745
32 1648 1730
32 1880 1370
32 1645 1731
33 -5055 -3273
33 -4980 -3444
33 -4827 -3393
33 -4980 -3443
34 135 290
34 257 550
34 267 507
34 275 512
34 130 291
35 -4242 7171
35 -4049 7184
35 -4039 7183
]]

-- 405 lugares "tipo|x|y|nome" (posto, mercado, cafe, comida, bebidas, bar, casa)
D.lugares = [[
casa|-466.6|1231.9|Apartamento de Bayside
casa|-2350.0|-5536.6|Casa do Jason nas Keys
casa|-5362.8|3483.1|Motel de Port Gellhorn
casa|-28.6|-939.3|Pegassi Residences
posto|-1825.8|2707.3|Posto de Gasolina 247 - Belville
posto|-321.3|4232.3|Posto de Gasolina 247 - Belville
posto|-4488.6|224.2|Posto de Gasolina 247 - Distrito Vice-Dale (oeste)
posto|-3357.0|2797.6|Posto de Gasolina 247 - Emerald Springs
posto|-2015.7|-5346.5|Posto de Gasolina 247 - Key Lento
posto|-1426.3|6359.4|Posto de Gasolina 247 - Millport
posto|-4038.9|7182.9|Posto de Gasolina 247 - West Kalaga
posto|-797.6|2942.1|Posto de Gasolina Alpha - Belville
posto|-5294.7|3565.4|Posto de Gasolina Alpha - Gellhorn
posto|-1592.0|-666.2|Posto de Gasolina Arrow - Aeroporto Internacional de Vice City
posto|-781.3|2837.6|Posto de Gasolina Arrow - Belville
posto|-24.2|2220.0|Posto de Gasolina Arrow - Distrito Decor
posto|-2361.4|-3480.9|Posto de Gasolina Arrow - Hamlet
posto|-985.0|1598.7|Posto de Gasolina Arrow - La Perle
posto|-6342.6|3516.9|Posto de Gasolina Arrow - Port Gellhorn
posto|-6330.9|2775.2|Posto de Gasolina Eager Beaver
posto|-5765.9|6619.7|Posto de Gasolina Globe Oil - Grayson
posto|-2806.1|-3423.0|Posto de Gasolina Globe Oil - Hamlet
posto|-755.5|669.5|Posto de Gasolina Globe Oil - Transversal
posto|-4827.0|-3392.8|Posto de Gasolina Globe Oil - Watson Bay
posto|-6864.8|544.1|Posto de Gasolina LTD - Capri
posto|-2584.0|-3035.1|Posto de Gasolina LTD - Hamlet
posto|1625.2|132.9|Posto de Gasolina LTD - Ocean Beach
posto|-6547.9|3122.1|Posto de Gasolina Oyster Point
posto|-2058.7|1134.2|Posto de Gasolina RON - Balsero
posto|-2759.0|916.8|Posto de Gasolina RON - Balsero
posto|-68.9|1928.4|Posto de Gasolina RON - Bayside
posto|-1695.7|-1755.1|Posto de Gasolina RON - Lado Sul
posto|-1057.0|203.8|Posto de Gasolina RON - Little Cuba
posto|-1979.5|176.8|Posto de Gasolina RON - Salton
posto|1647.1|1745.2|Posto de Gasolina RON - Washington Beach
posto|-3155.3|6972.4|Posto de Gasolina Redshaw's
posto|-881.8|884.3|Posto de Gasolina Vargo's
posto|-2659.5|4158.6|Posto de Gasolina Xero - Ambrosia
posto|159.2|4040.7|Posto de Gasolina Xero - Areias Poentes
posto|-1421.1|2522.9|Posto de Gasolina Xero - Belville
posto|-6529.6|-200.6|Posto de Gasolina Xero - Capri
posto|-4099.9|-2380.0|Posto de Gasolina Xero - Grassrivers
posto|-6229.5|-761.2|Posto de Gasolina Xero - Grassrivers
posto|-3255.6|-2954.5|Posto de Gasolina Xero - Hamlet
posto|-647.3|1913.6|Posto de Gasolina Xero - La Perle
posto|-1672.0|-2190.2|Posto de Gasolina Xero - Lado Sul
posto|-1275.9|6350.8|Posto de Gasolina Xero - Millport
posto|-3560.0|834.5|Posto de Gasolina Xero - Pântano Buckskin
posto|-3634.5|750.9|Posto de Gasolina Xero - Pântano Buckskin
posto|-1302.8|985.6|Posto de Gasolina Xero - Rockridge
posto|-1567.8|-75.6|Posto de Gasolina Xero - Salton
posto|-6393.8|-6403.9|Posto de Gasolina Xero - Southwind
posto|-5319.5|1114.4|Posto de Gasolina Xero - Sul do Distrito Kelly
posto|-1081.7|-897.5|Posto de Gasolina Xero - Tequesta
posto|-713.9|1145.2|Posto de Gasolina Xero - Transversal
posto|939.3|2909.1|Posto de Gasolina Xero - Washington Beach
posto|-3986.7|2123.4|Posto de gasolina da Loja Rural de Emerald Springs
posto|-4849.5|-3373.8|Postão de Gasolina Randy's
mercado|-3371.4|2815.5|247 - Emerald Springs
mercado|-2223.0|-3187.8|247 - Hamlet
mercado|-6361.9|3532.1|247 - Port Gellhorn
mercado|-4931.3|-3426.8|Loja de Conveniência Poppers
mercado|-6843.4|537.4|Mercado LTD - Capri
mercado|-2883.3|758.7|Mercado de Frutas Elena's
mercado|-1090.5|721.1|Posto de gasolina do Centro Automotivo Emilio's
cafe|-2794.3|6755.8|A-Roamer Wild Coffee
cafe|-6593.0|288.9|A-Roamer Wild Coffee
cafe|-2839.2|763.3|Aletha's Panadería y Cafetería
cafe|-5558.1|-1453.5|Aletha's Panadería y Cafetería
cafe|-307.4|45.1|Barraca de café
cafe|-6807.6|197.2|Brewtiful Coffee Co. - Capri
cafe|-302.4|155.6|Brewtiful Coffee Co. - Centro
cafe|-1251.4|-1622.7|Cafeteria Blend
cafe|1675.9|1322.2|Cafeteria Italiana Marzoli
cafe|-1212.3|694.2|Cafeteria La Madre
cafe|-2595.8|-3180.4|Cafeteria Mariana's
cafe|1787.8|476.8|Cafeteria Robusta
cafe|-1227.1|218.5|Café Aleja's
cafe|-6861.2|146.4|Café Alleyway
cafe|-6975.5|276.4|Café Bandstand
cafe|1669.1|-1650.7|Café Beach Club
cafe|-4097.8|2808.0|Café Black Bear
cafe|-1375.2|799.3|Café Bump & Grind
cafe|-1295.5|410.0|Café Cubano Rosita's
cafe|-811.9|-244.3|Café Down Time
cafe|-2651.3|-4659.2|Café Déjà Brew
cafe|-270.2|1108.2|Café Déjà Brew
cafe|-529.2|-447.7|Café Mamma Cita's - Centro
cafe|-720.6|-205.0|Café Mamma Cita's - Centro
cafe|1682.6|1343.9|Café Mamma Cita's - Ocean Beach
cafe|-936.7|-987.2|Café Mamma Cita's - Tequesta
cafe|1707.3|1120.5|Café Orquídea
cafe|-2732.9|4390.5|Café The Sweetie Pie
cafe|-3735.6|2953.2|Café Tucker's Citrus Farms
cafe|-4486.4|108.7|Café Watering Hole
cafe|-4135.3|1009.0|Café e Bar Kowaachobee
cafe|-854.1|75.0|Café e Deli Coffee Break
cafe|-2667.2|-4724.9|Café e Deli Grassrivers
cafe|-339.9|3749.9|Café e Sorvete
cafe|-6882.4|183.4|Deli e Padaria Vegan VIVI'S
cafe|-5918.3|0.4|Donuts e Café Crop Circles
cafe|-6829.6|255.8|Padaria Janet's
cafe|-300.2|2298.9|Padaria Robinson's
cafe|-295.8|1796.9|Slam Coffee Co.
cafe|-6959.8|460.9|Volcano Coffee Co. - Capri
cafe|-500.6|-205.3|Volcano Coffee Co. - Centro
cafe|-1519.2|-194.0|Volcano Coffee Co. - Salton
comida|20.8|164.6|Aficiona Dough
comida|-205.6|4015.3|Alderney Joe's - Areias Poentes
comida|-417.7|865.5|Alderney Joe's - Bayside
comida|-1.0|4217.8|Alto-falante de drive-thru
comida|-1327.9|511.5|Alto-falante de drive-thru
comida|-1382.4|6443.7|Alto-falante de drive-thru
comida|-2303.7|156.9|Alto-falante de drive-thru
comida|-2769.8|4130.1|Alto-falante de drive-thru
comida|-4240.2|7197.1|Alto-falante de drive-thru
comida|-4389.2|228.9|Alto-falante de drive-thru
comida|-5229.2|3529.5|Alto-falante de drive-thru
comida|-2462.0|4174.0|Anakala Sam's
comida|-2800.1|4369.8|Armazém Cane
comida|-6331.1|3292.3|Asian Fusion
comida|-2785.6|735.5|Balcão de comida cubana
comida|2045.5|-262.6|Banca de Bebidas Barra Rosa
comida|-2748.7|784.0|Banca de amendoim cozido
comida|-2774.1|7324.8|Banca de amendoim cozido
comida|-2958.9|-3254.9|Banca de amendoim cozido
comida|-3771.7|4907.6|Banca de amendoim cozido
comida|-4832.5|-3357.4|Banca de amendoim cozido
comida|-4833.4|1893.9|Banca de amendoim cozido
comida|-4892.5|6649.2|Banca de amendoim cozido
comida|-2826.9|741.3|Banca de grelhados da feira
comida|-1295.0|6393.2|Banca de sucos tropicais
comida|-5744.9|4245.6|Banca de vinhos
comida|-6378.7|3579.2|Bar Delights Cabaret
comida|-777.6|474.6|Bar de Champanhe Hotel Anabelle
comida|-3244.5|4361.0|Bareback Bronc BBQ
comida|-4766.0|2481.1|Barraca Terra Oca
comida|-2799.2|689.6|Barraca de frutas da feira
comida|-5592.0|-1429.5|Barraca de lanches
comida|-5823.2|5279.1|Barraca de produtos agrícolas
comida|-6408.8|367.1|Better Bread
comida|257.3|549.9|Big City Coconuts - Waxman Island
comida|-775.4|-573.1|Bimyou
comida|1733.5|549.1|Bistrô Promenade
comida|-26.1|71.0|Blazed Burgers
comida|-281.0|170.9|Burger Shot - Centro
comida|1720.6|187.6|Burger Shot - Ocean Beach
comida|-1039.2|1590.3|Calypso's Crab House
comida|-3198.0|4262.6|Cantina Lola's
comida|-4871.5|-3430.5|Carla's Pantry
comida|-274.3|282.3|Chacey's - Centro
comida|-1769.9|-2504.4|Chacey's - Lado Sul
comida|-249.9|1783.2|Chido! - Estaleiro
comida|1648.7|1339.9|Chido! - Ocean Beach
comida|-4774.5|4433.3|Chihuahua Hotdogs - Balsero
comida|-361.0|-154.2|Chihuahua Hotdogs - Centro
comida|-840.6|-61.1|Chihuahua Hotdogs - Centro
comida|-4194.4|2652.8|Chihuahua Hotdogs - Emerald Springs
comida|-3553.2|-2989.2|Chihuahua Hotdogs - Grassrivers
comida|-2179.2|-5749.4|Chihuahua Hotdogs - Key Lento
comida|-1604.0|-1947.5|Chihuahua Hotdogs - Lado Sul
comida|-1423.0|-1456.0|Chihuahua Hotdogs - Salton
comida|266.6|506.8|Chihuahua Hotdogs - Waxman Island
comida|-4111.0|-2473.6|Cone Castle
comida|1703.8|1244.5|Craw Mama!
comida|-387.2|323.7|Crust Fund - Centro
comida|-253.5|1827.7|Crust Fund - Estaleiro
comida|1876.7|853.7|De'Luge Swimwear
comida|-381.3|1537.2|Deli Perkins
comida|-497.8|688.3|Deli da Casa de Ópera Galina Ballet
comida|-5709.3|4237.9|Dicken Buns
comida|-6404.7|2781.0|Dirt Merchants
comida|-2661.8|-6095.5|Doces Key Lento
comida|1580.7|220.6|Endzone - Ocean Beach
comida|-187.1|379.6|Eris
comida|-2320.3|3796.9|Famosa Hamburgueria Cody's - Ambrosia
comida|-7389.1|2202.5|Famosa Hamburgueria Cody's - Gellhorn
comida|1730.6|-144.6|Fate's Brew
comida|-181.1|4047.6|Ferruccio Tucci - Areias Poentes
comida|-6934.0|368.6|Ferruccio Tucci - Capri
comida|-252.7|2211.6|Ferruccio Tucci - Distrito Decor
comida|1585.3|1310.1|Ferruccio Tucci - Ocean Beach
comida|1857.6|688.8|Ferruccio Tucci - Ocean Beach
comida|-1210.3|-1216.9|Frank's Waffles
comida|-335.4|1734.6|Fresco
comida|-6573.9|3759.6|Grill e Bar Grill Seekers
comida|1497.3|856.0|Hambúrguer Vegano Plantfaced
comida|-6190.0|4527.5|Hank's Waffles
comida|-1320.7|2895.3|Health, Self & Happiness
comida|1415.9|1258.7|Homeslice - Ocean Beach
comida|1733.8|1049.0|Homeslice - Ocean Beach
comida|-1931.8|7133.9|Hortifruti Local
comida|-2818.0|4487.0|Jackson's Tire Co.
comida|-5195.1|-3237.7|Lagostim Cash's
comida|43.5|-1659.0|Lanchonete Brodies - Catalan Key
comida|-2028.0|-5644.8|Lanchonete Jeb's
comida|-5173.8|6900.4|Lanchonete Lennie's
comida|1499.5|1346.3|Lanchonete Urban Edge
comida|1503.1|345.5|Lanchonete Urban Edge
comida|-222.7|-71.4|Lanchonete do minigolfe
comida|-3877.4|705.3|Lanchonete do minigolfe
comida|-2032.1|1146.6|Lava-rápido RON - Balsero
comida|-1984.7|198.3|Lava-rápido RON - Salton
comida|-595.9|1885.5|Lava-rápido Xero - La Perle
comida|-1705.2|-2176.8|Lava-rápido Xero - Lado Sul
comida|1549.8|1263.2|Lickety Split
comida|-17.1|98.2|Lizzy's Glizzies
comida|-1221.4|-1812.4|Los Bollos - Peacock Bay
comida|-1162.2|-1192.5|Los Bollos - Tequesta
comida|1548.0|-183.1|Lucciano's
comida|-3087.3|4307.5|Marbles - Ambrosia
comida|-282.7|94.1|Marbles - Centro
comida|-4411.6|241.3|Marbles - Distrito Vice-Dale (oeste)
comida|-1992.8|-5335.9|Marbles - Key Lento
comida|-1281.1|-808.2|Marbles - Salton
comida|-2275.4|-3469.2|Mariscos Chumbox
comida|-3585.9|-2911.1|Marshland Burger Shack
comida|-5145.0|-3186.4|Mercadinho Jim's
comida|-2588.5|-3287.9|Mercadinho Ramon's
comida|-3267.1|4253.5|Mercearia Vortex & Percy's
comida|1916.7|-499.7|Merry Berry
comida|-204.9|3975.6|Mezzasega Espresso - Areias Poentes
comida|-6798.5|371.9|Mezzasega Espresso - Capri
comida|-344.7|2086.4|Mezzasega Espresso - Distrito Decor
comida|-899.0|-1087.4|Mezzasega Espresso - Tequesta
comida|-180.7|4007.2|Milk King - Areias Poentes
comida|-203.5|-86.0|Milk King - Centro
comida|1630.1|302.8|Milk King - Ocean Beach
comida|1821.9|1348.6|Milk King - Ocean Beach
comida|1922.3|-175.1|Milk King - Ocean Beach
comida|-1265.3|-1653.7|Milk King - Peacock Bay
comida|421.1|-1959.1|Mojito Mae's
comida|-6892.0|273.0|Nola - Capri
comida|-243.8|2176.3|Nola - Distrito Decor
comida|1752.9|-143.6|Nola - Ocean Beach
comida|-1303.4|-1634.4|Nola - Peacock Bay
comida|-1778.2|-81.8|Park N Glow
comida|-1372.7|2875.9|Peewees - Belville
comida|-160.9|-66.8|Peewees - Centro
comida|-1655.9|-2370.0|Peewees - Lado Sul
comida|-1506.5|-597.2|Pit Stop Dave's
comida|-601.4|679.6|Pizza Pete
comida|-6334.7|3493.5|Po' Co Po'Boys
comida|-1625.3|-493.6|Pollo Diablo - Aeroporto Internacional de Vice City
comida|-217.0|-39.8|Pollo Diablo - Centro
comida|-2349.0|-3264.9|Pollo Diablo - Hamlet
comida|1641.4|275.7|Pollo Diablo - Ocean Beach
comida|-2762.1|769.1|Produtos Agrícolas Antonio
comida|-2879.1|825.1|Produtos Agrícolas Hernandez
comida|-340.1|231.5|Pães Torreri - Centro
comida|-897.1|97.9|Pães Torreri - Centro
comida|-5223.8|-3453.3|Queen's Cream
comida|2018.4|-70.7|Quiosque de Coquetéis Romeo Cole
comida|-268.7|-49.3|Quiosque de Pranchas Knick Knack
comida|2134.2|-35.2|Quiosque de sucos - Ocean Beach
comida|-1246.0|1185.5|Restaurante Chez Lovelie
comida|-1181.6|11.2|Restaurante El Rincón Notorio
comida|-938.1|1553.4|Restaurante Jeudy's
comida|-1061.5|144.5|Restaurante Safia
comida|-2755.9|-3363.6|Righto Cash & Carry
comida|-6855.7|293.3|Rise and Roast
comida|-3326.8|2910.2|Rustler's Grill
comida|1167.9|-1504.8|Scoop Daddy
comida|-2812.4|-6320.6|Shrimp & Save
comida|-331.6|2315.6|Sipster
comida|-3572.6|-2824.9|Snappy's Meat Shack
comida|1988.5|-88.4|Sorvete Romeo Cole
comida|-990.5|-1020.3|Sorvete de Nitrogênio Gino's
comida|-302.3|117.1|Spin-Itch! - Centro
comida|-1065.8|-1241.1|Spin-Itch! - Tequesta
comida|-6701.4|-116.7|Sushi e Cozinha Tailandesa Chang
comida|-17.8|4201.5|Taco Bomb - Areias Poentes
comida|-1306.9|2540.9|Taco Bomb - Belville
comida|-5248.1|3513.3|Taco Bomb - Gellhorn
comida|-4241.9|7171.4|Taco Bomb - West Kalaga
comida|-4092.1|4710.9|Tenda de grelhados do Clube de Lama Caipiração
comida|-546.6|52.5|The Baker's Rack
comida|-4281.5|-336.4|The Best Burgers
comida|-4078.0|-2518.9|The Cherry Popper
comida|-3292.4|1457.1|The Chomp Stop
comida|1933.7|830.1|The Fitz-Gerald
comida|-1305.4|-1612.5|The Good Dough Bagel Co. - Peacock Bay
comida|-1170.4|221.7|Trouble & Strife
comida|1754.8|749.5|Yuma Taco
comida|-1280.6|-1626.7|Bistrô Bonds
comida|-330.6|859.9|Bistrô Igigi
comida|-1175.9|-1732.5|Bodega De Mora
comida|-942.5|1303.8|Comida Afetiva Aunt Zola's
comida|-1977.6|-2003.8|Comida Afetiva Reggie's Family
comida|-2772.2|687.8|Comida Afetiva Tisha-Wocka
comida|-2835.2|564.4|Comida Mexicana Fresca
comida|-353.2|43.7|Cozinha Bembe's
comida|-2543.0|-3443.4|Cozinha Cubana Valentín's
comida|1966.0|1081.3|Eden Grove
comida|1469.8|1339.3|Effluvia
comida|1983.5|1168.5|La Cabine
comida|-3303.0|-6587.8|La Medusa
comida|-1561.4|4379.6|La Parrilla Cubana
comida|2124.2|315.5|La Sombrilla - Ocean Beach
comida|-480.6|1789.6|Lot6
comida|1963.2|-316.8|Lot6
comida|-209.4|449.1|Lounge Jagua Club
comida|-1900.8|-5500.1|Manatee's Rest
comida|-1154.4|-1995.1|Restaurante Hotel High Tide
comida|-2604.0|-3889.5|Skeeter's
comida|-1102.5|6478.7|Taverna Jacob's
comida|2085.1|1152.4|The Atoll
comida|1934.6|487.8|The Banana Hole
comida|-2530.2|-5715.5|The Cheeky Mutineer
comida|-5402.7|1153.9|The Hog House Bar
comida|-1884.0|7996.5|The Steel Drop
comida|-507.6|-811.5|Tides Bar
comida|-2472.1|-5650.4|Tiki Touchdown
comida|-2907.2|-6384.2|Área de piquenique da The Wonder Whale
bebidas|-3224.3|4261.9|Ambrosia Liquors
bebidas|-2476.3|-5972.1|Bebidas Three Sheets
bebidas|1728.8|1015.2|Corked Wine Bank
bebidas|-1987.6|-2160.9|Discount Liquors
bebidas|-661.9|1218.1|Dutch Courage
bebidas|-1300.2|-403.2|Loja de bebidas
bebidas|1677.1|392.0|Ocean Beach Liquor
bebidas|-3083.4|-6527.3|One Stop Liquor - Key Lento
bebidas|1776.4|1394.0|One Stop Liquor - Ocean Beach
bebidas|1776.8|1776.8|One Stop Liquor - Ocean Beach
bebidas|-1070.2|1265.4|Palmis Liquor
bebidas|-398.9|1262.2|Uncle Jack's Liquor - Bayside
bebidas|-6373.6|3860.9|Uncle Jack's Liquor - Port Gellhorn
bebidas|-819.8|-973.2|Uncle Jack's Liquor - Tequesta
bebidas|-752.7|1783.2|Zak's Liquor
bar|-641.5|141.6|Bar Arcadian
bar|-2966.0|4635.8|Bar Autódromo Ambrosia
bar|-1092.2|-1381.5|Bar Brasserie Full Plate
bar|1818.8|65.8|Bar Básica Living
bar|-3870.3|4975.3|Bar Clube de Lama Caipiração
bar|707.2|-1790.3|Bar Clube de Remo Vice
bar|-1028.0|-1014.2|Bar Condomínio Vice Seven
bar|-1220.4|-120.2|Bar Costeiro Riverbank
bar|-360.9|1729.2|Bar Courtyard
bar|-973.6|1562.4|Bar Externo Conch King
bar|2084.0|1372.9|Bar Externo Crystal Beach Club
bar|2008.8|1785.3|Bar Externo Hotel Albany
bar|2061.3|1608.3|Bar Externo Hotel Y
bar|-475.1|-208.8|Bar Externo Spicy Mermaid
bar|-2258.6|-5264.9|Bar Externo The Rusty Anchor
bar|1793.9|-490.1|Bar Fin & Farm
bar|-519.4|-142.2|Bar Flavors
bar|1576.6|2597.3|Bar Hotel Brandy Carmine
bar|1991.7|1584.3|Bar Interno Hotel Y
bar|-691.4|1223.7|Bar Jack of Hearts
bar|1936.6|-267.8|Bar Janus
bar|-384.5|-561.6|Bar La Terraza
bar|-2751.5|694.6|Bar Mariposa
bar|-161.9|618.3|Bar Museu de Arte do Futuro de Leonida
bar|-679.9|489.1|Bar NINE1NINE
bar|-4988.8|-3596.2|Bar Nate's
bar|-1130.1|-2059.1|Bar Principal The Banana Hole
bar|-831.5|-1424.4|Bar Tequesta Leste
bar|-761.6|462.0|Bar The Vault
bar|-6322.5|-6533.9|Bar Tiki Chicky's
bar|1987.0|-323.5|Bar VIP Açaí Dreams
bar|-3351.4|5342.0|Bar Vinhedo Paradise Wines
bar|-658.3|-822.2|Bar de Champanhe Condomínio Aurum
bar|-7239.4|155.1|Bar de Champanhe Country Club Capri
bar|1574.4|2482.8|Bar de Champanhe Crimson Palms
bar|2083.4|1121.2|Bar de Champanhe Doigt d'Or
bar|-270.0|906.0|Bar de Champanhe Gemini Tower
bar|1267.6|593.9|Bar de Champanhe Haymarket
bar|-1766.4|-474.7|Bar de Champanhe Hotel X
bar|753.5|2343.4|Bar de Champanhe Leaf Links
bar|1640.6|2382.1|Bar de Champanhe Maison Estaque
bar|1836.4|-261.7|Bar de Champanhe Positano Towers
bar|-426.8|-837.5|Bar de Champanhe Tequesta Tides
bar|-211.2|426.3|Bar do Dunk
bar|-4091.5|-3088.1|Bar do Parque de Trailers Paradise
bar|1163.0|998.3|Bar e Piscina Apartamentos Beach Rose
bar|1202.9|840.4|Bar e Piscina Apartamentos Beach Rose
bar|2094.2|1041.1|Bar e Piscina Golden Sands
bar|-387.0|-1253.8|Bar e Piscina Hotel Akio
bar|-2758.2|-6368.5|Bar e Piscina Hotel Crastenburg
bar|1960.8|1855.7|Bar e Piscina Hotel High Tide
bar|-7115.8|6.4|Bar e Piscina Hotel Pier
bar|-519.8|-580.7|Bar e Piscina Hotel Rico Huxley
bar|1738.1|1833.4|Bar e Piscina Hotel Sapphire
bar|1819.6|1591.2|Bar e Piscina Hotel Valetta
bar|-7096.0|110.1|Bar e Piscina La Costa
bar|1948.0|2025.0|Bar e Piscina La Villette
bar|1950.1|635.3|Bar e Piscina Ocean View
bar|1993.4|878.6|Bar e Piscina The Shores
bar|2015.4|27.9|Bar e Piscina The Sumerian
bar|1833.1|2094.1|Bar e Piscina Zaffre
bar|465.6|213.1|Bar e Restaurante The Savannah
bar|586.4|-2105.1|Bar na Praia Tipsy Palms
bar|105.7|583.3|Bar na Praia Zoológico Wildland
bar|-183.9|-1220.9|Bar no Deck Monezza Heights
bar|1670.8|1861.0|Bar no Lounge Hotel Sapphire
bar|-1071.2|-1316.7|Bar no Saguão Grand Majestic
bar|2073.2|967.6|Bar no Terraço Apartamentos Ocean Bay
bar|1906.9|815.3|Bar no Terraço Calique
bar|1876.8|892.0|Bar no Terraço Hamilton Hotel
bar|1382.7|241.4|Bar no Terraço Harrison Harbor
bar|-578.2|-594.0|Bar no Terraço Hotel Rico Huxley
bar|-892.6|-797.0|Bar no Terraço Neo Paloma
bar|1958.2|667.7|Bar no Terraço Ocean View
bar|-1295.5|-1940.4|Bar no Terraço The Fitz-Gerald
bar|-3146.4|4047.6|Home Bar
]]

-- os 641 cenarios do jogo que nao sao de comer nem beber (codigos)
D.cenarios_nada = "002efce3 007211b5 00d32d0c 02798cd9 02c308d1 037d369f 039cac23 041cc95b 04616fae 04d8a3ab 051ab0cf 0567f8bf 05d88161 05e7379f 05f5805c 05fc4868 06f53fb5 07402b8a 07a03705 07f5164b 07f7ceeb 089650ee 089a2d90 08da83f6 08f52994 0901d91e 0a143e92 0a4a59e7 0a7e6674 0aa62a3b 0b423ce7 0b53f0a1 0b61331a 0be92a15 0c7f9d6f 0cd3ec7b 0cd5a298 0deb24d1 0e07919a 0e132f99 0e726ecf 0eac458d 0ec4a567 0f1d26a4 0f8b1dbb 0ff645fd 1005dbc8 102bc798 108261fd 126bdfe0 136eb74d 1377fd1d 14ef9bba 151ccb19 15354050 15d77d4c 15ea3162 162319ad 168ca99e 16a3a5b3 16b31ddd 173f7aa1 18171368 182a883b 183b34ee 18931ba5 18d830ff 18e41a64 1a2f6c3c 1a3ab9c6 1a751de6 1a9338c9 1a94dc17 1aadbd34 1b0344f7 1c1ff1ba 1c213b2e 1c9de9f9 1cdc344c 1e0970e9 1edc8d07 1f808e07 205e9e41 209ce39d 20acac6a 2149b141 215f6001 219b88d6 21db11a2 22244739 22255a42 2380a8bf 240964f6 24b4d1a8 254ce80a 256e182a 25aba0af 2693b4b1 26bcb2f2 26df0a58 2705aafa 270c0d05 277906bc 27ce4de8 27e63611 281e9f1e 282aafb0 283c5598 289a69e5 294c8fc5 29ca37cc 2b70ae24 2bab131e 2c16d55c 2c43d2ff 2cb2ab0b 2cd80e44 2d1507a0 2d4b22b4 2dbad9fc 2de83fa1 2e979f65 2e98ab32 2ed39a75 2f3d3f3f 2fa1f412 2fe32222 302e67d2 302f756d 3032023e 309884c6 30cf8238 313fcafc 31903812 31fcf7d8 328d429d 32e07066 32f6586a 332ba4d4 34609dac 34958448 34a2abe4 34f47057 34f5d032 35664c23 359b2a4b 35bcf519 35cace9e 35ddc03e 36d38ce5 37b14947 37c37477 37c8450d 382deff5 3885ecf7 392dfec2 3934354a 39a613ec 39bd2f54 3a3debc6 3a7ad3f6 3a9258bf 3b0545b0 3c488cd6 3ca30931 3cd974bb 3dc35ae2 3e3aa593 3e5c6b0d 3ee4a4de 3f524d8e 3f7716ad 3f8bb89e 3f91b0a9 3fb293ab 407c522c 411d26ca 41af9245 4226a092 426e2c80 42abb12b 42f05c9b 431c74e2 435a0da1 43c4fd52 44211b1e 44473e5b 44a13eda 44a5dabe 44e5537d 45080f76 45252d74 45507444 456735b1 45e20082 465ae312 46a5c780 478e9675 47c8a52b 4867e9c3 48b57901 48c37295 48e3e85c 48f3039f 4902eac8 4934fb32 49a7a885 49bec0a6 49c67393 4a31a333 4a729802 4edf0519 4f0067b6 4f17fabc 50185161 51cf9a20 53646925 53c30afb 53c5566f 53dfbb0e 548edbe7 5536868d 554c8154 558c9c86 562cb17d 56700dd7 56f2737a 579259d7 57b07a07 57c84545 584e3908 5932996b 59bad196 5a9d66a8 5aa2a51a 5ad7d015 5b1c6ad5 5c7082e0 5d1ca272 5d59f505 5d9aaf26 5e34ce62 5ecf315d 5f614a1e 5fd414d0 60176cda 6089b804 6125b52d 61a3a255 64fd2914 6543649e 65591abb 658fa5e4 65a77d70 65c8da5a 65dd0bbc 65fe0872 66013227 663e823f 669b3160 66de555e 671519d0 6763fb8a 6826476f 68299154 695765e2 6981cbb9 69d31728 6a1eda34 6ae9b31a 6bba8379 6bdde801 6c65611f 6d37569e 6dfaddf9 6e0d3e3d 6e4d81ee 6e779613 6e8d20ec 6f2eeaa7 6f76b60f 6f797360 6fca9678 707b59ad 707f6da9 70978541 70a9ecd3 7105a9df 7140c83a 7187f3f7 71b2e70e 72cd03e6 739ec644 7416a5a3 74a70e3a 74d2c4da 74d507f6 74ed5907 75b7a5c7 75fe6929 77445d4c 777e1c7e 7785b0ce 779af551 77b22742 77b8bc60 77b9218d 77b9db1c 77d283f2 7801796b 780c425a 7886a39b 78e223e5 79245b1c 797321eb 79b66060 7a36875a 7afe51be 7bc83cd5 7bd2e9eb 7c1deff5 7ccd8c4e 7cfbb958 7d0ba167 7d0ffa51 7d494973 7d7d1a98 7dbc70e5 7f189239 7fee33b4 802a21fa 80dcfa90 81f4ef45 821d9e72 821e9167 8236b885 83504c9c 83d4bc3f 841634ab 8444291c 84b11560 84bd61f5 84c72295 850abd1f 8523d583 85971dbf 86cd05a3 871daefc 873c02e9 87748f67 878cf877 879973ea 879d528c 87a6d911 87e0781f 88755249 889397d6 88e358cb 88e7cf39 89271c8d 8937b731 895f59ef 8a3fd5bc 8aa25f61 8b90cc21 8c1ce2f3 8cd08acc 8dcc66ad 8e11908e 8ebff16b 8ec5546e 8efe1a7d 8fb274f4 900dbe8e 9074d356 90cd4bbe 90d164b9 90dadcf6 91322a9f 91698223 91cddbb7 92372543 924f0761 9315bead 94246746 9543a08e 966b6182 966c6544 96ad9101 978f91cc 98198657 9885f3f1 996d3eca 99abdb12 9a394245 9a6ed19f 9b61598c 9ba104c1 9bd450a8 9c030b20 9c6dd335 9d481955 9d68b197 9d696a5a 9df29bb7 9dff1839 9fa40385 a05f35c3 a16bac02 a1784d18 a1d77bbf a1e6d488 a1fe7ed0 a2141127 a23c560a a288f3f5 a2e24f2f a36a0fa0 a3a131c9 a45f2c99 a5644c72 a581424f a5ef17d5 a6268cb2 a6e5ec27 a7e4aeb4 a7f5b007 a7f95286 a8d07dd7 a8febf47 a9227024 a98783f1 a9947e59 aa84bf09 aaaa74bd aab38cf3 aad69efe ab1df317 ab3e7958 ab48b0a6 abb711bf ac030b3e ad3f9b58 ad5c9085 ae721438 aed6a34c aee380d4 af47382d af92dd46 afd0179d b0941cd8 b16f0a09 b289b656 b2a98bf0 b31aa187 b3e7e372 b5c3659e b6097f99 b657341b b83c2322 b8843e57 b8c21a33 b95aabb6 b99aa242 b9e863ba bae80858 bb15628b bc18f170 bc467459 bc6c3e39 bc8ecb21 bcce7a16 bcd362c5 bde18160 beb35f78 bfb0c2e9 c0014066 c0364b35 c06bbbf3 c0c7caab c18b708b c1b4d5a9 c1ff2052 c244946d c246109d c324c6c5 c3ed327f c4fc24f9 c5b2c76a c5b83646 c62144f0 c6315488 c66db5bb c68dba5f c698a304 c7225c81 c73ecead c7d108b4 c82a72ee c8c29e86 c9ec1b0f ca0d442a ca18e074 ca2cbe6e ca681fe7 cb4a4e11 cba221f0 cbf5a016 cc6aff08 ccb80502 cd6e317d cdb3e362 ce2530b4 ce55054b ce5d1b62 ce7f7450 ceaee720 ceddb381 cf0ba1ef cf24dd08 cf6a3946 cfa764bc cfc20df1 cfcf7aa5 d09d982d d10e8119 d123dc52 d12777ce d12b62f9 d1ba5830 d1bed355 d1dfdd12 d28000e2 d2cb9d8a d2ef469d d3d57c9d d3e53d14 d447afe4 d59f2af0 d5abed22 d5b73992 d5ba327d d6a61a28 d6b091a2 d74b1ef9 d764a948 d7b1f44e d7d5dc84 d86b0139 d9fb3c93 da153b54 da9a5d5d db4724a2 dbd1d6a9 dbf70f7b dc7c75ee dcb81add dd702d76 defe3fe2 e039e71e e0752ec6 e1d399ad e1e8d144 e2bca31d e2e75c5d e3178ab0 e401deb2 e4166a86 e430ad4c e514302f e5de56e2 e6a22895 e6d08502 e713b2ca e72ae9d2 e7b42fe6 e7ecb39a e7fe060b e82c6c29 e8b27729 e8e1ba72 e947f606 e971607c e984db42 e9b43937 e9ea1b00 ea729a0c ea94426f eb184842 eb212a8a ec6ddef7 ed1d17eb ed4a0e06 ed7ef674 edfda589 ee1e4403 ee7ed183 ef048ffd ef21b7ed ef7c9eca ef965a76 f0a986d7 f0b1025b f1dc3deb f235d2d9 f27a5834 f2b9d1cf f3343a59 f339e9d1 f359a823 f37e3366 f3d744ad f468ea13 f473d08c f4967bf8 f4bcf4d1 f4dd2da1 f585ec47 f6c521b4 f71f5eff f7356024 f7686bfa f76951b9 f7e1df3b f8a0e6e6 f8c95634 f8e3ae4c f923c1bb f9532e23 f96c7ea6 f9ab6f11 f9bc476c f9eae62c fa6446e1 fb48d8b6 fb7e88ac fc243571 febc1160 fed8352f ff0745a0 ff57ed99"
-- e as cenas que so o seu personagem usa (sentar, encostar, deitar, malhar, celular): tambem nao sao de comer nem beber
D.cenarios_nada ..= " 03f4c5c7 0428de6d 0681068a 0735256d 09e69f60 14b8208e 17674f9d 17b79495 1a1b46e1 1a5b954d 1b71ccec 1e350b55 21e44859 234b0955 26ae63ad 27800188 2ce00ce4 2d54e64b 2e031a9b 3039478f 3265f0f6 33e40ac8 36dc9a20 3e5f62a0 40ae8c07 41680d71 45631e3c 46e08251 48c38544 4ac78505 4b54ee60 4f4b8b62 56b25d88 56dd3291 5ac44130 5de7406a 5f9cd832 6327f410 65ccb4c3 68438411 6aa8ed08 6cd56daa 6dd7b1bd 6e9fdff8 721199da 729e8342 736f6b34 77702e02 7bb72381 7e1043f0 7f29ce86 81bdca66 8438a898 8902227d 892a5018 8d5229c6 8f22440c 928d0b65 93a93a90 965a651c 99c21475 9f7be3cf 9f93adea ad80a135 adaf4f1a ae3e9baf afac6bd4 b88c23cd bb88c18b bea55f58 c130d174 c14878ed c53f0ec2 c5704764 c5f1a2a9 c86e9f1f ca48d531 cac616b9 cdf1912d cefce586 cf995c75 d2d9032d d3ce86e9 d831e897 d87d481c de4b0e24 e20ba6aa e6b77638 e8099a2e e85bcc38 eb007357 ec7a3741 edb262c5 ee725a35 f0bc5e67 f1f3d4d5 f36e2a9c fb02790a ff422eed"

-- animais do GTA VI: modelo (64 bits)|nome|genero|tipo|carne|marcas (p = perigoso, r = rastro em terra)
D.bichos = [[
E16499EB1B7A6734|jacaré|m|perigoso|3|pr
75DC0C5E975003E9|morcego|m|protegido|0|-
9B9FEE98564DB3BA|bicho|m|ignorar|0|-
ABF29905BA5594FB|ganso-do-canadá|m|caca|2|-
97C00560D0D0052F|papagaio|m|protegido|0|-
1A26B4B813B85FF2|peru-selvagem|m|caca|2|r
E5AC21F019D0FEAB|rã-touro|f|caca|1|-
E822A22C68E824A8|rã-touro|f|caca|1|-
238089A714D7AC04|sapo|m|nao|0|-
6F870D43337CE0B5|sapo|m|nao|0|-
8EBF18A914C983AF|sapo|m|nao|0|-
1D114E22446C969D|sapo-cururu|m|veneno|0|-
368842D42E48262F|sapo|m|nao|0|-
20637CADD3E166C4|pássaro|m|protegido|0|-
C0ED404234110767|pássaro|m|protegido|0|-
CB7E79FB88843E3B|carcará|m|protegido|0|-
79B88D477D9BB0D3|pássaro|m|protegido|0|-
F4023397EF3B54C1|pássaro|m|protegido|0|-
389F3B73FB0A0D87|galinha|f|domestico|0|-
502A0DAC6F986643|galinha|f|domestico|0|-
D4B6BD5542F359A2|galinha|f|domestico|0|-
3851359D5123190C|galinha|f|domestico|0|-
8E247A08E7E47EFC|papagaio|m|protegido|0|-
CF12CC90403B0EC9|pássaro|m|protegido|0|-
23FB60934E938F92|grou|m|protegido|0|-
1EB9238F686A8FFC|pássaro|m|protegido|0|-
B63445F9AC41BF1A|dodô|m|protegido|0|r
F57BB1C97ED148F6|dodô|m|protegido|0|r
2DA2039A58ECB543|dodô|m|protegido|0|r
13ABF047DDA07FBD|pato-selvagem|m|caca|1|-
C8075BDF1823F37E|pato-selvagem|m|caca|1|-
F85DA27F7CF047AE|pato|m|domestico|0|-
269141C438965D23|pato-selvagem|m|caca|1|-
417BD40508A721A1|águia|f|protegido|0|-
D0EC2CA8803C2C63|águia|f|protegido|0|-
03BB33360683F90B|águia|f|protegido|0|-
66AF9CE05E7DB99C|garça-branca|f|protegido|0|-
47848F158B3BCBB2|falcão|m|protegido|0|-
50781DF9655BC276|pássaro|m|protegido|0|-
6380BA3264E90DFF|pássaro|m|protegido|0|-
F54FE917BD4C3602|flamingo|m|protegido|0|-
C5B27CA43A97C6F4|pássaro|m|protegido|0|-
A89CE0D2D897711A|pássaro|m|protegido|0|-
794B7CF4C221BC3C|pássaro|m|protegido|0|-
19C29F14560B5178|ganso-do-canadá|m|caca|2|-
F531FC253EC0DCAA|pássaro|m|protegido|0|-
2804EC5DF4CCB358|pássaro|m|protegido|0|-
36AFAD903A6373FB|pássaro|m|protegido|0|-
1B875A15A0B28457|gavião|m|protegido|0|-
2921491F2AC19A7B|gavião|m|protegido|0|-
EC7925849ED0145C|garça|f|protegido|0|-
47A5CCE1B8B37FBF|garça|f|protegido|0|-
654A68ABE90DC342|garça|f|protegido|0|-
C9F1FF591AA8C2E2|íbis|m|protegido|0|-
B778A297C781F9F8|íbis|m|protegido|0|-
756FFE347C563523|pássaro|m|protegido|0|-
A069DB761A405E2F|pássaro|m|protegido|0|-
0972600D7E9EA1EC|pássaro|m|protegido|0|-
94C42965DC9945D4|pássaro|m|protegido|0|-
7FAA4948BF9821A5|pássaro|m|protegido|0|-
BA83FD7BCC9015C9|pássaro|m|protegido|0|-
0C667DA1D98DF38F|pássaro|m|protegido|0|-
C4E07D71B2C0169C|pássaro|m|protegido|0|-
1C0F8062993A5CE7|águia-pescadora|f|protegido|0|-
06AE53F9F9416B58|coruja|f|protegido|0|-
428AC324A19BFBBA|coruja|f|protegido|0|-
698E5BAC8D94EA77|papagaio|m|protegido|0|-
86D61B446B73A0F8|papagaio|m|protegido|0|-
E6BB03754CFEC831|papagaio|m|protegido|0|-
EFF1C667AF06119D|papagaio|m|protegido|0|-
0AA3E2E476FA97F0|pombo|m|caca|1|-
5346443AEC578397|pavão|m|domestico|0|-
D955E0D015E02B62|pelicano|m|protegido|0|-
FF5E4870D8D101D6|pelicano|m|protegido|0|-
BA88840521297B20|pelicano|m|protegido|0|-
C938B3B02E22482C|pombo|m|caca|1|-
4AA229ACA02A13CB|pássaro|m|protegido|0|-
147405EB1BD01145|pássaro|m|protegido|0|-
CCE78F4460AAE5DE|pássaro|m|protegido|0|-
984A14C449F3CDB2|pardal|m|nao|0|-
D5A1FD9B84AE619A|colhereiro|m|protegido|0|-
F0BB751A736358B5|cabeça-seca|m|protegido|0|-
FF86739986095A63|cisne|m|protegido|0|-
2F357042A15FAD2D|pássaro|m|protegido|0|-
B8D81A56022438CD|peru-selvagem|m|caca|2|r
A13F54B1AF590A18|peru-selvagem|m|caca|2|r
5A35DA930DAC25E3|urubu|m|protegido|0|-
BFD0011105057E26|urubu|m|protegido|0|-
46BD640CDD63D62D|pássaro|m|protegido|0|-
0A7F85B3E3323FAE|pássaro|m|protegido|0|-
3CB90BFC619E954A|bicho|m|ignorar|0|-
1BB77C8D529BAC74|bicho|m|ignorar|0|-
134769313A7D4BB8|bicho|m|ignorar|0|-
E90F78054BF7F874|bicho|m|ignorar|0|-
FA07F410237F860F|bicho|m|ignorar|0|-
8DF822EE92F4A98E|bicho|m|ignorar|0|-
7F9C9A53448B095E|bicho|m|ignorar|0|-
763AEC56FEF02612|bicho|m|ignorar|0|-
394D5729078711DB|bicho|m|ignorar|0|-
31A72D634EE06CFC|bicho|m|ignorar|0|-
7EFE132328B8A025|bicho|m|ignorar|0|-
7EB1764F767D6DB6|bicho|m|ignorar|0|-
7DB8AF74BA896E37|bicho|m|ignorar|0|-
4299AEC38CEBAA55|bicho|m|ignorar|0|-
F2ECFE4F3DADC788|bicho|m|ignorar|0|-
14DD6EE78894DBED|bicho|m|ignorar|0|-
F91F69A1FA7E3482|bicho|m|ignorar|0|-
7443A70527844EB4|bicho|m|ignorar|0|-
590C4FEC573771A1|bicho|m|ignorar|0|-
A6DA38950FE0CD06|bicho|m|ignorar|0|-
3483B991545EB8C3|bicho|m|ignorar|0|-
E07715A62483A78F|bicho|m|ignorar|0|-
9C2151090FF80B2A|bicho|m|ignorar|0|-
0B135E2D42816BCB|bicho|m|ignorar|0|-
0D8BB09A64DBF5F9|bicho|m|ignorar|0|-
B6E532E2CA5A44DB|bicho|m|ignorar|0|-
6BF3296CA050F086|bicho|m|ignorar|0|-
5BA85D8A8C5DF8FF|bicho|m|ignorar|0|-
B6A3DAC55A48CBAF|bicho|m|ignorar|0|-
20A01E0A3DFB74DF|bicho|m|ignorar|0|-
D2EB9FFBE65A59E4|bicho|m|ignorar|0|-
F9E6D0D00315F95F|bicho|m|ignorar|0|-
5768F373FBEB1D09|bicho|m|ignorar|0|-
6F4CD19325065B7F|bicho|m|ignorar|0|-
AC1AD04D7334E54B|bicho|m|ignorar|0|-
43593B465A4CAEE5|bicho|m|ignorar|0|-
C70D3751ADB2F360|bicho|m|ignorar|0|-
E525FB690D0F7922|bicho|m|ignorar|0|-
55583DCC6F7F4F4D|bicho|m|ignorar|0|-
8D8BB9C60CC63D76|bicho|m|ignorar|0|-
04739EA95782A9C9|bicho|m|ignorar|0|-
1B4E9270B06A2E6B|bicho|m|ignorar|0|-
4B600D7CC43F914B|bicho|m|ignorar|0|-
3BC04F18C668BC47|bicho|m|ignorar|0|-
69013EA33CA9D767|bicho|m|ignorar|0|-
44C11C94F8351E3F|bicho|m|ignorar|0|-
04018E13211264C8|bicho|m|ignorar|0|-
3C01CDE11F3550CE|bicho|m|ignorar|0|-
849096680F879F41|bicho|m|ignorar|0|-
617DEE7EADF9B4E4|bicho|m|ignorar|0|-
4014084A72F4F532|bicho|m|ignorar|0|-
CBA36F16F60127AB|bicho|m|ignorar|0|-
939A6E1B351E2CB8|bicho|m|ignorar|0|-
150551C453EA7AF1|bicho|m|ignorar|0|-
16F688DD327AB1AF|bicho|m|ignorar|0|-
8B19306E7F81E808|bicho|m|ignorar|0|-
C141C11066A12B8F|bicho|m|ignorar|0|-
16D9C21E0562FBFB|bicho|m|ignorar|0|-
A7CF530F0F0C474F|bicho|m|ignorar|0|-
A81503572F836490|bicho|m|ignorar|0|-
00A7CA802D95CF65|bicho|m|ignorar|0|-
60484B4C8192A3B9|bicho|m|ignorar|0|-
E3B9AC6FEE19E020|bicho|m|ignorar|0|-
7A97E18CDE705A15|bicho|m|ignorar|0|-
B2B38E40FE17F532|bicho|m|ignorar|0|-
B2C77AE94D15791C|tatu|m|caca|1|r
8CC3B15E89B87F37|morcego|m|protegido|0|-
77DC3510037DCE9B|urso-negro|m|perigoso|5|pr
0A96439A006436D6|urso lendário|m|perigoso|5|pr
2FFE1F58C74E6F91|urso-polar|m|protegido|0|pr
A10C2CC40A899475|urso-polar|m|protegido|0|pr
7A838884E2AD865C|javali lendário|m|invasora|4|pr
2110B54523C9864C|javali|m|invasora|3|r
63CD79FA8E9A2350|javali|m|invasora|3|r
D6E4129A62C09770|javali|m|invasora|3|r
FC68E808B510F820|lince-pardo|m|caca|1|r
7921A5A962E0157A|lince-pardo|m|caca|1|r
4E96EEC008E84A97|gato|m|domestico|0|-
9F0F8BC9AA7474B5|gato|m|domestico|0|-
E69175F200B551C1|gato|m|domestico|0|-
BDD54D10ADBAC9D8|vaca|f|domestico|0|-
3FEAC7E484A76A55|vaca|f|domestico|0|-
9FAFF57301B2D64B|vaca|f|domestico|0|-
7B9AE43FD3812ABC|vaca|f|domestico|0|-
0EC43010C3A27EED|chimpanzé|m|protegido|0|r
813496669306689D|chimpanzé|m|protegido|0|r
E8F0840C0C341E94|chimpanzé|m|protegido|0|r
9F7EE14A86CE7875|chimpanzé|m|protegido|0|r
5BDB951FD578A409|coiote lendário|m|invasora|1|r
DF44DF5198CAF527|coiote|m|invasora|1|r
0579851101E049D1|cervo|m|caca|4|r
F66D786383A564C6|cervo|m|caca|4|r
75A05266990C8F4B|cervo lendário|m|caca|5|r
37DCBB4393B34BD3|cervo lendário|m|caca|5|r
7F18A6F247C3BD14|cervo|m|caca|4|r
46D06C3AFD2299E8|cervo|m|caca|4|r
7527005B005C813E|cervo|m|caca|4|r
696AD784718503C1|cachorro|m|domestico|0|-
DD858E36C43748F1|cachorro|m|domestico|0|-
9957513219147E9C|cachorro|m|domestico|0|-
524F727E17D9E3DA|cachorro|m|domestico|0|-
C968E5447A26CB76|cachorro|m|domestico|0|-
BF0968D0E726B44C|cachorro|m|domestico|0|-
ED4418E4994E2A59|cachorro|m|domestico|0|-
F32D888726E0B25E|cachorro|m|domestico|0|-
567E5686EE64E605|cachorro|m|domestico|0|-
69B3CE595C36A94F|cachorro|m|domestico|0|-
757D29DD008C9A10|cachorro|m|domestico|0|-
A90728165725A86D|cachorro|m|domestico|0|-
1FC105F712AC5FFE|cachorro|m|domestico|0|-
4CEF56F74A60D46A|cachorro|m|domestico|0|-
D0D9D90B4952D157|cachorro|m|domestico|0|-
4FE7CCDEF490A242|cachorro|m|domestico|0|-
DBBA7C3D07B76953|cachorro|m|domestico|0|-
3F6AC9CC05284F83|cachorro|m|domestico|0|-
5FA031C389DF74AD|cachorro|m|domestico|0|-
530119CE2C8C2C7B|cachorro|m|domestico|0|-
F214BEDDCCA5D317|cachorro|m|domestico|0|-
EEB14C64725932D6|cachorro|m|domestico|0|-
F3928FEB8B3A9E6A|cachorro|m|domestico|0|-
9358E3A84ADD3C63|cachorro|m|domestico|0|-
28AA5A0B4023564A|cachorro|m|domestico|0|-
EB46F3055CFCD3B6|cachorro|m|domestico|0|-
0D218D6D1BC9A48E|cachorro|m|domestico|0|-
72FA12A8666EFEF6|cachorro|m|domestico|0|-
A09E694941B76EC4|cachorro|m|domestico|0|-
86F582C846A9860E|cachorro|m|domestico|0|-
90672F82474E460F|cachorro|m|domestico|0|-
AC8542F2AC438A96|cachorro|m|domestico|0|-
C9B1F3598F911CB1|cachorro|m|domestico|0|-
3B7318464FD78059|cachorro|m|domestico|0|-
3CD15BC7AE86F886|cachorro|m|domestico|0|-
D067B5F0EDEAFCCF|cachorro|m|domestico|0|-
7B17DF6E9F694C8F|cachorro|m|domestico|0|-
CBA22053E601503A|cachorro|m|domestico|0|-
1CFE14F55D98CE23|cachorro|m|domestico|0|-
A4042CEBCB47589E|cachorro|m|domestico|0|-
21C22A21438D2714|cachorro|m|domestico|0|-
93E7B25792C942F7|cachorro|m|domestico|0|-
E502DFE97EC6494E|cachorro|m|domestico|0|-
8948195E4814E12E|cachorro|m|domestico|0|-
A4BC403328D25299|cachorro|m|domestico|0|-
0CC7B05FA9DF60DF|cachorro|m|domestico|0|-
AB0489377890EA63|golfinho|m|protegido|0|-
B232025905F80B59|golfinho|m|protegido|0|-
540996C4036DDA07|raposa|f|caca|1|r
45B215F3E2E37C29|raposa lendária|f|caca|1|r
C225F547AA7BB0CB|raposa|f|caca|1|r
4E7DBE50742DC605|raposa|f|caca|1|r
124BF883A1E481BB|raposa|f|caca|1|r
CAFD90900985BFF8|cabra|f|domestico|0|-
00DA84A590E30D7C|cabra|f|domestico|0|-
1F9F0353C3D4A451|cabra|f|domestico|0|-
3221ACA0CDC1F58D|cavalo|m|domestico|0|-
8E6929B2E73E3F2C|cavalo|m|domestico|0|-
D408A41533BD716D|cavalo|m|domestico|0|-
2B36F9213FE774F5|macaco-rhesus|m|protegido|0|r
41DB242711A2662C|peixe-boi|m|protegido|0|-
B583B1BEC277B731|peixe-boi|m|protegido|0|-
C24CB5299FDF7046|macaco-prego|m|protegido|0|r
3043EB5B92788CE1|rato|m|nao|0|-
96C46FF5B2DF4D34|rato-d'água|m|caca|1|r
7F0C451F063187D9|nútria|f|invasora|1|r
0C5D1D77DB4D674B|gambá|m|caca|1|r
8C685EA75A1C78D2|gambá|m|caca|1|r
CE236E48E657B076|lontra|f|protegido|0|r
C6E7E49266B1EE9F|pantera-negra|f|protegido|0|pr
03609D1A43FB5AA9|pantera-da-flórida|f|protegido|0|pr
26417F50D0746FE7|pantera-da-flórida|f|protegido|0|pr
E33C86AE4646CB4E|pantera lendária|f|protegido|0|pr
492FE28995737A67|pantera-negra|f|protegido|0|pr
1BBCE74E70DFE583|porco|m|domestico|0|-
11407CE84A6C4684|coelho|m|caca|1|r
006B6DFC5EEB3E19|coelho|m|caca|1|r
E63EE319C8A9EFB1|guaxinim|m|caca|1|r
FB70E5F41A8EB361|guaxinim|m|caca|1|r
AF03E34B3CAEFB2A|rato|m|nao|0|-
A935F87073B6349B|ovelha|f|domestico|0|-
7D7C7A5D05A3AF5C|ovelha|f|domestico|0|-
D4895EB93B0B210D|cangambá|m|caca|1|r
785067786233950A|esquilo|m|caca|1|r
E7F7F58DC54686D9|tigre-de-bengala|m|protegido|0|pr
EDAC520B2013A1B1|baleia|f|protegido|0|-
070D9F2B5087B7DD|baleia|f|protegido|0|-
32AB66A590F10B28|baleia|f|protegido|0|-
1F1EF3358EC2F4BC|baleia|f|protegido|0|-
DD7F9E77506B9B78|baleia|f|protegido|0|-
D824844D21A18524|jacaré|m|perigoso|3|pr
2BAC3FDB15AB81A9|jacaré|m|perigoso|3|pr
CC163C23E5B4C53A|jacaré|m|perigoso|3|pr
3B07B997653A57C7|jacaré lendário|m|perigoso|4|pr
16CE78044EED2B21|jacaré de duas cabeças|m|perigoso|3|pr
60B6B703517AE350|jacaré-de-óculos|m|invasora|2|pr
4F1EA219DAA1FD01|crocodilo-americano|m|protegido|0|pr
B6F798137791350D|crocodilo-americano|m|protegido|0|pr
886820B8B82C3E9E|crocodilo-americano|m|protegido|0|pr
15E27C8DD4E7B55B|crocodilo-americano|m|protegido|0|pr
261B04D6FAF12141|crocodilo-americano|m|protegido|0|pr
F5AFAB9D3DC3D199|iguana-verde|f|invasora|1|r
6C1530B04FACC889|iguana-verde|f|invasora|1|r
6DE86F7C80E4767B|iguana-verde|f|invasora|1|r
8F3CE1C977482FDA|iguana-verde|f|invasora|1|r
59ABAFB7C55375A6|iguana-verde|f|invasora|1|r
09DF2A8FEA549FC7|lagarto-monitor|m|invasora|1|pr
2B85548FF876EBAC|cobra-coral|f|veneno|0|pr
3899C402EF91761F|cobra inofensiva|f|nao|0|r
00B008B15630F9F8|mocassim-d'água|f|veneno|0|pr
89123293AF13E8B0|cobra inofensiva|f|nao|0|r
F5D268E5D381D898|píton-birmanesa|f|invasora|2|pr
80CA317ECF58197A|píton-birmanesa|f|invasora|2|pr
A2EEE55DE09E0892|píton-birmanesa|f|invasora|2|pr
DA416CD962204047|cascavel|f|veneno|0|pr
4543FAFF6B46C0C7|jabuti|m|nao|0|r
D9FAD6DC1C50C60C|jabuti-gopher|m|protegido|0|r
397755239C9BED8E|tartaruga|f|protegido|0|-
80EEF5A7F4B0D9A7|tartaruga|f|protegido|0|-
2FF03F5EA4157F80|tartaruga|f|protegido|0|-
5B60C3986164BFBB|tartaruga|f|protegido|0|-
]]

-- veiculos sem combustivel (fora) e eletricos: modelo (64 bits)|tipo
D.veiculos = [[
70D54E4D43616BCB|fora
C90B5928E300DA7F|fora
475005FA83394E3E|fora
51FE21298AB08763|fora
B8A9409BD69C586C|fora
C6886898E7AAE4AF|fora
036FE6FD0A3959A0|fora
7F6580222551992E|fora
3CBD42C50F146E14|fora
7859CDC26928CE2D|fora
B961DE72C18EDF77|fora
8EA8FC103C513F9A|fora
1E24E10BAA8F013A|fora
F5CCDB992CA0BFD0|fora
3B2B126772B99471|fora
B65A13C589DAA389|fora
590417B30B283C70|fora
F2126B1FE8E6E83C|eletrico
]]

-- lava-rapidos e Pay 'n' Spray: x|y|nome
D.lavagens = [[
-1698|-2164|Lava-rápido
-1779|-85|Lava-rápido
-1987|197|Lava-rápido
-3160|-3480|Lava-rápido
-597|1887|Lava-rápido
-3003|-3244|Lava-rápido de Hamlet
-2704|4013|Pay 'n' Spray - Ambrosia
313|3752|Pay 'n' Spray - Areias Poentes
-1829|357|Pay 'n' Spray - Balsero
-632|-253|Pay 'n' Spray - Centro
-4206|-265|Pay 'n' Spray - Distrito Vice-Dale (oeste)
-444|1766|Pay 'n' Spray - Estaleiro
-6303|-666|Pay 'n' Spray - Grassrivers
-5747|6637|Pay 'n' Spray - Grayson
-2966|-3442|Pay 'n' Spray - Hamlet
-2479|-6045|Pay 'n' Spray - Key Lento
-1134|1208|Pay 'n' Spray - La Perle
-1078|6522|Pay 'n' Spray - Millport
1824|917|Pay 'n' Spray - Ocean Beach
-6585|3905|Pay 'n' Spray - Port Gellhorn
-1573|-1630|Pay 'n' Spray - Salton
-6428|-6281|Pay 'n' Spray - Southwind
1488|2146|Pay 'n' Spray - Washington Beach
-4980|-3444|Pay 'n' Spray - Watson Bay
135|290|Pay 'n' Spray - Waxman Island
]]

-- carregadores de carro eletrico: x|y
D.carregadores = [[
-1042|-2109
-1087|5323
-123|1913
-1286|6297
-1292|2606
-1306|2882
-139|2224
-1381|1111
-1404|1111
-1444|2523
-150|4136
-1639|-1817
-1698|-673
-1703|-875
-1716|-461
-1720|-3574
-1790|2719
-1827|-3542
-1847|-3514
-1877|-3564
-189|-1941
-2007|-5309
-2014|-5177
-2084|7328
-2115|-684
-2116|-797
-2126|-685
-2209|-831
-2230|3767
-224|2066
-228|1879
-2296|395
-2393|-3493
-240|-1196
-246|3878
-2463|-5681
-249|-939
-2572|-5761
-2602|-4590
-2615|-2920
-2627|6070
-2663|4170
-2699|-31
-2734|-6379
-2774|-6420
-2785|4604
-2802|8061
-2886|4551
-2925|4335
-2950|4383
-2998|4439
-3164|4288
-336|740
-3383|5308
-3596|-2813
-3770|-2649
-3819|-2577
-4000|712
-4027|-2416
-409|-527
-4109|-2336
-419|1579
-4198|7161
-470|775
-4917|1673
-5022|-3442
-508|4789
-5207|-7290
-5261|3547
-5292|1127
-572|1415
-572|1415
-580|4929
-5861|5303
-6245|3041
-6335|4016
-6338|266
-6378|-6414
-6396|2587
-6504|160
-651|3197
-6560|-171
-6640|2650
-6738|182
-6834|429
-694|-1352
-695|1142
-7007|-25
-7011|247
-7019|33
-7102|170
-7170|221
-7178|82
-718|74
-73|-1025
-76|-1795
-773|2713
-780|875
-781|6221
-965|-1188
1260|2118
1283|451
1380|252
1408|921
1433|1313
1449|739
1455|507
1491|2510
1508|1254
1553|1429
1581|-1521
1624|436
1626|436
18|1155
1717|-1189
1757|1215
1828|681
1867|-1564
1867|-1564
1977|-4
2001|1516
207|-470
304|3552
391|348
577|-2033
689|-546
776|2300
]]

-- 16 icones do HUD (64 x 64, brancos): transparencia compactada em pares "valor quantidade" (hex)
D.icones = [[
alerta 00ff00a00f02003e9f02003d1f01ff021f01003c9f01ff029f01003b3f01ff043f01003abf01ff04bf0100393f01ff063f010038cf01ff06cf0100375f01ff085f010036df01ff08df0100356f01ff0a6f0100330f01ef01ff0aef010f0100327f01ff0c7f0100310f01ef01ff0cef010f0100309f01ff0e9f01002f1f01ff101f01002e9f01ff109f01002d3f01ff06ef013f0100023f01ef01ff063f01002cbf01ff068f0100048f01ff06bf01002b3f01ff077f0100047f01ff073f01002acf01ff077f0100047f01ff07cf0100295f01ff087f0100047f01ff085f010028df01ff087f0100047f01ff08df0100276f01ff097f0100047f01ff096f0100250f01ef01ff097f0100047f01ff09ef010f0100247f01ff0a7f0100047f01ff0a7f0100230f01ef01ff0a7f0100047f01ff0aef010f0100229f01ff0b7f0100047f01ff0b9f0100211f01ff0c7f0100047f01ff0c1f0100209f01ff0c7f0100047f01ff0c9f01001f3f01ff0d7f0100047f01ff0d3f01001ebf01ff0d7f0100047f01ff0dbf01001d3f01ff0e7f0100047f01ff0e3f01001ccf01ff0e7f0100047f01ff0ecf01001b5f01ff0f7f0100047f01ff0f5f01001adf01ff0fcf010f0100020f01cf01ff0fdf0100196f01ff11ef01bf02ef01ff116f0100170f01ef01ff26ef010f0100167f01ff287f0100150f01ef01ff13cf02ff13ef010f0100149f01ff12ef012f0100022f01ef01ff129f0100131f01ff135f0100045f01ff131f0100129f01ff132f0100042f01ff139f0100113f01ff144f0100044f01ff143f010010bf01ff14cf010f0100020f01cf01ff14bf01000f3f01ff16df017f02df01ff163f01000ecf01ff30cf01000d5f01ff325f01000cdf01ff32df01000b6f01ff346f01000a2f013f342f0100ff00c6
casa 00ff00ff00619f02003d9f01ff029f01003b9f01ff049f0100380f01af01ff06af010f0100350f01cf01ff08cf010f0100330f01cf01ff0acf010f0100310f01cf01ff0ccf010f01002f1f01cf01ff0ecf011f01002d2f01ef01ff10ef012f01002b2f01ef01ff12ef012f0100292f01ef01ff14ef012f0100272f01ef01ff16ef012f0100255f01ff1a5f0100235f01ff1c5f0100215f01ff1e5f01001f5f01ff205f01001d8f01ff228f01001b9f01ff249f0100199f01ff269f0100179f01ff289f0100140f01af01ff2aaf010f0100128f01bf05df01ff20df01bf058f010018bf01ff20bf01001ebf01ff20bf01001ebf01ff20bf01001ebf01ff20bf01001ebf01ff20bf01001ebf01ff20bf01001ebf01ff20bf01001ebf01ff0c9f017f069f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001ebf01ff0c3f0100063f01ff0cbf01001e6f01ff0c3f0100063f01ff0c6f01001e0f018f01bf0b2f0100062f01bf0b8f010f0100ff00ff0091
chuva 00ff00e23f041f0100370f016f01cf01ff06df018f011f0100336f01ef01ff0b9f010f01002f0f01bf01ff0eef013f01002d0f01cf01ff115f01002ccf01ff132f01002a7f01ff14df010f0100281f01ff167f0100240f014f017f019f01df01ff16ef010f0100210f019f01ef01ff1b5f0100204f01ef01ff1d9f01001f5f01ff1fcf01001e2f01ff21001ecf01ff21cf015f01001b5f01ff24df012f010019af01ff25ef012f010018ff27ef010f0100162f01ff287f0100163f01ff28ef0100162f01ff293f010016ff295f010016cf01ff286f0100166f01ff283f0100160f01ff280f010017df01ff26bf0100189f01ff266f0100181f01ef01ff24df010f0100193f01ef01ff22ef012f01001b1f018f01bf19ff06cf016f010f0100370f014f017f025f011f0100ff00ff00a55f01ef01bf010f0100070f01bf01ef015f0100084f01ef01bf010f010025df01ff023f0100075f01ff02cf010008df01ff026f0100243f01ff031f010007af01ff02af0100072f01ff032f0100249f01ff02cf0100071f01ff034f0100078f01ff02df010025ef01ff026f0100076f01ff02ef010008ef01ff026f0100244f01ff031f010007cf01ff029f0100074f01ff031f010024af01ff02af0100071f01ff033f0100079f01ff02cf0100240f01ff035f0100078f01ff02df0100070f01ef01ff025f0100245f01ff030f010007df01ff028f0100075f01ff030f010024bf01ff029f0100072f01ff032f010007af01ff02af010025ff034f0100077f01ff02cf010008ff035f010025bf01ff01cf0100083f01ff024f010008af01ff01cf0100273f01000a1f02000a3f0100ff0017
combustivel 00ff00ff008eff1a000a4801d701e70180010018ff1a000adf01ff039f010017ff1a00090801f701ff049f010016ff1a000a8f01ff059f010015ff1a000a0801b701ff059f010014ff1a000b0801b701ff059f010013ff050010ff05000c0801b701ff059f010012ff050010ff05000d0801b701ff0540010011ff050010ff05f70197011001000b0801b701ff0440010011ff050010ff07ef016801000b4001ff0440010011ff050010ff09c701380100094001ff0440010011ff050010ff0b9701100100074001ff0440010011ff050010ff05ef01ff06ef01680100064001ff0440010011ff050010ff0510019701ff07c701380100044001ff0440010011ff050010ff0500023801c701ff079701100100024001ff0440010011ff050010ff0500046801ef01ff06400100024001ff0440010011ff050010ff05000510019701ff05400100024001ff0440010011ff050010ff0500075801ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100024001ff0440010011ff1a00074001ff04400100025001ff0440010011ff1a00074001ff04780100011001df01ff0440010011ff1a00074001ff05e701cf01ff04d70108010011ff1a00074001ff0af70128010012ff1a00073001ef01ff0960010013ff1a000808016001bf01ff069f010014ff1a000b20018701e701ff02d70108010014ff1a000e5801af0128010015ff1a0022ff22001eff22001eff22001eff22001eff22001eff2200ff0097
corpo 00ff00df0f013f020f01003b8f01ff048f0100398f01ff068f0100371f01ff081f0100366f01ff086f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100367f01ff087f0100369f01ff089f0100340f01bf01ff0abf010f0100310f01cf01ff0ccf010f010030cf01ff0ecf01002f6f01ff106f01002edf01ff10df01002d3f01ff123f01002c7f01ff127f01002c7f01ff127f01002c7f01ff127f01002c7f01ff127f01002c4f01ff124f01002def01ff10ef01002e7f01ff107f01002e0f01df01ff0edf010f01002f2f01ef01ff0cef012f0100312f01df01ff0adf012f0100330f018f01ef01ff06ef018f010f0100360f015f017f01bf027f015f010f0100ff00ff001e
folego 00ff00a50f017f023f01003caf01ff025f01003b4f01ff030f01003a0f01ef01ff02cf01003bbf01ff038f01003a6f01ff043f0100392f01ef01ff03ef01003acf01ff04af0100397f01ff055f0100382f01ff061f0100370f01df01ff05cf0100388f01ff068f0100374f01ff074f0100360f01ef01ff070037af01ff07af0100365f01ff086f0100351f01ef01ff081f010035bf01ff08df0100357f01ff098f0100342f01ff0a4f010034cf01ff0a0f0100338f01ff17df010f0100253f01ff182f0100250f01df01ff177f010026af01ff17cf0100264f01ff17ef011f0100250f01ef01ff175f010026bf01ff17af0100266f01ff17df010f0100250f01af01bf0cff0b3f0100330f01ff0a8f0100343f01ff09cf0100357f01ff08ef012f010035af01ff086f010036df01ff07af0100360f01ff07ef010f0100363f01ff074f0100377f01ff068f010038bf01ff05cf010f010038ef01ff052f0100381f01ff056f0100394f01ff04bf01003a7f01ff03ef011f01003abf01ff034f01003bef01ff029f01003b1f01ff02df010f01003b5f01ff022f01003c8f01ff017f01003dbf01cf01003eef011f01003d2f015f01003e0f0100ff00a7
fome 00ff00ff00684f010f0100270f016f012f0100018f01bf038f0100015f016f01000b7f01cf010f0100250f01cf01ff013f010001bf01ff03bf0100017f01ff01cf01000a7f01ff01cf010f0100249f01ff023f010001bf01ff03bf0100017f01ff026f0100097f01ff02cf010f010023df01ff023f010001bf01ff03bf0100017f01ff02bf0100097f01ff03cf010f010022ff033f010001bf01ff03bf0100017f01ff02bf0100097f01ff04cf010f010021ff033f010001bf01ff03bf0100017f01ff02bf0100097f01ff05cf010f010020ff033f010001bf01ff03bf0100017f01ff02bf0100097f01ff06cf010f01001fff033f010001bf01ff03bf0100017f01ff02bf0100097f01ff07cf010f01001eff033f010001bf01ff03bf0100017f01ff02bf0100097f01ff08cf010f01001dff033f010001bf01ff03bf0100017f01ff02bf0100097f01ff097f01001dff033f010001bf01ff03bf0100017f01ff02bf0100097f01ff094f01001dff033f010001bf01ff03bf0100017f01ff02bf0100097f01ff09001eff033f010001bf01ff03bf0100017f01ff02bf0100097f01ff08bf01001eff033f010001bf01ff03bf0100017f01ff02bf0100097f01ff086f01001eff03cf01bf01ef01ff03ef01bf01df01ff02bf0100097f01ff082f01001eff0ebf0100097f01ff07ef01001fff0ebf0100097f01ff079f01001fdf01ff0dbf0100097f01ff075f01001f7f01ff0d6f0100097f01ff071f01001f0f01cf01ff0bbf01000a7f01ff06cf0100210f016f01bf02ef01ff03ef01bf01af015f01000b7f01ff068f010025bf01ff03bf01000e7f01ff064f010025bf01ff03bf01000e7f01ff060026bf01ff03bf01000e7f01ff049f012f010026bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff03bf01000e7f01ff047f010027bf01ff039f01000e7f01ff046f0100272f01ef01ff01df012f01000e1f01cf01ff02cf010f0100ff00ff0056
furacao 00ff00ff00ff00e01f015f018f01bf04af017f013f0100345f01cf01ff0aef019f011f01002f4f01df01ff0f9f011f01002c8f01ff12ef015f0100290f01cf01ff08bf04df01ff089f010028cf01ff069f013f0100061f015f01cf01ff069f0100268f01ff05bf011f01000b4f01df01ff059f0100243f01ff059f01000e0f01af01ff056f010023bf01ff049f0100119f01ff052f0100213f01ff04bf0100139f01ff04bf0100219f01ff043f0100130f01df01ff043f010020ef01ff03bf0100153f01ff04bf01001f1f01ff046f010016bf01ff041f01001e3f01ff043f0100163f01ff046f01001e3f01ff043f01000b2f011f01000adf01ff03af0100120f012f01000a3f01ff043f01000acf01ff026f0100099f01ff03ef0100115f01ff02af0100093f01ff044f0100094f01ff041f0100086f01ff040f010010ef01ff034f0100080f01ff048f0100094f01ff046f0100083f01ff043f010010ff047f010009cf01ff03ef010f010009ff047f0100083f01ff043f010010df01ff03af0100096f01ff048f010009ff047f0100083f01ff043f010010af01ff03df0100090f01ef01ff045f0100074f01ff046f0100083f01ff043f0100106f01ff042f0100097f01ff058f010f0100044f01ef01ff041f0100084f01ff042f0100101f01ff048f01000abf01ff06bf017f018f01cf01ff05bf0100097f01ff040012cf01ff03ef01000a0f01cf01ff0def011f010009bf01ff03cf0100126f01ff045f01000a0f01bf01ff0bef012f0100090f01ff048f0100120f01ff04df01000c6f01ef01ff08bf011f01000a5f01ff044f0100139f01ff047f01000d5f019f01bf01ff01ef01bf018f012f01000cdf01ff03ef0100141f01ff04ef012f01001f6f01ff047f0100157f01ff04cf010f01001d1f01ef01ff041f0100150f01df01ff04af01001dcf01ff048f0100172f01ff059f01001b9f01ff04df010f0100185f01ff05bf010f0100189f01ff053f01001a8f01ff05cf012f0100150f01cf01ff056f01001c9f01ff067f010f0100125f01ef01ff059f01001e9f01ff06ef017f010f01000e4f01bf01ff069f0100205f01ef01ff07af015f011f0100083f018f01df01ff078f0100222f01cf01ff0abf05df01ff09ef014f0100256f01ef01ff169f010f0100270f016f01ef01ff129f012f01002c4f01af01ef01ff0ccf016f011f0100312f016f017f01bf059f017f013f010f0100ff00ff001e
granizo 00ff00e23f041f0100370f016f01cf01ff06df018f011f0100336f01ef01ff0b9f010f01002f0f01bf01ff0eef013f01002d0f01cf01ff115f01002ccf01ff132f01002a7f01ff14df010f0100281f01ff167f0100240f014f017f019f01df01ff16ef010f0100210f019f01ef01ff1b5f0100204f01ef01ff1d9f01001f5f01ff1fcf01001e2f01ff21001ecf01ff21cf015f01001b5f01ff24df012f010019af01ff25ef012f010018ff27ef010f0100162f01ff287f0100163f01ff28ef0100162f01ff293f010016ff295f010016cf01ff286f0100166f01ff283f0100160f01ff280f010017df01ff26bf0100189f01ff266f0100181f01ef01ff24df010f0100193f01ef01ff22ef012f01001b1f018f01bf19ff06cf016f010f0100370f014f017f025f011f0100ff00ff007c0f013f012f01003c5f01ef01ff02bf010f0100232f01bf01ff01ef017f0100111f01ef01ff049f0100220f01df01ff047f0100105f01ff0600225f01ff05df0100104f01ff05ef0100226f01ff0600070f012f0100070f01ef01ff048f0100221f01ff05af0100068f01ff02df014f0100062f01df01ff028f0100245f01ff03cf010f0100057f01ff04ef011f01002f1f016f014f010007df01ff056f010039df01ff056f0100398f01ff051f0100390f01af01ff02ef015f01003c1f013f010f0100ff005e
lua 00ff00ff00ff005c0f015f01af017f01003a3f019f01ff02af0100391f01af01ff03df010f0100385f01ef01ff043f0100389f01ff05bf0100389f01ff063f0100379f01ff06cf0100375f01ff076f0100361f01ef01ff072f010036af01ff0800363f01ff08bf0100369f01ff08bf0100350f01ff09bf0100355f01ff09bf010035af01ff09bf010035df01ff09ef010035ff0b1f0100332f01ff0b5f0100333f01ff0baf0100333f01ff0c1f0100322f01ff0c9f010033ff0d2f010032df01ff0ccf010032af01ff0d8f0100315f01ff0e5f0100300f01ff0f6f0100309f01ff0f9f010f01002e3f01ff10df015f01002eaf01ff11cf015f010f01000a0f015f018f01001e1f01ef01ff13af017f013f021f023f027f01bf01ff01ef011f01001f5f01ff1e5f0100219f01ff1c9f0100239f01ff1a9f0100259f01ff189f0100275f01ef01ff14ef015f0100291f01af01ff12af011f01002c3f019f01ff0e9f013f0100300f015f01af01df01ff06df01af015f010f0100372f013f022f0100ff00ff00ff0021
neblina 00ff00ff00ff00ff00ff00103f2a00142f01ef01ff2aef012f0100129f01ff2c9f010012af01ff2caf0100122f01ef01ff2aef012f0100130f013f2a0f0100ff005a8f01ff208f01001d6f01ff226f01001c7f01ff227f01001c3f01ff223f01001d3f017f203f0100ff005a7f01bf2a7f0100137f01ff2c7f010012bf01ff2cbf0100127f01ff2c7f0100137f01bf2a7f0100ff00ff00ff00ff008e
nuvem 00ff00ff00ff00e21f015f017f019f01af017f016f012f0100363f01bf01ff08df017f010f0100311f01bf01ff0cef014f01002f2f01ef01ff0f9f01002d2f01ef01ff119f01002b1f01ef01ff136f01002abf01ff151f0100283f01ff169f0100244f019f01cf01ff191f0100214f01df01ff1c6f0100209f01ff1ebf01001f9f01ff1fdf01001e6f01ff211f01001c0f01ef01ff22bf013f01001a6f01ff256f010019cf01ff266f010018ff282f0100163f01ff28af0100163f01ff290f0100151f01ff293f010016ef01ff286f010016af01ff285f0100163f01ff283f010017ff27ef010018bf01ff269f0100186f01ff263f0100180f01cf01ff24af01001a0f01bf01ff229f010f01001c2f017f19af01ff04cf016f011f01003a2f0200ff00ff00ff00ff00d5
sede 00ff00ff00215f02003edf02003d5f01ff025f01003cdf01ff02df01003b5f01ff045f01003adf01ff04df0100395f01ff065f010038df01ff06df0100375f01ff085f010036df01ff08df0100355f01ff0a5f010034df01ff0adf0100335f01ff0c5f010032df01ff0cdf0100315f01ff0e5f010030df01ff0edf01002f5f01ff105f01002edf01ff10df01002d5f01ff125f01002cdf01ff12df01002b5f01ff145f0100290f01df01ff14df010f010028af01ff16af0100273f01ff183f010026bf01ff18bf0100252f01ff1a2f0100248f01ff1a8f010024bf01ff1abf010024ff1c0024ff1c0024ff1c0024ff1c0024ef01ff1aef010024bf01ff1abf0100246f01ff1a6f0100241f01ff1a1f010025af01ff18af0100261f01ff181f0100277f01ff167f010029bf01ff14bf01002a0f01cf01ff12cf010f01002c9f01ff109f01002f4f01df01ff0cdf014f0100325f01af01ff08af015f0100360f013f016f017f026f013f010f0100ff00ff00de
sol 00ff001f0f016f020f01003c9f01ff029f01003cff04003cff04003cff04003cff04003cff04003cff04002a5f01ef022f01000eff04000e2f01ef025f010018ef01ff02ef012f01000dff04000d2f01ef01ff02ef010018ef01ff03ef012f01000cff04000c2f01ef01ff03ef0100182f01ef01ff03ef012f01000bbf01ff02bf01000b2f01ef01ff03ef012f0100192f01ef01ff03ef012f01000a0f018f020f01000a2f01ef01ff03ef012f01001b2f01ef01ff03ef012f0100162f01ef01ff03ef012f01001d2f01ef01ff03ef012f0100142f01ef01ff03ef012f01001f2f01ef01ff03af010014af01ff03ef012f0100212f01ef01ff027f0100073f016f017f026f013f0100077f01ff02ef012f0100232f01af017f010f0100041f019f01ef01ff06ef019f011f0100040f017f01af012f01002b7f01ff0c7f0100300f01bf01ff0ebf010f01002ebf01ff10bf01002d7f01ff127f01002b1f01ff141f01002a9f01ff149f01002aef01ff14ef0100293f01ff163f0100180f019f01ff09bf010f0100036f01ff166f0100030f01bf01ff099f010f0100086f01ff0b8f0100037f01ff167f0100038f01ff0b6f0100086f01ff0b8f0100037f01ff167f0100038f01ff0b6f0100080f019f01ff09bf010f0100036f01ff166f0100030f01bf01ff099f010f0100183f01ff163f010029ef01ff14ef01002a9f01ff149f01002a1f01ff141f01002b7f01ff127f01002dbf01ff10bf01002e0f01bf01ff0ebf010f0100307f01ff0c7f01002b2f01af017f010f0100041f019f01ef01ff06ef019f011f0100040f017f01af012f0100232f01ef01ff027f0100073f016f017f026f013f0100077f01ff02ef012f0100212f01ef01ff03af010014af01ff03ef012f01001f2f01ef01ff03ef012f0100142f01ef01ff03ef012f01001d2f01ef01ff03ef012f0100162f01ef01ff03ef012f01001b2f01ef01ff03ef012f01000a0f018f020f01000a2f01ef01ff03ef012f0100192f01ef01ff03ef012f01000bbf01ff02bf01000b2f01ef01ff03ef012f010018ef01ff03ef012f01000cff04000c2f01ef01ff03ef010018ef01ff02ef012f01000dff04000d2f01ef01ff02ef0100185f01ef022f01000eff04000e2f01ef025f01002aff04003cff04003cff04003cff04003cff04003cff04003c9f01ff029f01003c0f016f020f0100ff001f
sono 00ff00ff00ff009c2f016f01af015f0100391f017f01df01ff029f0100380f018f01ff04af0100384f01ef01ff04df010f0100378f01ff064f0100379f01ff06bf0100379f01ff074f0100366f01ff07ef0100362f01ff089f010036cf01ff085f0100355f01ff093f010035df01ff090f0100343f01ff0a00359f01ff0a0035df01ff0a1f0100331f01ff0b3f0100333f01ff0b6f0100336f01ff0baf0100337f01ff0c0f0100327f01ff0c5f0100327f01ff0cdf0100324f01ff0d6f0100313f01ff0def012f010031ff0ecf010f010030bf01ff0ecf010f01002f6f01ff0fcf010f01002e0f01ff10df013f01002e9f01ff119f011f01000e6f010f01001c1f01ff139f014f0100092f018f01ef018f01001e7f01ff15bf019f017f038f01bf01ef01ff02ef010f01001fcf01ff1e4f0100202f01ef01ff1c8f0100222f01ef01ff1a9f0100242f01ef01ff189f0100262f01cf01ff166f0100297f01ff13cf012f01002b1f019f01ff0fdf015f01002f0f016f01bf01ff09df019f013f0100353f014f017f036f013f011f0100ff00ff00df
tempestade 00ff00a00f014f017f045f012f0100363f01af01ff08df016f010f0100310f01bf01ff0cdf014f01002f2f01ef01ff0f8f01002d2f01ef01ff119f01002b0f01ef01ff136f01002abf01ff14ef011f0100283f01ff169f0100244f019f01bf01ff191f0100213f01df01ff1c6f0100208f01ff1ebf01001f9f01ff1fdf01001e5f01ff210f01001c0f01ef01ff22af012f01001a6f01ff255f010019cf01ff265f010018ff281f0100163f01ff28af0100163f01ff290f0100151f01ff293f010016ff296f010016af01ff285f0100164f01ff283f010017ff27ef010018bf01ff269f0100187f01ff265f0100180f01cf01ff24bf01001a0f01bf01ff22af010f01001c3f017f19cf01ff04df017f012f01002e2f013f041f0100063f020f0100302f01ff04ef010f0100380f01cf01ff047f0100398f01ff04df0100393f01ff054f0100380f01ef01ff04bf010039af01ff052f0100385f01ff059f0100381f01ef01ff04ef010f010038bf01ff05af013f0700317f01ff0d5f0100302f01ff0d5f0100300f01cf01ff0c6f0100315f01bf07ff059f0100395f01ff049f01003adf01ff03af01003a3f01ff03cf010f01003abf01ff02cf010f01003a1f01ff02df010f01003b9f01ff01ef012f01003b0f01ff01ef012f01003c7f01ff012f01003def015f01003d5f02003e4f0100ff0025
tornado 00ff00ff00498f01ff308f01000d5f01ff325f01000c7f01ff327f01000c5f01ff325f01000d8f01ff308f0100ff00543f01af01bf24af013f0100171f01ff281f0100167f01ff287f0100165f01ff285f010017bf01ff26bf0100193f2600ff00215f017f196f010f0100238f01ff1bcf010023ff1d3f010022ff1d3f0100228f01ff1bcf0100245f017f196f010f0100ff002c3f0e2f01002f0f01cf01ff0f7f01002e8f01ff111f01002daf01ff113f01002d4f01ff10df01002f4f01bf0e9f011f0100ff00730f01bf01ff05df012f0100379f01ff07df010037bf01ff0800379f01ff07df0100370f01bf01ff05df012f0100ff00ff005d
vida 00ff00ff00ff00583f030f01000e0f013f0300260f015f01bf01ff05df019f011f0100081f019f01df01ff05bf015f010f0100214f01ef01ff0a9f010f0100040f019f01ff0aef014f01001f9f01ff0ddf012f0100022f01df01ff0d9f01001d9f01ff0fef012f02ef01ff0f9f01001b6f01ff11cf02ff116f0100191f01ef01ff24ef011f0100188f01ff268f010018ef01ff26ef0100172f01ff282f0100165f01ff285f0100167f01ff287f0100167f01ff287f0100165f01ff285f0100162f01ff282f010017df01ff26df0100189f01ff269f0100180f01ef01ff24ef010f0100195f01ff245f01001b9f01ff229f01001d9f01ff209f01001faf01ff1eaf0100200f01cf01ff1ccf010f0100212f01ef01ff1aef012f0100233f01ff1a3f0100256f01ff186f0100279f01ff169f010029cf01ff14cf01002a0f01ef01ff12ef010f01002b2f01ff122f01002d5f01ff105f01002f8f01ff0e8f010031bf01ff0cbf0100320f01cf01ff0acf010f0100332f01ef01ff08ef012f0100354f01ff084f0100376f01ff066f0100399f01ff049f01003a0f01cf01ff02cf010f01003b1f01ef021f01003d2f0200ff00ff00a1
]]

-- pracas, parques, igrejas e servicos "tipo|x|y|nome" (GTA VI Landmarks Data, gtadb.org e colaboradores, CC BY 4.0)
D.marcos = [[
praca|1684.6|603.5|Ocean Beach
praca|1828.4|1477.0|Crayshaw Park
praca|1698.8|1672.9|Firefly Plaza
praca|-323.9|-152.4|Shoreline Park
praca|-242.5|687.0|Panos Plaza
praca|-132.5|153.5|Vice City Marina
praca|1356.7|-111.9|Vice Beach Marina
praca|-5236.7|-3447.4|Captain's Pier
praca|-6912.5|224.2|Beacon Circle Park
praca|-1214.6|36.1|Matador Park
praca|-352.3|-1302.5|Tequesta Retreat Park
igreja|-1382.8|-990.0|
igreja|-1921.9|-1982.9|
igreja|-7142.3|304.0|
igreja|-2856.0|-3208.2|
igreja|-1064.9|6440.4|
hospital|-2958.1|4498.4|
hospital|-1418.0|2873.2|
hospital|-6876.5|-123.4|
hospital|-2004.1|-5189.8|
hospital|-4872.5|-3423.2|
hospital|1036.6|2105.6|
hospital|-1052.9|912.1|
hospital|-1176.5|1070.5|
]]
return D
