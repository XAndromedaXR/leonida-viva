-- Leonida Viva: quem limpa depois (24/12/2026). Script proprio.
-- Depois de um tornado, de um furacao ou de um acidente (carro destruido, explosao, gente ferida),
-- quando a policia e o socorro ja sairam e tudo esta calmo, chega uma equipe de verdade:
--  * o caminhao vem dirigindo pela rua, para perto, liga as luzes e a equipe desce;
--  * poe cones, recolhe os destrocos um por um, varre, sopra as folhas e lava as manchas do asfalto;
--  * depois de tornado vem tambem a vistoria: um anota na prancheta, outro fotografa os estragos;
--  * carro destruido vai embora puxado pelo guincho;
--  * no fim recolhem os cones, sobem no caminhao e vao embora dirigindo.
-- Se houver tiro por perto a equipe foge e volta outra hora. Nunca trabalha durante missao, com voce
-- procurado pela policia ou com tempestade forte em cima. So apaga o que este script criou.

local CFG = {
    depois_de_tornado = true,
    depois_de_furacao = true,   -- ruas com galhos e lixo por um dia, e equipes limpando
    depois_de_acidente = true,
    guincho = true,             -- leva embora o carro destruido
    calma = 40,                 -- segundos reais sem tiro nem perseguicao antes de a equipe sair
    descanso = 150,             -- segundos reais entre uma equipe e outra
}

local B = require("leonida_base")("Limpeza")
local seguro = require("leonida_seguro")("limpeza", function() return B.agora end, B.log)
local Q = require("leonida_equipe")(B, seguro)
local nat, sim, eu, dist, clamp, log = B.nat, B.sim, B.eu, B.dist, B.clamp, B.log
local rand, min, max = math.random, math.min, math.max
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local um = Q.um

local ROUPA: { [string]: { string } } = {
    limpeza = { "s_m_x_aa_sanitationworker_00", "s_f_x_aa_sanitationworker_00", "s_m_x_aa_municipalworker_00", "s_m_x_aa_landscaperlow_00", "s_m_x_aa_industrialcleaner_00" },
    vistoria = { "s_m_x_aa_constructionsupervisor_00", "s_m_x_aa_municipalworkerservice_00" },
    foto = { "s_m_x_aa_photographer_00", "s_m_x_aa_municipalworkerservice_00" },
    guincho = { "s_m_x_aa_genmechanic_00" },
}
-- quem vem em cada tipo de servico. Na batida o guincho passa do carro destruido e para com a traseira virada para ele;
-- o caminhao da limpeza fica atras, protegendo com os cones
local DUPLA = { "limpeza", "limpeza" }
local COMBOIO: { [string]: () -> any } = {
    tornado = function() return { Q.viatura("entulho", DUPLA), Q.viatura("vistoria", { "vistoria", "foto" }) } end,
    furacao = function() return { Q.viatura("entulho", DUPLA), Q.viatura("vistoria", { "vistoria", "foto" }) } end,
    batida = function() return { Q.viatura("guincho", { "guincho" }), Q.viatura("obra", DUPLA, { folga = 13 }) } end,
    acidente = function() return { Q.viatura("obra", DUPLA) } end,
}

-- ------------------------------------------------------------------ ocorrencias: onde ha o que limpar
local ocorrencias: { any } = {}
local prox_obra, prox_olhar = 0.0, 0.0
local vistos: { [string]: number } = {} -- carros destruidos ja atendidos
local function abrir_ocorrencia(tipo: string, x: number, y: number, z: number, espera: number): any
    for _, o in ipairs(ocorrencias) do
        if o.tipo == tipo and dist(o.x, o.y, x, y) < 45 then o.visto = B.agora; return o end
    end
    local o = { tipo = tipo, x = x, y = y, z = z, desde = B.agora, espera = espera, visto = B.agora, carros = {}, corpos = 0, prox = 0 }
    table.insert(ocorrencias, o)
    while #ocorrencias > 6 do table.remove(ocorrencias, 1) end
    return o
