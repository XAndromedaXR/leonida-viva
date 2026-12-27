-- Leonida Viva: gente trabalhando na rua (24/12/2026).
--  * Equipes que chegam de carro, fazem o servico e vao embora: coleta de lixo, obra na pista, jardineiros, companhia de
--    energia, entrega de encomenda, carteiro, mudanca e equipe de TV (depois de tornado, queimada ou batida feia).
--  * Carro do sorvete nas tardes quentes: passa devagar tocando a musiquinha, encosta no meio-fio, o vendedor atende da
--    janela, a fila anda na calcada, e depois ele segue para outra rua.
--  * Quem trabalha sozinho: vendedor de carrinho com fila de fregueses, placa giratoria na calcada, fiscal multando.
--  * Cada um no seu horario: lixo de manha cedo, obra em dia util, mudanca mais no fim de semana. Chuva forte para tudo.
--  * As caixas saem de dentro do furgao, vao nas maos do entregador e ficam na porta ate o morador recolher.
--  * Uma equipe e um trabalhador sozinho por vez. Tudo nasce longe da vista e some longe da vista. Missao, tiro,
--    procurado, socorro ou show de fogos: ninguem trabalha.
local CFG = { equipes = true, sozinhos = true, tv = true }

local B = require("leonida_base")("Trabalho")
local seguro = require("leonida_seguro")("trabalho", function() return B.agora end, B.log)
local Q = require("leonida_equipe")(B, seguro)
do -- os servicos daqui sao do dia a dia: nao comecam ao lado de um acidente, nem com o carro atravessado no meio da rua
    local comecar = Q.comecar
    Q.comecar = function(o: any): boolean o.servico = true; return comecar(o) end
end
local C = Q.C -- a mesma biblioteca de carregar das equipes
local K = require("leonida_cenas")(B, seguro)
local L = require("leonida_rede")(B, Q)
local Casa = require("leonida_casa")(B, Q)
local TV = require("leonida_tv")(B)
local nat, sim, dist, clamp, log, eu = B.nat, B.sim, B.dist, B.clamp, B.log, B.eu
local rand, floor, min, max, abs, sin, cos, pi = math.random, math.floor, math.min, math.max, math.abs, math.sin, math.cos, math.pi
local um = Q.um

-- ------------------------------------------------------------------ relogio, tempo e os outros servicos
local function entre(h: number, a: number, b: number): boolean return if a <= b then h >= a and h < b else h >= a or h < b end
local function hora(a: number, b: number): boolean return entre(tonumber(B.E.hf) or 12, a, b) end
local function dia_util(): boolean local s = tonumber(B.E.semana) or 1; return s >= 1 and s <= 5 and not B.folga end
local function chuva(): number return tonumber(B.E.chuva) or 0 end
local function ler(nome: string): any
    local ok, r = pcall(vise.exports.call, nome)
    return if ok and type(r) == "table" then r else {}
end
local function eco(nome: string, padrao: number): number return tonumber(((B.eco or {}) :: any)[nome]) or padrao end
local ocupados = false -- socorro, limpeza, bombeiros, guincho ou show na rua: espera a vez
local prox_ocupados = 0.0
local function ver_ocupados()
    if B.agora < prox_ocupados then return end
    prox_ocupados = B.agora + 4
    local f = ler("leonida.festas")
    B.folga, B.festa = f.folga == true, f.chave or ""
    B.eco = ler("leonida.economia")
    ocupados = ler("leonida.socorro").ativo == true or (ler("leonida.limpeza").obra or "") ~= "" or ler("leonida.natureza").bombeiros == true
        or ler("leonida.carro").guincho == true or f.show == true
end
local function avisar(tipo: string, x: number, y: number, fase: string)
    pcall(vise.events.emit, "leonida:trabalho", { tipo = tipo, x = x, y = y, fase = fase, bairro = B.E.bairro or "" })
end

-- ------------------------------------------------------------------ lugares
local do_carro, traseira = Q.do_carro, Q.traseira
local beira = B.beira -- beira da rua, fora da sua vista
-- ponto junto ao meio-fio com espaco livre: { x, y, z, r = rumo do transito deste lado, kx, ky = o meio-fio }
-- dentro: metros para dentro da calcada (negativo = na pista); folga: quanto mais precisa estar livre depois disso
-- atras, adiante: quanto o servico ocupa da rua para cada lado do ponto. Fica fora da esquina e da faixa de pedestre; se so houver quarteirao curto, vai aceitando menos
local na_esquina, sem_calcada = 0, 0
-- passa = meia largura do carro que vai fechar a faixa ali: so serve rua em que sobra outra faixa para o transito
local function junto_a_rua(a: number, b: number, dentro: number, folga: number, atras: number?, adiante: number?, na_calcada: number?, passa: number?, serve: any?): any
    for _ = 1, 6 do
        local ang, d = rand() * 2 * pi, a + rand() * (b - a)
        local nx, ny, nz, nr = B.estrada(eu.x + cos(ang) * d, eu.y + sin(ang) * d, eu.z)
        if nx and dist(nx, ny, eu.x, eu.y) > a * 0.7 and dist(nx, ny, eu.x, eu.y) < b * 1.25 and abs(nz - eu.z) < 14 and not Q.R.rodovia(nx, ny, nz) then
            local k = Q.R.beira(nx, ny, nz, if rand() < 0.5 then nr else nr + pi)
            if k then
                local dx, dy = cos(k.r), sin(k.r)
                if dentro > 0 then -- em cima da calcada, e nao na faixa de estacionamento nem na entrada de uma garagem
                    local c = Q.R.calcada(k)
                    if c then sem_calcada = 0; if c > 4.4 then continue end
                    else sem_calcada += 1; if sem_calcada < 10 then continue end end -- bairro sem calcada (ilha, estrada): serve a beira
                    k.dentro = if c then c + (na_calcada or 0.65) else dentro
                end
                local fora = k.dentro or dentro
                local x, y = k.x + dx * fora, k.y + dy * fora
                local z = B.chao(x, y, k.z + 2)
                if z and abs(z - k.z) < 0.7 and not B.a_vista(x, y, z, 5) and Q.R.reta(k, 13) and B.vazio("gente", x, y, z, 2)
                    and B.livre(k.x + dx * min(0.25, fora), k.y + dy * min(0.25, fora), k.z + 1.1, x + dx * folga, y + dy * folga, z + 1.1)
                    and (not passa or Q.R.passagem(k.x - dx * (passa + 0.15), k.y - dy * (passa + 0.15), k.z, k.r, passa, atras or 10, adiante or 5)) and (not serve or serve(x, y, z, dx, dy)) then
                    if not atras or (Q.R.longe_da_esquina(k, atras, adiante or 5, math.max(0.3, 1 - na_esquina * 0.04)) and Q.R.livre_de_onibus(k, atras, adiante or 5)) then
                        na_esquina = 0
                        return { x = x, y = y, z = z, r = k.r, rx = nx, ry = ny, rz = nz, kx = k.x, ky = k.y }
                    end
                    na_esquina += 1
                end
            end
        end
    end
    return nil
end
local function perto_de_gente(x: number, y: number): boolean -- lugar com movimento: loja, praca, comida ou praia
    if B.S.areia == true or (B.S.mar or 1e6) < 120 then return true end
    for _, t in ipairs({ "comida", "praca", "cafe", "mercado" }) do if B.perto_de(t, x, y, 110) then return true end end
    return false
end
-- a rede de energia que da para consertar da calcada. Cada bairro tem as suas: poste de fio quase nenhum tem, por isso a equipe tambem
-- atende armario de luz e poste de rua (visto no jogo em 25/12/2026: ha de 4 a 14 por perto nos seis bairros medidos)
-- ------------------------------------------------------------------ gestos soltos (bater na porta, pôr carta)
local IP = "gameplay@interaction_prop@ambient@"
local GESTO = {
    porta = { IP .. "door_knocking@rh@var_01", "base", 3.0 }, carta = { IP .. "mailbox@default@rh", "rf_base", 5.6 },
}
local function gesto(h: any, nome: string, laco: boolean?): boolean
    local a, g = (vise :: any).anim, GESTO[nome]
    if type(a) ~= "table" or type(a.play) ~= "function" or not B.inteira(h) then return false end
    local op: any = if laco then { loop = true, upper_body = true, secondary = true, blend_in = 0.4, blend_out = 0.4, auto_request = true, timeout = 2 } else { blend_in = 0.25, blend_out = 0.3, auto_request = true, timeout = 2 }
    local ok, r = pcall(a.play, h, g[1], g[2], op)
    return ok and type(r) == "table" and r.status ~= "unavailable"
end

-- ------------------------------------------------------------------ o que as equipes deixam no lugar (caixas na porta, sacos)
local deixados: { any } = {}
local function deixar(h: any, seg: number) if B.existe(h) then table.insert(deixados, { h = h, ate = B.agora + seg }) end end
local function cuidar_deixados()
    for i = #deixados, 1, -1 do
        local d = deixados[i]
        local x, y, z = B.onde(d.h)
        if not x then table.remove(deixados, i)
        else
            local longe = dist(x, y, eu.x, eu.y)
            if longe > 260 or (B.agora > d.ate and (longe > 45 or not B.a_vista(x, y, z, 1))) then table.remove(deixados, i); B.apagar(d.h) end -- longe dali nao fica nada nosso para tras
        end
    end
end
-- caixas dentro do carro, criadas junto com ele, longe da vista: tres por fileira, no assoalho, a primeira na beirada
local function encher(o: any, g: any, modelos: { string })
    if not seguro.pode("objetos") or not C.pode() then return end
    C.preparar("caixa")
    local m = B.medidas(g.modelo) or { y0 = -3, z0 = -0.7, z1 = 2 }
    local _, borda = Q.fundo(g)
    o.caixas = o.caixas or {}
    local x, y, z = B.onde(g.h)
    for i, nome in ipairs(modelos) do
        local fila, lado = (i - 1) // 3, ({ 0, -0.46, 0.46 })[(i - 1) % 3 + 1]
        B.objeto(nome, (x or 0) + 3, y + 3, z + 2 + i * 0.4, function(h)
            if not h then return end
            if Q.obra ~= o then B.apagar(h); return end
            local c = B.medidas(nome) or { y0 = -0.2, y1 = 0.2, z0 = 0 }
            nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
            nat("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", h, g.h, -1, lado, borda + (c.y1 - c.y0) / 2 + 0.05 + fila * 0.5, Q.assoalho(g) - c.z0, 0, 0, 0, false, false, false, false, 2)
            table.insert(o.caixas, { h = h, lado = lado, fila = fila })
        end)
    end
end
-- tirar uma caixa de tras do carro e sair com ela nas maos: primeiro as da beirada, um de cada vez no mesmo canto
local function tirar_do_carro(o: any, g: any, w: any): any
    local cx: any, nota = nil, -1e9
    for _, c in ipairs(o.caixas or {}) do
        if not c.dono and B.existe(c.h) then
            local n = -c.fila * 3 - abs(c.lado - Q.meu_lado(g, w)) - (if Q.disputa(g, w, c.lado, 0.7) then 100 else 0)
            if n > nota then cx, nota = c, n end
        end
    end
    if not cx then return nil end
    if nota < -50 then return "vez" end
    cx.dono, w.caixa = w, cx
    local t: any
    t = Q.na_carga(g, "tirar", cx.lado, "caixa", function(_t): boolean
        C.pegar(w.h, "caixa", cx.h, true, function(certo) cx.nas_maos = certo; t.acabou = true; if not certo then B.sumir(cx.h); w.caixa = nil end end, false, Q.beirada(g, cx.lado))
        return true
    end)
    t.interna, t.desfaz = nil, function() cx.dono, w.caixa = nil, nil end
    return t
end
local function pousar(w: any, x: number, y: number, z: number, r: number, seg_no_chao: number?, pilha: { any }?): any -- deixa na porta
    local cx = w.caixa
    local t: any = { tipo = "pousar", x = x, y = y, z = z, ox = x - sin(r) * 2, oy = y + cos(r) * 2, seg = 9, chega = 0.3, justo = true, sem_parar = true, leva = if cx then { h = cx.h, tipo = "caixa", minha = true } else nil }
    t.ao_chegar = function(_w)
        C.por(w.h, function(_certo) w.caixa = nil; t.acabou = true; if cx and B.existe(cx.h) then cx.nas_maos = false; if pilha then table.insert(pilha, cx.h) else deixar(cx.h, seg_no_chao or 60) end end end)
    end
    return t
