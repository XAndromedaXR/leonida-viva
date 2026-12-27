-- Leonida Viva: bichos vivos (24/12/2026). Script proprio.
-- Cada bicho no seu lugar, na sua hora, na sua estacao e no seu clima, como na Florida de verdade:
--  * praia: gaivotas em bando, macaricos correndo com a onda, pelicanos em fila, fragatas no alto,
--    golfinhos perto da costa e, nas noites de maio a outubro, tartaruga marinha desovando;
--  * pantano: garcas pescando, colhereiros, jacares ao sol, lontras, cobras a noite;
--  * cidade: pombos, pardais, gatos ao anoitecer, cachorros de rua, iguanas ao sol, guaxinins a noite;
--  * campo e mata: veados e javalis ao amanhecer, perus, coelhos, tatus, coiotes uivando, urubus no calor;
--  * frio de verdade derruba as iguanas (ficam duras ate esquentar); chuva chama sapos e caranguejos;
--  * o bando levanta voo quando voce corre, vigia quando voce chega e volta a pousar quando voce para;
--  * bicho morto atrai urubus; antes do tornado as aves passam fugindo por cima de voce.
-- So cria bichos fora da sua vista e so apaga o que criou. Nao mexe nos bichos do proprio jogo.

local CFG = {
    bichos = 12,       -- quantos nossos ao mesmo tempo, no maximo (o jogo ja tem os dele)
    grandes = true,    -- jacare, javali, urso, onca... (raros, e so longe da cidade)
}

local B = require("leonida_base")("Bichos")
local chao = require("leonida_chao")
local seguro = require("leonida_seguro")("bichos", function() return B.agora end, B.log)
local nat, sim, eu, dist, clamp, log = B.nat, B.sim, B.eu, B.dist, B.clamp, B.log
local rand, floor, min, max, abs = math.random, math.floor, math.min, math.max, math.abs
local sin, cos, pi = math.sin, math.cos, math.pi