end
vise.events.on("leonida:estrago", function(m)
    if type(m) ~= "table" or type(m.x) ~= "number" then return end
    if m.tipo == "tornado" and CFG.depois_de_tornado and (m.sobras or 0) > 0 then abrir_ocorrencia("tornado", m.x, m.y, m.z or 0, 55)
    elseif m.tipo == "furacao" and CFG.depois_de_furacao then B.sujeira_ate = B.agora + 24 * B.seg_hora() end -- galhos nas calcadas por um dia do jogo
end)

local inteiros: { [string]: number } = {} -- carros que ja foram vistos andando ou inteiros
local function destruido(h: string): boolean
    if sim("ENTITY::IS_ENTITY_DEAD", h) then return true end
    local ok, anda = nat("VEHICLE::IS_VEHICLE_DRIVEABLE", "h,b,b->b", h, false, false)
    if ok and anda == true then inteiros[h] = B.agora end
    return ok and anda == false and inteiros[h] ~= nil -- sucata de enfeite do jogo nao conta
end
-- olha em volta: carros destruidos e gente caida viram ocorrencia
local ronda = Q.ronda("carro", 95)
local function olhar_acidentes()
    if not CFG.depois_de_acidente or B.E.missao == true then return end
    local ob = Q.obra -- a equipe que ja esta neste acidente cuida dele inteiro: nao chama outra para o mesmo lugar
    local function ja_cuidam(x: number, y: number): boolean return ob ~= nil and (ob.tipo == "batida" or ob.tipo == "acidente") and dist(x, y, ob.x, ob.y) < 40 end
    local okl, meu_ultimo = nat("VEHICLE::GET_LAST_DRIVEN_VEHICLE", "->h")
    for _, h in ipairs(ronda(3)) do
        if not B.meus[h] and h ~= eu.carro and not (okl and h == meu_ultimo) and (vistos[h] or 0) < B.agora and destruido(h) and B.vel(h) < 0.6
            and not sim("ENTITY::IS_ENTITY_A_MISSION_ENTITY", h) and not sim("ENTITY::IS_ENTITY_ATTACHED", h) then
            local x, y, z = B.onde(h)
            if x and not ja_cuidam(x, y) and not B.agua(x, y, z) then
                local o = abrir_ocorrencia("acidente", x, y, z, CFG.calma + 15)
                if not table.find(o.carros, h) and #o.carros < 3 then table.insert(o.carros, h) end
            end
        end
    end
    local corpos: { [any]: number } = {}
    for _, h in ipairs(B.listar("gente", eu.x, eu.y, eu.z, 55, 32)) do
        if h ~= eu.jog and sim("ENTITY::IS_ENTITY_DEAD", h) and sim("PED::IS_PED_HUMAN", h) then
            local x, y, z = B.onde(h)
            if x and not ja_cuidam(x, y) and not B.agua(x, y, z) then
                local o = abrir_ocorrencia("acidente", x, y, z, CFG.calma + 25)
                corpos[o] = (corpos[o] or 0) + 1
            end
        end
    end
    for _, o in ipairs(ocorrencias) do
        if o.tipo == "acidente" and dist(o.x, o.y, eu.x, eu.y) < 50 then
            if (corpos[o] or 0) > 0 then o.com_corpo = B.agora end -- espera o socorro tirar
            o.corpos = corpos[o] or 0
        end
    end
end

-- ------------------------------------------------------------------ destrocos: os do tornado e os da ventania
local nossos: { any } = {} -- galhos e lixo do furacao: { h, x, y, z, nome }
local pegas: { [any]: boolean } = {} -- pecas que alguem ja foi buscar
local function pecas_perto(x: number, y: number, raio: number): { any }
    local l: { any } = {}
    local ok, t = pcall(vise.exports.call, "leonida.destrocos")
    if ok and type(t) == "table" then
        for _, p in ipairs(t) do
            if type(p) == "table" and type(p.x) == "number" and dist(p.x, p.y, x, y) < raio then
                table.insert(l, { chave = "t" .. tostring(p.id), id = p.id, x = p.x, y = p.y, z = p.z, nome = p.nome or "" })
            end
        end
    end
    for _, p in ipairs(nossos) do
        if p.h and dist(p.x, p.y, x, y) < raio then table.insert(l, { chave = p.h, h = p.h, x = p.x, y = p.y, z = p.z, nome = p.nome }) end
    end
    return l
