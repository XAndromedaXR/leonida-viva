-- Leonida Viva: situacoes de rua, como na vida real (24/12/2026).
--  * Uma por vez, com intervalo e sem repetir as ultimas: amigos que se reencontram, turista pedindo informacao, ensaio de
--    fotos, briga na porta do bar, batida leve, carro enguicado, pedido de casamento, aniversario, protesto, furto de bolsa,
--    cachorro que foge, gaivota que rouba o lanche, maquina que engole o dinheiro, fila no caixa em dia de pagamento...
--  * Cada uma tem hora, lugar e motivo: ioga de manha, bebado de madrugada, mais pedintes quando o desemprego sobe,
--    protesto contra o aluguel quando o aluguel dispara.
--  * Quem ja esta na rua participa quando da; quem precisa nascer nasce longe da vista e depois segue a vida.
--  * Nada disso mexe em policia, missao, dinheiro ou save. Tiro, missao, procurado, tornado: acaba na hora.
local CFG = { ligadas = true, pausa = { 40, 105 }, grande = 330 }

local B = require("leonida_base")("Situacoes")
local seguro = require("leonida_seguro")("situacoes", function() return B.agora end, B.log)
local Q = require("leonida_equipe")(B, seguro)
local R = Q.R
vise.events.on("leonida:volante", function(m) -- uma equipe se desfez e deixou o carro na rua: alguem dela volta e o leva embora
    if type(m) == "table" and m.quem and m.carro then B.parte("volta ao volante", R.volte, m.quem, m.carro) end
end)
local C = Q.C
local K = require("leonida_cenas")(B, seguro)
local nat, sim, dist, log, eu, um = B.nat, B.sim, B.dist, B.log, B.eu, Q.um
local rand, floor, min, max, abs, sin, cos, pi = math.random, math.floor, math.min, math.max, math.abs, math.sin, math.cos, math.pi

-- ------------------------------------------------------------------ o mundo agora
local X: any = { eco = {}, festa = "", folga = false, ocupado = false, prox = 0.0 }
local function ler(nome: string): any
    local ok, r = pcall(vise.exports.call, nome)
    return if ok and type(r) == "table" then r else {}
end
local function hora(a: number, b: number): boolean local h = tonumber(B.E.hf) or 12; return if a <= b then h >= a and h < b else h >= a or h < b end
local function eco(nome: string, padrao: number): number return tonumber(X.eco[nome]) or padrao end
local function ver_mundo()
    if B.agora < X.prox then return end
    X.prox = B.agora + 4
    local f = ler("leonida.festas")
    X.festa, X.folga, X.eco = f.chave or "", f.folga == true, ler("leonida.economia")
    X.ocupado = ler("leonida.socorro").ativo == true or (ler("leonida.limpeza").obra or "") ~= "" or ler("leonida.natureza").bombeiros == true or f.show == true
    X.praia = B.S.areia == true and (tonumber(B.S.mar) or 1e6) < 110
    X.fds = B.E.fds == true or X.folga
    X.calor = tonumber(B.E.sens) or 25
end
local function perto_do_bar(): boolean return B.perto_de("bar", eu.x, eu.y, 95) ~= nil end

-- ------------------------------------------------------------------ quem participa
local MOD: { [string]: { string } } = {
    jm = { "a_m_y_aa_genpop_casual_mixed_mid_00", "a_m_y_aa_streetwear_casual_mixed_mid_00", "a_m_y_aa_skatewear_casual_mixed_mid_00", "a_m_y_aa_genpopcuban_casual_mixed_mid_00" },
    jf = { "a_f_y_aa_genpop_casual_mixed_mid_00", "a_f_y_aa_streetwear_casual_mixed_mid_00", "a_f_y_aa_skatewear_casual_mixed_mid_00" },
    am = { "a_m_x_aa_genpop_casual_mixed_mid_00", "a_m_x_aa_daywear_casual_mixed_mid_00", "a_m_x_aa_genpopcuban_casual_mixed_mid_00", "a_m_x_aa_genpopbasic_mixed_mixed_low_00" },
    af = { "a_f_x_aa_genpop_casual_mixed_mid_00", "a_f_x_aa_daywear_casual_mixed_mid_00", "a_f_x_aa_genpopcuban_casual_mixed_mid_00", "a_f_x_aa_genpopbasic_mixed_mixed_low_00" },
    im = { "a_m_o_aa_genpopretireecasual_mixed_mixed_mid_00", "a_m_o_aa_genpopcuban_mixed_mixed_mid_00" },
    ["if"] = { "a_f_o_aa_genpopretireecasual_mixed_mixed_mid_00", "a_f_o_aa_genpopcuban_mixed_mixed_mid_00" },
    nm = { "a_m_y_aa_nightlife_casual_mixed_mid_00", "a_m_x_aa_internationalbros_nightlife_mixed_mid_00", "a_m_y_aa_localnightlife_casual_mixed_mid_00" },
    nf = { "a_f_y_aa_nightlife_casual_mixed_mid_00", "a_f_y_aa_localnightlife_casual_mixed_mid_00", "a_f_x_aa_localrefined_nightlife_mixed_high_00" },
    pm = { "a_m_x_aa_localbeachpop_mixed_mixed_mid_00", "a_m_x_aa_touristbeachpop_mixed_mixed_mid_00" },
    pf = { "a_f_x_aa_localbeachpop_mixed_mixed_mid_00", "a_f_x_aa_touristbeachpop_mixed_mixed_mid_00" },
    tm = { "a_m_x_aa_tourist_mixed_mixed_mid_00", "a_m_x_aa_touristdaywear_casual_mixed_mid_00" }, tf = { "a_f_x_aa_tourist_mixed_mixed_mid_00", "a_f_x_aa_touristdaywear_casual_mixed_mid_00" },
    sm = { "a_m_x_aa_vagrant_mixed_mixed_low_00", "a_m_x_aa_homelesseccentric_mixed_mixed_low_00" }, sf = { "a_f_x_aa_vagrant_mixed_mixed_low_00" },
    ym = { "a_m_x_aa_yoga_sport_mixed_mid_00", "a_m_x_aa_activewear_sport_mixed_mid_00" }, yf = { "a_f_x_aa_yoga_sport_mixed_mid_00", "a_f_x_aa_activewear_sport_mixed_mid_00" },
    om = { "a_m_x_aa_environmentalprotestors_casual_mixed_mid_00" }, of = { "a_f_x_aa_environmentalprotestors_casual_mixed_mid_00" },
    hm = { "a_m_y_aa_hiphop_casual_mixed_mid_00", "a_m_x_aa_hiphop_casual_mixed_mid_00" }, hf = { "a_f_y_aa_hiphop_casual_mixed_mid_00", "a_f_x_aa_hiphop_casual_mixed_mid_00" },
    rm = { "a_m_y_aa_streetwear_casual_mixed_mid_00", "a_m_y_aa_skatewear_casual_mixed_mid_00", "a_m_y_aa_hiphop_casual_mixed_mid_00" },
    cm = { "a_m_m_aa_corporate_formal_mixed_high_00" }, cf = { "a_f_m_aa_corporate_formal_mixed_high_00" },
    ec = { "a_m_x_aa_homelesseccentric_mixed_mixed_low_00" },
    cao = { "crm_dog_collieborder_m_00", "crm_dog_retrieverlabrador_m_00", "crm_dog_shepherdaustralian_m_00", "crm_dog_boxer_f_00", "crm_dog_shepherdgerman_m_00", "crm_dog_poodlestandard_f_00" },
    gaivota = { "crb_gull_laughing_m_00", "crb_gull_herringamerican_m_00" }, iguana = { "crr_iguana_green_m_00", "crr_iguana_green_m_01" },
}
local BICHO = { cao = true, gaivota = true, iguana = true }
local CARROS = { "asterope2", "intruder", "primo", "stanier", "feroci", "meritlx", "allander", "minivan", "granger", "bison1800", "sultan", "greta" }
local VELHOS = { "emperor", "grouse", "bobcatxl", "impaler5", "stanier", "futo", "penumbraff", "rancher" }
local function Ho(): string return if X.praia and hora(8, 19) then "pm" elseif hora(20, 5) and rand() < 0.65 then "nm" else um({ "jm", "am", "am" }) end
local function Mu(): string return if X.praia and hora(8, 19) then "pf" elseif hora(20, 5) and rand() < 0.65 then "nf" else um({ "jf", "af", "af" }) end
local function HM(): string return if rand() < 0.5 then Ho() else Mu() end

local usados: { [any]: number } = {}
local function sexo_de(h: any): string return if sim("PED::IS_PED_MALE", h) then "m" else "f" end
local function serve(w: any): boolean -- pedestre do jogo, calmo, sem fazer nada agora
    if w.ok == nil then
        w.ok = B.comum(w.h) and not K.ocupado(w.h)
        if w.ok then local ok, u = nat("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", w.h, false); w.ok = not (ok and u == true) end
    end
    return w.ok