-- ------------------------------------------------------------------ quem vive onde
-- nome | modelos | lugar e peso | hora e peso | jeito | de..ate | distancia que assusta (m) | cenas do jogo | condicoes
--   lugar: P beira do mar, b canal/lago/baia, p pantano, c centro, u bairro, r campo, m mata
--   hora:  l nascer e por do sol, m manha, q meio do dia (quente), t tarde, n noite
--   condicoes: t>22 (graus), t<15, meses 11-3, molhado (depois da chuva), agua (precisa de margem)
local TABELA = [[
gaivota|crb_gull_laughing_m_00 crb_gull_herringamerican_m_00|P9b3c1|l2m3q2t3|pousa|3-6|4|seagull_eat seagull_rest seagull_eat seagull_perched|
macarico|crb_sanderling_generic_m_00|P7|l3m3q2t3|onda|3-5|5||agua
pelicano em fila|crb_pelican_browneastern_m_00|P7b2|l3m3q2t3|fila|3-6|0||agua
pelicano|crb_pelican_browneastern_m_00|P3b3|l2m2q3t2|pousa|1-2|6|pelican_perched pelican_sleep|agua
pelicano-branco|crb_pelican_whiteamerican_m_00|b4p4P1|l2m3q3t2|pousa|2-4|9|pelican_sleep pelican_perched|agua meses11-3
trinta-reis|crb_tern_caspian_m_00|P4b2|l2m3q2t3|ronda|1-3|0||agua baixo
fragata|crb_frigatebird_magnificent_m_00|P4|m2q3t2|ronda|1-2|0||agua alto t>18
aguia-pescadora|crb_osprey_western_m_00|P2b4p3|l1m3q2t3|ronda|1-1|0||agua medio
ibis|crb_ibis_whiteamerican_m_00|u6b6p5P2r2|l3m3q1t3|pousa|3-6|4|ibis_eat ibis_eat ibis_perched|
garca-azul|crb_heron_bluegreat_m_00|p5b6P3|l4m3q1t3n1|pesca|1-1|13|heron_catch_fish heron_rest heron_perched|agua
garca-branca|crb_egret_great_m_00|p6b5P1|l3m3q1t3|pesca|1-2|13||agua
garca-tricolor|crb_heron_tricolored_m_00|p4b2|l3m3q1t3|pesca|1-1|12||agua
colhereiro|crb_spoonbill_roseate_m_00|p5b2|l3m3q1t2|pesca|2-4|15||agua
flamingo|crb_flamingo_american_m_00|p1b1|m2q2t2|pesca|3-5|18|flamingo_eat flamingo_rest flamingo_bathe|agua
cabeca-seca|crb_stork_wood_m_00|p4r1|m3q2t2|pesca|1-3|15||agua
bigua|crb_cormorant_doublecrested_m_00|b4P2p2|m3q3t3|pousa|1-2|8|cormorant_perched|agua
anhinga|crb_anhinga_anhinga_m_00|p4b2|m3q3t2|pesca|1-1|9||agua t>18
pato|crb_duck_mottled_m_00|b5u2p3|l3m3q2t3|pousa|2-4|3.5|duck_eat duck_rest|agua
pombo|crb_pigeon_rock_m_00|c10u3|m4q3t4l2|pousa|4-6|2.4|pigeon_eat pigeon_eat pigeon_rest pigeon_drink|
pardal|crb_sparrow_house_m_00|c3u5r1|l3m4q2t3|pousa|3-5|4|sparrow_eat sparrow_eat sparrow_bathe|
corvo|crb_crow_american_m_00|u4c2r4m2|l3m3q2t3|pousa|2-3|8|crow_eat crow_drink|
periquitos|crb_parakeet_monk_m_00|u5c3|l5m1t3|revoada|4-6|0||
pavao|crb_peafowl_indian_m_00|u1.2|l2m3q2t3|pousa|1-3|3|peafowl_eat|
grou|crb_crane_whooping_m_00|r2.5p2|l3m3q1t3|terra|2-2|14||
esquilo|crm_squirrel_grayeastern_m_00|u5m4|l2m4q2t4|rua|1-2|5|squirrel_eat|
iguana|crr_iguana_green_m_00 crr_iguana_green_m_01 crr_iguana_green_m_02|u4b6P2c1|m3q5t3|sol|1-3|4.5|iguana_bask|t>21
iguana dura de frio|crr_iguana_green_m_00|u6b6c2P2|l3m5q2n2|frio|2-4|0|iguana_dead_pose|t<9
gato|crm_cat_domestic_m_00 crm_cat_feral_m_00 crm_cat_shorthairamerican_m_00|u6c4|l4n4m1t1|rua|1-2|4|cat_sit cat_groom cat_rest cat_flop_on_side cat_claw_sharpen|
cachorro de rua|crm_dog_carolinastray_m_00 crm_dog_retrieverlabradorstray_m_00 crm_dog_terrierbullpitamericanstray_m_00 crm_dog_catahoulacurstray_m_00|u4c2r2|l3m2q1t3n2|cao|1-2|0|dog_sniff_ground dog_rest dog_sit dog_sleep dog_roll_ground dog_digging|
guaxinim|crm_raccoon_northern_m_00 crm_raccoon_northern_f_00|u4m3p3c1|l1n6|rua|1-2|5|raccoon_eat raccoon_dig|
gamba|crm_opossum_virginia_m_00 crm_opossum_virginia_f_00|u3m2r2|n5|gamba|1-1|3.5|opossum_eat|
rato|crm_rat_brown_m_00|c5u1|n5|rua|1-3|5|rat_eat|
sapo-cururu|cra_toad_cane_m_00|u4r3b2|n5l1|anda|2-4|1.2||molhado t>17
ra|cra_frog_leopardsouthern_m_00 cra_frog_bullamerican_m_00|p5b3r1|n5l2|anda|2-3|1.5||t>17
caranguejo-azul|crc_crab_landblue_m_00|P4b4u1|n5l3|anda|2-5|3||agua meses6-11 t>20
veado|crm_deer_whitetailed_f_00 crm_deer_whitetailed_m_00|r6m6p2u0.5|l6m2q0.5t1n2|terra|2-4|21|deer_graze deer_graze deer_eat_leaves deer_rest|
peru|crb_turkey_wildflorida_f_00 crb_turkey_wildflorida_m_00|r4m4|l3m4q1t3|terra|3-5|18|turkey_eat|
coelho|crm_rabbit_cottontaileastern_m_00 crm_rabbit_marsh_m_00|r4p3u2m2|l5m2t1n3|terra|1-3|9|rabbit_graze rabbit_rest|
javali|crm_boar_wild_m_00 crm_boar_wild_m_01|r3m4p4|l4n4m1|terra|2-4|16|boar_graze boar_rest|grande
tatu|crm_armadillo_ninebanded_m_00|r4m3u1|n5l2|rua|1-1|5|armadillo_dig|
coiote|crm_coyote_m_00|r3m3|l3n4|terra|1-2|30|coyote_howl coyote_sniff_ground coyote_sit|grande
raposa|crm_fox_gray_m_00 crm_fox_redamerican_m_00|m3r2|l4n3|terra|1-1|24|fox_sit fox_digging fox_rest|
lince|crm_bobcat_florida_m_00|m1.5p1.5|l3n2|terra|1-1|28|bobcat_sit bobcat_rest|grande
onca-parda|crm_panther_florida_m_00 crm_panther_florida_f_00|m0.4p0.5|l2n3|terra|1-1|48|panther_sit panther_rest|grande
urso-negro|crm_bear_blackamerican_m_00|m0.8|l3m1t1|terra|1-1|34|bear_forage_ground bear_eat bear_sit|grande
urubus|crb_vulture_turkey_m_00 crb_vulture_black_m_00|r5m4p4u1|m1q5t3|ronda|3-5|0||alto t>19
gaviao|crb_hawk_shoulderedred_m_00 crb_hawk_tailedredeastern_m_00|r3m3u2p2|m2q3t2|ronda|1-1|0||medio
aguia-careca|crb_eagle_bald_m_00|p1.2b1.2m0.6|m2q2t2|ronda|1-2|0||medio agua
jacare|crr_alligator_american_m_00 crr_alligator_american_m_01|p9b1.6r1|m4q5t3|sol|1-2|0|alligator_rest|agua t>19 grande
cagado|crr_turtle_softshellflorida_m_00 crr_turtle_snappingflorida_m_00|p4b4|m3q4t2|sol|1-2|3||agua t>20
lontra|crm_otter_riveramericannorth_m_00|p3b2|l3m3t2|pesca|1-2|14|otter_eat otter_groom otter_rest|agua
ratao-do-banhado|crm_nutria_m_00|p2b1.5|l4n3|terra|1-2|10|nutria_eat nutria_rest|agua
piton|crr_snake_pythonburmese_m_00|p2.5m0.8|n4l2|anda|1-1|2||t>20
cobra-do-milho|crr_snake_corn_m_00|r1u0.6m1|l2n2m1|anda|1-1|3||t>18
golfinho|crm_dolphin_bottlenosecommon_m_00|P5b1|l3m4q3t4|nada|2-3|0|dolphin_jump|agua fundo
peixe-boi|crm_manatee_florida_m_00|b3P1|m3q4t3|nada|1-2|0||agua meses11-3
]]
local ESPECIES: { any } = {}
local function pesos(s: string): { [string]: number }
    local t: { [string]: number } = {}
    for c, n in string.gmatch(s, "(%a)([%d%.]+)") do t[c] = tonumber(n) or 1 end
    return t
end
for linha in string.gmatch(TABELA, "[^\n]+") do
    local c = string.split(linha, "|")
    local a, b = string.match(c[6], "(%d+)-(%d+)")
    local e: any = { nome = c[1], modelos = string.split(c[2], " "), lugar = pesos(c[3]), hora = pesos(c[4]), jeito = c[5], de = tonumber(a), ate = tonumber(b),
        alerta = tonumber(c[7]) or 0, cenas = {}, visto = -1e9 }
    for n in string.gmatch(c[8], "%S+") do table.insert(e.cenas, "animal_" .. n) end
    for q in string.gmatch(c[9] or "", "%S+") do
        local sinal, g = string.match(q, "^t([<>])(%d+)$")
        local m1, m2 = string.match(q, "^meses(%d+)%-(%d+)$")
        if sinal == ">" then e.tmin = tonumber(g) elseif sinal == "<" then e.tmax = tonumber(g)
        elseif m1 then e.m1, e.m2 = tonumber(m1), tonumber(m2)
        else e[q] = true end
    end
    table.insert(ESPECIES, e)
end
local AVE = { pousa = true, onda = true, fila = true, ronda = true, pesca = true, revoada = true, carnica = true }
for _, e in ipairs(ESPECIES) do e.ave = AVE[e.jeito] == true and string.sub(e.modelos[1], 1, 4) == "crb_" end