end
local function parar_de_carregar(o: any)
    for _, c in ipairs(o.caixas or {}) do if not c.dono then B.apagar(c.h) elseif c.nas_maos then deixar(c.h, 40) end end
end

-- ------------------------------------------------------------------ as equipes
local SERVICOS: { any } = {}
local ultimo, repetido = "", {} :: { [string]: number }
local prox_equipe = 0.0
local function terminou(o: any, certo: boolean)
    parar_de_carregar(o)
    prox_equipe = B.agora + (if certo then 170 + rand() * 170 else 60)
    avisar(o.tipo, o.x, o.y, "fim")
end
local function so_uma(l: { string }, w: any, extra: { string }?): string -- cada um da equipe faz uma coisa diferente
    return l[(w.feitos + w.banco * 2 + 1) % #l + 1]
end

table.insert(SERVICOS, { nome = "lixo", peso = function(): number return if hora(6, 11.5) and (tonumber(B.E.semana) or 1) ~= 0 then 3 else 0 end, comecar = function(): boolean
    local l = junto_a_rua(35, 95, 1.1, 0.6, 2, 13)
    if not l or B.olhando(l.x, l.y, l.z) then return false end -- olhando para la os sacos nao poderiam aparecer
    -- o caminhao para um pouco adiante: a boca do compactador (5,9 m atras do meio dele) fica logo depois dos sacos. Os garis viajam em pe no estribo de tras
    local o: any = { tipo = "coleta de lixo", rumo = l.r, x = l.x - sin(l.r) * 8.5, y = l.y + cos(l.r) * 8.5, z = l.z, vel = 9, sacos = {}, colado = true, desce = l, comboio = { Q.viatura("lixo", { "motorista", "gari", "gari" }, { estribo = true, fica = true }) },
        roupa = { gari = { "s_m_x_aa_sanitationworker_00", "s_f_x_aa_sanitationworker_00" }, motorista = { "s_m_x_aa_sanitationworker_00", "s_f_x_aa_sanitationworker_00" } }, teto = 240, longe_da_rua = 30 }
    o.escolher = function(o2: any, g: any, w: any): any
        local s = w.saco
        if s and s.nas_maos and C.tem(w.h) then -- joga no caminhao
            local para = Q.fundo(g) -- onde a boca do compactador comeca, a 1 m do chao
            local lado = if w.banco > 0 then 0.5 else -0.5 -- cada um do seu lado: jogam ao mesmo tempo sem se esbarrar
            local x, y, z = do_carro(g, lado, para - 0.55)
            local ax, ay = do_carro(g, lado * 0.6, para + 0.72)
            local t: any = { tipo = "jogar", x = x, y = y, z = z, ox = ax, oy = ay, seg = 8, chega = 0.3, justo = true, sem_parar = true, leva = { h = s.h, tipo = "saco", minha = true } }
            t.ao_chegar = function(_w)
                C.jogar(w.h, ax, ay, (B.chao(x, y, z) or l.z) + 0.95, function(certo: boolean)
                    s.nas_maos, t.acabou = false, true
                    if certo then w.saco = nil; B.apagar(s.h) end -- ja esta la dentro
                end)
            end
            return t
        end
        if s then s.dono, s.nas_maos, w.saco = nil, false, nil end -- nao conseguiu pegar, ou caiu da mao: fica para quem vier buscar
        local px, py = B.onde(w.h)
        local perto: any, pd = nil, 1e9
        for _, q in ipairs(o2.sacos) do -- cada um vai no saco mais perto dele
            if not q.dono and (q.falhas or 0) < 3 and B.existe(q.h) then
                local bx, by = B.onde(q.h)
                local d = if bx and px then dist(px, py, bx, by) else 1e6
                if d < pd then perto, pd = q, d end
            end
        end
        if not perto then return nil end
        perto.dono, w.saco = w, perto
        local sx, sy = B.onde(perto.h)
        local t: any = { tipo = "pegar", coisa = perto.h, x = sx or perto.x, y = if sx then sy else perto.y, z = perto.z, seg = 8, chega = 0.3, justo = true, perto = 0.5, lado = 0, sem_parar = true, corre = w.feitos > 1 and rand() < 0.3 } -- a mao alcanca meio metro a frente
        t.ao_chegar = function(w2)
            if C.pode() and (perto.falhas or 0) < 2 then
                C.pegar(w.h, "saco", perto.h, false, function(certo) perto.nas_maos = certo; t.acabou = true; if not certo then perto.falhas = (perto.falhas or 0) + 1 end end)
            else w.saco = nil; B.cenario(w.h, "kneel_inspect_ground", 5); t.sem_parar = false; B.sumir(perto.h) end -- o jogo nao entregou os gestos: recolhe abaixado
            if w2.feitos == 0 then Q.dizer(w.h, um({ "Bom dia! Hoje tem bastante.", "Olha o caminhão!", "Mais um e a gente segue." }), um({ "Morning! Big load today.", "Truck's here!", "One more and we roll." })) end
        end
        return t
    end
    o.acabou = function(o2: any, certo: boolean) for _, s in ipairs(o2.sacos) do if B.existe(s.h) then deixar(s.h, 30) end end; terminou(o2, certo) end
    if not Q.comecar(o) then return false end
    C.preparar("saco")
    if seguro.pode("objetos") then
        local faltam: { any } = {}
        local function pedir(q: any)
            B.objeto(um({ "prop_am_binbag_01a", "prop_am_binbag_02a" }), q.x, q.y, l.z + 0.05, function(h)
                if not h then if Q.obra == o then q.em = B.agora + 1; table.insert(faltam, q) end; return end -- voce olhou para la bem na hora
                if Q.obra ~= o then B.apagar(h); return end
                nat("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", h, false, false)
                table.insert(o.sacos, { h = h, x = q.x, y = q.y, z = l.z })
            end, true)
        end
        for i = 1, rand(3, 5) do -- os sacos ja estavam na calcada
            local d = (i - 2.5) * 0.95
            pedir({ x = l.x - sin(l.r) * d + (rand() - 0.5) * 0.5, y = l.y + cos(l.r) * d + (rand() - 0.5) * 0.5 })
        end
        o.repor = function() -- o saco que nao pode aparecer aparece assim que voce vira para outro lado, antes de o servico acabar
            local q, g = faltam[1], o.grupos and o.grupos[1]
            if q and B.agora > q.em and not B.olhando(q.x, q.y, l.z) and not (g and (g.fase == "voltando" or g.fase == "embarcando" or g.fase == "guardando" or g.fase == "saindo")) then
                table.remove(faltam, 1); pedir(q)
            end
        end
    end
    return true
end })

-- cada um tem o seu servico na obra, com a mesma ferramenta do comeco ao fim: um quebra o asfalto e varre no final, o outro corta
-- e martela o ferro; o mestre confere, organiza o transito com a placa e mede com o teodolito
local OBRA = {
    [-1] = { { "prop_jackhammer_ground", 34 }, { "prop_jackhammer_ground", 30 }, { "stand_sweep_withpushbroom", 26 } },
    [0] = { { "kneel_anglegrinder_ground", 34 }, { "kneel_hammer_ground", 26 }, { "kneel_anglegrinder_ground", 28 }, { "stand_drink", 14 } },
    [1] = { { "stand_clipboard_inventory", 16 }, { "stand_construction_flagger", 75 }, { "stand_surveyconstruction", 26 }, { "stand_construction_flagger", 45 } },
}
table.insert(SERVICOS, { nome = "obra", peso = function(): number return if dia_util() and hora(7.5, 16) and chuva() < 0.1 then 2.4 * (1 + 0.4 * eco("ciclo", 0)) else 0 end, comecar = function(): boolean
    local l = junto_a_rua(45, 100, -1.4, 1.6, 31, 6, nil, 1.52) -- na pista, encostado no meio-fio; os cones e o homem da placa vao ate 31 m atras
    if not l then return false end
    local fx, fy, dx, dy = -sin(l.r), cos(l.r), cos(l.r), sin(l.r) -- sentido da rua e lado da calcada
    local carro = Q.viatura("obra", { "operario", "operario" }) -- na cabine so cabem dois: o terceiro e o quarto lugar ficam no degrau, do lado de fora
    local _, comp = Q.R.tamanho(carro[1])
    local recuo = comp + 7.4 -- o caminhao para antes da obra, com espaco entre ele e o buraco
    local o: any = { tipo = "obra na pista", x = l.x, y = l.y, z = l.z, coisas = {}, fixos = {}, comboio = { carro }, cones = 5, teto = 480, longe_da_rua = 30, recuo = recuo, colado = true, passa = 12,
        roupa = { operario = { "s_m_x_aa_constructionworker_00", "s_m_x_aa_construction_uniform_mixed_mid_00" }, mestre = { "s_m_x_aa_constructionsupervisor_00" } } }
    o.a_pe = { papel = "mestre", cen = "stand_clipboard_inventory", lugar = function(d: number): (number?, number, number, number) -- o mestre ja esta na obra quando o caminhao chega
        local x, y, z
        if d == 0 then x, y, z = l.x + fx * 0.8 + dx * 1.95, l.y + fy * 0.8 + dy * 1.95, l.z
        else
            local k = Q.R.beira(l.rx + fx * d, l.ry + fy * d, l.rz, l.r)
            if not k then return nil, 0, 0, 0 end
            x, y, z = k.x + cos(k.r) * 1.3, k.y + sin(k.r) * 1.3, k.z
        end
        z = B.chao(x, y, z + 1.5)
        if not z or abs(z - l.z) > 1.8 or Q.R.na_pista(x, y, z + 0.3) or not B.livre(x, y, z + 0.4, x, y, z + 1.7) then return nil, 0, 0, 0 end
        return x, y, z, B.rumo(x, y, l.x, l.y)
    end }
    o.placa = { modelo = "prop_am_sign_construction_03a", lugar = function(g: any): (number?, number, number, number) -- "obra adiante", na beira da rua, antes do homem da placa
        for _, tras in ipairs({ 21, 18.5, 24, 28, 17.2, 33 }) do -- perto de um cruzamento, a beira de uma rua e o meio da outra
            local bx, by, bz = do_carro(g, 0, traseira(g) - tras)
            local k = Q.R.beira(bx, by, bz, Q.R.rumo_de(g.h))
            if k and dist(k.x, k.y, bx, by) < 9 and cos(k.r - Q.R.rumo_de(g.h)) > 0.7 then
                local x, y = k.x + cos(k.r) * 0.55, k.y + sin(k.r) * 0.55
                local z = B.chao(x, y, k.z + 1.5) or k.z
                if not Q.R.na_pista(x, y, z + 0.3) then return x, y, z, k.r end
            end
        end
        return nil, 0, 0, 0
    end }
    o.escolher = function(_o: any, g: any, w: any): any
        w.k = (w.k or 0) + 1
        local s = (OBRA[w.banco] or OBRA[0])[w.k]
        local function basta(): boolean -- os outros ja acabaram: ninguem segura o transito a toa
            for _, q in ipairs(g.gente) do if q ~= w and not q.pronto then return false end end
            return true
        end
        if not s or (w.banco == 1 and w.k > 2 and basta()) then return nil end
        local cen, seg = s[1], s[2] + rand() * 6
        if cen == "stand_construction_flagger" then -- depois do ultimo cone, junto ao meio-fio, de frente para quem vem
            local meia = Q.R.tamanho(g.modelo)
            local x, y, z = do_carro(g, meia + 0.05, traseira(g) - 15.8)
            local ox, oy = do_carro(g, meia - 0.6, traseira(g) - 30)
            return { tipo = "bandeira", x = x, y = y, z = B.chao(x, y, z + 1) or z, ox = ox, oy = oy, cen = cen, seg = seg, chega = 1.4, basta = basta }
        elseif w.banco == 1 then -- o mestre fica na calcada, olhando a obra
            local f = if cen == "stand_surveyconstruction" then 5.2 else 0.8
            local x, y = l.x + fx * f + dx * 1.95, l.y + fy * f + dy * 1.95
            return { tipo = "ver", x = x, y = y, z = B.chao(x, y, l.z + 1.5) or l.z, ox = l.x, oy = l.y, cen = cen, seg = seg, chega = 1.3, basta = if w.k > 1 then basta else nil }
        elseif cen == "stand_drink" then
            return { tipo = "descanso", x = l.x + fx * 2.4 + dx * 1.9, y = l.y + fy * 2.4 + dy * 1.9, z = l.z, ox = l.x, oy = l.y, cen = cen, seg = seg, chega = 1.4 }
        end
        local lado = if w.banco < 0 then -1 else 1 -- um de cada lado do buraco, de frente um para o outro
        local d = lado * (1.35 + (w.k % 2) * 0.45)
        return { tipo = "obra", x = l.x + fx * d, y = l.y + fy * d, z = l.z, ox = l.x - dx * 0.25, oy = l.y - dy * 0.25, cen = cen, seg = seg, chega = 0.9 }
    end
    o.acabou = function(o2: any, certo: boolean) for _, h in ipairs(o2.coisas) do deixar(h, 5) end; terminou(o2, certo) end
    if not Q.comecar(o) then return false end
    if seguro.pode("objetos") then
        -- os cavaletes com pisca vem no caminhao: a equipe fecha a faixa quando chega, com ele protegendo por tras (montados antes, os carros passavam
        -- por cima deles ate o caminhao chegar: cinco em meio minuto, visto em 25/12/2026). Contam como os cones: caido, alguem levanta; no fim, vao embora na mao
        for k, c in pairs({ cavalete1 = { -3.3, -0.5 }, cavalete2 = { 3.7, -0.95 }, cavalete3 = { 3.7, 0.3 } }) do
            local x, y = l.x + fx * c[1] + dx * c[2], l.y + fy * c[1] + dy * c[2]
            o.fixos[k] = { modelo = "prop_am_trafficbarricade_02a", x = x, y = y, z = B.chao(x, y, l.z + 1.5) or l.z, r = l.r, raio = 0.95 }
        end
        -- os sacos e a betoneira ja estavam no canto, fora da faixa
        for _, c in ipairs({ { "prop_am_construction_sacks_01a", 4.4, 1.9 }, { "prop_am_cement_mixer_01a", 2.9, 2.3 } }) do
            local x, y, r = l.x + fx * c[2] + dx * c[3], l.y + fy * c[2] + dy * c[3], l.r
            local z = B.chao(x, y, l.z + 1.5) or l.z
            if not B.a_vista(x, y, z, 2) then
                B.objeto(c[1], x, y, z + 0.03, function(h)
                    if not h then return end -- (voce olhou para la na hora)
                    if Q.obra ~= o then B.apagar(h); return end
                    nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, r)
                    nat("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", h, false, false)
                    Q.R.desviar(h)
                    table.insert(o.coisas, h)
                end, true)
            end
        end
    end
    return true
end })