end
local function recolher(p: any)
    pegas[p.chave] = nil
    if p.id then pcall(vise.exports.call, "leonida.recolher", p.id); return end
    for i, q in ipairs(nossos) do if q.h == p.h then table.remove(nossos, i); break end end
    if p.h then B.sumir(p.h) end
end
-- depois do furacao: galhos, folhas de palmeira e entulho pelas calcadas, sempre fora da sua vista
local GALHOS = { "vfx_broken_branch_01", "vfx_broken_branch_02", "prop_am_palm_frond_01a", "prop_am_palm_frond_01a", "vfx_broken_banana_leaf_01", "prop_am_plywood_01a",
    "prefab_am_rubbish_cardboard_01", "prop_am_wood_plank_01a", "prefab_am_rubbish_concrete_debris_01" }
local MATO = { "prop_am_palm_frond_01a", "prop_am_palm_frond_01a", "vfx_broken_branch_01", "vfx_broken_branch_02", "vfx_broken_banana_leaf_01" }
local prox_sujeira, sujando = 0.0, false
local monte: any = nil -- galho nunca cai sozinho: mais um ou dois ficam por perto, embaixo da mesma arvore
-- muita sujeira nas primeiras horas, quase nada quando a cidade ja se limpou. Vale mesmo para quem abriu o jogo so no dia seguinte
local function quanta_sujeira(): number
    local a = B.E.apos_furacao
    if type(a) ~= "number" then return if B.agora < (B.sujeira_ate or 0) then 14 else 0 end
    local cat = clamp(B.E.cat_furacao or 1, 1, 5)
    return math.floor(clamp(1 - max(a, 0) / (1.4 + 0.35 * cat), 0, 1) * min(20 + 4 * cat, 36) + 0.5)