-- ------------------------------------------------------------------ hora, estacao, tempo e lugar
local mes, molhou, areia_vista = 1, -1e9, -1e9
local function hora_de(e: any): number
    local h, a, p = B.E.hf or 12, B.E.nasce or 6.7, B.E.poe or 19.4
    local t = e.hora
    if abs(h - a) < 1 or abs(h - p) < 1 then return t.l or 0.5 * max(t.m or 0, t.t or 0, t.n or 0) end
    if h > a and h < p then return (if h < 10 then t.m elseif h < 16 then t.q else t.t) or 0 end
    return t.n or 0
end
local function no_mes(e: any): boolean
    if not e.m1 then return true end
    if e.m1 <= e.m2 then return mes >= e.m1 and mes <= e.m2 end
    return mes >= e.m1 or mes <= e.m2
end
local function tempestade(): boolean
    local E = B.E
    return (E.tornado or 1e6) < 6000 or (E.furacao or "") ~= "" or (E.vento or 0) > 16
end
local function chovendo(): boolean return (B.E.chuva or 0) > 0.12 end
-- esta especie estaria aqui fora agora? (0 = nao)
local function vontade(e: any): number
    local T = B.E.temp or 26
    if (e.tmin and T < e.tmin) or (e.tmax and T > e.tmax) or not no_mes(e) then return 0 end
    if e.molhado and B.agora - molhou > 700 then return 0 end
    if e.grande and not CFG.grandes then return 0 end
    local k = hora_de(e)
    if chovendo() then -- na chuva so sai quem gosta
        if not (e.jeito == "anda" or e.jeito == "nada" or e.nome == "pato" or e.jeito == "pesca") then return 0 end
        k *= 0.7
    end
    if T > 33 and not e.ave and e.jeito ~= "sol" and e.jeito ~= "nada" then k *= 0.35 end -- calorao: na sombra
    return k
end
local function lugar_agora(): { [string]: number }
    local q: { [string]: number } = {}
    local c = chao.em(eu.x, eu.y)
    if c ~= "~" and c ~= "b" then q[c] = 1 end
    if B.S.areia then areia_vista = B.agora end
    if (B.S.mar or 1e6) < 115 and B.S.mar_x then
        if c == "p" then q.p = 1
        elseif B.agora - areia_vista < 120 or (chao.volta(eu.x, eu.y, 500)["~"] or 0) > 0.2 then q.P = 1
        else q.b = 1 end
    elseif c == "b" then q.u = 0.6 end
    return q
end

-- ------------------------------------------------------------------ onde nasce: sempre fora da sua vista
local function escondido(x: number, y: number, z: number, longe: number): boolean
    local d = dist(x, y, eu.x, eu.y)
    return d > longe or not B.a_vista(x, y, z, 2.5)
end
local function no_chao(dmin: number, dmax: number, cidade: boolean, longe: number): (number?, number, number)
    for _ = 1, 5 do
        local a, r = rand() * 2 * pi, dmin + rand() * (dmax - dmin)
        local x, y = eu.x + cos(a) * r, eu.y + sin(a) * r
        local z: number? = nil
        if cidade then
            local cx, cy, cz = B.calcada(x, y, eu.z, 18)
            if cx then x, y, z = cx, cy, cz end
        else
            z = B.chao(x, y, eu.z + 25)
            local z2 = z and B.chao(x + 1.6, y + 1.6, z + 6)
            if not z2 or abs(z2 - (z :: number)) > 1.1 or abs((z :: number) - eu.z) > 28 then z = nil end
        end
        if z then
            local w = B.agua(x, y, z + 1)
            if (not w or w < z - 0.05) and dist(x, y, eu.x, eu.y) >= dmin * 0.8 and escondido(x, y, z, longe) then return x, y, z end
        end
    end
    return nil, 0, 0
end
-- ponto seco bem na beira da agua, a s metros de voce ao longo da margem
local function na_margem(s: number): (number?, number, number)
    local S = B.S
    if (S.mar or 1e6) > 130 or not S.mar_x then return nil, 0, 0 end
    local bx, by = S.mar_x - S.uy * s, S.mar_y + S.ux * s
    local sx, sy, sz = nil, 0, 0
    for o = -16, 19, 3.5 do
        local x, y = bx + S.ux * o, by + S.uy * o
        local hc, ha = B.chao(x, y, eu.z + 8), B.agua(x, y, eu.z + 4)
        if hc and (ha == nil or hc > ha + 0.04) and abs(hc - eu.z) < 14 then sx, sy, sz = x, y, hc
        elseif sx and ha then return sx, sy, sz end
    end
    return nil, 0, 0
end
local function margem_escondida(dmin: number, dmax: number, longe: number): (number?, number, number)
    for _ = 1, 3 do
        local s = (dmin + rand() * (dmax - dmin)) * (if rand() < 0.5 then -1 else 1)
        local x, y, z = na_margem(s)
        if x and dist(x, y, eu.x, eu.y) >= dmin * 0.7 and escondido(x, y, z, longe) then return x, y, z end
    end
    return nil, 0, 0
end
local function na_agua(dmin: number, dmax: number, fundo: number): (number?, number, number)
    local S = B.S
    if (S.mar or 1e6) > 130 or not S.mar_x then return nil, 0, 0 end
    for _ = 1, 4 do
        local o, s = dmin + rand() * (dmax - dmin), (rand() - 0.5) * 120
        local x, y = S.mar_x + S.ux * o - S.uy * s, S.mar_y + S.uy * o + S.ux * s
        local w = B.agua(x, y, eu.z + 4)
        if w then
            local c = B.chao(x, y, w + 1)
            if c == nil or c < w - fundo then return x, y, w end
        end
    end
    return nil, 0, 0
end