end
-- quem ja esta na rua em volta de um ponto: ate 'quantos', separados no maximo 'junto' metros um do outro
local function da_rua(quantos: number, x0: number, y0: number, z0: number, a: number, b: number, junto: number): { any }?
    local l = {}
    for _, h in ipairs(B.listar("gente", x0, y0, z0, b, 16)) do
        local x, y, z = nil, 0, 0
        if h ~= eu.jog and not usados[h] and not B.meus[h] then x, y, z = B.onde(h) end
        if x and abs(z - z0) < 5 then
            local d = dist(x, y, x0, y0)
            if d > a and d < b and dist(x, y, eu.x, eu.y) > 2.5 then table.insert(l, { h = h, x = x, y = y, z = z }) end
        end
    end
    for _ = 1, 3 do
        if #l < quantos then return nil end
        local p = table.remove(l, rand(1, #l))
        if serve(p) then
            local g = { p }
            if quantos > 1 then
                table.sort(l, function(u: any, v: any) return dist(u.x, u.y, p.x, p.y) < dist(v.x, v.y, p.x, p.y) end)
                for _, q in ipairs(l) do
                    if #g >= quantos or dist(q.x, q.y, p.x, p.y) > junto then break end
                    if serve(q) then table.insert(g, q) end
                end
            end
            if #g >= quantos then return g end
        end
    end
    return nil
end
local function adotar(n: any, i: number, w: any)
    n.g[i] = { h = w.h, comum = true, sexo = sexo_de(w.h) }
    usados[w.h] = B.agora
end

-- ------------------------------------------------------------------ onde acontece
local function escondido(x: number, y: number, z: number, r: number?): boolean -- com folga: a pessoa leva quase meio segundo para aparecer, e a camera gira
    local d = dist(x, y, eu.x, eu.y)
    return d > 92 or not B.a_vista(x, y, z, r or (2 + d * 0.13))
end
local function rumo_meu(): number
    local ok, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", eu.jog)
    return if ok and type(r) == "number" then r else 0
end
local function solto(x: number, y: number, z: number): any local r = rand() * 2 * pi; return { x = x, y = y, z = z, r = r, livre = r } end -- a cena pode virar para qualquer lado
local function calcada(a: number, b: number): any -- de preferencia para onde voce esta indo
    local frente = rumo_meu()
    for k = 1, 5 do
        local ang = if k < 4 and eu.v > 0.7 then frente + (rand() - 0.5) * 2.4 else rand() * 2 * pi
        local r = a + rand() * (b - a)
        local x, y, z = B.calcada(eu.x - sin(ang) * r, eu.y + cos(ang) * r, eu.z, 22)
        if x then
            local d = dist(x, y, eu.x, eu.y)
            if d > a * 0.75 and d < b * 1.3 and abs(z - eu.z) < 7 and escondido(x, y, z) then return solto(x, y, z) end
        end
    end
    return nil
end
local function areia(a: number, b: number): any
    for _ = 1, 4 do
        local ang, r = rand() * 2 * pi, a + rand() * (b - a)
        local x, y = eu.x + cos(ang) * r, eu.y + sin(ang) * r
        local g = B.chao(x, y, eu.z + 10)
        local ag = if g then B.agua(x, y, g + 1) else nil
        if g and abs(g - eu.z) < 5 and not (ag and ag > g - 0.3) and escondido(x, y, g) then return { x = x, y = y, z = g, r = rand() * 2 * pi } end
    end
    return nil
end
local function perto_do(tipo: string, raio: number, folga: number): any -- calcada perto de um bar, praca, mercado...
    local l = B.perto_de(tipo, eu.x, eu.y, raio)
    if not l then return nil end
    for _ = 1, 3 do
        local a, r = rand() * 2 * pi, rand() * folga
        local x, y, z = B.calcada(l.x + cos(a) * r, l.y + sin(a) * r, eu.z, 16)
        if x and dist(x, y, eu.x, eu.y) > 16 and dist(x, y, l.x, l.y) < folga + 24 and abs(z - eu.z) < 9 and escondido(x, y, z) then return solto(x, y, z) end
    end
    return nil
end
local function onde_der(a: number, b: number): any return if X.praia and rand() < 0.7 then areia(a, b) or calcada(a, b) else calcada(a, b) end
local function aberto(a: number, b: number): any return if X.praia then areia(a, b) else perto_do("praca", 170, 14) end -- praia ou praca
-- parede mais perto de um ponto (para quem picha ou se encosta)
local function parede(x: number, y: number, z: number): (number?, number, number)
    local melhor, bx, by, br = 9.0, nil, 0, 0
    for k = 0, 7 do
        local a = k * pi / 4
        local dx, dy = cos(a), sin(a)
        if not B.livre(x, y, z + 1, x + dx * melhor, y + dy * melhor, z + 1) then
            local lo, hi = 0.0, melhor
            for _ = 1, 5 do local m = (lo + hi) / 2; if B.livre(x, y, z + 1, x + dx * m, y + dy * m, z + 1) then lo = m else hi = m end end
            if lo > 1.2 then melhor, bx, by, br = lo, x + dx * (lo - 0.55), y + dy * (lo - 0.55), B.rumo(0, 0, dx, dy) end
        end
    end
    return bx, by, br
end
-- o ponto "lado" metros para a direita e "frente" para a frente de l serve para uma pessoa? mesmo piso, da para chegar la, nada em cima
local function vaga(l: any, lado: number, frente: number): boolean
    local x, y = l.x + cos(l.r) * lado - sin(l.r) * frente, l.y + sin(l.r) * lado + cos(l.r) * frente
    local g = B.chao(x, y, l.z + 1.2)
    return g ~= nil and abs(g - l.z) < 0.25 and not R.na_pista(x, y, g) and B.livre(l.x, l.y, l.z + 0.6, x, y, g + 0.6)
        and B.livre(x - 0.35, y, g + 0.6, x + 0.35, y, g + 0.6) and B.livre(x, y - 0.35, g + 0.6, x, y + 0.35, g + 0.6)
end
-- de costas para a parede mais perto (ate "ate" metros da calcada), a "longe" metros dela, bem de frente para a rua: para as poses de quem se encosta
local function encostado(l: any, longe: number, ate: number): boolean
    local x, y, r = parede(l.x, l.y, l.z)
    if not x or dist(x, y, l.x, l.y) > ate or not B.livre(l.x, l.y, l.z + 0.45, x, y, l.z + 0.45) then return false end -- com uma moita no meio ninguem chega nela
    local g = B.chao(x, y, l.z + 1) or l.z
    if abs(g - l.z) > 0.4 then return false end
    local function mede(lado: number, alto: number): number? -- ate a parede, com precisao de 1 cm
        local px, py = (x :: number) + cos(r) * lado, y + sin(r) * lado
        local dx, dy = -sin(r), cos(r)
        if B.livre(px, py, g + alto, px + dx * 1.6, py + dy * 1.6, g + alto) then return nil end
        local lo, hi = 0.0, 1.6
        for _ = 1, 8 do local m = (lo + hi) / 2; if B.livre(px, py, g + alto, px + dx * m, py + dy * m, g + alto) then lo = m else hi = m end end
        return lo
    end
    local d, e = mede(0.25, 1.25), mede(-0.25, 1.25)
    if not d or not e or abs(d - e) > 0.45 then return false end
    r += math.atan2(d - e, 0.5) -- vira ate ficar reto com a parede
    local a, b = mede(0, 1.3), mede(0, 0.75)
    if not a or not b or abs(a - b) > 0.06 then return false end -- grade, mureta ou vidro torto: ali ninguem se encosta
    l.x, l.y, l.z, l.r = x - sin(r) * (a - longe), y + cos(r) * (a - longe), g, r + pi
    return true
end
local carro_parado: any = nil
-- encostado na lateral de um carro estacionado, do lado da calcada (o raio deste jogo nao enxerga carro: vale a medida do modelo)
local function no_carro(x0: number, y0: number, z0: number, longe: number): any
    local vistos = {}
    for _ = 1, 4 do
        local h = carro_parado(x0, y0, z0, 24, vistos)
        if not h then return nil end
        local x, y, z = B.onde(h)
        local ok, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
        local m = B.medidas(B.modelo(h))
        if x and ok and type(r) == "number" and m and m.y1 - m.y0 > 3.8 and m.y1 - m.y0 < 6.2 and m.z1 - m.z0 > 1.3 and m.z1 - m.z0 < 2.1 and m.x1 < 1.45 then
            for lado = -1, 1, 2 do
                local dx, dy = cos(r) * lado, sin(r) * lado -- do carro para fora
                local fora = m.x1 - 0.22 + longe -- a medida inclui os espelhos
                local l: any = { x = x + dx * fora + sin(r) * 0.35, y = y + dy * fora - cos(r) * 0.35, r = r - lado * pi / 2 } -- na altura da porta
                local g = B.chao(l.x, l.y, z + 0.8)
                if g and abs(g - (z + m.z0)) < 0.35 and not R.na_pista(l.x + dx * 0.4, l.y + dy * 0.4, g) and B.livre(l.x, l.y, g + 1, l.x + dx * 1.6, l.y + dy * 1.6, g + 1) and not B.a_vista(l.x, l.y, g, 1.5) then
                    l.z, l.carro = g, h
                    return l
                end
            end
        end
    end
    return nil
end
carro_parado = function(x0: number, y0: number, z0: number, raio: number, vistos: any): any -- carro do mundo, vazio e parado
    for _, h in ipairs(B.listar("carro", x0, y0, z0, raio, 10)) do
        if not vistos[h] and h ~= eu.carro and not B.meus[h] and B.vel(h) < 0.2 then
            vistos[h] = true
            local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", h, -1)
            if not (ok and vise.native.handle_valid(m)) then return h end
        end
    end
    return nil
end

-- ------------------------------------------------------------------ o que fica para tras (some longe da vista)
local restos: { any } = {}
local function deixar(h: any, seg: number) if B.existe(h) then table.insert(restos, { h = h, ate = B.agora + seg }) end end
local function cuidar_restos()
    for i = #restos, 1, -1 do
        local d = restos[i]
        local x, y, z = B.onde(d.h)
        if not x then table.remove(restos, i)
        elseif B.agora > d.ate and (dist(x, y, eu.x, eu.y) > 70 or not B.a_vista(x, y, z, 3)) then table.remove(restos, i); B.apagar(d.h) end
    end
end

-- ------------------------------------------------------------------ o fim de uma situacao: cada um segue a vida
local s: any = nil
local function humor(w: any, qual: string?)
    if w.humor then nat("PED::_REMOVE_MOOD_FROM_PED", "h,u32->", w.h, vise.joaat(w.humor)) end
    w.humor = qual
    if qual then nat("PED::_PUSH_MOOD_ON_PED", "h,u32->", w.h, vise.joaat(qual)) end
end
local function terminar(n: any, motivo: string)
    if n.fase == "saindo" or n.fase == "acabou" then return end
    n.motivo, n.rodou = motivo, n.fase == "rodando"
    n.fase, n.sai_em = "saindo", B.agora + (if n.cena then 0.35 else 0)
    if n.cena then K.parar(n.cena); n.cena = nil end
    if n.som then pcall(vise.audio.stop, n.som); n.som = nil end
end
local function dispersar(n: any)
    n.fase = "acabou"
    local susto = n.motivo == "susto" or n.motivo == "alguem caiu"
    for i, c in ipairs(n.carros) do
        if c.vapor then B.fim_laco(c.vapor) end
        local m = n.g[c.motorista or 0]
        if m and B.existe(m.h) and B.existe(c.h) and not sim("PED::IS_PED_ON_FOOT", m.h) then
            nat("VEHICLE::STOP_BRINGING_VEHICLE_TO_HALT", "h->", c.h)
            nat("TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", m.h, c.h, 13.0, 0x104083, false)
            m.dirigindo = true
            if c.passageiro and n.g[c.passageiro] then n.g[c.passageiro].dirigindo = true end
            B.soltar(c.h)
        else deixar(c.h, 20) end
    end
    for _, w in pairs(n.g) do
        if w.h and not w.fora and B.existe(w.h) then
            if w.humor then humor(w, nil) end
            local x, y, z = B.onde(w.h)
            if not n.rodou and not w.comum and x and escondido(x, y, z, 2) then B.apagar(w.h)
            else
                if not w.dirigindo and not w.bicho and not sim("ENTITY::IS_ENTITY_DEAD", w.h) and not sim("PED::IS_PED_FLEEING", w.h) then
                    if susto and not w.comum then nat("TASK::TASK_FLEE_COORD", "h,v3,i32,u64->", w.h, n.x, n.y, n.z, 4, "0x0") else B.passear(w.h) end
                end
                if not w.comum then B.soltar(w.h) end
            end
        end
    end
    for _, p in ipairs(n.publico) do if B.existe(p.h) then B.passear(p.h) end end
    for _, o in ipairs(n.obj) do deixar(o, 25) end
    log(string.format("%s: %s depois de %.0f s", n.nome, n.motivo, B.agora - n.t0))
    if not n.rodou then return end
    pcall(vise.events.emit, "leonida:situacao", { tipo = n.nome, x = n.x, y = n.y, fase = "fim", certo = n.motivo == "fim", bairro = B.E.bairro or "" })
end

-- ------------------------------------------------------------------ passos de um roteiro
local P: any = {}
local function pes(n: any, i: number): any local w = n.g[i]; return if w and w.h and not w.fora then w else nil end
local function lista(v: any): { any } return if type(v) == "table" then v else { v } end
function P.espera(a: number, b: number?): any return function() return a + rand() * ((b or a) - a) end end
function P.faz(f: (any) -> ()): any return function(n: any) f(n); return 0 end end
function P.mais(f: (any) -> { any }?): any -- resolve na hora o que vem a seguir
    return function(n: any)
        local l = f(n)
        if l then for k = #l, 1, -1 do table.insert(n.passos, n.i + 1, l[k]) end end
        return 0
    end
end
function P.fala(i: number, o_que: string, j: number?): any
    return function(n: any)
        local w, o = pes(n, i), if j then pes(n, j) else nil
        if w then B.falar(w.h, o_que, o and o.h) end
        return 0
    end
end
function P.diz(i: number, pt: any, en: any, alcance: number?): any
    return function(n: any)
        local w, p, e = pes(n, i), lista(pt), lista(en)
        local k = rand(1, #p)
        local x, y = B.onde(w and w.h)
        if not x or dist(x, y, eu.x, eu.y) > (alcance or 18) then return 0 end
        return function(): boolean -- espera a legenda de antes terminar, como numa conversa
            if B.agora < Q.ultima_fala() + 3.55 then return false end
            Q.dizer(w.h, p[k], e[k] or e[1], alcance)
            return true
        end, 5
    end
end
function P.cen(i: any, nome: any, seg: number?): any
    return function(n: any)
        for _, q in ipairs(lista(i)) do local w = pes(n, q); if w then B.cenario(w.h, um(lista(nome)), seg or 60) end end
        return 0
    end
end
function P.humor(i: any, qual: string?): any return function(n: any) for _, q in ipairs(lista(i)) do local w = pes(n, q); if w then humor(w, qual) end end; return 0 end end
function P.vira(i: number, j: any, ms: number?): any -- j = outra pessoa ou funcao que devolve um ponto
    return function(n: any)
        local w = pes(n, i)
        if not w then return 0 end
        if type(j) == "number" then local o = pes(n, j); if o then B.virar(w.h, o.h, ms or 800) end
        else local x, y, z = j(n); if x then B.virar_para(w.h, x, y, z or n.z, ms or 800) end end
        return 0
    end
end
-- cada pessoa da lista vai ate um ponto: ponto(n, k) -> x, y, z
function P.anda(i: any, ponto: any, v: number?, chega: number?, teto: number?): any
    return function(n: any)
        local alvo = {}
        for k, q in ipairs(lista(i)) do
            local w = pes(n, q)
            local x, y, z = ponto(n, k)
            if w and x then w.mandei = 0; table.insert(alvo, { w = w, x = x, y = y, z = z or n.z }) end
        end
        return function(): boolean
            local todos = true
            for _, a in ipairs(alvo) do
                local x, y = B.onde(a.w.h)
                if x and not a.ok then
                    if dist(x, y, a.x, a.y) < (chega or 1.2) then a.ok = true
                    else
                        todos = false
                        if B.agora > a.w.mandei then a.w.mandei = B.agora + 7; B.ir(a.w.h, a.x, a.y, a.z, v or 1) end
                    end
                end
            end
            return todos
        end, teto or 26
    end
end
function P.junta(i: number, j: number, d: number, v: number?, teto: number?): any -- i vai ate j e um olha para o outro
    return function(n: any)
        local a, b = pes(n, i), pes(n, j)
        if not a or not b then return 0 end
        local mandei = 0
        if b.comum then B.parar(b.h) end
        return function(): boolean
            local x, y = B.onde(a.h)
            local bx, by, bz = B.onde(b.h)
            if not x or not bx then return true end
            local q = dist(x, y, bx, by)
            if q <= d + 0.4 then B.parar(a.h); B.virar(a.h, b.h, 700); B.virar(b.h, a.h, 700); return true end
            if B.agora > mandei then
                mandei = B.agora + 2.5
                local k = max(0, q - d) / q
                B.ir(a.h, x + (bx - x) * k, y + (by - y) * k, bz, v or 1)
            end
            return false
        end, teto or 22
    end
end
function P.encontra(i: number, j: number, teto: number?): any -- os dois andam um para o outro
    return function(n: any)
        local a, b = pes(n, i), pes(n, j)
        if not a or not b then return 0 end
        local mandei = 0
        return function(): boolean
            local x, y, z = B.onde(a.h)
            local bx, by, bz = B.onde(b.h)
            if not x or not bx then return true end
            local q = dist(x, y, bx, by)
            if q < 1.9 then B.parar(a.h); B.parar(b.h); B.virar(a.h, b.h, 700); B.virar(b.h, a.h, 700); return true end
            if B.agora > mandei then
                mandei = B.agora + 2.5
                local mx, my = (x + bx) / 2, (y + by) / 2
                B.ir(a.h, mx + (x - bx) / q * 0.5, my + (y - by) / q * 0.5, z, 1)
                B.ir(b.h, mx - (x - bx) / q * 0.5, my - (y - by) / q * 0.5, bz, 1)
            end
            return false
        end, teto or 24
    end
end
function P.conversa(quem: { number }, a: number, b: number, vozes: { string }?, gestos: { string }?): any
    return function(n: any)
        local fim, fala, parou, vez = B.agora + a + rand() * (b - a), B.agora + 0.6, B.agora + 1.1, rand(1, #quem)
        for k, i in ipairs(quem) do
            local w, o = pes(n, i), pes(n, quem[k % #quem + 1])
            if w and o then B.virar(w.h, o.h, 900) end
        end
        return function(): boolean
            if parou and B.agora > parou then
                parou = nil
                for _, i in ipairs(quem) do local w = pes(n, i); if w and not w.bicho then B.cenario(w.h, um(gestos or { "stand_wait", "stand_armscrossed", "stand_generic", "stand_wait" }), 90) end end
            end
            if B.agora > fala then
                fala = B.agora + 2.6 + rand() * 2.8
                vez = vez % #quem + 1
                local w, o = pes(n, quem[vez]), pes(n, quem[vez % #quem + 1])
                if w and not w.bicho then B.falar(w.h, um(vozes or { "oi", "amigo", "amigo" }), o and o.h) end
            end
            return B.agora > fim
        end, b + 5
    end
end
-- uma cena com as animacoes do jogo; se ela nao existir ou nao couber, 'reserva' (outros passos) entra no lugar
-- ancora(n) = { x, y, r }: a cena acontece numa coisa do mapa, e nao onde a pessoa esta
function P.cena(nomes: any, quem: { number }, reserva: any?, ancora: any?): any
    return function(n: any)
        local gente, sx = {}, {}
        for _, i in ipairs(quem) do local w = pes(n, i); if w then table.insert(gente, w.h); sx[w.h] = w.sexo end end
        n.deu = false
        if #gente == #quem then
            local l = table.clone(lista(nomes))
            while #l > 0 do
                local nome = table.remove(l, rand(1, #l))
                local papeis = if K.tem(nome) then K.papeis(nome, gente, function(h: any) return sx[h] end) else nil
                if papeis then
                    local x1, y1, z1 = B.onde(papeis[1])
                    local x2, y2 = B.onde(papeis[2] or papeis[1])
                    if not x1 or not x2 then break end
                    local bicho = K.CENAS[nome].q == "?c"
                    local x, y, r = x1, y1, 0
                    if #papeis == 2 and not bicho then
                        if dist(x1, y1, x2, y2) > 4 then break end
                        x, y, r = (x1 + x2) / 2, (y1 + y2) / 2, B.rumo(x1, y1, x2, y2)
                    elseif #papeis > 2 then x, y, r = n.x, n.y, n.r
                    else local ok, q = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", papeis[1]); r = if ok and type(q) == "number" then q else 0 end
                    local acabou = false
                    n.cena = K.tocar(nome, papeis, x, y, z1, r, function(certo) n.deu = certo; acabou = true; n.cena = nil end, n.corta, if ancora then ancora(n) else nil)
                    if n.cena then n.tocou = nome; return function(): boolean return acabou end, K.CENAS[nome].s + 24 end
                end
            end
        end
        if type(reserva) == "table" then for k = #reserva, 1, -1 do table.insert(n.passos, n.i + 1, reserva[k]) end; return 0 end
        for k, h in ipairs(gente) do if gente[k % #gente + 1] ~= h then B.virar(h, gente[k % #gente + 1], 900) end end
        return 2.5
    end
end
function P.chama(i: number, a: number, b: number): any -- alguem que esta passando entra na cena
    return function(n: any)
        n.g[i] = nil
        local g = da_rua(1, n.x, n.y, n.z, a, b, 0)
        if g then adotar(n, i, g[1]) end
        return 0
    end
end
function P.solta(i: any): any
    return function(n: any)
        for _, q in ipairs(lista(i)) do
            local w = pes(n, q)
            if w then
                if w.humor then humor(w, nil) end
                w.fora = true
                B.passear(w.h)
                if not w.comum then B.soltar(w.h) end
            end
        end
        return 0
    end
end
function P.plateia(quantos: number, gestos: { string }): any -- quem esta perto para e olha
    return function(n: any)
        local g = da_rua(quantos, n.x, n.y, n.z, 3.5, 17, 30) or da_rua(1, n.x, n.y, n.z, 3.5, 17, 0)
        for _, w in ipairs(g or {}) do
            usados[w.h] = B.agora
            B.virar_para(w.h, n.x, n.y, n.z, 900)
            table.insert(n.publico, { h = w.h, em = B.agora + 1 + rand(), gesto = um(gestos) })
        end
        return 0
    end
end
function P.segura(i: number, objeto: string, pega: number?): any
    return function(n: any)
        local w = pes(n, i)
        if not w or not seguro.pode("objetos") then return 0 end
        local x, y, z = B.onde(w.h)
        B.objeto(objeto, x or n.x, y, z + 1.2, function(o)
            if not o then return end
            if n.fase == "acabou" or not B.existe(w.h) then B.apagar(o); return end
            w.coisa = o
            C.sacola(w.h, o, function(caiu)
                if w.coisa == o then w.coisa = nil end
                if caiu then deixar(o, 50) elseif B.existe(o) then B.apagar(o) end
            end, pega)
        end)
        return 0
    end
end
-- quem senta no chao poe o cartaz deitado ao lado, com a frente para quem passa; quando levanta, pega de volta
function P.pousa(i: number): any
    return function(n: any)
        local w = pes(n, i)
        local o = w and w.coisa
        if not o or w.pousado then return 0 end
        local x, y, z = B.onde(w.h)
        local r = Q.rumo_de(w.h)
        if not x or C.tirar_da_mao(w.h) ~= o then return 0 end
        local px, py = x + cos(r) * 0.62 - sin(r) * 0.55, y + sin(r) * 0.62 + cos(r) * 0.55
        local g = B.chao(px, py, z + 0.4) or (z - 0.98)
        w.pousado = true
        nat("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", o, true)
        nat("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", o, px, py, g + 0.03, false, false, false, 0)
        nat("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", o, math.rad(-84), 0, r + 0.2, 2, true) -- este comando usa radianos
        table.insert(n.obj, o)
        return 0
    end
end
function P.retoma(i: number, pega: number?): any
    return function(n: any)
        local w = pes(n, i)
        local o = w and w.pousado and w.coisa
        if not o or not B.existe(o) then return 0 end
        w.pousado = nil
        local k = table.find(n.obj, o)
        if k then table.remove(n.obj, k) end
        nat("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", o, false)
        C.sacola(w.h, o, function(caiu)
            if w.coisa == o then w.coisa = nil end
            if caiu then deixar(o, 50) elseif B.existe(o) then B.apagar(o) end
        end, pega)
        return 0
    end
end
-- carros da situacao
local function capo(c: any, abre: boolean) if abre then nat("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", c.h, 4, false, false) else nat("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", c.h, 4, false) end end
local function pisca(c: any, liga: boolean) nat("VEHICLE::SET_VEHICLE_INDICATOR_LIGHTS", "h,i32,b->", c.h, 0, liga) end
local function motor(c: any, liga: boolean) nat("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", c.h, liga, true, not liga) end
local function do_carro(c: any, lado: number, frente: number): (number, number, number) -- ponto visto do carro (metros)
    local x, y, z = B.onde(c.h)
    local r = Q.rumo_de(c.h)
    return (x or 0) + cos(r) * lado - sin(r) * frente, y + sin(r) * lado + cos(r) * frente, z
end
local function tam(c: any): any return B.medidas(c.modelo) or { x0 = -0.95, x1 = 0.95, y0 = -2.4, y1 = 2.4 } end
function P.junto_do_carro(i: number, k: number, onde: string, v: number?): any -- "capo", "mala", "porta" (motorista), "carona"
    return P.anda(i, function(n: any)
        local c = n.carros[k]
        if not c or not B.existe(c.h) then return nil end
        local m = tam(c)
        if onde == "capo" then return do_carro(c, 0.35, m.y1 + 0.55) elseif onde == "mala" then return do_carro(c, 0.3, m.y0 - 0.55) end
        return do_carro(c, if onde == "porta" then m.x0 - 0.7 else m.x1 + 0.7, 0.4)
    end, v, 0.9, 16)
end
function P.olha_carro(i: number, k: number): any return P.vira(i, function(n: any) local c = n.carros[k]; if c then return B.onde(c.h) end; return nil end, 700) end
function P.entra(i: number, k: number, banco: number): any
    return function(n: any)
        local w, c = pes(n, i), n.carros[k]
        if not w or not c or not B.existe(c.h) then return 0 end
        nat("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", w.h, c.h, 15000, banco, 1.0, 0)
        if banco == -1 then c.motorista = i else c.passageiro = i end
        local t = B.agora
        return function(): boolean return B.agora - t > 1 and not sim("PED::IS_PED_ON_FOOT", w.h) end, 16
    end
end
function P.vai_embora_de_carro(k: number): any
    return function(n: any)
        local c = n.carros[k]
        local m = c and pes(n, c.motorista or 0)
        if not m or sim("PED::IS_PED_ON_FOOT", m.h) then return 0 end
        pisca(c, false)
        nat("VEHICLE::STOP_BRINGING_VEHICLE_TO_HALT", "h->", c.h)
        nat("TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", m.h, c.h, 13.0, 0x104083, false)
        return 5
    end
end
local function longe_daqui(n: any, i: number, d: number): (number?, number, number) -- um ponto de calcada para onde a pessoa vai embora
    local w = n.g[i]
    local x, y, z = B.onde(w and w.h)
    if not x then return nil, 0, 0 end
    local a = rand() * 2 * pi
    local px, py, pz = B.calcada(x + cos(a) * d, y + sin(a) * d, z, 14)
    if px then return px, py, pz end
    return x + cos(a) * d * 0.6, y + sin(a) * d * 0.6, z
end

-- ------------------------------------------------------------------ as situacoes
-- peso() 0 = agora nao; lugar(n) = { x, y, z, r } ou nil; n.quem = quem precisa nascer { tipo, lado, frente, giro?, longe? }
local SIT: { [string]: any } = {}
local function nasce(n: any, l: any, quem: { any }): any n.quem = quem; return l end
local function pares(n: any, quantos: number, a: number, b: number, junto: number): any -- com gente que ja esta na rua
    if rand() < 0.3 then return nil end
    local g = da_rua(quantos, eu.x, eu.y, eu.z, a, b, junto)
    if not g then return nil end
    local x, y, z = 0, 0, 0
    for i, w in ipairs(g) do adotar(n, i, w); x += w.x / #g; y += w.y / #g; z += w.z / #g end
    return { x = x, y = y, z = z, r = rand() * 2 * pi }
end
local function na_rua(): boolean return hora(7, 23.5) end

SIT.reencontro = { descanso = 420, peso = function() return if na_rua() then 1.4 else 0 end,
    lugar = function(n) return pares(n, 2, 6, 36, 20) or nasce(n, onde_der(24, 62), { { HM(), 0, 0 }, { HM(), 0, 13, pi, true } }) end,
    passos = function() return { P.vira(1, 2), P.fala(1, "amigo", 2), P.espera(0.9), P.vira(2, 1), P.fala(2, "amigo", 1), P.encontra(1, 2), P.cena({ "abraco", "aperto", "bate_aqui", "soquinho", "toque" }, { 1, 2 }),
        P.diz(1, { "Quanto tempo! Sumiu, hein?", "Olha quem tá aqui!" }, { "Long time no see!", "Look who it is!" }), P.conversa({ 1, 2 }, 14, 32),
        P.diz(2, { "Vamos marcar alguma coisa!", "Manda um abraço pra família!" }, { "Let's hang out soon!", "Say hi to the family for me!" }), P.cena({ "aperto", "soquinho", "tapinha", "braco" }, { 1, 2 }), P.fala(1, "tchau", 2), P.fala(2, "tchau", 1) } end }

SIT.informacao = { descanso = 420, peso = function() return if hora(8, 22) then 1.1 + eco("turismo", 0.5) * 0.6 else 0 end,
    lugar = function(n) return pares(n, 2, 6, 36, 20) or nasce(n, calcada(24, 60), { { um({ "tm", "tf" }), 0, 0 }, { HM(), 0, 9, pi, true } }) end,
    passos = function() return { P.cen(1, "stand_checkmap", 30), P.espera(5, 9), P.junta(1, 2, 1.1), P.fala(1, "oi", 2),
        P.diz(1, { "Com licença, como eu chego na praia?", "Oi, onde fica o ponto de ônibus?", "Tem uma farmácia aqui perto?", "Você sabe onde fica o hotel Rockridge?" }, { "Excuse me, how do I get to the beach?", "Hi, where's the bus stop?", "Is there a pharmacy around here?", "Do you know where the Rockridge hotel is?" }),
        P.espera(1.5), P.diz(2, { "Segue reto e vira na segunda.", "É logo ali, uns cinco minutos a pé." }, { "Go straight and take the second turn.", "It's right there, five minutes walking." }), P.cena({ "info_frente", "info_esq", "info_dir" }, { 1, 2 }),
        P.fala(1, "obrigado", 2), P.solta(2), P.anda(1, function(n) return longe_daqui(n, 1, 22) end, 1, 2, 16) } end }

SIT.turistas = { descanso = 700, peso = function() return if hora(9, 19.5) then 0.7 + eco("turismo", 0.5) else 0 end,
    lugar = function(n) return nasce(n, aberto(30, 75) or onde_der(26, 66), { { "tm", 0, 3.2, pi }, { "tf", -0.8, 0 }, { "tm", 0, 0 }, { "tf", 0.8, 0 } }) end,
    passos = function()
        local function foto(): { any }
            return { P.vira(1, 3), P.vira(2, 1), P.vira(3, 1), P.vira(4, 1), P.espera(1), P.cen(1, "stand_cellphone_camera", 14), P.cen({ 2, 3, 4 }, { "stand_cheer", "stand_wait", "stand_armscrossed" }, 14), P.espera(9, 13) }
        end
        return { P.diz(1, { "Todo mundo junto! Digam xis!", "Mais pra esquerda... aí!" }, { "Everybody together! Say cheese!", "A bit to the left... there!" }), P.cena("grupo_foto", { 1, 2, 3, 4 }, foto()), P.conversa({ 1, 2, 3, 4 }, 8, 16, { "festa", "amigo" }),
            P.diz(2, { "Mais uma! Eu saí de olho fechado!", "Agora uma séria." }, { "One more! My eyes were closed!", "Now a serious one." }), P.cena("grupo_foto", { 1, 2, 3, 4 }, foto()),
            P.anda({ 1, 2, 3, 4 }, function(n, k) if k == 1 then n.vx, n.vy, n.vz = longe_daqui(n, 1, 45) end; if not n.vx then return nil end; return n.vx + k * 0.8, n.vy, n.vz end, 1, 3, 40) }
    end }

SIT.ensaio = { descanso = 800, peso = function() return if hora(9, 20) then (if hora(17, 20) then 1.2 else 0.7) else 0 end,
    lugar = function(n) return nasce(n, onde_der(26, 64), { { um({ "jm", "hm" }), 0, 0 }, { um({ "jf", "hf" }), 0, 2.4, pi } }) end,
    passos = function() return { P.vira(1, 2), P.vira(2, 1), P.espera(1), P.mais(function(n)
        n.vez = (n.vez or 0) + 1
        if n.vez > rand(3, 5) then return { P.diz(2, { "Ficou perfeita! Vou postar agora.", "Essa vai bombar!" }, { "It's perfect! Posting it right now.", "This one's going viral!" }), P.cena({ "soquinho", "bate_aqui" }, { 1, 2 }) } end
        return { P.diz(2, { "Pega meu lado bom!", "Mostra o mar atrás!", "De novo, pisquei!" }, { "Get my good side!", "Get the background in!", "Again, I blinked!" }), P.cena({ "ensaio", "ensaio2", "ensaio3" }, { 1, 2 }, { P.cen(1, "stand_cellphone_camera", 16), P.cen(2, { "stand_stretch_arms", "stand_cheer" }, 16), P.espera(12, 15) }),
            P.junta(2, 1, 0.9), P.cen(1, "stand_cellphone", 12), P.espera(5, 9), P.anda(2, function(m) return m.x, m.y + 1.2, m.z end, 1, 0.8, 8), P.mais(function(m) m.passos[m.i + 1] = m.repete; return nil end), P.faz(function() end) }
    end) } end,
    ao_comecar = function(n) n.repete = n.passos[#n.passos] end }

SIT.briga = { grande = true, descanso = 1500, peso = function() return if hora(21, 4) then (if perto_do_bar() then 1.8 else 0.7) elseif hora(12, 21) then 0.25 else 0 end,
    lugar = function(n) return nasce(n, (if hora(20, 5) then perto_do("bar", 95, 9) else nil) or calcada(26, 58), { { if hora(20, 5) then "nm" else "am", 0, 0 }, { if hora(20, 5) then "nm" else "jm", 0, 4.5, pi }, { HM(), 2.6, -2.5 } }) end,
    jornal = { "Discussão termina em empurrões", "Shoving match on the street", "Dois homens trocaram empurrões na rua e quem passava filmou tudo.", "Two men shoved each other on the street while bystanders filmed." },
    passos = function() return { P.humor({ 1, 2 }, "agitated"), P.vira(1, 2), P.fala(1, "xinga", 2), P.diz(1, { "Tá olhando o quê?", "Você esbarrou em mim!" }, { "What are you looking at?", "You bumped into me!" }), P.espera(1.6), P.vira(2, 1), P.fala(2, "xinga", 1),
        P.diz(2, { "Repete isso na minha cara!", "Qual é o teu problema?" }, { "Say that to my face!", "What's your problem?" }), P.junta(1, 2, 0.8), P.plateia(2, { "stand_cellphone_camera", "stand_armscrossed", "stand_wait" }), P.cena("empurra", { 1, 2 }), P.fala(2, "xinga", 1), P.espera(0.8),
        P.mais(function() return if rand() < 0.45 then { P.fala(1, "xinga", 2), P.cena("derruba", { 1, 2 }), P.humor(2, nil), P.solta(1), P.junta(3, 2, 1.2, 2), P.diz(3, { "Você tá bem? Quer que chame alguém?" }, { "You okay? Want me to call someone?" }), P.cena("dor", { 2 }), P.espera(2) }
            else { P.junta(3, 2, 1.0, 2), P.diz(3, { "Deixa disso, gente! Não vale a pena!", "Chega, chega! Vamos embora." }, { "Come on, guys! It's not worth it!", "Enough! Let's go." }), P.espera(1.5), P.fala(1, "xinga", 2), P.solta(1), P.espera(3), P.humor(2, nil), P.conversa({ 2, 3 }, 6, 12) } end) } end }

SIT.casal = { descanso = 1300, peso = function() return if hora(11, 1) then 0.6 else 0 end,
    lugar = function(n) return nasce(n, onde_der(26, 60), { { um({ "am", "jm" }), 0, 0 }, { um({ "af", "jf" }), 0, 1.5, pi } }) end,
    passos = function() return { P.humor({ 1, 2 }, "agitated"), P.fala(2, "xinga", 1), P.diz(2, { "Você esqueceu de novo!", "Eu te esperei uma hora!" }, { "You forgot again!", "I waited for an hour!" }), P.conversa({ 1, 2 }, 9, 16, { "xinga", "xinga", "oi" }, { "stand_stressed", "stand_armscrossed" }),
        P.diz(1, { "Não foi assim, me escuta!", "Calma, amor, deixa eu explicar!" }, { "It wasn't like that, listen!", "Calm down, let me explain!" }), P.anda(2, function(n) return longe_daqui(n, 2, 13) end, 1, 1.6, 14),
        P.mais(function() return if rand() < 0.65 then { P.junta(1, 2, 0.9, 2), P.diz(1, { "Me desculpa. Você tem razão." }, { "I'm sorry. You're right." }), P.espera(2.5), P.humor({ 1, 2 }, nil), P.cena({ "abraco_longo", "abraco" }, { 1, 2 }), P.espera(1),
            P.anda({ 1, 2 }, function(n, k) if k == 1 then n.vx, n.vy, n.vz = longe_daqui(n, 1, 34) end; if not n.vx then return nil end; return n.vx + k * 0.75, n.vy, n.vz end, 1, 2.5, 34) }
            else { P.solta(2), P.espera(2), P.cen(1, { "stand_stressed", "stand_cellphone" }, 40), P.espera(12, 22), P.cen(1, "sit_curb_cry", 40), P.espera(16, 26) } end) } end }

SIT.pedinte = { descanso = 600, peso = function() return if hora(8, 21) then 0.55 + max(0, eco("desemprego", 3.2) - 3) * 0.55 else 0 end,
    lugar = function(n) return nasce(n, perto_do("mercado", 90, 8) or perto_do("comida", 80, 8) or calcada(22, 55), { { um({ "sm", "sm", "sf" }), 0, 0 } }) end,
    passos = function() return { P.segura(1, "prop_am_sign_cardboard_03a", 0.16), P.cen(1, "stand_wait", 120), P.mais(function(n)
        n.vez = (n.vez or 0) + 1
        if n.vez > 6 then return nil end
        return { P.espera(9, 20), P.diz(1, { "Uma ajuda, por favor?", "Qualquer trocado ajuda. Deus abençoe." }, { "Spare some change, please?", "Anything helps. God bless." }), P.chama(2, 3, 15), P.junta(2, 1, 1.1), P.cena({ "moeda", "esmola", "dinheiro" }, { 2, 1 }, {}),
            P.mais(function(m) return if m.deu then { P.fala(1, "obrigado", 2), P.diz(1, { "Deus te abençoe!" }, { "God bless you!" }) } else nil end), P.solta(2), P.mais(function(m)
                m.sentado = not m.sentado
                return if m.sentado then { P.pousa(1), P.cen(1, "sit_ground_homeless", 90) } else { P.cen(1, "stand_wait", 90), P.espera(2.2), P.retoma(1, 0.16) }
            end), P.mais(function(m) m.passos[m.i + 1] = m.repete; return nil end), P.faz(function() end) }
    end) } end,
    ao_comecar = function(n) n.repete = n.passos[#n.passos] end }

SIT.iguana = { descanso = 1800, peso = function() return if K.tem("iguana_a") and hora(10, 19) and X.calor > 21 then 0.6 else 0 end,
    lugar = function(n) -- ele fica encostado numa parede ou num carro estacionado, com ela aos pes
        for k = 1, 4 do
            local l: any = calcada(24, 58)
            if l and (k > 1 or not encostado(l, 0.6, 4)) then l = no_carro(l.x, l.y, l.z, 0.47) end
            if l and vaga(l, 0.4, 0.8) then return nasce(n, l, { { "ec", 0, 0 }, { "iguana", 0.4, 0.8 } }) end
        end
        return nil
    end,
    passos = function()
        local l = {}
        for _ = 1, 4 do
            for _, q in ipairs({ P.cena({ "iguana_a", "iguana_b", "iguana_c" }, { 1, 2 }, {}), P.diz(1, { "Foto com a iguana, cinco dólares!", "Ela não morde. Quase nunca." }, { "Picture with the iguana, five bucks!", "She doesn't bite. Almost never." }), P.plateia(1, { "stand_cellphone_camera" }) }) do table.insert(l, q) end
        end
        return l
    end }

local function na_maquina(n: any): any return n.maq end
SIT.maquina = { descanso = 1100, peso = function() return if hora(7, 24) then 0.9 else 0 end, procura = { raio = 48, "prop_am_vending_soda_01a", "prop_am_vending_soda_02a", "prop_am_vending_snacks_01a", "prop_am_vending_water_01a", "prop_am_vending_coffee_01a" },
    lugar = function(n) return SIT.maquina.da_maquina(n) end,
    da_maquina = function(n) -- usa a maquina que existe de verdade no mapa
        for _, a in ipairs(n.achados) do
            if abs(a.z - eu.z) < 5 and a.d > 5 then
                n.maq = a
                local g = da_rua(1, a.x, a.y, a.z, 1.5, 24, 0)
                if g then adotar(n, 1, g[1]); return a end
                local x, y, z = B.calcada(a.x, a.y, a.z, 14)
                if x and escondido(x, y, z) then n.quem = { { HM(), 0, 0, nil, true } }; return { x = x, y = y, z = z, r = 0 } end
            end
        end
        return nil
    end,
    passos = function(n) return { P.usa(1, 7), P.diz(1, { "Ei! Cadê meu refrigerante?", "Ela engoliu meu dinheiro!" }, { "Hey! Where's my soda?", "It ate my money!" }), P.fala(1, "xinga"), P.humor(1, "agitated"), P.faz(function(m) m.corta = 24 + rand() * 20 end), P.cena("maquina", { 1 }, { P.cen(1, "stand_stressed", 8), P.espera(6) }, na_maquina),
        P.plateia(1, { "stand_armscrossed", "stand_cellphone_camera" }), P.fala(1, "xinga"), P.humor(1, nil) } end }

SIT.caixa = { descanso = 900, peso = function() return if hora(7, 23) then 0.7 + (if X.eco.pagamento == true then 2.2 else 0) else 0 end,
    procura = { raio = 55, "prop_am_atm_bankofliberty_01a", "prop_am_atm_bluecourt_01a", "prop_am_atm_conv_01a", "prop_am_atm_fircroft_01a", "prop_am_atm_fleeca_01a", "prop_am_atm_fleeca_02a", "prop_am_atm_generic_01a", "prop_am_atm_generic_02a", "prop_am_atm_heath_01a", "prop_am_atm_hobbsmilford_01a", "prop_am_atm_leonida_01a", "prop_am_atm_lombank_01a", "prop_am_atm_mazebank_01a", "prop_am_atm_shorefront_01a" },
    lugar = function(n)
        local a = SIT.maquina.da_maquina(n)
        n.fila = a ~= nil and (X.eco.pagamento == true or rand() < 0.35)
        return a
    end,
    passos = function(n)
        if not n.fila then return { P.usa(1, 8), P.diz(1, { "Não, não, não! Meu cartão!", "Ficou preso lá dentro!" }, { "No, no, no! My card!", "It's stuck in there!" }), P.humor(1, "agitated"), P.cena("caixa", { 1 }, { P.cen(1, "stand_stressed", 9), P.espera(7) }, na_maquina), P.cen(1, "stand_cellphone", 20), P.diz(1, { "Alô, é do banco? O caixa engoliu meu cartão." }, { "Hello, is this the bank? The ATM ate my card." }), P.espera(12, 18), P.humor(1, nil) } end
        return { P.usa(1, 12), P.chama(2, 3, 26), P.mais(function(m) -- fila: um atras do outro, a 1,1 m
            local function atras(k: number): any
                return function(q: any)
                    local x, y, z = B.onde(q.g[1] and q.g[1].h)
                    if not x or not q.maq then return nil end
                    local d = max(0.4, dist(x, y, q.maq.x, q.maq.y))
                    return x + (x - q.maq.x) / d * 1.1 * k, y + (y - q.maq.y) / d * 1.1 * k, z
                end
            end
            return { P.anda(2, atras(1), 1, 0.8, 14), P.vira(2, 1), P.cen(2, { "stand_wait", "stand_cellphone" }, 60),
                P.chama(3, 3, 26), P.anda(3, atras(2), 1, 0.8, 14), -- (chamado so agora: antes ele seguia andando para longe e depois dava meia-volta)
                P.vira(3, 1), P.cen(3, { "stand_wait", "stand_armscrossed" }, 90),
                P.diz(3, { "Dia de pagamento é sempre assim...", "Todo mundo resolveu sacar hoje?" }, { "Payday, always the same...", "Did everybody decide to cash out today?" }), P.espera(6, 12), P.solta(1), P.usa(2, 14), P.solta(2), P.usa(3, 14), P.solta(3) }
        end) }
    end }

SIT.enguicado = { grande = true, de_carro = true, descanso = 1500, longe = 260, peso = function() return if hora(6, 24) then 0.55 + (if X.calor > 33 then 0.5 else 0) else 0.2 end,
    lugar = function(n)
        local b = B.beira(if eu.carro then 110 else 45, if eu.carro then 190 else 100, 3.1)
        if not b then return nil end
        n.quem, n.veic = { { HM(), -1.6, 3.4, pi } }, { { um(VELHOS), 0, 0 } }
        return b
    end,
    passos = function(n) return { P.faz(function(m)
            local c = m.carros[1]
            if not c then return end
            motor(c, false); pisca(c, true); capo(c, true)
            if seguro.pode("vapor") then c.vapor = B.laco_em(c.h, "veh_core", "veh_engine_smoke_rad_dir", 0, tam(c).y1 * 0.78, 0.35, 1, 90, { damage = 0.45, speed = 0 }) end
        end), P.junto_do_carro(1, 1, "capo"), P.olha_carro(1, 1), P.cen(1, "stand_inspect", 40), P.espera(12, 20), P.diz(1, { "Ah, não... logo hoje!", "Comprei usado, deu nisso." }, { "Oh no... today of all days!", "That's what I get for buying used." }), P.cen(1, "stand_cellphone", 40), P.espera(14, 24),
        P.chama(2, 4, 22), P.junta(2, 1, 1.2), P.diz(2, { "Precisa de uma força?", "Deve ser a bateria. Deixa eu ver." }, { "Need a hand?", "Probably the battery. Let me see." }), P.conversa({ 1, 2 }, 8, 14), P.cen(2, "stand_inspect", 20), P.espera(8, 13), P.fala(1, "obrigado", 2), P.solta(2),
        P.junto_do_carro(1, 1, "porta"), P.entra(1, 1, -1), P.faz(function(m) local c = m.carros[1]; if c then local x, y, z = B.onde(c.h); if x then B.tocar("arranque", x, y, z, 1, 3, 45) end end end), P.espera(2.6),
        P.faz(function(m) local c = m.carros[1]; if c then local x, y, z = B.onde(c.h); if x then B.tocar("arranque", x, y, z, 1, 3, 45) end end end), P.espera(2.2),
        P.faz(function(m) local c = m.carros[1]; if c then capo(c, false); motor(c, true); if c.vapor then B.fim_laco(c.vapor); c.vapor = nil end end end), P.espera(2), P.vai_embora_de_carro(1) } end }

SIT.batidinha = { grande = true, de_carro = true, descanso = 1700, longe = 260, peso = function() return if hora(6.5, 23) then (if hora(16, 19.5) or (tonumber(B.E.chuva) or 0) > 0.1 then 0.9 else 0.45) else 0.1 end,
    lugar = function(n)
        local b = B.beira(if eu.carro then 110 else 50, if eu.carro then 190 else 105, 2.6)
        if not b then return nil end
        local a, c = um(CARROS), um(CARROS)
        local ma, mc = B.medidas(a) or { y0 = -2.4, y1 = 2.4 }, B.medidas(c) or { y0 = -2.4, y1 = 2.4 }
        n.veic = { { a, 0, 0 }, { c, 0.15, ma.y0 - mc.y1 - 0.18 } }
        n.quem = { { um({ "am", "jm", "cm" }), -1.9, 0.3 }, { um({ "am", "af", "jm", "cf" }), -1.9, ma.y0 - mc.y1 } }
        return b
    end,
    jornal = { "Batida leve para o trânsito", "Fender bender slows traffic", "Dois carros se tocaram e os motoristas resolveram tudo ali mesmo. Ninguém se feriu.", "Two cars bumped and the drivers sorted it out on the spot. No one was hurt." },
    passos = function() return { P.faz(function(m) for _, c in ipairs(m.carros) do pisca(c, true); motor(c, false) end end), P.humor({ 1, 2 }, "agitated"), P.fala(1, "xinga", 2), P.diz(1, { "Você não viu o sinal fechado?", "Olha o que você fez no meu carro!" }, { "Didn't you see the red light?", "Look what you did to my car!" }),
        P.junto_do_carro(1, 1, "mala"), P.olha_carro(1, 1), P.cen(1, "stand_inspect", 14), P.junto_do_carro(2, 2, "porta"), P.junta(2, 1, 1.3), P.diz(2, { "Você freou do nada!", "Desculpa, eu olhei o celular um segundo..." }, { "You braked out of nowhere!", "Sorry, I looked at my phone for a second..." }), P.conversa({ 1, 2 }, 9, 16, { "xinga", "oi", "xinga" }, { "stand_stressed", "stand_armscrossed" }),
        P.olha_carro(1, 2), P.cen(1, "stand_cellphone_camera", 14), P.cen(2, "stand_cellphone", 30), P.espera(9, 14), P.humor({ 1, 2 }, nil), P.diz(1, { "Me passa o número do seu seguro.", "Então tá, cada um chama o seu seguro." }, { "Give me your insurance number.", "Fine, let's each call our insurance." }), P.cen(2, "stand_write_notebook", 14), P.espera(8, 13), P.junta(1, 2, 0.9),
        P.cena("aperto", { 1, 2 }), P.junto_do_carro(2, 2, "porta"), P.entra(2, 2, -1), P.entra(1, 1, -1), P.faz(function(m) for _, c in ipairs(m.carros) do motor(c, true) end end), P.espera(1.5), P.vai_embora_de_carro(1), P.vai_embora_de_carro(2) } end }

SIT.carona = { descanso = 700, longe = 260, peso = function() return if hora(6, 9.5) or hora(17, 3) then 1 else 0.5 end,
    lugar = function(n)
        local l = calcada(20, 55)
        if not l then return nil end
        local modelo = um({ "asterope2", "meritlx", "allander", "minivan", "intruder" })
        local v = R.encosta(l.x, l.y, l.z, modelo) -- o carro encosta no meio-fio perto dela, no sentido da mao
        if not v or dist(v.x, v.y, l.x, l.y) > 17 or abs(v.z - l.z) > 3 then return nil end
        local cx, cy, cz, ch = R.saida(v)
        if not cx then return nil end
        n.vaga = v
        n.quem = { { HM(), 0, 0, B.rumo(l.x, l.y, v.x, v.y) - l.r }, { um({ "am", "af", "im" }), banco = -1 } }
        n.veic = { { modelo, x = cx, y = cy, z = cz, r = ch } }
        return l
    end,
    passos = function(n) return { P.cen(1, "stand_cellphone", 90), P.faz(function(m)
            local c, w = m.carros[1], m.g[2]
            if c and w then c.motorista = 2; motor(c, true); m.viagem = R.viagem(c.h, w.h, m.vaga, { vel = 11, vel_perto = 6.5, modelo = c.modelo }) end
        end), P.ate(function(m) return m.viagem == nil or R.cuidar(m.viagem) ~= "indo" end, 150),
        P.mais(function(m)
            local c = m.carros[1]
            local x, y = B.onde(c and c.h)
            if not x or not m.viagem or m.viagem.fase ~= "parou" or dist(x, y, m.x, m.y) > 32 then return { P.diz(1, { "Cancelou? Sério?" }, { "They cancelled? Seriously?" }), P.fala(1, "xinga"), P.espera(3) } end
            return { P.faz(function() pisca(c, true) end), P.espera(1.2), P.junto_do_carro(1, 1, "carona"), P.fala(1, "oi", 2), P.diz(1, { "Oi! É a corrida pro centro?", "Oi, tudo bem? Pro aeroporto, por favor." }, { "Hi! Is this the ride downtown?", "Hey, how are you? To the airport, please." }),
                P.entra(1, 1, 2), P.espera(1.2), P.vai_embora_de_carro(1) }
        end) } end }

SIT.pedido = { grande = true, descanso = 3600, peso = function() return if hora(16.5, 21.5) and (X.praia or B.perto_de("praca", eu.x, eu.y, 170)) then (if X.festa == "namorados" then 3 else 0.7) else 0 end,
    lugar = function(n) return nasce(n, aberto(26, 70), { { um({ "jm", "am" }), 0, 0 }, { um({ "jf", "af" }), 0.75, 0 }, { um({ "jf", "jm" }), 4.5, 5, pi * 0.75 }, { um({ "jm", "af" }), 5.4, 4, pi * 0.75 } }) end,
    jornal = { "Pedido de casamento emociona quem passava", "Marriage proposal moves passers-by", "Ele se ajoelhou, ela respondeu na hora e os amigos filmaram tudo.", "He got down on one knee, they answered on the spot and friends filmed it all." },
    passos = function() return { P.cen(3, "stand_cellphone_camera", 60), P.cen(4, "stand_wait", 60), P.vira(1, 2), P.vira(2, 1), P.conversa({ 1, 2 }, 6, 10), P.diz(1, { "Tem uma coisa que eu quero te perguntar..." }, { "There's something I want to ask you..." }), P.espera(2.5), P.junta(1, 2, 1.0), P.cen(1, "kneel_inspect", 12), P.espera(2.5), P.diz(1, { "Casa comigo?" }, { "Will you marry me?" }), P.espera(3.2),
        P.mais(function() return if rand() < 0.86 then { P.faz(function(m) m.sim = true end), P.fala(2, "festa", 1), P.diz(2, { "Sim! Mil vezes sim!" }, { "Yes! A thousand times yes!" }), P.cen({ 3, 4 }, "stand_cheer", 25), P.fala(3, "festa"), P.plateia(2, { "stand_cheer", "stand_cellphone_camera" }), P.espera(0.8), P.cena({ "abraco_longo" }, { 1, 2 }), P.cena("beijo", { 1, 2 }), P.fala(4, "festa"), P.conversa({ 1, 2, 3, 4 }, 14, 24, { "festa", "amigo" }, { "stand_cheer", "stand_wait", "stand_generic" }) }
            else { P.diz(2, { "Eu... preciso pensar.", "Desculpa. Eu não posso." }, { "I... I need to think.", "I'm sorry. I can't." }), P.espera(1.5), P.solta(2), P.cen(1, "stand_stressed", 14), P.espera(6), P.junta(4, 1, 1.0), P.diz(4, { "Vem cá, cara. Vamos tomar alguma coisa." }, { "Come here, man. Let's grab a drink." }), P.cena({ "tapinha", "abraco" }, { 4, 1 }), P.espera(3) } end) } end }

SIT.aniversario = { grande = true, descanso = 3000, peso = function() return if hora(11, 20.5) and (tonumber(B.E.chuva) or 0) < 0.05 and (X.praia or B.perto_de("praca", eu.x, eu.y, 170)) then (if X.fds then 1.1 else 0.25) else 0 end,
    lugar = function(n)
        n.coisas = { { "prop_am_table_picnic_02a", 0, 0 }, { "prop_am_cake_stand_01a", 0, 0, sobre = 0.76 }, { "prop_am_balloon_bunch_01b", 2.6, 1.2 }, { "prop_am_grocery_soda_pack_03a", -2.2, 0.9 } }
        return nasce(n, aberto(36, 85), { { HM(), 0, -1.75 }, { HM(), 1.7, -0.6, 1.2 }, { HM(), 1.5, 1.2, 2.3 }, { HM(), 0, 1.9, pi }, { HM(), -1.7, 0.4, -1.6 } })
    end,
    passos = function()
        local todos = { 1, 2, 3, 4, 5 }
        local function meio(n: any): (number, number, number) return n.x, n.y, n.z end
        local l = { P.conversa(todos, 14, 26, { "amigo", "festa" }, { "stand_drink", "stand_wait", "stand_eat_handheldfood", "stand_generic" }) }
        for _, i in ipairs(todos) do table.insert(l, P.vira(i, meio)) end
        for _, q in ipairs({ P.espera(1), P.diz(2, { "Parabéns pra você!" }, { "Happy birthday to you!" }, 30), P.faz(function(n) B.tocar("palmas", n.x, n.y, n.z + 1, 0.9, 5, 60) end), P.cen({ 2, 3, 4, 5 }, "stand_cheer", 20), P.fala(3, "festa"), P.espera(3), P.fala(4, "festa"), P.espera(3), P.fala(5, "festa"), P.espera(3),
            P.diz(1, { "Obrigado, gente! Vocês são demais!" }, { "Thank you, guys! You're the best!" }, 30), P.fala(1, "obrigado", 2), P.cen(1, "stand_cheer", 8), P.espera(3), P.junta(2, 1, 0.9), P.cena({ "abraco", "tapinha", "bate_aqui" }, { 2, 1 }), P.cen({ 1, 2 }, { "stand_eat_handheldfood", "stand_drink" }, 60), P.cen({ 3, 4 }, { "stand_dance_latin_low", "stand_dance_latin_med", "stand_cheer_drink" }, 60),
            P.cen(5, "stand_cellphone_camera", 14), P.espera(24, 45), P.conversa(todos, 25, 60, { "festa", "amigo" }, { "stand_drink", "stand_eat_handheldfood", "stand_cheer_drink", "stand_wait" }), P.cena("brinde", { 2, 3 }), P.fala(1, "tchau", 2) }) do table.insert(l, q) end
        return l
    end }

SIT.treino = { descanso = 1500, peso = function() return if hora(6, 10) then (if X.fds then 1.7 else 1.1) elseif hora(17, 19.5) then 0.6 else 0 end,
    lugar = function(n) return nasce(n, aberto(30, 80), { { "ym", -2, 0 }, { "ym", -0.7, 0 }, { "yf", 0.7, 0 }, { "yf", 2, 0 } }) end,
    passos = function()
        local r = { P.cen({ 1, 2, 3, 4 }, { "stand_stretch", "stand_stretch_arms", "sit_ground_yoga", "stand_squats" }, 40), P.espera(26, 38) }
        return { P.diz(1, { "Respira fundo... e solta.", "Mais dez segundos, vamos!" }, { "Breathe in... and out.", "Ten more seconds, come on!" }), P.cena({ "alongar", "moinho" }, { 1, 2, 3, 4 }, r), P.cena({ "yoga", "taichi" }, { 1, 2, 3, 4 }, r), P.conversa({ 1, 2, 3, 4 }, 10, 20, nil, { "stand_drink", "stand_wait", "stand_exhausted" }), P.cena({ "bate_aqui", "soquinho" }, { 2, 3 }), P.fala(1, "tchau", 4) }
    end }

SIT.corrida = { descanso = 1000, peso = function() return if hora(5.5, 9.5) or hora(17.5, 20.5) then 1.1 else 0 end,
    lugar = function(n)
        local l = calcada(45, 85)
        if not l then return nil end
        l.r = B.rumo(l.x, l.y, eu.x, eu.y)
        return nasce(n, l, { { "ym", 0, 0 }, { "yf", 0.9, -0.6 }, { um({ "ym", "yf" }), -0.2, -1.6 }, { um({ "yf", "ym" }), 0.8, -2.4 } })
    end,
    passos = function()
        local function trecho(d: number): any
            return P.anda({ 1, 2, 3, 4 }, function(n, k)
                if k == 1 then
                    local x, y, z = B.onde(n.g[1] and n.g[1].h)
                    local r = n.r + (rand() - 0.5) * 0.7
                    if x then n.vx, n.vy, n.vz = B.calcada(x - sin(r) * d, y + cos(r) * d, z, 16) else n.vx = nil end
                end
                if not n.vx then return nil end
                return n.vx + (k % 2) * 0.9, n.vy - k * 0.7, n.vz
            end, 2, 3.5, 24)
        end
        return { trecho(40), P.diz(1, { "Bora, falta um quilômetro!", "Mantém o ritmo!" }, { "Come on, one more kilometer!", "Keep the pace!" }), trecho(40), trecho(45), P.cen({ 1, 2, 3, 4 }, { "stand_exhausted", "stand_stretch", "stand_stretch_arms" }, 16), P.espera(9, 14), trecho(45) }
    end }

SIT.danca = { grande = true, descanso = 2000, longe = 200, peso = function() return if hora(15, 23) and (X.praia or B.perto_de("praca", eu.x, eu.y, 150)) then 0.8 else 0 end,
    lugar = function(n)
        n.coisas = { { "prop_am_excon_boombox_01a", 0, -1.9 } }
        return nasce(n, (if hora(8, 19) then aberto(32, 75) else nil) or perto_do("praca", 150, 14) or calcada(30, 60), { { um({ "hm", "jm" }), -1.35, 0 }, { um({ "hf", "jf" }), 0, 0 }, { um({ "hm", "jm" }), 1.35, 0 } })
    end,
    passos = function()
        local l = { P.faz(function(n) n.batida = B.tocar("batida", n.x, n.y, n.z + 0.3, 0.8, 4, 70) end) }
        for k = 1, 5 do
            for _, q in ipairs({ P.cena("danca", { 1, 2, 3 }, { P.cen({ 1, 2, 3 }, "stand_dance_hiphop_high", 18), P.espera(13) }), P.cen({ 1, 2, 3 }, { "stand_dance_hiphop_high", "stand_dance_hiphop_med", "stand_dance_hiphop_high" }, 26), P.plateia(1, { "stand_cellphone_camera", "stand_cheer", "stand_wait" }), P.espera(12, 19),
                P.faz(function(n) B.tocar("batida", n.x, n.y, n.z + 0.3, 0.8, 4, 70) end) }) do table.insert(l, q) end
            if k == 3 then table.insert(l, P.diz(2, { "Quem gostou faz barulho!", "Valeu, pessoal! Contribui aí!" }, { "Make some noise if you liked it!", "Thank you, folks! Tips welcome!" }, 25)); table.insert(l, P.fala(2, "festa")); table.insert(l, P.faz(function(n) B.tocar("palmas", n.x, n.y, n.z + 1, 0.7, 5, 50) end)) end
        end
        return l
    end }

-- por que protestam hoje: o que esta doendo no bolso, a queima da cana, ou o mar
local function tema_do_protesto(): any
    if eco("aluguel_var", 0) > 0.6 and rand() < 0.6 then return { "aluguel", "Aluguel justo já!", "Fair rent now!", "Protesto contra o aluguel", "Rent protest" } end
    if eco("gasolina_mes", 0) > 0.12 and rand() < 0.6 then return { "gasolina", "Gasolina a esse preço não dá!", "Gas prices are robbery!", "Protesto contra o preço da gasolina", "Protest over gas prices" } end
    if eco("desemprego", 3) > 4.2 and rand() < 0.6 then return { "emprego", "Queremos trabalho!", "We want jobs!", "Protesto pede mais empregos", "Protest calls for more jobs" } end
    local m = tonumber(B.E.mes) or 6
    if (m >= 10 or m <= 4) and rand() < 0.5 then return { "cana", "Chega de fumaça de cana!", "Stop the sugar smoke!", "Protesto contra a queima da cana", "Protest against sugarcane burning" } end
    if (B.E.sargaco or 0) > 0.4 and rand() < 0.5 then return { "praia", "Limpem as nossas praias!", "Clean our beaches!", "Protesto pede limpeza das praias", "Protest demands beach cleanup" } end
    return um({ { "peixe-boi", "Salvem o peixe-boi!", "Save the manatees!", "Protesto pelos peixes-boi", "Protest for the manatees" }, { "pantano", "Não vendam o pântano!", "The swamp is not for sale!", "Protesto em defesa do pântano", "Protest to defend the swamp" } })
end
SIT.protesto = { grande = true, descanso = 3600, longe = 230, peso = function() return if hora(9.5, 18) then 0.55 else 0 end,
    lugar = function(n)
        n.tema = tema_do_protesto()
        n.jornal = { n.tema[4], n.tema[5], "Um grupo com cartazes foi às ruas gritando \"" .. n.tema[2] .. "\".", "A group with signs took to the streets chanting \"" .. n.tema[3] .. "\"." }
        return nasce(n, perto_do("praca", 170, 12) or calcada(38, 85), { { "om", 0, 1.6 }, { "of", -1.3, 0.4 }, { um({ "om", "am" }), 1.3, 0.3 }, { um({ "of", "af" }), -0.7, -1.1 }, { um({ "om", "im" }), 0.7, -1.2 }, { um({ "of", "if" }), 2.2, -0.8 } })
    end,
    passos = function(n)
        local cana = n.tema[1] == "cana"
        local placas = if cana then { "prop_am_sign_antisugar_protest_01a", "prop_am_sign_antisugar_protest_02a", "prop_am_sign_antisugar_protest_03a" } else { "prop_am_sign_cardboard_protest_01b", "prop_am_ld_sign_protest_01a", "prop_am_ld_sign_protest_01c", "prop_am_ld_sign_protest_01d" }
        local l = {}
        for i = 2, 6 do table.insert(l, P.segura(i, placas[(i - 2) % #placas + 1], 0.3)) end
        for k = 1, 9 do
            table.insert(l, P.cen({ 1, 2, 3, 4, 5, 6 }, { "stand_cheer", "stand_cheer", "stand_wait" }, 30))
            table.insert(l, P.diz(1, n.tema[2], n.tema[3], 45)); table.insert(l, P.fala(1, "festa")); table.insert(l, P.espera(2)); table.insert(l, P.fala(2 + k % 5, "festa")); table.insert(l, P.espera(3)); table.insert(l, P.fala(2 + (k + 2) % 5, "xinga"))
            if k % 3 == 2 then table.insert(l, P.plateia(1, { "stand_cellphone_camera", "stand_cheer", "stand_armscrossed" })) end
            table.insert(l, P.espera(11, 19))
        end
        return l
    end }

SIT.cachorro = { descanso = 800, peso = function() return if hora(6, 21) then 1 else 0.2 end,
    lugar = function(n) return nasce(n, aberto(26, 64) or calcada(24, 58), { { HM(), 0, 0 }, { "cao", 0.6, 1.1, pi } }) end,
    passos = function() return { P.diz(1, { "Senta! Isso, garoto!", "Dá a pata! Muito bem!" }, { "Sit! Good boy!", "Give me your paw! Well done!" }), P.cena({ "cao_truque" }, { 1, 2 }, { P.cen(2, "dog_sit", 14), P.cen(1, "stand_wait", 14), P.espera(9, 12) }), P.cena({ "cao_barriga", "cao_lambe" }, { 1, 2 }), P.segue(2, 1), P.anda(1, function(n) return longe_daqui(n, 1, 24) end, 1, 1.8, 22),
        P.cen(2, "dog_sniff_ground", 12), P.espera(4, 7), P.mais(function() return if rand() < 0.5 then { P.diz(1, { "Aqui não, né? Espera eu pegar o saquinho." }, { "Really, right here? Let me get the bag." }), P.cena("cao_coco", { 1, 2 }, { P.cen(1, "kneel_inspect_ground", 7), P.espera(6) }) } else { P.cena("cao_barriga", { 1, 2 }) } end), P.segue(2, 1), P.anda(1, function(n) return longe_daqui(n, 1, 40) end, 1, 2, 34) } end }

SIT.cachorro_fugiu = { descanso = 1700, peso = function() return if hora(7, 20) then 0.6 else 0 end,
    lugar = function(n) return nasce(n, onde_der(34, 70), { { HM(), 0, -7, nil, true }, { "cao", 0, 0 } }) end,
    passos = function()
        local function para_la(n: any, i: number, d: number): (number?, number, number) -- passa correndo perto de voce
            local x, y, z = B.onde(n.g[i] and n.g[i].h)
            if not x then return nil, 0, 0 end
            local r = B.rumo(x, y, eu.x, eu.y) + (rand() - 0.5) * 0.6
            return x - sin(r) * d, y + cos(r) * d, z
        end
        return { P.diz(1, { "Volta aqui! Rex! REX!", "Segura esse cachorro!" }, { "Come back here! Rex! REX!", "Somebody stop that dog!" }, 60), P.faz(function(n) local a = n.g[1]; if a then local x, y, z = para_la(n, 2, 50); if x then B.ir(a.h, x, y, z, 2) end end end), P.anda(2, function(n) return para_la(n, 2, 48) end, 2, 3, 17), P.fala(1, "xinga"), P.cen(2, "dog_sniff_ground", 30),
            P.junta(1, 2, 0.9, 2, 20), P.diz(1, { "Nunca mais faz isso comigo!", "Peguei! Que susto, rapaz!" }, { "Never do that to me again!", "Got you! You scared me, buddy!" }), P.cena({ "cao_barriga", "cao_lambe" }, { 1, 2 }), P.cen(1, "stand_exhausted", 9), P.espera(6, 8), P.segue(2, 1), P.anda(1, function(n) return longe_daqui(n, 1, 40) end, 1, 2, 34) }
    end }

SIT.gaivota = { descanso = 1300, peso = function() return if X.praia and hora(9, 19) and K.tem("gaivota") then 1.3 else 0 end,
    lugar = function(n) return nasce(n, areia(20, 48), { { um({ "pm", "pf" }), 0, 0 }, { "gaivota", 1.4, 1.2 } }) end,
    passos = function() return { P.cen(1, "stand_eat_handheldfood", 30), P.espera(6, 12), P.cena("gaivota", { 1, 2 }), P.diz(1, { "Ei! Meu sanduíche!", "Bicho ladrão! Era meu almoço!" }, { "Hey! My sandwich!", "You thief! That was my lunch!" }), P.fala(1, "xinga"), P.faz(function(n) local g = n.g[2]; if g then g.fora = true; nat("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", g.h, false); nat("TASK::TASK_FLY_AWAY", "h,h->", g.h, n.g[1] and n.g[1].h or eu.jog); B.soltar(g.h) end end), P.cen(1, "stand_stressed", 9), P.espera(5, 8) } end }

SIT.bebado = { descanso = 1400, peso = function() return if hora(22.5, 5) then (if perto_do_bar() then 2 else 0.7) else 0 end,
    lugar = function(n) return nasce(n, perto_do("bar", 95, 8) or calcada(22, 50), { { "nm", 0, 0 }, { um({ "nf", "nm" }), 0.9, -0.6 } }) end,
    passos = function() return { P.humor(1, "drunk"), P.diz(1, { "Eu tô ótimo! Tô óti...", "Só mais uma, eu pago!" }, { "I'm fine! I'm fi...", "One more round, it's on me!" }), P.cen(1, "stand_drink_drunk", 14), P.espera(6, 10), P.cena("vomita", { 1 }, { P.cen(1, "kneel_vomit_drunk", 20), P.espera(14, 18) }), P.junta(2, 1, 0.9), P.diz(2, { "Eu falei pra comer antes de beber.", "Chega por hoje. Vou chamar um carro." }, { "I told you to eat before drinking.", "That's enough. I'm calling a ride." }),
        P.cen(1, { "stand_exhausted", "sit_ground_exhausted" }, 30), P.cen(2, "stand_cellphone", 25), P.espera(14, 22), P.cena({ "braco", "tapinha" }, { 2, 1 }), P.anda({ 2, 1 }, function(n, k) if k == 1 then n.vx, n.vy, n.vz = longe_daqui(n, 2, 40) end; if not n.vx then return nil end; return n.vx + k * 0.8, n.vy, n.vz end, 1, 2.6, 40), P.humor(1, nil) } end }

SIT.cigarro = { descanso = 700, peso = function() return if hora(10, 3) then 0.7 else 0 end,
    lugar = function(n) return pares(n, 2, 6, 32, 16) or nasce(n, calcada(22, 50), { { um({ "jm", "am" }), 0, 0 }, { HM(), 0, 7, pi, true } }) end,
    passos = function() return { P.junta(1, 2, 0.95), P.fala(1, "oi", 2), P.diz(1, { "Tem fogo aí?", "Me arruma um cigarro?" }, { "Got a light?", "Can I bum a smoke?" }), P.espera(1.4), P.cena("fogo", { 1, 2 }, { P.cen({ 1, 2 }, "stand_smoke", 20), P.espera(4) }), P.fala(1, "obrigado", 2), P.solta(2), P.cen(1, "stand_smoke", 60), P.espera(20, 40) } end }

SIT.pisou = { descanso = 1500, peso = function() return if hora(7, 22) then 0.6 else 0 end,
    lugar = function(n) return pares(n, 1, 7, 26, 0) end,
    passos = function() return { P.cena("coco", { 1 }, {}), P.diz(1, { "Ah, não acredito! Tênis novo!", "Quem não recolhe isso?!" }, { "Oh, come on! These are new!", "Who doesn't pick this up?!" }), P.fala(1, "xinga"), P.espera(1) } end }

SIT.poste = { descanso = 1600, peso = function() return if hora(8, 23) then 0.6 else 0 end, procura = { raio = 42, "prop_am_utilitypole_01a", "prop_am_utilitypole_01b", "prop_am_utilitypole_02a", "prop_am_utilitypole_02b", "prop_am_utilitypole_03a", "prop_am_parking_meter_01a", "prop_am_mailbox_01a" },
    lugar = function(n)
        for _, a in ipairs(n.achados) do
            if abs(a.z - eu.z) < 4 and a.d > 6 then
                local g = da_rua(1, a.x, a.y, a.z, 3, 20, 0)
                if g then adotar(n, 1, g[1]); n.maq = a; return { x = a.x, y = a.y, z = g[1].z, r = 0 } end
            end
        end
        return nil
    end,
    passos = function() return { P.cen(1, "stand_cellphone", 20), P.espera(2, 4), P.anda(1, function(n) -- vem vindo e para a dois metros do poste, sem olhar
            local x, y, z = B.onde(n.g[1].h)
            local d = max(0.5, dist(x or 0, y, n.maq.x, n.maq.y))
            return n.maq.x + ((x or 0) - n.maq.x) / d * 1.9, n.maq.y + (y - n.maq.y) / d * 1.9, z
        end, 1, 0.7, 18), P.vira(1, function(n) return n.maq.x, n.maq.y, n.z end, 500), P.espera(0.5), P.cena("esbarra", { 1 }, {}), P.diz(1, { "Ai! Quem botou esse poste aqui?", "Ninguém viu, né?" }, { "Ouch! Who put that there?", "Nobody saw that, right?" }), P.espera(1) } end }

SIT.assinatura = { descanso = 1700, peso = function() return if hora(9, 18) and not X.praia then 0.6 else 0 end,
    lugar = function(n) return nasce(n, perto_do("mercado", 100, 9) or perto_do("praca", 140, 10) or calcada(24, 55), { { um({ "om", "of" }), 0, 0 }, { um({ "of", "om" }), 1.8, 0.5 } }) end,
    passos = function() return { P.cen({ 1, 2 }, { "stand_clipboard_inventory", "stand_wait" }, 60), P.mais(function(n)
        n.vez = (n.vez or 0) + 1
        if n.vez > 5 then return nil end
        return { P.espera(7, 15), P.diz(1, { "Tem um minuto pelos peixes-boi?", "Assina aqui? É rapidinho!" }, { "Got a minute for the manatees?", "Would you sign here? It's quick!" }), P.chama(3, 3, 14), P.mais(function(m)
            if not m.g[3] then return nil end
            return if rand() < 0.6 then { P.junta(3, 1, 1.0), P.cena("contrato", { 1, 3 }, { P.cen(3, "stand_write_notebook", 9), P.espera(8) }), P.fala(1, "obrigado", 3), P.solta(3), P.cen(1, "stand_clipboard_inventory", 60) } else { P.diz(3, { "Tô com pressa, desculpa!", "Hoje não, obrigado." }, { "Sorry, I'm in a hurry!", "Not today, thanks." }), P.solta(3) }
        end), P.mais(function(m) m.passos[m.i + 1] = m.repete; return nil end), P.faz(function() end) }
    end) } end,
    ao_comecar = function(n) n.repete = n.passos[#n.passos] end }

-- furto de bolsa: se voce derrubar o ladrao, a bolsa cai e a dona vem buscar
SIT.furto = { grande = true, aceita_queda = 2, descanso = 2700, peso = function() return if hora(11, 1) then (if hora(18, 1) then 0.7 else 0.35) * (1 + max(0, eco("desemprego", 3) - 3) * 0.2) else 0 end,
    lugar = function(n) return nasce(n, calcada(30, 56), { { um({ "tf", "af", "if" }), 0, 0 }, { "rm", 0, -11, nil, true } }) end,
    jornal = { "Furto de bolsa em plena rua", "Purse snatched on the street", "O ladrão fugiu a pé. A polícia pede atenção redobrada a quem passeia distraído.", "The thief fled on foot. Police ask people to stay alert." },
    passos = function() return { P.segura(1, "prop_am_shopping_bag_03a"), P.cen(1, { "stand_cellphone", "stand_browse_window" }, 30), P.espera(3, 6), P.junta(2, 1, 0.75, 2, 12), P.faz(function(n)
            local a, b = n.g[1], n.g[2]
            if not a or not b then return end
            local o = a.coisa
            if o then -- a bolsa passa de uma mao para a outra
                C.sacolas[a.h] = nil; a.coisa = nil; b.coisa = o; n.bolsa = o
                C.sacola(b.h, o, function(caiu) b.coisa = nil; if caiu then n.caiu = true; deixar(o, 90) elseif B.existe(o) then B.apagar(o) end end)
                if C.sacolas[b.h] then C.sacolas[b.h].firme = true end -- ele corre agarrado nela: so cai se ele levar um tombo
            end
            B.falar(a.h, "xinga", b.h)
            nat("TASK::TASK_FLEE_PED", "h,h,i32,u64->", b.h, a.h, 4, "0x0")
            b.foge = true
        end), P.diz(1, { "Minha bolsa! Pega ladrão!", "Socorro! Ele levou minha bolsa!" }, { "My purse! Stop, thief!", "Help! He took my purse!" }, 60), P.faz(function(n) local a, b = n.g[1], n.g[2]; if a and b then local x, y, z = B.onde(b.h); if x then B.ir(a.h, x, y, z, 2) end end end), P.plateia(2, { "stand_cellphone_camera", "stand_wait" }),
        P.ate(function(n) -- o ladrao corre; voce tem uns 25 segundos
            local b = n.g[2]
            if not b or not B.existe(b.h) then return true end
            if n.caiu then return true end
            if sim("PED::IS_PED_RAGDOLL", b.h) or sim("ENTITY::IS_ENTITY_DEAD", b.h) then C.largar_sacola(b.h); n.caiu = true; return true end
            local x, y = B.onde(b.h)
            return not x or dist(x, y, n.x, n.y) > 95
        end, 27), P.mais(function(n)
            if n.caiu and n.bolsa and B.existe(n.bolsa) then
                return { P.faz(function(m) local b = m.g[2]; if b then b.fora = true; B.soltar(b.h) end end), P.anda(1, function(m) return B.onde(m.bolsa) end, 2, 1.1, 24), P.cen(1, "kneel_inspect_ground", 3), P.espera(1.6), P.faz(function(m)
                    local a, o = m.g[1], m.bolsa
                    if not a or not B.existe(o) then return end
                    for i = #restos, 1, -1 do if restos[i].h == o then table.remove(restos, i) end end
                    B.parar(a.h)
                    C.sacola(a.h, o, function(caiu) if caiu then deixar(o, 40) elseif B.existe(o) then B.apagar(o) end end)
                    m.salvou = true
                end), P.vira(1, function() return eu.x, eu.y, eu.z end, 900), P.fala(1, "obrigado"), P.diz(1, { "Muito obrigada! Você salvou meu dia!", "Nem sei como agradecer!" }, { "Thank you so much! You saved my day!", "I don't know how to thank you!" }, 40), P.espera(3) }
            end
            return { P.solta(2), P.cen(1, "stand_exhausted", 10), P.espera(6, 9), P.cen(1, "stand_cellphone", 30), P.diz(1, { "Alô? Acabaram de roubar minha bolsa..." }, { "Hello? Someone just stole my purse..." }, 25), P.chama(3, 3, 16), P.junta(3, 1, 1.1), P.diz(3, { "Você tá bem? Viu o rosto dele?" }, { "Are you okay? Did you see his face?" }), P.conversa({ 1, 3 }, 8, 14) }
        end) } end }

SIT.grafite = { descanso = 2000, peso = function() return if hora(22.5, 4.5) then 0.8 else 0 end,
    lugar = function(n)
        for _ = 1, 6 do
            local l = calcada(24, 58)
            if l and encostado(l, 0.55, 8) then
                l.r += pi -- de frente para a parede
                if vaga(l, 1.8, -1.6) then return nasce(n, l, { { "rm", 0, 0 }, { "rm", 1.8, -1.6, pi } }) end
            end
        end
        return nil
    end,
    passos = function()
        local l = { P.cen(2, { "stand_smoke", "stand_wait" }, 90) }
        for _ = 1, 5 do
            table.insert(l, P.vira(1, function(n) return n.x - sin(n.r) * 3, n.y + cos(n.r) * 3, n.z end, 500)); table.insert(l, P.espera(0.6)); table.insert(l, P.cena("picha", { 1 }, { P.cen(1, "stand_clean_window", 9), P.espera(8) }))
            table.insert(l, P.mais(function(n) -- voce chegou perto: correm
                if dist(eu.x, eu.y, n.x, n.y) > 9 then return nil end
                return { P.diz(2, { "Sujou! Corre!", "Vaza, vaza!" }, { "Someone's coming! Run!", "Go, go, go!" }), P.faz(function(m) for i = 1, 2 do local w = m.g[i]; if w then w.fora = true; nat("TASK::TASK_FLEE_PED", "h,h,i32,u64->", w.h, eu.jog, 4, "0x0"); B.soltar(w.h) end end; terminar(m, "fim") end) }
            end))
        end
        return l
    end }

SIT.suspeito = { descanso = 2000, peso = function() return if hora(21.5, 5) then 0.8 else 0 end,
    lugar = function(n) -- so onde ha carro estacionado
        local l = calcada(24, 58)
        if not l or not carro_parado(l.x, l.y, l.z, 30, {}) then return nil end
        return nasce(n, l, { { "rm", 0, 0 } })
    end,
    passos = function() return { P.mais(function(n) -- olha para dentro dos carros parados, um por um
        n.vez, n.vistos = (n.vez or 0) + 1, n.vistos or {}
        local x, y, z = B.onde(n.g[1].h)
        local h = if n.vez <= 6 and x then carro_parado(x, y, z, 32, n.vistos) else nil
        if not h then return nil end
        n.carros = {}
        n.alvo = { h = h, modelo = B.modelo(h) }
        return { P.anda(1, function(m) if not B.existe(m.alvo.h) then return nil end; return do_carro(m.alvo, tam(m.alvo).x0 - 0.5, 0.2) end, 1, 0.9, 20), P.vira(1, function(m) return B.onde(m.alvo.h) end, 600), P.espera(0.7), P.cen(1, "stand_inspect", 8), P.espera(3, 6), P.mais(function(m)
            local px, py = B.onde(m.g[1].h)
            if px and dist(px, py, eu.x, eu.y) < 8 then
                return { P.vira(1, function() return eu.x, eu.y, eu.z end, 500), P.diz(1, { "Que foi? Só tô procurando meu carro.", "Tá olhando o quê?" }, { "What? Just looking for my car.", "What are you looking at?" }), P.espera(1), P.faz(function(q) local w = q.g[1]; if w then w.fora = true; nat("TASK::TASK_FLEE_PED", "h,h,i32,u64->", w.h, eu.jog, 4, "0x0"); B.soltar(w.h) end; terminar(q, "fim") end) }
            end
            return nil
        end), P.mais(function(m) m.passos[m.i + 1] = m.repete; return nil end), P.faz(function() end) }
    end) } end,
    ao_comecar = function(n) n.repete = n.passos[#n.passos] end }

SIT.telefonema = { descanso = 700, peso = function() return if hora(7, 24) then 0.8 else 0 end,
    lugar = function(n) return pares(n, 1, 6, 28, 0) or nasce(n, calcada(20, 48), { { um({ "cm", "cf", "am", "af" }), 0, 0 } }) end,
    passos = function(n) return { P.humor(1, um({ "agitated", "excited" })), P.segura(1, "prop_am_cell_phone_01a", 0.05), P.fala(1, "oi"), P.diz(1, { "Não, não foi isso que a gente combinou!", "Sério? Eu passei? EU PASSEI!", "Amor, eu já tô chegando, cinco minutos." }, { "No, that's not what we agreed on!", "Really? I got it? I GOT IT!", "Honey, I'm almost there, five minutes." }),
        P.cena({ "telefone_m", "telefone_f" }, { 1 }, { P.cen(1, "stand_cellphone", 40), P.espera(20, 34) }), P.fala(1, "tchau"), P.humor(1, nil), P.faz(function(m) local w = m.g[1]; if w and w.coisa then local o = w.coisa; C.sacolas[w.h] = nil; w.coisa = nil; B.apagar(o) end end) } end }

SIT.negocios = { descanso = 1500, peso = function() return if hora(8.5, 18) and not X.fds and not X.praia then 0.6 else 0 end,
    lugar = function(n) return nasce(n, calcada(24, 56), { { "cm", 0, 0 }, { um({ "cf", "cm" }), 0, 1.4, pi } }) end,
    passos = function() return { P.fala(1, "oi", 2), P.conversa({ 1, 2 }, 9, 18), P.diz(1, { "É só assinar aqui e aqui.", "O dono baixou o preço por causa dos juros." }, { "Just sign here and here.", "The owner lowered the price because of the rates." }), P.cena("contrato", { 1, 2 }, { P.cen(1, "stand_clipboard_inventory", 10), P.cen(2, "stand_write_notebook", 10), P.espera(9) }), P.diz(2, { "Negócio fechado!" }, { "It's a deal!" }), P.cena("aperto", { 1, 2 }), P.fala(1, "tchau", 2) } end }

-- passos que so alguns usam
function P.ate(f: (any) -> boolean, teto: number): any return function(n: any) return function(): boolean return f(n) end, teto end end
function P.usa(i: number, seg: number): any -- usa a maquina do mapa: o proprio jogo poe a pessoa no lugar certo
    return function(n: any)
        local w = pes(n, i)
        if not w or not n.maq then return 0 end
        nat("TASK::TASK_USE_NEAREST_SCENARIO_TO_COORD", "h,v3,f32,i32,b,b,b,b->", w.h, n.maq.x, n.maq.y, n.maq.z, 2.5, floor((seg + 6) * 1000), false, false, false, false)
        local chegou = nil
        return function(): boolean
            if not chegou then
                local ok, u = nat("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", w.h, false)
                local x, y = B.onde(w.h)
                if ok and u == true and x and dist(x, y, n.maq.x, n.maq.y) < 2.6 then chegou = B.agora end
            end
            return chegou ~= nil and B.agora - chegou > seg
        end, seg + 22
    end
end
function P.segue(i: number, j: number): any -- o cachorro vai do lado do dono
    return function(n: any)
        local w, l = pes(n, i), pes(n, j)
        if w and l then nat("TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY", "h,h,v3,f32,i32,f32,b,b,b,b,b->", w.h, l.h, 0.8, 0.3, 0, 1.2, -1, 0.6, true, false, false, false, false) end
        return 0
    end
end

-- ------------------------------------------------------------------ montar: nasce um por vez, sempre longe da vista
local function de_novo(n: any, x: number, y: number, z: number): boolean -- nao nasceu porque voce virou para ca na mesma hora: tenta outra vez daqui a pouco
    if (n.esperas or 0) > 400 or not B.olhando(x, y, z) then return false end
    n.k -= 1
    n.esperas = (n.esperas or 0) + 40
    return true
end
local function montar(n: any)
    if B.criando() > 0 then return end
    if B.agora - n.t0 > 45 then terminar(n, "demorou para montar"); return end
    n.k += 1
    local q = n.fazer[n.k]
    if not q then
        for i in ipairs(n.quem) do if not n.g[i] or not n.g[i].h then terminar(n, "faltou gente"); return end end
        if #n.carros < #(n.veic or {}) then terminar(n, "faltou carro"); return end
        n.fase, n.t1 = "rodando", B.agora
        n.passos = n.d.passos(n)
        if n.d.ao_comecar then n.d.ao_comecar(n) end
        log(string.format("%s: comecou, a %.0f m de voce", n.nome, dist(n.x, n.y, eu.x, eu.y)))
        local j = n.jornal or n.d.jornal
        pcall(vise.events.emit, "leonida:situacao", { tipo = n.nome, x = n.x, y = n.y, fase = "comeco", bairro = B.E.bairro or "", pt = j and j[1], en = j and j[2], corpo_pt = j and j[3], corpo_en = j and j[4] })
        return
    end
    local x, y, z, r = n.x, n.y, n.z, n.r + (q[4] or 0)
    if q.x then x, y, z, r = q.x, q.y, q.z, q.r
    elseif not q.banco then
        x, y = n.x + cos(n.r) * (q[2] or 0) - sin(n.r) * (q[3] or 0), n.y + sin(n.r) * (q[2] or 0) + cos(n.r) * (q[3] or 0)
        if q[5] then local px, py, pz = B.calcada(x, y, n.z, 9); if px then x, y, z = px, py, pz end end
        z = B.chao(x, y, z + 1.6) or z
    end
    if not q.banco and not escondido(x, y, z) then -- voce virou para ca: espera
        n.k -= 1
        n.esperas = (n.esperas or 0) + 1
        if n.esperas > 400 then terminar(n, "voce estava olhando") end
        return
    end
    if q.que == "ped" then
        local m = um(MOD[q[1]] or { q[1] })
        local c = if q.banco then n.carros[1] else nil
        if q.banco and not c then terminar(n, "faltou carro"); return end
        if c then x, y, z = do_carro(c, 2.6, 0) end
        B.pessoa(m, x, y, z + (if c then 0.4 else 0), r, function(h)
            if not h then if n.fase == "criando" and s == n and not (c == nil and de_novo(n, x, y, z)) then terminar(n, "o jogo nao criou a pessoa") end; return end
            if s ~= n or n.fase ~= "criando" then B.apagar(h); return end
            n.g[q.i] = { h = h, sexo = if BICHO[q[1]] then "c" elseif string.find(m, "a_f_", 1, true) then "f" else "m", bicho = BICHO[q[1]] }
            if q[1] == "iguana" or q[1] == "gaivota" then nat("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true) end -- mansa: nao corre da propria dona; gaivota de praia nao tem medo de quem esta comendo (fugia antes do roubo; visto em 27/12/2026)
            if c then nat("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", h, c.h, q.banco); c.motorista = q.i
            elseif not BICHO[q[1]] then B.cenario(h, "stand_wait", 60) end
        end, c ~= nil, c == nil)
    elseif q.que == "carro" then
        B.carro(q[1], x, y, z, r, function(h)
            if not h then if n.fase == "criando" and s == n and not de_novo(n, x, y, z) then terminar(n, "o jogo nao criou o carro") end; return end
            if s ~= n or n.fase ~= "criando" then B.apagar(h); return end
            table.insert(n.carros, { h = h, modelo = q[1] })
        end, true)
    else
        B.objeto(q[1], x, y, z + (q.sobre or 0.05), function(h)
            if not h then return end
            if s ~= n or n.fase ~= "criando" then B.apagar(h); return end
            nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, r)
            if not q.sobre then nat("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", h, false, false) end
            nat("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
            table.insert(n.obj, h)
        end, true)
    end
end
local quando: { [string]: number } = {}
local prox, prox_grande = 22.0, 60.0
-- vira a cena ate todo mundo caber: fora da rua, no mesmo piso (nada de subir em mureta) e sem parede, planta ou carro no meio
local function caber(n: any, l: any): number?
    local g0, raio = B.chao(l.x, l.y, l.z + 1) or l.z, 1.4
    for _, q in ipairs(n.quem or {}) do if not q.x and not q.banco and q[5] ~= true then raio = max(raio, min(3, math.sqrt((q[2] or 0) ^ 2 + (q[3] or 0) ^ 2) + 0.4)) end end
    for _ = 1, 5 do -- da um espaco em volta: a cena se afasta da mureta, da lixeira e do vaso
        local sx, sy = 0, 0
        for k = 0, 7 do
            local dx, dy = cos(k * pi / 4) * raio, sin(k * pi / 4) * raio
            if not B.livre(l.x, l.y, g0 + 0.6, l.x + dx, l.y + dy, g0 + 0.6) then sx -= dx; sy -= dy end
        end
        local d = math.sqrt(sx * sx + sy * sy)
        if d < 0.05 then break end
        local x, y = l.x + sx / d * 0.7, l.y + sy / d * 0.7
        local g = B.chao(x, y, g0 + 1)
        if not g or abs(g - g0) > 0.3 or R.na_pista(x, y, g) then break end
        l.x, l.y, l.z, g0 = x, y, g, g
    end
    for k = 0, 7 do
        local r, bom = l.r + k * pi / 4, true
        for _, lista in ipairs({ n.quem or {}, n.coisas or {} }) do
            for _, q in ipairs(lista) do
                local a, b = q[2] or 0, q[3] or 0
                if bom and not q.x and not q.banco and q[5] ~= true then
                    local x, y, d = l.x + cos(r) * a - sin(r) * b, l.y + sin(r) * a + cos(r) * b, math.sqrt(a * a + b * b)
                    if R.na_pista(x, y, g0) then bom = false
                    elseif d > 0.3 then
                        local g = B.chao(x, y, g0 + 1.6)
                        bom = g ~= nil and abs(g - g0) < 0.2 + d * 0.06 and B.livre(l.x, l.y, g0 + 0.7, x, y, (g or g0) + 0.7)
                    end
                    if bom then bom = B.livre(x - 0.35, y - 0.1, g0 + 0.6, x + 0.35, y + 0.1, g0 + 0.6) and B.livre(x + 0.1, y - 0.35, g0 + 0.6, x - 0.1, y + 0.35, g0 + 0.6) end -- nem dentro de lixeira, banco ou vaso
                end
            end
        end
        if bom then return r end
    end
    return nil
end
local function preparar(n: any): boolean -- escolhe o lugar e a lista do que precisa nascer
    local l = nil
    for _ = 1, 2 do
        l = n.d.lugar(n)
        if not l then return false end
        if l.livre == nil or l.livre ~= l.r then break end
        local r = caber(n, l)
        if r then l.r = r; break end
        l = nil
    end
    if not l then return false end
    n.x, n.y, n.z, n.r = l.x, l.y, l.z, l.r or 0
    n.quem = n.quem or {}
    for _, c in ipairs(n.veic or {}) do c.que = "carro"; table.insert(n.fazer, c) end
    for _, o in ipairs(n.coisas or {}) do o.que = "objeto"; if seguro.pode("objetos") then table.insert(n.fazer, o) end end
    for i, p in ipairs(n.quem) do p.que, p.i = "ped", i; table.insert(n.fazer, p) end
    n.fase, n.t0 = "criando", B.agora
    return true
end
local function comecar(nome: string): boolean
    local d = SIT[nome]
    if s or not d or not seguro.pode("situacao") then return false end
    local n: any = { nome = nome, d = d, g = {}, obj = {}, carros = {}, publico = {}, fazer = {}, k = 0, i = 0, ate = 0, ver = 0, olho = 0, achados = {}, fase = "procurando", t0 = B.agora, x = eu.x, y = eu.y, z = eu.z, r = 0 }
    if d.procura then
        if B.procurando() then return false end
        local ok = B.procurar(d.procura, eu.x, eu.y, eu.z, d.procura.raio, function(l)
            if s ~= n or n.fase ~= "procurando" then return end
            n.achados = l
            if #l == 0 or not preparar(n) then s = nil; prox = B.agora + 5; quando[nome] = B.agora - (d.descanso or 600) + 80 end -- nada por aqui: tenta de novo mais tarde
        end)
        if ok then s = n end
        return ok
    end
    if not preparar(n) then return false end
    s = n
    return true
end

-- ------------------------------------------------------------------ andamento
local function perigo(n: any): string?
    local E = B.E
    if E.missao == true then return "missao" end
    local d = dist(eu.x, eu.y, n.x, n.y)
    if B.agora - eu.tiro < 1.5 and d < 80 then return "susto" end
    if eu.procurado > 0 and d < 60 then return "susto" end
    if (E.tornado or 1e6) < 6000 or (E.furacao or "") == "landfall" then return "tempo ruim" end
    if (tonumber(E.chuva) or 0) > 0.45 and not n.carros[1] then return "chuva" end
    if d > (n.d.longe or 170) then return "voce saiu dali" end
    if n.fase == "rodando" and B.agora - n.t1 > 420 then return "passou da hora" end
    -- uma pessoa por vez
    n.olho += 1
    local w = n.g[(n.olho - 1) % 6 + 1]
    if w and w.h and not w.fora then
        if not B.existe(w.h) then return if n.d.aceita_queda == (n.olho - 1) % 6 + 1 then nil else "alguem sumiu" end -- o jogo tirou: acaba com calma
        if sim("ENTITY::IS_ENTITY_DEAD", w.h) then return if n.d.aceita_queda == (n.olho - 1) % 6 + 1 then nil else "alguem caiu" end
        if not w.foge and sim("PED::IS_PED_FLEEING", w.h) then return "susto" end
        if not w.foge and not n.cena and sim("PED::IS_PED_RAGDOLL", w.h) then w.caido = (w.caido or 0) + 1; if w.caido > 2 then return "alguem caiu" end else w.caido = 0 end
    end
    return nil
end
local function avancar(n: any)
    for _ = 1, 8 do
        if n.cond then
            if B.agora < n.olhar then return end
            n.olhar = B.agora + 0.12
            if not n.cond() and B.agora < n.limite then return end
            n.cond = nil
            if n.fase ~= "rodando" then return end
        elseif B.agora < n.ate then return end
        n.i += 1
        local p = n.passos[n.i]
        if not p then terminar(n, "fim"); return end
        local r, teto = p(n)
        if n.fase ~= "rodando" then return end
        if type(r) == "function" then n.cond, n.limite, n.olhar = r, B.agora + (teto or 30), B.agora + 0.05
        elseif type(r) == "number" and r > 0 then n.ate = B.agora + r end
    end
end
local function cuidar()
    local n = s
    if n.fase == "procurando" then if B.agora - n.t0 > 12 then s = nil end; return end
    if n.fase == "saindo" then
        if B.agora >= n.sai_em then
            dispersar(n)
            s = nil
            local h = tonumber(B.E.hf) or 12
            prox = B.agora + (CFG.pausa[1] + rand() * (CFG.pausa[2] - CFG.pausa[1])) * (if h > 1 and h < 6 then 1.9 else 1) * (if n.rodou then 1 else 0.3)
        end
        return
    end
    if B.agora >= n.ver then
        n.ver = B.agora + 0.2
        local motivo = perigo(n)
        if motivo then terminar(n, motivo); return end
        for _, p in ipairs(n.publico) do if p.em and B.agora > p.em and B.existe(p.h) then p.em = nil; B.cenario(p.h, p.gesto, 45); break end end
    end
    if n.fase == "criando" then montar(n) else avancar(n) end
end
local function pode(): boolean
    return B.E.num ~= nil and not X.ocupado and Q.calmo(40) and (tonumber(B.E.chuva) or 0) < 0.3 and B.S.lugar ~= "fechado" and B.E.em_casa ~= true and (tonumber(B.E.sens) or 25) > 6
end
local function sortear()
    if not CFG.ligadas or s or B.agora < prox or B.criando() > 0 or B.procurando() then return end
    prox = B.agora + 5
    if not pode() or (eu.v > 9 and not eu.carro) then return end
    local total, l = 0, {}
    for nome, d in pairs(SIT) do
        if B.agora - (quando[nome] or -1e9) > (d.descanso or 600) and (not d.grande or B.agora > prox_grande) and (not eu.carro or d.de_carro) then
            local p = d.peso() * (if B.E.no_mato == true then 0.15 else 1)
            if p > 0 then total += p; table.insert(l, { nome, total }) end
        end
    end
    if total <= 0 then return end
    local k = rand() * total
    for _, q in ipairs(l) do
        if k <= q[2] then
            if comecar(q[1]) then
                quando[q[1]] = B.agora
                if SIT[q[1]].grande then prox_grande = B.agora + CFG.grande end
            end
            return
        end
    end
end

-- ------------------------------------------------------------------ quadro a quadro
local prox_devagar = 0.0
vise.on_tick(function()
    if not B.quadro() then return end
    seguro.passo()
    B.parte("carga", C.cuidar)
    B.parte("cenas", K.cuidar)
    B.parte("transito", R.desatolar) -- quem ficou parado na rua sem motivo segue viagem, ou contorna quem nao anda (e os carros das cenas ficam no freio)
    if s then B.parte("situacao", cuidar) end
    if B.agora < prox_devagar then return end
    prox_devagar = B.agora + 0.5
    B.parte("mundo", ver_mundo)
    if #restos > 0 then B.parte("restos", cuidar_restos) end
    for h, t in pairs(usados) do if B.agora - t > 300 then usados[h] = nil end end
    B.parte("sorteio", sortear)
end)
pcall(vise.exports.provide, "leonida.situacoes", function() return { tipo = if s and s.fase == "rodando" then s.nome else "", x = if s then s.x else 0, y = if s then s.y else 0 } end)
vise.on_unload(function()
    s = nil
    pcall(vise.exports.revoke, "leonida.situacoes")
    K.limpar()
    Q.limpar()
    B.encerrar()
    seguro.encerrar()
end)
do
    local n = 0
    for _ in pairs(SIT) do n += 1 end
    log("carregado: " .. n .. " situacoes")
end
pcall(function()
    (vise :: any).__bancada.situacoes = { B = B, C = C, K = K, CFG = CFG, SIT = SIT, X = X, restos = restos, agora = function() return s end, comecar = comecar, mundo = function() X.prox = 0; ver_mundo() end,
        sorteio = function(v: boolean) prox = if v then 0 else 1e12 end, quando = quando }
end)
