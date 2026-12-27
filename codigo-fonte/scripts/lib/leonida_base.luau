-- Leonida Viva: base dos scripts que poem gente, bichos e carros no mundo (limpeza e bichos).
-- Cuida das chamadas ao jogo (4 falhas seguidas = descansa), le o jogador e o tempo, e cria, solta e
-- apaga pessoas, carros e objetos. So apaga o que ela mesma criou; nunca mexe no que e do jogo.
-- Uso: local B = require("leonida_base")("Limpeza")
-- Pessoas e bichos usam a biblioteca do proprio launcher (npc_director, licenca MIT).
return function(NOME: string): any
    local sqrt, abs, max, min, floor = math.sqrt, math.abs, math.max, math.min, math.floor
    local JO = vise.joaat
    local NADA = string.rep("\0", 16)
    local B: any = { agora = 0.0, dt = 0.03, E = {}, S = {}, NADA = NADA,
        eu = { jog = nil, x = 0, y = 0, z = 0, v = 0, pe = false, tiro = -1e9, carro = nil, procurado = 0 } }
    local eu = B.eu
    local function clamp(v: number, a: number, b: number): number return min(max(v, a), b) end
    B.clamp = clamp
    function B.log(s: string) vise.log("[" .. NOME .. "] " .. s) end
    local log = B.log
    function B.dist(ax: number, ay: number, bx: number, by: number): number return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
    local dist = B.dist

    -- ------------------------------------------------------------------ chamadas ao jogo
    local falhas: { [string]: any } = {}
    local chamar = vise.native.call
    -- nunca perguntar nada a uma pessoa que o jogo guardou so em resumo (longe ou motorista do transito): isso trava o jogo
    local okv, VIVO = pcall(require, "leonida_vivo")
    local vivo: any = if okv then VIVO else function(_n: string, _h: any): boolean return true end
    function B.inteira(h: any): boolean return not okv or VIVO.inteira(h) end
    local function resultado(nome: string, ok: boolean, ...: any): (boolean, ...any)
        local f = falhas[nome]
        if ok then
            if f then f.n = 0 end
            return true, ...
        end
        if not f then f = { n = 0, vezes = 0, ate = 0 }; falhas[nome] = f end
        f.n += 1
        if f.n >= 4 then
            f.n, f.vezes = 0, f.vezes + 1
            f.ate = if f.vezes >= 3 then math.huge else B.agora + 30
            log((if f.vezes >= 3 then "desligado: " else "pausado 30 s: ") .. nome .. " (" .. tostring((...)) .. ")")
        end
        return false
    end
    local function nat(nome: string, sig: string, ...: any): (boolean, ...any)
        local f = falhas[nome]
        if f and f.ate > B.agora then return false end
        if not vivo(nome, (...)) then return false end
        return resultado(nome, pcall(chamar, nome, sig, ...))
    end
    B.nat = nat
    local function sim(nome: string, h: any): boolean
        local ok, r = nat(nome, "h->b", h)
        return ok and r == true
    end
    B.sim = sim
    -- roda uma parte do script; se der erro, so ela descansa
    function B.parte(nome: string, f: (...any) -> (), ...: any)
        local d = falhas[nome]
        if d and d.ate > B.agora then return end
        local ok, e = pcall(f, ...)
        if not ok then
            d = d or { n = 0, vezes = 0, ate = 0 }
            falhas[nome] = d
            d.vezes += 1
            d.ate = if d.vezes >= 5 then math.huge else B.agora + 5
            log("erro em " .. nome .. (if d.vezes >= 5 then " (desligado): " else ": ") .. tostring(e))
        end
    end
    local function valido(h: any): boolean return type(h) == "string" and h ~= NADA and vise.native.handle_valid(h) end
    local function existe(h: any): boolean return valido(h) and sim("ENTITY::DOES_ENTITY_EXIST", h) end
    B.valido, B.existe = valido, existe
    function B.onde(h: any): (number?, number, number)
        if type(h) ~= "string" then return nil, 0, 0 end
        local ok, x, y, z = nat("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if ok and type(x) == "number" and not (x == 0 and y == 0) then return x, y, z end
        return nil, 0, 0
    end
    local onde = B.onde
    function B.vel(h: any): number
        local ok, v = nat("ENTITY::GET_ENTITY_SPEED", "h->f32", h)
        return if ok and type(v) == "number" then v else 0
    end
    function B.modelo(h: any): string?
        local ok, m = nat("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
        return if ok and type(m) == "string" then string.upper(m) else nil
    end
    local codigos: { [string]: string } = {}
    function B.codigo(nome: string): string? -- nome do modelo -> codigo de 64 bits
        if #nome == 18 and string.find(nome, "^0[xX]%x+$") then return "0x" .. string.sub(nome, 3) end -- ja e o codigo (B.modelo devolve em maiusculas; ate 25/12/2026 ele nao era reconhecido, e o tamanho das coisas saia errado)
        local c = codigos[nome]
        if c == nil then
            local ok, r = pcall(vise.mm3_64, nome)
            c = if ok and type(r) == "string" then r else ""
            codigos[nome] = c
        end
        return if c ~= "" then c else nil
    end

    -- tamanho de um modelo: menor e maior x, y, z a partir do ponto de apoio (nil = o jogo nao sabe ainda)
    local bmin, bmax = buffer.create(48), buffer.create(48)
    function B.medidas(nome: string): any
        local c = B.codigo(nome)
        if not c then return nil end
        buffer.fill(bmin, 0, 0); buffer.fill(bmax, 0, 0)
        if not nat("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", c, bmin, bmax) then return nil end
        local p = if buffer.readf32(bmax, 4) == 0 and buffer.readf32(bmax, 8) ~= 0 and buffer.readf32(bmax, 16) ~= 0 then 8 else 4 -- como o jogo guarda os tres numeros
        local m = { x0 = buffer.readf32(bmin, 0), y0 = buffer.readf32(bmin, p), z0 = buffer.readf32(bmin, p * 2), x1 = buffer.readf32(bmax, 0), y1 = buffer.readf32(bmax, p), z1 = buffer.readf32(bmax, p * 2) }
        local h = m.z1 - m.z0
        return if h == h and h > 0.02 and h < 40 then m else nil
    end

    -- ------------------------------------------------------------------ chao, agua, estrada e camera
    local b3, bw, bc, bn, bh = buffer.create(32), buffer.create(32), buffer.create(32), buffer.create(32), buffer.create(16)
    local function altura(b: buffer, x: number, y: number): number
        local a0, a4, a8, a16 = buffer.readf32(b, 0), buffer.readf32(b, 4), buffer.readf32(b, 8), buffer.readf32(b, 16)
        if abs(a0 - x) < 2 and abs(a4 - y) < 2 then return a8 end
        if abs(a0 - x) < 2 and abs(a8 - y) < 2 then return a16 end
        if a0 == 0 and a4 == 0 then return a8 end
        return a0
    end
    function B.chao(x: number, y: number, z: number): number?
        buffer.fill(bc, 0, 0); buffer.fill(bn, 0, 0)
        local ok, tem = nat("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, z, bc, bn)
        if not ok or tem ~= true then return nil end
        local h = altura(bc, x, y)
        return if h == h and abs(h) < 3000 then h else nil
    end
    function B.agua(x: number, y: number, z: number): number?
        buffer.fill(bw, 0, 0)
        local ok, tem = nat("WATER::GET_WATER_HEIGHT_NO_WAVES", "v3,buf->b", x, y, z, bw)
        if not ok or tem ~= true then return nil end
        local h = altura(bw, x, y)
        return if h == h and abs(h) < 3000 then h else nil
    end
    -- ponto de rua mais perto: x, y, z e rumo (radianos)
    function B.estrada(x: number, y: number, z: number): (number?, number, number, number)
        buffer.fill(b3, 0, 0); buffer.fill(bh, 0, 0)
        local ok, r = nat("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,u32->b", x, y, z, b3, bh, 1)
        if not ok or r ~= true then return nil, 0, 0, 0 end
        local nx, ny, nz = buffer.readf32(b3, 0), buffer.readf32(b3, 4), buffer.readf32(b3, 8)
        if nx ~= nx or abs(nx) > 1e5 or abs(ny) > 1e5 or (nx == 0 and ny == 0) then return nil, 0, 0, 0 end
        local h = buffer.readf32(bh, 0)
        if h ~= h or abs(h) > 1e4 then h = 0 elseif abs(h) > 6.3 then h = math.rad(h) end
        return nx, ny, nz, h
    end
    function B.calcada(x: number, y: number, z: number, raio: number): (number?, number, number) -- lugar de pe
        for k = 1, 2 do
            buffer.fill(b3, 0, 0)
            local ok, r = nat("PATH::GET_SAFE_COORD_FOR_PED", "v3,b,buf,i32->b", x, y, z, k == 1, b3, 14)
            if ok and r == true then
                local a, b, c = buffer.readf32(b3, 0), buffer.readf32(b3, 4), buffer.readf32(b3, 8)
                if abs(b - y) > raio then b, c = c, buffer.readf32(b3, 16) end
                if dist(a, b, x, y) < raio and abs(c - z) < 14 then return a, b, c end
            end
        end
        return nil, 0, 0
    end
    function B.a_vista(x: number, y: number, z: number, r: number?): boolean -- a camera enxerga este ponto?
        local ok, v = nat("CAMERA::IS_SPHERE_VISIBLE", "v3,f32->b", x, y, z + 0.9, r or 1.2)
        return not ok or v == true
    end

    -- lugares do mapa por tipo: cafe, comida, bar, bebidas, mercado, posto, praca, igreja, hospital
    local mapa: any = nil
    function B.lugares(tipo: string): { any }
        if not mapa then
            mapa = {}
            local ok, D = pcall(require, "leonida_dados")
            for _, texto in ipairs(if ok and type(D) == "table" then { (D :: any).lugares or "", (D :: any).marcos or "" } else {}) do
                for linha in string.gmatch(texto, "[^\n]+") do
                    local t, x, y, nome = string.match(linha, "^(%a+)|(%-?[%d%.]+)|(%-?[%d%.]+)|(.*)$")
                    if t then
                        mapa[t] = mapa[t] or {}
                        table.insert(mapa[t], { x = tonumber(x), y = tonumber(y), nome = nome })
                    end
                end
            end
        end
        return mapa[tipo] or {}
    end
    function B.perto_de(tipo: string, x: number, y: number, raio: number): (any, number) -- o mais perto
        local melhor, dm = nil, raio
        for _, l in ipairs(B.lugares(tipo)) do
            local d = dist(l.x, l.y, x, y)
            if d < dm then melhor, dm = l, d end
        end
        return melhor, dm
    end

    -- nada entre dois pontos? (paredes, carros e objetos; quem joga nao conta)
    local s1, s2, s3, s4 = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
    function B.livre(x1: number, y1: number, z1: number, x2: number, y2: number, z2: number): boolean
        local ok, h = nat("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x1, y1, z1, x2, y2, z2, 1 + 2 + 16, eu.jog, 7)
        if not ok or type(h) ~= "number" or h == 0 then return false end
        buffer.fill(s1, 0, 0)
        local ok2, st = nat("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->i32", h, s1, s2, s3, s4, false)
        return ok2 and st == 2 and buffer.readu32(s1, 0) == 0
    end
    -- o contrario certo de B.livre: so diz que sim se o raio bateu mesmo em alguma coisa (raio que falhou nao tapa nada)
    function B.tapado(x1: number, y1: number, z1: number, x2: number, y2: number, z2: number): boolean
        buffer.writeu32(s1, 0, 0)
        return not B.livre(x1, y1, z1, x2, y2, z2) and buffer.readu32(s1, 0) ~= 0
    end

    -- que piso ha neste ponto: "grama", "terra", "areia", "duro"... (nil = nada ali ou material sem nome)
    local s5 = buffer.create(64)
    local PISO_DE: any = nil
    function B.piso(x: number, y: number, z: number): string?
        if PISO_DE == nil then
            local ok, t = pcall(require, "leonida_piso")
            PISO_DE = if ok and type(t) == "table" then t else {}
        end
        local ok, h = nat("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x, y, z + 1.2, x, y, z - 1.2, 1 + 16, eu.jog, 7)
        if not ok or type(h) ~= "number" or h == 0 then return nil end
        buffer.fill(s1, 0, 0); buffer.fill(s4, 0, 0)
        local ok2, st = nat("SHAPETEST::GET_SHAPE_TEST_RESULT_INCLUDING_MATERIAL", "i32,buf,buf,buf,buf,buf->i32", h, s1, s2, s3, s4, s5)
        if not ok2 or st ~= 2 or buffer.readu32(s1, 0) == 0 then return nil end
        return PISO_DE[buffer.readu32(s4, 0)]
    end

    -- ------------------------------------------------------------------ o que ha em volta de um ponto
    -- tipo: "gente" (pessoas e bichos), "carro" ou "objeto" (objeto: no maximo 3 m). Rua cheia: olha so os mais perto
    local TIPO: { [string]: number } = { gente = 1, carro = 2, objeto = 3 }
    local okp, criar_perto = pcall(require, "leonida_perto")
    local Perto: any = if okp and type(criar_perto) == "function" then criar_perto(nat, { agora = function() return B.agora end, eu = eu, onde = B.onde })
        else { listar = function(): ({ string }, number) return {}, 0 end, do_modelo = function(): ({ string }, string?) return {}, nil end }
    function B.listar(tipo: string, x: number, y: number, z: number, raio: number, maximo: number?): { string }
        return (Perto.listar(TIPO[tipo], x, y, z, raio, maximo or 24))
    end
    -- momento cego (dura 1 s): a ultima lista pode nao ter mostrado todos; "vazio" so diz sim com certeza; quem decide uma vez so espera o "cego" passar
    function B.as_cegas(): boolean return Perto.as_cegas == true end
    function B.vazio(tipo: string, x: number, y: number, z: number, raio: number): boolean return Perto.vazio == nil or Perto.vazio(TIPO[tipo], x, y, z, raio) end
    function B.cego(): boolean return Perto.cego ~= nil and Perto.cego() end

    -- Procura em volta as coisas de uma lista de modelos (caixa de correio, poste, maquina...), da mais perto a mais longe.
    -- Uma lista grande de objetos pode fechar o jogo, e o comando que devolve o objeto pelo modelo so olha perto (medido em
    -- 24 e 26/12/2026). O que o jogo responde certo e "existe um desses ate r metros daqui?": divide a area em quatro, e em quatro
    -- de novo, sempre pelo pedaco mais perto, ate um quadrado de uns 4 m; ali a lista pequena diz qual e.
    local busca: any = nil
    local FUNDO = 2.05 -- meio lado do menor quadrado, m
    local EXISTE = "OBJECT::DOES_OBJECT_OF_TYPE_EXIST_AT_COORDS"
    function B.procurando(): boolean return busca ~= nil end
    function B.procurar(modelos: { string }, x: number, y: number, z: number, raio: number, pronto: ({ any }, any) -> (), maximo: number?, limite: number?): boolean -- limite = segundos de procura (20)
        if busca then return false end
        busca = { fila = {}, x = x, y = y, raio = raio, achados = {}, pronto = pronto, maximo = maximo or 8, ate = B.agora + (limite or 20), n = 0, vazios = 0 }
        for _, nome in ipairs(modelos) do
            local c = B.codigo(nome)
            if c then table.insert(busca.fila, { c = c, nome = nome, x = x, y = y, z = z, m = raio, d = 0 }) end
        end
        return true
    end
    local function ver_ali(b: any, q: any)
        local viu = false
        for _, h in ipairs(Perto.listar(3, q.x, q.y, q.z + 0.3, 3, 60)) do
            if existe(h) and B.modelo(h) == string.upper(q.c) then
                viu = true
                local x, y, z = onde(h)
                local d = if x then dist(x, y, b.x, b.y) else math.huge
                local ja = d > b.raio
                for _, a in ipairs(b.achados) do if not ja and a.nome == q.nome and abs(a.x - x) + abs(a.y - y) + abs(a.z - z) < 0.1 then ja = true end end
                if not ja then -- so o lugar: a alca de um objeto do cenario vale por um instante
                    local ok, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
                    table.insert(b.achados, { x = x, y = y, z = z, r = if ok and type(r) == "number" then r else 0, d = d, nome = q.nome })
                end
            end
        end
        if not viu then b.vazios += 1 end -- o jogo disse que ha um ali, mas ele nao esta na altura da rua
    end
    local function cuidar_busca()
        local b = busca
        if B.cego() then return end
        for _ = 1, 9 do
            local k = 0
            for i, p in ipairs(b.fila) do if k == 0 or p.d < b.fila[k].d then k = i end end
            if k == 0 or #b.achados >= b.maximo or B.agora > b.ate then
                busca = nil
                table.sort(b.achados, function(p: any, q: any) return p.d < q.d end)
                b.pronto(b.achados, b)
                return
            end
            local q = b.fila[k]
            b.n += 1
            b.fila[k] = b.fila[#b.fila]
            b.fila[#b.fila] = nil
            -- pedaco pequeno: na altura do chao dali; se nao houver nada, na altura de antes (maquina debaixo de um toldo)
            local z = if q.m < 8 then B.chao(q.x, q.y, q.z + 5) or q.z else q.z
            local r = q.m * 1.4143 + (if q.m > 8 then 3 else 1)
            local ok, tem = nat(EXISTE, "v3,f32,u64,b->b", q.x, q.y, z, r, q.c, false)
            if ok and tem ~= true and abs(z - q.z) > 1.2 then z = q.z; ok, tem = nat(EXISTE, "v3,f32,u64,b->b", q.x, q.y, z, r, q.c, false) end
            q.z = z
            if ok and tem == true then
                if q.m <= FUNDO then ver_ali(b, q)
                else
                    local m = q.m / 2
                    for i = 0, 3 do
                        local x, y = q.x + (if i % 2 == 0 then -m else m), q.y + (if i < 2 then -m else m)
                        local d = dist(max(abs(x - b.x) - m, 0), max(abs(y - b.y) - m, 0), 0, 0)
                        if d <= b.raio then table.insert(b.fila, { c = q.c, nome = q.nome, x = x, y = y, z = q.z, m = m, d = d }) end
                    end
                end
            end
        end
    end
    B._buscar = function() if busca then B.parte("busca", cuidar_busca) end end

    -- beira de uma rua perto de voce, longe da vista: { x, y, z, r = rumo da rua, rx, ry, rz = ponto da pista }
    function B.beira(a: number, b: number, lado: number, visivel: boolean?): any
        for _ = 1, 5 do
            local ang, r = math.random() * 2 * math.pi, a + math.random() * (b - a)
            local rx, ry, rz, rh = B.estrada(eu.x + math.cos(ang) * r, eu.y + math.sin(ang) * r, eu.z)
            if rx and dist(rx, ry, eu.x, eu.y) > a * 0.7 and dist(rx, ry, eu.x, eu.y) < b * 1.25 and abs(rz - eu.z) < 14 then
                local x, y = rx + math.cos(rh) * lado, ry + math.sin(rh) * lado
                local z = B.chao(x, y, rz + 2)
                if z and abs(z - rz) < 1.2 and (visivel or not B.a_vista(x, y, z, 5)) and B.vazio("carro", x, y, z, 3.5) then
                    return { x = x, y = y, z = z, r = rh, rx = rx, ry = ry, rz = rz }
                end
            end
        end
        return nil
    end

    local meus: { [string]: string } = {} -- alca -> "ped", "carro" ou "objeto"
    B.meus = meus
    local function meus_h(h: any): boolean return meus[h] ~= nil end
    -- ------------------------------------------------------------------ ordens para pessoas e bichos
    -- quem usa vassoura, rastelo, britadeira, mangueira... tem de estar com ela de verdade: leonida_ferramenta cuida disso
    local F: any = nil
    do
        local okf, criar_f = pcall(require, "leonida_ferramenta")
        if okf and type(criar_f) == "function" then
            F = criar_f({ nat = nat, onde = onde, agora = function() return B.agora end, log = function(t: string) B.log(t) end, chao = B.chao,
                cego = function(): boolean return B.cego() end,
                objetos = function(x: number, y: number, z: number, r: number, n: number) return B.listar("objeto", x, y, z, r, n) end,
                do_modelo = Perto.do_modelo, as_cegas = B.as_cegas,
                vista = function(x: number, y: number, z: number) return dist(x, y, eu.x, eu.y) < 75 and B.a_vista(x, y, z, 1) end })
        end
        B.F = F
    end
    local Passos: any = nil -- a caminhada longa vai em pedacos: assim ninguem pega uma bicicleta de aluguel no meio do servico ou do passeio
    do
        local okc, criar_c = pcall(require, "leonida_passos")
        if okc and type(criar_c) == "function" then Passos = criar_c({ nat = nat, onde = onde, agora = function() return B.agora end }) end
        B.Passos = Passos
    end
    local function outra_ordem(h: any) if F then F.esquecer(h) end; if Passos then Passos.esquecer(h) end end
    function B.cenario(h: any, nome: string, seg: number): boolean
        if Passos then Passos.esquecer(h) end
        if F then return F.cenario(h, nome, seg) end
        return (nat("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", h, JO(nome), floor(seg * 1000), true, 0, -1.0, false))
    end
    -- antes de subir no carro: guarda o que a pessoa usou; devolve quantos segundos esperar (0 = nada para guardar)
    function B.guardar(h: any): number return if F then F.guardar(h) else 0 end
    function B.parar(h: any) outra_ordem(h); nat("TASK::CLEAR_PED_TASKS", "h,b,b->", h, false, false) end
    -- tornado em cima desta pessoa? devolve onde ele esta: ai ninguem passeia nem anda devagar, corre para o outro lado
    function B.ameaca(h: any): (number?, number)
        local E = B.E
        if (E.tornado or 1e6) > 4500 or not E.tx or E.tromba == true then return nil, 0 end
        local x, y = onde(h)
        if x and dist(x, y, E.tx, E.ty) < 480 + 130 * (E.tor_ef or 1) then return E.tx, E.ty end
        return nil, 0
    end
    function B.fugir_de(h: any, px: number, py: number) -- corre para longe do ponto
        local x, y, z = onde(h)
        if not x then return end
        outra_ordem(h)
        local d = max(dist(x, y, px, py), 1)
        nat("TASK::TASK_FLEE_COORD", "h,v3,i32,u64->", h, x + (px - x) / d * 40, y + (py - y) / d * 40, z, 4, "0x0")
    end
    function B.passear(h: any)
        local px, py = B.ameaca(h)
        if px then B.fugir_de(h, px, py); return end
        outra_ordem(h)
        nat("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", h, 40000.0, 0)
    end
    function B.virar(h: any, outro: any, ms: number) outra_ordem(h); nat("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", h, outro, ms, 0.0, 0.0, 0.0) end
    function B.virar_para(h: any, x: number, y: number, z: number, ms: number) outra_ordem(h); nat("TASK::TASK_TURN_PED_TO_FACE_COORD", "h,v3,i32->", h, x, y, z, ms) end
    function B.rumo(x: number, y: number, x2: number, y2: number): number return math.atan2(-(x2 - x), y2 - y) end -- 0 = +Y
    -- a voz da propria pessoa, com as falas do jogo: "oi", "amigo", "obrigado", "tchau", "festa" ou "xinga"
    local FALA = { oi = 0x9C023ECA, amigo = 0x9123729A, obrigado = 0x697B520F, tchau = 0x9AE2B3FC, festa = 0x8A9AE125, xinga = 0xA2BF3AD2 }
    local bfala = buffer.create(0x60)
    function B.falar(h: any, o_que: string, com: any?): boolean
        buffer.fill(bfala, 0, 0)
        buffer.writeu32(bfala, 0x10, FALA[o_que] or FALA.oi)
        buffer.writeu32(bfala, 0x18, 0xFFFFFFFF); buffer.writeu32(bfala, 0x1C, 0xA7D938A5)
        buffer.writeu32(bfala, 0x24, 4); buffer.writeu32(bfala, 0x28, 2)
        if com then buffer.writestring(bfala, 0x2C, com, 16) end
        buffer.writeu32(bfala, 0x40, 2); buffer.writeu32(bfala, 0x44, 0x00010101)
        local ok, r = nat("AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "h,buf->b", h, bfala)
        return ok and r == true
    end
    -- quem veste uniforme (balconista, garcom, policia, seguranca...) esta trabalhando: ninguem mexe
    local okfd, fardas = pcall(require, "leonida_fardas")
    function B.de_farda(h: any): boolean return okfd and type(fardas) == "function" and (fardas :: any)(B.modelo(h)) == true end
    local POLICIA = { [0xA49E591C] = true, [0x11CA4541] = true }
    -- alguem que outro script do mod chamou agora mesmo (quem corre do tornado, quem le o alerta no celular): ninguem mais mexe por alguns segundos
    local ocupados: { [string]: number } = {}
    local n_ocupados = 0
    vise.events.on("leonida:ocupar", function(m)
        if type(m) ~= "table" or m.de == NOME or type(m.quem) ~= "string" then return end
        if ocupados[m.quem] == nil then n_ocupados += 1 end
        ocupados[m.quem] = B.agora + (tonumber(m.seg) or 10)
        if n_ocupados > 120 then
            n_ocupados = 0
            for h, t in pairs(ocupados) do if t < B.agora then ocupados[h] = nil else n_ocupados += 1 end end
        end
    end)
    function B.ocupar(h: any, seg: number) pcall(vise.events.emit, "leonida:ocupar", { quem = h, seg = seg, de = NOME }) end
    -- os tipos que o jogo da as pessoas e aos carros (medido em 25/12/2026): 5 = de um lugar marcado (o onibus da linha), 6 = comum da rua,
    -- 7 e 8 = com dono: de uma missao, de outro mod ou criado por nos
    -- pedestre comum do jogo, a pe, calmo e sem dono: da para pedir algo a ele sem atrapalhar ninguem
    -- ja = true: alguem que ja esta com a gente (na fila, na festa); a pose que ele faz agora fomos nos que pedimos
    function B.comum(h: any, ja: boolean?): boolean
        if h == eu.jog or meus_h(h) or not valido(h) or (ocupados[h] or -1e9) > B.agora then return false end
        local ok, tipo = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", h)
        if not ok or tipo ~= 6 or not sim("PED::IS_PED_ON_FOOT", h) or not sim("PED::IS_PED_HUMAN", h) or sim("ENTITY::IS_ENTITY_DEAD", h) then return false end
        if sim("PED::IS_PED_FLEEING", h) or sim("PED::IS_PED_RAGDOLL", h) then return false end
        local ok2, briga = nat("PED::IS_PED_IN_COMBAT", "h,h->b", h, B.NADA)
        if ok2 and briga == true then return false end
        if ja then return true end
        -- quem ja esta fazendo alguma coisa (sentado, no balcao, varrendo), quem tem dono e quem trabalha fica em paz
        if sim("ENTITY::IS_ENTITY_A_MISSION_ENTITY", h) then return false end
        local ok3, usa = nat("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", h, false)
        if ok3 and usa == true then return false end
        local ok4, grupo = nat("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h)
        if ok4 and POLICIA[grupo] then return false end
        return not B.de_farda(h)
    end
    function B.ir(h: any, x: number, y: number, z: number, v: number) -- desviando das coisas; 1 = andando, 2 = correndo
        outra_ordem(h)
        if v < 2 and B.ameaca(h) then v = 2 end
        if Passos then Passos.ir(h, x, y, z, v); return end
        nat("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", h, x, y, z, v, NADA, false, 0, -1.0)
    end
    local RETO = { [1] = "0xFFFFFFFF3F800000", [2] = "0xFFFFFFFF40000000" }
    local bret = buffer.create(4)
    function B.ir_reto(h: any, x: number, y: number, z: number, v: number, rumo: number?) -- rumo: para onde olhar ao chegar (nil = tanto faz)
        outra_ordem(h)
        buffer.writef32(bret, 0, rumo or 40000)
        nat("TASK::TASK_GO_STRAIGHT_TO_COORD", "h,v3,u64,u64,u64,u64,u64,u64,u64,u64->", h, x, y, z, RETO[v] or RETO[1], "0x0", string.format("0x00000000%08X", buffer.readu32(bret, 0)),
            "0x0", "0x0", "0x0", "0x0", "0x0")
    end

    -- ------------------------------------------------------------------ criar: um pedido por vez
    local elenco: any = nil
    do
        local ok, D = pcall(require, "npc_director")
        if ok and type(D) == "table" and type(D.Director) == "table" then
            local ok2, d = pcall(D.Director.new, { auto_cleanup_on_unload = false, default_cleanup_mode = "delete", prune_dead_on_tick = false })
            elenco = if ok2 then d else nil
        end
        if not elenco then log("biblioteca npc_director nao encontrada: esta parte fica desligada") end
    end
    B.elenco = elenco
    local ref = buffer.create(16)
    local function soltar_de_vez(h: string)
        buffer.writestring(ref, 0, h, 16)
        nat("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", ref)
    end
    -- Carro feito pelo caminho comum do launcher nasce sem dono: nada o devolve nem apaga, e o jogo so aceita 100 carros
    -- (depois disso ele fecha). A peca LeonidaMotor (plugins) cria pelo caminho das missoes, com dono. Sem ela, o mod
    -- faz poucos carros e reaproveita os que ja foram embora (garagem).
    local motor = { tem = false, vezes = 0, prox = 0.0, n = 0, chegou = nil :: any, avisou = -1e9 }
    B.motor = motor
    local sem_dono: { [string]: string } = {} -- carro feito sem a peca -> modelo
    local garagem: { any } = {}
    function B.vaga(n: number): boolean -- cabem mais n carros no limite do jogo, com folga para as missoes?
        local ok, r = nat("MISC::_CAN_RESERVE_SCRIPT_ENTITIES", "i32->b", n + 25)
        return not ok or r == true
    end
    local function tem_gente(h: string): boolean
        for banco = -1, 2 do
            local ok, p = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", h, banco)
            if ok and valido(p) then return true end
        end
        return false
    end
    local function soltar_carro(h: string)
        if sem_dono[h] then table.insert(garagem, { h = h, modelo = sem_dono[h] }); sem_dono[h] = nil; return end
        buffer.writestring(ref, 0, h, 16)
        nat("ENTITY::SET_VEHICLE_AS_NO_LONGER_NEEDED", "buf->", ref)
    end
    -- devolve para o jogo cuidar (ele apaga sozinho quando voce se afasta)
    function B.soltar(h: any)
        local t = meus[h]
        meus[h] = nil
        if F and t == "ped" then F.sumiu(h) end
        if t == "ped" then elenco:release(h) elseif t and existe(h) then if t == "carro" then soltar_carro(h) else soltar_de_vez(h) end end
    end
    function B.apagar(h: any)
        local t = meus[h]
        meus[h] = nil
        if t == "ped" then if F then F.sumiu(h, true) end; elenco:delete(h); return end
        if t == nil or not existe(h) then return end
        if t == "carro" and (sem_dono[h] or h == eu.carro or tem_gente(h)) then soltar_carro(h); return end -- apagar com gente dentro derruba o jogo
        nat("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
        buffer.writestring(ref, 0, h, 16)
        if t == "carro" then nat("VEHICLE::DELETE_VEHICLE", "buf->", ref) else nat("OBJECT::DELETE_OBJECT", "buf->", ref) end
    end
    -- apaga aos poucos (0,8 s), para nada desaparecer de repente na sua frente
    local sumindo: { any } = {}
    function B.sumir(h: any)
        if meus[h] then table.insert(sumindo, { h = h, ate = B.agora + 0.8 }) end
    end
    local function passo_sumir()
        for i = #sumindo, 1, -1 do
            local s = sumindo[i]
            local k = (s.ate - B.agora) / 0.8
            if k <= 0 or not meus[s.h] then
                table.remove(sumindo, i)
                B.apagar(s.h)
            else
                nat("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", s.h, floor(255 * k), false)
            end
        end
    end

    local fila: { any } = {}
    local pedido: any = nil
    -- solto: nasce na altura pedida (dentro da agua, por exemplo); oculto: desiste se voce estiver olhando na hora
    function B.pessoa(modelo: string, x: number, y: number, z: number, r: number, pronto: (string?) -> (), solto: boolean?, oculto: boolean?)
        table.insert(fila, { tipo = "ped", nome = modelo, x = x, y = y, z = z, r = r, pronto = pronto, no_ar = solto == true, oculto = oculto == true })
    end
    -- oculto: o modelo leva ate meio segundo para chegar, e a camera pode girar nesse meio tempo: olha de novo na hora de criar (nil = voce ficou olhando para la)
    function B.carro(modelo: string, x: number, y: number, z: number, r: number, pronto: (string?) -> (), oculto: boolean?)
        table.insert(fila, { tipo = "carro", nome = modelo, x = x, y = y, z = z, r = r, pronto = pronto, oculto = oculto == true })
    end
    function B.objeto(modelo: string, x: number, y: number, z: number, pronto: (string?) -> (), oculto: boolean?)
        table.insert(fila, { tipo = "objeto", nome = modelo, x = x, y = y, z = z, r = 0, pronto = pronto, oculto = oculto == true })
    end
    function B.criando(): number return #fila + (if pedido then 1 else 0) end
    function B.esquecer_pedidos() table.clear(fila) end -- o que ja esta sendo criado ainda chega (e o dono decide)

    local function fim_do_pedido(h: string?)
        local p = pedido
        pedido = nil
        if h then meus[h] = p.tipo end
        if p.cod and p.tipo ~= "ped" and not p.id then p.largar = B.agora + 3; table.insert(B._modelos, p) end
        B.parte("pronto", p.pronto, h)
    end
    B._modelos = {} -- modelos a devolver depois que a coisa apareceu
    local function olhando(p: any): boolean -- com folga: a pessoa leva quase meio segundo para aparecer, e a camera gira
        local d = dist(p.x, p.y, eu.x, eu.y)
        return d < 88 and B.a_vista(p.x, p.y, p.z, 1.5 + d * 0.13)
    end
    function B.olhando(x: number, y: number, z: number): boolean return olhando({ x = x, y = y, z = z }) end -- quem e criado ali apareceria na sua frente?
    -- quem acabou de nascer se reconhece por ainda estar invisivel (leonida_recem)
    local okr, criar_recem = pcall(require, "leonida_recem")
    local Recem: any = if okr and type(criar_recem) == "function" then criar_recem({ nat = nat, onde = onde, agora = function() return B.agora end, eu = function() return eu.jog end,
        listar = function(x: number, y: number, z: number, r: number, n: number) return B.listar("gente", x, y, z, r, n) end }) else nil
    B.recem = Recem
    local function ja_e_meu(h: string): boolean return meus[h] ~= nil end
    local function nascer(p: any)
        p.fase = "biblioteca"
        p.fim = max(p.fim, B.agora + 20) -- a biblioteca avisa antes disso
        if not Recem then fim_do_pedido(nil); return end
        p.novo = Recem.pedido(p.x, p.y, p.z, B.codigo(p.nome)) -- quem ja estava ali
        local id = elenco:spawn_async({ model = p.nome, x = p.x, y = p.y, z = p.z, heading = p.r, snap_ground = not p.no_ar, behavior = "none",
            block_non_temp_events = false, mission_entity = true, visible = false, tag = "leonida", search_radius = 8, timeout_ms = 8000,
            async_candidates = function() return Recem.candidatos(p.novo, ja_e_meu) end }, function(h: any)
            if not h then
                Recem.desistir(p.novo)
                if pedido == p and not p.de_novo and not (p.oculto and olhando(p)) then -- as vezes o pedido se perde (5 de 24, medido em 27/12/2026): pede mais uma vez
                    p.de_novo, p.fase, p.em, p.fim = true, "esperar", B.agora + 0.3, B.agora + 12
                    nat("STREAMING::REQUEST_MODEL", "u64->", p.cod)
                    return
                end
            elseif pedido ~= p or (p.oculto and olhando(p)) then elenco:delete(h); h = nil -- demorou, e agora voce esta olhando para la: ela ainda esta invisivel, ninguem ve
            else
                nat("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
                nat("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 255, false)
            end
            if pedido == p then fim_do_pedido(h) end
        end)
        if id == 0 and pedido == p and p.fase == "biblioteca" then fim_do_pedido(nil) end
    end
    -- a peca responde por aviso; quem confirma o recebimento passa a ser o dono do carro
    pcall(vise.events.on, "leonida:motor:aqui", function(d: any)
        if type(d) == "table" then motor.tem, motor.vezes = d.carros == true, 99 end
    end)
    pcall(vise.events.on, "leonida:motor:pronto", function(d: any)
        local p = pedido
        if type(d) ~= "table" or not p or p.id == nil or d.id ~= p.id then return end -- nao e meu, ou demorou demais: a peca mesma apaga
        pcall(vise.events.emit, "leonida:motor:recebi", { id = d.id })
        motor.chegou = d
    end)
    local function alca(d: any): string? -- os dois numeros da peca viram a referencia que os comandos usam
        if type(d) ~= "table" or type(d.a) ~= "string" or type(d.b) ~= "string" then return nil end
        local b = buffer.create(16)
        for k, t in ipairs({ d.a, d.b }) do
            buffer.writeu32(b, (k - 1) * 8, tonumber(string.sub(t, 9, 16), 16) or 0)
            buffer.writeu32(b, (k - 1) * 8 + 4, tonumber(string.sub(t, 1, 8), 16) or 0)
        end
        return buffer.tostring(b)
    end
    local function sem_vaga(p: any)
        if B.agora - motor.avisou > 60 then motor.avisou = B.agora; log("o jogo ja esta cheio de carros: deixo o " .. p.nome .. " para depois") end
        fim_do_pedido(nil)
    end
    local function da_garagem(p: any): string? -- sem a peca: um carro nosso que ja foi embora volta a trabalhar
        for i = #garagem, 1, -1 do
            local g = garagem[i]
            local x, y, z = onde(g.h)
            if not x or not existe(g.h) then table.remove(garagem, i)
            elseif g.modelo == p.nome and dist(x, y, eu.x, eu.y) > 120 and not B.a_vista(x, y, z, 4) and not tem_gente(g.h) then
                table.remove(garagem, i)
                nat("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", g.h, p.x, p.y, p.z + 0.6, false, false, false, 0)
                nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", g.h, p.r)
                nat("VEHICLE::SET_VEHICLE_FIXED", "h->", g.h)
                sem_dono[g.h] = g.modelo
                return g.h
            end
        end
        return nil
    end
    -- O que ja estava no lugar antes de a coisa nascer, e quem nasceu. Carro e gente tem sempre a mesma alca; objeto do cenario
    -- ganha outra a cada pergunta (medido em 24/12/2026): esse se reconhece pelo lugar, senao o mod pegaria (e apagaria) um
    -- cone igual que ja era do mapa. A lista do jogo as vezes nao mostra um objeto que acabou de nascer (26/12/2026): por isso
    -- a pergunta pelo modelo, que acha todos, vem junto (Perto.do_modelo).
    local function lugar(p: any, h: string): any -- { alca, x, y, z } se for do modelo e nao for nosso
        if meus[h] or B.modelo(h) ~= string.upper(p.cod) then return nil end
        local x, y, z = onde(h)
        return if x then { h, x, y, z } else nil
    end
    local function em_volta(p: any): { any }
        local l = {}
        for _, h in ipairs(if p.tipo == "carro" then B.listar("carro", p.x, p.y, p.z, 9, 16) else B.listar("objeto", p.x, p.y, p.z, 2.5, 60)) do
            local q = lugar(p, h)
            if q then table.insert(l, q) end
        end
        return l
    end
    local function ja_estava(p: any, q: any): boolean
        for _, a in ipairs(p.antes) do
            if a[1] == q[1] or (p.tipo ~= "carro" and abs(a[2] - q[2]) + abs(a[3] - q[3]) + abs(a[4] - q[4]) < 0.05) then return true end
        end
        return false
    end
    local function antes_de_nascer(p: any): { any }
        local l = em_volta(p)
        if p.tipo ~= "carro" then
            for _, h in ipairs(Perto.do_modelo(p.cod, p.x, p.y, p.z, 2.5)) do
                local q = lugar(p, h)
                if q then table.insert(l, q) end
            end
        end
        return l
    end
    local function achar_novo(p: any): string?
        if p.tipo ~= "carro" then
            local _, h = Perto.do_modelo(p.cod, p.x, p.y, p.z, 1.5, function(k: string): boolean
                local q = lugar(p, k)
                return q ~= nil and not ja_estava(p, q)
            end)
            if h then return h end
        end
        local melhor: string?, perto = nil, math.huge
        for _, q in ipairs(em_volta(p)) do
            local d = dist(q[2], q[3], p.x, p.y)
            if d < perto and not ja_estava(p, q) then melhor, perto = q[1], d end
        end
        return melhor
    end
    -- pedido aceito que nao apareceu a tempo: se o objeto chegar depois, ninguem mais espera por ele e ele ficaria no mundo
    local atrasados: { any } = {}
    local function passo_atrasados()
        for i = #atrasados, 1, -1 do
            local p = atrasados[i]
            if B.agora > p.desiste then table.remove(atrasados, i)
            elseif B.agora >= p.em and not (pedido and pedido.cod == p.cod and dist(pedido.x, pedido.y, p.x, p.y) < 4) then
                p.em = B.agora + 1
                local h = achar_novo(p)
                if h then
                    table.remove(atrasados, i)
                    meus[h] = p.tipo
                    B.apagar(h)
                    log(p.nome .. " chegou tarde demais: guardado")
                end
            end
        end
    end
    local function passo_pedidos()
        for i = #B._modelos, 1, -1 do
            local m = B._modelos[i]
            if B.agora >= m.largar then table.remove(B._modelos, i); nat("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", m.cod) end
        end
        if #atrasados > 0 then passo_atrasados() end
        if Recem and #Recem.atrasados > 0 then
            Recem.passo(function(h: string) elenco:delete(h); log("uma pessoa chegou tarde demais: apagada, para nao sobrar invisivel na rua") end, ja_e_meu)
        end
        if pedido == nil then
            pedido = table.remove(fila, 1)
            if pedido == nil then return end
            local p = pedido
            p.em, p.fim, p.antes, p.fase = B.agora, B.agora + 12, {}, "modelo"
            p.cod = B.codigo(p.nome)
            if p.cod == nil or (p.oculto and olhando(p)) then fim_do_pedido(nil); return end
            if p.tipo == "ped" then
                if not elenco then fim_do_pedido(nil); return end
                if p.oculto then -- o modelo chega antes; a pessoa so aparece com a camera virada para outro lado
                    p.fase = "esperar"
                    nat("STREAMING::REQUEST_MODEL", "u64->", p.cod)
                else nascer(p) end
            elseif p.tipo == "carro" then
                if not B.vaga(if motor.tem then 1 else 35) then
                    local h = if motor.tem then nil else da_garagem(p)
                    if h then fim_do_pedido(h) else sem_vaga(p) end
                    return
                end
                if motor.tem then
                    motor.n += 1
                    motor.chegou = nil
                    p.id, p.fase, p.fim = NOME .. ":" .. motor.n, "motor", B.agora + 24
                    pcall(vise.events.emit, "leonida:motor:pedir", { id = p.id, modelo = p.cod, x = p.x, y = p.y, z = p.z + 0.5, r = p.r })
                    return
                end
                local h = da_garagem(p)
                if h then fim_do_pedido(h); return end
                nat("STREAMING::REQUEST_MODEL", "u64->", p.cod)
            else
                p.fase = "pedir"
            end
            return
        end
        local p = pedido
        if p.fase == "motor" and motor.chegou then
            local d = motor.chegou
            motor.chegou = nil
            local h = if d.ok == true then alca(d) else nil
            if not h and d.motivo then log("carro nao criado (" .. p.nome .. "): " .. tostring(d.motivo)) end
            fim_do_pedido(if h and existe(h) then h else nil)
            return
        end
        if B.agora > p.fim then
            if p.tipo == "objeto" and p.fase == "achar" then p.em, p.desiste = B.agora + 1, B.agora + 40; table.insert(atrasados, p) end
            fim_do_pedido(nil)
            return
        end
        if p.fase == "biblioteca" or p.fase == "motor" or B.agora < p.em then return end
        p.em = B.agora + 0.15
        if p.fase == "esperar" then
            local ok, r = nat("STREAMING::HAS_MODEL_LOADED", "u64->b", p.cod)
            if (ok and r == true) or p.fim - B.agora < 8 then
                if p.oculto and olhando(p) then
                    if p.fim - B.agora < 7 then fim_do_pedido(nil) end
                    return
                end
                table.insert(B._modelos, { cod = p.cod, largar = B.agora + 9 })
                nascer(p)
            end
        elseif p.fase == "modelo" then
            local ok, r = nat("STREAMING::HAS_MODEL_LOADED", "u64->b", p.cod)
            if ok and r == true then p.fase = "pedir" end
        elseif p.fase == "pedir" then
            if p.oculto and olhando(p) then
                if p.fim - B.agora < 7 then fim_do_pedido(nil) end
                return
            end
            local ok, r
            if p.tipo == "carro" and B.cego() then return end -- sem saber quem ja esta ali, um carro igual da rua passaria por nosso
            p.antes = antes_de_nascer(p)
            if p.tipo == "carro" then
                ok, r = nat("VISE::_CREATE_VEHICLE", "u64,v3,f32->i32", p.cod, p.x, p.y, p.z + 0.5, p.r)
            else
                ok, r = nat("VISE::_CREATE_OBJECT", "u64,v3,b->i32", p.cod, p.x, p.y, p.z, false)
            end
            if ok and r == 1 then p.fase = "achar" elseif not ok or r == -1 then fim_do_pedido(nil) end
        elseif p.fase == "achar" then
            local h = achar_novo(p)
            if h then
                nat("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
                if p.tipo == "carro" then sem_dono[h] = p.nome end
                fim_do_pedido(h)
            end
        end
    end

    -- ------------------------------------------------------------------ efeitos do jogo (fumaca, fogo, faisca...)
    local SEMPRE = { code_core = true, core = true, ent_core = true, ent_core_amb = true, ent_kit = true, exp_core = true, fire_core = true, veh_core = true, weap_core = true }
    local lacos: { [number]: boolean } = {}
    function B.fx_pronto(asset: string): boolean -- pede o pacote do efeito e diz se ja chegou
        if SEMPRE[asset] then return true end
        local ok, tem = nat("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", JO(asset))
        if ok and tem == true then return true end
        if ok then nat("STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", JO(asset)) end
        return false
    end
    function B.estalo(asset: string, nome: string, x: number, y: number, z: number, esc: number, rumo: number?) -- toca uma vez
        nat("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", JO(asset))
        nat("GRAPHICS::_TRIGGER_PARTICLE_FX_NON_LOOPED_AT_COORD", "u32,v3,v3,f32,b,b,b,b,i32->i32", JO(nome), x, y, z, 0, 0, rumo or 0, esc, false, false, false, false, 0)
    end
    function B.evo(id: number, nome: string, v: number) nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_EVOLUTION", "i32,u32,f32,b->", id, JO(nome), v, false) end
    local function novo_laco(ok: boolean, id: any, corte: number?, evo: any): number?
        if not ok or type(id) ~= "number" or id == 0 then return nil end
        lacos[id] = true
        if corte then nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_FAR_CLIP_DIST", "i32,f32->", id, corte) end
        for nome, v in pairs(evo or {}) do B.evo(id, nome, v) end
        return id
    end
    function B.laco(asset: string, nome: string, x: number, y: number, z: number, rumo: number, esc: number, corte: number?, evo: any): number? -- fica ate fim_laco
        nat("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", JO(asset))
        local ok, id = nat("GRAPHICS::_START_PTFX_LOOPED_AT_COORD", "u32,v3,v3,f32,b,b,b,b,i32->i32", JO(nome), x, y, z, 0, 0, rumo, esc, false, false, false, false, 0)
        return novo_laco(ok, id, corte, evo)
    end
    function B.laco_em(h: any, asset: string, nome: string, ox: number, oy: number, oz: number, esc: number, corte: number?, evo: any, inclina: number?): number? -- preso num carro, objeto ou pessoa; inclina = -90 leva para a frente o que sobe
        nat("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", JO(asset))
        local ok, id = nat("GRAPHICS::_START_PTFX_LOOPED_ON_ENTITY", "u32,h,v3,v3,f32,b,b,b,b,i32->i32", JO(nome), h, ox, oy, oz, inclina or 0, 0, 0, esc, false, false, false, false, 0)
        return novo_laco(ok, id, corte, evo)
    end
    function B.fim_laco(id: number?, ja: boolean?)
        if not id or not lacos[id] then return end
        lacos[id] = nil
        nat("GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32,b->", id, false) -- o que ja saiu termina de subir
        if ja then nat("GRAPHICS::REMOVE_PARTICLE_FX", "i32,b->", id, false) end
    end

    -- ------------------------------------------------------------------ sons no espaco (quem ouve e a camera)
    local ouvir_ate, ouviu, graus = 0.0, -1.0, false
    local function ouvir()
        if ouviu == B.agora then return end
        ouviu = B.agora
        local ok, x, y, z = nat("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
        local ok2, _, _, rz = nat("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        if not ok or not ok2 or type(x) ~= "number" or type(rz) ~= "number" then x, y, z, rz = eu.x, eu.y, eu.z, 0 end
        if abs(rz) > 3.3 then graus = true end
        pcall(vise.audio.listener, x, y, z, if graus then math.rad(rz) else rz)
    end
    function B.tocar(arq: string, x: number, y: number, z: number, vol: number, perto: number, longe: number): number?
        if B.E.sons == false or vol < 0.02 then return nil end
        ouvir_ate = B.agora + 25
        ouvir()
        local ok, som = pcall(vise.audio.play_at, "leonida_viva/sons/" .. arq .. ".wav", x, y, z, { volume = min(vol, 4), near = perto, far = longe })
        return if ok and type(som) == "number" then som else nil
    end

    -- quantos segundos reais dura uma hora do jogo (o leonida_viva le do proprio jogo; normal: 300)
    function B.seg_hora(): number
        local s = tonumber(B.E.seg_hora)
        return if s and s >= 12 then s else 300
    end

    -- ------------------------------------------------------------------ jogador e tempo, uma vez por quadro
    local passar_tempo = require("leonida_relogio")(nat) -- na pausa do jogo o tempo daqui tambem para
    local prox_estado, prox_eu = 0.0, 0.0
    B.agora = passar_tempo()
    -- devolve false quando nao ha o que fazer (sem jogador, pausa, tela de carregamento)
    function B.quadro(): boolean
        local agora, passou, andando = passar_tempo()
        B.agora, B.dt = agora, clamp(passou, 0.001, 0.25)
        if vise.time.clock() >= prox_estado then -- (este no relogio de parede: tambem e ele que conta se o jogo voltou)
            prox_estado = vise.time.clock() + 0.5
            local ok, e = pcall(vise.exports.call, "leonida.estado")
            B.E = if ok and type(e) == "table" then e else {}
            local ok2, s = pcall(vise.exports.call, "leonida.sentidos")
            B.S = if ok2 and type(s) == "table" then s else {}
            if B.E.missao == nil then
                local ok3, m = pcall(vise.story.is_mission_active)
                B.E.missao = ok3 and m == true
            end
        end
        if B.E.parado == true or not andando then return false end
        local ok, jog = nat("PLAYER::PLAYER_PED_ID", "->h")
        if not ok or not valido(jog) then return false end
        eu.jog = jog
        local x, y, z = onde(jog)
        if not x then return false end
        eu.x, eu.y, eu.z = x, y, z
        if B.agora >= prox_eu then
            prox_eu = B.agora + 0.25
            eu.v = B.vel(jog)
            eu.pe = sim("PED::IS_PED_ON_FOOT", jog)
            local okc, c = nat("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", jog, false)
            eu.carro = if okc and valido(c) then c else nil
            local okw, w = nat("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", jog)
            eu.procurado = if okw and type(w) == "number" then w else 0
            if min(B.S.tiro_ha or 1e9, B.S.explosao_ha or 1e9) < 3 or sim("PED::IS_PED_SHOOTING", jog) then eu.tiro = B.agora end
        end
        if motor.vezes < 4 and B.agora >= motor.prox then -- a peca dos carros esta ai?
            motor.vezes += 1
            motor.prox = B.agora + 5
            pcall(vise.events.emit, "leonida:motor:ola", {})
        end
        if elenco then B.parte("elenco", elenco.tick, elenco, B.dt) end
        B.parte("pedidos", passo_pedidos)
        if #sumindo > 0 then passo_sumir() end
        B._buscar()
        if F then B.parte("ferramenta", F.cuidar) end
        if Passos then B.parte("passos", Passos.cuidar) end
        if B.agora < ouvir_ate then ouvir() end
        return true
    end
    -- textos e nomes: no idioma certo e, com o Real Florida Overhaul instalado, com os nomes reais das placas (leonida_nomes)
    local nomes: any = nil
    local function dos_nomes(): any
        if nomes == nil then
            local ok, m = pcall(require, "leonida_nomes")
            nomes = if ok and type(m) == "table" and type(m.nome) == "function" then m else false
        end
        return nomes
    end
    function B.nome(s: string): string local n = dos_nomes(); return if n then n.nome(s, B.E.en == true) else s end
    function B.texto(s: string): string local n = dos_nomes(); return if n then n.texto(s, B.E.en == true) else s end
    function B.T(pt: string, en: string): string return B.texto(if B.E.en == true then en else pt) end
    -- recado na caixa do proprio jogo (ele recusa mais de 255 bytes e quebra de linha); sem ela, legenda
    local ultimo_aviso, ultimo_em = "", -1e9
    function B.aviso(tipo: string, titulo: string, corpo: string, seg: number?): boolean
        if tipo == "tip" then
            local palavra = string.lower(string.match(titulo, "^[^%s]+") or "") -- este tipo de aviso do jogo nao mostra o titulo: ele vai na frente do texto
            if titulo ~= "" and not string.find(string.lower(corpo), palavra, 1, true) then corpo = titulo .. (if string.find(titulo, "[%.!%?]$") then " " else ". ") .. corpo end
        end
        if corpo == ultimo_aviso and B.agora - ultimo_em < (seg or 6) + 2 then return true end -- o mesmo recado ainda na tela: nao repete em outra linha
        ultimo_aviso, ultimo_em = corpo, B.agora
        corpo = string.gsub(corpo, "%c+", " ")
        if #corpo > 250 then
            local fim = 247
            while fim > 200 and bit32.band(string.byte(corpo, fim + 1), 0xC0) == 0x80 do fim -= 1 end
            corpo = string.sub(corpo, 1, fim) .. "..."
        end
        local foi = false
        pcall(function()
            local gu = (vise :: any).gameui
            if gu and gu.available() then foi = gu.notice(tipo, titulo, corpo, nil, seg or 6) and true or false end
        end)
        if not foi then pcall(vise.subtitle.show, corpo, floor((seg or 6) * 1000)) end
        return foi
    end
    local dadas: { [string]: number } = {}
    function B.dica(chave: string, titulo: string, corpo: string, intervalo: number?, seg: number?): boolean -- sem repetir toda hora
        if B.agora - (dadas[chave] or -1e9) < (intervalo or 240) then return false end
        dadas[chave] = B.agora
        B.aviso("tip", titulo, corpo, seg)
        return true
    end

    -- fim: apaga tudo o que e nosso
    function B.encerrar()
        table.clear(fila)
        if F then pcall(F.limpar) end -- ferramentas e pontos de cenario primeiro, com as pessoas ainda aqui
        if Passos then pcall(Passos.limpar) end
        for id in pairs(table.clone(lacos)) do pcall(B.fim_laco, id, true) end
        if motor.tem then pcall(vise.events.emit, "leonida:motor:largar", { de = NOME }) end
        local novo = if motor.chegou and motor.chegou.ok == true then alca(motor.chegou) else nil
        if novo then meus[novo] = "carro" end
        if pedido and pedido.tipo == "objeto" and pedido.fase == "achar" then -- nasceu neste instante, ainda sem dono
            local ok, h = pcall(achar_novo, pedido)
            if ok and h then meus[h] = "objeto" end
        end
        -- primeiro as pessoas, depois os carros: apagar um carro com gente dentro derruba o jogo
        if elenco then pcall(elenco.cleanup, elenco, "delete") end
        if elenco and Recem then -- pedida ha um instante: ja esta no mundo, mas a biblioteca ainda nao a entregou
            if pedido and pedido.tipo == "ped" and pedido.novo then table.insert(Recem.atrasados, pedido.novo) end
            for _, q in ipairs(Recem.atrasados) do
                local okq, l = pcall(Recem.candidatos, q, ja_e_meu)
                if okq then for _, h in ipairs(l) do pcall(elenco.delete, elenco, h) end end
            end
        end
        for h, t in pairs(table.clone(meus)) do if t ~= "ped" then pcall(B.apagar, h) end end
        table.clear(meus)
    end
    return B
end