-- ------------------------------------------------------------------ ordens de voo e de nado
local function voar_para(h: any, x: number, y: number, z: number, pousar: boolean) nat("TASK::TASK_FLY_TO_COORD", "h,f32,v3,b,b->", h, 1.0, x, y, z, pousar, false) end
local function voar_embora(h: any) nat("TASK::TASK_FLY_AWAY", "h,h->", h, eu.jog) end
local function fugir(h: any) nat("TASK::TASK_FLEE_PED", "h,h,i32,u64->", h, eu.jog, 4, "0x0") end
local function vagar(h: any, x: number, y: number, z: number, raio: number) nat("TASK::TASK_WANDER_IN_AREA", "h,v3,f32,f32,f32,b->", h, x, y, z, raio, 2.0, 6.0, true) end
local function no_ar(h: any): boolean return sim("ENTITY::IS_ENTITY_IN_AIR", h) end
local function um(l: { string }): string return l[rand(1, #l)] end

-- ------------------------------------------------------------------ bandos
local bandos: { any } = {}
local prox_bando, prox_olhar, vez = B.agora + 15, 0.0, 0
local function total(): number
    local n = B.criando()
    for _, b in ipairs(bandos) do n += #b.g end
    return n
end
local function novo_bando(e: any, x: number, y: number, z: number, n: number, o: any?): any
    if not seguro.pode(if e.jeito == "nada" or e.jeito == "desova" then "mar" elseif e.ave then "aves" else "bichos") then return nil end
    local b: any = { e = e, jeito = (o and o.jeito) or e.jeito, x = x, y = y, z = z, g = {}, faltam = n, estado = "calmo", desde = B.agora, prox = 0, sustos = 0, d = 1e9, some = B.agora + 150 + rand() * 200 }
    if o then for k, v in pairs(o) do b[k] = v end end
    e.visto = B.agora
    table.insert(bandos, b)
    local modelo = um(e.modelos)
    for i = 1, n do
        local a, r = rand() * 2 * pi, if i == 1 then 0 else 1 + rand() * (if e.ave then 2.6 else 4)
        local px, py = x + cos(a) * r, y + sin(a) * r
        if b.linha then px, py = x + b.linha[1] * (i - 1) * 3.4, y + b.linha[2] * (i - 1) * 3.4 end
        local pz = z
        if b.molhado_ali then pz = z - 1.4 else pz = B.chao(px, py, z + 3) or z end
        if #e.modelos > 1 and rand() < 0.45 then modelo = um(e.modelos) end
        B.pessoa(modelo, px, py, pz + 0.05, rand() * 2 * pi, function(h)
            b.faltam -= 1
            if not h then return end
            if b.fim then B.apagar(h); return end
            table.insert(b.g, { h = h, i = i, x = px, y = py, z = pz, d = 1e9, prox = B.agora + rand() * 0.8 })
        end, b.molhado_ali, not b.molhado_ali)
    end
    return b
end
local function limpar(b: any)
    b.fim = true
    for _, w in ipairs(b.g) do
        if w.d > 95 or not B.a_vista(w.x, w.y, w.z, 1.5) then B.apagar(w.h) else B.soltar(w.h) end
    end
    table.clear(b.g)
end
local function embora(b: any)
    if b.estado == "indo" then return end
    b.estado, b.ate = "indo", B.agora + 35
    for _, w in ipairs(b.g) do
        if b.e.ave then voar_embora(w.h)
        elseif b.jeito == "nada" then nat("TASK::TASK_WANDER_SWIM", "h,f32->", w.h, 1.0)
        else
            local d = max(w.d, 1)
            local x, y = w.x + (w.x - eu.x) / d * 60, w.y + (w.y - eu.y) / d * 60
            B.ir(w.h, x, y, B.chao(x, y, w.z + 15) or w.z, 1)
        end
    end
end
local function assustar(b: any)
    b.sustos += 1
    b.estado, b.desde = if b.e.ave then "voando" else "fuga", B.agora
    b.volta = B.agora + 13 + rand() * 15
    for _, w in ipairs(b.g) do w.sai, w.foi = B.agora + rand() * (if #b.g > 1 then 0.6 else 0.1), false end -- um puxa o outro
end

local JEITO: { [string]: (any, number) -> () } = {}
local function cena(w: any, e: any, seg: number): boolean
    if #e.cenas == 0 then return false end
    B.cenario(w.h, um(e.cenas), seg + 2)
    w.prox = B.agora + seg
    return true
end
-- parado no lugar: come, descansa, ciscar em volta
local function sossegado(b: any, raio: number)
    for _, w in ipairs(b.g) do
        if B.agora >= w.prox then
            if b.e.ave and no_ar(w.h) then
                w.voando = (w.voando or 0) + 1
                w.prox = B.agora + 2
                if w.voando == 6 then voar_embora(w.h) end
            else
                w.voando = 0
                if rand() < 0.3 or not cena(w, b.e, 9 + rand() * 18) then
                    vagar(w.h, b.x, b.y, b.z, raio)
                    w.prox = B.agora + 6 + rand() * 9
                end
            end
        end
    end
end
local function levantar(b: any) -- estado "voando": um depois do outro
    for _, w in ipairs(b.g) do
        if not w.foi and B.agora >= (w.sai or 0) then
            w.foi = true
            voar_embora(w.h)
        end
    end
end
-- aves que ficam no chao em bando
JEITO.pousa = function(b, _susto)
    if b.estado == "calmo" then sossegado(b, 5)
    elseif b.estado == "voando" then
        levantar(b)
        if B.agora > b.volta then
            if b.sustos >= 3 or B.agora - eu.tiro < 60 or b.d > 130 then embora(b); return end
            local x, y, z
            if b.e.agua then x, y, z = na_margem((26 + rand() * 45) * (if rand() < 0.5 then -1 else 1)) else x, y, z = no_chao(24, 60, chao.em(eu.x, eu.y) == "c", 0) end
            if not x then b.volta = B.agora + 4; b.sustos += 0.5; return end
            b.x, b.y, b.z, b.estado, b.ate = x, y, z, "voltando", B.agora + 22
            for _, w in ipairs(b.g) do voar_para(w.h, x + rand() * 5 - 2.5, y + rand() * 5 - 2.5, z + 0.2, true) end
        end
    elseif b.estado == "voltando" then
        local ok = true
        for _, w in ipairs(b.g) do
            if dist(w.x, w.y, b.x, b.y) < 14 and not no_ar(w.h) then w.prox = min(w.prox, B.agora) else ok = false end
        end
        if ok or B.agora > b.ate then
            b.estado = "calmo"
            for _, w in ipairs(b.g) do w.prox, w.voando = B.agora + rand() * 2, 0 end
        end
    end
end
-- garcas e parentes: um passo de cada vez na agua rasa, muito desconfiadas
JEITO.pesca = function(b, susto) (JEITO.pousa :: any)(b, susto) end
-- macaricos: o bando inteiro corre com a onda, para, cisca e corre de volta
JEITO.onda = function(b, susto)
    if b.estado ~= "calmo" then (JEITO.pousa :: any)(b, susto); return end
    if B.agora < b.prox then return end
    b.prox = B.agora + 3.2 + rand() * 3.5
    b.corre = not b.corre
    if not b.corre then
        for _, w in ipairs(b.g) do if not no_ar(w.h) then nat("TASK::TASK_STAND_STILL", "h,i32->", w.h, 1500) end end
        return
    end
    if rand() < 0.25 then b.lado = -(b.lado or 1) end
    local S = B.S
    local s = (b.lado or 1) * (7 + rand() * 8)
    local bx, by = b.x - (S.uy or 0) * s, b.y + (S.ux or 1) * s
    local z = B.chao(bx, by, b.z + 3)
    local a = B.agua(bx, by, b.z + 2)
    if not z or (a and a > z + 0.12) then b.lado = -(b.lado or 1); b.x -= (S.ux or 0) * 1.5; b.y -= (S.uy or 0) * 1.5; return end
    b.x, b.y, b.z = bx, by, z
    for _, w in ipairs(b.g) do B.ir_reto(w.h, bx + rand() * 2.4 - 1.2, by + rand() * 2.4 - 1.2, z, 2) end
end
-- no alto, em circulos nas correntes de ar quente
local circulo_ruim = false
local function circular(b: any, w: any)
    if circulo_ruim then
        w.ang = (w.ang or rand() * 6.28) + 0.9
        voar_para(w.h, b.cx + cos(w.ang) * b.raio, b.cy + sin(w.ang) * b.raio, b.cz + w.i * 3, false)
        w.prox = B.agora + 5
    else
        nat("TASK::TASK_FLYING_CIRCLE", "h,f32,v3,f32,f32->", w.h, 1.0, b.cx, b.cy, b.cz + w.i * 3, b.raio + w.i * 2, 6.0)
        w.prox = B.agora + 16
    end
end
JEITO.ronda = function(b, _susto)
    if b.estado ~= "calmo" then return end
    if not b.cx then
        local e = b.e
        local alt = if e.alto then 42 + rand() * 18 elseif e.baixo then 8 + rand() * 4 else 24 + rand() * 10
        b.raio = if e.alto then 32 + rand() * 14 elseif e.baixo then 14 else 24
        local a, r = rand() * 2 * pi, if e.alto then 20 + rand() * 40 else 20 + rand() * 20
        b.cx, b.cy = eu.x + cos(a) * r, eu.y + sin(a) * r
        if e.agua and B.S.mar_x and (B.S.mar or 1e6) < 130 then b.cx, b.cy = B.S.mar_x + B.S.ux * 26, B.S.mar_y + B.S.uy * 26 end
        b.cz = eu.z + alt
    end
    for _, w in ipairs(b.g) do
        if B.agora >= w.prox then
            if w.mandou and not circulo_ruim and w.z < b.cz - 22 and not no_ar(w.h) then
                circulo_ruim = true
                log("voo em circulo do jogo nao respondeu: usando voo por pontos")
            end
            w.mandou = true
            circular(b, w)
        end
    end
end
-- pelicanos em fila rente a agua, ou o bando de periquitos passando por cima
JEITO.fila = function(b, _susto)
    if b.estado == "calmo" and (b.faltam <= 0 or B.agora - b.desde > 9) then
        b.estado = "passando"
        for _, w in ipairs(b.g) do voar_para(w.h, b.bx + (w.x - b.x), b.by + (w.y - b.y), b.bz + (w.i % 3) * 0.5, false) end
    elseif b.estado == "passando" then
        for _, w in ipairs(b.g) do
            if dist(w.x, w.y, b.bx, b.by) < 18 and not w.fim then w.fim = true; voar_embora(w.h) end
        end
        if B.agora - b.desde > 75 then embora(b) end
    end
end
JEITO.revoada = function(b, susto) (JEITO.fila :: any)(b, susto) end
-- bicho de pelo no campo: pasta, levanta a cabeca, vigia e so foge se voce insistir
JEITO.terra = function(b, _susto)
    local e = b.e
    if b.estado == "calmo" then
        if b.vigia and B.agora < b.vigia then return end
        if B.agora > (b.muda or 0) then -- o grupo todo anda um pouco
            if b.muda then
                local a = rand() * 2 * pi
                local x, y = b.x + cos(a) * 16, b.y + sin(a) * 16
                local z = B.chao(x, y, b.z + 8)
                local w = z and B.agua(x, y, z + 1)
                if z and not (w and w > z) and dist(x, y, eu.x, eu.y) > e.alerta * 1.4 then
                    b.x, b.y, b.z = x, y, z
                    for _, m in ipairs(b.g) do
                        B.ir(m.h, x + rand() * 7 - 3.5, y + rand() * 7 - 3.5, z, 1)
                        m.prox = B.agora + 8 + rand() * 6
                    end
                end
            end
            b.muda = B.agora + 45 + rand() * 40
            return
        end
        sossegado(b, 7)
        if b.d < e.alerta * b.ruido * 1.9 and B.agora > (b.vigia or 0) + 6 then -- ouviu voce
            b.vigia = B.agora + 3 + rand() * 3
            for _, w in ipairs(b.g) do
                nat("TASK::TASK_ANIMAL_ALERTED", "h,h,i32->", w.h, eu.jog, -1)
                w.prox = b.vigia + rand() * 2
            end
        end
    elseif b.estado == "fuga" then
        for _, w in ipairs(b.g) do
            if not w.foi and B.agora >= (w.sai or 0) then w.foi = true; fugir(w.h) end
        end
        if B.agora - b.desde > 14 then
            if b.sustos >= 3 or b.d > 90 then embora(b); return end
            b.estado, b.vigia = "calmo", nil
            local w = b.g[1]
            if w then b.x, b.y, b.z = w.x, w.y, w.z end
            for _, m in ipairs(b.g) do B.parar(m.h); m.prox = B.agora + rand() * 3 end
        end
    end
end
-- na rua e no quintal: anda pela calcada, senta, se lambe, foge correndo e olha para tras
JEITO.rua = function(b, _susto)
    if b.estado == "calmo" then
        for _, w in ipairs(b.g) do
            if B.agora >= w.prox then
                if rand() < 0.45 then
                    local x, y, z = B.calcada(w.x + rand() * 36 - 18, w.y + rand() * 36 - 18, w.z, 16)
                    if x and dist(x, y, eu.x, eu.y) > b.e.alerta * 1.6 then B.ir(w.h, x, y, z, 1) else vagar(w.h, b.x, b.y, b.z, 9) end
                    w.prox = B.agora + 9 + rand() * 9
                elseif not cena(w, b.e, 8 + rand() * 20) then vagar(w.h, b.x, b.y, b.z, 9); w.prox = B.agora + 9 end
            end
        end
    else (JEITO.terra :: any)(b, 0) end
end
-- cachorro de rua: nao foge a toa; late para quem corre ou chega de noite, uiva com a sirene
JEITO.cao = function(b, _susto)
    if b.estado ~= "calmo" then (JEITO.terra :: any)(b, 0); return end
    local sirene = (B.E.tornado or 1e6) < 9000
    for _, w in ipairs(b.g) do
        if B.agora > (w.late or 0) and (sirene or (w.d < 9 and (b.ruido > 1.2 or B.E.noite == true)) or (B.E.raio_seg or 99) < 1.5) then
            w.late = B.agora + 25 + rand() * 30
            if w.d < 14 then B.virar(w.h, eu.jog, 900) end
            B.cenario(w.h, if sirene then "animal_dog_howl" elseif rand() < 0.5 then "animal_dog_bark_ground" else "animal_dog_bark_growl", 5)
            w.prox = B.agora + 5
        end
    end
    JEITO.rua(b, 0)
end
-- gamba: perto demais ele se finge de morto (de verdade!)
JEITO.gamba = function(b, _susto)
    local w = b.g[1]
    if w and b.estado == "calmo" and w.d < 3.6 and not w.morto then
        w.morto = B.agora + 22 + rand() * 14
        w.prox = w.morto :: number
        B.cenario(w.h, "animal_opossum_dead_pose", 60)
    elseif w and w.morto and (B.agora > w.morto and w.d > 6) then
        w.morto = nil
        B.parar(w.h)
        assustar(b)
    elseif w and not w.morto then JEITO.rua(b, 0) end
end
-- tomando sol, quase sem se mexer
JEITO.sol = function(b, _susto)
    if b.estado ~= "calmo" then (JEITO.terra :: any)(b, 0); return end
    for _, w in ipairs(b.g) do
        if b.e.grande and w.d < 9 then
            if not w.livre then w.livre = true; B.parar(w.h) end -- perto do jacare quem manda e o instinto dele
        elseif B.agora >= w.prox then
            w.livre = false
            if not cena(w, b.e, 40 + rand() * 50) then vagar(w.h, b.x, b.y, b.z, 4); w.prox = B.agora + 20 + rand() * 20 end
        end
    end
end
-- frio abaixo de 9 graus: a iguana trava e cai; acorda quando esquenta
JEITO.frio = function(b, _susto)
    local quente = (B.E.temp or 9) > 13
    for _, w in ipairs(b.g) do
        if quente then
            if not w.acordou then w.acordou = true; B.parar(w.h); vagar(w.h, b.x, b.y, b.z, 8); w.prox = B.agora + 60 end
        elseif B.agora >= w.prox then
            B.cenario(w.h, "animal_iguana_dead_pose", 600)
            w.prox = B.agora + 590
        end
    end
    if quente and B.agora - b.desde > 90 then embora(b) end
end
JEITO.anda = function(b, _susto)
    if b.estado ~= "calmo" then (JEITO.terra :: any)(b, 0); return end
    for _, w in ipairs(b.g) do
        if B.agora >= w.prox then
            vagar(w.h, b.x, b.y, b.z, if b.e.agua then 14 else 9)
            w.prox = B.agora + 25 + rand() * 20
        end
    end
end
JEITO.nada = function(b, _susto)
    for _, w in ipairs(b.g) do
        if B.agora >= w.prox then
            if #b.e.cenas > 0 and w.nadou and rand() < 0.45 then
                B.cenario(w.h, um(b.e.cenas), 4)
                w.prox, w.nadou = B.agora + 4.5, false
            else
                nat("TASK::TASK_WANDER_SWIM", "h,f32->", w.h, if b.e.nome == "peixe-boi" then 0.4 else 1.0)
                w.prox, w.nadou = B.agora + 11 + rand() * 14, true
            end
        end
    end
end
-- urubus: rodam por cima do bicho morto, descem um a um, comem e voam se voce chega
JEITO.carnica = function(b, _susto)
    if not B.existe(b.alvo) then embora(b); return end
    if b.estado == "calmo" and b.faltam <= 0 then
        b.estado, b.ate = "rodando", B.agora + 14 + rand() * 8
        b.cx, b.cy, b.cz, b.raio = b.ax, b.ay, b.az + 22, 17
        for _, w in ipairs(b.g) do circular(b, w) end
    elseif b.estado == "rodando" and B.agora > b.ate then
        if b.dc < 13 then b.ate = B.agora + 5; return end
        b.estado = "descendo"
        for i, w in ipairs(b.g) do
            w.sai = B.agora + i * 2.5
            w.foi, w.come = false, false
        end
    elseif b.estado == "descendo" then
        for _, w in ipairs(b.g) do
            if not w.foi and B.agora >= (w.sai or 0) then
                w.foi = true
                local a = w.i * 1.7
                w.px, w.py = b.ax + cos(a) * 1.3, b.ay + sin(a) * 1.3
                voar_para(w.h, w.px, w.py, b.az + 0.2, true)
                w.prox = B.agora + 4
            elseif w.foi and B.agora >= w.prox and not no_ar(w.h) and dist(w.x, w.y, b.ax, b.ay) < 9 then
                if not w.come and dist(w.x, w.y, w.px, w.py) > 1.6 then B.ir_reto(w.h, w.px, w.py, b.az, 1); w.come = true; w.prox = B.agora + 3
                else
                    w.come = true
                    nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", w.h, B.rumo(w.x, w.y, b.ax, b.ay))
                    B.cenario(w.h, "animal_vulture_eat", 20)
                    w.prox = B.agora + 14 + rand() * 8
                end
            end
        end
        if b.dc < 9 * b.ruido or B.agora - eu.tiro < 2 then
            b.estado, b.ate = "rodando", B.agora + 18
            for _, w in ipairs(b.g) do circular(b, w) end
        end
    end
end
-- tartaruga marinha: sai do mar, sobe a areia devagar, cava, poe os ovos e volta
JEITO.desova = function(b, _susto)
    local w = b.g[1]
    if not w then return end
    if b.estado == "calmo" then
        b.estado, b.ate = "subindo", B.agora + 75
        B.ir_reto(w.h, b.tx, b.ty, b.tz, 1)
    elseif b.estado == "subindo" and (dist(w.x, w.y, b.tx, b.ty) < 1.6 or B.agora > b.ate) then
        b.estado, b.ate = "cavando", B.agora + 110
        nat("TASK::TASK_STAND_STILL", "h,i32->", w.h, 112000)
        log("tartaruga marinha desovando na areia")
    elseif b.estado == "cavando" and B.agora > b.ate then
        b.estado, b.ate = "voltando", B.agora + 90
        B.ir_reto(w.h, b.x + (B.S.ux or 0) * 12, b.y + (B.S.uy or 0) * 12, b.z, 1)
    elseif b.estado == "voltando" and B.agora > b.ate then limpar(b) end
end

-- ------------------------------------------------------------------ cada bando, na sua vez
local SEM_SUSTO = { fila = true, revoada = true, ronda = true, nada = true, frio = true, carnica = true, desova = true, cao = true, gamba = true }
local function cuidar(b: any)
    local perto = 1e9
    for i = #b.g, 1, -1 do
        local w = b.g[i]
        local x, y, z = B.onde(w.h)
        if not x or not B.existe(w.h) then
            B.meus[w.h] = nil
            table.remove(b.g, i)
        elseif sim("ENTITY::IS_ENTITY_DEAD", w.h) then -- morreu: fica no mundo (vira caca ou carnica)
            B.soltar(w.h)
            table.remove(b.g, i)
            if b.estado == "calmo" and not SEM_SUSTO[b.jeito] then assustar(b) end
        else
            w.x, w.y, w.z = x, y, z
            w.d = dist(x, y, eu.x, eu.y)
            perto = min(perto, w.d)
        end
    end
    b.d = perto
    if #b.g == 0 then
        if b.faltam <= 0 then b.fim = true end
        return
    end
    b.ruido = if eu.carro then 1.5 elseif eu.v > 4.5 then 1.8 elseif eu.v > 2.4 then 1.35 elseif eu.v < 0.5 then 0.55 else 1
    if b.alvo then b.dc = dist(b.ax, b.ay, eu.x, eu.y) end
    -- longe ou sem hora: vai embora de um jeito natural
    local limite = if b.jeito == "ronda" or b.jeito == "fila" or b.jeito == "revoada" or b.jeito == "nada" then 230 else 145
    if perto > limite or (b.estado == "indo" and (B.agora > b.ate or perto > 110)) then limpar(b); return end
    if b.estado ~= "indo" and B.agora > (b.confere or 0) then
        b.confere = B.agora + 6
        if tempestade() and b.jeito ~= "revoada" and b.jeito ~= "cao" then
            if b.e.ave or not B.E.tx then embora(b)
            else for _, w in ipairs(b.g) do nat("TASK::TASK_FLEE_COORD", "h,v3,i32,u64->", w.h, B.E.tx, B.E.ty, w.z, 4, "0x0") end; b.estado, b.ate = "indo", B.agora + 30 end
            return
        elseif B.agora > b.some or (not b.alvo and b.jeito ~= "desova" and b.jeito ~= "revoada" and b.jeito ~= "frio" and vontade(b.e) <= 0) then embora(b); return end
    end
    if b.estado == "indo" then return end
    -- susto: barulho, correria ou tiro
    if not SEM_SUSTO[b.jeito] and (b.estado == "calmo" or b.estado == "voltando") then
        if (b.e.alerta > 0 and perto < b.e.alerta * b.ruido) or (B.agora - eu.tiro < 2 and perto < 140) or (b.e.ave and (B.E.raio_seg or 99) < 1 and perto < 60 and rand() < 0.2) then
            assustar(b)
        end
    elseif b.jeito == "cao" and b.estado == "calmo" and B.agora - eu.tiro < 2 and perto < 120 then assustar(b) end
    JEITO[b.jeito](b, 0)
end

-- ------------------------------------------------------------------ chegada de um bando novo
local function trazer(e: any): boolean
    local n = min(rand(e.de, e.ate), CFG.bichos - total())
    if n < 1 then return false end
    local lugar = chao.em(eu.x, eu.y)
    local cidade = lugar == "c" or lugar == "u"
    local S = B.S
    if e.agua and ((S.mar or 1e6) > 115 or not S.mar_x) then return false end
    if e.jeito == "nada" then
        local x, y, z = na_agua(if e.fundo then 45 else 24, if e.fundo then 95 else 60, if e.fundo then 2.6 else 1.6)
        return x ~= nil and novo_bando(e, x, y, z, n, { molhado_ali = true }) ~= nil
    end
    if e.jeito == "fila" then -- vem de um lado da praia e passa para o outro
        local lado = if rand() < 0.5 then -1 else 1
        local x, y, z = na_margem(lado * (105 + rand() * 25))
        if not x or B.a_vista(x, y, z, 6) then return false end
        local fora, tx, ty = 14 + rand() * 12, -S.uy * lado, S.ux * lado
        return novo_bando(e, x, y, z, n, { linha = { tx, ty }, bx = S.mar_x + S.ux * fora - tx * 190, by = S.mar_y + S.uy * fora - ty * 190, bz = (S.mar_z or eu.z) + 6 + rand() * 4 }) ~= nil
    elseif e.jeito == "revoada" then
        local x, y, z = no_chao(70, 105, cidade, 95)
        if not x then return false end
        return novo_bando(e, x, y, z, n, { bx = eu.x - (x - eu.x) * 1.7, by = eu.y - (y - eu.y) * 1.7, bz = eu.z + 15 + rand() * 8 }) ~= nil
    end
    local x, y, z
    local longe = if e.grande then 95 elseif e.jeito == "terra" or e.alerta >= 6 then 85 else 66
    local dmin = max(if e.grande then 55 else 26, e.alerta * 1.9)
    if e.agua then x, y, z = margem_escondida(dmin, dmin + 42, longe) else x, y, z = no_chao(dmin, dmin + 45, cidade, longe) end
    return x ~= nil and novo_bando(e, x, y, z, n) ~= nil
end
local do_jogo = 0 -- quantos bichos do proprio jogo ja estao por perto
local carnicas: { [string]: any } = {}
local function olhar_em_volta()
    do_jogo = 0
    for _, h in ipairs(B.listar("gente", eu.x, eu.y, eu.z, 70, 32)) do
        local ok, humano = nat("PED::IS_PED_HUMAN", "h->b", h)
        if h ~= eu.jog and ok and humano == false then -- sem resposta = alguem longe demais: nao conta como bicho
            if sim("ENTITY::IS_ENTITY_DEAD", h) then
                if not carnicas[h] then
                    local x, y, z = B.onde(h)
                    if x and not B.agua(x, y, z) then carnicas[h] = { desde = B.agora, x = x, y = y, z = z } end
                end
            elseif not B.meus[h] then do_jogo += 1 end
        end
    end
end
local function urubus_na_carnica()
    if chovendo() or tempestade() or B.E.noite == true or (B.E.temp or 25) < 14 then return end
    local c = chao.em(eu.x, eu.y)
    if c == "c" or c == "~" then return end
    for h, k in pairs(carnicas) do
        if not B.existe(h) or dist(k.x, k.y, eu.x, eu.y) > 160 then carnicas[h] = nil
        elseif not k.feito and B.agora - k.desde > 35 and dist(k.x, k.y, eu.x, eu.y) > 9 and total() <= CFG.bichos - 3 then
            local x, y, z = no_chao(60, 100, false, 80)
            if x then
                k.feito = true
                for _, e in ipairs(ESPECIES) do
                    if e.nome == "urubus" then
                        log("urubus sentiram o cheiro de um bicho morto")
                        novo_bando(e, x, y, z, rand(2, 3), { jeito = "carnica", alvo = h, ax = k.x, ay = k.y, az = k.z, some = B.agora + 420 })
                    end
                end
            end
            return
        end
    end
end
-- antes do tornado as aves fogem dele e passam por cima de voce
local fuga_feita = -1e9
local function aves_fugindo()
    local E = B.E
    local d = E.tornado or 1e6
    if d < 2200 or d > 8000 or B.agora - fuga_feita < 1500 or not E.tx or E.abrigado == true or E.missao == true then return end
    local k = max(dist(E.tx, E.ty, eu.x, eu.y), 1)
    local ux, uy = (E.tx - eu.x) / k, (E.ty - eu.y) / k
    for _ = 1, 4 do
        local a = rand() * 0.9 - 0.45
        local vx, vy = ux * cos(a) - uy * sin(a), ux * sin(a) + uy * cos(a)
        local x, y = eu.x + vx * 85, eu.y + vy * 85
        local z = B.chao(x, y, eu.z + 25)
        if z and not B.agua(x, y, z + 1) and escondido(x, y, z, 80) then
            fuga_feita = B.agora
            local nomes = if (B.S.mar or 1e6) < 400 then "gaivota" else "corvo"
            for _, e in ipairs(ESPECIES) do
                if e.nome == nomes then
                    log("aves fugindo do tornado")
                    novo_bando(e, x, y, z, 6, { jeito = "revoada", bx = eu.x - vx * 190, by = eu.y - vy * 190, bz = eu.z + 17 })
                end
            end
            return
        end
    end
end
local noite_da_tartaruga = -1
local function tartaruga(): boolean
    local E, S = B.E, B.S
    local h = E.hf or 12
    if mes < 5 or mes > 10 or (h > 4 and h < 21) or not S.areia or (S.mar or 1e6) > 90 or chovendo() or noite_da_tartaruga == E.num then return false end
    noite_da_tartaruga = E.num -- uma tentativa por noite
    if rand() > 0.45 then return false end
    local x, y, z = margem_escondida(32, 60, 200)
    if not x then return false end
    local tx, ty = x - S.ux * 15, y - S.uy * 15
    return novo_bando({ nome = "tartaruga marinha", modelos = { "crr_turtle_seagreen_m_00" }, cenas = {}, alerta = 0, lugar = {}, hora = { n = 1, l = 1 }, jeito = "desova" }, x, y, z, 1,
        { tx = tx, ty = ty, tz = B.chao(tx, ty, z + 6) or z, some = B.agora + 600 }) ~= nil
end
local function procurar_bando()
    if B.agora < prox_bando then return end
    prox_bando = B.agora + 5
    local E = B.E
    if E.missao == true or E.abrigado == true or eu.v > 22 or eu.procurado > 1 or B.agora - eu.tiro < 45 or tempestade() or B.criando() > 0 then return end
    if #bandos >= 4 or total() >= CFG.bichos - 1 or do_jogo >= 9 then return end
    if tartaruga() then return end
    local q = lugar_agora()
    local soma, lista = 0, {}
    for _, e in ipairs(ESPECIES) do
        local p = 0
        for c, k in pairs(q) do p = max(p, (e.lugar[c] or 0) * k) end
        if p > 0 and B.agora - e.visto > 260 and not (e.agua and not B.S.mar_x) then
            p *= vontade(e)
            if p > 0 then soma += p; table.insert(lista, { e, p }) end
        end
    end
    if soma <= 0 then return end
    local s = rand() * soma
    for _, l in ipairs(lista) do
        s -= l[2]
        if s <= 0 then
            if trazer(l[1]) then
                log(string.format("%s por perto (%s, %.0f graus)", l[1].nome, chao.em(eu.x, eu.y), E.temp or 0))
                prox_bando = B.agora + 12 + rand() * 22
            end
            return
        end
    end
end

-- ------------------------------------------------------------------ quadro a quadro
vise.on_tick(function()
    if not B.quadro() then return end
    seguro.passo()
    if B.E.missao == true and #bandos > 0 then
        for _, b in ipairs(bandos) do limpar(b) end
        table.clear(bandos)
    end
    if B.agora >= prox_olhar then
        prox_olhar = B.agora + 4
        if chovendo() then molhou = B.agora end
        local ok, m = nat("CLOCK::GET_CLOCK_MONTH", "->i32")
        if ok and type(m) == "number" then mes = m + 1 end
        B.parte("olhar", olhar_em_volta)
        B.parte("carnica", urubus_na_carnica)
        B.parte("fuga das aves", aves_fugindo)
    end
    B.parte("procurar", procurar_bando)
    if #bandos > 0 then
        vez = vez % #bandos + 1
        local b = bandos[vez]
        if B.agora >= (b.quando or 0) then
            b.quando = B.agora + 0.22
            B.parte("bando", cuidar, b)
        end
        if b.fim then table.remove(bandos, vez) end
    end
end)
vise.on_unload(function()
    B.encerrar()
    seguro.encerrar()
    pcall(vise.exports.revoke, "leonida.bichos")
end)
pcall(vise.exports.provide, "leonida.bichos", function()
    local l = {}
    for _, b in ipairs(bandos) do table.insert(l, { nome = b.e.nome, n = #b.g, estado = b.estado, d = floor(min(b.d, 9999)) }) end
    return { bandos = l, do_jogo = do_jogo }
end)
pcall(function()
    (vise :: any).__bancada.bichos = { B = B, CFG = CFG, ESPECIES = ESPECIES, bandos = bandos, vontade = vontade, lugar_agora = lugar_agora, trazer = trazer, carnicas = carnicas,
        mes = function(m) mes = m end, parar = function() prox_bando = math.huge end, tartaruga = function() noite_da_tartaruga = -1; return tartaruga() end, circulo = function() return circulo_ruim end }
end)
log(string.format("pronto: %d especies", #ESPECIES))