-- jardineiros: so onde ha grama ou terra, fora da rua; cada um trabalha com uma ferramenta so
local function verde(x: number, y: number, z: number): (number?, number, number) -- um ponto de gramado perto daqui
    for _ = 1, 9 do
        local a, r = rand() * 2 * pi, 2 + rand() * 12
        local px, py = x + cos(a) * r, y + sin(a) * r
        local pz = B.chao(px, py, z + 2.5)
        if pz and abs(pz - z) < 2.2 then
            local p = B.piso(px, py, pz)
            if (p == "grama" or p == "terra") and not Q.R.na_pista(px, py, pz + 0.3) and not B.agua(px, py, pz + 1) then
                local beirada = false -- na beirada nao: quem chega para meio passo antes e trabalharia em cima do cimento
                for k = 0, 3 do
                    local v = B.piso(px + cos(k * pi / 2) * 0.9, py + sin(k * pi / 2) * 0.9, pz)
                    if v and v ~= "grama" and v ~= "terra" then beirada = true; break end
                end
                if not beirada then return px, py, pz end
            end
        end
    end
    return nil, 0, 0
end
table.insert(SERVICOS, { nome = "jardim", peso = function(): number return if hora(7, 17) and chuva() < 0.08 and (tonumber(B.E.semana) or 1) ~= 0 then 2.2 else 0 end, comecar = function(): boolean
    local p = B.perto_de("praca", eu.x, eu.y, 120)
    local l: any = nil
    for k = 1, 5 do -- a praca, ou o gramado na beira de uma rua por perto
        local q = if k == 1 and p then { x = p.x, y = p.y, z = B.chao(p.x, p.y, eu.z + 8) or eu.z } else beira(35, 90, 6 + rand() * 6, true)
        if q then
            local x, y, z = verde(q.x, q.y, q.z)
            local x2 = if x then verde(x, y, z) else nil
            if x and x2 then l = { x = x, y = y, z = z }; break end
        end
    end
    if not l then return false end
    local A = { { "stand_leafblower", 30 }, { "stand_leafblower", 26 }, { "stand_rake", 28 }, { "stand_drink", 12 }, { "stand_rake", 24 } }
    local D = { { "stand_weedwacker_ground", 30 }, { "stand_weedwacker_ground", 26 }, { "kneel_weed", 26 }, { "stand_hose_lawn", 34 } }
    if rand() < 0.5 then A, D = D, A end
    return Q.comecar({ tipo = "jardineiros", estaciona = true, passa = 0, x = l.x, y = l.y, z = l.z, comboio = { Q.viatura("jardim", { "jardineiro", "jardineiro" }) }, teto = 330, longe_da_rua = 80,
        roupa = { jardineiro = { "s_m_x_aa_landscaper_00", "s_m_x_aa_landscaperlow_00", "s_m_x_aa_municipalworker_00" } },
        escolher = function(o: any, g: any, w: any): any
            w.k = (w.k or 0) + 1
            local s = (if w.banco < 0 then A else D)[w.k]
            if not s then return nil end
            if s[1] == "stand_drink" then -- descansa junto da picape
                local x, y, z = do_carro(g, 1.9, 0.4 - w.banco * 0.8)
                return { tipo = "agua", x = x, y = y, z = z, cen = s[1], seg = s[2], chega = 1.4 }
            end
            local x, y, z = verde(o.x, o.y, o.z)
            if not x then x, y, z = o.x, o.y, o.z end
            return { tipo = "jardim", x = x, y = y, z = z, cen = s[1], seg = s[2] + rand() * 8, chega = 0.7 } -- em cima do ponto: um passo antes ja pode ser a calcada
        end, acabou = terminou })
end })

table.insert(SERVICOS, { nome = "energia", peso = function(): number return if B.E.sem_luz == true and (tonumber(B.E.vento) or 0) < 12 then 6 elseif hora(8, 18) and chuva() < 0.2 then 1.3 else 0 end, comecar = function(): boolean
    return L.procurar(75, nil, function(s) -- a resposta vem uns quadros depois
        local ok = s and not Q.obra and Q.calmo(35) and Q.comecar({ tipo = if s.tipo == "luz" then "conserto de poste de rua" else "reparo na rede de energia", x = s.p.x, y = s.p.y, z = s.z,
            comboio = { Q.viatura(if rand() < 0.5 then "rede" else "energia", { "eletricista", "eletricista" }) }, cones = 3, teto = 290, longe_da_rua = 60, estaciona = true, passa = 0,
            roupa = { eletricista = { "s_m_x_aa_utilitiesworker_00", "s_m_x_aa_municipalworkerservice_00" } }, escolher = L.tarefas(s), acabou = terminou })
        if ok then avisar("energia", s.p.x, s.p.y, "comeco") else prox_equipe = B.agora + 20 end
    end)
end })

-- uma porta de verdade, a que se chega a pe ("casa" = so de moradia; "loja" = qualquer uma). Sem porta assim, a varanda de uma casa que tem caixa de correio.
-- Sem nenhuma das duas, ninguem entrega nada ali: a parede lisa ja foi um reboque de obra (visto no jogo em 25/12/2026)
local function com_endereco(quais: string, faz: (any) -> boolean): boolean
    if B.procurando() or Casa.procurando() then return false end
    local function serve(e: any): boolean
        if Q.obra or not Q.calmo(35) then return true end
        return e ~= nil and faz(e)
    end
    Casa.na_porta(quais, function(e)
        if serve(e) then return end
        Casa.procurar(95, function(v) if not serve(v) then prox_equipe = B.agora + 20 end end)
    end)
    return true
end
-- onde o furgao para: na rua da caixa de correio, mesmo que os fundos deem para outra; numa porta, na rua dela, do lado de ca. O jogo so acha a
-- rua a menos de uns 25 m do ponto perguntado, e a porta pode estar mais longe (recuo, patio, estacionamento do posto)
local function rua_da(e: any): any
    local r = e.rua
    local d = if r and not e.q then dist(r[1], r[2], e.x, e.y) else 0
    if d < 14 then return e.q or e end
    return { x = r[1] + (e.x - r[1]) * 12 / d, y = r[2] + (e.y - r[2]) * 12 / d, z = r[3], d = d }
end
local function entregar(correio: boolean, e: any): boolean
    local rua = rua_da(e)
    return Q.comecar({ tipo = if correio then "encomenda do correio" else "entrega", estaciona = true, x = rua.x, y = rua.y, z = rua.z, longe_da_rua = 45, teto = 170,
        terminar = function(_o: any, _g: any, w: any, t: any, falhou: boolean) -- portao fechado: deixa a caixa ali mesmo
            if not falhou or t.tipo ~= "pousar" or not w.caixa then return end
            local x, y, z = B.onde(w.h)
            if x then e.x, e.y, e.z, e.portao, w.feitos = x, y, B.chao(x, y, z) or z - 1, true, 1 end
        end,
        comboio = { Q.viatura(if correio then "correio" else "entrega", { "entregador" }, { portas = true }) },
        roupa = { entregador = if correio then { "s_m_x_aa_postalworker_00", "s_f_x_aa_postalworker_00" } else { "s_m_x_aa_deliverydrivercorporate_00", "s_m_x_aa_deliverydriverindependent_00" } },
        ao_criar = function(o: any, g: any) encher(o, g, { um({ "prop_am_box_cardboard_sahara_02a_carry", "prop_am_box_cardboard_sahara_01a", "prop_am_box_cardboard_sahara_03a" }) }) end,
        escolher = function(o: any, g: any, w: any): any
            local n = w.feitos
            if n == 0 then return tirar_do_carro(o, g, w) or { tipo = "procurar", x = select(1, do_carro(g, 0, traseira(g) - 0.8)), y = select(2, do_carro(g, 0, traseira(g) - 0.8)), z = e.z, cen = "kneel_browse_box", seg = 5, chega = 1.3 } end
            if n == 1 then
                if w.caixa then return pousar(w, e.x, e.y, e.z, e.r, 70 + rand() * 120) end
                return { tipo = "porta", x = e.x, y = e.y, z = e.z, ox = e.x - sin(e.r) * 2, oy = e.y + cos(e.r) * 2, cen = "stand_tablet", seg = 6, chega = 1.2 }
            elseif n == 2 then
                if e.portao then return { tipo = "avisar", fixo = true, x = e.x, y = e.y, z = e.z, cen = "stand_cellphone", seg = 5, chega = 1.4 } end
                local p = e.porta or { x = e.x + cos(e.r) * 0.55, y = e.y + sin(e.r) * 0.55, z = e.z, r = e.r }
                return { tipo = "bater", x = p.x, y = p.y, z = p.z, ox = p.x - sin(p.r) * 2, oy = p.y + cos(p.r) * 2, seg = 3.1, chega = if e.porta then 0.35 else 0.9,
                    ao_chegar = function(w2) if not gesto(w2.h, "porta") then B.cenario(w2.h, "stand_wait", 5) end; Q.dizer(w2.h, "Entrega!", "Delivery!", 22) end }
            elseif n == 3 then -- a foto de que entregou
                return { tipo = "foto", x = e.x + sin(e.r) * 1.7, y = e.y - cos(e.r) * 1.7, z = e.z, ox = e.x, oy = e.y, cen = "stand_cellphone_camera", seg = 6, chega = 1.0 }
            end
            return nil
        end, acabou = terminou })
end
table.insert(SERVICOS, { nome = "entrega", peso = function(): number return if hora(8, 21) and chuva() < 0.6 then 3.2 * clamp(eco("compras", 1), 0.7, 1.8) else 0 end, comecar = function(): boolean return com_endereco("loja", function(e) return entregar(false, e) end) end })

