-- ============================================================================
-- LEONIDA VIVA 2.1 - clima real, estacoes, sobrevivencia, supercelulas, tornados
-- e granizo (GTA VI 1.0.2.1, mod Luau para o VISE 0.9.5)
-- Anda junto com leonida_tempo (app do celular), leonida_sentidos (corpo, passos, tiro e
-- sons do lugar), leonida_moradores (gente com casa, rotina e necessidades; praia viva),
-- leonida_socorro, leonida_ferimentos, leonida_carro, leonida_natureza, leonida_festas e
-- leonida_noticias.
-- ============================================================================
-- Inspirado em Basic Needs e Dynamic Seasons (RDR2), na climatologia real do
-- sul da Florida (Miami) e nos parametros que o NOAA/SPC usa para prever
-- tempo severo: CAPE, LCL, SRH 0-1 km, cisalhamento 0-6 km, CIN, STP, SCP.
--
-- O que faz:
--   * Sem HUD proprio de fome, sede e cansaco: o corpo aparece nas barras do proprio
--     jogo (vida e folego), no rosto, no jeito de andar e em dicas curtas do jogo
--     (scripts/lib/leonida_barras.luau). O clima completo fica no app Tempo do celular.
--   * Clima dinamico: temperatura por mes e hora, frentes frias no inverno,
--     tempestades de fim de tarde no verao, neblina de madrugada, temporada de
--     furacoes (jun-nov). O ceu muda em degraus suaves.
--   * Supercelulas, tornados EF0-EF5 e granizo calculados pela atmosfera.
--   * Sobrevivencia: fome, sede, energia e temperatura do corpo com roupa;
--     comer e beber nos lugares do jogo, acampamento, fogueira,
--     caca, pesca, binoculo, sujeira, combustivel.
--   * NPCs e o protagonista reagem ao clima.
--
-- CONTROLE (Xbox/PlayStation)
--   Direcional para baixo ........ mostra no canto o que da para fazer no lugar, por 10 s
--   Segurar baixo (1 s) .......... acao do lugar: acampar, dormir na fogueira, pescar
--   Segurar esquerda ............. interagir (sentar/encostar); perto da fogueira = apagar | segurar direita = binoculo
--   Esquerda + direita juntos 2 s  modo sobrevivencia liga/desliga
--   (a seta para cima nao e usada: ela abre o celular do jogo)
--   Comer, beber e roupa nao tem botao: contam os lugares do mundo (geladeira, maquinas,
--   bar...), os itens do inventario do jogo e a roupa que o personagem esta vestindo.
--
-- TECLADO (teclado numerico com Num Lock, OU Alt + tecla de cima, para notebook)
--   Alt ............ acoes do lugar        Home ........ interagir com o lugar
--   Num3 / Alt+3 ... descansar
--   Num5 / Alt+5 ... comprar casa          Num6 / Alt+6 ... vender casa
--   Num8 / Alt+8 ......... boletim do tempo
--   Num* / Alt+S ... modo sobrevivencia liga/desliga
--   Num+ / Alt+= ... acampar / dormir      Num- / Alt+- ... pescar
--   Num, / Alt+. ... binoculo          Num/ / Alt+/ ... apagar a fogueira
--   Num7 / Alt+7 ... tornado de TESTE na sua frente: F1, F2, F3, F4, F5 (apertar de novo encerra)
--
-- Seguranca: toda chamada ao jogo passa por pcall. Comandos sem formato
-- confirmado sao testados na hora e desligados se falharem (log: "testando").
-- O mod nunca mexe no dinheiro do jogador.
-- ============================================================================

local CFG = {
    -- ===================== OPCOES PRINCIPAIS (mude aqui) =====================
    idioma = "pt",                -- "pt" = portugues | "en" = English (textos na tela)
    necessidades = true,          -- fome, sede, energia e temperatura do corpo (false = so o clima)
    morte_por_necessidades = false, -- true = pode morrer de fome, sede, calor ou frio
    tempo_severo = true,          -- supercelulas, tornados e granizo
    furacoes = true,              -- furacoes na temporada (jun-nov)
    desastres_podem_matar = true, -- tornado e granizo gigante podem matar
    barras_do_jogo = true,        -- fome, sede, calor e cansaco mexem nas barras de vida e folego do proprio jogo
    hud_segundos = 10,            -- quanto tempo o painel de acoes fica na tela ao apertar (direcional para baixo / Alt)
    escala_hud = 1.0,             -- tamanho das letras do painel e dos avisos (1.0 = normal; 0.85 menor; 1.15 maior)
    teclas_de_teste = true,       -- Num7 / Alt+7 criam um tornado na sua frente para ver o efeito (cada aperto: F1, F2, F3, F4, F5); false = desligado
    alertas_celular = true,       -- alertas de tempo severo e o panorama do dia no celular do jogo
    extras_florida = true,        -- sol forte do meio-dia (queimadura) e mosquitos no entardecer perto de agua doce
    -- (as opcoes acima tambem aparecem no menu de opcoes do jogo, em "Leonida Viva"; a escolha feita la fica salva e vale mais que o arquivo)

    -- ===================== TELA =====================
    gps = true,                   -- rua e bairro (nomes do proprio jogo) para o app Tempo e as noticias
    texto_fonte = false,          -- NAO ligue: vise.ui.load_font estraga a textura do ImGui (texto em quadradinhos, fundos somem)

    -- ===================== CLIMA =====================
    usar_mes_do_jogo = true,      -- usa o mes do relogio do jogo (se o jogo nao informar, o mod conta os dias)
    dias_por_mes = 3,             -- dias de jogo por mes no calendario do mod
    diretor_de_clima = true,      -- o mod escolhe o tempo pela climatologia (false = o jogo decide)
    chance_supercelula = 1.0,     -- multiplicador
    chance_furacao = 1.0,
    pacifico = "vida_real",       -- El Nino e La Nina. "vida_real" = o mar esquenta e esfria sozinho ao longo dos anos, com os super bem raros, como de
                                  -- verdade. Para ver um caso ja: "super_nino", "nino", "neutro", "nina" ou "super_nina" (todo ano fica assim)
    visual_tornado = true,        -- mostra o tornado (nuvens, vapor e poeira do proprio jogo)
    nuvem_mae = true,             -- poe a nuvem de tempestade das missoes do jogo em cima do tornado
    nuvem_mae_forma = 0,          -- qual das nuvens de tempestade do jogo (0 = sorteia uma das boas; 1, 2 ou 5 = sempre essa)
    vento_com_direcao = true,     -- na tempestade o vento sopra para o lado certo (arvores e palmeiras)
    ocultar_atras = true,         -- paredes, casas e arvores na frente tapam o tornado (testes de visao do jogo)
    raios = true,                 -- raios caem de verdade nas tempestades (carro protege)
    sons = true,                  -- rugido do tornado, sirene de alerta e granizo
    npcs_reagem_ao_clima = true,  -- menos gente e carros na chuva, no calor do meio-dia e no furacao

    -- ===================== REALISMO =====================
    trovao_real = true,           -- o trovao chega depois do raio, conforme a distancia (3 s por km)
    molhado = true,               -- a chuva e o mar encharcam a roupa; molhado com vento esfria o corpo
    pista_molhada = true,         -- pista lisa na chuva (pior nos primeiros minutos) e aquaplanagem
    vento_no_carro = true,        -- vento forte de lado empurra carro, moto e caminhao
    antes_depois_furacao = true,  -- fila e falta de combustivel antes do furacao; dias sem luz depois
    mar_vivo = true,              -- ondas conforme o vento do dia
    corpo_real = true,            -- gripe, comida estragada, noites sem dormir, cafe, alcool, carro no sol
    filtros_de_tela = true,       -- a vista escurece um pouco nas bordas com sono, febre ou sede
    vibrar_controle = true,       -- o controle treme de leve (trovao perto, derrapada, espirro)
    roupa_do_tempo = true,        -- em casa, Jason e Lucia se vestem conforme o tempo (scripts/leonida_roupas.luau)

    -- ===================== VIDA AO AR LIVRE =====================
    combustivel = true,           -- carros gastam combustivel; abastece parado num posto de verdade
    suor = true,                  -- personagem sua no calor e no esforco
    acampamento = true,           -- acampar no mato com fogueira, assar comida e dormir ao relento
    caca = true,                  -- rastros de animais e carne do animal abatido
    pesca = true,                 -- pescar na beira da agua (peixes da Florida)
    sujeira = true,               -- o personagem se suja no mato e na lama; banho limpa
    sujeira_carro = true,         -- o carro se suja na terra; lava-rapido e Pay 'n' Spray limpam
    reacoes = true,               -- protagonista reage a calor, frio, fome, sede e sono
    reacoes_npcs = true,          -- NPCs reagem ao sol forte, ao frio, a hora do almoco e a madrugada

    -- ===================== CONTROLES =====================
    botao_revelar = "DPAD_DOWN",  -- controle: direcional para baixo
    tecla_revelar = "LALT",       -- teclado: Alt esquerdo (igual ao RDR2 no PC)
    tecla_interagir = "HOME",     -- teclado: Home (F6 e do Vodka: trava o cursor)
    raio_interacao = 4.0,         -- metros ate o ponto de interacao do mapa
    teclas = {
        descansar = "NUMPAD3", casa = "NUMPAD5", vender_casa = "NUMPAD6",
        teste = "NUMPAD7", boletim = "NUMPAD8",
        acampar = "ADD", pescar = "SUBTRACT", binoculo = "DECIMAL", -- Num +, Num - e Num ,
        sobrevivencia = "MULTIPLY", -- Num * liga/desliga o modo sobrevivencia
        apagar = "DIVIDE", -- Num / apaga a fogueira
    },

    -- ===================== DIAGNOSTICO =====================
    tremor_camera = false,        -- formato nao confirmado; ligue para testar
    log_detalhado = false,
}

-- Idioma dos textos na tela. T("portugues", "ingles") escolhe pelo CFG.idioma; L(nome)
-- traduz nomes de lugares, bichos e peixes. Os dois passam por scripts/lib/leonida_nomes.luau, que
-- usa os nomes reais das placas quando o Real Florida Overhaul esta instalado.
-- idioma escolhido no menu de opcoes do jogo (vale ao reabrir) tem preferencia sobre o arquivo
pcall(function()
    local id = vise.storage.get("idioma")
    if id == "en" or id == "pt" then CFG.idioma = id end
end)
local INGLES = CFG.idioma == "en"
local NOMES: any = nil
local function L(nome: string): string
    if NOMES == nil then
        local ok, m = pcall(require, "leonida_nomes")
        NOMES = if ok and type(m) == "table" and type(m.nome) == "function" then m else false
    end
    return if NOMES then NOMES.nome(nome, INGLES) else nome
end
local function T(pt: string, en: string): string
    if NOMES == nil then L("") end
    local s = if INGLES then en else pt
    return if NOMES then NOMES.texto(s, INGLES) else s
end

-- ============================================================================
-- Utilidades
-- ============================================================================

local agora = 0.0
local log_restante = 16

local function log(msg: string)
    if log_restante > 0 then
        log_restante -= 1
        pcall(vise.log, "[LeonidaViva] " .. string.sub(msg, 1, 230))
    end
end
local function dbg(msg: string)
    if CFG.log_detalhado then log(msg) end
end
local function clamp(v: number, a: number, b: number): number
    if v < a then return a end
    if v > b then return b end
    return v
end
local function lerp(a: number, b: number, t: number): number
    return a + (b - a) * t
end

local semente = 987654
local function aleatorio(): number
    semente = (semente * 48271) % 2147483647
    if semente <= 0 then semente = 987654 end
    return semente / 2147483647
end
local function aleatorio_de(s: number): number
    -- embaralha bem: sementes seguidas davam numeros amarrados uns aos outros (0,085 de diferenca)
    local v = math.floor(s) % 4294967296
    v = bit32.bxor(v, bit32.rshift(v, 16)) * 40503 % 4294967296
    v = bit32.bxor(v, bit32.rshift(v, 13)) * 60493 % 4294967296
    v = bit32.bxor(v, bit32.rshift(v, 11)) * 48271 % 4294967296
    return bit32.bxor(v, bit32.rshift(v, 16)) / 4294967296
end
local function chance(p: number): boolean
    return aleatorio() < p
end
local function normal(): number -- aproximacao de uma normal padrao
    return (aleatorio() + aleatorio() + aleatorio() + aleatorio() - 2.0) * 1.73
end

-- ============================================================================
-- Comandos do jogo
-- ============================================================================

-- quem esta longe o jogo guarda so em resumo: perguntar algo a essa pessoa trava o jogo (leonida_vivo confere antes)
local VIVO: any = (function(): any local ok, v = pcall(require, "leonida_vivo"); return if ok then v else function() return true end end)()
local function nat(nome: string, sig: string, ...): (boolean, ...any)
    if not VIVO(nome, (...)) then return false end
    return pcall(vise.native.call, nome, sig, ...)
end

type Forma = { sig: string, args: (...any) -> ...any }
local estado_nativo: { [string]: number } = {}
local anunciado: { [string]: boolean } = {}
-- um comando so e desligado depois de falhar em 4 rodadas separadas por 5 s: uma falha solta
-- (personagem ainda carregando, troca de protagonista, recarga do mod) nao desliga mais nada
local rodadas_nativo: { [string]: number } = {}
local tentar_nativo: { [string]: number } = {}

local function chamar(nome: string, formas: { Forma }, ...): (boolean, ...any)
    local st = estado_nativo[nome]
    if st == 0 then return false end
    if st == nil and agora < (tentar_nativo[nome] or 0) then return false end
    if not VIVO(nome, (...)) then return false end
    for i = st or 1, #formas do
        local f = formas[i]
        local chave = nome .. "|" .. f.sig
        if not anunciado[chave] then
            anunciado[chave] = true
            log("testando " .. nome .. " " .. f.sig)
        end
        local r = table.pack(pcall(vise.native.call, nome, f.sig, f.args(...)))
        if r[1] then
            if st == nil then estado_nativo[nome] = i end
            return true, table.unpack(r, 2, r.n)
        elseif st ~= nil then
            return false
        else
            log("falhou " .. nome .. ": " .. tostring(r[2]))
        end
    end
    local rodada = (rodadas_nativo[nome] or 0) + 1
    rodadas_nativo[nome] = rodada
    if rodada < 4 then
        tentar_nativo[nome] = agora + 5
        return false
    end
    estado_nativo[nome] = 0
    log("DESLIGADO: " .. nome .. " (falhou em 4 tentativas)")
    return false
end
local function F(sig: string, args: (...any) -> ...any): Forma
    return { sig = sig, args = args }
end
local function id(...) return ... end

-- dados grandes do mapa e do mundo (ruas, bairros, lojas, animais...): scripts/lib/leonida_dados.luau
local BASE: any = {}
do
    local ok, r = pcall(require, "leonida_dados")
    if ok and type(r) == "table" then
        BASE = r
    else
        log("AVISO: os dados do mapa nao carregaram (falta scripts/lib/leonida_dados.luau?): " .. tostring(r))
    end
end

-- verificados nos exemplos oficiais do VISE (1.0.2.1)
local function ped_jogador()
    local ok, p = nat("PLAYER::PLAYER_PED_ID", "->h")
    if ok and vise.native.handle_valid(p) then return p end
    return nil
end
local function existe(e): boolean
    if not vise.native.handle_valid(e) then return false end
    local ok, r = nat("ENTITY::DOES_ENTITY_EXIST", "h->b", e)
    return ok and r == true