end
local function cuidar_sujeira()
    if B.agora < prox_sujeira then return end
    local quanto = quanta_sujeira()
    prox_sujeira = B.agora + (if #nossos < quanto * 0.7 then 0.7 else 1.5)
    for i = #nossos, 1, -1 do
        local p = nossos[i]
        if dist(p.x, p.y, eu.x, eu.y) > 190 then table.remove(nossos, i); B.apagar(p.h) end
    end
    if sujando or #nossos >= quanto or B.E.abrigado == true or B.E.missao == true or not seguro.pode("objetos") then return end
    local x, y, z, nome
    if monte then
        x, y = monte.x + (rand() - 0.5) * 5, monte.y + (rand() - 0.5) * 5
        z = B.chao(x, y, monte.z + 1.6)
        if z and math.abs(z - monte.z) > 0.45 then z = nil end
        monte.n -= 1
        if monte.n <= 0 then monte = nil end
        if not z then return end
        nome = MATO[rand(1, #MATO)]
    else
        local a, r = rand() * 2 * pi, 30 + rand() * 65
        x, y, z = B.calcada(eu.x + cos(a) * r, eu.y + sin(a) * r, eu.z, 25)
        nome = GALHOS[rand(1, #GALHOS)]
    end
    if not x or dist(x, y, eu.x, eu.y) < 28 or B.a_vista(x, y, z, 2) then return end
    if not monte and rand() < 0.7 then monte = { x = x, y = y, z = z, n = rand(1, 3) } end
    sujando = true
    B.objeto(nome, x, y, z + 0.4, function(h)
        sujando = false
        if not h then return end
        nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, rand() * 360)
        nat("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", h, false, false)
        table.insert(nossos, { h = h, x = x, y = y, z = z, nome = nome })
    end, true)
end

-- ------------------------------------------------------------------ o trabalho de cada um
-- cada um escolhe uma ferramenta no caminhao e fica com ela: na primeira peca (folhas e galhos, ou lixo) e depois para varrer
local PEGAR = { "stand_grabberarm_pickup_trash", "stand_grabberarm_pickup_trash", "stand_sweep_withpushbroom", "stand_sweep_withdustpan" }
local FOLHAS = { "stand_rake", "stand_leafblower", "stand_rake" }
local LAVAR = { "stand_sweep_withpushbroom", "stand_sweep_withstrawbroom", "stand_sweep_withdustpan" }
local function para_varrer(w: any): string
    w.varre = w.varre or (if w.junta and table.find(LAVAR, w.junta) then w.junta else um(LAVAR))
    return w.varre
end
local OLHAR = { "stand_clipboard_inventory", "stand_inspect", "kneel_inspect", "stand_clipboard_inventory", "stand_surveyconstruction" }
local FOTO = { "stand_camera_takephoto", "kneel_photograph", "stand_camera_takephoto" }

local function meio(h: string): number -- metade do comprimento do carro
    local cod = B.modelo(h)
    local m = if cod then B.medidas(cod) else nil
    local v = if m then (m.y1 - m.y0) / 2 else 0
    return if v > 1.2 and v < 8 then v else 2.4
end
local function escolher(o: any, g: any, w: any): any -- o proximo servico desta pessoa (nil = acabou)
    local gx, gy = g.ax or o.x, g.ay or o.y
    local wx, wy = B.onde(w.h)
    wx = wx or gx
    if w.papel == "guincho" then
        for _, c in ipairs(o.oc.carros or {}) do
            local x, y, z = B.onde(c)
            if x and B.existe(c) and not vistos[c] and not g.puxa and dist(gx, gy, x, y) < 45 then
                vistos[c] = B.agora + 3600
                local d = max(dist(wx :: number, wy, x, y), 0.1)
                local k = min(meio(c) + 0.7, d) / d
                return { tipo = "carro", carro = c, x = x + ((wx :: number) - x) * k, y = y + (wy - y) * k, z = z, ox = x, oy = y, cen = "kneel_inspect", seg = 7, chega = 1.2 }
            end
        end
        return nil
    end
    if w.papel == "vistoria" or w.papel == "foto" then
        if w.feitos >= 5 then return nil end
        local l = pecas_perto(gx, gy, 70)
        local a, r = rand() * 2 * pi, 6 + rand() * 16
        local x, y, z = gx + cos(a) * r, gy + sin(a) * r, o.z
        local ox, oy = nil, nil
        if #l > 0 then local p = l[rand(1, #l)]; ox, oy = p.x, p.y; x, y, z = p.x + cos(a) * 2.6, p.y + sin(a) * 2.6, p.z end
        return { tipo = "olhar", x = x, y = y, z = z, ox = ox, oy = oy, cen = um(if w.papel == "foto" then FOTO else OLHAR), seg = 9 + rand() * 8, chega = 1.2 }
    end
    -- limpeza: primeiro os destrocos, depois lavar e varrer (os cones ja estao no lugar)
    local melhor, dm = nil, 1e9
    for _, p in ipairs(pecas_perto(gx, gy, 85)) do
        if not pegas[p.chave] then
            local d = dist(p.x, p.y, wx :: number, wy)
            if d < dm then melhor, dm = p, d end
        end
    end
    if melhor then
        pegas[melhor.chave] = true
        local grande = string.find(melhor.nome, "rubblepile") or string.find(melhor.nome, "constructionpile") or string.find(melhor.nome, "rubble_")
        local folha = string.find(melhor.nome, "branch") or string.find(melhor.nome, "frond") or string.find(melhor.nome, "leaf")
        w.junta = w.junta or (if folha then um(FOLHAS) else um(PEGAR))
        return { tipo = "peca", peca = melhor, x = melhor.x, y = melhor.y, z = melhor.z, cen = w.junta, seg = if grande then 15 else 6 + rand() * 4, chega = if grande then 2.4 else 1.3 }
    end
    local m = table.remove(o.lavar, 1)
    if m then return { tipo = "lavar", x = m.x, y = m.y, z = m.z, cen = para_varrer(w), seg = 9 + rand() * 5, chega = 1.2 } end
    if w.feitos < 3 then -- da mais uma varrida em volta
        local a, r = rand() * 2 * pi, 3 + rand() * 7
        return { tipo = "varrer", x = o.x + cos(a) * r, y = o.y + sin(a) * r, z = o.z, cen = para_varrer(w), seg = 9 + rand() * 6, chega = 1.2 }
    end
    return nil
end
local function terminar(_o: any, g: any, _w: any, t: any, falhou: boolean)
    if t.tipo == "peca" then
        if not falhou or not B.a_vista(t.x, t.y, t.z, 2) then recolher(t.peca) end -- nao chegou la e voce esta olhando: fica no chao
    elseif t.tipo == "lavar" or t.tipo == "varrer" then
        if not falhou and seguro.pode("lavar") then nat("GRAPHICS::REMOVE_DECALS_IN_RANGE", "v3,f32->", t.x, t.y, t.z, 3.6) end
    elseif t.tipo == "carro" and not falhou and B.existe(t.carro) and CFG.guincho and seguro.pode("guincho") then
        local x, y, z = B.onde(t.carro)
        if not x then return end
        nat("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", t.carro, true, true)
        nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", t.carro, false, false, false)
        g.puxa = { h = t.carro, x = x, y = y, z = z, r = Q.rumo_de(t.carro), k = 0, meio = meio(t.carro) + meio(g.h) + 0.25 }
    end
end
local function soltar_puxado(_o: any, g: any) -- o carro destruido volta a ser do jogo, que o tira do mapa longe de voce
    local p = g.puxa
    g.puxa = nil
    if not p or not B.existe(p.h) then return end
    nat("ENTITY::DETACH_ENTITY", "h,b,b->", p.h, true, true)
    nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", p.h, true, true, false)
    B.meus[p.h] = "carro"
    B.soltar(p.h)
end
local function caminho_do_cabo(g: any, p: any, fx: number, fy: number): boolean -- ninguem parado entre o guincho e o carro destruido?
    local l = max(dist(p.x, p.y, fx, fy), 0.1)
    local ux, uy = (fx - p.x) / l, (fy - p.y) / l
    for _, c in ipairs(B.listar("carro", (p.x + fx) / 2, (p.y + fy) / 2, p.z, l / 2 + 4, 24)) do
        local x, y = B.onde(c)
        if x and c ~= p.h and c ~= g.h then
            local ao, la = (x - p.x) * ux + (y - p.y) * uy, abs((x - p.x) * uy - (y - p.y) * ux)
            if ao > 1.5 and ao < l + 1 and la < 2.5 then return false end
        end
    end
    return true
end
local function puxar(g: any) -- o cabo do guincho trazendo o carro destruido, devagar, ate a traseira
    local p = g.puxa
    local tx, ty, tz = B.onde(g.h)
    if not tx or not B.existe(p.h) then soltar_puxado(nil, g); return end -- o guincho sumiu: o carro batido volta a ser do jogo
    local r = Q.rumo_de(g.h)
    local fx, fy = tx + sin(r) * p.meio, ty - cos(r) * p.meio
    local fz = (B.chao(fx, fy, tz + 2) or (tz - 0.6)) + 0.75
    if p.k == 0 then -- so comeca com o caminho livre: um carro preso no engarrafamento pode estar bem ali no meio
        if B.agora < (p.olha or 0) then return end
        p.olha, p.t = B.agora + 0.7, p.t or B.agora
        if not caminho_do_cabo(g, p, fx, fy) then
            if B.agora - p.t > 90 then vistos[p.h] = B.agora + 120; log("o cabo do guincho nao tem caminho livre: fica para depois"); soltar_puxado(nil, g) end
            return
        end
    end
    p.k = min(1, p.k + B.dt / clamp(dist(p.x, p.y, fx, fy) / 1.1, 3, 14))
    local s = p.k * p.k * (3 - 2 * p.k)
    nat("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", p.h, p.x + (fx - p.x) * s, p.y + (fy - p.y) * s, p.z + (fz - p.z) * s, false, false, false, 0.0)
    nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", p.h, p.r + Q.R.volta(r - p.r) * s)
    if p.k >= 1 then
        nat("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", p.h, g.h, -1, 0, -p.meio, fz - tz, 0.09, 0, 0, false, false, false, false, 2)
        p.preso = true
        log("carro destruido preso no guincho")
    end
end
local function acabou(o: any, certo: boolean)
    pegas = {}
    local chegou = false
    for _, g in ipairs(o.grupos or {}) do if g.chegou then chegou = true end end
    prox_obra = B.agora + (if certo then CFG.descanso elseif chegou then 240 else 20) -- presos no transito: outra equipe tenta logo, pela outra mao
    if o.oc then o.oc.evita = if chegou then nil else o.falhou_rumo end
    if certo then return end
    -- a equipe se assustou ou nao chegou: o servico fica para mais tarde
    local oc = o.oc
    oc.desde, oc.visto = B.agora + 60, B.agora
    for _, c in ipairs(oc.carros or {}) do vistos[c] = nil end
    oc.vezes = (oc.vezes or 0) + 1
    if oc.tipo == "acidente" and oc.vezes < 3 and not table.find(ocorrencias, oc) then table.insert(ocorrencias, oc) end
end
local function comecar(tipo: string, oc: any, x: number, y: number, z: number): boolean
    local o: any = { tipo = tipo, oc = oc, x = x, y = y, z = z, comboio = COMBOIO[tipo](), roupa = ROUPA, cones = 3, grupo_cones = if tipo == "acidente" then 1 else 2, -- quem traz os cones: o caminhao de cacamba e o guincho nao tem onde levar
        avanco = if tipo == "batida" then 9.5 else nil, solto = true, evita = oc.evita, teto = 380, longe_da_rua = 75, lavar = {}, escolher = escolher, terminar = terminar, fim_do_grupo = soltar_puxado, acabou = acabou,
        segurar = function(_o: any, g: any): boolean return g.puxa ~= nil and not g.puxa.preso end,
        serve_dali = if tipo ~= "batida" then nil else function(_o: any, gx: number, gy: number, r: number): boolean -- o guincho ja passou do carro batido, e o cabo alcanca
            local tras, lado = (x - gx) * sin(r) - (y - gy) * cos(r), (x - gx) * cos(r) + (y - gy) * sin(r)
            return tras > 6 and tras < 26 and abs(lado) < 7
        end }
    -- manchas a lavar: no centro do acidente e em volta
    if tipo == "acidente" or tipo == "batida" then
        for k = 0, 5 do
            local a = k * 1.05 + rand()
            table.insert(o.lavar, { x = x + cos(a) * (if k == 0 then 0.5 else 3.2), y = y + sin(a) * (if k == 0 then 0.5 else 3.2), z = z })
        end
    end
    if Q.comecar(o) then return true end
    for _, c in ipairs(oc.carros or {}) do vistos[c] = B.agora + 600 end -- longe da rua: ninguem chega de caminhao
    return false
end

-- ------------------------------------------------------------------ quando e onde a proxima equipe trabalha
local function calmo(): boolean
    local E = B.E
    return E.missao ~= true and eu.procurado == 0 and B.agora - eu.tiro > CFG.calma and (E.tornado or 1e6) > 6000 and (E.furacao or "") == ""
        and (E.vento or 0) < 17 and (E.raio_seg or 1e6) > 40
end
local function procurar_servico()
    if B.agora < prox_obra or not calmo() or eu.v > 30 or B.criando() > 0 then return end
    prox_obra = B.agora + 4
    local oks, soc = pcall(vise.exports.call, "leonida.socorro") -- primeiro os bombeiros, depois a limpeza
    if oks and type(soc) == "table" and ((soc.ativo == true and soc.livre ~= true and dist(soc.x or 0, soc.y or 0, eu.x, eu.y) < 320) or soc.espera == true) then return end
    if B.cego() then return end
    for i = #ocorrencias, 1, -1 do
        local o = ocorrencias[i]
        local d = dist(o.x, o.y, eu.x, eu.y)
        if B.agora - o.visto > (if o.tipo == "tornado" then 2400 else 900) then table.remove(ocorrencias, i)
        elseif B.agora - o.desde > o.espera then
            if o.tipo == "tornado" then
                -- vai no monte de destrocos mais perto de voce
                local l = pecas_perto(eu.x, eu.y, 300)
                if #l > 0 then
                    local perto, dm = l[1], 1e9
                    for _, p in ipairs(l) do local dp = dist(p.x, p.y, eu.x, eu.y); if dp < dm and not p.pulada then perto, dm = p, dp end end
                    local sx, sy, n = 0, 0, 0
                    for _, p in ipairs(l) do if dist(p.x, p.y, perto.x, perto.y) < 45 then sx += p.x; sy += p.y; n += 1 end end
                    o.visto = B.agora
                    if comecar("tornado", o, sx / n, sy / n, perto.z) then return end
                    prox_obra = B.agora + 12
                elseif d < 700 and B.agora - o.desde > 300 then table.remove(ocorrencias, i) end -- tudo limpo
            elseif d < 130 and (o.corpos == 0 or B.agora - (o.com_corpo or 0) > 3) and B.agora - o.desde < 900 then
                local carros, fogo = {}, false
                for _, c in ipairs(o.carros) do
                    if B.existe(c) and not vistos[c] then
                        table.insert(carros, c)
                        if sim("FIRE::IS_ENTITY_ON_FIRE", c) then fogo = true end
                    end
                end
                o.carros = carros
                if fogo then return end
                table.remove(ocorrencias, i)
                if comecar(if #carros > 0 and CFG.guincho then "batida" else "acidente", o, o.x, o.y, o.z) then return end
            end
        end
    end
    if #nossos >= 5 and CFG.depois_de_furacao then
        local p = nossos[rand(1, #nossos)]
        if dist(p.x, p.y, eu.x, eu.y) < 130 then
            if comecar("furacao", { carros = {} }, p.x, p.y, p.z) then return end
            prox_obra = B.agora + 15
        end
    end
end

-- ------------------------------------------------------------------ quadro a quadro
vise.on_tick(function()
    if not B.quadro() then return end
    seguro.passo()
    if B.agora >= prox_olhar then
        prox_olhar = B.agora + 3
        B.parte("acidentes", olhar_acidentes)
        for h, t in pairs(vistos) do if t < B.agora then vistos[h] = nil end end
        for h, t in pairs(inteiros) do if t < B.agora - 600 then inteiros[h] = nil end end
    end
    if CFG.depois_de_furacao and (B.sujeira_ate or B.E.apos_furacao or #nossos > 0) then B.parte("sujeira", cuidar_sujeira) end
    B.parte("obra", Q.cuidar)
    if Q.obra then
        for _, g in ipairs(if Q.obra then Q.obra.grupos else {}) do if g.puxa and not g.puxa.preso then B.parte("guincho", puxar, g) end end
    else B.parte("procurar", procurar_servico) end
end)
vise.on_unload(function()
    if Q.obra then for _, g in ipairs(Q.obra.grupos) do if g.puxa then pcall(soltar_puxado, Q.obra, g) end end end -- nao deixa o carro batido preso no guincho
    Q.limpar()
    B.encerrar()
    seguro.encerrar()
end)
pcall(vise.exports.provide, "leonida.limpeza", function()
    local n = 0
    if Q.obra then for _, g in ipairs(Q.obra.grupos) do n += #g.gente end end
    local pecas = {}
    for _, p in ipairs(nossos) do table.insert(pecas, { nome = p.nome, x = p.x, y = p.y, z = p.z }) end
    return { obra = if Q.obra then Q.obra.tipo else "", gente = n, ocorrencias = #ocorrencias, pecas = pecas }
end)
pcall(function() (vise :: any).__bancada.limpeza = { B = B, CFG = CFG, obra = function() return Q.obra end, ocorrencias = ocorrencias, nossos = nossos, vistos = vistos } end)
log("pronto")