table.insert(SERVICOS, { nome = "carteiro", peso = function(): number return if dia_util() and hora(8.5, 16.5) and chuva() < 0.5 then 2.2 else 0 end, comecar = function(): boolean
    if B.procurando() or Casa.procurando() then return false end
    B.procurar(Casa.CORREIO, eu.x, eu.y, eu.z, 80, function(l)
        if Q.obra or not Q.calmo(35) then return end
        if #l == 0 then com_endereco("loja", function(e) return entregar(true, e) end); return end -- rua sem caixa de correio: leva uma encomenda
        table.insert(l, 1, table.remove(l, math.random(1, math.min(#l, 3)))) -- comeca por uma das mais perto: a primeira pode estar numa curva
        local p = l[1]
        local ok = Q.comecar({ tipo = "carteiro", estaciona = true, x = p.x, y = p.y, z = p.z, longe_da_rua = 45, teto = 170, comboio = { Q.viatura("correio", { "carteiro" }) }, roupa = { carteiro = { "s_m_x_aa_postalworker_00", "s_f_x_aa_postalworker_00" } },
            escolher = function(_o: any, _g: any, w: any): any
                local c = l[w.feitos + 1]
                if not c or w.feitos >= 4 then return nil end
                -- a boca da caixa fica do lado -Y do modelo
                return { tipo = "carta", x = c.x + sin(c.r) * 0.85, y = c.y - cos(c.r) * 0.85, z = c.z, ox = c.x, oy = c.y, seg = 5.7, chega = 0.9,
                    ao_chegar = function(w2) if not gesto(w2.h, "carta") then B.cenario(w2.h, "stand_inspect", 7) end; if w2.feitos == 1 then Q.dizer(w2.h, "Conta, conta, propaganda...", "Bill, bill, junk mail...") end end }
            end, acabou = terminou })
        if not ok then prox_equipe = B.agora + 20 end
    end)
    return true
end })

table.insert(SERVICOS, { nome = "mudanca", peso = function(): number return if hora(8.5, 18) and chuva() < 0.15 then (if B.E.fds == true then 2 else 0.8) * (if (tonumber(B.E.dia) or 15) >= 27 or (tonumber(B.E.dia) or 15) <= 3 then 1.8 else 1) else 0 end, comecar = function(): boolean
    return com_endereco("casa", function(e)
    local n, pilha = 0, {}
    local rua = rua_da(e)
    local lugares = Casa.lugares(e, 6)
    return Q.comecar({ tipo = "mudança", estaciona = true, passa = 0, x = rua.x, y = rua.y, z = rua.z, longe_da_rua = 45, teto = 300 + max(0, (rua.d or 0) - 20) * 4, comboio = { Q.viatura("mudanca", { "carregador", "carregador" }, { portas = true }) },
        roupa = { carregador = { "s_m_x_aa_contractor_00", "s_m_x_aa_deliverydriverindependent_00", "a_m_y_aa_genpop_casual_mixed_mid_00" } },
        ao_criar = function(o: any, g: any)
            local l = {}
            for i = 1, #lugares do table.insert(l, "prop_am_box_cardboard_sahara_0" .. ({ "1a", "4a", "1a", "3a", "4a", "1a" })[i]) end
            encher(o, g, l)
        end,
        escolher = function(o: any, g: any, w: any): any
            if w.caixa then
                n += 1
                local q = lugares[(n - 1) % #lugares + 1]
                if n == 2 then Q.dizer(w.h, um({ "Cuidado que essa é a louça!", "Onde vai o sofá mesmo?" }), um({ "Careful, that one's the china!", "Where does the couch go again?" })) end
                return pousar(w, q.x, q.y, q.z, e.r, nil, pilha)
            end
            local t = tirar_do_carro(o, g, w)
            if t then return t end
            if w.feitos < 2 then return { tipo = "conferir", x = e.x + sin(e.r) * 2, y = e.y - cos(e.r) * 2, z = e.z, ox = e.x, oy = e.y, cen = "stand_clipboard_inventory", seg = 14, chega = 1.6 } end
            return nil
        end, acabou = function(o: any, certo: boolean)
            for i, h in ipairs(pilha) do deixar(h, 25 + i * 9) end -- o morador novo vai levando para dentro
            terminou(o, certo)
        end })
    end)
end })

-- carro do sorvete: a musiquinha chama, ele encosta no meio-fio, o vendedor vai para a janela e a fila se forma na calcada
local balcao: any = nil
local function dispensar(s: any) -- o vendedor vai embora: quem esperava segue a vida (os que nos trouxemos passam a ser gente comum da cidade)
    for _, l in ipairs({ s.fila or {}, s.comendo or {} }) do
        for _, f in ipairs(l) do
            if (f.nosso or l == s.fila) and B.existe(f.h) then B.passear(f.h) end
            if f.nosso then B.soltar(f.h) end
        end
    end
end
local function fechar_balcao()
    local s = balcao
    balcao = nil
    if s then dispensar(s) end
end
-- janela do furgao: 1,3 m para a direita do meio e 1,6 m para tras. Sentado ali dentro, o vendedor aparece da cintura para cima
local JANELA = { 0.35, -1.6, 0.10, "ambient@scenarios@shared@sit@barstool@atbar@feettogether@handsontable@female_a@average@base" }
local JANELA_H = { 0.35, -1.6, 0.15, "ambient@scenarios@shared@sit@barstool@atbar@feettogether@handsontable@male_a@average@base" }
-- troca de lugar em 0,7 s: some do volante, levanta e aparece na janela (e o contrario na hora de ir embora)
local troca_lugar: any = nil
local function trocar_lugar(g: any, w: any, para: string) troca_lugar = { g = g, w = w, para = para, t = B.agora, passo = 1 } end
local function cuidar_troca()
    local c = troca_lugar
    local g, w, k = c.g, c.w, (B.agora - c.t) / 0.35
    if not B.existe(w.h) or not B.existe(g.h) then troca_lugar = nil; return end
    local j = if w.homem then JANELA_H else JANELA
    if c.passo == 1 then
        nat("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", w.h, floor(255 * clamp(1 - k, 0, 1)), false)
        if k < 1 then return end
        c.passo, c.t = 2, B.agora
        if c.para == "janela" then nat("TASK::TASK_LEAVE_VEHICLE", "h,h,i32,h,u64,i32->", w.h, g.h, 16, B.NADA, 0, 0) -- 16 = sai do banco na hora, sem abrir a porta
        else
            pcall((vise :: any).anim.stop, w.h, j[4], "base")
            nat("ENTITY::DETACH_ENTITY", "h,b,b->", w.h, false, false)
            nat("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", w.h, g.h, -1)
        end
    elseif c.passo == 2 then
        if c.para == "janela" then
            local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", g.h, -1)
            if ok and B.valido(m) then -- ainda no banco
                if B.agora - c.t > 2.5 then troca_lugar = nil; nat("ENTITY::RESET_ENTITY_ALPHA", "h->", w.h); log("o vendedor nao saiu do volante")
                elseif B.agora - c.t > 0.8 and not c.outro then c.outro = true; nat("PED::_WARP_PED_OUT_OF_VEHICLE", "h->", w.h) end
                return
            end
            if not c.saiu then c.saiu = B.agora; nat("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", w.h, false, false); return end
            nat("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", w.h, g.h, -1, j[1], j[2], j[3], 0, 0, -pi / 2, false, false, false, false, 2)
            if B.inteira(w.h) then pcall((vise :: any).anim.play, w.h, j[4], "base", { flags = 1, blend_in = 8, auto_request = true, timeout = 3 }) end
        end
        c.passo, c.t = 3, B.agora + 0.25
    elseif k >= 0 then
        nat("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", w.h, floor(255 * clamp(k, 0.05, 1)), false)
        if k >= 1 then nat("ENTITY::RESET_ENTITY_ALPHA", "h->", w.h); troca_lugar = nil end
    end
end
table.insert(SERVICOS, { nome = "sorvete", peso = function(): number
    local sens = tonumber(B.E.sens) or 25
    if not hora(13, 19.8) or chuva() > 0.04 or sens < 24 then return 0 end
    return (if B.E.fds == true or B.folga then 2.6 else 1.1) * clamp((sens - 20) / 8, 0.5, 1.4)
end, comecar = function(): boolean
    local l = junto_a_rua(30, 85, 1.2, 1.4)
    if not l or not (perto_de_gente(l.x, l.y) or #B.listar("gente", l.x, l.y, l.z, 40, 8) >= 5) then return false end
    return Q.comecar({ tipo = "carro do sorvete", estaciona = true, passa = 0, rumo = l.r, x = l.x, y = l.y, z = l.z, longe_da_rua = 30, teto = 190, musica = true, vel = 7, fica_dentro = true, comboio = { { "taco", { "sorveteiro" } } },
        roupa = { sorveteiro = { "s_f_x_aa_restaurantstafficecream_00", "s_f_x_aa_restaurantstafficecream_00", "s_m_x_aa_foodtruckstaff_00" } },
        ao_parar = function(_o: any, g: any)
            local w = g.gente[1]
            if w and B.existe(w.h) then w.homem = sim("PED::IS_PED_MALE", w.h); trocar_lugar(g, w, "janela") end
        end,
        antes_de_ir = function(_o: any, g: any)
            fechar_balcao()
            if g.gente[1] then trocar_lugar(g, g.gente[1], "volante") end
        end,
        escolher = function(_o: any, g: any, w: any): any
            if w.feitos >= 1 and (w.feitos >= 4 or not balcao or #balcao.fila == 0) then return nil end -- ainda tem fila: fica mais um pouco
            local x, y, z = do_carro(g, 1.0, -1.6)
            local cx, cy = do_carro(g, 2.25, -1.6) -- o fregues, do lado de fora da janela
            local cz = B.chao(cx, cy, z + 1.5) or z - 0.8
            return { tipo = "balcao", fixo = true, x = x, y = y, z = cz, seg = if w.feitos == 0 then 70 else 25, chega = 9, sem_parar = true,
                ao_chegar = function(w2)
                    if balcao then return end
                    balcao = { h = w2.h, x = x, y = y, z = cz, frente = B.rumo(x, y, cx, cy), bx = cx, by = cy, fila = {}, comendo = {}, raio = 46, maximo = 5 }
                    Q.dizer(w2.h, um({ "Olha o sorvete! Tem de manga e de coco!", "Sorvete geladinho, seis dólares!" }), um({ "Ice cream! We got mango and coconut!", "Ice cold cones, six bucks!" }), 24)
                end }
        end, acabou = function(o: any, certo: boolean) fechar_balcao(); terminou(o, certo) end })
end })
local musica: any = nil
local function cuidar_musica()
    local o = Q.obra
    local g = if o and o.musica then o.grupos[1] else nil
    local x, y, z = nil, 0, 0
    if g and g.h then x, y, z = B.onde(g.h) end
    if not x then
        if musica then if musica.id then pcall(vise.audio.stop, musica.id) end; musica = nil end
        return
    end
    if musica and B.agora < musica.ate then if musica.id then pcall(vise.audio.move, musica.id, x, y, z + 2.2) end; return end
    if g.fase == "dirigindo" or g.fase == "saindo" or not musica or B.agora > musica.ate + 24 then -- parado, toca so de vez em quando
        local id = B.tocar("sorvete", x, y, z + 2.2, if B.S.lugar == "fechado" then 0.3 elseif eu.carro then 0.5 else 0.8, 8, 190)
        musica = { id = id, ate = B.agora + (if id then 19.6 else 3) }
    end
end

-- equipe de TV: vai atras da noticia (tornado, queimada, furacao). Chega num furgao branco, tira a camera e o microfone de cima das maletas
-- de equipamento, grava tres trechos com o acontecido ao fundo, guarda tudo e vai embora (refeita em 26/12/2026)
local pauta: any = nil
local FALAS_TV = {
    tornado = { "Um tornado passou por aqui há poucos minutos.", "A tornado came through here just minutes ago.", "Moradores contam que o barulho parecia um trem.", "Neighbors say it sounded like a freight train.",
        "O serviço de meteorologia ainda vai medir a força dele.", "The weather service still has to rate its strength.", "Cuidado com fios caídos e vidro quebrado na rua.", "Watch for downed wires and broken glass." },
    queimada = { "O fogo avança com o vento e os bombeiros já estão no local.", "The wind is pushing the fire and crews are on scene.", "Se você mora aqui perto, feche as janelas.", "If you live nearby, keep your windows shut.",
        "A fumaça atrapalha quem dirige: farol baixo e devagar.", "Smoke is cutting visibility: low beams and slow down.", "No tempo seco, uma faísca já começa um incêndio.", "In this dry weather, one spark is all it takes." },
    furacao = { "É possível ver o estrago que o furacão deixou.", "You can see what the hurricane left behind.", "Ainda falta luz em vários bairros.", "Several neighborhoods are still in the dark.",
        "As equipes de energia já estão na rua.", "Power crews are already out on the streets.", "Gerador, só do lado de fora de casa: o gás mata.", "Keep generators outside: the exhaust can kill." },
}
-- o que vem no furgao, na beirada, do lado e na altura da mao direita de cada um: { modelo, para o lado, para dentro, acima do assoalho, giros }.
-- A camera fica com o corpo em cima da maleta baixa, a lente para dentro do carro e a alca de cima virada para quem chega
local APARELHOS: { [string]: { any } } = {
    maleta_baixa = { "prop_am_flightcase_01c", -0.36, 0.285, 0, 0, 0, pi / 2 }, maleta_alta = { "prop_am_flightcase_01b", 0.42, 0.42, 0, 0, 0, 0 },
    camera = { "prop_am_camera_shoulderrig_01a", -0.36, 0.17, 0.307, 0, 0, pi }, reporter = { "prop_am_microphone_reporter_weazel_01a", 0.42, 0.155, 0.585, -pi / 2, 0, 0 },
}
local function aparelhos(o: any, g: any) -- criados junto com o carro, longe da vista. O que o jogo nao criou e pedido de novo no caminho, debaixo da rua
    if not seguro.pode("objetos") or not B.existe(g.h) then return end
    local novo = o.aparelhos == nil
    if novo then o.aparelhos = {}; TV.preparar() end
    local _, borda = Q.fundo(g)
    local x, y, z = B.onde(g.h)
    local n = 0
    for nome, a in pairs(APARELHOS) do
        if o.aparelhos[nome] ~= nil then continue end
        n += 1
        o.aparelhos[nome] = false -- pedido
        B.objeto(a[1], (x or 0) + (if novo then 3 else 0), y + (if novo then 3 else 0), z + (if novo then 2 + n * 0.5 else -6 - n * 0.5), function(h)
            if not h then o.aparelhos[nome] = nil; return end
            if Q.obra ~= o or not B.existe(g.h) then B.apagar(h); return end
            local lugar = { carro = g.h, x = a[2], y = borda + a[3], z = Q.assoalho(g) + a[4], rx = a[5], ry = a[6], rz = a[7] }
            TV.no_carro(h, lugar)
            o.aparelhos[nome] = { h = h, lugar = lugar, onde = "carro", vezes = 0, quedas = 0 }
        end)
    end
end
TV.caiu = function(obj: any) -- tombo ou susto
    local o = Q.obra
    for papel, c in pairs((o and o.aparelhos) or {}) do
        if c and c.h == obj then
            c.onde = "chao"
            c.quedas += 1
            for _, w in ipairs(o.grupos[1].gente) do if w.papel == papel and w.tarefa and w.tarefa.fase == nil then w.tarefa = nil end end -- estava andando com ele: primeiro apanha
            return
        end
    end
    deixar(obj, 40)
end
local function mexer_no_aparelho(g: any, w: any, c: any, tipo: string): any -- tirar do furgao ou por de volta
    local lado = APARELHOS[w.papel][2] - 0.17 -- a mao direita e que pega
    if Q.disputa(g, w, lado, 0.6) then return "vez" end
    c.vezes += 1
    local t: any
    t = Q.na_carga(g, tipo, lado, "aparelho", function(_t): boolean
        local function pronto(certo: boolean) t.acabou = true; if certo then c.vezes = 0 end end
        if tipo == "tirar" then
            c.onde = "mao"
            TV.tirar(w.h, c.h, pronto, if w.papel == "camera" then "camera" else "mao")
        else TV.guardar(w.h, function(certo) if certo then c.onde = "carro" end; pronto(certo) end, c.lugar) end
        return true
    end)
    return t
end
local function apanhar_aparelho(w: any, c: any): any -- caiu no chao: um passo antes dele, com a mao direita no rumo
    local x, y, z = B.onde(c.h)
    local px, py = B.onde(w.h)
    local r = B.rumo(px or x, py or y, x, y)
    local tx, ty = x + sin(r) * 0.8 - cos(r) * 0.17, y - cos(r) * 0.8 - sin(r) * 0.17
    local t: any = { tipo = "apanhar_aparelho", interna = true, x = tx, y = ty, z = B.chao(tx, ty, z + 0.6) or z, ox = tx - sin(r) * 2, oy = ty + cos(r) * 2, seg = 6, chega = 0.3, justo = true, sem_parar = true }
    t.ao_chegar = function(w2)
        c.onde = "mao"
        TV.tirar(w2.h, c.h, function(_certo) t.acabou = true end, if w.papel == "camera" then "camera" else "mao", true)
    end
    return t
end
-- um lugar na calcada de onde se ve o acontecido, com o cinegrafista e o reporter fora da rua e nada entre os dois
local function lugar_da_tv(p: any): (number?, number, number, number, number)
    local a = B.rumo(p.x, p.y, eu.x, eu.y)
    for volta = 1, 2 do
        for _, longe in ipairs({ 28, 21, 36, 45 }) do
            for _, giro in ipairs({ 0, 0.45, -0.45, 0.9, -0.9, 1.5, -1.5 }) do
                local x, y, z = B.calcada(p.x - sin(a + giro) * longe, p.y + cos(a + giro) * longe, p.z or eu.z, 40)
                if not x then continue end
                local d = max(1, dist(p.x, p.y, x, y))
                local dx, dy = (p.x - x) / d, (p.y - y) / d
                local cx, cy, rx, ry = x - dx * 0.9, y - dy * 0.9, x + dx * 2.6, y + dy * 2.6
                local cz, rz = B.chao(cx, cy, z + 1), B.chao(rx, ry, z + 1)
                if cz and rz and abs(cz - rz) < 0.4 and not Q.R.na_pista(cx, cy, cz) and not Q.R.na_pista(rx, ry, rz) and B.livre(cx, cy, cz + 1.2, rx + dx * 0.6, ry + dy * 0.6, rz + 1.2)
                    and (volta == 2 or B.livre(rx, ry, rz + 1.9, p.x - dx * 6, p.y - dy * 6, (p.z or z) + 3)) then return x, y, z, dx, dy end
            end
        end
    end
    return nil, 0, 0, 0, 0
end
local function filmar(o: any, w: any, x: number, y: number, z: number, dx: number, dy: number): any
    local t: any = { tipo = "filmar", x = x - dx * 0.9, y = y - dy * 0.9, z = z, ox = x + dx * 2.6, oy = y + dy * 2.6, seg = 150, chega = 0.3, justo = true, sem_parar = true }
    t.ao_chegar = function(w2) TV.filmar(w2.h, true) end
    t.ver = function()
        if not TV.tem(w.h) then o.gravando, t.acabou = nil, true; return end
        if o.posto and not o.gravando and not o.fim_ao_vivo and B.agora - t.desde > 1.5 then
            o.gravando = B.agora
            Q.dizer(w.h, "Três, dois, um... gravando!", "Three, two, one... rolling!", 26)
        end
        if not o.fim_ao_vivo then return end
        if not t.corta then
            t.corta, o.gravando = B.agora + 1.2, nil
            Q.dizer(w.h, "Valeu, ficou ótimo!", "That's a wrap. Looked great!", 26)
        elseif B.agora > t.corta then
            if t.baixou then t.acabou = B.agora > t.corta + 0.5 else t.baixou = true; TV.filmar(w.h, false) end
        end
    end
    return t
end
local function ao_vivo(o: any, w: any, falas: { string }, x: number, y: number, z: number, dx: number, dy: number): any
    local t: any = { tipo = "ao vivo", x = x + dx * 2.6, y = y + dy * 2.6, z = z, ox = x - dx * 0.9, oy = y - dy * 0.9, seg = 120, chega = 0.3, justo = true, sem_parar = true }
    local prox, falando, segunda = 0.0, false, 0.0
    o.trecho = o.trecho or 0
    local function dizer(pt: string?, en: string?) if pt and en then Q.dizer(w.h, pt, en, 26) end end
    t.ao_chegar = function() o.posto = true end
    t.ver = function()
        if not TV.tem(w.h) then o.posto, t.acabou = nil, true; return end
        local a = B.agora
        if falando and (a > prox or not o.gravando) then
            falando, prox = false, a + 3.6
            TV.fora_do_ar(w.h)
        elseif falando then
            if segunda > 0 and a > segunda then segunda = 0; dizer(falas[o.trecho * 4 - 1], falas[o.trecho * 4]) end
        elseif o.trecho >= 3 then
            if a > prox - 3 then o.posto, o.fim_ao_vivo, t.acabou = nil, true, true end
        elseif o.gravando and a > max(prox, o.gravando + 3.7) then -- no ar
            o.trecho += 1
            falando, prox, segunda = true, a + (if o.trecho == 3 then 6 else 10.5), if o.trecho == 3 then 0 else a + 5.2
            TV.no_ar(w.h, true)
            if o.trecho == 3 then
                local bairro = B.nome(B.E.bairro or "Leonida")
                dizer("Ao vivo de " .. bairro .. ", para a Weazel News.", "Reporting live from " .. bairro .. ", Weazel News.")
            elseif o.trecho == 1 then
                local h = tonumber(B.E.hf) or 12
                B.falar(w.h, "oi")
                dizer((if h < 5 or h >= 18 then "Boa noite. " elseif h < 12 then "Bom dia. " else "Boa tarde. ") .. falas[1], (if h < 5 or h >= 18 then "Good evening. " elseif h < 12 then "Good morning. " else "Good afternoon. ") .. falas[2])
            else dizer(falas[5], falas[6]) end
        end
    end
    return t
end
local function equipe_de_tv(): boolean
    local p = pauta
    pauta = nil
    if not p or B.agora - p.t > 900 or dist(p.x, p.y, eu.x, eu.y) > 260 then return false end
    local x, y, z, dx, dy = lugar_da_tv(p) -- a camera olha para o lugar do acontecido; o reporter fica na frente dela
    if not x then return false end
    local falas = (FALAS_TV :: any)[p.tipo] or FALAS_TV.tornado
    local ok = Q.comecar({ tipo = "equipe de TV", estaciona = true, passa = 0, x = x, y = y, z = z, longe_da_rua = 90, teto = 260, comboio = { Q.viatura("tv", { "camera", "reporter" }, { portas = true }) },
        roupa = { camera = { "s_m_x_aa_photographer_00" }, reporter = { "s_f_x_aa_officeworkermid_00", "a_f_m_aa_corporate_formal_mixed_high_00" } },
        ao_criar = function(o: any, g: any) aparelhos(o, g) end,
        escolher = function(o: any, g: any, w: any): any
            local c = o.aparelhos and o.aparelhos[w.papel]
            if not c or not B.existe(c.h) or c.quedas > 2 then o.fim_ao_vivo = true; return nil end -- sem camera ou sem microfone nao tem reportagem
            if c.onde == "mao" and not TV.tem(w.h) then c.onde = "chao" end
            if c.onde == "carro" then
                if c.vezes >= 3 then o.fim_ao_vivo = true end
                return if o.fim_ao_vivo then nil else mexer_no_aparelho(g, w, c, "tirar")
            elseif c.onde == "chao" then return apanhar_aparelho(w, c)
            elseif o.fim_ao_vivo then return if c.vezes >= 3 then nil else mexer_no_aparelho(g, w, c, "guardar") end
            return if w.papel == "camera" then filmar(o, w, x, y, z, dx, dy) else ao_vivo(o, w, falas, x, y, z, dx, dy)
        end,
        terminar = function(o: any, _g: any, w: any, _t: any) if TV.tem(w.h) then o.fim_ao_vivo = true end end, -- gravou tudo, ou nao deu para chegar la
        antes_de_ir = function(o: any, g: any) -- ninguem entra no carro com a camera no ombro
            for _, w in ipairs(g.gente) do
                local c = o.aparelhos and o.aparelhos[w.papel]
                if TV.tem(w.h) then TV.entregar(w.h); if c then TV.no_carro(c.h, c.lugar); c.onde = "carro" end end
            end
        end,
        fim_do_grupo = function(o: any, g: any)
            for _, w in ipairs(g.gente) do if TV.tem(w.h) then TV.largar(w.h) end end
            for _, c in pairs(o.aparelhos or {}) do if c then deixar(c.h, if c.onde == "carro" then 1 else 40) end end
        end,
        acabou = terminou })
    if ok then pcall(vise.events.emit, "leonida:reportagem", { tipo = p.tipo, x = p.x, y = p.y, bairro = B.E.bairro or "" }) end
    return ok
end
local function cuidar_tv() -- todo quadro
    if next(TV.com) ~= nil then TV.cuidar() end
    local o = Q.obra
    if not o or not o.aparelhos then return end
    local g = o.grupos[1]
    if B.E.noite == true then
        local cam: any, fala: any = nil, nil
        for _, w in ipairs(g.gente) do if w.papel == "camera" then cam = w.h elseif w.papel == "reporter" then fala = w.h end end
        if cam and fala then TV.luz(cam, fala) end
    end
    if g.fase == "dirigindo" and B.agora > (o.prox_aparelhos or 0) then o.prox_aparelhos = B.agora + 2; aparelhos(o, g) end
end
local function marcar_pauta(tipo: string, d: any)
    if CFG.tv and type(d) == "table" and type(d.x) == "number" then pauta = { tipo = tipo, x = d.x, y = d.y, z = d.z, t = B.agora, em = B.agora + 45 + rand() * 40 } end
end
pcall(vise.events.on, "leonida:socorro", function(d: any) if type(d) == "table" then marcar_pauta(if d.tipo == "furacao" then "furacao" else "tornado", d) end end)
pcall(vise.events.on, "leonida:queimada", function(d: any) if type(d) == "table" and d.fase == "comeco" then marcar_pauta("queimada", d) end end)

local ancora = { x = 0, y = 0, t = 0 } -- ha quanto tempo voce esta por esta area
local prox_ancora = 0.0
local function cuidar_ancora()
    if B.agora < prox_ancora then return end
    prox_ancora = B.agora + 1
    if dist(eu.x, eu.y, ancora.x, ancora.y) > 170 then ancora = { x = eu.x, y = eu.y, t = B.agora } end
end
local function pode_trabalhar(): boolean
    return Q.calmo(60) and not ocupados and B.E.no_mato ~= true and chuva() < 0.75 and B.agora - ancora.t > 22 and (eu.v or 0) < 14
end
local function sortear()
    if not CFG.equipes or Q.obra or B.procurando() or B.criando() > 2 or B.agora < prox_equipe then return end
    prox_equipe = B.agora + 7
    if not pode_trabalhar() then return end
    if pauta and B.agora > pauta.em then if equipe_de_tv() then return end end
    local total, l = 0.0, {}
    for _, s in ipairs(SERVICOS) do
        local p = s.peso() * (if s.nome == ultimo then 0 else 1) / (1 + (repetido[s.nome] or 0) * 0.6)
        if p > 0 then total += p; table.insert(l, { s, total }) end
    end
    local k = rand() * total
    for _, q in ipairs(l) do
        if k <= q[2] then
            local ok, foi = pcall(q[1].comecar)
            if not ok then log("falha em " .. q[1].nome .. ": " .. tostring(foi)); prox_equipe = B.agora + 60
            elseif foi then ultimo = q[1].nome; repetido[ultimo] = (repetido[ultimo] or 0) + 1; prox_equipe = B.agora + 30 end
            return
        end
    end
end

-- ------------------------------------------------------------------ quem trabalha sozinho
local so: any = nil -- { tipo, h, x, y, z, r, obj }
local prox_so = 0.0
local function acabar_so(motivo: string)
    local s = so
    if not s then return end
    so = nil
    prox_so = B.agora + 90 + rand() * 120
    if s.cena then K.parar(s.cena) end
    dispensar(s)
    if s.h and B.existe(s.h) then
        if motivo == "susto" then nat("TASK::TASK_FLEE_PED", "h,h,i32,u64->", s.h, eu.jog, 4, "0x0"); B.soltar(s.h) else B.apagar(s.h) end
    end
    for _, h in ipairs(s.objs or {}) do deixar(h, 0) end
    log(s.tipo .. " foi embora: " .. motivo)
end
local SOZINHOS = {
    placa = { peso = function(): number return if hora(10, 18.5) and chuva() < 0.1 then 1.2 + 5 * eco("liquidacao", 0) else 0 end, modelos = { "a_m_y_aa_genpop_casual_mixed_mid_00", "a_f_y_aa_genpop_casual_mixed_mid_00", "a_m_x_aa_genpopbasic_mixed_mixed_low_00" }, fim = 18.8 },
    carrinho = { peso = function(): number return if hora(10, 21) and chuva() < 0.08 and (tonumber(B.E.sens) or 25) > 16 then 1.2 + 1.5 * eco("turismo", 0.65) else 0 end, modelos = { "s_m_x_aa_foodtruckstaff_00", "s_f_x_aa_foodtruckstaff_00", "s_m_x_aa_concessionstaff_00", "s_f_x_aa_concessionstaff_00" }, fim = 21.5 },
    fiscal = { peso = function(): number return if hora(8, 18) and chuva() < 0.3 then 1.5 else 0 end, modelos = { "s_m_x_aa_parkingattendant_00", "s_f_x_aa_parkingattendant_00" }, fim = 18.5 },
}
-- ------------------------------------------------------------------ o fiscal do estacionamento
-- Vai a pe ate um carro parado e vazio por perto, encosta do lado da calcada, anota a placa e deixa o papel no para-brisa
local Multa: any = { papel = "prop_am_cs_receipt_cafe_01a", ha = { [0] = true, true, true, true, true, true, true, true, [9] = true, [12] = true } } -- ha = carros de passeio, picapes e vans (moto e bicicleta nao tem para-brisa onde deixar)
do
    local r1, r2, r3, r4 = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
    -- O vidro nao segura o raio (ele bate no painel, la dentro). O carro diz onde fica o meio do para-brisa (osso "windscreen"); dali para tras, o primeiro
    -- ponto bem mais alto e a beirada do teto; e o vidro vai dela ate o fim do capo, do outro lado do meio (medido em 45 modelos em 26/12/2026: a linha passa
    -- de 1 a 4 cm acima do painel em todos). O carro so tem corpo para o raio com voce por perto, que e quando da para ver o papel
    function Multa.para_brisa(c: any, lado: number): (number?, number, number, number) -- o lugar do papel no carro e a inclinacao do vidro
        local ok0, i = nat("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", c, vise.joaat("windscreen"))
        if not ok0 or type(i) ~= "number" or i < 0 then return nil, 0, 0, 0 end
        local okb, bx, by, bz = nat("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", c, i)
        local OFF = "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS"
        local ok1, ox, oy, oz = nat(OFF, "h,v3->v3", c, 0, 0, 0)
        local ok2, yx, yy, yz = nat(OFF, "h,v3->v3", c, 0, 1, 0)
        local ok3, zx, zy, zz = nat(OFF, "h,v3->v3", c, 0, 0, 1)
        local ok4, lx, ly, lz = nat(OFF, "h,v3->v3", c, 0.4 * lado, 0, 0)
        if not (okb and ok1 and ok2 and ok3 and ok4) or not bx then return nil, 0, 0, 0 end
        yx, yy, yz, zx, zy, zz = yx - ox, yy - oy, yz - oz, zx - ox, zy - oy, zz - oz
        local wy, wz = (bx - ox) * yx + (by - oy) * yy + (bz - oz) * yz, (bx - ox) * zx + (by - oy) * zy + (bz - oz) * zz
        local function altura(q: number): number? -- a lataria vista de cima do carro, q metros a frente do meio dele
            local px, py, pz = lx + yx * q, ly + yy * q, lz + yz * q
            local ok, h = nat("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", px + zx * 3.2, py + zy * 3.2, pz + zz * 3.2, px - zx * 0.5, py - zy * 0.5, pz - zz * 0.5, 2, eu.jog, 7)
            if not ok or type(h) ~= "number" or h == 0 then return nil end
            buffer.fill(r1, 0, 0); buffer.fill(r2, 0, 0)
            local okr, st = nat("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->i32", h, r1, r2, r3, r4, false)
            if not okr or st ~= 2 or buffer.readu32(r1, 0) == 0 then return nil end
            return (buffer.readf32(r2, 0) - ox) * zx + (buffer.readf32(r2, 4) - oy) * zy + (buffer.readf32(r2, 8) - oz) * zz
        end
        local ty, tz = nil :: number?, 0.0
        for k = 0, 36 do -- a beirada do teto (num conversivel, a moldura do vidro)
            local a = altura(wy - 0.06 - k * 0.025)
            if a and a > wz + 0.1 then ty, tz = wy - 0.05 - k * 0.025, a; break end
            if k == 0 and not a and not altura(wy - 0.5) then return nil, 0, 0, 0 end -- sem corpo: voce esta longe
        end
        if not ty then return nil, 0, 0, 0 end
        local fim = 2 * wy - ty + 0.03
        local capo = nil :: number?
        for k = 0, 3 do local a = altura(fim - 0.07 + k * 0.05); if a then capo = max(capo or -9, a) end end
        if not capo then return nil, 0, 0, 0 end
        local comp, inc = math.sqrt((fim - ty) ^ 2 + (tz - capo) ^ 2), math.atan2(tz - capo, fim - ty)
        if comp < 0.4 or comp > 1.7 or inc < 0.2 or inc > 1.25 or abs(capo + (fim - wy) * math.tan(inc) - wz) > 0.1 then return nil, 0, 0, 0 end -- vidro que dobra, carro sem teto...
        return 0.4 * lado, fim - cos(inc) * 0.2 + sin(inc) * 0.025, capo + sin(inc) * 0.2 + cos(inc) * 0.025, inc + 0.04 -- a ponta de baixo no limpador; o vidro e um pouco abaulado
    end
    function Multa.carro(s: any, x: number, y: number, z: number): any -- o mais perto dele, ate onde se vai a pe
        local melhor, md = nil, 30
        for _, h in ipairs(B.listar("carro", x, y, z, 30, 24)) do
            if (s.vistos and s.vistos[h]) or h == eu.carro or B.meus[h] or B.vel(h) > 0.1 then continue end
            local cx, cy, cz = B.onde(h)
            if not cx or abs(cz - z) > 2 or dist(cx, cy, x, y) >= md then continue end
            local okc, classe = nat("VEHICLE::GET_VEHICLE_CLASS", "h->u32", h)
            local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", h, -1)
            if okc and Multa.ha[classe] and ok and not B.valido(m) then melhor, md = h, dist(cx, cy, x, y) end
        end
        return melhor
    end
    function Multa.lugar(h: any, x: number, y: number, z: number): any -- onde ele fica: do lado do para-brisa, de preferencia fora da rua
        local cx, cy, cz = B.onde(h)
        local m = B.medidas(B.modelo(h))
        if not cx or not m then return nil end
        local r = Q.rumo_de(h)
        local fx, fy, dx, dy = -sin(r), cos(r), cos(r), sin(r)
        local melhor, mp, por_que = nil, 1e9, ""
        for _, lado in ipairs({ 1, -1 }) do
            local q, meia = m.y1 * 0.42, clamp(max(m.x1, -m.x0), 0.8, 1.3)
            local px, py = cx + fx * q + dx * lado * (meia + 0.8), cy + fy * q + dy * lado * (meia + 0.8) -- chega aqui...
            local ex, ey = cx + fx * q + dx * lado * (meia + 0.12), cy + fy * q + dy * lado * (meia + 0.12) -- ...e encosta aqui
            local c = B.chao(px, py, cz + 1.2)
            local solto = c ~= nil and B.livre(px, py, c + 1, ex, ey, c + 1)
            if not c or not solto or abs(c - z) >= 1.2 then por_que ..= string.format(" [lado %d: chao %s, livre %s]", lado, if c then string.format("%.2f de %.2f", c, z) else "nenhum", tostring(solto))
            else
                local p = dist(px, py, x, y) + (if Q.R.na_pista(px, py, c + 0.3) then 25 else 0)
                if p < mp then melhor, mp = { x = px, y = py, z = c, ex = ex, ey = ey, vx = cx + fx * q, vy = cy + fy * q, lado = lado, m = m }, p end
            end
        end
        if not melhor then log("fiscal: carro sem lugar ao lado" .. por_que) end
        return melhor
    end
    Multa.espera, Multa.postos = {} :: { any }, {} :: { any } -- carros multados que ainda nao tem o papel, e os papeis ja postos
    function Multa.deixar(c: any, l: any): boolean -- o papel no para-brisa; some sozinho bem depois, longe da vista
        local px, py, pz, inc = Multa.para_brisa(c, l.lado)
        local x, y, z = B.onde(c)
        if not px or not x or not seguro.pode("objetos") then return false end
        B.objeto(Multa.papel, x, y, z, function(o) -- nasce dentro do carro e ja vai para o lugar
            if not o then return end
            if not B.existe(c) or B.vel(c) > 1 then B.apagar(o); return end
            nat("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", o, c, -1, px, py, pz, -inc, 0, 0.12 * l.lado, false, false, false, false, 2)
            Multa.papeis = (Multa.papeis or 0) + 1
            table.insert(Multa.postos, { o = o, h = c })
            deixar(o, 420)
        end, false)
        return true
    end
    function Multa.rever() -- longe de voce o carro nao tem corpo para medir o vidro: o papel dele espera voce chegar perto. E papel nenhum aguenta o vento de um carro andando
        if B.agora < (Multa.prox or 0) then return end
        Multa.prox = B.agora + 0.6
        for i = #Multa.espera, 1, -1 do
            local q = Multa.espera[i]
            local x, y = B.onde(q.h)
            if not x or B.vel(q.h) > 1 or B.agora - q.t > 420 then table.remove(Multa.espera, i)
            elseif dist(x, y, eu.x, eu.y) < 24 then
                q.n += 1
                if Multa.deixar(q.h, q.l) or q.n > 5 then table.remove(Multa.espera, i) end
            end
        end
        for i = #Multa.postos, 1, -1 do
            local q = Multa.postos[i]
            if not B.existe(q.o) then table.remove(Multa.postos, i)
            elseif not B.existe(q.h) or B.vel(q.h) > 7 then table.remove(Multa.postos, i); B.apagar(q.o) end
        end
    end
    -- um passo por vez: vai, encosta, anota, deixa o papel
    function Multa.cuidar(s: any, x: number, y: number, z: number)
        local h, l = s.alvo, s.lugar
        if not h then
            if B.agora < (s.troca or 0) or B.cego() then return end
            h = if (s.n or 0) < 8 then Multa.carro(s, x, y, z) else nil
            if not h then -- anda mais um pouco e olha de novo
                log(string.format("fiscal: nenhum carro para olhar aqui (%d por perto)", #B.listar("carro", x, y, z, 30, 24)))
                s.troca = B.agora + 14 + rand() * 8; s.n = 0; B.passear(s.h); s.x, s.y, s.z = x, y, z
                return
            end
            s.vistos = s.vistos or {}; s.vistos[h] = true
            l = Multa.lugar(h, x, y, z)
            if not l then s.troca = B.agora + 0.5; return end
            s.alvo, s.lugar, s.passo, s.t, s.andou = h, l, "indo", B.agora, B.agora
            B.ir(s.h, l.x, l.y, l.z, 1)
            return
        end
        local ax = B.onde(h)
        if not ax or B.vel(h) > 1 then -- o dono chegou e saiu
            log("fiscal: o carro " .. (if ax then "saiu" else "sumiu") .. " quando ele estava " .. tostring(s.passo))
            if s.passo == "anotando" then Q.dizer(s.h, "Ei! Volta aqui!", "Hey! Come back here!") end
            s.alvo, s.troca = nil, B.agora + 4
            B.cenario(s.h, "stand_wait", 10)
            return
        end
        local passou = B.agora - s.t
        if s.passo == "indo" then
            if B.vel(s.h) > 0.3 then s.andou = B.agora end
            local d = dist(x, y, l.x, l.y)
            if d < 1.1 or (d < 2.6 and B.agora - s.andou > 1.2) then s.passo, s.t = "encostando", B.agora; B.ir_reto(s.h, l.ex, l.ey, l.z, 1, B.rumo(l.ex, l.ey, l.vx, l.vy))
            elseif B.agora - s.andou > 5 or passou > 45 then s.alvo, s.troca = nil, B.agora + 1 end -- nao da para chegar: escolhe outro
        elseif s.passo == "encostando" then
            if dist(x, y, l.ex, l.ey) < 0.35 or passou > 4 then s.passo, s.t = "virando", B.agora; B.virar_para(s.h, l.vx, l.vy, z + 0.6, 1100) end
        elseif s.passo == "virando" then
            if passou > 1.2 then s.passo, s.t = "anotando", B.agora; s.dura = 13 + rand() * 7; B.cenario(s.h, um({ "stand_write_notebook", "stand_tablet" }), 30) end
        elseif s.passo == "anotando" then
            if passou > s.dura then s.passo, s.t = "guardando", B.agora; B.parar(s.h) end
        elseif s.passo == "guardando" then
            if passou > 1.4 then s.passo, s.t, s.pos = "papel", B.agora, nil; gesto(s.h, "carta") end
        elseif s.passo == "papel" then
            if passou > 1.9 and not s.pos then
                s.pos = true
                if not Multa.deixar(h, l) then table.insert(Multa.espera, { h = h, l = l, t = B.agora, n = 0 }) end
            end
            if passou > 4.2 then s.alvo, s.n, s.troca = nil, (s.n or 0) + 1, B.agora + 1.5; B.parar(s.h) end
        end
    end
end
-- O carrinho, visto de todos os lados no jogo em 26/12/2026: +x e o lado do vendedor (chapa e gavetas), -x o do fregues (cardapio com os precos); na
-- ponta -y ficam os molhos e os guardanapos, na +y o botijao e a barra de reboque. Ele fica ao comprido da calcada, entre o vendedor (de costas para
-- a rua) e quem compra
local VENDE, COMPRA = 0.95, 1.05 -- metros do meio do carrinho ate cada um
local function cabe_o_carrinho(x: number, y: number, z: number, dx: number, dy: number): boolean -- dx, dy = da rua para dentro da calcada
    if B.cego() then return false end
    local rx, ry = dy, -dx -- para onde aponta a barra de reboque, que e tambem para onde vai a fila
    local function em(d: number, r: number): (number, number) return x + dx * d + rx * r, y + dy * d + ry * r end -- d = para dentro da calcada; r = ao comprido dela
    local fila = VENDE + COMPRA
    -- o vendedor, as pontas do carrinho, quem compra e a fila: tudo no mesmo plano e em piso firme (nada de degrau nem de canteiro)
    for _, q in ipairs({ { 0, 0 }, { VENDE - 0.6, -1.4 }, { VENDE + 0.5, -1.4 }, { VENDE - 0.6, 1.9 }, { VENDE + 0.5, 1.9 }, { fila, 0 }, { fila, 1.3 }, { fila, 2.6 }, { fila + 0.8, 0 } }) do
        local a, b = em(q[1], q[2])
        local c = B.chao(a, b, z + 1.5)
        if not c or abs(c - z) > 0.16 then return false end
        local p = B.piso(a, b, c)
        if p == "grama" or p == "terra" or p == "areia" then return false end
    end
    -- nem placa, nem poste, nem hidrante, nem banco no meio (visto no jogo em 26/12/2026: ele ficou entre dois balizadores). Um risco a cada palmo e, para os
    -- postes mais finos, a lista de objetos dali
    local mx, my = em(1.2, 0.5)
    for _, h in ipairs(B.listar("objeto", mx, my, z + 0.6, 3, 40)) do
        local ox, oy = B.onde(h)
        if ox then
            local d, r = (ox - x) * dx + (oy - y) * dy, (ox - x) * rx + (oy - y) * ry
            if d > -0.5 and d < fila + 0.7 and r > -1.9 and r < 3 then return false end
        end
    end
    for i = 0, 17 do
        local a, b = em(-0.5 + i * 0.2, -1.8)
        local a2, b2 = em(-0.5 + i * 0.2, 3.0)
        if not B.livre(a, b, z + 0.5, a2, b2, z + 0.5) then return false end
    end
    for i = 0, 8 do -- a tampa da chapa e o guarda-sol
        local d = VENDE - 1.5 + i * 0.375
        for _, h in ipairs({ 1.4, 2.5 }) do
            local a, b = em(d, -1.7)
            local a2, b2 = em(d, 2)
            if not B.livre(a, b, z + h, a2, b2, z + h) then return false end
        end
    end
    return true
end
local function comecar_so(tipo: string): boolean
    local d = SOZINHOS[tipo]
    -- carrinho: o vendedor fica perto do meio-fio, de costas para a rua, e os fregueses do lado de dentro da calcada
    local l = junto_a_rua(45, 110, if tipo == "carrinho" then 0.8 else 1.3, if tipo == "carrinho" then 2.6 else 0.8, nil, nil, if tipo == "carrinho" then 0.55 else 0.8, nil, if tipo == "carrinho" then cabe_o_carrinho else nil)
    if not l or B.olhando(l.x, l.y, l.z) or not perto_de_gente(l.x, l.y) then return false end -- (a mesma folga de quem cria a pessoa: senao ela nao nascia)
    if tipo == "carrinho" and not seguro.pode("objetos") then return false end
    if tipo == "fiscal" and not Multa.carro({}, l.x, l.y, l.z) then return false end -- so onde ha carro parado para olhar
    local s: any = { tipo = tipo, x = l.x, y = l.y, z = l.z, r = l.r, objs = {}, desde = B.agora, fila = {}, comendo = {}, vez = 0, prox = 0, fim = d.fim }
    so = s
    local frente = if tipo == "carrinho" then l.r - pi / 2 else l.r + pi / 2 -- de frente para a calcada ou para a rua
    local function chega_a_pessoa()
        B.pessoa(um(d.modelos), l.x, l.y, l.z + 0.4, frente, function(h)
            if not h then if so == s then acabar_so("nao nasceu"); prox_so = B.agora + 30 end; return end
            if so ~= s then B.apagar(h); return end
            s.h = h
            nat("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, tipo == "carrinho")
            log(string.format("%s na calcada, a %.0f m", tipo, dist(l.x, l.y, eu.x, eu.y)))
        end, false, true)
    end
    if tipo == "carrinho" then -- o carrinho fica entre o vendedor e os fregueses; ele chega primeiro (um vendedor sem carrinho nao faz sentido, um carrinho sozinho por um instante faz)
        local x, y = l.x - sin(frente) * VENDE, l.y + cos(frente) * VENDE
        B.objeto("prop_am_food_cart_01a", x, y, l.z + 0.03, function(h)
            if not h then if so == s then so = nil; prox_so = B.agora + 30 end; return end
            if so ~= s then B.apagar(h); return end
            nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, frente - pi / 2) -- a chapa virada para o vendedor
            nat("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", h, false, false)
            s.carro_x, s.carro_y = x, y
            table.insert(s.objs, h)
            chega_a_pessoa()
        end, true)
        s.bx, s.by = l.x - sin(frente) * (VENDE + COMPRA), l.y + cos(frente) * (VENDE + COMPRA) -- onde o fregues para, junto do cardapio
        s.frente = frente
    else chega_a_pessoa() end
    return true
end
-- calcada vazia: alguem das redondezas vem comprar. Nasce longe e fora da sua vista, compra, come e segue andando pela cidade
local FREGUESES = { "a_m_x_aa_genpop_casual_mixed_mid_00", "a_f_x_aa_genpop_casual_mixed_mid_00", "a_m_x_aa_daywear_casual_mixed_mid_00", "a_f_x_aa_daywear_casual_mixed_mid_00",
    "a_m_y_aa_genpop_casual_mixed_mid_00", "a_f_y_aa_genpop_casual_mixed_mid_00", "a_m_x_aa_genpopcuban_casual_mixed_mid_00", "a_f_x_aa_genpopcuban_casual_mixed_mid_00",
    "a_m_x_aa_touristdaywear_casual_mixed_mid_00", "a_f_x_aa_touristdaywear_casual_mixed_mid_00" }
local function trazer_fregues(s: any)
    if s.vindo or (s.trouxe or 0) >= 8 then return end
    for _ = 1, 3 do
        local a, d = rand() * 6.283, 24 + rand() * 24
        local x, y, z = B.calcada(s.x + cos(a) * d, s.y + sin(a) * d, s.z, 12)
        if x and abs(z - s.z) < 2.5 and dist(x, y, s.x, s.y) > 18 and dist(x, y, s.x, s.y) < 55 and dist(x, y, eu.x, eu.y) > 16 and not B.olhando(x, y, z) then
            s.vindo = true
            B.pessoa(um(FREGUESES), x, y, z, B.rumo(x, y, s.x, s.y), function(h: any)
                s.vindo = nil
                if not h then return end
                if so ~= s and balcao ~= s then B.passear(h); B.soltar(h); return end
                s.trouxe = (s.trouxe or 0) + 1
                table.insert(s.fila, { h = h, nosso = true, etapa = "indo", t = 0, ate = B.agora + 150 })
            end, false, true)
            return
        end
    end
end
local function cuidar_fila(s: any) -- gente comum que passa e resolve comprar
    if B.agora < (s.prox_fila or 0) then return end
    s.prox_fila = B.agora + 0.2
    local rx, ry = cos(s.frente), sin(s.frente) -- a fila corre ao lado do balcao
    local function lugar(i: number): (number, number) return s.bx + rx * (i - 1) * 0.95, s.by + ry * (i - 1) * 0.95 end
    local function pode(f: any): boolean
        if not B.existe(f.h) then return false end
        if not f.nosso then return B.comum(f.h, true) end
        return not sim("ENTITY::IS_ENTITY_DEAD", f.h) and not sim("PED::IS_PED_FLEEING", f.h) and not sim("PED::IS_PED_RAGDOLL", f.h)
    end
    local function larga(f: any) if f.nosso then B.soltar(f.h) end end
    for i = #s.comendo, 1, -1 do -- quem ja comprou anda um pouco, come e segue a vida
        local f = s.comendo[i]
        if not pode(f) then larga(f); table.remove(s.comendo, i)
        elseif not f.come and B.agora - f.t > 5 then f.come = true; B.cenario(f.h, "stand_eat_handheldfood", 30)
        elseif B.agora - f.t > 32 then B.passear(f.h); larga(f); table.remove(s.comendo, i) end
    end
    for i = #s.fila, 1, -1 do
        local f = s.fila[i]
        if B.agora > f.ate or not pode(f) then
            if f.nosso and B.agora > f.ate and B.existe(f.h) then B.passear(f.h) end
            larga(f)
            table.remove(s.fila, i)
        end
    end
    for i, f in ipairs(s.fila) do
        local x, y = B.onde(f.h)
        local lx, ly = lugar(i)
        local ox, oy = s.x, s.y -- o primeiro olha para o vendedor; os outros, para quem esta na frente
        if i > 1 then ox, oy = lugar(i - 1) end
        local d = dist(x or 1e6, y, lx, ly)
        if f.etapa == "indo" then
            if d < 0.75 then f.etapa, f.t, f.i = "virando", B.agora, i; B.virar_para(f.h, ox, oy, s.z + 1, 900)
            elseif f.i ~= i or B.agora - f.t > 9 then
                f.i, f.t = i, B.agora
                if d < 7 and B.livre(x, y, s.z + 1, lx, ly, s.z + 1) then B.ir_reto(f.h, lx, ly, s.z, 1, B.rumo(lx, ly, ox, oy)) else B.ir(f.h, lx, ly, s.z, 1) end -- (com o carro no meio, da a volta nele)
            end
        elseif f.i ~= i then f.etapa, f.t = "indo", 0 -- a fila andou
        elseif f.etapa == "virando" then
            if B.agora - f.t > 1 then f.etapa, f.t = "fila", B.agora; if i > 1 then B.cenario(f.h, um({ "stand_wait", "stand_cellphone", "stand_armscrossed" }), 60) end end
        elseif f.etapa == "fila" then
            if i == 1 and B.agora - f.t > 1.5 and B.agora > (s.serve or 0) then
                f.etapa, f.t = "comprando", B.agora
                B.falar(f.h, "oi", s.h)
                B.cenario(f.h, "stand_cellphone_payterminal", 8)
            end
        elseif f.etapa == "comprando" and B.agora - f.t > 7 then
            B.falar(f.h, "obrigado", s.h)
            s.serve = B.agora + 1.5
            table.remove(s.fila, i)
            table.insert(s.comendo, { h = f.h, t = B.agora, nosso = f.nosso })
            s.vendeu = B.agora
            B.ir(f.h, lx - rx * (3 + rand() * 4) - sin(s.frente) * rand() * 1.5, ly - ry * (3 + rand() * 4) + cos(s.frente) * rand() * 1.5, s.z, 1)
            break
        end
    end
    if #s.fila < (s.maximo or 3) and B.agora > (s.chama or 0) then
        s.chama = B.agora + (if s.maximo then 3 + rand() * 6 else 9 + rand() * 16)
        local antes = #s.fila
        for _, h in ipairs(B.listar("gente", s.x, s.y, s.z, s.raio or 26, 16)) do
            if not (s.ja and s.ja[h]) and rand() < 0.5 and B.comum(h) then
                s.ja = s.ja or {}; s.ja[h] = true
                table.insert(s.fila, { h = h, etapa = "indo", t = 0, ate = B.agora + 150 })
                break
            end
        end
        if #s.fila == 0 and antes == 0 and B.agora - (s.vendeu or s.desde or 0) > 18 then
            trazer_fregues(s)
            if not s.vindo then s.chama = B.agora + 1.5 end -- lugar ruim ou voce olhando: tenta de novo logo
        end
    end
end
local function cuidar_so()
    local s = so
    if not s then return end
    if s.tipo == "carrinho" and s.h and s.carro_x then cuidar_fila(s) end
    if B.agora < s.prox then return end
    s.prox = B.agora + 0.5
    if not s.h then if B.agora - s.desde > 25 then acabar_so("nao deu para criar") end; return end
    local x, y, z = B.onde(s.h)
    if not x or not B.existe(s.h) or sim("ENTITY::IS_ENTITY_DEAD", s.h) then s.h = nil; acabar_so("sumiu"); return end
    if sim("PED::IS_PED_FLEEING", s.h) or (B.agora - eu.tiro < 1.5 and dist(eu.x, eu.y, x, y) < 60) or (B.E.missao == true) then acabar_so(if B.E.missao == true then "missao" else "susto"); return end
    local d = dist(eu.x, eu.y, x, y)
    local fechou = chuva() > 0.25 or not hora(5, s.fim) or (B.E.tornado or 1e6) < 6000 or (B.E.furacao or "") ~= ""
    if d > 200 or (fechou and (d > 60 or not B.a_vista(x, y, z, 2)) and #s.fila == 0) then acabar_so(if fechou then "fechou" else "voce saiu dali"); return end
    if s.cena and not s.cena.fim then return end
    if s.tipo == "placa" then
        if B.agora > (s.troca or 0) then
            s.vez += 1
            s.troca = B.agora + 40
            if s.vez % 4 == 0 then s.cena = nil; B.cenario(s.h, um({ "stand_drink", "stand_stretch_arms", "stand_exhausted" }), 14); s.troca = B.agora + 13
            else
                local nome = if s.vez % 4 == 2 and rand() < 0.5 then "placa_ruim" else "placa"
                s.cena = K.tocar(nome, { s.h }, x, y, z, s.r + pi / 2, function() if so == s then s.cena = nil; s.troca = B.agora + 0.3 end end)
                if not s.cena then B.cenario(s.h, "stand_cheer", 20); s.troca = B.agora + 22 else s.troca = B.agora + 70 end
            end
        end
        if d < 7 and B.agora > (s.falou or 0) then s.falou = B.agora + 60; Q.dizer(s.h, um({ "Promoção! É só hoje!", "Dobra a esquina que tá barato!" }), um({ "Sale! Today only!", "Right around the corner, great prices!" })) end
    elseif s.tipo == "carrinho" then
        local pedido = false
        for _, f in ipairs(s.fila) do if f.etapa == "comprando" then pedido = true end end
        if pedido and not s.pedido then s.troca = 0 end -- chegou um pedido: vai para a chapa na hora
        s.pedido = pedido
        if B.agora > (s.troca or 0) then
            if abs(Q.R.volta(Q.rumo_de(s.h) - s.frente)) > 0.2 and not s.virou then -- fica de frente para a freguesia, virando nos proprios pes
                s.virou, s.troca = true, B.agora + 1.3
                B.virar_para(s.h, s.bx, s.by, z, 1200)
            else
                s.virou = nil
                s.vez += 1
                if pedido or s.vez % 3 == 1 then s.troca = B.agora + 16 + rand() * 8; B.cenario(s.h, "prop_flattopgrill_cook_meat", 40)
                else s.troca = B.agora + 24 + rand() * 14; B.cenario(s.h, um({ "stand_shopkeeper", "stand_counter_shopkeeper", "stand_wait" }), 60) end
            end
        end
        if d < 7 and B.agora > (s.falou or 0) then
            s.falou = B.agora + 50
            local calor = (tonumber(B.E.sens) or 25) > 29
            Q.dizer(s.h, if calor then "Água gelada, dois dólares! Olha o calorão!" else um({ "Cachorro-quente, quatro dólares!", "Empanada na hora! Vai uma aí?" }), if calor then "Ice cold water, two bucks! Beat the heat!" else um({ "Hot dogs, four bucks!", "Fresh empanadas! Want one?" }))
        end
    else -- fiscal
        Multa.cuidar(s, x, y, z)
        if d < 6 and B.agora > (s.falou or 0) then s.falou = B.agora + 60; Q.dizer(s.h, um({ "Se tá na vaga errada, é multa.", "Só tô fazendo meu trabalho." }), um({ "Wrong spot, that's a ticket.", "Just doing my job." })) end
    end
end
local function sortear_so()
    if not CFG.sozinhos or so or B.agora < prox_so or B.criando() > 1 then return end
    prox_so = B.agora + 8
    if not pode_trabalhar() then return end
    local total, l = 0.0, {}
    for nome, d in pairs(SOZINHOS) do local p = d.peso() * (if nome == B.ultimo_so then 0.25 else 1); if p > 0 then total += p; table.insert(l, { nome, total }) end end
    local k = rand() * total
    for _, q in ipairs(l) do if k <= q[2] then if comecar_so(q[1]) then B.ultimo_so = q[1] end; return end end
end

-- ------------------------------------------------------------------ quadro a quadro
local prox_devagar = 0.0
vise.on_tick(function()
    if not B.quadro() then return end
    seguro.passo()
    B.parte("cenas", K.cuidar)
    B.parte("equipe", Q.cuidar)
    if Casa.procurando() then B.parte("endereco", Casa.cuidar) end
    if so then B.parte("sozinho", cuidar_so) end
    if next(TV.com) ~= nil or (Q.obra and Q.obra.aparelhos) then B.parte("tv", cuidar_tv) end
    if musica or (Q.obra and Q.obra.musica) then B.parte("musica", cuidar_musica) end
    if balcao then B.parte("fila", cuidar_fila, balcao) end
    if troca_lugar then B.parte("troca de lugar", cuidar_troca) end
    if B.agora < prox_devagar then return end
    prox_devagar = B.agora + 1
    B.parte("ocupados", ver_ocupados)
    B.parte("ancora", cuidar_ancora)
    if #deixados > 0 then B.parte("deixados", cuidar_deixados) end
    if #Multa.espera + #Multa.postos > 0 then B.parte("multas", Multa.rever) end
    if Q.obra and Q.obra.repor then B.parte("sacos", Q.obra.repor) end
    if B.E.num ~= nil then B.parte("sorteio", sortear); B.parte("sorteio dos sozinhos", sortear_so) end
end)
pcall(vise.exports.provide, "leonida.trabalho", function()
    local o = Q.obra
    return { equipe = if o then o.tipo else "", x = if o then o.x else 0, y = if o then o.y else 0, sozinho = if so then so.tipo else "" }
end)
vise.on_unload(function()
    Q.obra = nil
    if musica and musica.id then pcall(vise.audio.stop, musica.id) end
    pcall(vise.exports.revoke, "leonida.trabalho")
    K.limpar()
    Q.limpar()
    B.encerrar()
    seguro.encerrar()
end)
pcall(function()
    (vise :: any).__bancada.trabalho = { B = B, Q = Q, C = C, K = K, CFG = CFG, Multa = Multa, SERVICOS = SERVICOS, SOZINHOS = SOZINHOS, so = function() return so end, balcao = function() return balcao end, comecar_so = comecar_so, acabar_so = acabar_so, deixados = deixados,
        pauta = marcar_pauta, tv = equipe_de_tv, TV = TV, sorteio = function(v: boolean) prox_equipe = if v then 0 else 1e12; prox_so = if v then 0 else 1e12 end,
        servico = function(nome: string): boolean for _, s in ipairs(SERVICOS) do if s.nome == nome then return s.comecar() end end; return false end }
end)
log(string.format("carregado: %d servicos com equipe e 3 de quem trabalha sozinho", #SERVICOS + 1))