end
local function coords(e)
    local ok, x, y, z = nat("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
    if ok then return true, x, y, z end
    return false, 0, 0, 0
end
local function velocidade(e): number
    local ok, v = nat("ENTITY::GET_ENTITY_SPEED", "h->f32", e)
    return if ok then v else 0
end
local function vetor_vel(e)
    local ok, x, y, z = nat("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", e, 0)
    if ok then return x, y, z end
    return 0, 0, 0
end
local function por_vel(e, x, y, z)
    nat("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", e, x, y, z)
end
local function vida(e): number
    local ok, v = nat("ENTITY::GET_ENTITY_HEALTH", "h->i32", e)
    return if ok then v else 0
end
local function vida_max(e): number
    local ok, v = nat("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", e, false)
    return if ok and v > 0 then v else 200
end
local function a_pe(e): boolean
    local ok, v = nat("PED::IS_PED_ON_FOOT", "h->b", e)
    return ok and v == true
end
local function veiculo_do(p)
    local ok, v = nat("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", p, false)
    if ok and existe(v) then return v end
    return nil
end
-- neste jogo a saude do carro vai de 0 a 1 (no GTA V ia ate 1000): as contas do mod usam 0 a 1000
local function lataria(v): number
    local ok, h = nat("VEHICLE::GET_VEHICLE_BODY_HEALTH", "h->f32", v)
    return if ok and type(h) == "number" then clamp(h, 0, 1) * 1000 else 1000
end
local function por_lataria(v, h: number)
    nat("VEHICLE::SET_VEHICLE_BODY_HEALTH", "h,f32->", v, clamp(h / 1000, 0, 1))
end
local function hora_minuto(): (number, number)
    local okh, h = nat("CLOCK::GET_CLOCK_HOURS", "->i32")
    local okm, m = nat("CLOCK::GET_CLOCK_MINUTES", "->i32")
    return (if okh then h else 12), (if okm then m else 0)
end
local function nivel_chuva(): number
    local ok, r = nat("MISC::GET_RAIN_LEVEL", "->f32")
    return if ok then r else 0
end
local function vento_atual(): number
    local ok, w = nat("MISC::GET_WIND_SPEED", "->f32")
    return if ok and w >= 0 then w else 0
end
local vento_ctl = { alvo = -1.0, atual = -1.0 }
local function definir_vento(w: number)
    vento_ctl.alvo = math.max(w, 0)
end
local function suavizar_vento(dt: number)
    if vento_ctl.alvo < 0 then return end
    if vento_ctl.atual < 0 then vento_ctl.atual = vento_atual() end
    local k = clamp(dt / (if vento_ctl.alvo > vento_ctl.atual then 4 else 12), 0, 1)
    vento_ctl.atual += (vento_ctl.alvo - vento_ctl.atual) * k
    nat("MISC::SET_WIND_SPEED", "f32->", vento_ctl.atual)
end
-- modulos e funcoes ligados depois (preenchidos quando carregam): prev = previsao, real = realismo
-- do mundo, corpo = saude, alerta = aviso no celular, raio = trovao, reagir, vibrar...
local ganchos: any = {}
-- chama uma parte de um modulo; um erro nele vai para o log e nao para o resto do mod
function ganchos.rodar(modulo: string, parte: string, ...): (boolean, ...any)
    local m = ganchos[modulo]
    if m == nil then return false end
    local r = table.pack(pcall(m[parte], ...))
    if not r[1] then
        m.erros += 1
        if m.erros <= 3 or m.erros % 600 == 0 then log("erro em " .. modulo .. "." .. parte .. ": " .. tostring(r[2])) end
        return false
    end
    return table.unpack(r, 1, r.n)
end
-- O clima e "segurado" como no exemplo oficial storm_director do VISE: a cada passo o mod
-- aplica MISC::SET_CURR_WEATHER_STATE (de, para, mistura, congelado). Se so pedirmos a
-- mudanca uma vez (SET_WEATHER_TYPE), o sistema de clima do proprio jogo desfaz logo depois.
local clima, recusado, clima_falhou, NIVEL_CEU, mudar_clima, clima_do_jogo, segurar_clima
do
clima = { logico = "clear", de = "clear", para = "clear", t = 1.0, dur = 30.0, prox_reforco = 0.0,
    ativo = false, verificar_em = 0.0, aplicado_forte = false }
local POCAS = { drizzle = 0.3, rain = 0.65, thunder = 0.9, thunderstorm = 0.9, storm = 0.9, hail = 1.0, hurricane = 1.0 }

-- O GTA VI pode chamar os climas por outros nomes. Para cada clima do mod ha uma lista de
-- nomes; o mod pede o primeiro, confere se pegou de verdade (chuva caindo / clima que o
-- jogo informa) e, se nao pegou, tenta o proximo. Os nomes recusados ficam guardados.
local CANDIDATOS: { [string]: { string } } = {
    thunder = { "thunder", "thunderstorm", "storm", "rain" },
    hail = { "thunder", "thunderstorm", "storm", "rain" },   -- o granizo usa o ceu de tempestade
    hurricane = { "hurricane", "thunderstorm", "thunder", "storm", "rain" },
    rain = { "rain", "thunder", "drizzle" },
    drizzle = { "drizzle", "rain" },
    overcast = { "overcast", "cloudy", "clouds" },
    fog = { "fog", "foggy", "misty" },
    misty = { "misty", "fog", "foggy" },
}
local MOLHADO: { [string]: boolean } = { rain = true, thunder = true, thunderstorm = true, storm = true,
    hurricane = true, drizzle = true, hail = true }
-- Quase todo ceu do jogo tem uma versao para cada estacao, com o calor e a umidade dela (e por isso que o
-- proprio jogo escolhe as falas de frio e de calor das pessoas). Nomes conferidos na lista de climas do
-- jogo (weather.json do projeto publico ragetools/vi-data). A previsao diz a estacao e o ar do dia.
local CEU: { [string]: { [string]: string } } = {
    w = { extrasunny = "am_sunny_w", clear = "am_clear_w", clouds = "am_scattered_clouds_w", fog = "am_fog_w", misty = "am_misty_w",
        seco = "am_highpressure_w", gelado = "am_highpressure_cooln_w" },
    sp = { extrasunny = "am_sunny_sp", clear = "am_clear_sp", clouds = "am_clouds_sp", fog = "am_fog_sp", misty = "am_misty_sp", seco = "am_highpressure_sp" },
    su = { extrasunny = "am_sunny_su", clear = "am_clear_su", clouds = "am_clouds_su", overcast = "am_overcast_su", drizzle = "am_drizzle_su",
        rain = "am_rain_su", thunder = "am_thunder_storm_su" },
    au = { extrasunny = "am_sunny_au", clear = "am_clear_au", clouds = "am_clouds_au", overcast = "am_overcast_au", drizzle = "am_drizzle_au",
        rain = "am_rain_au", thunder = "am_thunder_storm_au", hurricane = "am_hurricane_au", fog = "am_fog_au", misty = "am_misty_au", seco = "am_highpressure_au" },
    todas = { extrasunny = "am_sunny", clear = "am_clear", clouds = "am_clouds", overcast = "am_overcast", drizzle = "am_drizzle", rain = "am_rain",
        thunder = "am_thunder_storm", hurricane = "am_hurricane", fog = "am_fog", misty = "am_misty" },
}
recusado = {}
-- true quando o jogo nao mostra a tempestade com nenhum nome: o mod desenha o ceu de emergencia
clima_falhou = false

local function escolher_nome(logico: string): string?
    local e = CEU[clima.estacao or ""] or CEU.todas
    local l = if logico == "hail" then "thunder" else logico -- o granizo usa o ceu de tempestade
    local quer: { string? } = {}
    if l == "extrasunny" or l == "clear" or l == "clouds" then
        local p = clima.poeira or 0 -- poeira do Saara: ceu leitoso e poente alaranjado
        if p > 0.62 then table.insert(quer, "am_veryhaze_su") end
        if p > 0.28 then
            table.insert(quer, "am_haze_su")
        elseif clima.ar_seco and l ~= "clouds" then -- depois da frente fria: azul escuro, sem uma nuvem
            if clima.gelado and e.gelado then table.insert(quer, e.gelado) end
            if e.seco then table.insert(quer, e.seco) end
        end
    end
    if e[l] then table.insert(quer, e[l]) end
    if CEU.todas[l] then table.insert(quer, CEU.todas[l]) end
    for _, n in ipairs(quer) do
        if not recusado[n] then return n end
    end
    for _, n in ipairs(CANDIDATOS[logico] or { logico }) do -- os apelidos que o jogo tambem aceita
        if not recusado[n] then return n end
    end
    return nil
end
local function recusar(n: string)
    recusado[n] = true -- nome que o jogo nao conhece: tenta o proximo
    pcall(vise.storage.set, "climas_recusados", recusado) -- lembra na proxima vez
end

-- O ceu muda em degraus, como na vida real: limpo -> nuvens -> nublado -> chuva ->
-- tempestade (e o contrario). Cada degrau e uma mistura lenta; uma mistura nunca e
-- interrompida no meio (nada de pulo): o proximo destino entra na fila. Se o destino
-- for o caminho de volta, a mistura so inverte o sentido.
NIVEL_CEU = { extrasunny = 0, clear = 0, clouds = 1, overcast = 2, drizzle = 3,
    rain = 3, thunder = 4, hail = 4, hurricane = 5 }
local DEGRAU: { [number]: string } = { [0] = "clear", [1] = "clouds", [2] = "overcast", [3] = "rain", [4] = "thunder" }
clima.fila = {} :: { any }
clima.tela = "clear" -- estado logico que o ceu esta mostrando (ou indo mostrar)

-- o ceu que esta de verdade na tela (o jogo informa os dois climas da mistura e quanto ja
-- foi): a mistura do mod sempre parte dele, nunca de um "limpo" suposto
local B_C1, B_C2, B_C3 = buffer.create(16), buffer.create(16), buffer.create(16)
local F_ESTADO_CEU = { F("buf,buf,buf->", id) }
local function ceu_atual(): string?
    local ok = chamar("MISC::GET_CURR_WEATHER_STATE", F_ESTADO_CEU, B_C1, B_C2, B_C3)
    if not ok then return nil end
    local h1, h2 = buffer.readu32(B_C1, 0), buffer.readu32(B_C2, 0)
    local p = buffer.readf32(B_C3, 0)
    if p ~= p or p < 0 or p > 1 then p = 0 end
    local h = if p >= 0.5 then h2 else h1
    if h == 0 then h = if h2 ~= 0 then h2 else h1 end
    if h == 0 then return nil end
    return string.format("0x%08X", h)
end
clima.sincronizado = false -- ate a 1a mistura (abrir o jogo / recarregar o mod) partir do ceu real

local function iniciar_mistura(logico: string, segundos: number): boolean
    local alvo = escolher_nome(logico)
    if alvo == nil then
        if MOLHADO[logico] then clima_falhou = true end -- nenhum nome serviu
        return false
    end
    clima.tela = logico
    if alvo == clima.para and clima.ativo then return false end -- o ceu ja esta assim
    local _, jogo_agora = clima_do_jogo()
    clima.jogo_antes = jogo_agora -- para saber depois se o jogo aceitou o nome
    clima.ref = nil
    if not clima.sincronizado then
        clima.de = ceu_atual() or clima.para
        clima.sincronizado = true
    else
        clima.de = clima.para
    end
    clima.para = alvo
    clima.log_de, clima.log_para = clima.log_para or "clear", logico
    clima.t = 0.0
    clima.dur = math.max(segundos, 2.0)
    clima.ativo = true
    clima.verificar_em = if MOLHADO[logico] then agora + clima.dur + 12 else 0
    pcall(vise.log, string.format("[LeonidaViva] ceu do jogo: %s -> %s (%.0f s)", clima.de, alvo, clima.dur))
    return true
end

local function proximo_degrau()
    while #clima.fila > 0 do
        local passo = table.remove(clima.fila, 1)
        if iniciar_mistura(passo[1], passo[2]) then return end
    end
end

-- mudou a estacao, chegou a poeira ou passou a frente fria: o mesmo tempo com outro ceu, devagar
function clima.rever(segundos: number)
    if not clima.ativo or clima.t < 1 or #clima.fila > 0 then return end
    local alvo = escolher_nome(clima.tela)
    if alvo ~= nil and alvo ~= clima.para then iniciar_mistura(clima.tela, segundos) end
end

function mudar_clima(nome: string, segundos: number)
    clima.logico = nome
    local a = NIVEL_CEU[clima.tela] or 1
    local b = NIVEL_CEU[nome]
    local fila = {}
    if b ~= nil and math.abs(b - a) > 1 then
        local passo = if b > a then 1 else -1
        for n = a + passo, b - passo, passo do
            if DEGRAU[n] then table.insert(fila, { DEGRAU[n], segundos }) end
        end
    end
    table.insert(fila, { nome, segundos })
    -- no meio de uma mistura: se o primeiro degrau e voltar, so inverte o sentido
    if clima.ativo and clima.t < 1.0 then
        local volta = escolher_nome(fila[1][1])
        if volta ~= nil and volta == clima.de then
            clima.de, clima.para = clima.para, clima.de
            clima.log_de, clima.log_para = clima.log_para, clima.log_de
            clima.t = 1 - clima.t
            clima.tela = fila[1][1]
            clima.verificar_em = 0
            table.remove(fila, 1)
        end
        clima.fila = fila -- o resto espera a mistura atual terminar
        return
    end
    clima.fila = fila
    proximo_degrau()
end

-- nomes conhecidos para traduzir os hashes de clima do jogo no log
local NOMES_CLIMA = { "extrasunny", "sunny", "sun", "clear", "clouds", "cloudy", "overcast", "drizzle",
    "rain", "thunder", "thunderstorm", "storm", "hail", "hurricane", "wind", "fog", "foggy", "misty",
    "smog", "snow", "clearing", "neutral", "blizzard", "sandstorm", "tropical_storm", "heavyrain",
    "lightrain", "shower", "highpressure", "overcastdark", "am_veryhaze_su", "am_haze_su" }
for _, e in pairs(CEU) do for _, n in pairs(e) do table.insert(NOMES_CLIMA, n) end end
local function nome_do_hash(h: any): string
    if type(h) ~= "number" then return tostring(h) end
    local alvo = h % 4294967296
    for _, n in ipairs(NOMES_CLIMA) do
        if (vise.joaat(n) % 4294967296) == alvo then return n end
    end
    return string.format("0x%08X", alvo)
end
local FORMA_CLIMA_HASH = { F("->u32", id) }
function clima_do_jogo(): (string, string)
    local _, a = chamar("MISC::GET_PREV_WEATHER_TYPE_HASH_NAME", FORMA_CLIMA_HASH)
    local _, b = chamar("MISC::GET_NEXT_WEATHER_TYPE_HASH_NAME", FORMA_CLIMA_HASH)
    return nome_do_hash(a), nome_do_hash(b)
end

local function hash_clima(n: string): number
    if string.sub(n, 1, 2) == "0x" then return tonumber(n) or vise.joaat(n) end
    return vise.joaat(n)
end
local proxima_conferida = 0.0
-- o mod de surfe (Surfnida) tem "sessoes": hora e ceu escolhidos no menu dele. Enquanto uma dura, o nosso ceu espera
vise.events.on("surf.state", function(m: any) if type(m) == "table" then clima.surfe = if m.held == true then agora else nil end end)
function segurar_clima(dt: number)
    if not clima.ativo then return end
    if clima.surfe and agora - clima.surfe < 3 then clima.ref = nil; proxima_conferida = agora + 2; return end
    if clima.t < 1.0 then
        -- durante a mistura aplica a cada passo (como o exemplo oficial storm_director)
        clima.t = math.min(1.0, clima.t + dt / clima.dur)
        local e = clima.t * clima.t * (3 - 2 * clima.t) -- entra e sai devagar
        nat("MISC::SET_CURR_WEATHER_STATE", "u32,u32,f32,b->", hash_clima(clima.de), hash_clima(clima.para), e, true)
        local poca = (POCAS[clima.log_de] or 0) * (1 - e) + (POCAS[clima.log_para] or 0) * e
        clima.poca = poca
        if clima.pocas_fora then
            -- o realismo cuida delas: ficam no chao depois da chuva e secam aos poucos
        elseif poca > 0.02 then
            nat("MISC::_SET_PUDDLE_LEVEL_OVERRIDE", "f32->", poca)
        else
            nat("MISC::_CLEAR_PUDDLE_LEVEL_OVERRIDE", "->")
        end
        if clima.t >= 1.0 then
            proxima_conferida = agora + 8
            clima.ref = nil -- o codigo do jogo para este ceu e aprendido na proxima conferencia
            proximo_degrau()
        end
    elseif agora >= proxima_conferida then
        -- ja chegou: NAO reaplica toda hora (isso fazia o ceu piscar). So confere de vez
        -- em quando se o jogo trocou o clima por conta propria; se trocou, volta devagar.
        proxima_conferida = agora + 10
        local antes, depois = clima_do_jogo()
        if depois ~= "nil" and clima.verificar_em == 0 then
            if clima.ref == nil then
                clima.ref = depois
                if string.sub(clima.para, 1, 3) == "am_" and depois == clima.jogo_antes and depois ~= nome_do_hash(vise.joaat(clima.para)) then
                    log("clima: o jogo nao conhece o ceu " .. clima.para)
                    recusar(clima.para)
                    clima.para = clima.de
                    iniciar_mistura(clima.tela, 30)
                end
            elseif depois ~= clima.ref and antes ~= clima.ref then
                -- o jogo trocou mesmo: reaplica o ceu do mod com uma mistura curta
                log(string.format("clima: o jogo trocou o ceu (%s); voltando devagar para %s", depois, clima.para))
                clima.de = ceu_atual() or clima.de
                clima.t, clima.dur = 0.0, 45.0
                clima.ref = nil
            end
        end
    end
    -- conferencia: o jogo mostrou mesmo? (nos climas molhados tem que estar chovendo)
    if clima.verificar_em > 0 and agora >= clima.verificar_em then
        clima.verificar_em = 0
        local chuva = nivel_chuva()
        local antes, depois = clima_do_jogo()
        local aceitou = depois ~= "nil" and clima.jogo_antes ~= nil and depois ~= clima.jogo_antes
        local pegou = chuva > 0.05
        local resultado = if pegou then "OK" elseif aceitou then "ACEITO SEM CHUVA" else "NAO PEGOU"
        log(string.format("clima: pedido=%s | jogo=%s -> %s | chuva=%.2f | %s", clima.para, antes, depois, chuva, resultado))
        if pegou then
            clima_falhou = false
        elseif aceitou then
            clima_falhou = false -- o jogo trocou o ceu (a chuva pode demorar a engrossar)
        else
            recusar(clima.para)
            table.insert(clima.fila, 1, { clima.tela, 8 })
            if clima.t >= 1.0 then proximo_degrau() end
        end
    end
end
end

local function mar(beaufort: number)
    if beaufort < 0 then
        nat("WATER::_OVERRIDE_OCEAN_BEAUFORT_SCALE", "i32,b->", -1, false)
    else
        nat("WATER::_OVERRIDE_OCEAN_BEAUFORT_SCALE", "i32,b->", math.floor(beaufort), true)
    end
end
local ultimo_relampago = -100.0 -- o funil aparece contra a luz do raio por um instante
local function relampago(x: number?, y: number?) -- sem lugar = em algum ponto da tempestade em volta
    nat("MISC::FORCE_LIGHTNING_FLASH", "->")
    ultimo_relampago = agora
    if ganchos.raio then pcall(ganchos.raio, x, y) end -- o trovao chega depois, conforme a distancia
end
local function densidade(geral: number, andando: number, cenario: number)
    nat("PED::SET_PED_DENSITY_MULTIPLIER_THIS_FRAME", "f32->", geral)
    nat("PED::_SET_WANDERING_PED_DENSITY_MULTIPLIER_THIS_FRAME", "f32->", andando)
    nat("PED::SET_SCENARIO_PED_DENSITY_MULTIPLIER_THIS_FRAME", "f32->", cenario)
end
local function stamina(p, delta: number)
    nat("PED::CHANGE_PED_STAMINA", "h,f32->b", p, delta)
end
local function ritmo(p, m: number)
    nat("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", p, m)
end
local reage = { ate = -1.0, sim = false }
local function todos_fogem(p) -- so quando falta o leonida_reacoes: este comando faz a rua fugir de VOCE, e nao do tornado
    if agora > reage.ate then
        reage.ate = agora + 6
        local ok, r = pcall(vise.exports.call, "leonida.reacoes")
        reage.sim = ok and type(r) == "table"
    end
    if reage.sim then return end
    nat("PLAYER::SET_ALL_NEUTRAL_RANDOM_PEDS_FLEE_THIS_FRAME", "h->", p)
end
local function poco_gravidade(dono, x, y, z, raio, forca, dur): number?
    local ok, wid = nat("PED::CREATE_GRAVITY_WELL", "i32,h,f32,f32,f32,f32,f32,f32,b->i32",
        0, dono, x, y, z, clamp(raio, 8, 75), clamp(forca, 15, 160), clamp(dur, 1.5, 15), true)
    if ok and type(wid) == "number" then return wid end
    return nil
end
local function apagar_poco(wid: number)
    nat("PED::_DELETE_GRAVITY_WELL", "i32,i32->", 0, wid)
end
local bx_tela, by_tela = buffer.create(8), buffer.create(8)
local function mundo_para_tela(x, y, z): (number?, number?)
    local ok, on = nat("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, bx_tela, by_tela)
    if not ok or on ~= true then return nil, nil end
    return buffer.readf32(bx_tela, 0), buffer.readf32(by_tela, 0)
end

-- ============================================================================
-- Camera do jogo e projecao propria: funciona tambem com o ponto fora da tela (o funil nao
-- "pisca") e o desenho preve o giro da camera entre um passo e outro (fica grudado na cena)
-- ============================================================================
local cam = { ok = false, x = 0.0, y = 0.0, z = 0.0, rx = 0.0, rz = 0.0, brx = 0.0, brz = 0.0,
    fov = 50.0, t = 0.0, wx = 0.0, wz = 0.0, vx = 0.0, vy = 0.0, vz = 0.0,
    graus = false, horizontal = false, amostras = 0, erros = { 0.0, 0.0, 0.0, 0.0 }, calibrado = false }
local tela_aspecto = 16 / 9 -- atualizado pelo desenho
local function relogio(): number
    local t = agora
    pcall(function() t = vise.stats().uptime_ms / 1000 end)
    return t
end
local function ler_camera()
    local ok1, x, y, z = nat("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
    local ok2, brx, _bry, brz = nat("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
    local ok3, fov = nat("CAMERA::GET_GAMEPLAY_CAM_FOV", "->f32")
    if not (ok1 and ok2) or type(x) ~= "number" or type(brx) ~= "number" or type(brz) ~= "number" then
        cam.ok = false
        return
    end
    local rx = if cam.graus then math.rad(brx) else brx
    local rz = if cam.graus then math.rad(brz) else brz
    local t = relogio()
    local dtc = t - cam.t
    if cam.ok and dtc > 0.005 and dtc < 0.5 then
        cam.wz = math.atan2(math.sin(rz - cam.rz), math.cos(rz - cam.rz)) / dtc
        cam.wx = (rx - cam.rx) / dtc
        cam.vx, cam.vy, cam.vz = (x - cam.x) / dtc, (y - cam.y) / dtc, (z - cam.z) / dtc
    else
        cam.wx, cam.wz, cam.vx, cam.vy, cam.vz = 0, 0, 0, 0, 0
    end
    cam.x, cam.y, cam.z, cam.rx, cam.rz, cam.brx, cam.brz, cam.t = x, y, z, rx, rz, brx, brz, t
    if ok3 and type(fov) == "number" and fov > 5 and fov < 130 then cam.fov = fov end
    cam.ok = true
end
-- devolve x, y da tela (0..1) e a "escala" (pixels por metro = altura da tela * 0,5 / escala)
local function projetar_base(px: number, py: number, pz: number, cx: number, cy: number, cz: number,
    rx: number, rz: number, fov: number, horizontal: boolean): (number?, number?, number?)
    local cp, sp = math.cos(rx), math.sin(rx)
    local cyw, syw = math.cos(rz), math.sin(rz)
    local dx, dy, dz = px - cx, py - cy, pz - cz
    local zc = -dx * syw * cp + dy * cyw * cp + dz * sp
    if zc < 0.5 then return nil, nil, nil end
    local xc = dx * cyw + dy * syw
    local yc = dx * syw * sp - dy * cyw * sp + dz * cp
    local t = math.tan(math.rad(fov) * 0.5)
    local tv, th = t, t * tela_aspecto
    if horizontal then th, tv = t, t / tela_aspecto end
    return 0.5 + 0.5 * xc / (zc * th), 0.5 - 0.5 * yc / (zc * tv), zc * tv
end
local function projetar(px: number, py: number, pz: number, dtp: number): (number?, number?, number?)
    if not cam.ok then return nil, nil, nil end
    dtp = math.clamp(dtp, 0, 0.12)
    return projetar_base(px, py, pz, cam.x + cam.vx * dtp, cam.y + cam.vy * dtp, cam.z + cam.vz * dtp,
        cam.rx + cam.wx * dtp, cam.rz + cam.wz * dtp, cam.fov, cam.horizontal)
end
-- confere a projecao com a do jogo (quando o ponto esta na tela) e escolhe a convencao
-- certa da camera (radianos ou graus; campo de visao vertical ou horizontal)
local function calibrar_camera(px: number, py: number, pz: number)
    if cam.calibrado or not cam.ok then return end
    local nx, ny = mundo_para_tela(px, py, pz)
    if not (nx and ny) then return end
    local hip = { { false, false }, { true, false }, { false, true }, { true, true } }
    for i, h in ipairs(hip) do
        local rx = if h[1] then math.rad(cam.brx) else cam.brx
        local rz = if h[1] then math.rad(cam.brz) else cam.brz
        local sx, sy = projetar_base(px, py, pz, cam.x, cam.y, cam.z, rx, rz, cam.fov, h[2])
        local e = if sx and sy then math.abs(sx - nx) + math.abs(sy - ny) else 1.0
        cam.erros[i] += math.min(e, 1.0)
    end
    cam.amostras += 1
    if cam.amostras >= 8 then
        local melhor = 1
        for i = 2, 4 do if cam.erros[i] < cam.erros[melhor] then melhor = i end end
        cam.graus, cam.horizontal = hip[melhor][1], hip[melhor][2]
        cam.calibrado = true
        cam.ok = false -- relê ja na convencao certa
        local unid = if cam.graus then "graus" else "radianos"
        local tipo_fov = if cam.horizontal then "horizontal" else "vertical"
        log(string.format("camera: %s, campo de visao %s, erro medio %.1f%% da tela", unid, tipo_fov,
            cam.erros[melhor] / cam.amostras * 50))
    end
end

-- sem formato confirmado (testados na hora; desligados se falharem)
local FORMAS = {
    mes = { F("->i32", id) },
    dia = { F("->i32", id) },
    por_vida = { F("h,i32,h,b,b->", function(p, v) return p, v, string.rep("\0", 16), false, false end) },
    na_agua = { F("h->b", id) },
    interior = { F("h->i32", id) },
    em_veiculo = { F("h,b,b,b->b", function(p) return p, false, false, false end) },
    tremer = { F("u32,f32->", function(nome, forca) return vise.joaat(nome), forca end) }, -- o jogo quer o codigo do nome
    -- usa o ponto de cenario do mapa mais proximo (banco, cadeira, balcao...); forma longa
    -- (estilo RDR2) primeiro: argumentos a mais sao ignorados com seguranca
    usar_cenario = {
        F("h,v3,f32,i32,b,b,b,b->", function(p, x, y, z, r) return p, x, y, z, r, -1, false, false, false, false end),
    },
    em_cenario = { F("h,b->b", function(p) return p, false end) },
    clima_hash = { F("->u32", id) },
    -- cenario do proprio jogo (os mesmos 742 que o menu do VISE toca)
    -- entrar = false pula a animacao de entrada (o copo/lanche ja aparece na mao)
    cenario = { F("h,u32,i32,b,u32,f32,b->", function(p, hash, ms, entrar) return p, hash, ms, entrar ~= false, 0, -1.0, false end) },
    closest = {
        F("v3,f32,b,b,buf,b,b,b,b->b", function(x, y, z, r, out) return x, y, z, r, true, true, out, false, false, false, false end),
    },
    humano = { F("h->b", id) },
    largar_tarefa = { F("h,b,b->", function(p) return p, false, false end) },
}
local function mes_do_jogo(): number?
    local ok, m = chamar("CLOCK::GET_CLOCK_MONTH", FORMAS.mes)
    if ok and type(m) == "number" and m >= 0 and m <= 11 then return m + 1 end
    return nil
end
local function dia_do_jogo(): number?
    local ok, d = chamar("CLOCK::GET_CLOCK_DAY_OF_MONTH", FORMAS.dia)
    if ok and type(d) == "number" and d >= 1 and d <= 31 then return d end
    return nil
end
local function por_vida(p, v: number)
    chamar("ENTITY::SET_ENTITY_HEALTH", FORMAS.por_vida, p, math.floor(v))
end
local function na_agua(p): boolean
    local ok, r = chamar("ENTITY::IS_ENTITY_IN_WATER", FORMAS.na_agua, p)
    return ok and r == true
end
local deteccao_interior = true
local function dentro_de_casa(p): boolean
    local ok, r = chamar("INTERIOR::GET_INTERIOR_FROM_ENTITY", FORMAS.interior, p)
    if not ok then
        deteccao_interior = false
        return false
    end
    return type(r) == "number" and r ~= 0
end
local function em_veiculo(p): boolean
    local ok, r = chamar("PED::IS_PED_IN_ANY_VEHICLE", FORMAS.em_veiculo, p)
    return ok and r == true
end
local function tremer(nome: string, forca: number, sempre: boolean?)
    if not (CFG.tremor_camera or sempre) then return end
    -- com o tremor ligado, so muda a intensidade (recomecar a cada quadro trava a onda no inicio)
    local t = ganchos.tremor
    if t and t.nome == nome and agora - t.em < 20 then
        t.visto = agora
        if math.abs(t.forca - forca) > 0.05 then
            t.forca = forca
            nat("CAMERA::SET_GAMEPLAY_CAM_SHAKE_AMPLITUDE", "f32->", forca)
        end
        return
    end
    ganchos.tremor = { nome = nome, forca = forca, em = agora, visto = agora }
    chamar("CAMERA::SHAKE_GAMEPLAY_CAM", FORMAS.tremer, nome, forca)
end
-- solta a camera quando ninguem mais pede tremor (frio passou, tornado foi embora)
function ganchos.soltar_camera()
    local t = ganchos.tremor
    if t and agora - t.visto > 1.3 then
        ganchos.tremor = nil
        nat("CAMERA::STOP_GAMEPLAY_CAM_SHAKING", "b->", false)
    end
end

-- dano em porcentagem da vida maxima; acumula frações pequenas (por quadro)
-- e so aplica pontos inteiros de vida
local dano_acumulado = 0.0
local function ferir(p, fracao: number, pode_matar: boolean)
    if fracao <= 0 then return end
    local vmax = vida_max(p)
    dano_acumulado += vmax * fracao
    if dano_acumulado < 1 then return end
    local pontos = math.floor(dano_acumulado)
    dano_acumulado -= pontos
    local v = vida(p)
    local nova = v - pontos
    local piso = if pode_matar then 0 else math.floor(vmax * 0.15)
    if nova < piso then nova = piso end
    if nova < v then por_vida(p, nova) end
end

-- ============================================================================
-- Avisos na tela (estilo alerta do servico meteorologico)
-- ============================================================================

type Aviso = { texto: string, r: number, g: number, b: number, ate: number }
local avisos: { Aviso } = {}

-- a camada de desenho do VISE (vise.ui) so funciona com enable_overlay = true;
-- se ela nao estiver desenhando, usamos a interface do proprio jogo (vise.gameui)
local overlay_vivo = -100.0
local function overlay_ok(): boolean
    return agora - overlay_vivo < 2.0
end
-- devolve true quando o jogo aceitou mostrar (ele recusa mais de 255 bytes e quebras de linha)
local function aviso_do_jogo(tipo: string, titulo: string, corpo: string, seg: number): boolean
    local gu = (vise :: any).gameui
    if gu == nil then return false end
    corpo = string.gsub(corpo, "%c+", "  -  ")
    if #corpo > 250 then
        local fim = 247
        while fim > 200 and bit32.band(string.byte(corpo, fim + 1), 0xC0) == 0x80 do fim -= 1 end -- nao corta uma letra acentuada ao meio
        corpo = string.sub(corpo, 1, fim) .. "..."
    end
    local foi = false
    pcall(function()
        if gu.available() then foi = gu.notice(tipo, titulo, corpo, nil, seg) and true or false end
    end)
    return foi
end

local function avisar(texto: string, r: number?, g: number?, b: number?, seg: number?)
    for _, av in ipairs(avisos) do -- o mesmo recado ainda na tela: so fica mais tempo, sem uma segunda linha igual
        if av.texto == texto and av.ate > agora then av.ate = math.max(av.ate, agora + (seg or 8)); return end
    end
    table.insert(avisos, { texto = texto, r = r or 1, g = g or 1, b = b or 1, ate = agora + (seg or 8) })
    -- alertas de tempo severo (vermelho/laranja forte) tambem chegam como mensagem no celular
    if ganchos.alerta and (r or 1) >= 0.99 and (g or 1) <= 0.62 then pcall(ganchos.alerta, texto) end
    if #avisos > 5 then table.remove(avisos, 1) end
    dbg(texto)
    -- sem o nosso cartao na tela, o recado sai pela notificacao do jogo (os dois juntos repetiam o mesmo texto)
    local urgente = (r or 1) >= 0.99 and (g or 1) <= 0.4
    if not overlay_ok() then
        aviso_do_jogo("toast", if urgente then T("ALERTA DO TEMPO", "WEATHER ALERT") else "Leonida Viva", texto, math.min(seg or 8, 12))
    end
end

-- recado do corpo (fome, calor, sono...): a caixa de dica do proprio jogo, no maximo uma vez
-- a cada poucos minutos por assunto. Sem a interface do jogo, cai no aviso do mod.
function ganchos.dica(chave: string, texto: string, intervalo: number?, seg: number?): boolean
    local d = ganchos.dicas
    if d == nil then d = {}; ganchos.dicas = d end
    if texto == "" or agora - (d[chave] or -1e9) < (intervalo or 240) then return false end
    d[chave] = agora
    dbg(texto)
    if not aviso_do_jogo("tip", T("Seu corpo", "Your body"), texto, seg or 6) then avisar(texto, 1, 0.85, 0.6, seg or 6) end
    return true
end

-- painel de acoes do canto: escondido; aparece por alguns segundos so quando o jogador aperta
-- (direcional para baixo / Alt), junto com o HUD do jogo
local hud_ate = 0.0
local function revelar_hud()
    hud_ate = math.max(hud_ate, agora + CFG.hud_segundos)
end

-- ============================================================================
-- Casas (propriedades do jogador), com marcador verde no mapa
-- ============================================================================

local pos, casas, casa_txt, carregar_casas, em_casa_propria, abrigado, comprar_casa, vender_casa
type Casa = { x: number, y: number, z: number, blip: number? }
do
pos = { x = 0.0, y = 0.0, z = 0.0 }
casas = {}
casa_txt = ""
local BLIP_ESTILO = 0x85C4987B -- BLIP_STYLE_WAYPOINT (verificado no 1.0.2.1)

local function remover_blip(idb: number)
    local b = buffer.create(4)
    buffer.writei32(b, 0, idb)
    nat("MAP::REMOVE_BLIP", "buf->", b)
end

local function criar_blip(c: Casa)
    local ok, idb = nat("MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", BLIP_ESTILO, c.x, c.y, c.z)
    if ok and type(idb) == "number" and idb ~= 0 then
        c.blip = idb
        nat("MAP::_BLIP_OVERRIDE_COLOUR", "i32,b,u32->b", idb, true, vise.joaat("color_green"))
    end
end

local function salvar_casas()
    local lista, ids = {}, {}
    for _, c in ipairs(casas) do
        table.insert(lista, { x = c.x, y = c.y, z = c.z })
        if c.blip then table.insert(ids, c.blip) end
    end
    vise.storage.set("casas", lista)
    vise.storage.set("blips", ids)
end

function carregar_casas()
    -- remove marcadores que ficaram de uma recarga anterior do script
    local velhos = vise.storage.get("blips")
    if type(velhos) == "table" then
        for _, idb in ipairs(velhos) do
            if type(idb) == "number" then remover_blip(idb) end
        end
    end
    casas = {}
    local s = vise.storage.get("casas")
    if type(s) == "table" then
        for _, c in ipairs(s) do
            if type(c) == "table" and type(c.x) == "number" and type(c.y) == "number" and type(c.z) == "number" then
                local casa: Casa = { x = c.x, y = c.y, z = c.z, blip = nil }
                criar_blip(casa)
                table.insert(casas, casa)
            end
        end
    end
    salvar_casas()
end

local function casa_mais_perto(): (number?, number)
    local melhor: number? = nil
    local md = 1e9
    for i, c in ipairs(casas) do
        local d = math.sqrt((c.x - pos.x) ^ 2 + (c.y - pos.y) ^ 2 + (c.z - pos.z) ^ 2)
        if d < md then melhor, md = i, d end
    end
    return melhor, md
end

function em_casa_propria(): boolean
    local i, d = casa_mais_perto()
    return i ~= nil and d < 25
end

-- abrigo: dentro de um interior do jogo ou na sua casa
function abrigado(p): boolean
    return dentro_de_casa(p) or em_casa_propria()
end

function comprar_casa(jog)
    if velocidade(jog) > 0.5 or not a_pe(jog) then
        avisar(T("Pare a pé na porta da casa para comprá-la.", "Stop on foot at the house's door to buy it."), 1, 0.8, 0.5, 5)
        return
    end
    local i, d = casa_mais_perto()
    if i and d < 60 then
        avisar(T("Esta casa já é sua.", "This house is already yours."), 0.8, 0.9, 1, 4)
        return
    end
    if #casas >= 8 then
        avisar(T("Você já tem 8 casas. Venda uma (Num6) antes.", "You already own 8 houses. Sell one first (Num6)."), 1, 0.8, 0.5, 5)
        return
    end
    local c: Casa = { x = pos.x, y = pos.y, z = pos.z, blip = nil }
    criar_blip(c)
    table.insert(casas, c)
    salvar_casas()
    avisar(T("Casa comprada! Marcada no mapa: aqui você descansa melhor, dorme e se abriga do tempo.", "House bought! It's marked on the map: here you rest better, sleep and shelter from the weather."), 0.6, 1, 0.6, 10)
end

function vender_casa()
    local i, d = casa_mais_perto()
    if not i or d > 60 then
        avisar(T("Nenhuma casa sua aqui perto.", "None of your houses is nearby."), 1, 0.8, 0.5, 4)
        return
    end
    local c = casas[i]
    if c.blip then remover_blip(c.blip) end
    table.remove(casas, i)
    salvar_casas()
    avisar(T("Casa vendida.", "House sold."), 0.9, 0.9, 0.9, 4)
end

-- ============================================================================
-- Interagir com o mundo: o protagonista usa os pontos de cenario que o proprio
-- jogo tem no mapa inteiro (bancos, cadeiras, balcoes, muretas, encostos...),
-- os mesmos que os NPCs usam. Vale para Lucia, Jason ou quem estiver no lugar deles.
-- ============================================================================

end

local inter = { ativo = false, desde = 0.0, conferir_em = 0.0 }

local function em_cenario(p): (boolean, boolean)
    -- (consegue saber?, esta usando?)
    local ok, r = chamar("TASK::IS_PED_ACTIVE_IN_SCENARIO", FORMAS.em_cenario, p)
    if not ok then return false, false end
    return true, r == true
end

local function largar_interacao(jog)
    local ok = chamar("TASK::CLEAR_PED_TASKS", FORMAS.largar_tarefa, jog)
    if not ok then nat("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", jog, false, false) end
    inter.ativo = false
end

local function interagir(jog)
    if inter.ativo then
        largar_interacao(jog)
        return
    end
    if not a_pe(jog) or velocidade(jog) > 1.0 then
        avisar(T("Pare perto de um banco, cadeira ou balcão para interagir.", "Stand near a bench, chair or counter to interact."), 1, 0.8, 0.5, 4)
        return
    end
    local ok = chamar("TASK::TASK_USE_NEAREST_SCENARIO_TO_COORD", FORMAS.usar_cenario, jog, pos.x, pos.y, pos.z, CFG.raio_interacao)
    if ok then
        inter.ativo = true
        inter.desde = agora
        inter.conferir_em = agora + 4.0 -- tempo para andar ate o lugar
    end
end

local function atualizar_interacao(jog)
    if not inter.ativo then return end
    -- seta para cima sentado num lugar onde o jogo nao deixa usar o celular: levanta na hora, e o celular abre
    local quer = false
    pcall(function() quer = vise.input.is_down("UP") == true or vise.input.pad_is_down("DPAD_UP") == true end)
    if quer and agora - inter.desde > 1 then
        local ok, pode = nat("MOBILE::_CAN_PED_USE_MOBILE_PHONE", "h->b", jog)
        if ok and pode == false then
            nat("PED::SET_PED_SHOULD_PLAY_IMMEDIATE_SCENARIO_EXIT", "h->", jog)
            largar_interacao(jog)
            return
        end
    end
    if agora < inter.conferir_em then return end
    inter.conferir_em = agora + 1.0
    local sabe, usando = em_cenario(jog)
    if sabe then
        if not usando then
            if agora - inter.desde < 6 then
                avisar(T("Nada para usar aqui perto (procure bancos, cadeiras, balcões, muretas).", "Nothing to use nearby (look for benches, chairs, counters, low walls)."), 1, 0.8, 0.5, 5)
            end
            inter.ativo = false
        end
    elseif velocidade(jog) > 1.5 then
        inter.ativo = false -- sem como confirmar: considera que saiu quando voltou a andar
    end
end

-- ============================================================================
-- Calendario, estacoes e climatologia (normais de Miami)
-- ============================================================================

local MESES = { T("Janeiro", "January"), T("Fevereiro", "February"), T("Mar\u{00E7}o", "March"), T("Abril", "April"), T("Maio", "May"), T("Junho", "June"), T("Julho", "July"),
    T("Agosto", "August"), T("Setembro", "September"), T("Outubro", "October"), T("Novembro", "November"), T("Dezembro", "December") }

-- max/min C, umidade %, chance de chuva, chance de furacao por dia,
-- chance de dia com frente/linha de instabilidade forte (tempo severo)
local NORMAIS = {
    { max = 24.6, min = 16.0, ur = 72, chuva = 0.20, furacao = 0.000, severo = 0.08 },
    { max = 25.5, min = 16.9, ur = 70, chuva = 0.18, furacao = 0.000, severo = 0.12 },
    { max = 26.8, min = 18.7, ur = 69, chuva = 0.20, furacao = 0.000, severo = 0.16 },
    { max = 28.4, min = 21.1, ur = 67, chuva = 0.22, furacao = 0.000, severo = 0.14 },
    { max = 30.2, min = 23.5, ur = 70, chuva = 0.40, furacao = 0.000, severo = 0.10 },
    { max = 31.6, min = 25.0, ur = 76, chuva = 0.60, furacao = 0.010, severo = 0.05 },
    { max = 32.4, min = 25.6, ur = 75, chuva = 0.55, furacao = 0.012, severo = 0.03 },
    { max = 32.6, min = 25.7, ur = 76, chuva = 0.60, furacao = 0.035, severo = 0.03 },
    { max = 31.8, min = 25.3, ur = 78, chuva = 0.60, furacao = 0.045, severo = 0.04 },
    { max = 29.7, min = 23.6, ur = 75, chuva = 0.45, furacao = 0.025, severo = 0.05 },
    { max = 27.4, min = 20.4, ur = 74, chuva = 0.25, furacao = 0.008, severo = 0.07 },
    { max = 25.4, min = 17.8, ur = 73, chuva = 0.20, furacao = 0.000, severo = 0.08 },
}

local function nome_estacao(m: number): string
    if m == 12 or m <= 2 then return T("Inverno", "Winter")
    elseif m <= 5 then return T("Primavera", "Spring")
    elseif m <= 8 then return T("Ver\u{00E3}o", "Summer")
    else return T("Outono", "Fall") end
end

-- num = numero do dia pela data do jogo (previsao); desvio = dias que o mod contou sozinho
local cal: any = { mes = 7, dia = 1, ano_dia = 0, ultima_hora = -1, proprio = false, num = nil, desvio = 0, prox = 0.0 }

local function carregar_calendario()
    local s = vise.storage.get("calendario")
    if type(s) == "table" and type(s.mes) == "number" then
        cal.mes = clamp(math.floor(s.mes), 1, 12)
        cal.dia = clamp(math.floor(s.dia or 1), 1, 31)
        cal.ano_dia = s.ano_dia or 0
        cal.desvio = s.desvio or 0
    end
end

local function atualizar_calendario(h: number)
    if h == cal.ultima_hora and agora < cal.prox then return end
    cal.prox = agora + 1
    -- virou o dia: a hora voltou para tras (23h -> 0h, ou dormindo das 22h as 6h)
    local virou = cal.ultima_hora >= 0 and h < cal.ultima_hora and (h - cal.ultima_hora) % 24 <= 14
    cal.ultima_hora = h
    local passou = 0
    local m = if CFG.usar_mes_do_jogo then mes_do_jogo() else nil
    if m then
        cal.proprio = false
        cal.mes = m
        cal.dia = dia_do_jogo() or cal.dia
        if cal.numero then
            local n = cal.numero(cal.mes, cal.dia) + cal.desvio
            if cal.num == nil then
                cal.num, cal.cobrar = n, nil
            elseif cal.cobrar then
                -- passou da meia-noite: o dia novo ja vale na hora (esperando, a primeira hora saia com a previsao da vespera).
                -- Se em 20 s a data do proprio jogo nao andar tambem, quem conta o dia e o mod
                if n ~= cal.num - 1 then
                    if n >= cal.num and n - cal.num < 60 then passou = n - cal.num + 1 end
                    cal.num, cal.cobrar = n, nil
                elseif agora > cal.cobrar then
                    cal.cobrar = nil
                    cal.desvio += 1
                    passou = 1
                end
            elseif n ~= cal.num then
                -- para tras (ou longe demais) = outro save: so acerta a data
                if n > cal.num and n - cal.num <= 60 then passou = n - cal.num end
                cal.num = n
            elseif virou then
                cal.num, cal.cobrar = n + 1, agora + 20
            end
            if cal.desvio > 0 or cal.cobrar then
                local _, mm, dd = cal.data(cal.num)
                cal.mes, cal.dia = mm, dd
            end
        elseif virou then
            passou = 1
        end
    else
        cal.proprio, cal.num = true, nil
        if virou then
            passou = 1
            cal.dia += 1
            if cal.dia > CFG.dias_por_mes then
                cal.dia = 1
                cal.mes = (cal.mes % 12) + 1
            end
        end
    end
    if passou > 0 then
        cal.ano_dia += passou
        vise.storage.set("calendario", { mes = cal.mes, dia = cal.dia, ano_dia = cal.ano_dia, desvio = cal.desvio })
    end
end

local TEMPOS, met, furacao, nome_granizo, atualizar_meteorologia, escolher_tempo, aplicar_tempo
do
local function curva_diaria(h: number): number -- 0 = 6h (mais frio), 1 = 15h (mais quente)
    if h >= 6 and h < 15 then
        return 0.5 - 0.5 * math.cos(math.pi * (h - 6) / 9)
    end
    local hh = if h >= 15 then h - 15 else h + 9
    return 0.5 + 0.5 * math.cos(math.pi * hh / 15)
end

-- ============================================================================
-- Tempo e atmosfera (meteorologia)
-- ============================================================================

TEMPOS = {
    extrasunny = { nome = T("Ensolarado", "Sunny"), dia = 0.8, noite = -0.5, ur = 0 },
    clear = { nome = T("Poucas nuvens", "Mostly clear"), dia = 0.3, noite = -0.3, ur = 0 },
    clouds = { nome = T("Parcialmente nublado", "Partly cloudy"), dia = -0.8, noite = 0.4, ur = 0 },
    overcast = { nome = T("Nublado", "Overcast"), dia = -2.2, noite = 1.0, ur = 75 },
    drizzle = { nome = T("Garoa", "Drizzle"), dia = -2.8, noite = 0.5, ur = 88 },
    rain = { nome = T("Chuva", "Rain"), dia = -4.0, noite = 0.0, ur = 92 },
    thunder = { nome = T("Tempestade", "Thunderstorm"), dia = -5.0, noite = -0.5, ur = 94 },
    hail = { nome = T("GRANIZO", "HAIL"), dia = -7.0, noite = -1.0, ur = 95 },
    fog = { nome = T("Neblina", "Fog"), dia = -1.5, noite = 0.3, ur = 97 },
    misty = { nome = T("N\u{00E9}voa", "Mist"), dia = -1.0, noite = 0.3, ur = 92 },
    hurricane = { nome = T("FURAC\u{00C3}O", "HURRICANE"), dia = -5.0, noite = 0.0, ur = 97 },
}

local VIZINHOS = {
    extrasunny = { extrasunny = 3, clear = 1, clouds = 0.6 },
    clear = { clear = 3, extrasunny = 1, clouds = 1, fog = 0.5, misty = 0.5 },
    clouds = { clouds = 3, clear = 1, overcast = 1, rain = 0.6, thunder = 0.5, drizzle = 0.4, misty = 0.3 },
    overcast = { overcast = 3, clouds = 1, drizzle = 1, rain = 1, thunder = 0.6 },
    drizzle = { drizzle = 2, overcast = 1, rain = 1, clouds = 0.5 },
    rain = { rain = 2.5, drizzle = 1, overcast = 1, thunder = 0.8 },
    thunder = { thunder = 2, rain = 1.2, overcast = 0.4 },
    hail = { thunder = 2, rain = 1 },
    fog = { fog = 2, misty = 1, clear = 0.8, clouds = 0.6 },
    misty = { misty = 2, clear = 1, clouds = 1, fog = 0.5 },
    hurricane = { hurricane = 1 },
}

met = {
    tempo = "clear",
    temp = 27.0, ur = 70.0, orvalho = 20.0, sensacao = 28.0, pressao = 1015.0,
    anomalia = 0.0, frente_fria = 0, dia_severo = false, dia_calculado = -1,
    -- "sondagem" (parametros de tempo severo)
    lapse = 6.0,      -- C/km entre 700 e 500 hPa
    cape = 0.0,       -- J/kg
    cin = -50.0,      -- J/kg
    lcl = 1000.0,     -- m (altura da base da nuvem)
    shear = 8.0,      -- m/s (0-6 km)
    srh = 40.0,       -- m2/s2 (0-1 km)
    stp = 0.0, scp = 0.0, granizo_cm = 0.0, instab = 0.0, mar = 28.0, mar_normal = 28.0,
    vigilancia_tornado = false, risco = T("Nenhum", "None"),
    prob_tempestade_tarde = 0.0,
    shear_base = 8.0, srh_base = 40.0,
}

furacao = { ativo = false, fase = "", horas = 0, categoria = 1 }

local function preparar_dia(m: number)
    local s = cal.ano_dia * 7 + m * 131
    local r = function(k) return aleatorio_de(s + k) end
    met.anomalia = (r(1) + r(2) - 1.0) * 2.0
    local inverno = (m >= 11 or m <= 3)
    if met.frente_fria > 0 then
        met.frente_fria -= 1
    elseif inverno and r(3) < 0.14 then
        met.frente_fria = 2
    end
    -- dia de tempo severo: frente fria forte ou linha de instabilidade
    met.dia_severo = r(4) < NORMAIS[m].severo
    -- temperatura do mar (Florida): furacao precisa de 26,5 C ou mais
    local SST = { 24.0, 23.8, 24.5, 25.8, 27.5, 29.0, 29.8, 30.4, 30.0, 28.6, 26.6, 25.0 }
    met.mar = SST[m] + (r(10) - 0.5) * 1.6
    met.mar_normal = SST[m]
    -- ambiente da estacao (Florida: verao tropical com pouco cisalhamento;
    -- primavera e inverno com jato e frentes = mais cisalhamento)
    local primavera = m >= 3 and m <= 5
    local verao = m >= 6 and m <= 9
    met.lapse = (if verao then 5.8 else 6.4) + r(5) * 0.8 + (if met.dia_severo then 1.2 else 0)
    local shear = if verao then 5 + r(6) * 7 elseif primavera then 12 + r(6) * 12 elseif inverno then 14 + r(6) * 12 else 8 + r(6) * 8
    local srh = if verao then 15 + r(7) * 50 elseif primavera then 60 + r(7) * 140 elseif inverno then 70 + r(7) * 130 else 30 + r(7) * 80
    if met.dia_severo then
        shear += 8 + r(8) * 10
        srh += 80 + r(9) * 220
    end
    met.shear_base, met.srh_base = shear, srh
end

local function calc_orvalho(t: number, ur: number): number
    local a, b = 17.27, 237.7
    local al = a * t / (b + t) + math.log(math.max(ur, 1) / 100)
    return b * al / (a - al)
end

local function calc_sensacao(t: number, ur: number, vento_ms: number): number
    -- frio com vento: indice de vento frio (abaixo de 10 C, vento acima de 4,8 km/h)
    local frio = nil
    if t < 15 and vento_ms > 1.34 then
        local v = (vento_ms * 3.6) ^ 0.16
        frio = 13.12 + 0.6215 * t - 11.37 * v + 0.3965 * t * v
        if t <= 10 then return frio end
    end
    -- calor: indice de calor do NWS (formula simples; acima de 80 F, a regressao de Rothfusz
    -- com os dois ajustes oficiais). Continuo: nao da salto em nenhuma temperatura.
    local f = t * 9 / 5 + 32
    local hi = 0.5 * (f + 61.0 + (f - 68.0) * 1.2 + ur * 0.094)
    if (hi + f) / 2 >= 80 then
        hi = -42.379 + 2.04901523 * f + 10.14333127 * ur - 0.22475541 * f * ur
            - 0.00683783 * f * f - 0.05481717 * ur * ur + 0.00122874 * f * f * ur
            + 0.00085282 * f * ur * ur - 0.00000199 * f * f * ur * ur
        if ur < 13 and f >= 80 and f <= 112 then
            hi -= ((13 - ur) / 4) * math.sqrt((17 - math.abs(f - 95)) / 17)
        elseif ur > 85 and f >= 80 and f <= 87 then
            hi += ((ur - 85) / 10) * ((87 - f) / 5)
        end
    end
    local c = (hi - 32) * 5 / 9
    if t < 20 then c = t + (c - t) * clamp((t - 10) / 10, 0, 1) end -- ameno: igual ao ar
    if frio then c = lerp(frio, c, (t - 10) / 5) end -- entre 10 e 15 C o vento vai deixando de esfriar
    return c
end

-- tamanho do granizo pela forca da corrente ascendente (w = raiz de 2*CAPE),
-- cisalhamento (corrente mais larga e duradoura) e lapse rate
local function calc_granizo(cape: number, shear: number, lapse: number): number
    local w = math.sqrt(2 * math.max(cape, 0))
    local cm = math.max(0, w - 25) * 0.15 * (0.3 + 0.7 * clamp(shear / 25, 0, 1.2)) * (lapse / 7)
    return clamp(cm, 0, 15)
end

function nome_granizo(cm: number): string
    if cm < 1.0 then return T("ervilha", "pea")
    elseif cm < 2.0 then return T("bola de gude", "marble")
    elseif cm < 3.2 then return T("noz", "walnut")
    elseif cm < 4.5 then return T("bola de golfe", "golf ball")
    elseif cm < 6.5 then return T("bola de tênis", "tennis ball")
    elseif cm < 8.0 then return T("bola de beisebol", "baseball")
    end
    return T("toranja (gigante)", "grapefruit (giant)")
end

function atualizar_meteorologia(h: number, minuto: number, z: number, dt: number)
    local m = cal.mes
    local n = NORMAIS[m]
    local hoje = cal.num or cal.ano_dia
    if met.dia_calculado ~= hoje then
        met.dia_calculado = hoje
        if not ganchos.rodar("prev", "preparar") then preparar_dia(m) end
    end
    local hf = h + minuto / 60
    local c = curva_diaria(hf)
    local ef = TEMPOS[met.tempo] or TEMPOS.clear
    -- temperatura e umidade do roteiro do dia (as mesmas que a previsao mostra); sem o modulo, a conta antiga
    local tem_prev, t, ur = ganchos.rodar("prev", "base", hf)
    if tem_prev then
        n = met.f_normal or n
    else
        t = lerp(n.min, n.max, c) + met.anomalia
        if met.frente_fria > 0 then t -= 6.0 end
        if met.dia_severo then t += 1.0 end
        t += ef.dia * c + ef.noite * (1 - c)
        ur = n.ur + 14 * (1 - c) - 14 * c + (if met.frente_fria > 0 then -15 else 0) + (if met.dia_severo then 6 else 0)
    end
    t -= 0.0065 * math.max(0, z - 15)
    local suave = if met.pronto then 1 else 0 -- 0 = primeira vez: valor certo na hora
    met.temp = lerp(met.temp, t, if suave == 0 then 1 else clamp(dt / 60, 0, 1))

    ur = clamp(math.max(ur, ef.ur), 30, 100)
    met.ur = lerp(met.ur, ur, if suave == 0 then 1 else clamp(dt / 45, 0, 1))
    met.orvalho = calc_orvalho(met.temp, met.ur)
    met.sensacao = calc_sensacao(met.temp, met.ur, met.vento_real or math.max(vento_atual(), vento_ctl.atual))

    -- sondagem simulada
    local aquec = if hf >= 12 and hf <= 19 then 1.0 elseif hf >= 9 and hf < 12 then 0.65 elseif hf > 19 and hf <= 22 then 0.55 else 0.3
    if met.setor_quente then aquec = math.max(aquec, 0.7) end -- a energia vem com o vento, nao do sol: vale tambem de madrugada
    local td = clamp(met.orvalho - 13, 0, 14)
    local cape = 22 * td * td * (met.lapse / 6.5) * aquec
    if met.tempo == "rain" or met.tempo == "thunder" or met.tempo == "hail" then cape *= 0.6 end -- ar estabilizado pela chuva
    met.cape = lerp(met.cape, clamp(cape, 0, 5500), if suave == 0 then 1 else clamp(dt / 30, 0, 1))
    met.cin = lerp(-120, -5, aquec)
    met.lcl = clamp(125 * (met.temp - met.orvalho), 150, 3000)
    -- jato de baixos niveis a noitinha aumenta o giro perto do chao
    local jato = if hf >= 18 or hf <= 2 then 1.25 else 1.0
    met.shear = met.shear_base
    met.srh = met.srh_base * jato
    if furacao.ativo and furacao.fase == "landfall" then
        met.shear = math.max(met.shear, 18); met.srh = math.max(met.srh, 250); met.cape = math.max(met.cape, 900)
    end

    -- STP (fixo, estilo SPC) e SCP
    local lcl_t = if met.lcl < 1000 then 1.0 elseif met.lcl > 2000 then 0.0 else (2000 - met.lcl) / 1000
    local shear_t = if met.shear < 12.5 then 0.0 else math.min(met.shear / 20, 1.5)
    local cin_t = clamp((200 + met.cin) / 150, 0, 1)
    met.stp = (met.cape / 1500) * lcl_t * (met.srh / 150) * shear_t * cin_t
    met.scp = (met.cape / 1000) * (met.srh / 50) * clamp(met.shear / 20, 0, 1.5)
    met.granizo_cm = calc_granizo(met.cape, met.shear, met.lapse)
    met.instab = clamp(met.cape / 2500, 0, 1)

    -- pressao
    local p = 1015.5 + (if met.frente_fria > 0 then 6 else 0) + 1.0 * math.cos(2 * math.pi * (hf - 10) / 12)
    if met.tempo == "rain" or met.tempo == "drizzle" then p -= 3 end
    if met.tempo == "thunder" or met.tempo == "hail" then p -= 5 end
    if furacao.ativo then
        local nucleo = 1000 - furacao.categoria * 16
        p = if furacao.fase == "landfall" then nucleo elseif furacao.fase == "chegando" then lerp(1008, nucleo, clamp(furacao.horas / 6, 0, 1)) else lerp(nucleo, 1008, 0.5)
    end
    met.pressao = lerp(met.pressao, p, if suave == 0 then 1 else clamp(dt / 30, 0, 1))
    met.pronto = true

    -- risco do dia (como o "outlook" do SPC)
    local risco = T("Nenhum", "None")
    if met.scp > 0.5 or met.cape > 1500 then risco = T("Geral (tempestades)", "General (thunderstorms)") end
    if met.scp > 1 then risco = T("Marginal", "Marginal") end
    if met.scp > 2 or met.stp > 0.5 then risco = T("Leve", "Slight") end
    if met.stp > 1.5 then risco = T("Moderado", "Moderate") end
    if met.stp > 4 then risco = T("ALTO", "HIGH") end
    if met.trovoada == false then risco = T("Nenhum", "None") end -- ar instavel sem tempestade a caminho nao e risco
    met.risco = risco
    local seco = (m >= 11 or m <= 4)
    met.prob_tempestade_tarde = clamp(n.chuva * (if seco then 0.6 else 1.3) * (0.5 + clamp((n.max - 27) / 6, 0, 1)) + (if met.dia_severo then 0.4 else 0), 0, 0.95)
    if tem_prev and agora >= (met.prox_tarde or 0) then
        met.prox_tarde = agora + 30
        local ok, p = ganchos.rodar("prev", "chance_tarde")
        if ok then met.chance_tarde = p end
        local ok2, tr = ganchos.rodar("prev", "trovoada", 12)
        if ok2 then met.trovoada = tr end
    end
    if met.chance_tarde then met.prob_tempestade_tarde = met.chance_tarde end
end

function escolher_tempo(h: number): string
    local n = NORMAIS[cal.mes]
    local seco = (cal.mes >= 11 or cal.mes <= 4)
    local tarde = h >= 13 and h <= 19
    local madrugada = h >= 3 and h <= 8
    local conv = met.instab * (if tarde then 1.0 else 0.25) * (if seco then 0.45 else 1.0)
    local w: { [string]: number } = {
        extrasunny = if seco then 4 else 2,
        clear = if seco then 4 else 3,
        clouds = 3,
        overcast = 1 + n.chuva,
        drizzle = 0.3 + (if met.ur > 85 then 0.8 else 0),
        rain = 0.3 + 4 * conv * n.chuva * 2,
        thunder = 5 * conv * conv * (0.5 + n.chuva),
        fog = if madrugada and met.ur > 90 and math.max(vento_atual(), vento_ctl.atual) < 3 then 3 else 0,
        misty = if madrugada and met.ur > 85 then 1.5 else 0,
    }
    if met.frente_fria > 0 then
        w.extrasunny += 3; w.clear += 2; w.thunder *= 0.2; w.rain *= 0.4
    end
    if (met.tempo == "fog" or met.tempo == "misty") and h >= 10 then
        w.fog = 0; w.misty = 0
    end
    local viz = VIZINHOS[met.tempo] or VIZINHOS.clear
    local total = 0
    local cand = {}
    for nome, peso in pairs(w) do
        local p = peso * (viz[nome] or 0)
        if p > 0 then
            total += p
            table.insert(cand, { nome = nome, p = p })
        end
    end
    if total <= 0 then return "clouds" end
    local r = aleatorio() * total
    for _, c in ipairs(cand) do
        r -= c.p
        if r <= 0 then return c.nome end
    end
    return met.tempo
end

function aplicar_tempo(novo: string, segundos: number)
    if novo ~= met.tempo then
        met.tempo = novo
        mudar_clima(novo, segundos)
        pcall(vise.storage.set, "clima_atual", { tempo = novo, dia = cal.ano_dia })
        log("tempo -> " .. novo)
        if novo == "fog" then avisar(T("Neblina densa: visibilidade baixa.", "Dense fog: low visibility."), 0.8, 0.8, 0.9, 6) end
    end
end

end

local function direcao_cardinal(dx: number, dy: number): string
    local ang = math.deg(math.atan2(dx, dy)) % 360
    local nomes = if INGLES then { "N", "NE", "E", "SE", "S", "SW", "W", "NW" } else { "N", "NE", "L", "SE", "S", "SO", "O", "NO" }
    return nomes[(math.floor((ang + 22.5) / 45) % 8) + 1]
end

-- ============================================================================
-- Tempestade giratoria e tornado F0-F5: estado comum. A logica (onde e quando nasce, ciclo,
-- estragos, sons e nota) fica em lib/leonida_tornado.luau; o que se ve, em lib/leonida_funil.luau
-- ============================================================================

-- ventos (m/s, rajada de 3 s, ponto medio da faixa EF), largura (m), raio de dano (m),
-- duracao tipica (s de jogo real), forca da succao, dano/s
local EF, sc, tor, atualizar_granizo
do
EF = {
    [0] = { kmh = "105-137", vento = 34, largura = 35, raio = 20, dur = { 90, 240 }, forca = 30, dano = 0.010 },
    [1] = { kmh = "138-177", vento = 44, largura = 70, raio = 30, dur = { 150, 360 }, forca = 55, dano = 0.025 },
    [2] = { kmh = "178-217", vento = 55, largura = 160, raio = 45, dur = { 240, 600 }, forca = 85, dano = 0.050 },
    [3] = { kmh = "218-266", vento = 67, largura = 320, raio = 60, dur = { 360, 900 }, forca = 115, dano = 0.100 },
    [4] = { kmh = "267-322", vento = 82, largura = 600, raio = 70, dur = { 480, 1200 }, forca = 140, dano = 0.200 },
    [5] = { kmh = T("mais de 322", "over 322"), vento = 95, largura = 950, raio = 75, dur = { 600, 1500 }, forca = 160, dano = 0.400 },
}

sc = {
    ativa = false, teste = false,
    x = 0.0, y = 0.0, vx = 0.0, vy = 0.0, dist = 99999.0,
    fase = "", t = 0.0, dur_crescer = 150.0,
    tornadica = false, tornado_em = 0.0, tornados = 0,
    granizo_cm = 0.0, stp = 0.0, aviso_tempestade = false, aviso_rotacao = false, tipo = "tornado",
    origem = "", ef = 0, dur_tor = 0.0, dur_desce = 45.0,
}

tor = {
    ativo = false, x = 0.0, y = 0.0, ef = 0, fase = "", t = 0.0, dur = 0.0,
    descida = 0.0, destrocos = 0.0, corda = 0.0, largura = 30.0, envolto = false, toque_em = 0.0,
    dist = 99999.0, ox = 0.0, oy = 0.0, k = 0.5, forma = "cone", multi = false,
}

-- granizo: dano em quem esta na rua e amassa carros
local acc_granizo = 0.0
function atualizar_granizo(dt: number, jog)
    if met.tempo ~= "hail" then return end
    acc_granizo += dt
    if acc_granizo < 1.0 then return end
    acc_granizo = 0
    local cm = if sc.ativa then sc.granizo_cm else met.granizo_cm
    local carro = veiculo_do(jog)
    if carro then
        if cm >= 2.5 then por_lataria(carro, lataria(carro) - (cm - 2) * 6) end
        return
    end
    if abrigado(jog) then return end
    local dano = if cm >= 6.5 then 0.03 elseif cm >= 4.5 then 0.015 elseif cm >= 2.5 then 0.005 else 0
    if dano > 0 then
        ferir(jog, dano, CFG.desastres_podem_matar and cm >= 6.5)
        stamina(jog, -2)
    end
end

end

-- desenho antigo do funil na tela: so entra se o jogo nao abrir nenhum dos efeitos do tornado novo
local vis = {
    funil = false, x = 0.0, y = 0.0, ppm = 0.0, dist = 0.0, fa = 0.0,
    abrigado = false, tr = 1.0, tg = 1.0, tb = 1.0,
    ax = 0.0, ay = 0.0, az = 0.0, perx = 1.0, pery = 0.0, hcb = 800.0, h_topo = 1800.0,
}
local Z_FUNIL = 0.22   -- parte de cima do funil que fica dentro da nuvem (igual a do gerar_tornado.py)
local ceu_k = 0.0 -- intensidade do ceu de emergencia (suavizada no desenho)

local function atualizar_visual(pz: number)
    vis.funil = false
    local m = ganchos.tor
    if not (CFG.visual_tornado and tor.ativo and m and m.V.modo == "desenho") then return end
    ler_camera()
    if not cam.ok then return end
    local ax, ay, d = tor.x, tor.y, tor.dist
    if d < 150 then return end -- dentro do vortice: nao da para ver o funil de fora
    vis.ax, vis.ay, vis.az, vis.dist = ax, ay, pz - 1, d
    -- eixo "de lado" (perpendicular a linha camera -> tornado), para o recorte por colunas
    local cx, cy = ax - cam.x, ay - cam.y
    local cl = math.max(math.sqrt(cx * cx + cy * cy), 1)
    vis.perx, vis.pery = cy / cl, -cx / cl
    vis.hcb = m.V.base
    vis.h_topo = vis.hcb / (1 - Z_FUNIL)
    calibrar_camera(ax, ay, pz - 1)
    vis.fa = clamp(1.2 - d / 12000, 0.30, 1.0)
    -- cor acompanha a luz do ceu do jogo: escuro a noite, claro de dia, e um instante
    -- iluminado quando cai um raio
    local h, mi = hora_minuto()
    local hh = h + mi / 60
    local dia = 0.30
    if hh >= 7.5 and hh <= 17.5 then dia = 1.0
    elseif hh >= 5.5 and hh < 7.5 then dia = 0.30 + 0.70 * (hh - 5.5) / 2
    elseif hh > 17.5 and hh <= 19.75 then dia = 1.0 - 0.70 * (hh - 17.5) / 2.25 end
    local k = dia
    if agora - ultimo_relampago < 0.35 then k = math.max(k, 0.95) end
    vis.tr, vis.tg, vis.tb = k, k, k
    vis.funil = true
end

-- ============================================================================
-- O que fica na frente (paredes, casas, arvores): testes de visao do proprio jogo da
-- camera ate o tornado, em colunas. Para cada coluna acha a altura a partir da qual o
-- ceu aparece; o desenho corta o tornado e a nuvem abaixo dessa altura.
-- ============================================================================
local OC_U = { -2600, -1700, -1050, -650, -400, -260, -160, -80, 0, 80, 160, 260, 400, 650, 1050, 1700, 2600 }
local oc = { h = {} :: { number }, prox = 1, ativo = false, testado = false, funciona = false,
    tentar_em = 0.0, tentativas = 0, log_em = 0.0 }
for i = 1, #OC_U do oc.h[i] = 0 end
local atualizar_oclusao: (any) -> ()
do
    local FORMA_SONDA = {
        F("v3,v3,i32,h,i32->i32", function(x1, y1, z1, x2, y2, z2, ped) return x1, y1, z1, x2, y2, z2, 1 + 16 + 256, ped, 7 end),
    }
    local FORMA_RESULTADO = { F("i32,buf,buf,buf,buf,b->i32", id) }
    local b_acerto, b_fim, b_normal, b_ent = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
    local function caminho_livre(x2: number, y2: number, z2: number, ped): boolean?
        -- da camera ate o ponto (no maximo 1,5 km: alem disso o jogo nem tem a colisao carregada)
        local dx, dy, dz = x2 - cam.x, y2 - cam.y, z2 - cam.z
        local L = math.sqrt(dx * dx + dy * dy + dz * dz)
        if L < 1 then return true end
        local k = math.min(1, 1500 / L)
        local ok, h = chamar("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", FORMA_SONDA,
            cam.x, cam.y, cam.z, cam.x + dx * k, cam.y + dy * k, cam.z + dz * k, ped)
        if not ok or type(h) ~= "number" then return nil end
        buffer.fill(b_acerto, 0, 0)
        local ok2, st = chamar("SHAPETEST::GET_SHAPE_TEST_RESULT", FORMA_RESULTADO, h, b_acerto, b_fim, b_normal, b_ent, false)
        if not ok2 or st ~= 2 then return nil end
        return buffer.readu32(b_acerto, 0) == 0
    end
    -- confere se o teste de visao funciona como esperado: um raio curto a frente da camera
    -- nao bate em nada; um raio para baixo bate no chao
    local function testar_sonda(ped): boolean
        local cp = math.cos(cam.rx)
        local fx, fy, fz = -math.sin(cam.rz) * cp, math.cos(cam.rz) * cp, math.sin(cam.rx)
        local curto = caminho_livre(cam.x + fx * 1.5, cam.y + fy * 1.5, cam.z + fz * 1.5, ped)
        local chao = caminho_livre(cam.x, cam.y, cam.z - 300, ped)
        log(string.format("oclusao: teste raio curto livre=%s | raio para o chao livre=%s", tostring(curto), tostring(chao)))
        return curto == true and chao == false
    end
    local function medir_coluna(i: number, ped)
        local u = OC_U[i]
        local qx, qy, z0, topo = vis.ax + vis.perx * u, vis.ay + vis.pery * u, vis.az, vis.h_topo
        local t = caminho_livre(qx, qy, z0 + topo, ped)
        if t == nil then oc.h[i] = 0 return end
        if not t then oc.h[i] = topo + 1 return end           -- coluna toda tapada (teto, parede)
        local b = caminho_livre(qx, qy, z0 + 4, ped)
        if b == nil or b then oc.h[i] = 0 return end         -- nada na frente
        local lo, hi = 4, topo
        for _ = 1, 6 do
            local mid = (lo + hi) / 2
            local r = caminho_livre(qx, qy, z0 + mid, ped)
            if r == nil then break end
            if r then hi = mid else lo = mid end
        end
        oc.h[i] = hi
    end
    function atualizar_oclusao(ped)
        oc.ativo = false
        if not (CFG.ocultar_atras and vis.funil and cam.ok and ped) then return end
        if not oc.testado then
            if agora < oc.tentar_em then return end
            oc.funciona = testar_sonda(ped)
            oc.tentativas += 1
            if oc.funciona or oc.tentativas >= 5 then
                oc.testado = true
                if not oc.funciona then log("oclusao: desligada (o teste de visao do jogo nao respondeu como esperado)") end
            else
                oc.tentar_em = agora + 30
            end
            return
        end
        if not oc.funciona then return end
        for _ = 1, 4 do
            medir_coluna(oc.prox, ped)
            oc.prox = oc.prox % #OC_U + 1
        end
        oc.ativo = true
        if agora >= oc.log_em then
            oc.log_em = agora + 120
            local tapadas = 0
            for i = 1, #OC_U do if oc.h[i] > 4 then tapadas += 1 end end
            log(string.format("oclusao: %d de %d colunas com algo na frente", tapadas, #OC_U))
        end
    end
end

-- ============================================================================
-- Furacao (temporada de junho a novembro)
-- ============================================================================

local function avancar_furacao()
    if not furacao.ativo then return end
    furacao.horas += 1
    if furacao.fase == "chegando" and furacao.horas >= 6 then
        furacao.fase, furacao.horas = "landfall", 0
        avisar(string.format(T("FURACÃO categoria %d tocando terra em Leonida!", "Category %d HURRICANE making landfall in Leonida!"), furacao.categoria), 1, 0.3, 0.3, 20)
    elseif furacao.fase == "landfall" and furacao.horas >= 6 + furacao.categoria then
        furacao.fase, furacao.horas = "indo", 0
        avisar(T("O olho do furacão se afastou. Ainda há chuva forte.", "The hurricane's eye has moved away. Heavy rain continues."), 1, 0.8, 0.3, 15)
    elseif furacao.fase == "indo" and furacao.horas >= 6 then
        furacao.ativo = false
        mar(-1)
        avisar(T("Fim do alerta de furacão.", "Hurricane warning is over."), 0.6, 1, 0.6, 10)
    end
end

local function tempo_do_furacao(): (string, number, number)
    if furacao.fase == "chegando" then
        local f = furacao.horas / 6
        return (if f < 0.35 then "clouds" elseif f < 0.7 then "overcast" else "rain"), 6 + f * 8, 5 + f * 3
    elseif furacao.fase == "landfall" then
        return "hurricane", 14 + furacao.categoria * 3, 12
    end
    local f = furacao.horas / 6
    return (if f < 0.5 then "rain" else "overcast"), 10 - f * 6, 8 - f * 4
end

-- ============================================================================
-- Sobrevivencia (jogador)
-- ============================================================================

local ROUPAS = {
    { nome = T("Leve", "Light"), conforto = 27.0 },
    { nome = T("Média", "Medium"), conforto = 22.0 },
    { nome = T("Pesada", "Heavy"), conforto = 15.0 },
}

local nec = {
    fome = 100.0, sede = 100.0, energia = 100.0, corpo = 36.8,
    roupa = 1, descansando = false,
    mochila = { agua = 2, lanche = 2, energetico = 1, carne = 0, peixe = 0, carne_assada = 0, peixe_assado = 0,
        cru_dia = 0, assado_dia = 0 },
    acc_dano = 0.0, acc_salvar = 0.0, msg_estado = "", parado_desde = 0.0, anim = "",
    anim_ate = 0.0, -- ate quando o pedido da mochila espera o personagem poder animar
    animacao_do_mod = false, -- true enquanto o mod toca uma reacao/animacao no personagem
    anim_graca = 0.0, -- depois da animacao do mod: o jogo ainda mostra o cenario saindo (nao contar de novo)
    relogio_parado = false, -- relogio do jogo parado (jogo em segundo plano/pausado): nada gasta
    relogio_min = -1, relogio_minuto = -1, relogio_real = 0.0,
}

-- vida ao ar livre (acampamento, caca, pesca, binoculo, sujeira): estado lido pelo HUD e
-- pelas necessidades; as funcoes ficam no modulo mais abaixo
local campo: any = {
    txt = "", acao = "", fogo_aqui = false, carro_txt = "", sujeira = 0.0, escuro = 0.0, sono_em = -1e9,
    perto_fogo = false, repouso = false, lavagem_dist = 1e9, lavagem_nome = "", lavagem_dir = "",
    carregador_dist = 1e9, dir_desde = 0.0, dir_feito = false,
    -- substituidas pelo modulo scripts/lib/leonida_ar_livre.luau quando ele carrega
    passo = function(...) end, acao_do_lugar = function(...) end, acampar_ou_dormir = function(...) end,
    pescar = function(...) end, binoculo = function(...) end, banho = function(...) end, limpar = function() end,
    tipo_veiculo = function(_v) return "carro" end, dormiu_acampado = function() return false end,
    erros = 0,
}

local function carregar_necessidades()
    local s = vise.storage.get("necessidades")
    if type(s) == "table" then
        nec.fome = clamp(s.fome or 100, 0, 100)
        nec.sede = clamp(s.sede or 100, 0, 100)
        nec.energia = clamp(s.energia or 100, 0, 100)
        nec.roupa = clamp(math.floor(s.roupa or 1), 1, 3)
        if type(s.mochila) == "table" then
            nec.mochila.agua = s.mochila.agua or 0
            nec.mochila.lanche = s.mochila.lanche or 0
            nec.mochila.energetico = s.mochila.energetico or 0
            for _, k in ipairs({ "carne", "peixe", "carne_assada", "peixe_assado", "cru_dia", "assado_dia" }) do
                local v = s.mochila[k]
                if type(v) == "number" then (nec.mochila :: any)[k] = v end
            end
        end
        if type(s.sujeira) == "number" then campo.sujeira = clamp(s.sujeira, 0, 100) end
    end
end

local function salvar_necessidades()
    vise.storage.set("necessidades", {
        fome = nec.fome, sede = nec.sede, energia = nec.energia, roupa = nec.roupa, mochila = nec.mochila,
        sujeira = campo.sujeira,
    })
end

-- velocidade do passo: um lugar so decide. Com o script leonida_sentidos ligado, e ele que aplica
-- (com o peso de cada personagem); sem ele, o mod aplica direto e devolve ao normal quando passa.
local function por_passo(jog, passo: number)
    nec.passo = passo
    local ok, tem = pcall(vise.exports.has, "leonida.sentidos")
    if ok and tem == true then return end
    if passo < 0.995 and a_pe(jog) then
        ritmo(jog, passo)
        nec.passo_posto = true
    elseif nec.passo_posto then
        nec.passo_posto = false
        nat("PED::_CLEAR_PED_MOVE_RATE_OVERRIDE", "h->", jog)
    end
end

local function atualizar_necessidades(dt: number, jog)
    -- relogio do jogo parado (jogo minimizado, pausado): fome/sede/energia nao caem e nao ferem
    if nec.relogio_parado then return end
    ganchos.rodar("real", "molhar", jog, dt)
    ganchos.rodar("corpo", "passo", jog, dt)
    local real, corpo = ganchos.real, ganchos.corpo
    local _, contra_vento = ganchos.rodar("real", "passo_vento", jog)
    if type(contra_vento) ~= "number" then contra_vento = 1 end
    if not CFG.necessidades then
        por_passo(jog, contra_vento)
        ganchos.rodar("barras", "passo", jog, dt) -- devolve as barras do jogo ao normal
        return
    end
    local vel = velocidade(jog)
    local pe = a_pe(jog)
    local agua = na_agua(jog)
    local casa = abrigado(jog)
    local carro = em_veiculo(jog)
    local esforco = if not pe or carro then 0 elseif vel > 5.5 then 2.2 elseif vel > 2.5 then 1.4 elseif vel > 0.5 then 1.0 else 0.6

    if vel > 0.5 then nec.parado_desde = agora end
    if nec.descansando and vel > 0.5 then
        nec.descansando = false
        avisar(T("Você parou de descansar.", "You stopped resting."), 0.8, 0.8, 0.8, 4)
    end

    local ambiente = met.sensacao
    if casa then ambiente = 23.0 end
    if carro then ambiente = if corpo then corpo.carro_temp else lerp(ambiente, 23.0, 0.7) end
    if agua then ambiente = math.min(ambiente, met.mar - 2) -- a agua rouba calor 25 vezes mais rapido que o ar
    elseif real then ambiente -= real.frio -- roupa molhada, pior com vento
    elseif nivel_chuva() > 0.3 and not casa and not carro then ambiente -= 3 end
    if campo.perto_fogo and ambiente < 27 then ambiente = lerp(ambiente, 27, 0.8) end -- calor da fogueira
    if ganchos.barras then ambiente += 5 * ganchos.barras.sol end -- no sol direto o corpo sente ate 5 graus a mais que na sombra
    local excesso = ambiente - ROUPAS[nec.roupa].conforto
    if excesso > 0 and nec.sede > 25 then excesso *= 0.72 end -- com agua no corpo, o suor segura parte do calor
    local alvo = 36.8 + clamp(excesso / (if excesso < 0 then 9 else 7), -3.5, 3.5) + (esforco - 0.6) * 0.35 + (if corpo then corpo.febre else 0)
    nec.corpo = lerp(nec.corpo, alvo, clamp(dt / 150, 0, 1))

    local fome_rate = 1 / 60 * (0.7 + esforco * 0.4)
    local sede_rate = 1 / 40 * (0.7 + esforco * 0.4)
    if met.sensacao > 28 then sede_rate *= 1.5 end
    if ambiente > 34 then sede_rate *= 1.4 end
    if nec.corpo > 37.8 then sede_rate *= 1.8 end
    local energia_rate = 1 / 90 * (0.6 + esforco * 0.5)
    if nec.corpo > 38.3 or nec.corpo < 35.8 then energia_rate *= 1.5 end
    if corpo then -- sono atrasado, gripe, alcool, comida estragada
        fome_rate *= corpo.fome_k
        sede_rate *= corpo.sede_k
        energia_rate *= corpo.energia_k
    end
    if nec.descansando or inter.ativo or campo.repouso then -- sentado num banco/cadeira (ou na fogueira) descansa
        energia_rate = -(if em_casa_propria() then 1 / 1.0 elseif casa then 1 / 1.5 else 1 / 4)
        fome_rate *= 0.5
        sede_rate *= 0.5
    end
    nec.fome = clamp(nec.fome - fome_rate * dt, 0, 100)
    nec.sede = clamp(nec.sede - sede_rate * dt, 0, 100)
    nec.energia = clamp(nec.energia - energia_rate * dt, 0, 100)

    local passo = 1.0
    local estado = ""
    local direto = ganchos.barras == nil or not CFG.barras_do_jogo -- sem o arquivo das barras, tira folego direto
    if nec.fome < 20 then passo = math.min(passo, 0.95); estado = if nec.fome < 5 then T("Fraco de fome: coma alguma coisa.", "Weak from hunger: eat something.") else T("Com fome.", "Hungry.") end
    if nec.sede < 20 then passo = math.min(passo, 0.92); estado = if nec.sede < 5 then T("Passando mal de sede: beba água.", "Sick from thirst: drink water.") else T("Com muita sede.", "Very thirsty.") end
    if nec.energia < 15 then passo = math.min(passo, 0.88); estado = T("Exausto: descanse ou sente-se um pouco.", "Exhausted: rest or sit down for a while.") end
    if nec.corpo > 38.0 then
        passo = math.min(passo, 0.93)
        estado = T("Calor demais: procure sombra e água.", "Too hot: find shade and water.") -- (da roupa quem fala e leonida_roupas)
        if direto then stamina(jog, -2.0 * dt) end
    elseif nec.corpo < 35.8 then
        passo = math.min(passo, 0.93)
        estado = T("Tremendo de frio: entre em algum lugar.", "Shivering: go inside.")
        tremer("HAND_SHAKE", 0.4)
        if direto then stamina(jog, -1.5 * dt) end
    end
    if direto and (nec.energia < 15 or nec.sede < 10) then stamina(jog, -3.0 * dt) end
    if corpo then
        if corpo.folego > 0 and vel > 2.5 then stamina(jog, -corpo.folego * dt) end
        passo = math.min(passo, corpo.passo_k)
        if estado == "" then estado = corpo.estado end
    end
    por_passo(jog, passo * contra_vento)
    if estado ~= "" and estado ~= nec.msg_estado then ganchos.dica(estado, estado, 420) end -- so quando piora
    nec.msg_estado = estado
    ganchos.rodar("barras", "passo", jog, dt)

    nec.acc_dano += dt
    -- perder vida, nem que seja um ponto, faz o jogo guardar o celular: com ele na mao a dose espera
    if nec.acc_dano >= 10 and select(2, pcall(function() return (vise :: any).gameui.phone.is_open() end)) ~= true then
        nec.acc_dano = 0
        local dano = 0
        if nec.sede <= 0 then dano += 0.03 end
        if nec.fome <= 0 then dano += 0.015 end
        if nec.corpo >= 39.8 or nec.corpo <= 35.0 then dano += 0.03 end
        if dano > 0 then ferir(jog, dano, CFG.morte_por_necessidades) end
    end

    nec.acc_salvar += dt
    if nec.acc_salvar >= 30 then
        nec.acc_salvar = 0
        salvar_necessidades()
    end
end

-- (comer/beber da mochila do mod saiu em 13/12: agora so os lugares e o inventario do jogo)

-- comeu ou bebeu: um recado curto do proprio jogo diz se ja matou a fome ou a sede
function ganchos.provou(tipo: string, e: any)
    ganchos.rodar("barras", "consumiu", tipo)
    if tipo == "alcool" then return end
    local como = ""
    if e.sede and e.sede > 5 and e.sede >= (e.fome or 0) then
        como = if nec.sede >= 70 then T("A sede passou.", "Thirst quenched.") elseif nec.sede >= 35 then T("A sede aliviou.", "Less thirsty.") else T("Ainda está com sede.", "Still thirsty.")
    elseif e.fome and e.fome > 0 then
        como = if nec.fome >= 80 then T("De barriga cheia.", "Full.") elseif nec.fome >= 45 then T("A fome passou.", "No longer hungry.") else T("Ainda está com fome.", "Still hungry.")
    end
    if e.energia and e.energia >= 10 then como = T("O cansaço deu uma trégua.", "The tiredness eased off.") end
    if como ~= "" and not aviso_do_jogo("toast", e.msg, como, 3) then avisar(e.msg .. ". " .. como, 0.6, 0.85, 1, 4) end
end

-- ============================================================================
-- Comer e beber no mundo do jogo: geladeira/cooler, bebedouro, maquinas de bebida,
-- cafe e lanche, comer sentado/em pe, beber no bar... Sao os cenarios do proprio
-- GTA VI (os mesmos do menu do VISE). Quando o personagem usa um deles, a necessidade
-- enche; nos de beber/comer aos poucos, enche de novo a cada 20 s.
-- ============================================================================
local detectar_consumo: (any) -> ()
local codigo_do_cenario: (any) -> number
do
    local LISTA = [[
prop_cooler_grabdrink prop_watercooler prop_vendingmachine_drink prop_vendingmachine_coffee
prop_vendingmachine_snack prop_fridge_grabdrink prop_fridge_grabfood prop_fridge_drink prop_fridge_open
prop_refrigerator_grabdrink prop_drinkingfountain prop_waterfountain prop_water_fountain prop_sink_drink
prop_hottub_sitin_drink prop_hottub_siton_drink
lean_bar_front_drink_drunk lean_bar_onback_dance_drink_rock_med lean_bar_onback_drink lean_bar_onleft_drink
lean_bar_onleft_drink_drunk lean_bar_onright_drink lean_bar_onright_drink_drunk lean_railing_front_drink
lean_railing_front_drink_drunk lean_railing_onback_dance_drink_rock_med lean_railing_onback_drink
lean_railing_onleft_drink lean_railing_onright_drink lean_wall_back_drink lean_wall_back_drink_drunk
lean_wall_back_drink_gangvibe lean_wall_back_eat_handheldfood lean_wall_onleft_drink lean_wall_onright_drink
lite_sit_chair_leanback_joh_makeitrain_near_drink lite_sit_sofa_leanback_joh_makeitrain_near_drink
lite_stand_joh_makeitrain_near_drink_champagne lying_beachchair_drink lying_beachchair_noarmrest_drink
lying_cabanabed_left_drink lying_cabanabed_right_drink sit_armchair_drink sit_armchair_eat_handheldfood_sandwich
sit_armchair_recliner_drink sit_barstool_atbar_drink sit_barstool_atbar_drink_drunk sit_barstool_atbar_drink_fishbowl
sit_barstool_atbar_interested_left_drink sit_barstool_atbar_interested_right_drink sit_barstool_drink
sit_barstool_withback_atbar_drink sit_barstool_withback_atbar_drink_drunk sit_barstool_withback_atbar_drink_fishbowl
sit_barstool_withback_atbar_eat_handheldfood sit_barstool_withback_atbar_interested_left_drink
sit_barstool_withback_atbar_interested_right_drink sit_bench_drink sit_bench_drink_drunk
sit_bench_eat_handheldfood_sandwich sit_bench_noback_drink sit_chair_attable_drink sit_chair_attable_drink_drunk
sit_chair_attable_drink_fishbowl sit_chair_attable_drink_smoke sit_chair_attable_eat_handheldfood
sit_chair_attable_eat_handheldfood_elongated sit_chair_attable_interested_forward_drink
sit_chair_attable_interested_left_drink sit_chair_attable_interested_right_drink sit_chair_drink
sit_chair_drink_cocktailglass_posh sit_chair_drink_cocktailglass_smoke sit_chair_drink_drunk
sit_chair_drink_fastfoodcup_smoke sit_chair_drink_gangvibe sit_chair_drink_smoke sit_chair_eat_handheldfood
sit_chair_slumped_drink sit_curb_drink sit_curb_drink_gangvibe sit_curb_eat_handheldfood
sit_ground_backonwall_drink sit_ground_drink sit_ground_eat_handheldfood sit_ledge_drink sit_ledge_eat_handheldfood
sit_sofa_leftside_drink sit_sofa_middle_drink sit_sofa_rightside_drink sit_steps_drink stand_cheer_drink
stand_dance_latin_drink_low stand_dance_latin_drink_med stand_dance_latin_sexy_drink_low stand_dance_rock_drink_high
stand_dance_rock_drink_low stand_dance_rock_drink_max stand_dance_rock_drink_med stand_drink stand_drink_cellphone
stand_drink_drunk stand_drink_gangvibe stand_eat_handheldfood
swim_atedgeofpool_deepend_front_drink swim_atedgeofpool_deepend_onright_drink
swim_atedgeofpool_shallowend_front_drink swim_atedgeofpool_shallowend_onright_drink
vehicle_exterior_motorcycle_drink_left vehicle_exterior_motorcycle_drink_right
rsp_sit_chair_drink rsp_sit_chair_drink_gangvibe mega_beachchair_lying_drink mega_beachchair_noarms_lying_drink
buddy_lean_counter_onright_drink buddy_lean_railing_front_drink_beer buddy_lean_railing_front_drink_coffee
buddy_sit_barstool_atbar_right_drink buddy_sit_sofa_middle_drink_beer buddy_sit_sofa_middle_drink_coffee
buddy_sit_sofa_rightside_drink_beer buddy_sit_sofa_rightside_drink_coffee
]]
    -- efeito de cada tipo (repete = enche de novo a cada 20 s, ou a cada "cada" segundos, enquanto continua no cenario)
    local EFEITO = {
        agua = { sede = 50, msg = T("Bebeu água", "Drank water"), r = 0.5, g = 0.8, b = 1 },
        refri = { sede = 35, energia = 3, msg = T("Tomou um refrigerante", "Had a soda"), r = 0.5, g = 0.8, b = 1 },
        cafe = { sede = 12, energia = 22, msg = T("Tomou um café", "Had a coffee"), r = 0.85, g = 0.7, b = 0.5 },
        lanche = { fome = 28, sede = -3, msg = T("Comeu um lanche", "Ate a snack"), r = 1, g = 0.85, b = 0.5 },
        comida = { fome = 20, msg = T("Comendo", "Eating"), r = 1, g = 0.85, b = 0.5, repete = true },
        bebida = { sede = 14, msg = T("Bebendo", "Drinking"), r = 0.5, g = 0.8, b = 1, repete = true },
        alcool = { sede = 7, energia = -2, msg = T("Bebendo (álcool)", "Drinking (alcohol)"), r = 0.9, g = 0.7, b = 1, repete = true, cada = 60 },
    }
    local function tipo_de(nome: string): string?
        if nome == "prop_vendingmachine_drink" then return "refri" end
        if nome == "prop_vendingmachine_coffee" or string.find(nome, "_coffee", 1, true) then return "cafe" end
        if nome == "prop_vendingmachine_snack" then return "lanche" end
        if string.find(nome, "fridge", 1, true) or string.find(nome, "refrigerator", 1, true)
            or string.find(nome, "cooler", 1, true) or string.find(nome, "fountain", 1, true)
            or nome == "prop_sink_drink" then
            return if string.find(nome, "food", 1, true) then "comida" else "agua"
        end
        if string.find(nome, "eat_", 1, true) then return "comida" end
        if string.find(nome, "drunk", 1, true) or string.find(nome, "champagne", 1, true)
            or string.find(nome, "cocktail", 1, true) or string.find(nome, "fishbowl", 1, true)
            or string.find(nome, "_beer", 1, true) then
            return "alcool"
        end
        if string.find(nome, "drink", 1, true) then return "bebida" end
        return nil
    end
    local MAPA: { [number]: { nome: string, tipo: string } } = {}
    local ORDEM: { { nome: string, tipo: string, hash: number } } = {}
    for nome in string.gmatch(LISTA, "%S+") do
        local t = tipo_de(nome)
        if t then
            local hsh = vise.joaat(nome) % 4294967296
            MAPA[hsh] = { nome = nome, tipo = t }
            table.insert(ORDEM, { nome = nome, tipo = t, hash = hsh })
        end
    end
    -- os outros 641 cenarios da tabela do proprio jogo (742 no total, conferidos pelo codigo):
    -- bancos, cadeiras, encostar, dancar... nao sao de comer/beber, entao sao ignorados
    local NADA: { [number]: boolean } = {}
    for hx in string.gmatch((BASE.cenarios_nada or ""), "%x+") do
        NADA[tonumber(hx, 16) :: number] = true
    end
    -- (a geladeira do jogo nao e um cenario: o que sai dela conta como item, em mundo.itens_do_jogo. Os codigos
    -- 0x21E44859 e 0xCA48D531, tidos por ela ate 24/12, sao encostar na parede com e sem o celular)
    local F_TIPO = { F("h->u32", id) }
    local F_USANDO = { F("h,u32->b", id) }
    local cons = { atual = "", prox = 0.0, visto = {} :: { [number]: boolean }, varrer_i = 1, codigo = 0 }
    -- 1) pergunta ao jogo o tipo do cenario em uso; 2) se o codigo nao for conhecido,
    -- pergunta cenario por cenario (25 por passo, para nao pesar) e aprende o codigo
    local function qual_cenario(jog): (string?, string?, number)
        local ok, hv = chamar("TASK::_GET_SCENARIO_TYPE_OF_POINT_PED_IS_USING", F_TIPO, jog)
        local hn = if ok and type(hv) == "number" then hv % 4294967296 else 0
        if hn ~= 0 then
            -- o jogo informa o codigo do nome do cenario (conferido: stand_ill -> 0xCEAEE720)
            local c = MAPA[hn]
            if c then return c.nome, c.tipo, hn end
            if ganchos.corpo and hn ~= cons.visto_corpo then -- ex.: passar protetor solar na praia
                cons.visto_corpo = hn
                ganchos.rodar("corpo", "cenario", hn)
            end
            if NADA[hn] then return nil, nil, 0 end
            return nil, nil, hn -- desconhecido: quem chamou registra
        end
        cons.codigo = hn
        if cons.varrer_i > #ORDEM then
            return nil, nil, 0
        end
        local fim = math.min(cons.varrer_i + 24, #ORDEM)
        for k = cons.varrer_i, fim do
            local c = ORDEM[k]
            local ok2, r = chamar("PED::IS_PED_USING_SCENARIO_HASH", F_USANDO, jog, c.hash)
            if not ok2 then cons.varrer_i = #ORDEM + 1; return nil, nil, 0 end
            if r == true then
                cons.varrer_i = #ORDEM + 1
                return c.nome, c.tipo, 0
            end
        end
        cons.varrer_i = fim + 1
        return nil, nil, 0
    end
    function codigo_do_cenario(jog): number
        local ok, hv = chamar("TASK::_GET_SCENARIO_TYPE_OF_POINT_PED_IS_USING", F_TIPO, jog)
        return if ok and type(hv) == "number" then hv % 4294967296 else 0
    end
    local function aplicar(tipo: string, primeira: boolean)
        if (EFEITO :: any)[tipo] == nil then return end
        local e: any = EFEITO[tipo]
        if e.sede then nec.sede = clamp(nec.sede + e.sede, 0, 100) end
        if e.fome then nec.fome = clamp(nec.fome + e.fome, 0, 100) end
        if e.energia then nec.energia = clamp(nec.energia + e.energia, 0, 100) end
        if e.sede and e.sede > 0 then nec.corpo -= 0.1 end
        ganchos.rodar("corpo", "consumiu", tipo)
        if primeira or not e.repete then ganchos.provou(tipo, e) else ganchos.rodar("barras", "consumiu", tipo) end
        salvar_necessidades()
    end
    function detectar_consumo(jog)
        if not CFG.necessidades or nec.animacao_do_mod or nec.descansando or agora < nec.anim_graca then
            cons.atual, cons.varrer_i = "", 1
            return
        end
        local sabe, usando = em_cenario(jog)
        if not (sabe and usando) then
            cons.atual, cons.varrer_i = "", 1
            cons.visto_corpo = 0
            return
        end
        local nome, tipo, desconhecido = qual_cenario(jog)
        if not (nome and tipo) then
            -- interacao do jogo sem nome (fora da tabela de cenarios): sem efeito, so registra
            if desconhecido ~= 0 and not cons.visto[desconhecido] then
                cons.visto[desconhecido] = true
                log(string.format("interacao do jogo sem nome 0x%08X: sem efeito (mande o log para incluir)", desconhecido))
            end
            return
        end
        if agora - (ganchos.comeu_em or -1e9) < 15 then return end -- a lata ou o lanche ja contou como item do jogo
        local e: any = (EFEITO :: any)[tipo]
        if cons.atual ~= nome then
            cons.atual = nome
            cons.prox = agora + (e.cada or 20)
            log("consumo no jogo: " .. nome .. " (" .. tipo .. ")")
            aplicar(tipo, true)
        elseif e.repete and agora >= cons.prox then
            cons.prox = agora + (e.cada or 20)
            aplicar(tipo, false)
        end
    end
end

-- ============================================================================
-- Reacoes do corpo: protagonista e NPCs, com cenarios do proprio GTA VI
-- (stand_exhausted, stand_armscrossed, stand_ill, stand_stretch_arms, stand_drink...)
-- ============================================================================

local atualizar_reacoes_jogador, atualizar_reacoes_npcs
do
local function cenario(p, nome: string, ms: number, entrar: boolean?): boolean
    if ms < 0 then ms = 3600000 end -- -1 no jogo vira o tempo padrao (levanta sozinho): sem fim = 1 h
    local ok = chamar("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", FORMAS.cenario, p, vise.joaat(nome), ms, entrar)
    return ok
end

local function largar(p)
    local ok = chamar("TASK::CLEAR_PED_TASKS", FORMAS.largar_tarefa, p)
    if not ok then nat("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", p, false, false) end
end

local reacao = { ativa = false, inicio = 0.0, ate = 0.0, prox = 45.0, descanso = false }

local function jogador_mexendo(): boolean
    local mov = false
    pcall(function()
        local lx, ly = vise.input.pad_axis("LX"), vise.input.pad_axis("LY")
        mov = math.abs(lx) > 0.4 or math.abs(ly) > 0.4
            or vise.input.is_down("W") or vise.input.is_down("A") or vise.input.is_down("S") or vise.input.is_down("D")
    end)
    return mov
end

-- o jogador quer fazer outra coisa que a cena nao deixa: celular (seta para cima), mirar, atirar, pular, entrar no carro...
local QUER_T, QUER_B = { "UP", "LMB", "RMB", "SPACE", "F", "R", "TAB" }, { "DPAD_UP", "LT", "RT", "A", "B", "X", "Y", "LB" }
local function quer_agir(): boolean
    local quer = false
    pcall(function()
        for _, k in ipairs(QUER_T) do quer = quer or vise.input.is_down(k) == true end
        for _, b in ipairs(QUER_B) do quer = quer or vise.input.pad_is_down(b) == true end
    end)
    return quer
end
-- sai da cena; ja = sem a animacao de saida (3 s), para o que ele apertou valer na hora (medido no jogo: celular aberto em 0,4 s)
local function sair_da_cena(jog, ja: boolean)
    if ja then nat("PED::SET_PED_SHOULD_PLAY_IMMEDIATE_SCENARIO_EXIT", "h->", jog) end
    largar(jog)
end

local function reagir(jog, nome: string, seg: number, msg: string?, entrar: boolean?): boolean
    if cenario(jog, nome, math.floor(seg * 1000), entrar) then
        -- +1 s: o proprio jogo encerra o cenario no tempo; o mod so forca a saida se ele ficar preso
        reacao.ativa, reacao.inicio, reacao.ate = true, agora, agora + seg + 1.0
        nec.animacao_do_mod = true
        reacao.diag_nome, reacao.diag_em = nome, agora + 1.5
        reacao.falou = reacao.falou or {}
        if msg and agora - (reacao.falou[msg] or -1e9) > 420 then
            reacao.falou[msg] = agora
            ganchos.dica(msg, msg, 420, 5)
        end
        return true
    end
    return false
end

local function pode_reagir(jog, da_mochila: boolean?): boolean
    if inter.ativo or not a_pe(jog) or em_veiculo(jog) or na_agua(jog) then return false end
    if velocidade(jog) > 2.0 or quer_agir() or jogador_mexendo() then return false end
    -- celular na mao (na tela inicial ou num app): comecar uma cena faz o jogo guardar o celular
    if select(2, pcall(function() return (vise :: any).gameui.phone.is_open() end)) == true then return false end
    local sabe, usando = em_cenario(jog)
    -- ja esta usando algo do jogo: nao interrompe (a mochila pode trocar uma animacao do proprio mod)
    local do_mod = da_mochila == true and (reacao.ativa or agora < nec.anim_graca)
    if sabe and usando and not do_mod then return false end
    local ok_i, com_item = nat("TASK::IS_PED_RUNNING_TASK_ITEM_INTERACTION", "h,b->b", jog, false) -- lata, lanche, cafe na mao
    if ok_i and com_item == true and not do_mod then return false end
    if tor.ativo and tor.dist < 1500 then return false end
    local ok, atirando = nat("PED::IS_PED_SHOOTING", "h->b", jog)
    if ok and atirando == true then return false end
    return true
end

-- espirro, enjoo...: so com o personagem parado e livre (nunca interrompe nada do jogo)
function ganchos.reagir(jog, nome: string, seg: number, msg: string?): boolean
    if not CFG.reacoes or ganchos.missao or reacao.ativa or nec.descansando or not pode_reagir(jog) then return false end
    return reagir(jog, nome, seg, msg)
end

function atualizar_reacoes_jogador(jog, h: number)
    if not CFG.reacoes then return end
    -- descansar: senta no chao enquanto descansa
    if nec.descansando and not reacao.descanso and pode_reagir(jog) then
        if cenario(jog, "sit_ground_exhausted", -1) then reacao.descanso, reacao.inicio = true, agora end
    elseif reacao.descanso then
        local agir = agora - reacao.inicio > 1 and quer_agir()
        if agir or not nec.descansando or (agora - reacao.inicio > 1.5 and jogador_mexendo()) then
            sair_da_cena(jog, agir)
            nec.descansando, reacao.descanso = false, false
        end
    end
    if reacao.descanso then return end
    -- comer / beber da mochila: na hora, sem a animacao de entrada (o item ja aparece na mao),
    -- e passa na frente de uma reacao do corpo. Se nao der para animar agora (correndo, carro,
    -- sentado), espera ate 3 s; depois desiste da animacao (o item ja contou).
    if nec.anim ~= "" then
        if agora > nec.anim_ate then
            nec.anim = ""
        elseif pode_reagir(jog, true) then
            local nome = nec.anim
            nec.anim = ""
            reagir(jog, nome, 6, nil, false)
            return
        end
    end
    -- reacao em andamento: termina no tempo ou quando voce mexe o personagem
    if reacao.ativa and reacao.diag_nome and agora >= (reacao.diag_em or 0) then
        -- registra uma vez o codigo que o jogo usa para este cenario (ajuda a reconhecer outros)
        local nm = reacao.diag_nome
        reacao.diag_nome = nil
        if not reacao.diag_feitos then reacao.diag_feitos = {} end
        if not reacao.diag_feitos[nm] then
            reacao.diag_feitos[nm] = true
            log(string.format("diagnostico: cenario %s -> codigo do jogo 0x%08X (nome 0x%08X)", nm,
                codigo_do_cenario(jog), vise.joaat(nm) % 4294967296))
        end
    end
    if reacao.ativa then
        local agir = quer_agir()
        local mexeu = agir or (agora - reacao.inicio > (if reacao.gesto then 0.05 else 1.0) and jogador_mexendo())
        if reacao.gesto then -- gesto curto (vento no rosto, suor, susto): para no instante em que voce mexe o personagem
            if agora >= reacao.ate or mexeu or not a_pe(jog) then
                if agora < reacao.ate then ganchos.Em.parar_gesto(jog, reacao.gesto[1], reacao.gesto[2]) end
                reacao.ativa, reacao.gesto, nec.animacao_do_mod = false, nil, false
            end
            return
        end
        if agora >= reacao.ate or mexeu then
            -- so tira do cenario se ele ainda estiver nele (o jogo ja encerra no tempo certo)
            local sabe, usando = em_cenario(jog)
            if mexeu or not sabe or usando then sair_da_cena(jog, agir) end
            reacao.ativa = false
            nec.animacao_do_mod = false
            nec.anim_graca = agora + 6 -- a saida do cenario nao conta como "bebeu no jogo"
            reacao.prox = agora + 60 + aleatorio() * 60
        end
        return
    end
    if jogador_mexendo() or velocidade(jog) > 0.4 then reacao.mexeu_em = agora end
    local q = ganchos.quer_gesto -- pedido do leonida_reacoes: o corpo dele responde ao tempo e aos sustos, so parado e livre
    if q then
        if agora > q.ate then ganchos.quer_gesto = nil
        elseif agora - (reacao.mexeu_em or 0) > q.quieto and not ganchos.missao and pode_reagir(jog) then
            ganchos.quer_gesto = nil
            local dur = ganchos.Em.gesto(jog, q.nome)
            if dur then
                reacao.ativa, reacao.inicio, reacao.ate = true, agora, agora + dur
                reacao.gesto = { ganchos.Em.ultimo_pacote, ganchos.Em.ultimo_clipe }
                nec.animacao_do_mod = true
                return
            end
        end
    end
    if agora < reacao.prox then return end
    reacao.prox = agora + 15
    if not CFG.necessidades or ganchos.missao then return end -- modo sobrevivencia desligado ou em missao: sem reacoes de fome, sede, calor...
    if not pode_reagir(jog) then return end
    if nec.corpo >= 38.2 then
        reagir(jog, "stand_exhausted", 6, nil) -- o recado do corpo ja veio pela dica do jogo
    elseif nec.corpo <= 35.9 then
        reagir(jog, "stand_armscrossed", 7, nil)
    elseif nec.sede < 15 then
        reagir(jog, "stand_ill", 5, nil)
    elseif nec.fome < 15 then
        reagir(jog, "stand_ill", 5, nil)
    elseif nec.energia < 12 then
        reagir(jog, "sit_ground_exhausted", 8, nil)
    elseif nec.energia < 30 and chance(0.5) then
        reagir(jog, "stand_stretch_arms", 4, nil) -- bocejo e espreguicada
    elseif met.sensacao > 35 and h >= 11 and h <= 16 and chance(0.25) then
        reagir(jog, "stand_exhausted", 4, nil)
    end
end

-- NPCs: reagem ao sol forte, ao frio, a hora das refeicoes e a madrugada
local npc_r = { prox = 20.0, ativos = {} :: { { h: string, ate: number } }, usados = {} :: { [string]: number }, n_usados = 0 }

local function ped_perto(): string?
    local ang = aleatorio() * 6.2832
    local d = 6 + aleatorio() * 16
    local out = buffer.create(16)
    local ok, achou = chamar("PED::GET_CLOSEST_PED", FORMAS.closest, pos.x + math.cos(ang) * d, pos.y + math.sin(ang) * d, pos.z, 8.0, out)
    if not ok or achou ~= true then return nil end
    local h = buffer.readstring(out, 0, 16)
    if vise.native.handle_valid(h) then return h end
    return nil
end

function atualizar_reacoes_npcs(jog, h: number)
    if not CFG.reacoes_npcs or vise.exports.has("leonida.moradores") then return end -- o script dos moradores cuida disso melhor
    for i = #npc_r.ativos, 1, -1 do
        local r = npc_r.ativos[i]
        if agora >= r.ate then
            if existe(r.h) then largar(r.h) end -- volta a andar normalmente
            table.remove(npc_r.ativos, i)
        end
    end
    if agora < npc_r.prox or #npc_r.ativos >= 3 then return end
    npc_r.prox = agora + 5 + aleatorio() * 5
    local t = met.tempo
    if tor.ativo or t == "thunder" or t == "hail" or t == "hurricane" then return end
    local opcoes: { string } = {}
    if (t == "rain" or t == "drizzle") and nivel_chuva() > 0.15 then
        opcoes = { "stand_armscrossed", "stand_armscrossed", "stand_wait" } -- molhados e com frio, esperando passar
    elseif met.sensacao >= 34 and h >= 10 and h <= 17 then
        opcoes = { "stand_exhausted", "stand_drink", "stand_drink", "stand_applysuntanlotion" }
    elseif met.temp <= 14 then
        opcoes = { "stand_armscrossed" }
    elseif (h >= 11 and h <= 13) or (h >= 18 and h <= 20) then
        opcoes = { "stand_eat_handheldfood", "stand_drink" }
    elseif h >= 23 or h <= 4 then
        opcoes = { "stand_stretch_arms", "stand_exhausted" }
    end
    if #opcoes == 0 or not chance(0.6) then return end
    local alvo = ped_perto()
    if not alvo or alvo == jog then return end
    if (npc_r.usados[alvo] or -1e9) > agora - 300 then return end
    local okh, humano = chamar("PED::IS_PED_HUMAN", FORMAS.humano, alvo)
    if okh and humano ~= true then return end
    if em_veiculo(alvo) then return end
    local nome = opcoes[math.floor(aleatorio() * #opcoes) + 1]
    local seg = 8 + aleatorio() * 10
    if cenario(alvo, nome, math.floor(seg * 1000)) then
        npc_r.usados[alvo] = agora
        npc_r.n_usados += 1
        if npc_r.n_usados > 300 then npc_r.usados = {}; npc_r.n_usados = 0 end
        table.insert(npc_r.ativos, { h = alvo, ate = agora + seg })
    end
end

-- ============================================================================
-- Diretor de clima
-- ============================================================================

end

local diretor = { ultima_hora = -1, ultimo_dia_furacao = -1, panorama_dia = -1, pular_escolha = false, devolvido = false }

local function hora_do_diretor(h: number, px: number, py: number)
    -- com a previsao carregada o ceu segue o roteiro do dia (o mesmo que o app Tempo mostra)
    if ganchos.rodar("prev", "hora", h) then
        ganchos.rodar("prev", "vigiar")
        return
    end
    -- panorama do dia as 7h (como o "outlook" do servico meteorologico)
    if h == 7 and diretor.panorama_dia ~= cal.ano_dia then
        diretor.panorama_dia = cal.ano_dia
        if met.dia_severo then
            avisar(string.format(T("Panorama do dia: risco de tempo severo à tarde (cisalhamento %.0f m/s).", "Today's outlook: severe weather risk this afternoon (shear %.0f m/s)."), met.shear_base), 1, 0.75, 0.3, 15)
        end
    end

    if CFG.furacoes and not furacao.ativo and diretor.ultimo_dia_furacao ~= cal.ano_dia then
        diretor.ultimo_dia_furacao = cal.ano_dia
        -- chance do mes ajustada pela temperatura do mar de hoje (mar mais quente = mais furacoes)
        local f_hoje = clamp((met.mar - 26.5) / 2.5, 0, 1.6)
        local f_normal = math.max(clamp((met.mar_normal - 26.5) / 2.5, 0, 1.6), 0.2)
        if chance(NORMAIS[cal.mes].furacao * CFG.chance_furacao * f_hoje / f_normal) then
            furacao.ativo, furacao.fase, furacao.horas = true, "chegando", 0
            local r = aleatorio()
            if met.mar >= 30 then r = math.min(0.999, r + (met.mar - 29.5) * 0.12) end -- agua mais quente, furacao mais forte
            furacao.categoria = if r < 0.40 then 1 elseif r < 0.70 then 2 elseif r < 0.88 then 3 elseif r < 0.97 then 4 else 5
            avisar(string.format(T("ALERTA DE FURACÃO: categoria %d deve chegar em ~6 horas. Prepare-se!", "HURRICANE WARNING: category %d expected in ~6 hours. Get ready!"), furacao.categoria), 1, 0.35, 0.2, 20)
        end
    end

    if furacao.ativo then
        avancar_furacao()
        if furacao.ativo then
            local t, vento, beau = tempo_do_furacao()
            if not sc.ativa then aplicar_tempo(t, 90) end
            definir_vento(vento)
            mar(beau)
        end
    elseif not sc.ativa then
        if diretor.pular_escolha then
            diretor.pular_escolha = false
        else
            aplicar_tempo(escolher_tempo(h), 120) -- cada degrau do ceu leva 2 min (nuvens fechando aos poucos)
        end
        -- brisa do mar a tarde (Miami: ~15-25 km/h), calmaria de madrugada (~5-12 km/h)
        local tarde = h >= 10 and h <= 18
        local v = if met.tempo == "thunder" then 9 elseif met.tempo == "rain" then 6 elseif met.frente_fria > 0 then 6
            elseif tarde then 3.8 + aleatorio() * 2.8 else 1.4 + aleatorio() * 1.8
        definir_vento(v)
    end

    -- vigilancia de tornado: ambiente capaz de supercelulas tornadicas
    local vig = met.scp > 1 and met.stp > 0.5 and met.cape > 500
    if vig and not met.vigilancia_tornado then
        avisar(T("VIGILÂNCIA DE TORNADO: as tempestades das próximas horas podem formar tornados. Fique atento e saiba onde se abrigar.", "TORNADO WATCH: storms over the next few hours could produce tornadoes. Stay alert and know where to take shelter."), 1, 0.75, 0.2, 15)
    end
    met.vigilancia_tornado = vig
end

-- ============================================================================
-- NPCs reagindo ao clima
-- ============================================================================

-- dia da semana do jogo (0 = domingo): fim de semana tem mais gente na rua e a noite
local dia_semana = -1
local F_DIA_SEMANA = { F("->i32", id) }
local function ler_dia_semana()
    local ok, d = chamar("CLOCK::GET_CLOCK_DAY_OF_WEEK", F_DIA_SEMANA)
    if ok and type(d) == "number" and d >= 0 and d <= 6 then dia_semana = d end
end
local dens_cache = { 1.0, 1.0, 1.0, 1.0 }

local function calcular_densidade(h: number)
    -- gente andando e transito por hora (como uma cidade da Florida): madrugada vazia,
    -- picos de manha e no fim da tarde; fim de semana com vida noturna e manha mais calma
    local PE = { [0] = 0.35, 0.28, 0.22, 0.18, 0.18, 0.25, 0.40, 0.65, 0.85, 0.80, 0.80, 0.85, 0.90, 0.90, 0.85, 0.85,
        0.90, 1.00, 1.00, 0.95, 0.85, 0.70, 0.55, 0.45 }
    local CARRO = { [0] = 0.40, 0.30, 0.25, 0.22, 0.25, 0.40, 0.70, 1.00, 1.00, 0.85, 0.80, 0.85, 0.90, 0.85, 0.85, 0.90,
        1.00, 1.00, 0.95, 0.85, 0.70, 0.60, 0.55, 0.45 }
    local hh = clamp(math.floor(h), 0, 23)
    local fds = dia_semana == 0 or dia_semana == 6
    local g, a, c, v = 1.0, PE[hh], 1.0, CARRO[hh]
    if fds and (hh >= 21 or hh <= 3) then a = math.min(1, a + 0.25) end -- noite de sabado e domingo
    if fds and hh >= 6 and hh <= 9 then v *= 0.75 end                    -- sem rush no fim de semana
    if hh >= 1 and hh <= 5 then c = 0.5 end                              -- quase ninguem sentado na rua
    local t = met.tempo
    if t == "drizzle" then a *= 0.75 end
    if t == "rain" then a *= 0.55; c *= 0.8; v *= 0.85 end
    if t == "thunder" then g = 0.6; a *= 0.35; c *= 0.6; v *= 0.6 end
    if t == "hail" then g = 0.4; a *= 0.1; c *= 0.3; v *= 0.4 end
    if t == "hurricane" then g = 0; a = 0; c = 0; v = 0.03 end -- quanto a cidade esvazia antes e depois: leonida_realismo
    if t == "fog" then a *= 0.85; v *= 0.8 end
    if met.sensacao < 10 then a *= 0.8 end -- frio de verdade: pouca gente anda a toa
    local mv = if ganchos.prev and ganchos.prev.movimento then ganchos.prev.movimento() else 1 -- alta temporada no inverno, setembro vazio
    a *= mv; v *= mv
    if agora >= (dens_cache.prox_festa or 0) then
        dens_cache.prox_festa = agora + 5
        local okf, fe = pcall(vise.exports.call, "leonida.festas") -- Natal, Ano-Novo, 4 de julho...
        dens_cache.festa = if okf and type(fe) == "table" then fe else nil
        local oke, ec = pcall(vise.exports.call, "leonida.economia") -- dia de pagamento, liquidacao, vespera de furacao
        dens_cache.lojas = if oke and type(ec) == "table" then tonumber(ec.compras) else nil
    end
    local fe = dens_cache.festa
    if fe and type(fe.pe) == "number" and type(fe.carro) == "number" then a *= fe.pe; c *= fe.pe; v *= fe.carro end
    if dens_cache.lojas and hh >= 9 and hh <= 21 then local k = clamp(0.92 + 0.08 * dens_cache.lojas, 0.9, 1.12); a *= k; v *= k end
    if met.sensacao > 36 and h >= 11 and h <= 16 then a *= 0.75 end
    if tor.ativo and tor.dist < 3000 then g = 0.3; a = 0.1; v = 0.2 end
    dens_cache[1], dens_cache[2], dens_cache[3], dens_cache[4] = g, math.min(a, 1.35), math.min(c, 1.35), math.min(v, 1.2)
    ganchos.rodar("real", "densidade", dens_cache) -- vespera e depois do furacao
end

-- ============================================================================
-- HUD
-- ============================================================================

-- ============================================================================
-- Lojas de verdade do mapa: a mochila so enche comprando num lugar real.
-- Posicoes e nomes do proprio jogo (dados do ViceNet: "GTA VI runtime data dump",
-- Copyright (c) 2026 the ViceNet contributors, licenca MIT). 405 lugares:
-- mercados/247/postos, cafes, restaurantes, lojas de bebidas, bares e as casas do jogo.
-- ============================================================================
local loja = { ok = false, nome = "", tipo = "", dist = 1e9, txt = "", posto_dist = 1e9, posto_nome = "", posto_dir = "" }
local atualizar_loja: (number, number) -> ()
do
    local DADOS = BASE.lugares or ""
    local LUGARES: { any } = {}
    for linha in string.gmatch(DADOS, "[^\n]+") do
        local t, x, y, n = string.match(linha, "^(%a+)|([%-%d%.]+)|([%-%d%.]+)|(.*)$")
        if t and x and y then table.insert(LUGARES, { t, tonumber(x), tonumber(y), n }) end
    end
    -- o que cada tipo de lugar vende (agua, lanche, energetico)
    local VENDE: { [string]: { number } } = {
        casa = { 3, 3, 2 }, posto = { 3, 3, 2 }, mercado = { 3, 3, 2 }, cafe = { 3, 3, 2 },
        comida = { 3, 3, 0 }, bebidas = { 3, 0, 2 }, bar = { 3, 0, 0 },
    }
    local NOME_TIPO = if INGLES then { casa = "house", posto = "gas station", mercado = "market", cafe = "caf\u{00E9}",
        comida = "restaurant", bebidas = "liquor store", bar = "bar" }
        else { casa = "casa", posto = "posto", mercado = "mercado", cafe = "caf\u{00E9}", comida = "restaurante",
        bebidas = "loja de bebidas", bar = "bar" }
    local RAIO = 45 -- metros da porta
    function atualizar_loja(px: number, py: number)
        local melhor, md = nil, 1e18
        local posto, mp = nil, 1e18
        for i = 1, #LUGARES do
            local l = LUGARES[i]
            local dx, dy = l[2] - px, l[3] - py
            local d = dx * dx + dy * dy
            if d < md then md, melhor = d, l end
            if l[1] == "posto" and d < mp then mp, posto = d, l end
        end
        if posto then
            loja.posto_dist, loja.posto_nome = math.sqrt(mp), posto[4]
            loja.posto_dir = direcao_cardinal(posto[2] - px, posto[3] - py)
        end
        if not melhor then loja.ok = false; loja.txt = ""; return end
        loja.dist = math.sqrt(md)
        loja.nome, loja.tipo = melhor[4], melhor[1]
        loja.ok = loja.dist <= RAIO
        if loja.ok then
            loja.txt = T("Aqui: ", "Here: ") .. L(loja.nome) .. "  (" .. NOME_TIPO[loja.tipo] .. ")"
        elseif loja.dist < 5000 then
            local dist_txt = if loja.dist < 1000 then string.format("%.0f m", loja.dist)
                else string.format("%.1f km", loja.dist / 1000)
            loja.txt = string.format(T("Loja mais perto: %s, %s ao %s", "Nearest shop: %s, %s to the %s"), L(loja.nome), dist_txt,
                direcao_cardinal(melhor[2] - px, melhor[3] - py))
        else
            loja.txt = ""
        end
    end
end

-- ============================================================================
-- GPS: rua (codigo que o proprio jogo informa) e bairro (ponto de referencia mais perto).
-- Nomes do jogo, dados do ViceNet (MIT): 2.206 ruas, 35 bairros com 433 pontos.
-- ============================================================================
local gps = { rua = "", bairro = "", txt = "" }
local atualizar_gps: (number, number, number) -> ()
do
    local RUAS: { [number]: string } = {}
    for hx, nome in string.gmatch((BASE.ruas or ""), "(%x+) ([^\n]+)") do
        RUAS[tonumber(hx, 16) :: number] = nome
    end
    local B = BASE.bairros or ""
    local NOMES_B: { string } = {}
    local primeira = string.match(B, "^\n?([^\n]+)") or ""
    for nome in string.gmatch(primeira, "[^|]+") do table.insert(NOMES_B, nome) end
    local PONTOS: { any } = {}
    for i, x, y in string.gmatch(B, "\n(%d+) ([%-%d]+) ([%-%d]+)") do
        table.insert(PONTOS, { tonumber(i), tonumber(x), tonumber(y) })
    end
    local F_RUA = { F("v3,buf,buf->", function(x, y, z, b1, b2) return x, y, z, b1, b2 end) }
    local b_rua, b_cruz = buffer.create(16), buffer.create(16)
    function atualizar_gps(px: number, py: number, pz: number)
        if not CFG.gps then gps.txt = ""; return end
        buffer.fill(b_rua, 0, 0)
        local ok = chamar("PATH::GET_STREET_NAME_AT_COORD", F_RUA, px, py, pz, b_rua, b_cruz)
        if ok then
            gps.rua = RUAS[buffer.readu32(b_rua, 0)] or ""
        end
        local melhor, md = nil, 1e18
        for k = 1, #PONTOS do
            local p = PONTOS[k]
            local dx, dy = p[2] - px, p[3] - py
            local d = dx * dx + dy * dy
            if d < md then md, melhor = d, p end
        end
        gps.bairro = if melhor and md < 2500 * 2500 then (NOMES_B[melhor[1]] or "") else ""
        if gps.rua ~= "" and gps.bairro ~= "" then gps.txt = L(gps.rua) .. "  \u{00B7}  " .. L(gps.bairro)
        else gps.txt = L(if gps.rua ~= "" then gps.rua else gps.bairro) end
    end
end

-- ============================================================================
-- Combustivel: cada carro tem seu tanque; gasta andando (mais em alta velocidade) e
-- um pouco parado ligado. Abastece parado num posto de verdade. Vazio = motor morre.
-- ============================================================================
local comb = { no_carro = false, nivel = 0.0, abastecendo = false, eletrico = false, chave = nil :: string? }
local atualizar_combustivel: (any, number) -> ()
do
    local tanques: { [string]: number } = {}
    local n_tanques = 0
    local avisou_baixo: { [string]: boolean } = {}
    local avisou_vazio: { [string]: boolean } = {}
    local prox_tanque = 0.0
    local POR_METRO = 100 / 40000 -- tanque cheio rende ~40 km
    local motor_cortado = false
    local enchendo = false
    local prox_aviso_posto = 0.0
    vise.events.on("leonida:galao", function() -- o guincho trouxe um galao de gasolina
        if comb.chave and (tanques[comb.chave] or 0) < 25 then tanques[comb.chave] = 25 end
    end)
    function atualizar_combustivel(jog, dt: number)
        comb.no_carro, comb.abastecendo = false, false
        if not CFG.combustivel or not em_veiculo(jog) then return end
        local v = veiculo_do(jog)
        if not v then return end
        local chave = tostring(v)
        -- bicicleta, barco, helicoptero, aviao, trem, cadeira de rodas...: fora deste sistema
        local tipo = campo.tipo_veiculo(v)
        if tipo ~= "carro" and tipo ~= "eletrico" then return end
        local eletrico = tipo == "eletrico"
        comb.eletrico, comb.chave = eletrico, chave
        local nivel = tanques[chave]
        if nivel == nil then
            nivel = 30 + aleatorio() * 60 -- carros por ai tem tanques em niveis diferentes
            n_tanques += 1
            if n_tanques > 200 then tanques = {}; n_tanques = 0 end
        end
        local vel = velocidade(v)
        local gasto = vel * dt * POR_METRO * (if vel > 40 then 1.5 elseif vel > 25 then 1.15 else 1.0)
        if vel < 0.5 and not motor_cortado then gasto += dt * 0.004 end -- marcha lenta
        local na_bomba = if eletrico then campo.carregador_dist <= 12 else loja.posto_dist <= 25
        local vazao = 1
        if na_bomba and vel < 0.6 and nivel < 99.5 then
            -- vespera de furacao: fila e bomba vazia; depois dele: postos sem luz
            local okp, q, motivo = ganchos.rodar("real", "posto", if eletrico then "carregador" .. math.floor(pos.x / 60) else loja.posto_nome, eletrico)
            if okp then
                vazao = q
                if motivo and agora >= prox_aviso_posto then
                    prox_aviso_posto = agora + 14
                    avisar(motivo, 1, 0.75, 0.3, 7)
                end
            end
        end
        if na_bomba and vel < 0.6 and nivel < 99.5 and vazao > 0 then
            nivel = math.min(100, nivel + dt * (if eletrico then 2 else 6) * vazao) -- bomba ~15 s; carregador ~50 s
            gasto = 0
            comb.abastecendo = true
            if not enchendo then
                enchendo = true
                local okp, p = pcall(vise.exports.call, "leonida.posto", loja.posto_nome) -- preço de hoje neste posto (leonida_economia)
                local preco = if okp and type(p) == "number" then string.format(T(", gasolina a $%.2f o gal\u{00E3}o", ", gas at $%.2f a gallon"), p) else ""
                if not INGLES then preco = string.gsub(preco, "(%d)%.(%d)", "%1,%2") end
                avisar(if eletrico then T("Carregando a bateria...", "Charging the battery...") else T("Abastecendo em ", "Refueling at ") .. L(loja.posto_nome) .. preco .. "...", 0.95, 0.8, 0.4, 5)
            end
        elseif enchendo and nivel >= 99.5 then
            enchendo = false
            avisar(if eletrico then T("Bateria cheia.", "Battery full.") else T("Tanque cheio.", "Tank full."), 0.6, 1, 0.6, 4)
        elseif not comb.abastecendo then
            enchendo = false
        end
        nivel = math.max(0, nivel - gasto)
        tanques[chave] = nivel
        -- o tanque do proprio jogo acompanha (o motor do jogo sente a falta de combustivel)
        if not eletrico and agora >= prox_tanque then
            prox_tanque = agora + 2
            nat("VEHICLE::_SET_PETROL_LEVEL_FRACTION", "h,f32->", v, nivel / 100)
        end
        if nivel <= 0 then
            nat("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", v, false, true, true)
            motor_cortado = true
            if not avisou_vazio[chave] then
                avisou_vazio[chave] = true
                if eletrico then
                    avisar(string.format(T("A bateria acabou! Carregador mais perto a %.1f km.", "Battery dead! Nearest charger %.1f km away."), campo.carregador_dist / 1000),
                        1, 0.4, 0.3, 10)
                else
                    avisar(string.format(T("Acabou o combust\u{00ED}vel! Posto mais perto: %s, %.0f m ao %s.", "Out of fuel! Nearest gas station: %s, %.0f m to the %s."),
                        L(loja.posto_nome), loja.posto_dist, loja.posto_dir), 1, 0.4, 0.3, 10)
                end
            end
        else
            if motor_cortado then
                motor_cortado = false
                nat("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", v, true, false, false)
            end
            avisou_vazio[chave] = nil
            if nivel < 15 and not avisou_baixo[chave] then
                avisou_baixo[chave] = true
                if eletrico then
                    avisar(string.format(T("Bateria fraca. Carregador mais perto a %.1f km.", "Low battery. Nearest charger %.1f km away."), campo.carregador_dist / 1000),
                        1, 0.75, 0.3, 8)
                else
                    avisar(string.format(T("Combust\u{00ED}vel na reserva. Posto mais perto: %s, %.1f km ao %s.", "Fuel on reserve. Nearest gas station: %s, %.1f km to the %s."),
                        L(loja.posto_nome), loja.posto_dist / 1000, loja.posto_dir), 1, 0.75, 0.3, 8)
                end
            elseif nivel >= 20 then
                avisou_baixo[chave] = nil
            end
        end
        comb.no_carro, comb.nivel = true, nivel
    end
end

local hud, erro_texto, texto_hud, DES
do
hud = { linha1 = "", linha2 = "", linha3 = "", boletim = {} :: { string }, mostrar_boletim = false, ate_boletim = 0.0,
    oculto = false, oculto_nat = false, oculto_desde = 0.0, oculto_prox = 0.0, tick_real = 0.0,
    oculto_cont = 0, oculto_trocas = 0,
    hora = 12, minuto = 0, data = "", vento = 0.0, nome_tempo = "", tempo_tela = "clear", menu_ate = 0.0, baixo_desde = 0.0, baixo_ultimo = -10.0, baixo_prog = 0.0, baixo_feito = false,
    esq_desde = 0.0, esq_feito = false, esq_menu = false, esq_prog = 0.0,
    ambos_desde = 0.0, ambos_feito = false,
    baixo_feito = false, dentro_desde = 0.0, ms_soma = 0.0, ms_n = 0, ms_pico = 0.0, ms_log = 0.0 }
-- Letras e formas do HUD desenhadas com imagens (gerar_letras.ps1). O mod nao carrega
-- fontes no overlay: isso corrompia a textura de desenho do VISE (texto virava
-- quadradinhos e os fundos e as barras sumiam). Imagens sempre funcionam.
-- gerado por gerar_letras.ps1: larguras (avanco) de cada letra, em pixels no tamanho "em"
local LETRAS = {
    r = { em = 26, h = 41, pad = 3, asc = 28.06, adv = { [32]=7.15, [33]=7.9, [34]=11.38, [35]=15.37, [36]=14.43, [37]=21.85, [38]=18.6, [39]=6.72, [40]=8.63, [41]=8.63, [42]=11.29, [43]=18.05, [44]=6.27, [45]=10.45, [46]=6.27, [47]=10.75, [48]=14.43, [49]=10.46, [50]=14.43, [51]=14.43, [52]=14.98, [53]=14.43, [54]=14.51, [55]=13.94, [56]=14.43, [57]=14.51, [58]=6.27, [59]=6.27, [60]=18.05, [61]=18.05, [62]=18.05, [63]=11.54, [64]=24.82, [65]=17.46, [66]=15.7, [67]=16.15, [68]=18.65, [69]=13.46, [70]=13.06, [71]=18.13, [72]=19.12, [73]=7.58, [74]=10.31, [75]=15.88, [76]=12.71, [77]=24.03, [78]=19.94, [79]=19.65, [80]=15.2, [81]=19.65, [82]=16.19, [83]=14.16, [84]=14.35, [85]=18.28, [86]=16.68, [87]=25.11, [88]=16.1, [89]=15.01, [90]=15.26, [91]=8.63, [92]=10.52, [93]=8.63, [94]=18.05, [95]=10.79, [96]=7.5, [97]=13.57, [98]=15.67, [99]=12.23, [100]=15.67, [101]=13.81, [102]=8.96, [103]=15.67, [104]=15.13, [105]=6.79, [106]=6.79, [107]=13.65, [108]=6.79, [109]=23.03, [110]=15.17, [111]=15.53, [112]=15.67, [113]=15.67, [114]=9.62, [115]=11.21, [116]=9.39, [117]=15.17, [118]=13.19, [119]=19.67, [120]=13.03, [121]=13.22, [122]=12.07, [123]=8.63, [124]=7.24, [125]=8.63, [126]=18.05, [225]=13.57, [224]=13.57, [226]=13.57, [227]=13.57, [233]=13.81, [234]=13.81, [237]=6.79, [243]=15.53, [244]=15.53, [245]=15.53, [250]=15.17, [231]=12.23, [193]=17.46, [192]=17.46, [194]=17.46, [195]=17.46, [201]=13.46, [202]=13.46, [205]=7.58, [211]=19.65, [212]=19.65, [213]=19.65, [218]=18.28, [199]=16.15, [252]=15.17, [176]=9.84, [8211]=13, [183]=6.27, [8226]=10.75, [8592]=22.43, [8593]=12.28, [8594]=22.43, [8595]=12.28, [215]=18.05, [161]=7.9, [191]=11.54, [170]=10.41, [186]=11.49, [196]=17.46, [197]=17.46, [198]=23.25, [200]=13.46, [203]=13.46, [204]=7.58, [206]=7.58, [207]=7.58, [208]=18.65, [209]=19.94, [210]=19.65, [214]=19.65, [216]=19.65, [217]=18.28, [219]=18.28, [220]=18.28, [221]=15.01, [222]=15.2, [223]=15.12, [228]=13.57, [229]=13.57, [230]=21.58, [232]=13.81, [235]=13.81, [236]=6.79, [238]=6.79, [239]=6.79, [240]=14.93, [241]=15.17, [242]=15.53, [246]=15.53, [248]=15.53, [249]=15.17, [251]=15.17, [252]=15.17, [253]=13.22, [254]=15.67, [255]=13.22 } },
    b = { em = 30, h = 46, pad = 3, asc = 32.37, adv = { [32]=8.28, [33]=9.81, [34]=14.79, [35]=17.77, [36]=17.26, [37]=26.02, [38]=25.49, [39]=8.79, [40]=11.07, [41]=11.07, [42]=13.65, [43]=21.21, [44]=8.13, [45]=12.13, [46]=8.13, [47]=13.3, [48]=17.26, [49]=17.26, [50]=17.26, [51]=17.26, [52]=17.26, [53]=17.26, [54]=17.26, [55]=17.26, [56]=17.26, [57]=17.26, [58]=8.13, [59]=8.13, [60]=21.21, [61]=21.21, [62]=21.21, [63]=13.14, [64]=28.62, [65]=21.09, [66]=19.23, [67]=18.72, [68]=22.12, [69]=15.97, [70]=15.6, [71]=21.33, [72]=22.98, [73]=9.51, [74]=13.36, [75]=19.47, [76]=15.34, [77]=28.71, [78]=23.7, [79]=22.75, [80]=18.43, [81]=22.75, [82]=19.58, [83]=16.82, [84]=17.58, [85]=21.69, [86]=20.01, [87]=30.15, [88]=19.66, [89]=18.21, [90]=18.21, [91]=11.07, [92]=13.08, [93]=11.07, [94]=21.21, [95]=12.45, [96]=9.42, [97]=16.14, [98]=18.6, [99]=14.4, [100]=18.57, [101]=16.23, [102]=11.5, [103]=18.57, [104]=18.06, [105]=8.53, [106]=8.53, [107]=16.77, [108]=8.53, [109]=27.48, [110]=18.15, [111]=18.34, [112]=18.6, [113]=18.57, [114]=11.94, [115]=13.2, [116]=11.67, [117]=18.15, [118]=16.26, [119]=23.92, [120]=16.57, [121]=16.14, [122]=14.37, [123]=11.07, [124]=9.79, [125]=11.07, [126]=21.21, [225]=16.14, [224]=16.14, [226]=16.14, [227]=16.14, [233]=16.23, [234]=16.23, [237]=8.53, [243]=18.33, [244]=18.33, [245]=18.33, [250]=18.15, [231]=14.4, [193]=21.09, [192]=21.09, [194]=21.09, [195]=21.09, [201]=15.97, [202]=15.97, [205]=9.51, [211]=22.73, [212]=22.73, [213]=22.73, [218]=21.69, [199]=18.72, [252]=18.15, [176]=11.4, [8211]=15, [183]=8.13, [8226]=12.67, [8592]=25.88, [8593]=14.17, [8594]=25.88, [8595]=14.17, [215]=21.21, [161]=9.81, [191]=13.14, [170]=12.3, [186]=13.68, [196]=21.09, [197]=21.09, [198]=28.05, [200]=15.97, [203]=15.97, [204]=9.51, [206]=9.51, [207]=9.51, [208]=22.12, [209]=23.7, [210]=22.73, [214]=22.73, [216]=22.75, [217]=21.69, [219]=21.69, [220]=21.69, [221]=18.21, [222]=18.43, [223]=18.84, [228]=16.14, [229]=16.14, [230]=24.84, [232]=16.23, [235]=16.23, [236]=8.53, [238]=8.53, [239]=8.53, [240]=17.8, [241]=18.15, [242]=18.33, [246]=18.33, [248]=18.34, [249]=18.15, [251]=18.15, [252]=18.15, [253]=16.14, [254]=18.6, [255]=16.14 } },
}
local CAPITAL = 0.70 -- altura das maiusculas (fracao do tamanho da letra), Segoe UI
for id, f in pairs(LETRAS :: any) do
    f.arq, f.larg = {}, {}
    local dmax = 0
    for cp, adv in pairs(f.adv) do
        f.arq[cp] = string.format("leonida_viva/letras/%s_%d.png", id, cp)
        f.larg[cp] = math.ceil(adv) + 2 * f.pad
        if cp >= 48 and cp <= 57 and adv > dmax then dmax = adv end
    end
    f.dig = dmax
end

-- relogio de alta precisao para medir o custo do HUD: vise.perf (VISE 0.5 ou mais novo);
-- no VISE 0.4 ele nao existe e a medicao fica desligada
local cpu: (() -> number)? = nil
do
    local pf = (vise :: any).perf
    if type(pf) == "table" and type(pf.now_ms) == "function" then
        cpu = function(): number return pf.now_ms() / 1000 end
    end
end
-- todo desenho passa por aqui: conta e mede imagens e textos (aparece no log a cada minuto)
DES = { n_img = 0, t_img = 0.0, n_txt = 0, t_txt = 0.0, n_ret = 0, t_ret = 0.0 }
function DES.img(p: string, x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number)
    if cpu then
        local t = cpu()
        vise.ui.draw_image(p, x, y, w, h, r, g, b, a)
        DES.t_img += cpu() - t
    else
        vise.ui.draw_image(p, x, y, w, h, r, g, b, a)
    end
    DES.n_img += 1
end
-- retangulo (com cantos arredondados) desenhado pelo proprio ImGui: quase de graca
function DES.ret(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number, rr: number?)
    if DES.E then DES.E.ret(x, y, w, h, r, g, b, a, rr); DES.n_ret += 1; return end
    local raio = math.min(rr or 0, w / 2, h / 2)
    if cpu then
        local t = cpu()
        vise.ui.draw_rect(x, y, w, h, r, g, b, a, raio)
        DES.t_ret += cpu() - t
    else
        vise.ui.draw_rect(x, y, w, h, r, g, b, a, raio)
    end
    DES.n_ret += 1
end
-- icones do HUD como "telas" do VISE (canvas): desenhar uma tela custa ~600 vezes menos
-- que uma imagem por caminho. Os pixels vem compactados de scripts/lib/leonida_dados.luau.
DES.cv = {} :: { [string]: number }
DES.cv_ordem = {} :: { string }
DES.sem_canvas = false
function DES.icone(nome: string): number?
    local id = DES.cv[nome]
    if id then return id end
    if DES.sem_canvas then return nil end
    local ui: any = vise.ui
    if type(ui.canvas_create) ~= "function" or type(ui.canvas_draw) ~= "function" then DES.sem_canvas = true; return nil end
    if DES.rle == nil then
        DES.rle = {}
        for n, hx in string.gmatch(BASE.icones or "", "(%a+) (%x+)") do DES.rle[n] = hx end
    end
    local hx = DES.rle[nome]
    if not hx then return nil end
    if #DES.cv_ordem >= 12 then -- o VISE deixa ate 16 telas por script
        local velho = table.remove(DES.cv_ordem, 1)
        pcall(ui.canvas_destroy, DES.cv[velho])
        DES.cv[velho] = nil
    end
    local ok, cid = pcall(ui.canvas_create, 64, 64)
    if not ok or type(cid) ~= "number" then DES.sem_canvas = true; return nil end
    local buf = buffer.create(64 * 64 * 4)
    local pos = 0
    for k = 1, #hx - 3, 4 do
        local v = tonumber(string.sub(hx, k, k + 1), 16) or 0
        for _ = 1, tonumber(string.sub(hx, k + 2, k + 3), 16) or 0 do
            if pos < 4096 then
                local q = pos * 4
                buffer.writeu8(buf, q, 255)
                buffer.writeu8(buf, q + 1, 255)
                buffer.writeu8(buf, q + 2, 255)
                buffer.writeu8(buf, q + 3, v)
            end
            pos += 1
        end
    end
    pcall(ui.canvas_update, cid, buf)
    DES.cv[nome] = cid
    table.insert(DES.cv_ordem, nome)
    return cid
end
function DES.txt(x: number, y: number, txt: string, r: number, g: number, b: number, a: number, id: number)
    if cpu then
        local t = cpu()
        vise.ui.draw_text(x, y, txt, r, g, b, a, id)
        DES.t_txt += cpu() - t
    else
        vise.ui.draw_text(x, y, txt, r, g, b, a, id)
    end
    DES.n_txt += 1
end
-- motor do HUD por canvas (scripts/lib/leonida_hud.luau + leonida_fonte.luau): letras, formas e icones
-- montados pelo proprio script; nada passa pela fonte do ImGui (que o VISE corrompe)
-- Criado num passo do jogo (nao no carregamento): o VISE tem limite de tempo para
-- carregar o script e recusa o mod inteiro se passar ("Luau execution budget exceeded").
DES.motor = { tentativas = 0, prox = 0.0, falhou = false }
function DES.criar_motor(): string -- devolve o motivo quando nao deu certo
    local t0 = if cpu then cpu() else 0
    local okf, fonte = pcall(require, "leonida_fonte")
    local okh, criar = pcall(require, "leonida_hud")
    if okf and okh and type(criar) == "function" then
        local ok, e = pcall(criar, vise.ui, fonte, BASE.icones, cpu)
        if ok and type(e) == "table" and e.ok then
            DES.E = e
            if cpu then log(string.format("motor do HUD criado em %.1f ms (letras preparadas aos poucos)", (cpu() - t0) * 1000)) end
            return ""
        end
        return tostring(if ok and type(e) == "table" then e.motivo else e)
    end
    return "faltam scripts/lib/leonida_hud.luau ou leonida_fonte.luau: " .. tostring(if okf then criar else fonte)
end
-- chamado em todo passo ate o motor existir. A camada de desenho do VISE so nasce uns 2 s depois do primeiro passo dos
-- scripts: antes do primeiro quadro desenhado ele recusa criar telas. Ate 24/12 o mod tentava so uma vez, cedo demais, e
-- passava a partida inteira com as imagens de reserva. Agora espera o desenho comecar e tenta ate 5 vezes.
function DES.cuidar_motor()
    local m = DES.motor
    if DES.E or m.falhou or DES.hud_vivo == nil or agora < m.prox then return end
    m.prox = agora + 2
    m.tentativas += 1
    local motivo = DES.criar_motor()
    if DES.E == nil and m.tentativas >= 5 then
        m.falhou = true
        log("AVISO: HUD por canvas indisponivel (" .. motivo .. "): usando imagens")
    end
end
local UIP: { [string]: string } = {}
for _, n in ipairs({ "branco", "circulo", "meia_e", "meia_d", "canto_te", "canto_td", "canto_be", "canto_bd", "brilho", "degrade_v", "barra", "painel" }) do
    UIP[n] = "leonida_viva/ui/" .. n .. ".png"
end
local function arred(v: number): number return math.floor(v + 0.5) end
local function ret(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number)
    if a > 0.003 and w > 0 and h > 0 then DES.ret(x, y, w, h, r, g, b, a) end
end
local function circ(x: number, y: number, d: number, r: number, g: number, b: number, a: number)
    if a > 0.003 and d > 0 then DES.ret(x, y, d, d, r, g, b, a, d / 2) end
end
-- pilula: pontas redondas + meio reto, sem sobrepor (a transparencia fica uniforme)
local function pilula(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number)
    if a <= 0.003 or w <= 0 or h <= 0 then return end
    x, y, w, h = arred(x), arred(y), arred(w), arred(h)
    DES.ret(x, y, w, h, r, g, b, a, h / 2)
end
-- caixa com cantos arredondados (cartoes de aviso e boletim)
local function caixa(x: number, y: number, w: number, h: number, rr: number, r: number, g: number, b: number, a: number)
    if a <= 0.003 or w <= 0 or h <= 0 then return end
    x, y, w, h = arred(x), arred(y), arred(w), arred(h)
    DES.ret(x, y, w, h, r, g, b, a, rr)
end

-- O Luau do VISE nao tem a biblioteca utf8: o mod decodifica as letras sozinho
-- (com memoria, para nao refazer o mesmo texto a cada quadro)
local cache_cod: { [string]: { number } } = {}
local n_cache = 0
local function codigos(txt: string): { number }
    local c = cache_cod[txt]
    if c then return c end
    local out = {}
    local i, n = 1, #txt
    while i <= n do
        local b = string.byte(txt, i)
        local cp, len = b, 1
        if b >= 0xF0 then
            cp = (b % 8) * 262144 + ((string.byte(txt, i + 1) or 128) % 64) * 4096
                + ((string.byte(txt, i + 2) or 128) % 64) * 64 + ((string.byte(txt, i + 3) or 128) % 64)
            len = 4
        elseif b >= 0xE0 then
            cp = (b % 16) * 4096 + ((string.byte(txt, i + 1) or 128) % 64) * 64 + ((string.byte(txt, i + 2) or 128) % 64)
            len = 3
        elseif b >= 0xC0 then
            cp = (b % 32) * 64 + ((string.byte(txt, i + 1) or 128) % 64)
            len = 2
        end
        table.insert(out, cp)
        i += len
    end
    if n_cache > 300 then cache_cod = {}; n_cache = 0 end
    cache_cod[txt] = out
    n_cache += 1
    return out
end
erro_texto = nil -- o passo grava no log (o desenho nao escreve no log)
-- avanco de cada letra; numeros com largura fixa (o relogio nao "treme")
local function letra(f: any, cp: number): (number, number, number)
    local adv = f.adv[cp]
    if adv == nil then cp = 63; adv = f.adv[63] end
    if cp >= 48 and cp <= 57 then return f.dig, (f.dig - adv) / 2, cp end
    return adv, 0, cp
end
-- layout de cada texto (letra, posicao e largura em unidades da fonte), feito uma vez
local cache_lay: { [string]: any } = {}
local n_lay = 0
local function layout(txt: string, negrito: boolean?): any
    local chave = (if negrito then "b|" else "r|") .. txt
    local l = cache_lay[chave]
    if l then return l end
    local f: any = if negrito then LETRAS.b else LETRAS.r
    local itens = {}
    local cx = 0
    for _, cp0 in ipairs(codigos(txt)) do
        local adv, desl, cp = letra(f, cp0)
        if cp ~= 32 then
            table.insert(itens, { f.arq[cp], cx + desl - f.pad, f.larg[cp] })
        end
        cx += adv
    end
    l = { itens = itens, largura = cx, f = f }
    if n_lay > 400 then cache_lay = {}; n_lay = 0 end
    cache_lay[chave] = l
    n_lay += 1
    return l
end
-- texto com fonte de verdade (VISE 0.5+: load_font/draw_text): uma chamada por linha em vez de
-- uma imagem por letra. Mesma fonte das letras (Segoe UI Semibold e Bold). O ImGui mede a fonte
-- pela altura da linha (ascendente + descendente = 2724 unidades em 2048): para as maiusculas
-- ficarem do mesmo tamanho, a fonte e 1,33 x o tamanho das letras, e o topo das maiusculas
-- fica a 28,5% da linha. Textos com setas (fora do Latin-1) continuam com as letras em imagem.
local FUI: any = { arq = { r = "leonida_viva/fontes/seguisb.ttf", b = "leonida_viva/fontes/segoeuib.ttf" },
    fontes = {}, med = {}, n = 0 }
function FUI.fonte(tam: number, negrito: boolean?): number?
    if not CFG.texto_fonte then return nil end
    local ui: any = vise.ui
    if type(ui.load_font) ~= "function" or type(ui.draw_text) ~= "function" or type(ui.measure_text) ~= "function" then
        return nil
    end
    local px = math.clamp(math.floor(tam * 1.33 / 2 + 0.5) * 2, 6, 128) -- de 2 em 2 px: menos fontes na memoria
    local chave = (if negrito then "b" else "r") .. px
    local id = FUI.fontes[chave]
    if id == nil then
        local ok, h = pcall(ui.load_font, if negrito then FUI.arq.b else FUI.arq.r, px)
        id = if ok and type(h) == "number" and h > 0 then h else -1
        FUI.fontes[chave] = id
    end
    if id <= 0 then return nil end
    return id
end
-- largura e altura da linha com a fonte (0 enquanto a fonte ainda esta sendo montada)
function FUI.medir(txt: string, id: number): (number, number)
    local chave = id .. "|" .. txt
    local w = FUI.med[chave]
    local h = FUI.med[id .. "|\0h"]
    if w and h then return w, h end
    local ok, mw, mh = pcall((vise.ui :: any).measure_text, txt, id)
    if not ok or type(mw) ~= "number" or mw <= 0 then return 0, 0 end
    if FUI.n > 600 then FUI.med = {}; FUI.n = 0 end
    FUI.med[chave] = mw
    FUI.med[id .. "|\0h"] = mh
    FUI.n += 1
    return mw, mh
end
-- partes de um texto: trechos que a fonte desenha (Latin-1) e simbolos de fora (setas)
FUI.partes_cache = {} :: { [string]: { any } }
FUI.np = 0
function FUI.partes(txt: string): { any }
    local c = FUI.partes_cache[txt]
    if c then return c end
    local out = {}
    if string.find(txt, "[\196-\255]") == nil then
        out[1] = txt
    else
        local ini, i, n = 1, 1, #txt
        while i <= n do
            local b = string.byte(txt, i)
            local len = if b >= 0xF0 then 4 elseif b >= 0xE0 then 3 elseif b >= 0xC0 then 2 else 1
            if b >= 0xC4 then
                if i > ini then table.insert(out, string.sub(txt, ini, i - 1)) end
                table.insert(out, codigos(string.sub(txt, i, i + len - 1))[1])
                ini = i + len
            end
            i += len
        end
        if ini <= n then table.insert(out, string.sub(txt, ini)) end
    end
    if FUI.np > 400 then FUI.partes_cache = {}; FUI.np = 0 end
    FUI.partes_cache[txt] = out
    FUI.np += 1
    return out
end
-- setas (← ↑ → ↓) desenhadas com linhas: a fonte do VISE so tem as letras latinas
function FUI.seta(cp: number, x: number, y: number, tam: number, r: number, g: number, b: number, a: number)
    local cap = CAPITAL * tam
    local cx, cy = x + 0.40 * tam, y + cap / 2
    local L, hd = cap * 0.48, cap * 0.36
    local esp = math.max(1, tam * 0.085)
    local dx, dy = 0, 1
    if cp == 0x2190 then dx, dy = -1, 0 elseif cp == 0x2192 then dx, dy = 1, 0 elseif cp == 0x2191 then dx, dy = 0, -1 end
    local x2, y2 = cx + dx * L, cy + dy * L -- ponta
    local ox, oy = -dy * hd, dx * hd
    vise.ui.draw_line(cx - dx * L, cy - dy * L, x2, y2, r, g, b, a, esp)
    vise.ui.draw_line(x2, y2, x2 - dx * hd + ox, y2 - dy * hd + oy, r, g, b, a, esp)
    vise.ui.draw_line(x2, y2, x2 - dx * hd - ox, y2 - dy * hd - oy, r, g, b, a, esp)
end
-- mede (e, com desenhar = true, desenha) o texto pela fonte; 0 = a fonte nao serve agora
-- (ainda montando, ou um simbolo que nao e seta): entao vao as letras em imagem
function FUI.texto(txt: string, tam: number, negrito: boolean?, x: number, y: number, r: number, g: number, b: number,
    a: number, sombra: boolean?, desenhar: boolean): number
    local id = FUI.fonte(tam, negrito)
    if not id then return 0 end
    local partes = FUI.partes(txt)
    local total, lh = 0, 0
    for _, p in ipairs(partes) do
        if type(p) == "string" then
            local w, h = FUI.medir(p, id)
            if w <= 0 then return 0 end
            total += w
            if h > lh then lh = h end
        else
            if p < 0x2190 or p > 0x2193 then return 0 end
            total += 0.80 * tam
        end
    end
    if not desenhar then return total end
    if lh <= 0 then lh = tam * 1.33 end
    local topo = y - 0.2849 * lh
    local off = math.max(1, tam * 0.08)
    local cx = x
    for _, p in ipairs(partes) do
        if type(p) == "string" then
            local w = FUI.medir(p, id)
            if sombra then DES.txt(cx + off, topo + off, p, 0, 0, 0, a * 0.55, id) end
            DES.txt(cx, topo, p, r, g, b, a, id)
            cx += w
        else
            if sombra then FUI.seta(p, cx + off, y + off, tam, 0, 0, 0, a * 0.55) end
            FUI.seta(p, cx, y, tam, r, g, b, a)
            cx += 0.80 * tam
        end
    end
    return total
end
local function medir(txt: string, tam: number, negrito: boolean?): number
    if DES.E then return DES.E.medir(txt, tam, negrito) end
    local w = FUI.texto(txt, tam, negrito, 0, 0, 0, 0, 0, 0, false, false)
    if w > 0 then return w end
    local l = layout(txt, negrito)
    return l.largura * tam / l.f.em
end
-- escreve com o topo das MAIUSCULAS em y (facil de centralizar); devolve a largura
local function escrever(x: number, y: number, txt: string, tam: number, r: number, g: number, b: number, a: number,
    negrito: boolean?, sombra: boolean?): number
    if a <= 0.003 or txt == "" then return 0 end
    if DES.E then return DES.E.texto(txt, tam, negrito, x, y, r, g, b, a, sombra) end
    local wf = FUI.texto(txt, tam, negrito, x, y, r, g, b, a, sombra, true)
    if wf > 0 then return wf end
    local l = layout(txt, negrito)
    local f = l.f
    local k = tam / f.em
    local topo = y - (f.pad + f.asc - CAPITAL * f.em) * k
    local hh = f.h * k
    local itens = l.itens
    if sombra then
        local off = math.max(1, tam * 0.08)
        for i = 1, #itens do
            local it = itens[i]
            DES.img(it[1], x + it[2] * k + off, topo + off, it[3] * k, hh, 0, 0, 0, a * 0.55)
        end
    end
    for i = 1, #itens do
        local it = itens[i]
        DES.img(it[1], x + it[2] * k, topo, it[3] * k, hh, r, g, b, a)
    end
    return l.largura * k
end
local function quebrar(txt: string, largura: number, tam: number, negrito: boolean?): { string }
    local linhas, atual = {}, ""
    for palavra in string.gmatch(txt, "%S+") do
        local tenta = if atual == "" then palavra else atual .. " " .. palavra
        if medir(tenta, tam, negrito) > largura and atual ~= "" then
            table.insert(linhas, atual)
            atual = palavra
        else
            atual = tenta
        end
    end
    if atual ~= "" then table.insert(linhas, atual) end
    return linhas
end

function texto_hud(h: number, mi: number)
    local extra = if cal.mes >= 6 and cal.mes <= 11 then T("  -  Temporada de furacões", "  -  Hurricane season") else ""
    hud.linha1 = if INGLES then string.format("%s %d  -  %s%s", MESES[cal.mes], cal.dia, nome_estacao(cal.mes), extra)
        else string.format("%d de %s  -  %s%s", cal.dia, MESES[cal.mes], nome_estacao(cal.mes), extra)
    hud.hora, hud.minuto = h, mi
    local DIAS = if INGLES then { [0] = "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
        else { [0] = "Domingo", "Segunda", "Ter\u{00E7}a", "Quarta", "Quinta", "Sexta", "S\u{00E1}bado" }
    local dia_txt = if dia_semana >= 0 then DIAS[dia_semana] .. ", " else ""
    hud.data = if INGLES then string.format("%s%s %d - %s", dia_txt, MESES[cal.mes], cal.dia, nome_estacao(cal.mes))
        else string.format("%s%d de %s - %s", dia_txt, cal.dia, MESES[cal.mes], nome_estacao(cal.mes))
    -- fases das tempestades no boletim
    local FASES_EN = { crescendo = "growing", madura = "mature", funil = "funnel", maduro = "mature", corda = "rope",
        chegando = "approaching", landfall = "landfall", indo = "moving away" }
    local function fase(f: string): string
        return if INGLES then (FASES_EN :: any)[f] or f else f
    end
    -- km/h. SET_WIND_SPEED e um PISO (vento minimo); o jogo informa o vento sem ele, entao
    -- o vento de verdade e o maior dos dois
    hud.vento = (if ganchos.prev then ganchos.prev.vento else math.max(vento_atual(), vento_ctl.atual)) * 3.6
    -- o ceu muda em degraus (furacao -> tempestade -> chuva -> nublado, ~1 min cada): o nome e o
    -- icone mostram o degrau que esta na tela, nao o destino. Furacao e granizo avisam na hora.
    local tv = met.tempo
    if tv ~= "hurricane" and tv ~= "hail" then
        local a, b = NIVEL_CEU[clima.tela], NIVEL_CEU[tv]
        if a ~= nil and b ~= nil and a ~= b and TEMPOS[clima.tela] then tv = clima.tela end
    end
    hud.tempo_tela = tv
    local tpn = TEMPOS[tv]
    local nm = if tpn then tpn.nome else tv
    if tv == "extrasunny" and (h < 6 or h >= 19) then nm = T("C\u{00E9}u limpo", "Clear sky") end -- de noite nao e "ensolarado"
    if met.tempo == "hail" then nm = T("Granizo (", "Hail (") .. nome_granizo(if sc.ativa then sc.granizo_cm else met.granizo_cm) .. ")" end
    -- a nota (F1 a F5) so sai na vistoria, pelos estragos; antes disso e so "tornado"
    if tor.ativo and tor.descida >= 0.95 then nm = if sc.origem == "tromba" then T("Tromba-d'água", "Waterspout") else "TORNADO" end
    hud.nome_tempo = nm
    hud.linha2 = string.format(T("%02d:%02d  |  %.0f C  (sensação %.0f C)  |  %s", "%02d:%02d  |  %.0f C  (feels like %.0f C)  |  %s"), h, mi, met.temp, met.sensacao, nm)
    hud.linha3 = string.format(T("Umidade %.0f%%   Orvalho %.0f C   Vento %.0f km/h   Pressão %.0f hPa", "Humidity %.0f%%   Dew point %.0f C   Wind %.0f km/h   Pressure %.0f hPa"),
        met.ur, met.orvalho, hud.vento, met.pressao)
    if ganchos.prev then hud.linha3 ..= T("   de ", "   from ") .. ganchos.prev.dir_txt(ganchos.prev.dir) end
    local b = {}
    table.insert(b, T("BOLETIM DO TEMPO - LEONIDA", "WEATHER REPORT - LEONIDA"))
    table.insert(b, string.format(T("Normais do mês: máx %.0f C / mín %.0f C   Chance de tempestade à tarde: %.0f%%", "Monthly normals: high %.0f C / low %.0f C   Afternoon storm chance: %.0f%%"),
        NORMAIS[cal.mes].max, NORMAIS[cal.mes].min, met.prob_tempestade_tarde * 100))
    table.insert(b, string.format(T("Risco de tempo severo: %s", "Severe weather risk: %s"), met.risco))
    table.insert(b, string.format(T("Temperatura do mar: %.1f \u{00B0}C (furac\u{00F5}es precisam de 26,5 \u{00B0}C ou mais)", "Sea temperature: %.1f \u{00B0}C (hurricanes need 26.5 \u{00B0}C or more)"), met.mar))
    table.insert(b, string.format(T("CAPE %.0f J/kg   CIN %.0f   Base da nuvem (LCL) %.0f m", "CAPE %.0f J/kg   CIN %.0f   Cloud base (LCL) %.0f m"), met.cape, met.cin, met.lcl))
    table.insert(b, string.format(T("Cisalhamento 0-6 km %.0f m/s   Helicidade 0-1 km %.0f m2/s2", "0-6 km shear %.0f m/s   0-1 km helicity %.0f m2/s2"), met.shear, met.srh))
    table.insert(b, string.format(T("STP %.1f   SCP %.1f   Granizo possível: %s (%.1f cm)", "STP %.1f   SCP %.1f   Possible hail: %s (%.1f cm)"), met.stp, met.scp, nome_granizo(met.granizo_cm), met.granizo_cm))
    if met.frente_fria > 0 then table.insert(b, T("Frente fria passando: ar mais seco e frio.", "Cold front passing: drier, cooler air.")) end
    if met.vigilancia_tornado then table.insert(b, T("VIGILÂNCIA DE TORNADO EM VIGOR", "TORNADO WATCH IN EFFECT")) end
    if furacao.ativo then table.insert(b, string.format(T("FURACÃO categoria %d - fase: %s", "HURRICANE category %d - phase: %s"), furacao.categoria, fase(furacao.fase))) end
    do
        local ok, l, faltam = ganchos.rodar("tor", "receita", if ganchos.tor then ganchos.tor.gatilho() else nil)
        if ok and type(l) == "table" then
            local nao = {}
            for _, i in ipairs(l) do if not i.ok then table.insert(nao, i.nome) end end
            table.insert(b, string.format(T("Ingredientes de tornado agora: %d de %d%s", "Tornado ingredients right now: %d of %d%s"), #l - faltam, #l,
                if faltam > 0 then T(" (falta: ", " (missing: ") .. table.concat(nao, ", ") .. ")" else ""))
        end
    end
    if sc.ativa and sc.origem ~= "tromba" then
        table.insert(b, string.format(T("Supercélula %s a %.1f km, indo para %s a %.0f km/h", "Supercell %s %.1f km away, moving %s at %.0f km/h"), fase(sc.fase), sc.dist / 1000,
            direcao_cardinal(sc.vx, sc.vy), math.sqrt(sc.vx ^ 2 + sc.vy ^ 2) * 3.6))
    end
    if tor.ativo then
        table.insert(b, string.format(T("TORNADO: radar estima ventos de %s km/h, fase %s, a %.1f km", "TORNADO: radar estimates winds of %s km/h, phase %s, %.1f km away"), EF[tor.ef].kmh, fase(tor.fase), tor.dist / 1000))
    end
    if cal.proprio then table.insert(b, string.format(T("(calendário do mod: %d dias de jogo por mês)", "(mod calendar: %d game days per month)"), CFG.dias_por_mes)) end
    hud.boletim = b
end

local function desenhar_hud()
    overlay_vivo = agora -- sinal de que a camada de desenho esta funcionando
    local sw, sh = vise.ui.viewport_size()
    if sw <= 0 then sw, sh = 1920, 1080 end

    -- ceu de emergencia: so quando o jogo nao mostra a tempestade com nenhum nome de clima.
    -- Escurece a luz, fecha o ceu no alto e faz a chuva cair com o vento.
    do
        local alvo = 0.0
        if clima_falhou and not vis.abrigado then
            local INT = { overcast = 0.30, drizzle = 0.35, rain = 0.55, thunder = 0.80, hail = 0.80, hurricane = 0.95 }
            alvo = INT[met.tempo] or 0
        end
        ceu_k += (alvo - ceu_k) * 0.015 -- entra e sai devagar, como uma tempestade chegando
        if ceu_k > 0.01 then
            ret(0, 0, sw, sh, 0.03, 0.04, 0.05, 0.22 * ceu_k)
            DES.img(UIP.degrade_v, 0, 0, sw, sh * 0.55, 0.10, 0.12, 0.13, 0.62 * ceu_k)
            local t = met.tempo
            if t == "drizzle" or t == "rain" or t == "thunder" or t == "hail" or t == "hurricane" then
                local trr = agora
                pcall(function() trr = vise.stats().uptime_ms / 1000 end)
                local qtd = if t == "drizzle" then 60 else (if t == "hurricane" then 220 else 150)
                local inclina = -0.25 - 0.5 * math.clamp(hud.vento / 60, 0, 1)
                for i = 1, qtd do
                    local s1 = (i * 0.6180339) % 1
                    local s2 = (i * 0.4142135) % 1
                    local comp = (16 + 22 * s2) * (sh / 1080)
                    local x = s1 * sw * 1.2
                    local y = ((s2 + trr * (1.4 + 0.8 * s1)) % 1) * sh * 1.15 - sh * 0.08
                    vise.ui.draw_line(x, y, x + comp * inclina, y + comp, 0.78, 0.82, 0.88, 0.16 * ceu_k, 1.1)
                end
            end
        end
    end

    -- reserva do tornado (quadros pre-renderizados), com projecao propria: a camera e
    -- prevista entre os passos (fica grudado na cena) e nada some quando o ponto sai da tela.
    -- O que estiver na frente (paredes, casas, arvores) corta o desenho por colunas.
    tela_aspecto = sw / sh
    if vis.funil and cam.ok and not vis.abrigado then
        local tr = relogio()
        local dtp = tr - cam.t
        local sx, sy, esc = projetar(vis.ax, vis.ay, vis.az, dtp)
        if sx and sy and esc then
            local ppx = sh * 0.5 / esc                 -- pixels por metro naquela distancia
            local cx, chao = sx * sw, sy * sh
            local hcb = vis.hcb                         -- altura da base da nuvem (m)
            local alt_img = hcb / (1 - Z_FUNIL)          -- o topo do funil fica dentro da nuvem
            local tr_, tg_, tb_ = vis.tr, vis.tg, vis.tb
            local function img(nome: string, n: number, fps: number): string
                return string.format("leonida_viva/tornado/%s_%02d.png", nome, math.floor(tr * fps) % n)
            end
            -- faixa (recorte) que esta sendo desenhada: so desenha a imagem que passa por ela
            -- (cada imagem custa ~0,3 ms no VISE; antes toda faixa redesenhava tudo)
            local faixa_esq, faixa_dir, faixa_lim = -1e9, 1e9, 1e9
            local function quad(caminho: string, x: number, y: number, w: number, h: number, a: number)
                if a > 0.01 and w > 1 and h > 1 and w < sw * 8 and h < sh * 8
                    and x < faixa_dir and x + w > faixa_esq and y < faixa_lim and x < sw and x + w > 0 and y < sh then
                    DES.img(caminho, x, y, w, h, tr_, tg_, tb_, a)
                end
            end
            local larg = tor.largura * (1 - 0.8 * tor.corda)
            -- funil com a altura que ja desceu (frac = parte da imagem desenhada, de cima)
            local function funil(nome: string, n: number, fps: number, rbase: number, a: number, frac: number, fino: number?)
                local w = math.max(larg, 12) / rbase * ppx * (fino or 1)
                quad(img(nome, n, fps), cx - w / 2, chao - alt_img * ppx, w, alt_img * ppx * frac, a)
            end
            local function desenhar_tudo()
                do
                    if tor.fase == "funil" then
                        -- descendo girando: a ponta estica continuamente ate o chao
                        -- (comeca fino e vai engrossando enquanto desce)
                        funil("funil_desc", 16, 12, 0.10, vis.fa, Z_FUNIL + (1 - Z_FUNIL) * tor.descida, 0.55 + 0.45 * tor.descida)
                    elseif tor.fase == "corda" and tor.descida < 0.999 then
                        -- fim: a corda sobe de volta para a nuvem e some
                        funil("funil_corda", 16, 12, 0.035, vis.fa * tor.descida, Z_FUNIL + (1 - Z_FUNIL) * tor.descida)
                    else
                        -- no chao: a ponta vira o funil inteiro aos poucos (2 s)
                        local ka = clamp((agora - tor.toque_em) / 2.0, 0, 1)
                        if ka < 1 then funil("funil_desc", 16, 12, 0.10, vis.fa * (1 - ka), 1.0) end
                        local nome, rb = "funil_cone", 0.10
                        if tor.largura >= 350 then nome, rb = "funil_cunha", 0.33 end
                        if tor.largura < 60 then nome, rb = "funil_corda", 0.035 end
                        -- dissipacao: a forma vira corda aos poucos
                        funil(nome, if nome == "funil_corda" then 16 else 24, 14, rb, vis.fa * (1 - tor.corda) * ka, 1.0)
                        if tor.corda > 0 and nome ~= "funil_corda" then
                            funil("funil_corda", 16, 12, 0.035, vis.fa * tor.corda * ka, 1.0)
                        end
                    end
                    -- nuvem de destrocos girando no chao (comeca antes do funil tocar)
                    if tor.destrocos > 0.02 then
                        local dw = math.max(tor.largura * 2.0, 140) * ppx
                        local dh = dw * 0.42
                        quad(img("destrocos", 16, 12), cx - dw / 2, chao - dh + 3, dw, dh, math.min(1, tor.destrocos * 1.2) * vis.fa)
                    end
                end
            end
            -- colunas do que esta na frente: altura (na tela) a partir da qual o ceu aparece
            local n = #OC_U
            local xs, ys = table.create(n, 0), table.create(n, 0)
            local algum = false
            if oc.ativo then
                for i = 1, n do
                    local u = OC_U[i]
                    local qx, qy = vis.ax + vis.perx * u, vis.ay + vis.pery * u
                    local x0 = projetar(qx, qy, vis.az, dtp)
                    local hh = oc.h[i]
                    xs[i] = (x0 or (if u < 0 then -1 else 2)) * sw
                    if hh <= 4 then
                        ys[i] = sh * 3
                    elseif hh > vis.h_topo then
                        ys[i] = -1
                        algum = true
                    else
                        local _, y1 = projetar(qx, qy, vis.az + hh, dtp)
                        ys[i] = (y1 or 0) * sh
                        algum = true
                    end
                end
            end
            local function limite_em(x: number): number -- altura da linha do que tapa naquele x
                if not algum then return sh * 3 end
                for i = 1, n - 1 do
                    if x < (xs[i] + xs[i + 1]) / 2 then return ys[i] end
                end
                return ys[n]
            end
            if not algum then
                faixa_esq, faixa_dir, faixa_lim = -1e9, 1e9, 1e9
                desenhar_tudo()
            else
                -- desenha por faixas verticais, cada uma cortada acima do que esta na frente
                local i = 1
                while i <= n do
                    local j = i
                    while j < n and math.abs(ys[j + 1] - ys[i]) < 6 do j += 1 end -- faixas quase iguais viram uma
                    local esq = if i == 1 then -sw else (xs[i - 1] + xs[i]) / 2
                    local dir = if j == n then sw * 2 else (xs[j] + xs[j + 1]) / 2
                    esq, dir = math.max(esq, 0), math.min(dir, sw)
                    local lim = math.min(ys[i], sh)
                    if lim > 0 and dir > esq then
                        faixa_esq, faixa_dir, faixa_lim = esq, dir, lim
                        vise.ui.push_clip_rect(esq, 0, dir - esq, lim)
                        desenhar_tudo()
                        vise.ui.pop_clip_rect()
                    end
                    i = j + 1
                end
            end
            -- destrocos voando em espiral em volta da base (animados a cada quadro)
            if tor.destrocos > 0.05 then
                local R = tor.largura * 0.5
                local giro = 0.6 + tor.ef * 0.25
                for k = 1, 70 do
                    local s1 = (k * 0.6180339) % 1
                    local s2 = (k * 0.4142135) % 1
                    local s3 = (k * 0.7320508) % 1
                    local ang = s1 * 6.2832 + tr * (1.2 + 2.2 * s2) * giro
                    local subida = (s3 + tr * (0.035 + 0.06 * s2)) % 1
                    local alt = subida * subida * (60 + 40 * tor.ef) + 2
                    local r = R * (0.55 + 1.1 * s1) + 6 + alt * 0.2
                    local x = cx + math.cos(ang) * r * ppx
                    local y = chao - alt * ppx
                    if y < limite_em(x) then
                        local frente = 0.5 + 0.5 * math.sin(ang)
                        local a = (0.3 + 0.5 * frente) * tor.destrocos * vis.fa * (1 - subida) * (1 - tor.corda)
                        local tam = math.clamp((0.4 + 1.6 * s3) * ppx, 1.2, 14)
                        ret(x - tam / 2, y - tam / 2, tam, tam * 0.7, 0.21 * tr_, 0.17 * tg_, 0.13 * tb_, a)
                    end
                end
            end
        end
    end

    local s = (sh / 1080) * CFG.escala_hud
    -- o painel so aparece ao apertar e some sozinho; enquanto descansa ou abastece, fica so essa linha
    local an = clamp((hud_ate - agora) / 0.8, 0, 1)
    do
        local lado = ""
        if nec.descansando then lado = T("Descansando...", "Resting...")
        elseif comb.no_carro and comb.abastecendo then
            lado = string.format("%s  %.0f%%", if comb.eletrico then T("Carregando", "Charging") else T("Abastecendo", "Refueling"), comb.nivel)
        end
        if lado ~= "" then hud.lado = lado end
        hud.lado_a = clamp((hud.lado_a or 0) + (if lado ~= "" then 0.08 else -0.08), 0, 1)
    end
    local acar = math.max(an, hud.lado_a)
    if hud.oculto then an, acar = 0, 0 end -- pausa, cutscene, tela preta, carregando
    local EE = DES.E

    local function icone(nome: string, x: number, y: number, tam: number, r: number, g: number, b: number, a: number)
        if EE then EE.icone(nome, x, y, tam, r, g, b, a); return end
        DES.img("leonida_viva/icones/" .. nome .. ".png", x, y, tam, tam, r, g, b, a)
    end
    local function centro(txt: string, tam: number, negrito: boolean?, cx: number, y: number,
        r: number, g: number, b: number, a: number, sombra: boolean?): number
        local w = medir(txt, tam, negrito)
        escrever(cx - w / 2, y, txt, tam, r, g, b, a, negrito, sombra)
        return w
    end
    local function direita(txt: string, tam: number, negrito: boolean?, xr: number, y: number,
        r: number, g: number, b: number, a: number, sombra: boolean?): number
        local w = medir(txt, tam, negrito)
        escrever(xr - w, y, txt, tam, r, g, b, a, negrito, sombra)
        return w
    end
    -- tecla do controle num circulo (como os comandos do RDR2 no canto)
    local function tecla(x: number, y: number, d: number, seta: string, a: number)
        circ(x, y, d, 0.03, 0.03, 0.04, 0.55 * a)
        if EE then EE.anel(x, y, d, math.max(2, math.floor(d * 0.08 + 0.5)), 1, 1, 1, 1, 0.92 * a) end
        local ts = d * 0.56
        centro(seta, ts, true, x + d / 2, y + (d - ts * CAPITAL) / 2 - d * 0.02, 1, 1, 1, a)
    end

    -- (o cartao do topo saiu em 24/12, pedido do usuario: lugar, hora, graus, estacao e o tempo
    -- moram no app Tempo do celular, scripts/leonida_tempo.luau)

    -- (os nucleos de fome, sede, energia e corpo sairam em 24/12, pedido do usuario: o corpo aparece
    -- nas barras de vida e folego do proprio jogo, scripts/lib/leonida_barras.luau)

    -- ------------------------------------------------ painel do canto de baixo, a direita
    -- Um cartao escuro de cantos redondos: a situacao (pesca, acampamento, carro, casa) e, com o
    -- menu aberto (direcional para baixo), a acao do lugar com a tecla desenhada.
    if acar > 0 then
        local xr = sw - 46 * s
        local yb = sh - 64 * s
        local menu = agora < hud.menu_ate
        local mx: any = nec.mochila
        local info = {}
        local function add(t: string, r: number, g: number, b: number)
            if t ~= nil and t ~= "" then table.insert(info, { t, r, g, b }) end
        end
        if hud.lado_a > 0 then add(hud.lado, 1, 1, 1) end
        if an > 0 then
            add(campo.txt, 1, 0.84, 0.55)
            if comb.no_carro and not comb.abastecendo then
                add(string.format(if comb.eletrico then T("Bateria %.0f%%", "Battery %.0f%%") else T("Combustível %.0f%%", "Fuel %.0f%%"), comb.nivel),
                    1, if comb.nivel < 15 then 0.55 else 0.92, if comb.nivel < 15 then 0.4 else 0.85)
                add(campo.carro_txt, 0.95, 0.85, 0.55)
            end
            add(casa_txt, 0.62, 1, 0.68)
        end
        if menu then
            local extras = {}
            if (mx.carne or 0) > 0 then table.insert(extras, string.format(T("carne crua %d", "raw meat %d"), mx.carne)) end
            if (mx.peixe or 0) > 0 then table.insert(extras, string.format(T("peixe cru %d", "raw fish %d"), mx.peixe)) end
            local assados = (mx.carne_assada or 0) + (mx.peixe_assado or 0)
            if assados > 0 then table.insert(extras, string.format(T("assado %d", "grilled %d"), assados)) end
            if #extras > 0 then add(T("Mochila: ", "Backpack: ") .. table.concat(extras, "  \u{00B7}  "), 0.95, 0.86, 0.68) end
        end
        -- acoes (segurar a seta; o anel da tecla enche enquanto segura)
        local acoes = {}
        if menu and campo.acao ~= "" then
            local ac = campo.acao
            if INGLES then
                local ACAO_EN = { dormir = "sleep", ["parar de pescar"] = "stop fishing", pescar = "fish", acampar = "camp" }
                ac = (ACAO_EN :: any)[ac] or ac
            end
            ac = string.upper(string.sub(ac, 1, 1)) .. string.sub(ac, 2) .. T("  (segure)", "  (hold)")
            table.insert(acoes, { ac, "\u{2193}", hud.baixo_prog or 0 })
        end
        if menu and campo.fogo_aqui then
            table.insert(acoes, { T("Apagar fogueira  (segure)", "Put out fire  (hold)"), "\u{2190}", hud.esq_prog or 0 })
        end
        local ac = if #acoes > 0 then "x" else ""
        if #info > 0 or ac ~= "" then
            local ti, lh, pad = 13.5 * s, 22 * s, 14 * s
            local dk, tc = 24 * s, 14.5 * s
            local larg = 0
            for _, l in ipairs(info) do larg = math.max(larg, medir(l[1], ti, false)) end
            for _, a in ipairs(acoes) do larg = math.max(larg, medir(a[1], tc, true) + dk + 16 * s) end
            larg = math.max(larg, 150 * s)
            local sep = if ac ~= "" and #info > 0 then 12 * s else 0
            local h = pad * 2 + (if #info > 0 then (#info - 1) * lh + ti * CAPITAL else 0)
                + (if #acoes > 0 then #acoes * dk + (#acoes - 1) * 8 * s + sep else 0)
            local x0, y0 = xr - larg - pad, yb - h
            caixa(x0, y0, larg + pad * 2, h, 10 * s, 0.02, 0.025, 0.04, 0.66 * acar)
            -- filete claro no topo do cartao
            if EE then EE.linha_h(x0 + 10 * s, y0, larg + pad * 2 - 20 * s, math.max(1, 1.5 * s), 1, 1, 1, 0.28 * acar) end
            local y = y0 + pad
            for _, l in ipairs(info) do
                direita(l[1], ti, false, xr, y, l[2], l[3], l[4], 0.97 * acar, false)
                y += lh
            end
            if ac ~= "" then
                if #info > 0 then
                    y += sep - lh + ti * CAPITAL
                    if EE then EE.linha_h(x0 + pad, y - sep / 2, larg, math.max(1, s), 1, 1, 1, 0.18 * an) end
                end
                for k, a in ipairs(acoes) do
                    tecla(xr - dk, y, dk, a[2], an)
                    -- anel dourado enchendo enquanto segura a seta
                    if a[3] > 0 and EE then
                        EE.anel(xr - dk, y, dk, math.max(2, math.floor(dk * 0.12 + 0.5)), a[3], 1, 0.82, 0.30, an)
                    end
                    direita(a[1], tc, true, xr - dk - 10 * s, y + (dk - tc * CAPITAL) / 2, 1, 1, 1, an, false)
                    if k < #acoes then y += dk + 8 * s end
                end
            end
        end
    end

    -- ------------------------------------------------ avisos: cartoes no canto direito, abaixo dos graus
    local cw = 430 * s
    local ay = 146 * s
    local tt, tb, lh = 15 * s, 17 * s, 21 * s
    for _, av in ipairs(avisos) do
        if av.ate > agora and not hud.oculto then
            local titulo, corpo = "", av.texto
            local pos2 = string.find(av.texto, ": ", 1, true)
            if pos2 and pos2 < 40 then
                titulo = string.sub(av.texto, 1, pos2 - 1)
                corpo = string.gsub(string.sub(av.texto, pos2 + 2), "^%l", string.upper) -- com titulo em cima, a frase comeca com maiuscula
            end
            local linhas = quebrar(corpo, cw - 74 * s, tt)
            local ch = 22 * s + (if titulo ~= "" then 26 * s else 0) + #linhas * lh
            local fade = clamp((av.ate - agora) / 0.6, 0, 1)
            local cx = sw - cw - 24 * s
            caixa(cx, ay, cw, ch, 12 * s, 0.02, 0.02, 0.04, 0.78 * fade)
            ret(cx + 10 * s, ay + 12 * s, 3 * s, ch - 24 * s, av.r, av.g, av.b, 0.95 * fade)
            icone("alerta", cx + 22 * s, ay + 11 * s, 22 * s, av.r, av.g, av.b, fade)
            local ty = ay + 15 * s
            if titulo ~= "" then
                escrever(cx + 56 * s, ty, titulo, tb, av.r, av.g, av.b, fade, true)
                ty += 26 * s
            end
            for _, ln in ipairs(linhas) do
                escrever(cx + 56 * s, ty, ln, tt, 0.94, 0.94, 0.96, fade)
                ty += lh
            end
            ay += ch + 10 * s
        end
    end

    -- ------------------------------------------------ boletim do tempo
    if hud.mostrar_boletim and agora < hud.ate_boletim and not hud.oculto then
        local bw = 720 * s
        local bt, blh = 15 * s, 23 * s
        local linhas = {}
        for i, l in ipairs(hud.boletim) do
            if i > 1 then
                for _, q in ipairs(quebrar(l, bw - 48 * s, bt)) do table.insert(linhas, q) end
            end
        end
        local bh = 64 * s + #linhas * blh
        local bxp, byp = (sw - bw) / 2, 250 * s
        caixa(bxp, byp, bw, bh, 16 * s, 0.02, 0.03, 0.06, 0.84)
        icone("tempestade", bxp + 20 * s, byp + 14 * s, 26 * s, 0.70, 0.75, 1.0, 1)
        escrever(bxp + 56 * s, byp + 20 * s, hud.boletim[1] or T("BOLETIM", "REPORT"), 19 * s, 1, 1, 1, 1, true)
        for i, l in ipairs(linhas) do
            escrever(bxp + 24 * s, byp + 56 * s + (i - 1) * blh, l, bt, 0.86, 0.90, 0.96, 1)
        end
    end
end
-- protegido: um valor inesperado nunca desliga o HUD (o erro vai para o log uma vez).
-- O VISE corta (e desliga) uma chamada de desenho que passa do tempo dele; com o jogo pesado
-- (10-15 FPS, visto em 13/12) isso aconteceu. O passo confere o sinal DES.hud_vivo e, se o
-- desenho parou, registra de novo (so a ultima geracao desenha: nunca desenha duas vezes).
DES.hud_fn = function()
    DES.hud_vivo = agora
    local t0 = if cpu then cpu() else 0
    -- o motor nasce no passo seguinte ao primeiro quadro desenhado; ate la nada e desenhado
    if DES.E == nil and not DES.motor.falhou then return end
    if DES.E then DES.E.quadro() end
    -- jogo pausado (menu, mapa): o passo do script para; o desenho continua. Some com o HUD.
    hud.oculto = hud.oculto_nat or (cpu ~= nil and hud.tick_real > 0 and (cpu :: any)() - hud.tick_real > 2.0)
    local ok, e = pcall(desenhar_hud)
    if DES.E then pcall(DES.E.fim) end
    -- dormindo ao relento: a tela escurece e clareia; sem dormir ha muito tempo: os olhos fecham sozinhos
    local escuro = math.max(campo.escuro, campo.piscada or 0)
    if escuro > 0.001 then
        pcall(function()
            local sw, sh = vise.ui.viewport_size()
            if sw <= 0 then sw, sh = 1920, 1080 end
            ret(0, 0, sw, sh, 0, 0, 0, clamp(escuro, 0, 1))
        end)
    end
    if cpu and agora < hud_ate and not hud.oculto then
        local ms = (cpu() - t0) * 1000
        hud.ms_soma += ms
        hud.ms_n += 1
        if ms > hud.ms_pico then hud.ms_pico = ms end
    end
    if not ok and erro_texto == nil then erro_texto = "desenho: " .. tostring(e) end
end
function DES.registrar_hud(): boolean
    DES.hud_ger = (DES.hud_ger or 0) + 1
    local minha = DES.hud_ger
    return (pcall(vise.ui.on_hud, function()
        if minha == DES.hud_ger then DES.hud_fn() end
    end))
end
DES.registrar_hud()

end

-- ============================================================================
-- Loop principal
-- ============================================================================

local inicializado, tecla_apertada, botao_apertado, apertou
do
inicializado = false
-- teclas: teclado numerico (com Num Lock ligado), OU Alt + numero de cima (qualquer
-- teclado, mesmo sem teclado numerico)
local DIGITO = { descansar = "3", casa = "5",
    vender_casa = "6", teste = "7", boletim = "8",
    acampar = "EQUALS", pescar = "MINUS", binoculo = "PERIOD", sobrevivencia = "S", apagar = "SLASH" } -- Alt + tecla (notebook sem teclado numerico)
local ATALHO: any = {} -- sem atalho direto: F5-F10 sao do launcher, F11 costuma ser tela cheia e F12 e a prancha do Surfnida
-- deteccao propria do "acabou de apertar" (alem da do VISE): compara se a tecla esta
-- pressionada agora e nao estava no passo anterior. Mais robusta quando o script roda
-- poucas vezes por segundo.
local antes: { [string]: boolean } = {}
local function borda(nome: string): boolean
    local baixo = false
    pcall(function() baixo = vise.input.is_down(nome) == true end)
    local era = antes[nome] == true
    antes[nome] = baixo
    return baixo and not era
end
function tecla_apertada(nome: string?): boolean
    if nome == nil then return false end
    local jp = false
    pcall(function() jp = vise.input.just_pressed(nome) == true end)
    local b = borda(nome)
    return jp or b
end
local antes_pad: { [string]: boolean } = {}
function botao_apertado(nome: string, silencioso: boolean?): boolean
    local jp, baixo = false, false
    pcall(function() jp = vise.input.pad_just_pressed(nome) == true end)
    pcall(function() baixo = vise.input.pad_is_down(nome) == true end)
    local era = antes_pad[nome] == true
    antes_pad[nome] = baixo
    local ok = jp or (baixo and not era)
    if ok and not silencioso then log("botao: " .. nome) end
    return ok
end
local function alt_baixo(): boolean -- Alt (o Ctrl agacha no jogo)
    local c = false
    pcall(function() c = vise.input.is_down("ALT") == true end)
    return c
end
function apertou(acao: string): boolean
    local tecla = (CFG.teclas :: any)[acao]
    local a = tecla_apertada(tecla)
    local b = tecla_apertada(ATALHO[acao])
    local c = tecla_apertada(DIGITO[acao]) and alt_baixo()
    local ok = a or b or c
    if ok then log("tecla: " .. acao) end
    return ok
end
end

local casas_carregadas = false
local prox_status = 15.0
local prox_minuto = 0.0
local prox_lento = 0.0

-- ============================================================================
-- Extras: app Tempo no celular, alertas no celular, opcoes no menu do jogo, tempestades no
-- mapa, furacao mais forte, sol forte e mosquitos (scripts/lib/leonida_extras.luau)
-- ============================================================================
local extras: any = nil
do
    local ok, r = pcall(require, "leonida_extras")
    if ok and type(r) == "function" then
        local ok2, e = pcall(r, {
            CFG = CFG, met = met, cal = cal, sc = sc, tor = tor, furacao = furacao, nec = nec, hud = hud, gps = gps,
            pos = pos, TEMPOS = TEMPOS, NORMAIS = NORMAIS, ganchos = ganchos,
            agora = function() return agora end, log = log, avisar = avisar, nat = nat, T = T, L = L,
            clamp = clamp, em_veiculo = em_veiculo, veiculo_do = veiculo_do, abrigado = abrigado,
            nivel_chuva = nivel_chuva, direcao_cardinal = direcao_cardinal, hora_minuto = hora_minuto,
            salvar_necessidades = salvar_necessidades,
        })
        if ok2 and type(e) == "table" then
            extras = e
            ganchos.alerta = e.alerta
            log("extras: carregados (celular, opcoes do jogo, mapa, furacao, Florida)")
        else
            log("AVISO: extras nao iniciaram: " .. tostring(e))
        end
    else
        log("AVISO: extras nao carregaram (falta scripts/lib/leonida_extras.luau?): " .. tostring(r))
    end
end

-- ============================================================================
-- Realismo: previsao do tempo (o roteiro de cada dia), mundo (trovao, molhado, pista, vento,
-- furacao) e corpo (sono, gripe, comida estragada, cafe, alcool, carro no sol).
-- Cada um num arquivo de scripts/lib; se faltar um, o resto do mod continua.
-- ============================================================================
do
    local contexto = {
        CFG = CFG, INGLES = INGLES, met = met, cal = cal, sc = sc, tor = tor, furacao = furacao, nec = nec, hud = hud,
        gps = gps, pos = pos, campo = campo, cam = cam, clima = clima, vento_ctl = vento_ctl, ganchos = ganchos,
        TEMPOS = TEMPOS, NORMAIS = NORMAIS, NIVEL_CEU = NIVEL_CEU,
        agora = function() return agora end, dia_semana = function() return dia_semana end,
        log = log, avisar = avisar, nat = nat, chamar = chamar, F = F, id = id, T = T, L = L, clamp = clamp, lerp = lerp,
        aplicar_tempo = aplicar_tempo, definir_vento = definir_vento, mar = mar, nivel_chuva = nivel_chuva,
        direcao_cardinal = direcao_cardinal, em_veiculo = em_veiculo, veiculo_do = veiculo_do, abrigado = abrigado,
        em_casa_propria = em_casa_propria, na_agua = na_agua, vetor_vel = vetor_vel, por_vel = por_vel,
        velocidade = velocidade,
        EF = EF, ferir = ferir, lataria = lataria, por_lataria = por_lataria, tremer = tremer, todos_fogem = todos_fogem,
        poco_gravidade = poco_gravidade, apagar_poco = apagar_poco, relampago = relampago, ler_camera = ler_camera,
        hora_minuto = hora_minuto, nome_granizo = nome_granizo, dentro_de_casa = dentro_de_casa,
        aviso_do_jogo = aviso_do_jogo, a_pe = a_pe, vida = vida, vida_max = vida_max, vis = vis,
    }
    local function ligar(nome: string, onde: string, ok: boolean, r: any)
        if ok and type(r) == "function" then ok, r = pcall(r, contexto) end
        if ok and type(r) == "table" then
            ganchos[onde] = r
            log(nome .. ": carregado")
        else
            log("AVISO: " .. nome .. " nao carregou: " .. tostring(r))
        end
    end
    ligar("leonida_previsao", "prev", pcall(require, "leonida_previsao"))
    ligar("leonida_realismo", "real", pcall(require, "leonida_realismo"))
    ligar("leonida_corpo", "corpo", pcall(require, "leonida_corpo"))
    ligar("leonida_barras", "barras", pcall(require, "leonida_barras"))
    ligar("leonida_tornado", "tor", pcall(require, "leonida_tornado"))
    if ganchos.real then ganchos.raio = ganchos.real.raio end
    local okE, criarE = pcall(require, "leonida_emocao")
    if okE and type(criarE) == "function" then ganchos.Em = (criarE :: any)({ nat = nat, agora = function() return agora end }) end
    vise.events.on("leonida:gesto", function(m)
        if ganchos.Em and type(m) == "table" and type(m.nome) == "string" then
            ganchos.quer_gesto = { nome = m.nome, ate = agora + (tonumber(m.espera) or 1.5), quieto = tonumber(m.quieto) or 3 }
        end
    end)
    -- o que os outros scripts do mod (sentidos, moradores) perguntam em "leonida.estado"
    if ganchos.prev then
        ganchos.prev.campos = {
            passo = function() return nec.passo or 1 end,
            abrigado = function() return vis.abrigado end,
            em_casa = function() return em_casa_propria() or (vis.abrigado == true and loja.tipo == "casa" and loja.dist < 40) end, -- as casas da historia tambem sao dele
            no_mato = function() return campo.no_mato == true end,
            missao = function() return ganchos.missao == true end,
            corpo = function() return nec.corpo end,
            energia = function() return nec.energia end,
            sede = function() return nec.sede end,
            fome = function() return nec.fome end,
            roupa = function() return nec.roupa end,
            sobrevivencia = function() return CFG.necessidades == true end,
            pista = function() return if ganchos.real then ganchos.real.pista.agua else 0 end,
            vibrar = function() return CFG.vibrar_controle end,
            roupa_auto = function() return CFG.roupa_do_tempo end,
            sons = function() return CFG.sons end,
            loja = function() return loja.dist end,
            loja_tipo = function() return loja.tipo end,
            rua = function() return gps.rua end,
            parado = function() return nec.relogio_parado end,
            animando = function() return nec.animacao_do_mod or nec.descansando or inter.ativo end,
            cara = function() return if ganchos.barras then ganchos.barras.cara else nil end,
            tremendo = function() return ganchos.tremor ~= nil or (ganchos.corpo ~= nil and ganchos.corpo.tremendo == true) end,
            alcool = function() return if ganchos.corpo then ganchos.corpo.saude.alcool else 0 end,
            fogo = function() return campo.perto_fogo == true end,
            escuro = function() return ganchos.tor ~= nil and ganchos.tor.escuro() end,
            pode_morrer = function() return CFG.morte_por_necessidades == true end,
            carro = function() return if not comb.no_carro then "" elseif comb.eletrico then "eletrico" else "carro" end,
            tanque = function() return comb.nivel end,
            posto = function() return loja.posto_dist end,
            comeu = function() return agora - (ganchos.comeu_em or -1e9) end, -- segundos desde a ultima comida ou bebida (e desde o ultimo kit medico)
            kit = function() return agora - (ganchos.kit_em or -1e9) end,
        }
    end
end

vise.on_unload(function(_motivo)
    pcall(salvar_necessidades)
    pcall(function() campo.limpar() end)
    if extras then pcall(extras.limpar) end
    for _, m in ipairs({ "tor", "barras", "corpo", "real", "prev" }) do ganchos.rodar(m, "limpar") end
end)

-- ============================================================================
-- Suor (o jogo mostra o personagem suado) e raios caindo de verdade nas tempestades
-- ============================================================================
local atualizar_suor: (any, number) -> ()
local atualizar_raios: (any, number, number, number, number) -> ()
do
    local suor = { nivel = 0.0, aplicado = -1.0 }
    local F_SUOR = { F("h,f32->", id) }
    function atualizar_suor(jog, dt: number)
        if not CFG.suor or not CFG.necessidades then return end
        -- corpo quente (calor + esforco) faz suar; ar-condicionado (casa/carro) e agua secam
        local alvo = clamp((nec.corpo - 37.0) * 75, 0, 100) + clamp((met.sensacao - 31) * 4, 0, 35)
        if vis.abrigado or em_veiculo(jog) then alvo *= 0.25 end
        if na_agua(jog) then alvo = 0 end
        alvo = clamp(alvo, 0, 100)
        local k = clamp(dt / (if alvo > suor.nivel then 45 else 150), 0, 1) -- sua rapido, seca devagar
        suor.nivel += (alvo - suor.nivel) * k
        if math.abs(suor.nivel - suor.aplicado) >= 2 then
            suor.aplicado = suor.nivel
            chamar("PED::SET_PED_SWEAT", F_SUOR, jog, suor.nivel)
        end
    end
    local perto_ate = 0.0
    function atualizar_raios(jog, px: number, py: number, pz: number, dt: number)
        if not CFG.raios then return end
        local escuro = clima.t >= 0.7 and (NIVEL_CEU[clima.tela] or 0) >= 4
        if not escuro then return end
        local nucleo = sc.ativa and sc.dist < 6000
        if not chance(dt / (if nucleo then 7 else 18)) then return end
        -- de vez em quando um cai bem perto (so se voce estiver no descampado)
        local fora = not vis.abrigado and not em_veiculo(jog)
        local perto = fora and agora >= perto_ate and chance(if nucleo then 0.012 else 0.006) -- raro, como na vida real
        local ang = aleatorio() * 6.2832
        local r = if perto then 14 + aleatorio() * 26 else 150 + aleatorio() ^ 2 * 1400
        local x, y = px + math.cos(ang) * r, py + math.sin(ang) * r
        nat("MISC::_FORCE_LIGHTNING_STRIKE_AT_COORDS", "v3->", x, y, pz)
        relampago(x, y)
        if perto then
            perto_ate = agora + 90
            if r < 18 then
                ferir(jog, 0.25, CFG.desastres_podem_matar) -- a descarga se espalha pelo chao
                avisar(string.format(T("Um raio caiu a %.0f m de voc\u{00EA}! Saia do descampado.", "Lightning struck %.0f m from you! Get out of the open."), r), 1, 0.85, 0.3, 7)
            else
                avisar(string.format(T("Raio caiu a %.0f m! Procure abrigo (dentro do carro tamb\u{00E9}m protege).", "Lightning struck %.0f m away! Take shelter (being inside a car also protects you)."), r), 1, 0.85, 0.3, 6)
            end
            log(string.format("raio perto: %.0f m", r))
        end
    end
end

-- ============================================================================
-- Vida ao ar livre (acampamento, caca, pesca, binoculo, sujeira do corpo e do carro):
-- scripts/lib/leonida_ar_livre.luau. Recebe daqui as funcoes e tabelas que usa.
-- ============================================================================
do
    local ok, r = pcall(require, "leonida_ar_livre")
    if ok and type(r) == "function" then
        local ok2, e = pcall(r, {
            campo = campo, CFG = CFG, FORMAS = FORMAS, BASE = BASE, cam = cam, vis = vis, met = met, hud = hud,
            loja = loja, gps = gps, cal = cal, tor = tor, nec = nec, ganchos = ganchos,
            agora = function() return agora end,
            chamar = chamar, nat = nat, F = F, id = id, avisar = avisar, log = log, coords = coords, T = T, L = L,
            velocidade = velocidade, existe = existe, a_pe = a_pe, em_veiculo = em_veiculo, na_agua = na_agua,
            dentro_de_casa = dentro_de_casa, em_casa_propria = em_casa_propria, em_cenario = em_cenario,
            veiculo_do = veiculo_do, hora_minuto = hora_minuto, nivel_chuva = nivel_chuva,
            direcao_cardinal = direcao_cardinal, salvar_necessidades = salvar_necessidades,
            aleatorio = aleatorio, chance = chance, clamp = clamp,
        })
        if ok2 then
            log("vida ao ar livre: carregada")
        else
            log("AVISO: vida ao ar livre nao iniciou: " .. tostring(e))
        end
    else
        log("AVISO: vida ao ar livre nao carregou (falta scripts/lib/leonida_ar_livre.luau?): " .. tostring(r))
    end
end

-- Dormir na cama do jogo (ou qualquer pulo de tempo): o relogio do jogo anda 1 minuto a
-- cada 5 s; um salto de 1 h ou mais em poucos segundos e sono / tempo pulado.
local sono_ctl = { ultimo_min = -1, ultimo_real = 0.0 }
local function tempo_pulado(jog, horas: number)
    horas = clamp(horas, 0, 24)
    local em_casa = em_casa_propria() or dentro_de_casa(jog)
    local acampado = campo.dormiu_acampado()
    local k = if em_casa or acampado then 0.5 else 1.0 -- dormindo o corpo gasta menos
    nec.fome = clamp(nec.fome - horas * 2.5 * k, 3, 100)
    nec.sede = clamp(nec.sede - horas * 3.5 * k, 3, 100)
    local como = "fora de casa"
    if acampado then
        como = "acampado"
        nec.energia = clamp(nec.energia + horas * 11, 0, 100)
        nec.corpo = 36.8
        nec.descansando = false
        campo.sujeira = clamp(campo.sujeira + horas * 1.5, 0, 100)
        avisar(string.format(T("Voc\u{00EA} dormiu %.0f h ao relento, perto da fogueira. Acordou com fome e sede.", "You slept %.0f h outdoors by the campfire. You woke up hungry and thirsty."), horas),
            0.7, 0.9, 1, 7)
    elseif em_casa then
        if em_casa_propria() then campo.banho(jog, nil) end -- banho antes de deitar
        como = "dormiu"
        nec.energia = clamp(nec.energia + horas * 13, 0, 100)
        nec.corpo = 36.8
        nec.descansando = false
        avisar(string.format(T("Voc\u{00EA} dormiu %.0f h: energia recuperada. Acordou com mais fome e sede.", "You slept %.0f h: energy restored. You woke up hungrier and thirstier."), horas), 0.7, 0.9, 1, 7)
    else
        avisar(string.format(T("Passaram %.0f h.", "%.0f h went by."), horas), 0.8, 0.8, 0.8, 5)
    end
    if em_casa or acampado then nec.molhado = 0 end
    ganchos.rodar("corpo", "dormiu", horas, em_casa or acampado)
    ganchos.rodar("barras", "dormiu", horas, em_casa or acampado)
    pcall(vise.events.emit, "leonida:acordou", { casa = em_casa, horas = horas })
    salvar_necessidades()
    log(string.format("tempo pulado: %.1f h (%s) -> fome %.0f sede %.0f energia %.0f", horas, como, nec.fome, nec.sede, nec.energia))
end

-- ============================================================================
-- O que vem do proprio jogo: roupa vestida e itens do inventario usados
-- ============================================================================
local mundo: any = { roupa_prox = 20.0, -- 1a leitura depois da enxurrada de "testando" do inicio (o log tem limite por passo)
    roupa_log = "", vistos = {}, falhou_item = false }
do
    local function i32(h: number): number
        h = h % 4294967296
        if h >= 2147483648 then h -= 4294967296 end
        return h
    end
    local CAT = i32(vise.joaat("pedappearance"))
    -- etiquetas e categorias de roupa do proprio jogo (as que nao existirem so dao "nao")
    local PESADA = { "jacket", "jackets", "coat", "coats", "hoodie", "hoodies", "sweater", "sweaters",
        "puffer", "winter", "outerwear", "parka", "cardigan" }
    local MEDIA = { "suit", "suits", "long_sleeve", "longsleeve", "blazer", "jeans", "trousers" }
    local LEVE = { "swimwear", "swimsuit", "tanktops", "tanktop", "shorts", "bikini" }
    local function veste(jog, nomes: { string }): string?
        for _, n in ipairs(nomes) do
            local h = i32(vise.joaat(n))
            local ok, r = nat("PED::_IS_PED_WEARING_ITEM_WITH_TAG", "h,i32,i32->b", jog, CAT, h)
            if ok and r == true then return n end
            local ok2, r2 = nat("PED::_IS_PED_WEARING_ITEM_IN_CATEGORY", "h,i32->b", jog, h)
            if ok2 and r2 == true then return n end
        end
        return nil
    end
    -- as pecas que o proprio jogo diz que alguem veste e quanto cada uma aquece (a leitura mora em scripts/lib/leonida_vestes.luau)
    local okv, Vestes = pcall(function() return require("leonida_vestes")(nat) end)
    function mundo.pecas(h: any): (number?, string) -- quanto a roupa aquece (nil = o jogo nao disse) e o que e
        if not okv then return nil, "" end
        return Vestes.pecas(h, true)
    end
    -- a cada 5 s: leve (padrao da Florida), media ou pesada conforme o que esta vestido
    function mundo.ler_roupa(jog)
        if agora < mundo.roupa_prox then return end
        mundo.roupa_prox = agora + 5
        local peso, nomes = mundo.pecas(jog)
        mundo.roupa_peso = peso
        local p = if peso then (if peso >= 2.9 then nomes else nil) else veste(jog, PESADA)
        local m = if p then nil elseif peso then (if peso >= 1.4 then nomes else nil) else veste(jog, MEDIA)
        local l = if p or m then nil elseif peso then nomes else veste(jog, LEVE)
        local nova = if p then 3 elseif m then 2 else 1
        local motivo = p or m or l or "nada de frio"
        if motivo ~= mundo.roupa_log then
            mundo.roupa_log = motivo
            log("roupa lida do jogo: " .. motivo .. " -> " .. ROUPAS[nova].nome)
        end
        if nova ~= nec.roupa then
            nec.roupa = nova
            salvar_necessidades()
        end
    end
    -- comidas e bebidas do proprio jogo (geladeira, loja, maquina, lanchonete, mochila): os codigos, o efeito de cada
    -- uma e a conta gole a gole ficam em scripts/lib/leonida_itens.luau
    local mao: any = nil
    do
        local ok, r = pcall(require, "leonida_itens")
        local ok2, _, nova = pcall(function() return r(T) end)
        if ok and ok2 and type(nova) == "function" then
            mao = nova(nat, {
                viu = function(id: number, e: any)
                    if mundo.vistos[id] then return end
                    mundo.vistos[id] = true
                    log(string.format("item do jogo usado: 0x%08X%s", id,
                        if e then " = " .. e.chave else " (nao e de comer nem de beber, ou e novo: mande o log para incluir)"))
                end,
                gole = function(e: any, parte: number)
                    if e.tipo == "kit" then ganchos.kit_em = agora; return end
                    ganchos.comeu_em = agora -- os ferimentos precisam saber de onde veio a vida
                    if not CFG.necessidades then return end
                    if e.sede then nec.sede = clamp(nec.sede + e.sede * parte, 0, 100) end
                    if e.fome then nec.fome = clamp(nec.fome + e.fome * parte, 0, 100) end
                    if e.energia then nec.energia = clamp(nec.energia + e.energia * parte, 0, 100) end
                    if e.frio then nec.corpo -= e.frio * parte end
                    salvar_necessidades()
                end,
                fim = function(e: any)
                    if e.tipo == "kit" or not CFG.necessidades then return end
                    log("consumo no jogo: " .. e.chave)
                    ganchos.rodar("corpo", "consumiu", e.tipo)
                    ganchos.provou(e.tipo, e)
                end,
            })
        else
            log("AVISO: leonida_itens nao carregou: " .. tostring(if ok then nova else r))
        end
    end
    -- conferido a cada 0,1 s (um gole dura poucos segundos). Uma falha solta (ex.: logo depois
    -- de recarregar, com o personagem ainda nao pronto) nao desliga mais a deteccao: so 100
    -- falhas seguidas. Dois sinais do jogo: tarefa de interacao com item e entidade em interacao.
    local prox_item, falhas_item, diag_item = 0.0, 0, false
    function mundo.itens_do_jogo(jog)
        if not mao or mundo.falhou_item or agora < prox_item then return end
        prox_item = agora + 0.1
        local ok1, r1 = nat("TASK::IS_PED_RUNNING_TASK_ITEM_INTERACTION", "h,b->b", jog, false)
        local ok2, r2 = nat("ENTITY::_IS_ENTITY_IN_ITEM_INTERACTION", "h->b", jog)
        if not ok1 and not ok2 then
            falhas_item += 1
            if falhas_item >= 100 then
                mundo.falhou_item = true
                log("itens do jogo: comandos indisponiveis (100 falhas seguidas)")
            end
            return
        end
        falhas_item = 0
        if not diag_item and agora > 40 then
            diag_item = true
            log(string.format("itens do jogo: deteccao ativa (tarefa %s, entidade %s)", tostring(ok1), tostring(ok2)))
        end
        local id = 0
        if (ok1 and r1 == true) or (ok2 and r2 == true) then
            for _, b in ipairs({ true, false }) do -- primeiro o que esta em uso; depois o que ficou na outra mao
                local okI, item = nat("TASK::GET_ITEM_INTERACTION_ITEM_ID", "h,b->u32", jog, b)
                if okI and type(item) == "number" and item % 4294967296 ~= 0 then id = item % 4294967296; break end
            end
        end
        if mao(jog, agora, id, ok2 and r2 == true) then ganchos.comeu_em = agora end
    end
end

local function passo(dt: number)
    if type(dt) ~= "number" or dt <= 0 or dt > 1 then dt = 1 / 60 end
    agora += dt
    log_restante = 12
    DES.cuidar_motor()
    -- desenho parado ha 3 s com o jogo rodando (o VISE cortou uma chamada lenta): religa.
    -- Espera cada vez mais entre tentativas (10 s, 20 s, 40 s... ate 5 min), porque com o
    -- jogo minimizado o desenho tambem para; volta ao normal quando o desenho anda de novo.
    if DES.hud_vivo ~= nil then
        if agora - DES.hud_vivo < 1 then
            DES.hud_espera = 10
        elseif agora - DES.hud_vivo > 3 and agora >= (DES.hud_religar_em or 0) then
            local espera = DES.hud_espera or 10
            DES.hud_religar_em = agora + espera
            DES.hud_espera = math.min(espera * 2, 300)
            log("HUD: o desenho parou (o VISE corta chamadas lentas); registrado de novo: "
                .. tostring(DES.registrar_hud()))
        end
    end
    if cpu then hud.tick_real = cpu() end -- o desenho usa isto para saber se o jogo esta pausado
    semente = (semente + math.floor(dt * 100000)) % 2147483647
    if not vise.native.available() then return end
    if not inicializado then
        carregar_calendario()
        carregar_necessidades()
        local sv = vise.storage.get("sobrevivencia") -- escolha feita no jogo (Num * / Alt+S / esquerda+direita)
        if type(sv) == "boolean" then CFG.necessidades = sv end
        local rec = vise.storage.get("climas_recusados")
        if type(rec) == "table" then for k, v in pairs(rec) do recusado[k] = v == true end end
        inicializado = true
        log("carregado (versao 2.1, idioma " .. tostring(CFG.idioma) .. ") - painel de acoes: direcional baixo/Alt | segurar baixo: acao do lugar | segurar esquerda: interagir/apagar fogueira | segurar direita: binoculo | esquerda+direita 2 s ou Num*/Alt+S: sobrevivencia | F12 boletim | Num ou Alt: 3 descansar 5/6 casa | Num+/Alt+= acampar, Num-/Alt+- pescar, Num,/Alt+. binoculo | teste: " .. (if CFG.teclas_de_teste then "ligado" else "desligado"))
    end

    local jog = ped_jogador()
    if not jog then return end
    local okp, px, py, pz = coords(jog)
    if not okp then return end
    pos.x, pos.y, pos.z = px, py, pz
    local h, mi = hora_minuto()
    local min_jogo = h * 60 + mi
    if sono_ctl.ultimo_min >= 0 then
        local dm = (min_jogo - sono_ctl.ultimo_min) % 1440
        if dm >= 60 and dm < 1380 and agora - sono_ctl.ultimo_real < 15 then
            if ganchos.prev then ganchos.prev.pulou = agora end -- o ceu da hora nova aparece logo
            if CFG.necessidades then tempo_pulado(jog, dm / 60) end
        end
    end
    -- em missao o mod nao mexe em carro, mar nem interrompe o personagem
    if agora >= (ganchos.prox_missao or 0) then
        ganchos.prox_missao = agora + 2
        pcall(function() ganchos.missao = (vise :: any).story.is_mission_active() == true end)
    end
    sono_ctl.ultimo_min, sono_ctl.ultimo_real = min_jogo, agora
    -- jogo parado de verdade (pausa, minimizado: o passo do mod continua): o cronometro do
    -- proprio jogo (GET_GAME_TIMER) nao anda. Antes era o minuto do relogio, que com o jogo
    -- lento (10-15 FPS) demorava mais de 45 s e pausava a fome sem motivo (log de 13/12).
    local okt, tj = nat("MISC::GET_GAME_TIMER", "->i32")
    local parou
    if okt and type(tj) == "number" then
        if tj ~= nec.relogio_min then nec.relogio_min, nec.relogio_real = tj, agora end
        parou = agora - nec.relogio_real > 3
    else
        if min_jogo ~= nec.relogio_minuto then nec.relogio_minuto, nec.relogio_real = min_jogo, agora end
        parou = agora - nec.relogio_real > 120
    end
    if parou ~= nec.relogio_parado then
        nec.relogio_parado = parou
        log(if parou then "relogio do jogo parado: necessidades em pausa" else "relogio do jogo andando de novo")
    end
    if not casas_carregadas then
        casas_carregadas = true
        carregar_casas()
    end

    local k = CFG.teclas
    -- painel de acoes: direcional para baixo (controle) ou Alt (teclado), como no RDR2
    local pad_baixo = botao_apertado(CFG.botao_revelar)
    local revelar = pad_baixo
    if tecla_apertada(CFG.tecla_revelar) then revelar = true end
    -- so a pe: no carro as setas sao do proprio jogo (radio, farol...), o mod nao interfere
    local a_pe_livre = a_pe(jog) and not em_veiculo(jog)
    -- As acoes do mod no direcional so valem com o personagem livre: parado, sem mirar, com o
    -- controle do jogador ligado e o celular fechado. (13/12: "baixo 2x" disparava a fogueira
    -- enquanto o jogador usava outros menus do jogo que tambem usam o direcional.)
    -- controle_livre: celular fechado, sem mirar, jogo andando (vale tambem para as
    -- teclas do teclado); livre_para_agir: isso + a pe e parado (para as setas do controle)
    local controle_livre = true
    local motivo_preso = ""
    do
        local okid, pid = nat("PLAYER::PLAYER_ID", "->i32")
        if okid and type(pid) == "number" then
            -- (PLAYER::IS_PLAYER_CONTROL_ON nao serve: nesta versao responde "desligado" mesmo
            -- jogando normalmente, visto no log de 13/12; a pausa ja para o passo do mod)
            local okm, mira = nat("PLAYER::IS_PLAYER_FREE_AIMING", "i32->b", pid)
            if okm and mira == true then controle_livre = false; motivo_preso ..= " mirando" end
        end
        pcall(function()
            if (vise :: any).gameui.phone.is_open() == true then controle_livre = false; motivo_preso ..= " celular-aberto" end
        end)
    end
    if nec.relogio_parado then controle_livre = false; motivo_preso ..= " jogo-parado" end
    local livre_para_agir = controle_livre and a_pe_livre and velocidade(jog) < 0.8
    -- diagnostico: registra quando o "livre" muda (no maximo 12 vezes por sessao)
    if agora > 30 and controle_livre ~= hud.diag_livre and (hud.diag_n or 0) < 12 then
        hud.diag_livre = controle_livre
        hud.diag_n = (hud.diag_n or 0) + 1
        log("setas: personagem livre = " .. tostring(controle_livre) .. (if motivo_preso ~= "" then " (" .. motivo_preso .. " )" else ""))
    end
    -- acao do lugar: SEGURAR o direcional para baixo por 1 s (um anel enche na tecla do HUD).
    -- Dormir (fogueira), pescar (beira d'agua) ou acampar (mato). Toques rapidos so mostram o HUD.
    do
        local seg_baixo = false
        pcall(function() seg_baixo = vise.input.pad_is_down(CFG.botao_revelar) == true end)
        if seg_baixo and livre_para_agir then
            if hud.baixo_desde == 0 then hud.baixo_desde = agora end
            local p = (agora - hud.baixo_desde - 0.25) / 1.0 -- 0,25 s de folga: um toque nao conta
            hud.baixo_prog = clamp(p, 0, 1)
            if not hud.baixo_feito and p >= 1 then
                hud.baixo_feito = true
                hud.menu_ate = agora + CFG.hud_segundos
                campo.acao_do_lugar(jog)
            end
        elseif not seg_baixo then
            hud.baixo_desde, hud.baixo_feito, hud.baixo_prog = 0, false, 0
        else
            hud.baixo_desde, hud.baixo_prog = agora, 0 -- segurando mas sem poder agir: recomeca
        end
    end
    if revelar then
        revelar_hud()
        hud.menu_ate = agora + CFG.hud_segundos -- 10 s com os detalhes no canto de baixo
        if not overlay_ok() then
            -- plano B: a camada de desenho parou; mostra as acoes na caixa de dica do proprio jogo
            local acao = if campo.acao ~= "" then campo.acao .. T(" (segure para baixo)", " (hold down)") else hud.linha2
            aviso_do_jogo("tip", hud.linha1, acao, CFG.hud_segundos)
        end
    end
    -- Controle (a seta para cima NAO e usada: ela abre o celular do jogo, visto no log de 13/12).
    -- Comer, beber e roupa NAO tem botao (13/12, pedido do usuario: o copo aparecia e caia):
    -- contam os lugares do mundo (geladeira, maquinas, bar...), os itens do inventario do
    -- proprio jogo e a roupa que o personagem esta vestindo. Ficaram: segurar esquerda =
    -- interagir com o lugar (sentar, encostar; de novo para levantar), segurar direita =
    -- binoculo, esquerda + direita juntos 2 s = modo sobrevivencia.
    local apertou_inter = false
    local seg_esq, seg_dir = false, false
    pcall(function() seg_esq = vise.input.pad_is_down("DPAD_LEFT") == true end)
    pcall(function() seg_dir = vise.input.pad_is_down("DPAD_RIGHT") == true end)
    -- MODO SOBREVIVENCIA liga/desliga: segurar esquerda + direita juntos 2 s (controle),
    -- Num * ou Alt + S (teclado). Fica salvo.
    local trocar_sv = apertou("sobrevivencia")
    if not livre_para_agir then seg_esq, seg_dir = false, false end
    if seg_esq and seg_dir then
        if hud.ambos_desde == 0 then hud.ambos_desde = agora end
        hud.esq_feito, campo.dir_feito = true, true -- nao interage nem abre o binoculo
        if not hud.ambos_feito and agora - hud.ambos_desde >= 2.0 then
            hud.ambos_feito = true
            trocar_sv = true
        end
    else
        hud.ambos_desde, hud.ambos_feito = 0, false
    end
    if trocar_sv then
        CFG.necessidades = not CFG.necessidades
        pcall(vise.storage.set, "sobrevivencia", CFG.necessidades)
        if not CFG.necessidades then nec.msg_estado, nec.descansando = "", false end
        avisar(if CFG.necessidades
            then T("Modo sobrevivência LIGADO: fome, sede, energia e temperatura do corpo contam.",
                "Survival mode ON: hunger, thirst, energy and body temperature count.")
            else T("Modo sobrevivência DESLIGADO: só o clima (fome, sede e energia ficam paradas).",
                "Survival mode OFF: weather only (hunger, thirst and energy are paused)."), 0.8, 0.9, 1, 6)
        log("modo sobrevivencia: " .. (if CFG.necessidades then "ligado" else "desligado"))
    end
    -- segurar esquerda (0,8 s) = interagir; perto da fogueira acesa = apagar a fogueira
    if seg_esq and not seg_dir then
        if hud.esq_desde == 0 then hud.esq_desde = agora end
        hud.esq_prog = clamp((agora - hud.esq_desde) / 0.8, 0, 1)
        if not hud.esq_feito and agora - hud.esq_desde >= 0.8 then
            hud.esq_feito = true
            if campo.fogo_aqui then campo.apagar_fogueira(jog) else apertou_inter = true end
        end
    elseif not seg_esq then
        hud.esq_desde, hud.esq_feito, hud.esq_prog = 0, false, 0
    end
    -- segurar direita = binoculo (so no mato e na praia: na cidade a seta para a direita e de outros mods)
    if seg_dir and not seg_esq and (campo.no_mato ~= false or campo.na_praia == true) then
        if campo.dir_desde == 0 then campo.dir_desde = agora end
        if not campo.dir_feito and agora - campo.dir_desde >= 0.8 then
            campo.dir_feito = true
            campo.binoculo(jog)
        end
    elseif not seg_dir then
        campo.dir_desde, campo.dir_feito = 0, false
    end
    -- teclado: so com o personagem livre (celular fechado, sem mirar, com controle)
    local k_acampar, k_apagar, k_pescar, k_bino = apertou("acampar"), apertou("apagar"), apertou("pescar"), apertou("binoculo")
    local k_inter = tecla_apertada(CFG.tecla_interagir)
    if controle_livre then
        if k_acampar then campo.acampar_ou_dormir(jog) end
        if k_apagar then campo.apagar_fogueira(jog) end
        if k_pescar then campo.pescar(jog) end
        if k_bino then campo.binoculo(jog) end
        if k_inter then apertou_inter = true end
    end
    if apertou_inter then interagir(jog) end
    atualizar_interacao(jog)
    atualizar_reacoes_jogador(jog, h)
    atualizar_reacoes_npcs(jog, h)
    mundo.itens_do_jogo(jog)
    if apertou("casa") and controle_livre then comprar_casa(jog) end
    if apertou("vender_casa") and controle_livre then vender_casa() end
    if apertou("descansar") and controle_livre then
        if velocidade(jog) < 0.5 then
            nec.descansando = not nec.descansando
            avisar(if nec.descansando then T("Descansando (fique parado). Num3 para parar.", "Resting (stay still). Num3 to stop.") else T("Parou de descansar.", "Stopped resting."), 0.7, 0.9, 1, 5)
        else
            avisar(T("Pare de se mexer para descansar.", "Stop moving to rest."), 1, 0.8, 0.5, 4)
        end
    end
    if apertou("boletim") then
        hud.mostrar_boletim = not hud.mostrar_boletim
        hud.ate_boletim = agora + 25
        prox_status = 0 -- registra o estado no log tambem
        if not overlay_ok() then aviso_do_jogo("tip", T("Boletim do tempo", "Weather report"), table.concat(hud.boletim, "\n", 2), 20) end
    end
    -- registro do estado no log (para conferir se tudo esta ligado): 15 s apos carregar e a cada 10 min
    if agora >= prox_status then
        prox_status = agora + 600
        local gu_ok = false
        pcall(function() gu_ok = (vise :: any).gameui.available() == true end)
        log(string.format("status: %d/%d (%s) %02d:%02d tempo=%s %.1fC ur=%.0f%% cape=%.0f stp=%.1f scp=%.1f",
            cal.dia, cal.mes, if cal.proprio then "calendario do mod" else "calendario do jogo", h, mi, met.tempo,
            met.temp, met.ur, met.cape, met.stp, met.scp))
        local txt_desenho = if overlay_ok() then "OK" else "DESLIGADO"
        local txt_ui = if gu_ok then "OK" else "NAO"
        local txt_sc = if sc.ativa then sc.fase else "nao"
        local pad = false
        pcall(function() pad = vise.input.pad_connected() == true end)
        log("status: controle " .. (if pad then "conectado" else "NAO conectado") .. " (o VISE le controles XInput/Xbox)")
        local c_antes, c_depois = clima_do_jogo()
        log("status: clima real do jogo = " .. c_antes .. " -> " .. c_depois .. " | chuva " .. string.format("%.2f", nivel_chuva()))
        log(string.format("status: HUD = %.1f C, sensacao %.1f C, umidade %.0f%%, orvalho %.1f C, vento %.0f km/h (jogo %.0f, piso do mod %.0f), pressao %.0f hPa, tempo %s",
            met.temp, met.sensacao, met.ur, met.orvalho, hud.vento, vento_atual() * 3.6, vento_ctl.atual * 3.6, met.pressao, hud.nome_tempo))
        log(string.format("status: desenho=%s ui_do_jogo=%s fome=%.0f sede=%.0f energia=%.0f corpo=%.1f casas=%d supercelula=%s",
            txt_desenho, txt_ui, nec.fome, nec.sede, nec.energia, nec.corpo, #casas, txt_sc))
    end
    if CFG.teclas_de_teste and CFG.tempo_severo and apertou("teste") then
        if sc.ativa then
            ganchos.rodar("tor", "cancelar", tor.ativo and tor.toque_em > 0) -- com vistoria, se ja tinha tocado o chao
            avisar(T("Teste encerrado.", "Test ended."), 0.8, 0.8, 0.8, 4)
        else
            ganchos.rodar("tor", "criar", px, py, true)
            local km = string.format("%.1f", (sc :: any).longe or 1)
            local o_que = if (sc :: any).origem == "tromba" then T("tromba-d'água", "waterspout") else string.format(T("tornado F%d", "F%d tornado"), sc.ef)
            avisar(string.format(T("TESTE: %s nascendo na sua frente, a uns %s km. Aperte de novo para encerrar.",
                "TEST: %s forming in front of you, about %s km away. Press again to end it."), o_que, if INGLES then km else (string.gsub(km, "%.", ","))), 0.8, 0.8, 1, 9)
        end
    end

    atualizar_calendario(h)
    atualizar_meteorologia(h, mi, pz, dt)

    if CFG.diretor_de_clima and h ~= diretor.ultima_hora then
        if diretor.ultima_hora == -1 then
            -- comeco (abrir o jogo / recarregar o mod): continua o tempo guardado do mesmo dia
            -- (ou escolhe um), sempre misturando devagar a partir do ceu que esta na tela.
            -- Antes partia de "limpo" em 5 s: o ceu escuro sumia de repente.
            local guardado = vise.storage.get("clima_atual")
            local inicio = nil
            if type(guardado) == "table" and type(guardado.tempo) == "string" and TEMPOS[guardado.tempo]
                and type(guardado.dia) == "number" and math.abs(guardado.dia - cal.ano_dia) <= 1 then
                inicio = guardado.tempo
                -- tempestade, granizo e furacao dependem de uma supercelula/furacao ativo: viram chuva
                if inicio == "thunder" or inicio == "hail" or (inicio == "hurricane" and not furacao.ativo) then inicio = "rain" end
            end
            local tem, do_roteiro = ganchos.rodar("prev", "hora", h, true)
            if tem and TEMPOS[do_roteiro] then
                inicio = do_roteiro -- a hora do roteiro do dia
            elseif inicio == nil then
                met.tempo = "clear"
                inicio = escolher_tempo(h)
            end
            met.tempo = inicio
            clima.tela = inicio
            mudar_clima(inicio, 60)
            log("tempo -> " .. inicio .. " (inicio: misturando a partir do ceu atual)")
            diretor.pular_escolha = true -- a primeira hora ja escolheu: nao sorteia de novo agora
        end
        diretor.ultima_hora = h
        hora_do_diretor(h, px, py)
    end
    if agora >= prox_minuto then
        prox_minuto = agora + 60
        ler_dia_semana()
        if CFG.diretor_de_clima then ganchos.rodar("tor", "minuto", px, py) end
    end

    if not sc.ativa and (met.tempo == "thunder" or met.tempo == "hurricane") and clima.t >= 0.7 and chance(dt / 25) then
        relampago()
    end
    -- roteiro do dia: vento (com direcao e rajadas), ondas e chuva acumulada
    if CFG.diretor_de_clima then ganchos.rodar("prev", "passo", h + mi / 60, dt, ganchos.missao == true) end
    -- acabou a supercelula: volta ao roteiro sem esperar a proxima hora
    if ganchos.prev and CFG.diretor_de_clima then
        if sc.ativa then diretor.teve_sc = agora
        elseif diretor.teve_sc and agora - diretor.teve_sc > 150 then
            diretor.teve_sc = nil
            ganchos.rodar("prev", "hora", h)
        end
    end

    -- clima do mod desligado no menu do jogo: devolve o ceu ao proprio jogo (uma vez) e para
    if CFG.diretor_de_clima then
        segurar_clima(dt) -- mantem o clima do mod (o jogo tenta desfazer)
        diretor.devolvido = false
    elseif not diretor.devolvido then
        diretor.devolvido = true
        nat("MISC::CLEAR_OVERRIDE_WEATHER", "->")
        nat("MISC::CLEAR_WEATHER_TYPE_PERSIST", "->")
        nat("MISC::_SET_WEATHER_TYPE_FROZEN", "b->", false)
        nat("MISC::_CLEAR_PUDDLE_LEVEL_OVERRIDE", "->")
        nat("MISC::SET_WIND_SPEED", "f32->", -1.0)
        clima.ativo = false
        diretor.ultima_hora = -1 -- ao religar, recomeca misturando a partir do ceu do jogo
        clima.sincronizado = false
        log("clima do mod desligado: o ceu e do proprio jogo")
    end
    if CFG.diretor_de_clima then suavizar_vento(dt) end
    ganchos.rodar("real", "passo", jog, pz, dt)
    ganchos.rodar("corpo", "visual", dt)
    atualizar_raios(jog, px, py, pz, dt)
    atualizar_combustivel(jog, dt)
    do -- vida ao ar livre isolada: um erro nela nao para o resto (HUD, clima...)
        local okc, ec = pcall(campo.passo, jog, px, py, pz, h, dt)
        if not okc then
            campo.erros += 1
            if campo.erros <= 3 or campo.erros % 600 == 0 then log("erro na vida ao ar livre: " .. tostring(ec)) end
        end
    end
    if extras then
        local oke, ee = pcall(extras.passo, jog, pz, dt)
        if not oke then
            extras.erros += 1
            if extras.erros <= 3 or extras.erros % 600 == 0 then log("erro nos extras: " .. tostring(ee)) end
        end
    end
    ganchos.rodar("tor", "passo", dt, jog, px, py, pz)
    atualizar_granizo(dt, jog)
    atualizar_visual(pz)
    atualizar_oclusao(jog)
    if erro_texto ~= nil and erro_texto ~= "" then
        log("erro no texto do HUD: " .. erro_texto)
        erro_texto = ""
    end
    -- custo do desenho do HUD (para conferir o FPS): a cada 60 s com o HUD aberto
    if hud.ms_n >= 120 and agora >= hud.ms_log then
        hud.ms_log = agora + 60
        local q = hud.ms_n
        log(string.format("HUD aberto: desenho medio %.2f ms por quadro (pico %.2f ms, %d quadros) | por quadro: %.0f imagens (%.2f ms), %.0f formas, %.0f pedacos de canvas | atlas %d (ativo %d%% cheio, %d recomecos), montados %d | escondido %d vezes",
            hud.ms_soma / q, hud.ms_pico, q, DES.n_img / q, DES.t_img * 1000 / q, DES.n_ret / q,
            (if DES.E then DES.E.n else 0) / q, if DES.E then DES.E.atlas_usados() else 0, if DES.E then DES.E.ocupado() else 0, if DES.E then DES.E.limpezas else 0,
            if DES.E then DES.E.n_montados else 0, hud.oculto_trocas))
        hud.oculto_trocas = 0
        if DES.E then DES.E.n = 0; DES.E.n_montados = 0 end
        -- tempo do proprio script no passo do jogo (medidor do VISE 0.5)
        pcall(function()
            local st = (vise :: any).perf.stats()
            for _, sc_ in ipairs(st.scripts) do
                if string.find(sc_.name, "leonida", 1, true) then
                    log(string.format("passo do mod: medio %.2f ms, pico %.2f ms, memoria %.0f KB (todos os scripts: %.2f ms)",
                        sc_.avg_ms, sc_.max_ms, sc_.memory_kb, st.total_avg_ms))
                end
            end
            (vise :: any).perf.reset()
        end)
        hud.ms_soma, hud.ms_n, hud.ms_pico = 0, 0, 0
        DES.n_img, DES.t_img, DES.n_txt, DES.t_txt, DES.n_ret, DES.t_ret = 0, 0, 0, 0, 0, 0
    end

    ganchos.soltar_camera()
    if CFG.npcs_reagem_ao_clima then
        densidade(dens_cache[1], dens_cache[2], dens_cache[3])
        nat("VEHICLE::SET_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", "f32->", dens_cache[4])
        nat("VEHICLE::_SET_VEHICLE_DENSITY_MULTIPLIER_ON_ROADS_THIS_FRAME", "f32->", dens_cache[4])
    end

    if agora >= prox_lento then
        prox_lento = agora + 0.5
        atualizar_necessidades(0.5, jog)
        calcular_densidade(h)
        texto_hud(h, mi)
        casa_txt = if em_casa_propria() then T("Em casa", "At home") else ""
        -- HUD some nas cutscenes, com a tela preta, carregando e na troca de personagem.
        -- Guarda: se a leitura ficar "escondido" mais de 4 min seguidos, o mod ignora (nunca some de vez).
        do
            local FN = { F("->b", id) }
            local esc = false
            for _, nm in ipairs({ "ANIMSCENE::_IS_CUTSCENE_PLAYING", "CAMERA::IS_SCREEN_FADED_OUT",
                "DLC::GET_IS_LOADING_SCREEN_ACTIVE", "STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS" }) do
                local okn, v = chamar(nm, FN)
                if okn and v == true then esc = true end
            end
            if esc then
                if hud.oculto_desde == 0 then hud.oculto_desde = agora end
                if agora - hud.oculto_desde > 240 then
                    if hud.oculto_nat then log("HUD: o jogo diz 'cutscene/tela preta' ha 4 min; ignorando para o HUD nao sumir") end
                    esc = false
                end
            else
                hud.oculto_desde = 0
            end
            -- so esconde com 2 leituras seguidas (1 s): uma leitura solta nao faz o HUD piscar
            if esc then hud.oculto_cont += 1 else hud.oculto_cont = 0 end
            local novo = hud.oculto_cont >= 2
            if novo ~= hud.oculto_nat then hud.oculto_trocas += 1 end
            hud.oculto_nat = novo
        end
        vis.abrigado = abrigado(jog)
        do -- o que o script dos sentidos descobriu do lugar: areia nos pes, mar perto
            local ok, s = pcall(vise.exports.call, "leonida.sentidos")
            campo.mar = if ok and type(s) == "table" then tonumber(s.mar) or 1e6 else 1e6
            campo.bairro = gps.bairro
            campo.na_praia = ok and type(s) == "table"
                and (s.areia == true or (s.mar < 60 and string.find(tostring(gps.bairro), "Beach", 1, true) ~= nil))
        end
        detectar_consumo(jog)
        mundo.ler_roupa(jog)
        atualizar_loja(px, py)
        atualizar_gps(px, py, pz)
        atualizar_suor(jog, 0.5)
        -- a mochila NAO enche sozinha: so quando o jogador pede (Num9 dentro de loja ou casa)
    end
end

local erros_seguidos = 0
vise.on_tick(function(dt: number)
    local ok, err = pcall(passo, dt)
    if ok then
        erros_seguidos = 0
    else
        erros_seguidos += 1
        if erros_seguidos <= 3 or erros_seguidos % 300 == 0 then
            log("erro (o mod continua rodando): " .. tostring(err))
        end
    end
end)

-- so na bancada de testes fora do jogo (no VISE de verdade isto nao existe e nao faz nada)
pcall(function()
    (vise :: any).__bancada.principal = { ganchos = ganchos, met = met, sc = sc, tor = tor, nec = nec, campo = campo,
        furacao = furacao, cal = cal, CFG = CFG, pos = pos, clima = clima, avisos = avisos, densidade = dens_cache, comb = comb, loja = loja }
end)
