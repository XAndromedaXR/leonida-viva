-- Leonida Viva: a frente de uma casa, loja ou predio de verdade (25/12/2026). A caixa de correio diz onde ha uma casa; dali, para longe
-- da rua, procura a primeira parede alta com piso firme na frente (varanda, cimento, ladrilho): nunca no meio do mato, num muro, numa
-- arvore ou num poste. Antes disso, porem, vem as portas: o jogo diz onde ha uma porta de gente na rua, e a encomenda vai para la.
--   local Casa = require("leonida_casa")(B, Q)
--   Casa.na_porta("loja", function(e) ... end) -- uma porta de verdade ("casa" = so de moradia; "loja" = qualquer uma), a que se chega a pe; Casa.cuidar() a cada quadro
--       e = { x, y, z, r = onde para quem vai deixar a caixa, porta = { x, y, z, r } de quem bate nela } ou nil
--   Casa.procurar(95, function(e) ... end)   -- a varanda de uma casa que tem caixa de correio (q = a caixa); traz "porta" se houver uma perto; ou nil
return function(B: any, Q: any): any
    local eu, dist, nat = B.eu, B.dist, B.nat
    local rand, abs, sin, cos, pi = math.random, math.abs, math.sin, math.cos, math.pi
    local Casa: any = {}
    Casa.CORREIO = { "prop_am_mailbox_res_01a", "prop_am_mailbox_res_01b", "prop_am_mailbox_res_02a", "prop_am_mailbox_res_02b", "prop_am_mailbox_res_03a", "prop_am_mailbox_res_04b",
        "prop_am_mailbox_res_06a", "prop_am_mailbox_res_07a", "prop_am_mailbox_res_08a", "prop_am_mailbox_res_09a", "prop_am_mailbox_res_13a", "prop_am_mailbox_res_18a",
        "prop_am_mailbox_res_19a", "prop_am_mailbox_res_21b", "prop_am_mailbox_res_22a", "prop_am_mailbox_res_24a", "prop_am_mailbox_rural_01a", "prop_am_mailbox_rural_02a", "prop_am_mailbox_01a" }
    local FIRME = { duro = 2, madeira = 3, tapete = 3, metal = 1, cascalho = 0.6 }
    local function livre_ate(x: number, y: number, z: number, a: number, maximo: number): number? -- metros ate bater em alguma coisa (nil = caminho livre)
        local dx, dy = cos(a), sin(a)
        if B.livre(x, y, z, x + dx * maximo, y + dy * maximo, z) then return nil end
        local lo, hi = 0.0, maximo
        while hi - lo > 0.12 do
            local m = (lo + hi) / 2
            if B.livre(x, y, z, x + dx * m, y + dy * m, z) then lo = m else hi = m end
        end
        return lo
    end
    Casa.livre_ate = livre_ate
    -- a d metros, no rumo a, ha uma parede? Tem altura (2,1 m) e largura (bate tambem 45 cm para cada lado). Arvore, poste, banco e carro
    -- nao servem (visto em 25/12/2026: o carteiro deixou a caixa no pe de uma arvore e "bateu na porta" dela)
    local function parede(x: number, y: number, z: number, a: number, d: number): boolean
        local dx, dy = cos(a), sin(a)
        if B.livre(x, y, z + 2.1, x + dx * (d + 0.9), y + dy * (d + 0.9), z + 2.1) then return false end
        for _, l in ipairs({ -0.45, 0.45 }) do
            local e = livre_ate(x - dy * l, y + dx * l, z + 1.1, a, d + 1.1)
            if not e or abs(e - d) > 0.65 then return false end
        end
        return true
    end
    Casa.parede = parede
    -- a caixa inteira em cima de piso firme e plano, nunca metade para fora da varanda. dx, dy = para o lado
    local PONTAS = { { 0, 0 }, { 0.3, 0 }, { -0.3, 0 }, { 0, 0.2 }, { 0, -0.2 } }
    -- piso sem nome conhecido so vale na frente de uma porta de verdade (sem_nome): ali todo mundo pisa
    local function firme(x: number, y: number, z: number, sem_nome: boolean?): boolean
        local p = B.piso(x, y, z)
        return if p then FIRME[p] ~= nil else sem_nome == true
    end
    local function cabe(cx: number, cy: number, z: number, dx: number, dy: number, sem_nome: boolean?): number?
        local alto = B.chao(cx, cy, z + 1.2)
        if not alto or abs(alto - z) > 0.3 then return nil end
        for _, p in ipairs(PONTAS) do
            local x, y = cx + dx * p[1] - dy * p[2], cy + dy * p[1] + dx * p[2]
            local h = B.chao(x, y, alto + 0.6)
            if not h or abs(h - alto) > 0.07 or not firme(x, y, h, sem_nome) then return nil end
        end
        return alto
    end
    -- e = { x, y, z, r } de quem esta de frente para a porta: na beira da varanda, chega para o lado ate a caixa caber
    function Casa.ajeitar(e: any): boolean
        local fx, fy, dx, dy = -sin(e.r), cos(e.r), cos(e.r), sin(e.r)
        for _, lado in ipairs({ 0, 0.4, -0.4, 0.8, -0.8 }) do
            local x, y = e.x + dx * lado, e.y + dy * lado
            if cabe(x + fx * 0.34, y + fy * 0.34, e.z, dx, dy) and (lado == 0 or B.livre(e.x, e.y, e.z + 0.7, x, y, e.z + 0.7)) then
                e.x, e.y = x, y
                return true
            end
        end
        return false
    end
    -- as folhas de porta de gente em volta de um ponto (3 m), vistas de quem esta em "e", do lado de fora. Portao de garagem e largo
    -- demais, cerca e baixa demais
    local conhecida: { [string]: boolean } = {} -- codigos dos modelos da lista de portas
    local function folhas(cx: number, cy: number, e: any, vistas: { any })
        for _, h in ipairs(B.listar("objeto", cx, cy, e.z + 1, 3, 48)) do
            local modelo = B.modelo(h) or ""
            local eh = conhecida[modelo] == true
            if not eh then local ok, r = nat("OBJECT::_IS_PROP_A_DOOR", "h->b", h); eh = ok and r == true end -- (longe, ele so responde uns segundos depois de criar a porta)
            local m = if eh then B.medidas(modelo) else nil
            local larg, alt = if m then m.x1 - m.x0 else 0, if m then m.z1 - m.z0 else 0
            if m and larg > 0.65 and larg < 1.6 and alt > 1.85 and alt < 3.6 and m.y1 - m.y0 < 0.6 then
                local ox, oy, oz = B.onde(h)
                local okr, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
                if ox and okr and type(r) == "number" then
                    local mx, my = (m.x0 + m.x1) / 2, (m.y0 + m.y1) / 2
                    local px, py = ox + cos(r) * mx - sin(r) * my, oy + sin(r) * mx + cos(r) * my -- o meio da folha: a origem e a dobradica
                    local nx, ny = -sin(r), cos(r)
                    if (px - e.x) * nx + (py - e.y) * ny < 0 then nx, ny = -nx, -ny end -- de fora para dentro
                    local nova = true
                    for _, q in ipairs(vistas) do if abs(q.px - px) + abs(q.py - py) < 0.1 then nova = false end end
                    if nova and abs(oz + m.z0 - e.z) < 1.3 then
                        table.insert(vistas, { px = px, py = py, nx = nx, ny = ny, larg = larg, d = dist(px, py, e.x, e.y) })
                    end
                end
            end
        end
    end
    -- q = uma folha de "vistas": onde fica quem bate nela, e a caixa ao lado. nil, motivo = nao da
    local function ao_lado(q: any, vistas: { any }, e: any): (any, string?)
        local x, y = q.px - q.nx * 0.72, q.py - q.ny * 0.72
        local z = B.chao(x, y, e.z + 1.7)
        if not z or abs(z - e.z) >= 1.2 then return nil, "sem chao na frente" end
        if not firme(x, y, z, true) then return nil, "piso " .. (B.piso(x, y, z) or "sem nome") end
        if Q.R.na_pista(x, y, z + 0.3) then return nil, "dentro da rua" end
        if dist(e.x, e.y, x, y) > 0.3 and not B.livre(e.x, e.y, math.max(e.z, z) + 1.1, x, y, math.max(e.z, z) + 1.1) then return nil, "alguma coisa no caminho" end
        local r = B.rumo(0, 0, q.nx, q.ny)
        local p = { x = x, y = y, z = z, r = r }
        -- a caixa fica ao lado da folha, encostada na parede, sem tapar esta porta nem a vizinha; onde ha um degrau ao longo da fachada, no pe dele.
        -- Sem lugar, fica na frente da porta
        local porque = ""
        for i = 0, 11 do
            local l, tras = ({ q.larg / 2 + 0.42, -q.larg / 2 - 0.42, q.larg / 2 + 0.75, -q.larg / 2 - 0.75 })[i % 4 + 1], math.floor(i / 4) * 0.35
            local lx, ly = x + cos(r) * l - q.nx * tras, y + sin(r) * l - q.ny * tras
            local cx, cy = lx + q.nx * 0.34, ly + q.ny * 0.34
            local lz = cabe(cx, cy, z, cos(r), sin(r), true)
            local tapa = false
            for _, o in ipairs(vistas) do
                if o ~= q and abs((o.px - lx) * cos(r) + (o.py - ly) * sin(r)) < o.larg / 2 + 0.25 and dist(o.px, o.py, lx, ly) < 1.6 then tapa = true end
            end
            if not lz then porque ..= " degrau"
            elseif tapa then porque ..= " outra porta"
            elseif not B.livre(x, y, z + 0.7, cx, cy, lz + 0.35) then porque ..= " ocupado"
            elseif B.livre(lx, ly, lz + 1.1, lx + q.nx * (1.3 + tras), ly + q.ny * (1.3 + tras), lz + 1.1) then porque ..= " sem parede"
            else return { x = lx, y = ly, z = lz, r = r, porta = p, nota = e.nota, q = e.q } end
        end
        if cabe(x + q.nx * 0.34, y + q.ny * 0.34, z, cos(r), sin(r), true) then return { x = x, y = y, z = z, r = r, porta = p, nota = e.nota, q = e.q } end
        return nil, "a caixa nao cabe:" .. porque
    end
    -- A porta mais perto na mesma fachada (ate uns 8 m para cada lado): a caixa vai para o lado dela e quem entrega bate nela
    local function porta(e: any): any
        local fx, fy, dx, dy = -sin(e.r), cos(e.r), cos(e.r), sin(e.r)
        local vistas: { any } = {}
        for _, s in ipairs({ 0, 2.7, -2.7, 5.4, -5.4, 8.1, -8.1 }) do folhas(e.x + fx * 0.8 + dx * s, e.y + fy * 0.8 + dy * s, e, vistas) end
        table.sort(vistas, function(p: any, q: any) return p.d < q.d end)
        for _, q in ipairs(vistas) do
            local com = ao_lado(q, vistas, e)
            if com then return com end
        end
        return nil
    end
    Casa.porta = porta
    -- lugar de pe na frente de uma parede: vira de frente para ela e fica a 80 cm
    local function encostar(x: number, y: number, z: number, a: number): any
        local melhor, ma = 2.4, nil
        for k = -3, 3 do
            local d = livre_ate(x, y, z + 1.1, a + k * 0.24, 2.4)
            if d and d < melhor - 0.02 then melhor, ma = d, a + k * 0.24 end
        end
        if not ma then return nil end
        local dx, dy = cos(ma), sin(ma)
        local px, py = x + dx * (melhor - 0.8), y + dy * (melhor - 0.8)
        local pz = B.chao(px, py, z + 1.4)
        if not pz or abs(pz - z) > 0.6 or B.livre(px, py, pz + 2.1, px + dx * 1.7, py + dy * 1.7, pz + 2.1) then return nil end -- muro, cerca, carro: baixo demais
        if not B.livre(px - dy * 0.4, py + dx * 0.4, pz + 1, px + dy * 0.4, py - dx * 0.4, pz + 1) or not parede(px, py, pz, ma, 0.8) then return nil end
        return { x = px, y = py, z = pz, r = B.rumo(0, 0, dx, dy) }
    end
    function Casa.frente(q: any): any -- q = { x, y, z } da caixa de correio
        local rx, ry, rz = B.estrada(q.x, q.y, q.z)
        if not rx or abs(rz - q.z) > 4 or dist(rx, ry, q.x, q.y) < 0.5 then return nil end
        local a0 = math.atan2(q.y - ry, q.x - rx) -- para longe da rua
        local melhor: any = nil
        for _, da in ipairs({ 0, 0.28, -0.28, 0.56, -0.56, 0.85, -0.85 }) do
            local a = a0 + da
            local sx, sy = q.x + cos(a) * 1.1, q.y + sin(a) * 1.1
            local z0 = B.chao(sx, sy, q.z + 1.6) or q.z
            local d = livre_ate(sx, sy, z0 + 1.15, a, 27)
            if d and d > 3.2 then
                local x, y = sx + cos(a) * (d - 0.9), sy + sin(a) * (d - 0.9)
                local z = B.chao(x, y, z0 + 1.5)
                local nota = if z and abs(z - q.z) < 2.6 and not Q.R.na_pista(x, y, z + 0.3) then FIRME[B.piso(x, y, z) or ""] else nil
                if z and nota and (not melhor or nota - d * 0.04 > melhor.nota) then
                    local e = encostar(x, y, z, a)
                    if e and FIRME[B.piso(e.x, e.y, e.z) or ""] then
                        e.nota, e.q = nota - d * 0.04 - (if Casa.ajeitar(e) then 0 else 1.5), q
                        if not melhor or e.nota > melhor.nota then melhor = e end
                    end
                end
            end
        end
        return melhor and (porta(melhor) or melhor)
    end
    -- ------------------------------------------------------------------ primeiro as portas
    -- Portas de gente que o jogo poe na rua (nomes do catalogo publico, cada uma com a folha da esquerda e a da direita). Ficaram de fora as de
    -- correr, as de banheiro, cela, elevador e cenario de missao. O jogo so as cria a menos de 60 a 150 m de quem joga.
    local CASAS = "res_01a res_02a res_03a res_03b res_04a res_05a res_06a res_07a res_08a res_10a res_10b res_11a res_11b res_12a res_12b res_12c res_13a res_14a res_16a res_17a "
        .. "res_willie_01a peach_orc_house_01a peephole_01a mansion_ds_42_02a ws_villa_01"
    local LOJAS = "a1_01a ammunition_01a andrews_antiques_01a com_01a com_02a com_02d com_03a com_03b com_03c com_03e com_03f com_03g com_03h com_04a com_05a com_05b com_06a com_06a_nrrw "
        .. "com_06c com_06d com_07a_nrrw com_09a com_09b com_09c com_10a com_10b com_12a_nrrw com_13a_tall com_13b_tall com_15a com_17a com_17b com_18a com_18b com_18c com_19a com_19a_nrrw "
        .. "com_22a com_23a com_23b com_25a com_26a com_murphysluck_01a comind_01a comind_01a_lrg comind_02a comind_03a_nrrw comind_03c_nrrw comind_03d_nrrw comind_04a comind_05a comind_05b "
        .. "comind_06a comind_07a comind_08a comind_09a comind_10a comind_10b comind_11a comind_12a comind_gr_04a comind_gr_05a continental_01a dn_14_01a dn_14_01b dn_14_02a dn_20_01a ds13_01a "
        .. "ds42_01a exhibition_centre_01a fastfood_01a fastfood_02a fastfood_03a fastfood_04a gasstation_01a gasstation_02a glass_01a ky29_01a ky35_01a lo_dhl_02_farmshop_01a lucky_cougar_01a "
        .. "nb_nrb_01_shop_04 nine1nine_01a nine1nine_01b nine1nine_01c nm_29_01a nm01_01a nm19_clb_1_01a pawn_01a peewees_01a pg_medcenter_01a podiumsports_01a shop_secure_01a shorefront_01a "
        .. "sn02_stu_1_01a snb_01a ss09_01a tw4_19_01a tw4_26_01a unclejackliquor_01a vi08_gym_01a"
    local modelos: { [string]: { string } } = {}
    local function lista(quais: string): { string }
        local l = modelos[quais]
        if not l then
            l = {}
            for n in string.gmatch(if quais == "casa" then CASAS else CASAS .. " " .. LOJAS, "%S+") do
                table.insert(l, "prop_am_door_" .. n .. "_l"); table.insert(l, "prop_am_door_" .. n .. "_r")
            end
            if quais ~= "casa" then for _, n in ipairs({ "a", "b", "d" }) do for _, s in ipairs({ "l", "r" }) do table.insert(l, "prop_am_shopfront_01" .. n .. "_door_" .. s) end end end
            for _, n in ipairs(l) do local c = B.codigo(n); if c then conhecida[string.upper(c)] = true end end
            modelos[quais] = l
        end
        return l
    end
    Casa.lista = lista
    -- O chao dali e da rua, e nao de dentro de uma loja ou de um apartamento? "Que interior ha aqui" da a mesma resposta dos dois lados da porta
    -- (o espaco da loja passa da fachada); quem sabe e o proprio chao (medido em 15 portas em 25/12/2026)
    local function la_fora(x: number, y: number, z: number): boolean
        local ok, fora = nat("INTERIOR::IS_COLLISION_MARKED_OUTSIDE", "v3->b", x, y, z)
        return ok and fora == true
    end
    -- a rua de uma porta: o jogo so diz a rua que esta a menos de uns 25 m do ponto perguntado, entao pergunta da porta para fora, aos poucos
    local function rua_de(px: number, py: number, base: number, nx: number, ny: number): (number?, number, number, number) -- x, y, z, distancia
        local rx: number?, ry, rz, rd = nil, 0, 0, 48
        for _, d in ipairs({ 0, 12, 24, 36 }) do
            local ax, ay, az = B.estrada(px - nx * d, py - ny * d, base)
            local ad = if ax then dist(ax, ay, px, py) else math.huge
            if ax and ad < rd and ad > 4.5 and abs(az - base) <= 4 then rx, ry, rz, rd = ax, ay, az, ad end
        end
        return rx, ry, rz, rd
    end
    -- q = { x, y, z, r, nome } de uma folha achada: de que lado fica a rua, e da para bater nela? nil, motivo = nao serve
    local function fachada(q: any): (any, string?)
        local m = B.medidas(q.nome)
        if not m then return nil, "sem medidas" end
        local mx, my, base = (m.x0 + m.x1) / 2, (m.y0 + m.y1) / 2, q.z + m.z0
        local px, py = q.x + cos(q.r) * mx - sin(q.r) * my, q.y + sin(q.r) * mx + cos(q.r) * my
        local motivo: string? = nil
        local melhor: any = nil
        for s = -1, 1, 2 do
            local nx, ny = -sin(q.r) * s, cos(q.r) * s -- de fora para dentro
            local x, y = px - nx * 0.72, py - ny * 0.72
            local z = B.chao(x, y, base + 1.2)
            local rx, ry, rz, dr, frente = nil, 0, 0, 0, 0
            if not z or abs(z - base) > 0.6 then motivo = motivo or "sem chao na frente"
            elseif not la_fora(x, y, z + 1) then motivo = motivo or "la dentro"
            elseif not B.livre(x, y, z + 1.1, x - nx * 2.4, y - ny * 2.4, z + 1.1) then motivo = "alguma coisa na frente"
            else
                rx, ry, rz, dr = rua_de(px, py, base, nx, ny)
                frente = if rx then -((rx - px) * nx + (ry - py) * ny) / dr else 0 -- 1 = de frente para a rua
                if not rx then motivo = "sem rua por perto" end
            end
            if rx and (not melhor or frente > melhor.frente) then
                local ref = { x = x, y = y, z = z, r = 0, nota = 3 }
                local vistas: { any } = {}
                folhas(px, py, ref, vistas)
                table.sort(vistas, function(a: any, b: any) return a.d < b.d end)
                local v = vistas[1]
                if not v or dist(v.px, v.py, px, py) > 0.3 then motivo = "o jogo nao diz que e porta"
                else
                    local e, nao = ao_lado(v, vistas, ref)
                    if e then e.frente, e.rua, melhor = frente, { rx, ry, rz }, e else motivo = nao end
                end
            end
        end
        if melhor then return melhor end
        return nil, motivo
    end
    Casa.fachada = fachada
    -- o caminho a pe da calcada ate a porta: o portao fechado e o muro o jogo ja sabe
    local CAMINHO = "PATH::_NAVMESH_"
    local function pedir(e: any): any
        local cx, cy, cz = B.calcada(e.rua[1], e.rua[2], e.rua[3], 25)
        if not cx then return nil end
        local ok, id = nat("PATH::NAVMESH_REQUEST_PATH", "h,v3,v3,i32->i32", eu.jog, cx, cy, cz, e.porta.x, e.porta.y, e.porta.z, 0)
        return if ok and type(id) == "number" then { id = id, em = B.agora, reto = dist(cx, cy, e.porta.x, e.porta.y) } else nil
    end
    local function ver_caminho(c: any, e: any): string? -- "sim", "nao" ou nil (ainda procurando)
        local ok, pronto = nat(CAMINHO .. "REQUESTED_PATH_QUERY_STATUS", "i32->u32", c.id)
        if not (ok and pronto == 1) and B.agora - c.em < 2 then return nil end
        local okn, n = nat(CAMINHO .. "REQUESTED_PATH_NUM_WAYPOINTS", "i32->i32", c.id)
        n = if okn and type(n) == "number" then n else 0
        local total, ax, ay, fim = 0, nil :: number?, nil :: number?, math.huge
        for k = 0, math.min(n, 60) - 1 do
            local okw, x, y = nat(CAMINHO .. "REQUESTED_PATH_WAYPOINT_BY_INDEX", "i32,i32->v3", c.id, k)
            if okw and type(x) == "number" then
                if ax then total += dist(ax, ay :: number, x, y) end
                ax, ay, fim = x, y, dist(x, y, e.porta.x, e.porta.y)
            end
        end
        nat(CAMINHO .. "CLEAR_REQUESTED_PATH", "i32->b", c.id)
        c.n, c.total, c.fim = n, total, fim
        return if n > 0 and fim < 1 and total < c.reto * 1.8 + 12 then "sim" else "nao"
    end
    -- Um pedaco da procura por vez, para nao pesar: as portas que ha em volta de voce; de cada uma, se da para bater nela; da que serve, o caminho a pe
    local busca: any = nil
    function Casa.na_porta(quais: string, pronto: (any) -> ())
        busca = { quais = quais, pronto = pronto, volta = 0, fase = "procurar", prox = 0.0, vistas = 0 }
    end
    function Casa.procurando(): boolean return busca ~= nil end
    function Casa.cuidar()
        local b = busca
        if not b or B.agora < b.prox then return end
        b.prox = B.agora + 0.05
        if b.fase == "procurar" then
            if B.procurando() then return end
            b.volta += 1
            if b.volta > 1 then busca = nil; b.pronto(nil); return end
            b.fase = "esperar"
            local t = B.agora
            B.procurar(lista(b.quais), eu.x, eu.y, eu.z, 95, function(l: { any }, r: any)
                if busca ~= b then return end
                for i = #l, 2, -1 do local j = rand(1, i); l[i], l[j] = l[j], l[i] end -- sem ordem: nem sempre a mais perto de voce
                b.l, b.i, b.fase = l, 0, "ver"
                if Casa.diz then Casa.diz(string.format("%d portas em volta, %d perguntas em %.1f s (%d fora da altura da rua)", #l, r.n, B.agora - t, r.vazios)) end
            end, 30, 45)
        elseif b.fase == "ver" then
            if B.cego() then return end
            b.i += 1
            local q = b.l[b.i]
            if not q then b.fase = "procurar"; return end
            if dist(q.x, q.y, eu.x, eu.y) < 14 then return end
            b.vistas += 1
            local e, nao = fachada(q)
            if Casa.diz then Casa.diz(string.format("%s em %.1f/%.1f/%.1f rumo %.2f: %s", q.nome, q.x, q.y, q.z, q.r, if e then string.format("serve, de frente %.2f", e.frente) else nao or "?")) end
            if not e then return end
            b.e, b.c = e, pedir(e)
            if b.c then b.fase = "caminho" elseif Casa.diz then Casa.diz("sem calcada para pedir o caminho") end
        elseif b.fase == "caminho" then
            local r = ver_caminho(b.c, b.e)
            if not r then return end
            if Casa.diz then Casa.diz(string.format("caminho a pe: %s, %d pontos, %.0f m (%.0f em linha reta), acaba a %.1f m, em %.2f s", r, b.c.n, b.c.total, b.c.reto, b.c.fim, B.agora - b.c.em)) end
            if r == "sim" then busca = nil; b.pronto(b.e) else b.fase = "ver" end
        end
    end
    -- onde cabem n caixas na frente da casa: lado a lado junto da parede e depois numa segunda fileira, sempre em piso firme e no
    -- mesmo nivel. Cada lugar = onde a pessoa para com a caixa nas maos (ela fica 34 cm adiante)
    function Casa.lugares(e: any, n: number): { any }
        local l: { any } = {}
        local fx, fy, dx, dy = -sin(e.r), cos(e.r), cos(e.r), sin(e.r)
        for _, tras in ipairs({ 0, 0.62 }) do
            for _, lado in ipairs({ 0, 0.68, -0.68, 1.36, -1.36 }) do
                local x, y = e.x + dx * lado - fx * tras, e.y + dy * lado - fy * tras
                local cx, cy = x + fx * 0.34, y + fy * 0.34
                local z = if #l < n and not (e.porta and dist(cx, cy, e.porta.x, e.porta.y) < 0.62) then cabe(cx, cy, e.z, dx, dy) else nil -- sem tapar a porta
                if z and abs(z - e.z) < 0.22
                    and ((lado == 0 and tras == 0) or B.livre(e.x - fx * 0.3, e.y - fy * 0.3, e.z + 0.7, cx, cy, z + 0.7)) then
                    table.insert(l, { x = x, y = y, z = z })
                end
            end
        end
        if #l == 0 then table.insert(l, { x = e.x, y = e.y, z = e.z }) end
        return l
    end
    function Casa.procurar(raio: number, pronto: (any) -> ()): boolean
        return B.procurar(Casa.CORREIO, eu.x, eu.y, eu.z, raio, function(l)
            for i = #l, 2, -1 do local j = rand(1, i); l[i], l[j] = l[j], l[i] end
            local vistas = 0
            for _, q in ipairs(l) do
                if q.d > 12 and vistas < 3 then
                    vistas += 1
                    local e = Casa.frente(q)
                    if e and dist(e.x, e.y, eu.x, eu.y) > 9 then pronto(e); return end
                end
            end
            pronto(nil)
        end)
    end
    return Casa
end
