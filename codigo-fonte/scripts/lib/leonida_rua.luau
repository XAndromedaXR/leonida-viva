-- Leonida Viva: carros de servico no transito (24/12/2026).
-- Onde encostar (junto ao meio-fio, do lado certo, no sentido da mao), de onde sair, como chegar respeitando sinal e
-- gente, como parar reto junto a calcada e como ir embora. Usada por todas as equipes que chegam de carro.
--   local R = require("leonida_rua")(B)
--   local vaga = R.encosta(x, y, z, "boxville")           -- { x, y, z, r, meia, comp, cauda, antes } (nil = sem rua), longe das esquinas
--   local tras = R.atras(vaga, 10, "burrito")             -- vaga 10 m atras, na mesma rua e no mesmo sentido
--   local x, y, z, r, andou = R.saida(vaga)               -- ponto de rua, longe da vista, de onde o carro vem, a quantos metros
--   local boa = R.caminho(pedido, x, y, z, vaga, andou)   -- pelas ruas, da para vir de la sem dar uma volta enorme? (nil = ainda calculando)
--   local v = R.viagem(carro, motorista, vaga, { vel = 11, sirene = false })
--   R.cuidar(v)  -> "indo" | "parou" | "nao deu"          -- varias vezes por segundo
--   R.embora(motorista, carro)
return function(B: any): any
    local nat, eu, dist, clamp, sim = B.nat, B.eu, B.dist, B.clamp, B.sim
    local sin, cos, pi, abs, max, min, rand = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.random
    local R: any = {}
    -- como o transito do jogo dirige: para no sinal, para carros e gente, muda de faixa para desviar de quem esta parado
    local CALMO, PRESSA = 0x104083, 0x10403F
    local NA_FAIXA = 0x104033 -- com a sirene, perto do lugar: nao espera o sinal, mas tambem nao passa a fila pela contramao (parava de frente para quem vinha, e a rua fechava dos dois lados; visto em 27/12/2026)
    local function volta(a: number): number return (a + pi) % (2 * pi) - pi end
    R.volta = volta
    function R.rumo_de(h: any): number
        local ok, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
        return if ok and type(r) == "number" then r else 0
    end
    -- metade da largura e do comprimento (o jogo so sabe o tamanho depois de carregar o modelo uma vez)
    local LARGO: { [string]: { number } } = { taco = { 1.31, 4.52 }, mb210 = { 1.52, 4.36 }, tiptruck = { 1.35, 3.49 }, boxville = { 1.31, 3.2 }, mule = { 1.33, 3.31 }, benson = { 1.54, 3.53 }, biff = { 1.63, 4.79 },
        firetruk2 = { 1.6, 4.97 }, ambulance = { 1.57, 3.68 }, towtruck = { 1.59, 3.25 }, burrito = { 1.41, 2.83 }, speedo = { 1.45, 2.85 }, rumpo = { 1.4, 2.83 }, bison1800 = { 1.29, 3.02 } } -- medido no jogo
    function R.tamanho(modelo: string): (number, number)
        local m = B.medidas(modelo)
        if m then return clamp(max(m.x1, -m.x0), 0.8, 1.7), clamp((m.y1 - m.y0) / 2, 1.6, 7) end
        local l = LARGO[modelo]
        if l then return l[1], l[2] end
        return 1.0, 2.5
    end

    -- ------------------------------------------------------------------ o meio-fio
    local bp, bh = buffer.create(32), buffer.create(16)
    -- a beira da rua para quem anda no rumo r (rua de mao unica: sempre a beira direita da mao)
    local function beira(x: number, y: number, z: number, r: number): any
        buffer.fill(bp, 0, 0); buffer.fill(bh, 0, 0)
        local ok, tem = nat("PATH::_GET_POSITION_BY_SIDE_OF_ROAD_USING_HEADING", "v3,f32,buf,buf->b", x, y, z, r, bp, bh)
        if not ok or tem ~= true then return nil end
        local bx, by, bz, g = buffer.readf32(bp, 0), buffer.readf32(bp, 4), buffer.readf32(bp, 8), buffer.readf32(bh, 0)
        if bx ~= bx or g ~= g or (bx == 0 and by == 0) or dist(bx, by, x, y) > 25 then return nil end
        return { x = bx, y = by, z = bz, r = volta(math.rad(g)) } -- o jogo devolve o rumo em graus
    end
    R.beira = beira
    local function na_pista(x: number, y: number, z: number): boolean
        local ok, r = nat("PATH::IS_POINT_ON_ROAD", "v3,h->b", x, y, z, B.NADA)
        return ok and r == true
    end
    R.na_pista = na_pista
    -- o meio-fio de verdade: a "beira" que o jogo da muitas vezes e so a linha da faixa de estacionamento. Procura o degrau da calcada e devolve
    -- a quantos metros da beira ele fica, ou nil (entrada de garagem, rua sem calcada). Medido em seis bairros em 25/12/2026: o degrau
    -- tem quase sempre 15 cm e fica de 0,6 a 5,8 m da beira; em Key Lento nao ha calcada
    function R.calcada(k: any): number?
        local dx, dy = cos(k.r), sin(k.r)
        local t: { any } = {}
        for i = 1, 38 do
            local q = -0.6 + i * 0.2
            t[i] = B.chao(k.x + dx * q, k.y + dy * q, k.z + 1.6) or false
            local a, b, c, d = t[i - 5], t[i - 3], t[i - 1], t[i]
            if a and b and c and d and b - a > 0.07 and b - a < 0.35 and c - a > 0.06 and c - a < 0.5 and d - a > 0.06 then return q - 0.6 end -- sobe e continua em cima
        end
        return nil
    end
    -- a rua e reta por aqui? (cruzamento, rotatoria e retorno nao servem para parar)
    function R.reta(k: any, m: number): boolean
        for _, q in ipairs({ -m, m }) do
            local x, y = k.x - sin(k.r) * q - cos(k.r) * 2, k.y + cos(k.r) * q - sin(k.r) * 2
            if not na_pista(x, y, k.z + 0.3) then return false end
            local nx, ny, _nz, nr = B.estrada(x, y, k.z)
            if nx and dist(nx, ny, x, y) < 18 and abs(sin(nr - k.r)) > 0.24 then return false end
        end
        return true
    end
    -- as esquinas ao longo da rua, pelo mapa do proprio jogo: o no do meio de um cruzamento tem a marca 128. Onde ha sinal, a faixa de pedestre e
    -- a linha de parar ficam de 10 a 28 m dele (medido de cima, em cinco esquinas, em 25/12/2026); sem sinal, e rua pequena, beco ou garagem
    local COM_SINAL, SEM_SINAL = 27, 8
    local bd, bm = buffer.create(8), buffer.create(8)
    local function marcas(x: number, y: number, z: number): number -- do no de rua que esta neste ponto: 64 = rodovia, 128 = meio de um cruzamento, 512 = da a preferencia
        buffer.fill(bm, 0, 0)
        local ok, tem = nat("PATH::GET_VEHICLE_NODE_PROPERTIES", "v3,buf,buf->b", x, y, z, bd, bm)
        return if ok and tem == true then buffer.readu32(bm, 0) else 0
    end
    function R.rodovia(x: number, y: number, z: number): boolean return bit32.band(marcas(x, y, z), 64) ~= 0 end -- pista rapida, alca, viaduto: nao e lugar de servico marcado
    -- com um carro de "meia" largura parado em (x, y, z, r), da para outro passar pela esquerda dele? Tem de haver outra faixa de verdade, de "atras" ate
    -- "frente" metros do meio dele, e chao sem degrau ate la: ha rua de uma faixa so, com canteiro do lado (visto em 25/12/2026: a obra fechou uma delas)
    function R.passagem(x: number, y: number, z: number, r: number, meia: number, atras: number, frente: number, lado: number?, k: number?): (boolean, string?) -- (e por que nao). k = -1: pela direita, tudo espelhado
        local fx, fy, dx, dy = -sin(r), cos(r), cos(r) * (k or 1), sin(r) * (k or 1)
        local ate = -(lado or -(meia + 2.25)) + 0.6
        for _, a in ipairs({ -atras, 2, frente + 5 }) do
            if not na_pista(x + fx * a - dx * ate, y + fy * a - dy * ate, z + 0.3) then return false, string.format("sem pista em %.1f/%.1f", a, -ate) end
        end
        for _, a in ipairs({ -atras * 0.6, 1, frente }) do
            local antes: number? = nil
            for l = meia + 0.3, ate + 0.5, 0.4 do
                local c = B.chao(x + fx * a - dx * l, y + fy * a - dy * l, z + 1.6)
                if c and antes and abs(c - antes) > 0.07 then return false, string.format("degrau de %.2f em %.1f/%.1f", c - antes, a, -l) end
                antes = c or antes
            end
        end
        return true
    end
    function R.esquinas(m: any, de: number, ate: number): { any } -- m = { x, y, z, r } na beira da rua -> { k = metros adiante de m, sinal = tem semaforo? }
        local l: { any }, vistos: { [string]: boolean } = {}, {}
        local fx, fy, dx, dy = -sin(m.r), cos(m.r), cos(m.r), sin(m.r)
        for _, lado in ipairs({ 3, 8 }) do
            for k = de, ate, 7 do
                local nx, ny, nz = B.estrada(m.x + fx * k - dx * lado, m.y + fy * k - dy * lado, m.z)
                local c = if nx then string.format("%.0f %.0f", nx, ny) else ""
                if nx and not vistos[c] then
                    vistos[c] = true
                    if bit32.band(marcas(nx, ny, nz), 128) ~= 0 and abs((nx - m.x) * dx + (ny - m.y) * dy) < 18 then
                        local ok2, fases = nat("PATH::_JUNCTION_GET_NUM_LIGHT_PHASES_AT_COORDS", "v3->i32", nx, ny, nz)
                        table.insert(l, { k = (nx - m.x) * fx + (ny - m.y) * fy, sinal = ok2 and type(fases) == "number" and fases > 0 })
                    end
                end
            end
        end
        return l
    end
    -- quantos metros faltam para o trecho de k - atras a k + adiante ficar fora das esquinas (0 = esta livre)
    local function aperto(esquinas: { any }, k: number, atras: number, adiante: number): number
        local pior = 0.0
        for _, c in ipairs(esquinas) do
            local d = c.k - k
            local falta = (if c.sinal then COM_SINAL else SEM_SINAL) + (if d < 0 then atras else adiante) - abs(d)
            if falta > 0 then pior = max(pior, if c.sinal then falta else falta * 0.5) end
        end
        return pior
    end
    local function na_esquina(esquinas: { any }, k: number, atras: number, adiante: number): boolean -- algum pedaco do carro fica no cruzamento ou na faixa de pedestre? (a linha de parada fica a uns 15 m do meio)
        for _, c in ipairs(esquinas) do
            local d = c.k - k
            if abs(d) - (if d < 0 then atras else adiante) < (if c.sinal then 15 else 5) then return true end
        end
        return false
    end
    function R.longe_da_esquina(k: any, atras: number, adiante: number, rigor: number?): boolean -- ha esse espaco livre em volta do ponto?
        return aperto(R.esquinas(k, -atras - 30, adiante + 30), 0, atras, adiante) <= 12 * (1 - (rigor or 1))
    end
    -- ponto de onibus: o onibus encosta ali de qualquer jeito (veio pela outra faixa e passou por cima dos cones da obra, visto no jogo em 25/12/2026),
    -- e equipe nenhuma para num ponto. Devolve a que distancia de m (metros adiante, com erro de uns 4 m) ha abrigo ou placa deste lado da rua
    local PONTOS = { "prop_am_busstop_02a", "prop_am_busstop_03a", "prop_am_busstop_04a", "prop_am_sign_busstop_02a", "prop_am_sign_busstop_dashound_01a", "prop_am_sign_busstop_hamletroute_01a" }
    function R.pontos_de_onibus(m: any, de: number, ate: number): { number }
        local l: { number } = {}
        local fx, fy, dx, dy = -sin(m.r), cos(m.r), cos(m.r), sin(m.r)
        for k = de, ate, 8 do
            for _, nome in ipairs(PONTOS) do
                local c = B.codigo(nome)
                local ok, tem = nat("OBJECT::DOES_OBJECT_OF_TYPE_EXIST_AT_COORDS", "v3,f32,u64,b->b", m.x + fx * k + dx * 3, m.y + fy * k + dy * 3, m.z, 6.5, c or "0x0", false)
                if ok and tem == true then table.insert(l, k); break end
            end
        end
        return l
    end
    local PARA_ENTRAR, PARA_SAIR = 24, 10 -- metros de rua que o onibus usa antes do ponto, e depois dele
    local function no_ponto(pontos: { number }, k: number, atras: number, adiante: number): boolean
        for _, p in ipairs(pontos) do if p > k - atras - PARA_SAIR and p < k + adiante + PARA_ENTRAR then return true end end
        return false
    end
    function R.livre_de_onibus(m: any, atras: number, adiante: number): boolean return #R.pontos_de_onibus(m, -atras - PARA_SAIR, adiante + PARA_ENTRAR) == 0 end
    -- Um carro parado na faixa que nao vai andar: ficou sem ordem nenhuma (uma viatura do jogo, visto em 26/12/2026), foi largado ali, ou nem motorista tem.
    -- Quem espera um sinal ou a vez tem ordem de andar, mesmo parado e mesmo de longe (medido em 26/12/2026: 48 de 48 motoristas do transito)
    function R.nao_anda(c: any): boolean
        if B.meus[c] or B.vel(c) > 0.4 then return false end
        local ok, ordem = nat("TASK::GET_ACTIVE_VEHICLE_MISSION_TYPE", "h->u32", c)
        return ok and ordem == 0
    end
    -- os que nao andam na faixa da direita, de "de" a "ate" metros adiante de m (na beira da rua) -> lista de metros
    function R.travados(m: any, de: number, ate: number): { number }
        local fx, fy, dx, dy = -sin(m.r), cos(m.r), cos(m.r), sin(m.r)
        local l: { number } = {}
        local a = de + 12
        while true do
            for _, c in ipairs(B.listar("carro", m.x + fx * a - dx * 1.9, m.y + fy * a - dy * 1.9, m.z, 13, 40)) do
                local x, y, z = B.onde(c)
                if x then
                    local ao, la = (x - m.x) * fx + (y - m.y) * fy, (x - m.x) * dx + (y - m.y) * dy
                    if abs(ao - a) <= 12 and la > -3.6 and la < 0.2 and R.nao_anda(c) and na_pista(x, y, z + 0.3) then
                        local ok, h = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", c, -1)
                        if la < -1.4 or (ok and B.valido(h)) then table.insert(l, ao) end -- (vazio e rente a beira: esta estacionado)
                    end
                end
            end
            if a + 12 >= ate then break end
            a += 24
        end
        return l
    end
    local DEPOIS = 31 -- metros, do carro que nao anda ate o meio de uma vaga em que da para chegar: contorna, volta para a faixa e ainda encosta
    -- vaga junto ao meio-fio mais perto de um ponto. rumo: so serve o lado de quem anda para la (carros em fila)
    -- o = { cauda (metros de carro para tras da caixa do modelo), atras (metros que a equipe ocupa atras dele: cones), colado (nao pode ir longe do ponto),
    --       solto (acidente, incendio: para onde for preciso, ate na esquina ou na rodovia),
    --       passa (o servico demora: se for ocupar a faixa, tem de sobrar outra para o transito. Numero = metros a frente do carro que o servico tambem ocupa) }
    function R.encosta(x: number, y: number, z: number, modelo: string, rumo: number?, o: any?): any
        local nx, ny, nz, nr = B.estrada(x, y, z)
        if not nx or B.cego() then return nil end -- (sem ver os carros parados, a vaga ocupada pareceria livre)
        if rumo and cos(nr - rumo) < 0.5 then -- o ponto mais perto e da outra mao: procura o deste lado
            for _, q in ipairs({ { 3, 0 }, { 5, 8 }, { 5, -8 }, { -2, 8 }, { -2, -8 } }) do
                local ax, ay, az, ar = B.estrada(x - cos(rumo) * q[1] - sin(rumo) * q[2], y - sin(rumo) * q[1] + cos(rumo) * q[2], z)
                if ax and cos(ar - rumo) > 0.5 and dist(ax, ay, x, y) < 26 then nx, ny, nz, nr = ax, ay, az, ar; break end
            end
        end
        local m: any, dm = nil, 1e9
        for _, g in ipairs({ 0, pi }) do
            local b = beira(nx, ny, nz, nr + g)
            if b and (rumo == nil or cos(b.r - rumo) > 0.3) then
                local d = dist(b.x, b.y, x, y)
                if d < dm - 0.5 then m, dm = b, d end
            end
        end
        if not (o and o.solto) and R.rodovia(nx, ny, nz) then return nil end
        if not m then
            local r = rumo or nr
            m = { x = nx + cos(r) * 3.4, y = ny + sin(r) * 3.4, z = nz, r = r }
        end
        local fx, fy, dx, dy = -sin(m.r), cos(m.r), cos(m.r), sin(m.r)
        local meia, comp = R.tamanho(modelo)
        local alvo = clamp((x - m.x) * fx + (y - m.y) * fy, -24, 24) -- ao longo da rua, o mais perto do servico
        local recua = meia + 0.15
        local cauda, atras, colado = (o and o.cauda) or 0, (o and o.atras) or 0, o ~= nil and o.colado == true
        local cruz = if o and o.solto then {} else R.esquinas(m, alvo - 58, alvo + 58)
        local onibus = if o and o.solto then {} else R.pontos_de_onibus(m, alvo - 20 - comp - cauda - atras - PARA_SAIR, alvo + 20 + comp + PARA_ENTRAR)
        local travados = if o and (o.passa or o.estaciona) and not o.solto then R.travados(m, alvo - 25 - DEPOIS, alvo + 25 + comp + 6) else {}
        local function ponto(k: number): (number, number) return m.x + fx * k - dx * recua, m.y + fy * k - dy * recua end
        local function serve(k: number): boolean
            for _, q in ipairs({ -comp - cauda, 0, comp }) do
                local px, py = ponto(k + q)
                if not na_pista(px, py, m.z + 0.3) then return false end
            end
            return true
        end
        local function livre(k: number): boolean -- ninguem estacionado ali
            local px, py = ponto(k - cauda / 2)
            for _, c in ipairs(B.listar("carro", px, py, m.z, comp + cauda / 2 + 2.2, 6)) do if not B.meus[c] and B.vel(c) < 0.5 then return false end end
            return true
        end
        -- quem fica parado muito tempo (entrega, mudanca, sorvete, correio, jardim) encosta de verdade no meio-fio e, onde ha faixa de estacionamento
        -- com lugar, para dentro dela. Devolve quanto o lado direito do carro passa da linha da beira (-0,15 = na pista, como os outros) e se a faixa esta ocupada
        local fio: number? = nil -- a quantos metros da beira esta o meio-fio desta rua
        local function encaixe(k: number): (number, boolean)
            if not (o and o.estaciona) then return -0.15, false end
            local function mede(q: number): number? return R.calcada({ x = m.x + fx * (k + q), y = m.y + fy * (k + q), z = m.z, r = m.r }) end
            fio = fio or mede(0) or -1
            if fio < 0 then return -0.15, false end -- rua sem calcada
            if fio >= 1.25 then
                for _, v in ipairs(B.listar("carro", m.x + fx * (k - 3) + dx, m.y + fy * (k - 3) + dy, m.z, comp + 11, 12)) do -- ninguem parado ali, nem no caminho de quem entra e sai
                    local vx, vy = B.onde(v)
                    if vx and not B.meus[v] and B.vel(v) < 0.5 then
                        local ao, la = (vx - m.x) * fx + (vy - m.y) * fy - k, (vx - m.x) * dx + (vy - m.y) * dy
                        if la > -0.4 and la < 5 and ao > -comp - cauda - 9 and ao < comp + 4.6 then return -0.15, true end
                    end
                end
            end
            local c, n = 99.0, 0 -- a calcada pode avancar (esquina, canteiro): vale o ponto mais apertado
            for _, q in ipairs({ -comp - cauda, 0, comp + 0.8, -comp - cauda - 6 }) do
                local w = mede(q)
                if w then c, n = min(c, w), n + 1 end
            end
            return if n < 3 then -0.15 else clamp(c - 0.45, -0.15, 2 * meia + 1.3), false -- sem faixa de estacionamento, so chega mais perto do meio-fio
        end
        -- perto do servico, fora da esquina e sem ninguem estacionado: o que pesar menos
        local function opcao(q: number): any
            local ap = aperto(cruz, alvo + q, comp + cauda + atras, comp)
            return { k = alvo + q, ap = ap, peso = abs(q) * (if colado then 1 else 0.15) + ap * (if colado then 0.35 else 1) }
        end
        local opcoes: { any } = {}
        for i, q in ipairs({ 0, -5, 5, -10, 10, -15, 15, -20, 20, -25, 25 }) do
            if i > (if o and o.estaciona then 11 elseif colado or #cruz == 0 then 5 else 9) or (colado and i > 5) then break end
            table.insert(opcoes, opcao(q))
        end
        table.sort(opcoes, function(a, b) return a.peso < b.peso end)
        local melhor: any, cheia = nil, false
        local quase: { number } = {} -- ninguem parado ali, mas falta espaco para entrar na faixa de estacionamento
        local function avalia(c: any)
            local rx, ry = ponto(c.k)
            if na_esquina(cruz, c.k, comp + cauda, comp) or not (serve(c.k) and R.reta({ x = rx, y = ry, z = m.z, r = m.r }, comp + 5)) then return end
            for _, k in ipairs(travados) do if c.k > k - comp - 6 and c.k < k + DEPOIS then return end end -- logo depois de um carro que nao anda: o caminhao da obra ficou seis minutos preso atras da viatura (visto em 26/12/2026)
            local vazia, ocupada = livre(c.k), false
            c.s, ocupada = encaixe(c.k)
            if vazia and ocupada then table.insert(quase, c.k) end
            c.onibus = no_ponto(onibus, c.k, comp + cauda + atras, comp + ((o and o.passa) or 0))
            c.total = c.peso + (if vazia then 0 else 6) + (if ocupada then 3.3 else 0) + (if c.onibus then 4 else 0) -- um pouco adiante pode haver uma vaga
            if melhor and c.total >= melhor.total then return end
            if o and (o.passa or o.estaciona) and (not vazia or 2 * meia - c.s > 1.1) then -- fica na faixa de rodar: alguem mais passa?
                local w = if vazia then meia - c.s else recua + 2.1
                if not R.passagem(m.x + fx * c.k - dx * w, m.y + fy * c.k - dy * w, m.z, m.r, meia, comp + cauda + atras, comp + (o.passa or 0)) then
                    if o.passa then return end
                    c.total += 5
                    if melhor and c.total >= melhor.total then return end
                end
            end
            melhor, cheia = c, not vazia
        end
        for _, c in ipairs(opcoes) do
            if melhor and c.peso >= melhor.total then break end
            avalia(c)
        end
        if #quase > 1 and melhor and melhor.total > 3.3 then -- duas medidas vizinhas quase couberam: a vaga pode estar entre elas
            table.sort(quase)
            for i = 2, #quase do
                if quase[i] - quase[i - 1] < 5.5 then avalia(opcao((quase[i - 1] + quase[i]) / 2 - alvo)) end
            end
        end
        if not melhor and o and (o.passa or o.estaciona) then return nil end -- so ha curva, esquina ou rua sem passagem: procura outra (os jardineiros pararam numa curva de uma faixa so, visto no jogo em 25/12/2026)
        if melhor and o and o.passa and (melhor.onibus or melhor.ap > 1.5) then return nil end -- servico demorado, e aqui so sobrou o ponto de onibus ou a esquina: procura outra rua
        local k = if melhor then melhor.k else alvo * 0.3
        local s = if melhor and not cheia then melhor.s else -0.15
        recua = if cheia then recua + 2.1 else meia - s -- tudo ocupado: para em fila dupla, ao lado dos estacionados
        local antes = 99.0 -- a quantos metros ficou o ultimo sinal
        for _, c in ipairs(cruz) do if c.sinal and c.k < k then antes = min(antes, k - c.k) end end
        local px, py = ponto(k)
        return { x = px, y = py, z = B.chao(px, py, m.z + 2.5) or m.z, r = m.r, meia = meia, comp = comp, cauda = cauda, antes = antes, aperto = aperto(cruz, k, comp + cauda, comp), bx = m.x + fx * k, by = m.y + fy * k,
            pista = 2 * meia - s, -- quantos metros da faixa de rodar ele ocupa
            entra = if s > 0.6 then s + 0.15 else nil } -- a vaga fica na faixa de estacionamento: quantos metros para a direita de quem roda
    end
    function R.atras(v: any, m: number, modelo: string, o: any?): any
        local x, y = v.x + sin(v.r) * m, v.y - cos(v.r) * m
        local n = R.encosta(x, y, v.z, modelo, v.r, o)
        if n then
            local rec = (v.x - n.x) * -sin(v.r) + (v.y - n.y) * cos(v.r)
            if rec > m * 0.75 and rec < m * 2.2 and abs((v.x - n.x) * cos(v.r) + (v.y - n.y) * sin(v.r)) < 4 then return n end
        end
        if o and o.passa then return nil end -- o servico demora, e ali ninguem passaria
        local meia, comp = R.tamanho(modelo) -- rua sem outra vaga clara: em linha, colado atras
        return { x = x, y = y, z = B.chao(x, y, v.z + 2.5) or v.z, r = v.r, meia = meia, comp = comp, cauda = (o and o.cauda) or 0, antes = max(8, (v.antes or 99) - m) }
    end
    -- lugar de um cone: do meio-fio (o mais longe) ate a ponta do lado do transito (o mais perto do carro)
    function R.lugar_do_cone(v: any, k: number, n: number): (number, number) -- metros para tras do meio do carro, metros para a direita
        local f = if n > 1 then (k - 1) / (n - 1) else 0
        return v.comp + 3.4 + (k - 1) * 2.5, -(v.meia + 0.35) + (v.meia * 2 + 0.1) * f -- deixa livre a traseira, onde a equipe pega e devolve as ferramentas (a 1,8 m eles mesmos derrubavam os cones, visto em 25/12/2026)
    end
    function R.cone(v: any, k: number, n: number, x0: number?, y0: number?, r0: number?): (number, number, number)
        local x, y, r = x0 or v.x, y0 or v.y, r0 or v.r
        local atras, lado = R.lugar_do_cone(v, k, n)
        x, y = x + sin(r) * atras + cos(r) * lado, y - cos(r) * atras + sin(r) * lado
        return x, y, B.chao(x, y, v.z + 2.5) or v.z
    end
    -- cada mao da rua tem os seus proprios pontos no mapa do jogo, e o rumo do ponto e o sentido do transito
    local function na_faixa(nx: number, ny: number, nz: number, r: number): (number?, number, number, number) -- meio da faixa de quem anda no rumo r
        local b = beira(nx, ny, nz, r)
        if not b or cos(b.r - r) < 0.4 then return nil, 0, 0, 0 end -- mao para o outro lado
        return (nx + b.x) / 2, (ny + b.y) / 2, nz, b.r
    end
    local function escondido(x: number, y: number, z: number, r: number): boolean -- na direcao em que voce olha, mas com um predio na frente do carro inteiro (nariz, meio e traseira)
        local ok, cx, cy, cz = nat("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        if not ok or type(cx) ~= "number" then return false end
        for _, p in ipairs({ { 0, 0, 3.2 }, { 5, 0, 3.2 }, { -5, 0, 3.2 }, { 0, 3.6, 1.8 } }) do -- meio, nariz, traseira e o lado em que a equipe nasce
            if not B.tapado(cx, cy, cz, x - sin(r) * p[1] + cos(r) * p[2], y + cos(r) * p[1] + sin(r) * p[2], z + p[3]) then return false end
        end
        return true
    end
    local function serve_saida(x: number, y: number, z: number, r: number, espera: number): boolean
        local d = dist(x, y, eu.x, eu.y)
        if d <= 80 or d >= 330 then return false end
        if not B.vazio("carro", x, y, z, 8) then R.recusa = string.format("ocupado a %.0f m", d); return false end
        if not B.a_vista(x, y, z, 5) or escondido(x, y, z, r) then return d < 290 end
        R.recusa = string.format("a vista a %.0f m, espera %d", d, espera)
        return espera > 12 and d > 190 -- voce olha ha um bom tempo para a rua de onde ele vem: surge bem longe, como o proprio transito do jogo (27/12/2026: o carro queimado ficava no meio da avenida)
    end
    R.serve_saida = serve_saida
    -- de onde o transito chega ate aqui: o ponto anterior da mesma mao; no fim da rua, o da rua que desemboca nela
    local function anterior(x: number, y: number, z: number, r: number): (number?, number, number, number)
        local lado = if rand() < 0.5 then pi / 2 else -pi / 2
        for _, giro in ipairs({ 0, lado * 0.3, -lado * 0.3, lado, -lado }) do -- reto, curva leve, esquina
            local g = r + giro
            for _, passo in ipairs({ 19, 28, 37, 48, 62, 80 }) do
                local nx, ny, nz, nr = B.estrada(x + sin(g) * passo, y - cos(g) * passo, z)
                if nx then
                    local dx, dy = x - nx, y - ny
                    local tras, desvio = dx * -sin(g) + dy * cos(g), abs(dx * cos(g) + dy * sin(g))
                    if tras > 7 and desvio < 4.5 + tras * 0.28 and cos(nr - g) > 0.76 and abs(nz - z) < 2.5 + tras * 0.15 then return nx, ny, nz, nr end
                end
            end
        end
        return nil, 0, 0, 0
    end
    -- de onde o carro vem: volta pelo caminho que o transito faz ate a vaga, ate sair da sua vista
    function R.saida(v: any, espera: number?): (number?, number, number, number, number?)
        local x, y, z, r = v.x, v.y, v.z, v.r
        local andou = 0
        for _ = 1, 13 do
            local nx, ny, nz, nr = anterior(x, y, z, r)
            if not nx then break end
            andou += dist(nx, ny, x, y)
            x, y, z, r = nx, ny, nz, nr
            if andou > 70 then
                local fx, fy, fz, fr = na_faixa(x, y, z, r)
                if fx and dist(fx, fy, v.x, v.y) > 52 and serve_saida(fx, fy, fz, fr, espera or 0) then return fx, fy, fz, fr, andou end -- a rua pode dar a volta e acabar ali do lado
            end
        end
        R.porque = string.format("parou a %.0f m da vaga, em %.0f %.0f rumo %.0f; %s", andou, x, y, math.deg(r), tostring(R.recusa))
        return nil, 0, 0, 0, nil
    end
    -- o caminho que o proprio jogo faria de la ate a vaga. Se for bem mais comprido que o de volta (canteiro no meio, conversao proibida), o
    -- caminhao daria a volta no bairro inteiro e nao chegaria. pedido = {} vazio na primeira vez; pergunta de novo ate vir true ou false
    function R.caminho(pedido: any, x: number, y: number, z: number, v: any, andou: number): boolean?
        if not pedido.em then
            pedido.em = B.agora
            local ok, id = nat("PATH::_SIMULATED_ROUTE_CREATE", "v3,v3->i32", x, y, z, v.x, v.y, v.z)
            pedido.id = if ok and type(id) == "number" and id >= 0 then id else nil
            if not pedido.id then return true end
        end
        local ok, pronta = nat("PATH::SIMULATED_ROUTE_IS_LOADED", "i32->b", pedido.id)
        if ok and pronta ~= true and B.agora - pedido.em < 1.5 then return nil end
        local boa = true
        if ok and pronta == true then
            local ok2, d = nat("PATH::SIMULATED_ROUTE_GET_ETA", "i32->f32", pedido.id)
            if ok2 and type(d) == "number" then pedido.demora = d; boa = d > 1 and d < andou * R.VOLTA + 45 end -- a demora e quase a distancia (0,93 por metro, medido em 38 rotas); 0 = nao achou caminho
        end
        nat("PATH::_SIMULATED_ROUTE_DELETE", "i32->", pedido.id)
        return boa
    end
    R.VOLTA = 1.5

    -- ------------------------------------------------------------------ segurar um carro parado
    -- Medido no jogo em 25/12/2026 (lab_segura, lab_segura2): enquanto uma ordem de frear vale, o jogo ignora a seguinte, e soltar e segurar no mesmo quadro nao
    -- muda nada. Repetindo de 5 em 5 s uma ordem de 6 s, o carro ficava solto entre uma e outra e ia escorregando, ate passar por cima dos cones. Por isso a
    -- ordem nova so vai quando o jogo diz que a velha acabou: assim ele nao anda nem 5 cm. Cada ordem tem hora para acabar no proprio jogo (15 s): ninguem fica
    -- preso na rua se o mod for desligado
    local presos: { [string]: any } = {}
    R.presos = presos
    local function freia(h: any, metros: number, seg: number) nat("VEHICLE::_BRING_VEHICLE_TO_HALT_MS", "h,f32,i32,b,b->", h, metros, if seg < 0 then -1 else math.floor(seg * 1000), false, false) end
    local function segura(h: any, metros: number, seg: number) -- para em "metros" e fica ali "seg" segundos. Pedir de novo so estica o tempo
        local p = presos[h]
        if p then p.ate = max(p.ate, B.agora + seg); return end
        presos[h] = { ate = B.agora + seg, metros = metros, dura = 15 }
        freia(h, metros, 15)
    end
    local function solta(h: any)
        presos[h] = nil
        nat("VEHICLE::STOP_BRINGING_VEHICLE_TO_HALT", "h->", h)
    end
    local function cuidar_presos() -- em todo quadro
        for h, p in pairs(presos) do
            if not B.existe(h) then presos[h] = nil
            elseif B.agora > p.ate or h == eu.carro then solta(h) -- (se voce entrar nele, ele anda)
            else
                local ok, preso = nat("VEHICLE::IS_VEHICLE_BEING_BROUGHT_TO_HALT", "h->b", h)
                if ok and preso ~= true then freia(h, if B.vel(h) > 1 then p.metros else 0.5, p.dura) end
            end
        end
    end
    R.cuidar_presos = cuidar_presos
    function R.frear(h: any) -- o nosso: fica no freio ate a hora de sair
        presos[h] = { ate = 1e9, metros = 1.6, dura = -1 }
        freia(h, 1.6, -1)
    end

    -- ------------------------------------------------------------------ as outras equipes do mod
    -- Cada script cuida das suas, e para o jogo o carro delas e "de missao": os outros scripts nao mexiam nele, e o caminhao de entulho da limpeza ficou preso
    -- atras da obra (visto em 25/12/2026). Agora quem anda avisa que esta na rua, e quem fecha a faixa segura, conduz e devolve o carro ao dono
    local rodando: { [string]: any } = {} -- os nossos, andando: { m = motorista, v = a viagem (nil = indo embora), t0, dito, prox, conduzido?, retoma?, espera? }
    local de_equipe: { [string]: any } = {} -- os das outras equipes: { ate = o aviso vale ate quando, livre = da para conduzir (nao esta encostando) }
    R.de_equipe, R.rodando = de_equipe, rodando
    local function avisar(nome: string, h: any, livre: boolean?) pcall(vise.events.emit, "leonida:rua", { que = nome, h = h, livre = livre }) end
    local function de_outra(c: any): boolean -- carro de outra equipe nossa, no meio do caminho?
        local d = de_equipe[c]
        return d ~= nil and d.livre and B.agora < d.ate
    end
    pcall(vise.events.on, "leonida:rua", function(d: any)
        if type(d) ~= "table" or type(d.h) ~= "string" then return end
        local q = rodando[d.h]
        if d.que == "na rua" then if not B.meus[d.h] then de_equipe[d.h] = { ate = B.agora + 8, livre = d.livre == true } end
        elseif not q then return
        elseif d.que == "conduzindo" then q.conduzido = B.agora + 3
        elseif d.que == "espera" then q.espera = B.agora + 4 -- esta na fila de alguem que vai deixar passar
        elseif d.que == "passou" and q.conduzido then q.conduzido, q.retoma = nil, true end
    end)
    local function meus_na_rua() -- diz aos outros scripts onde estao os nossos, e devolve ao caminho quem acabou de ser conduzido
        for h, q in pairs(rodando) do
            if not B.meus[h] or not B.existe(h) or B.agora - q.t0 > 320 then rodando[h] = nil; continue end
            if q.conduzido and B.agora > q.conduzido then q.conduzido, q.retoma = nil, true end -- quem conduzia sumiu
            if q.retoma and not q.v then q.retoma = nil; if B.inteira(q.m) then R.embora(q.m, h) end end
            local v = q.v
            local livre = v == nil or (v.fase == "longe" and ((v.d or 99) > 42 or (not v.vermelho and B.agora - (v.parado or B.agora) > 15))) -- perto da vaga ele encosta sozinho; preso ali atras de quem nao anda, aceita ajuda
            if B.agora > q.prox or q.dito ~= livre then
                q.prox, q.dito = B.agora + 3, livre
                avisar("na rua", h, livre)
            end
        end
        for c, d in pairs(de_equipe) do if B.agora > d.ate then de_equipe[c] = nil end end
    end

    -- ------------------------------------------------------------------ a viagem
    local function mandar(v: any)
        local q = v.vaga
        local e = q.entra or 0 -- vai pela faixa de rodar ate perto da vaga, sem raspar em quem ja esta estacionado
        nat("TASK::TASK_VEHICLE_DRIVE_TO_COORD", "h,h,v3,f32,i32,u32,i32,f32,f32->", v.m, v.h, q.x - cos(q.r) * e, q.y - sin(q.r) * e, q.z, if v.perto then min(v.vel, v.vel_perto) else v.vel, 0, 0,
            if v.sirene then (if v.perto and not v.fura and v.vaga_o and v.vaga_o.a_pe_ate then NA_FAIXA else PRESSA) else CALMO, 2.0, 8.0)
    end
    -- segue em linha reta ate o meio do carro chegar a um ponto da linha da vaga. A ordem do jogo acaba quando o bico chega la,
    -- por isso soma meio carro: sem isso ele parava uns 9 m antes da vaga, ainda torto (visto no jogo em 25/12/2026)
    local function reto(v: any, ao_longo: number, vel: number, para_o_lado: number?)
        local q, l = v.vaga, para_o_lado or 0
        ao_longo += q.comp or 0
        nat("TASK::TASK_VEHICLE_DRIVE_STRAIGHT_TO_POINT", "h,h,v3,f32,f32,u32,b->", v.m, v.h, q.x - sin(q.r) * ao_longo + cos(q.r) * l, q.y + cos(q.r) * ao_longo + sin(q.r) * l, q.z, vel, 1.0, CALMO, false)
    end
    -- entra na vaga da faixa de estacionamento com a manobra do proprio jogo. Medido em 25/12/2026: mandado a 12 m, entra em 7 s ate entre dois carros
    -- (o de tras a 10,2 m, o da frente a 7,8 m, de meio a meio) e fica a 0,5-0,7 m do meio-fio, 0,7 m antes do ponto pedido; mandado a 15 m, para atras do
    -- carro de tras. O modo tem de ser 0: o 3 passa direto, o 7 nao sai do lugar e o 4 FECHA O JOGO
    R.ENTRA_A = 12.4
    function R.estacionar(v: any)
        local q = v.vaga
        nat("TASK::TASK_VEHICLE_PARK", "h,h,v3,f32,i32,f32,b->", v.m, v.h, q.x - sin(q.r) * 0.6, q.y + cos(q.r) * 0.6, q.z, q.r, 0, 20.0, false)
    end
    -- cone, barreira, placa: os carros do jogo contornam em vez de passar por cima
    function R.desviar(h: any) nat("OBJECT::SET_OBJECT_FORCE_VEHICLES_TO_AVOID", "h,b->", h, true) end
    function R.viagem(h: any, m: any, vaga: any, o: any): any
        local v = { h = h, m = m, vaga = vaga, vel = o.vel or 11, vel_perto = o.vel_perto or 7, sirene = o.sirene == true, modelo = o.modelo or "", vaga_o = o.vaga_o, fase = "longe", t0 = B.agora, parado = B.agora, prox_gente = 0, vaga0 = vaga,
            menor = 1e9, em_menor = B.agora }
        R.ultima = v
        rodando[h] = { m = m, v = v, t0 = B.agora, prox = 0.0 }
        solta(h)
        mandar(v)
        return v
    end
    -- alguem na frente do carro, bem no caminho?
    local function gente_na_frente(v: any, x: number, y: number, z: number, r: number, vel: number): boolean
        local fx, fy = -sin(r), cos(r)
        local ate = v.vaga.comp + 1.5 + vel * 0.9
        local mx, my = x + fx * (v.vaga.comp + ate) / 2, y + fy * (v.vaga.comp + ate) / 2
        for _, h in ipairs(B.listar("gente", mx, my, z, 3.2, 8)) do
            local px, py = B.onde(h)
            if px and h ~= v.m then
                local f, l = (px - x) * fx + (py - y) * fy, (px - x) * cos(r) + (py - y) * sin(r)
                if f > v.vaga.comp - 0.3 and f < ate and abs(l) < v.vaga.meia + 0.45 then return true end
            end
        end
        return false
    end
    -- quem esta parado logo na frente do bico, na mesma faixa: "fila" = tem motorista ou o motor ligado, vai andar (um sinal adiante, alguem estacionando);
    -- "largado" = carro vazio; "gente" = alguem a pe; nil = ninguem
    local function quem_na_frente(v: any, x: number, y: number, z: number, r: number): string?
        local fx, fy, comp = -sin(r), cos(r), v.vaga.comp
        local achou: string? = nil
        for _, c in ipairs(B.listar("carro", x + fx * (comp + 5), y + fy * (comp + 5), z, 7.5, 8)) do
            local cx, cy = B.onde(c)
            if cx and c ~= v.h and B.vel(c) < 1 then
                local ao, la = (cx - x) * fx + (cy - y) * fy, (cx - x) * cos(r) + (cy - y) * sin(r)
                local _, dele = R.tamanho(B.modelo(c))
                if ao > comp and ao - comp - dele < 8 and abs(la) < v.vaga.meia + 0.7 then
                    local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", c, -1)
                    if ok and B.valido(m) then return "fila" end
                    local ok2, ligado = nat("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", "h->b", c)
                    if ok2 and ligado == true then return "fila" end -- de longe o jogo tira o motorista e deixa o carro andando
                    achou = "largado"
                end
            end
        end
        return achou or (if gente_na_frente(v, x, y, z, r, 1) then "gente" else nil)
    end
    local function continuar(v: any, lado: number, falta: number) -- o caminho ficou livre: repete a ordem da fase em que esta
        if v.fase == "longe" then mandar(v)
        elseif v.fase == "chegando" then reto(v, 2, 4.5, -lado)
        elseif v.fase == "entrando" and falta > 6 then R.estacionar(v) -- nem comecou a entrar na vaga: faz a manobra agora
        else
            if v.fase == "entrando" then v.fase = "alinhando" end -- ja estava entrando na vaga: termina devagar, em linha reta
            reto(v, if v.fase == "encostando" then -5 else 12, 3.5)
        end
    end
    local function empacou(v: any, preso: number, limite: number, lado: number, falta: number): boolean -- parado sem fila nem gente na frente: insiste duas vezes antes de aceitar que nao da para ir adiante
        if preso < limite then return false end
        if v.frente ~= nil or v.cansou or falta < 2.5 or (v.insistiu or 0) >= 2 then return true end
        v.insistiu = (v.insistiu or 0) + 1
        v.t1 += preso
        v.parado = B.agora
        continuar(v, lado, falta)
        return false
    end
    local function chegou(v: any, como: string): string
        R.frear(v.h)
        v.fase, v.como = "parou", como
        rodando[v.h] = nil
        avisar("na rua", v.h, false)
        local q = v.vaga
        if q.pista and v.lado then q.pista += clamp(v.lado, 0, 4) end -- ficou mais para dentro da pista do que devia: os outros precisam contornar
        return "parou"
    end
    -- O vermelho do centro dura 12 s para quem vem pela avenida e uns 36 s para quem vem da rua de lado; o verde da avenida, 30 s (medido em 26/12/2026, lab_luz).
    -- Com muita gente na fila sao varias voltas do sinal: a obra e a entrega desistiam ali, a 79 m do lugar. Quem esta ao volante espera, e a espera nao conta na viagem.
    -- o jogo so diz que esta "parado no sinal" o primeiro da faixa, e so enquanto esta vermelho; depois de abrir ele ainda espera a saida do cruzamento esvaziar
    local function no_vermelho(v: any, preso: number): boolean
        if B.agora >= (v.olha_sinal or 0) then
            v.olha_sinal = B.agora + 0.5
            if sim("VEHICLE::IS_VEHICLE_STOPPED_AT_TRAFFIC_LIGHTS", v.h) then v.vermelho = B.agora end
        end
        return v.vermelho ~= nil and preso < 300 and B.agora - v.vermelho < 75
    end
    local function sinal_adiante(v: any, x: number, y: number, z: number, r: number): boolean -- ha um sinal logo adiante?
        if B.agora >= (v.prox_sinal or 0) then
            v.prox_sinal, v.sinal = B.agora + 6, false
            for _, e in ipairs(R.esquinas({ x = x, y = y, z = z, r = r }, 4, 70)) do if e.sinal then v.sinal = true end end
        end
        return v.sinal == true
    end
    function R.cuidar(v: any): string
        if v.fase == "parou" then return "parou" end
        local x, y, z = B.onde(v.h)
        if not x then return "nao deu" end
        local q = v.vaga
        local r, vel = R.rumo_de(v.h), B.vel(v.h)
        local falta = (q.x - x) * -sin(q.r) + (q.y - y) * cos(q.r) -- ao longo da rua
        local lado = (q.x - x) * cos(q.r) + (q.y - y) * sin(q.r) -- para a direita
        local reta, d, t = cos(r - q.r), dist(x, y, q.x, q.y), B.agora - v.t0
        v.d, v.falta, v.lado, v.torto = d, falta, lado, volta(r - q.r)
        if vel > 0.8 then
            if v.vermelho then v.t0 += B.agora - v.parado; v.vermelho, v.em_menor = nil, B.agora end -- o tempo no sinal nao conta
            v.parado = B.agora
        end
        local rua = rodando[v.h] or {}
        rua.t0 = B.agora -- ainda em viagem, por mais que demore: os outros scripts continuam sabendo dele
        meus_na_rua()
        if v.fase == "longe" and rua.conduzido then v.parado, v.em_menor = B.agora, B.agora; return "indo" end -- outra equipe esta levando ele pela outra faixa
        if rua.retoma then rua.retoma = nil; v.parado, v.em_menor = B.agora, B.agora; if v.fase == "longe" then mandar(v) end end
        if rua.espera and B.agora < rua.espera and t < 230 then v.parado, v.em_menor = max(v.parado, B.agora - 40), B.agora end -- na fila de outra equipe: ja vai passar
        local preso = B.agora - v.parado
        local a_pe: number = (v.vaga_o and v.vaga_o.a_pe_ate) or 24 -- dali em diante a equipe vai andando (os bombeiros, correndo com os extintores)
        -- o guincho ja passou do carro batido e a rua entupiu na frente dele: o cabo alcanca dali mesmo, nao precisa chegar a vaga (visto em 27/12/2026: 160 s parado a 14 m)
        if v.fase == "longe" and preso > 14 and d < 45 and v.vaga_o and v.vaga_o.serve_dali and not sim("VEHICLE::IS_VEHICLE_STOPPED_AT_TRAFFIC_LIGHTS", v.h) and v.vaga_o.serve_dali(x, y, r) then return chegou(v, "serve dali mesmo") end
        if v.esperando then -- deu passagem para alguem: espera sair da frente e continua
            if B.agora < v.prox_gente then return "indo" end
            v.prox_gente = B.agora + 0.5
            if gente_na_frente(v, x, y, z, r, 2) and B.agora - v.esperando < 9 then return "indo" end
            if v.t1 then v.t1 += B.agora - v.esperando end -- o tempo parado para alguem passar nao conta: ainda da para chegar na vaga
            v.esperando = nil
            v.parado = B.agora
            solta(v.h)
            continuar(v, lado, falta)
            return "indo"
        end
        -- parado atras de uma fila (um sinal logo adiante): espera ela andar, como todo mundo. Antes ele achava que tinha chegado, e a obra ficou 22 m na
        -- frente do caminhao, com os carros voltando para a faixa no meio dela e derrubando os cavaletes (visto em 25/12/2026)
        if v.na_fila or (preso > (if v.fase == "entrando" then 0.8 else 2.5) and not v.cansou and (if v.fase == "longe" then d > 3.5 else falta > 2.5)) then
            local olhou = B.agora >= (v.prox_fila or 0)
            if olhou then v.prox_fila, v.frente = B.agora + 0.5, quem_na_frente(v, x, y, z, r) end
            if v.frente == "fila" and v.fase == "longe" and not v.sirene and preso > 25 and B.agora > (v.prox_trava or 0) then
                v.prox_trava = B.agora + 6
                local ta = nil :: number? -- metros ate o carro que nao anda, la na ponta da fila
                for _, k in ipairs(R.travados({ x = x + cos(r) * 1.9, y = y + sin(r) * 1.9, z = z, r = r }, 0, 60)) do if k > q.comp then ta = min(ta or 99, k) end end
                v.trava = ta ~= nil -- a culpa e de um carro que nao anda, nao do sinal: a paciencia e a menor
                if ta and falta > ta - 4 and falta < ta + DEPOIS then -- a vaga fica logo depois dele. Quem espera no carro passa por fora (quem cuida disso e o desatolar), mas dali nao da para encostar: outra vaga mais adiante, ou desiste
                    local fx, fy = -sin(r), cos(r)
                    local n = if (v.mudou or 0) < 2 and not (v.vaga_o and v.vaga_o.colado) then R.encosta(x + fx * (ta + DEPOIS + 8), y + fy * (ta + DEPOIS + 8), z, v.modelo, r, v.vaga_o) else nil
                    if n and cos(n.r - r) > 0.8 and dist(n.x, n.y, v.vaga0.x, v.vaga0.y) < 45 and (n.x - x) * fx + (n.y - y) * fy > ta + DEPOIS - 2 and R.reta(n, 9) then
                        v.mudou = (v.mudou or 0) + 1
                        v.vaga, v.perto, v.d = n, false, dist(x, y, n.x, n.y)
                        v.menor, v.em_menor = v.d, B.agora
                        mandar(v)
                        return "indo"
                    elseif preso > 60 then solta(v.h); return "nao deu" end
                end
            end
            if v.frente == "fila" and v.fase == "longe" and v.sirene and a_pe > 24 and d >= a_pe and preso > 5 and not v.fura then v.fura = true; solta(v.h); mandar(v) end -- a fila comeca longe demais para ir a pe: passa um pedaco dela pela outra faixa
            if (v.frente == "fila" and preso < (if v.sirene then (if a_pe > 24 then 5 else 9) elseif not v.trava and sinal_adiante(v, x, y, z, r) then 260 else 160)) or (v.frente == "gente" and preso < 14) then -- (na emergencia, se a fila nao abre, desce ali mesmo e vai a pe)
                v.na_fila = v.na_fila or B.agora
                -- no freio: depois de uns 15 s parado, o motorista do jogo desviava do carro da frente por cima da calcada (visto em 25/12/2026)
                if olhou then segura(v.h, 1.6, 1.8) end
                return "indo"
            end
            if v.na_fila then
                solta(v.h)
                local dt = B.agora - v.na_fila -- o tempo na fila nao conta
                v.t0 += dt
                if v.t1 then v.t1 += dt end
                v.na_fila, v.quieto, v.em_menor = nil, nil, B.agora
                if v.frente == "fila" or v.frente == "gente" then v.cansou = true else v.parado = B.agora; continuar(v, lado, falta); return "indo" end
            end
        end
        if v.fase ~= "longe" and B.agora >= v.prox_gente then
            v.prox_gente = B.agora + 0.2
            if vel > 0.4 and gente_na_frente(v, x, y, z, r, vel) then R.frear(v.h); v.esperando, v.prox_gente = B.agora, B.agora + 0.8; return "indo" end
        end
        if v.fase == "longe" then
            if d < v.menor - 3 then v.menor, v.em_menor = d, B.agora end -- continua chegando mais perto
            if not v.perto and d < (if v.sirene then (if a_pe > 24 then a_pe + 38 else 45) else 38) then v.perto = true; mandar(v) end
            -- veio pela outra mao: encosta do lado em que esta, em vez de atravessar a pista
            if d < 34 and reta < -0.3 and vel > 1 and (v.virou or 0) < 3 and B.agora > (v.prox_virar or 0) then
                v.virou, v.prox_virar = (v.virou or 0) + 1, B.agora + 4
                local n = R.encosta(q.x, q.y, q.z, v.modelo, r, v.vaga_o)
                if n and (n.x - x) * -sin(r) + (n.y - y) * cos(r) < 11 then n = R.encosta(x - sin(r) * 20, y + cos(r) * 20, z, v.modelo, r, v.vaga_o) end
                if n and cos(n.r - r) > 0.5 then v.vaga = n; mandar(v); return "indo" end
            end
            if reta > 0.8 and falta < min(if preso > 10 and v.frente == nil then 24 else 19, (q.antes or 99) - 9) and falta > 7 and abs(lado) < 5.5 then -- em linha reta o jogo nao olha o sinal: so depois da esquina
                v.fase, v.t1, v.parado = "encostando", B.agora, B.agora
                if q.entra and falta > R.ENTRA_A - 2 and lado > 0.4 then v.fase = "chegando"; reto(v, 2, min(v.vel_perto, 5.5), -lado) -- segue na faixa e entra na vaga la perto
                else reto(v, -5, min(v.vel_perto, 4.5)) end
            elseif d < 3.5 and reta > 0.5 then return chegou(v, "direto")
            elseif d < 6 and preso > 2.5 then -- parou no lugar certo, mas atravessado: anda mais um pouco e endireita
                local n = if v.endireitou then nil else R.encosta(q.x - sin(q.r) * 8, q.y + cos(q.r) * 8, q.z, v.modelo, q.r, v.vaga_o)
                if n and cos(n.r - q.r) > 0.8 and R.reta(n, 8) then
                    v.endireitou, v.vaga, v.fase, v.t1, v.parado = true, n, "alinhando", B.agora, B.agora
                    reto(v, 12, 3.5)
                elseif abs(reta) > 0.5 or v.endireitou or preso > 8 then return chegou(v, "do jeito que deu") end
            elseif d < a_pe and preso > 4 and (v.frente ~= nil or falta < 9 or preso > 45) and reta > 0.7 and abs(lado) < 6 and R.reta({ x = x, y = y, z = z, r = r }, 8) then return chegou(v, "atras de alguem") -- sem ninguem na frente e o sinal ou a placa de pare da esquina: espera a vez
            elseif t > 75 and (v.mudou or 0) < 2 and vel > 2 and d < 70 and B.agora > (v.prox_mudar or 0) then
                -- passou do ponto ou esta dando voltas: serve a primeira vaga boa da rua em que ele esta, ali perto
                v.prox_mudar = B.agora + 1.5
                local n = R.encosta(x - sin(r) * 26, y + cos(r) * 26, z, v.modelo, r, v.vaga_o)
                if n and cos(n.r - r) > 0.8 and dist(n.x, n.y, v.vaga0.x, v.vaga0.y) < 45 and R.reta(n, 9) then
                    v.mudou = (v.mudou or 0) + 1
                    v.vaga, v.perto = n, true
                    mandar(v)
                end
            elseif a_pe > 24 and (v.frente ~= nil and preso > 25 and d < a_pe * 2.4 or preso > (if v.frente ~= nil then 36 else 41) and d < a_pe * 3.7) then return chegou(v, "longe, a rua fechou") -- nem pela outra faixa da: a equipe vai correndo dali mesmo
            elseif preso > 8 and no_vermelho(v, preso) then return "indo"
            elseif (t > 135 and B.agora - v.em_menor > 60) or t > 260 or preso > 70 then return "nao deu" end
        elseif v.fase == "chegando" then
            if falta < R.ENTRA_A then v.fase, v.t1, v.quieto = "entrando", B.agora, nil; R.estacionar(v)
            elseif empacou(v, preso, 4, lado, falta) or B.agora - v.t1 > 14 then return chegou(v, "chegando") end
        elseif v.fase == "entrando" then
            if vel > 0.25 then v.quieto = nil elseif B.agora - v.t1 > 2.5 then v.quieto = v.quieto or B.agora end
            if v.quieto and B.agora - v.quieto > 1 then return chegou(v, if abs(falta) < 2.5 and abs(lado) < 1 then "estacionou" else "do jeito que deu")
            elseif B.agora - v.t1 > 20 then return chegou(v, "entrando") end
        elseif v.fase == "encostando" then
            if falta < 6.8 then
                v.fase = "alinhando"
                reto(v, 12, 3.5)
            elseif empacou(v, preso, 4, lado, falta) or B.agora - v.t1 > 14 then return chegou(v, "encostando") end
        elseif v.fase == "alinhando" then
            if falta < 1.7 + vel * 0.12 then return chegou(v, "certo")
            elseif empacou(v, preso, 3.5, lado, falta) or B.agora - v.t1 > 22 then return chegou(v, "alinhando") end
        end
        return "indo"
    end
    -- perto de uma equipe na pista, quem vem nesta mao freia antes dos cones, espera um pouco e passa devagar; o homem da
    -- placa segura mais tempo. A freada tem hora para acabar no proprio jogo: ninguem fica preso se o mod for desligado.
    -- (x, y, z, r) = o carro da equipe; inicio = metros atras dele onde comecam os cones; espera = segundos que cada um fica parado
    local segurou: { [string]: number } = {}
    R.n_segurou, R.segurou = 0, segurou
    local prox_transito = 0.0
    -- espera = segundos que cada um fica parado; de_novo = daqui a quantos segundos o mesmo carro pode ser parado outra vez (nil = 45)
    -- depois = so quem esta pelo menos a tantos metros da linha (os que vao na frente do carro da equipe, e ela mesma, ja passaram dali)
    function R.transito(x: number, y: number, z: number, r: number, inicio: number, bandeira: boolean, espera: number?, de_novo: number?, depois: number?)
        if B.agora < prox_transito then return end
        prox_transito = B.agora + 0.35
        for h, t in pairs(segurou) do if B.agora - t > 45 then segurou[h] = nil end end
        local fx, fy = -sin(r), cos(r)
        local bx, by = x - fx * inicio, y - fy * inicio
        local perto = B.listar("carro", bx - fx * 17, by - fy * 17, z, 22, 12)
        local ultimo = 1e9 -- a que distancia da linha esta quem ja parou ali: os que chegam depois param sozinhos atras dele
        for _, c in ipairs(perto) do
            local cx, cy = B.onde(c)
            if cx and B.vel(c) < 1.5 and not B.meus[c] and abs((cx - bx) * cos(r) + (cy - by) * sin(r)) < 2.2 then
                local falta = (bx - cx) * fx + (by - cy) * fy
                if falta > 0 then ultimo = min(ultimo, falta) end
            end
        end
        for _, c in ipairs(perto) do
            if not segurou[c] and not B.meus[c] and c ~= eu.carro then
                local cx, cy = B.onde(c)
                local vel = B.vel(c)
                local falta = if cx then (bx - cx) * fx + (by - cy) * fy else -1
                if vel > 3 and falta > max(5, depois or 5) and falta < 8 + vel * 1.8 and falta < ultimo and abs((cx - bx) * cos(r) + (cy - by) * sin(r)) < 3 and cos(R.rumo_de(c) - r) > 0.87 then
                    segurou[c] = if de_novo then B.agora - 45 + de_novo else B.agora
                    local ok, dono = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", c)
                    local ok2, sirene = nat("VEHICLE::IS_VEHICLE_SIREN_ON", "h->b", c)
                    if de_outra(c) or (not (ok and dono >= 7) and not (ok2 and sirene == true)) then -- carro de missao ou de emergencia passa direto; o de outra equipe nossa espera como os outros
                        local freada = clamp(falta - 3.5, 4, 18)
                        local seg = 2 * freada / vel + (if sirene == true then 0.4 else espera or (if bandeira then 2.5 + rand() * 3.5 else 0.6 + rand() * 1.0)) -- o tempo de frear e mais um pouco parado
                        nat("VEHICLE::_BRING_VEHICLE_TO_HALT_MS", "h,f32,i32,b,b->", c, freada, math.floor(seg * 1000), false, false)
                        R.n_segurou += 1
                    end
                end
            end
        end
    end
    -- Quem ficou atras de um carro da equipe parado na rua contorna, como qualquer motorista faria. O jogo sozinho nao faz isso: medido em 25/12/2026,
    -- ninguem passou em 55 s e a fila so crescia (parado, marcado como estacionado, com pisca-alerta, encostado no meio-fio ou com cones). O primeiro da fila
    -- espera a outra faixa ficar livre, sai para a esquerda, passa e volta; um de cada vez. Se demora, alguem do outro lado da a vez. Depois segue a vida.
    local na_fila: { [string]: any } = {}
    local gentil: { [string]: number } = {} -- quem ja deu a vez, e quando
    local passa: any = nil
    local soltos: { any } = {} -- quem ficou longe (so em resumo) no meio da manobra: assim que voltar a ser gente de verdade, segue a vida
    local ao_lado: { [string]: any } = {} -- quem esta parado na outra faixa, ao lado do primeiro da fila, e desde quando
    local prox_contorno, prox_soltos = 0.0, 0.0
    R.n_passou, R.n_desistiu, R.n_gentil, R.n_re = 0, 0, 0, 0
    -- De quantos metros o motorista precisa, do bico ate uma coisa parada na frente dele, para sair sem raspar nela. l = onde comeca a coisa, contando da linha
    -- em que ele esta (negativo = passa para a esquerda dele); meia e comp = o carro dele. Medido no jogo em 25/12/2026 (lab_re3, saindo a 40 graus):
    -- 1 m adiante o canto da frente ainda esta 0,8 m para a direita, 1,9 m adiante 0,2 para a esquerda, e 2,9 m adiante 1,7
    local SAIDA = math.rad(40)
    -- Quanto o meio do carro ainda vai para o lado depois da ordem de endireitar: ele gira pelo eixo de tras, leva um instante para obedecer, e nesse instante
    -- ainda vira mais uns 3 graus. Com uma folga fixa, o caminhao da obra foi 2 m alem da outra faixa, por cima do canteiro do meio.
    -- { comprimento, raio da curva, metros a mais }, medidos no jogo em 26/12/2026 (lab_comprido): seda, furgao, furgao de entrega, caminhao bau, caminhao da obra,
    -- cacamba, onibus. Os curtos passam um palmo mais longe (sobra rua); os compridos endireitam antes, porque a frente deles vai alem do meio
    local RAIOS = { { 4, 4, -0.35 }, { 5.5, 5.5, -0.35 }, { 5.7, 5.8, -0.33 }, { 6.4, 8.4, -0.2 }, { 7.1, 8.4, 0.15 }, { 8.7, 13.9, 0.45 }, { 9.6, 12.4, 0.35 }, { 12.8, 29, 0.7 } }
    local function ainda_vai(comp: number, torto: number, vel: number): number
        local raio, mais = RAIOS[#RAIOS][2], RAIOS[#RAIOS][3]
        for i = 2, #RAIOS do
            local a, b = RAIOS[i - 1], RAIOS[i]
            if comp < b[1] then
                local f = clamp((comp - a[1]) / (b[1] - a[1]), 0, 1)
                raio, mais = a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f
                break
            end
        end
        local g = torto + 0.05
        return raio * (1 - cos(g)) + (0.42 * vel - 0.26 * comp) * sin(g) + mais
    end
    local function espaco(l: number, meia: number, comp: number): number return clamp(1 + (meia - l) / 1.3, 0.8, 5) * clamp(comp / 5.5, 1, 1.8) end
    local function seguir(p: any, a: number, l: number, vel: number): boolean -- a, l = metros adiante e para a direita do meio do carro da equipe
        local ok = nat("TASK::TASK_VEHICLE_DRIVE_STRAIGHT_TO_POINT", "h,h,v3,f32,f32,u32,b->", p.m, p.c, p.x - sin(p.r) * a + cos(p.r) * l * (p.k or 1), p.y + cos(p.r) * a + sin(p.r) * l * (p.k or 1), p.z, vel, 1.0, CALMO, false)
        return ok
    end
    local function do_jogo(c: any): boolean -- carro comum do transito, ou de outra equipe nossa? (o da policia, o de emergencia e o de uma missao ninguem mexe)
        if de_outra(c) then return true end
        local ok, dono = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", c)
        return not (ok and dono >= 7) and not B.meus[c] and c ~= eu.carro and not sim("VEHICLE::IS_VEHICLE_SIREN_ON", c) and not sim("VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE", c)
    end
    local function segura_a_vez(c: any, falta: number, vel: number, seg: number) -- para antes de "falta" metros e espera "seg" segundos ali
        gentil[c] = B.agora
        R.n_gentil += 1
        nat("VEHICLE::_BRING_VEHICLE_TO_HALT_MS", "h,f32,i32,b,b->", c, clamp(falta - 2, 4, 26), math.floor((2 * clamp(falta, 4, 28) / max(vel, 2) + clamp(seg, 1, 12) + 1) * 1000), false, false)
    end
    -- cuida de quem esta passando agora. Chamar sempre, ate sem equipe na rua: ninguem pode ficar parado no meio do caminho. acabou = solta ja
    local function devolver(p: any) -- segue a vida: o do transito pelas ruas, o de outra equipe para onde ele ia
        if p.equipe then avisar("passou", p.c) else R.embora(p.m, p.c) end
    end
    local function gente_atras(p: any, ao: number, la: number, v: number): boolean -- alguem a pe logo atras de quem da re: ele olha para tras e para
        local fx, fy, dx, dy = -sin(p.r), cos(p.r), cos(p.r) * (p.k or 1), sin(p.r) * (p.k or 1)
        local fim, ate = ao - p.rabo, 1.2 + v * 0.3 + v * v / 6.5
        for _, h in ipairs(B.listar("gente", p.x + fx * (fim - ate / 2) + dx * la, p.y + fy * (fim - ate / 2) + dy * la, p.z, ate / 2 + p.larg + 1, 10)) do
            local hx, hy = B.onde(h)
            if hx then
                local a, l = (hx - p.x) * fx + (hy - p.y) * fy, (hx - p.x) * dx + (hy - p.y) * dy
                if a < fim + 0.4 and a > fim - ate and abs(l - la) < p.larg + 0.8 and sim("PED::IS_PED_ON_FOOT", h) then return true end
            end
        end
        return false
    end
    function R.passando(acabou: boolean?): boolean
        meus_na_rua()
        if acabou then for h, p in pairs(presos) do if p.dura > 0 then solta(h) end end else cuidar_presos() end
        if R.n_guiou > 0 then R.cuidar_guiados(acabou) end
        if #soltos > 0 and B.agora > prox_soltos then
            prox_soltos = B.agora + 0.7
            for i = #soltos, 1, -1 do
                local d = soltos[i]
                local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", d.c, -1)
                if B.agora > d.ate or not B.existe(d.c) or not ok or m ~= d.m then table.remove(soltos, i)
                elseif B.inteira(d.m) then table.remove(soltos, i); R.embora(d.m, d.c) end
            end
        end
        local p = passa
        if not p then return false end
        local cx, cy = B.onde(p.c)
        if not cx then passa = nil; return false end
        if p.equipe and B.agora > p.prox_aviso then p.prox_aviso = B.agora + 1; avisar("conduzindo", p.c) end
        if not B.inteira(p.m) then
            passa = nil
            if p.equipe then devolver(p) else table.insert(soltos, { m = p.m, c = p.c, ate = B.agora + 90 }) end
            return false
        end
        local fx, fy, dx, dy = -sin(p.r), cos(p.r), cos(p.r) * (p.k or 1), sin(p.r) * (p.k or 1)
        local ao, la = (cx - p.x) * fx + (cy - p.y) * fy, (cx - p.x) * dx + (cy - p.y) * dy
        if p.re then -- dando re para ter espaco de sair: para no ponto certo e volta para a fila, ja na vez dele
            local v = B.vel(p.c)
            local para = acabou or ao - v * v / 9.5 <= p.re or B.agora - p.t >= p.dura + 0.6 -- (freia a 4,75 m/s2: medido em 26/12/2026, do seda ao onibus)
            if not para and B.agora > p.olha then p.olha = B.agora + 0.12; para = gente_atras(p, ao, la, v) end
            if not para then return true end
            passa = nil
            nat("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", p.m, p.c, 22, 1) -- a mesma acao, por um instante so: acaba com o que faltava dela
            R.n_re += 1
            segura(p.c, clamp(v * v / 6.5, 0.4, 4), if p.para_outro then 12 else 6) -- (quem recuou para dar lugar ao da frente espera ele sair)
            na_fila[p.c] = { t = B.agora, folga = 0, visto = B.agora, ja = true, res = p.res, t_re = B.agora }
            if p.equipe then avisar("passou", p.c) end
            return false
        end
        local certo = p.passo == 3 and ao > p.frente + p.rabo + 8
        if certo or acabou or B.agora - p.t > p.limite then
            passa = nil
            if certo or p.passo == 3 then R.n_passou += 1 else R.n_desistiu += 1 end -- passo 3 = ja passou do nosso carro (as vezes para logo depois, na fila do sinal)
            devolver(p)
        elseif p.passo == 1 and ao < p.ao0 - 1.5 then -- foi para tras em vez de sair: para, e tenta de novo depois
            passa = nil
            R.n_desistiu += 1
            segura(p.c, 1.5, 6)
            na_fila[p.c] = { t = B.agora, folga = 0, visto = B.agora, ja = true, res = 1, t_re = B.agora }
            if p.equipe then avisar("passou", p.c) end
        elseif p.passo == 1 and la < p.lado + max(1.5, ainda_vai(p.nariz + p.rabo, clamp(math.asin(clamp(sin(R.rumo_de(p.c) - p.r) * (p.k or 1), -1, 1)), 0, 1.2), B.vel(p.c))) then -- quase na outra faixa: endireita e segue em frente
            p.passo = 2
            seguir(p, p.frente + p.rabo + p.nariz + 4, p.lado, 6.5)
        elseif p.passo == 2 and ao > p.frente + p.rabo - 1.2 then p.passo = 3; seguir(p, p.frente + p.rabo + 20, p.volta, 8)
        elseif p.passo < 3 and B.agora > p.ver then -- quem vem de frente agora espera a vez dele, em vez de os dois ficarem cara a cara
            p.ver = B.agora + 0.5
            local ate = p.frente + p.rabo + 11
            local c1: any, falta1, vel1 = nil, 1e9, 0.0 -- so o mais perto: os que vem atras dele param sozinhos
            for _, c in ipairs(B.listar("carro", p.x + fx * (ate + 20), p.y + fy * (ate + 20), p.z, 24, 12)) do
                local ox, oy = B.onde(c)
                if ox and cos(R.rumo_de(c) - p.r) < -0.7 then
                    local falta, l = (ox - p.x) * fx + (oy - p.y) * fy - ate, (ox - p.x) * dx + (oy - p.y) * dy
                    if l > p.lado - 2.6 and l < p.lado + max(2.6, p.banda or 0) and falta > -4 and falta < falta1 then c1, falta1, vel1 = c, falta, B.vel(c) end
                end
            end
            local resta = max((p.frente + p.rabo - ao) / 6, 0)
            if c1 and do_jogo(c1) then
                if vel1 > 2 then
                    if B.agora - (gentil[c1] or -99) > 3 and falta1 > vel1 * vel1 / 12 + 1 and falta1 < 10 + vel1 * 1.6 then segura_a_vez(c1, falta1, vel1, resta) end
                elseif B.agora > p.prende then -- ja parado: continua ali ate o outro acabar de passar
                    p.prende = B.agora + 0.5
                    segura(c1, 1.0, min(resta + 1.5, 8))
                end
            end
        end
        return passa ~= nil
    end
    function R.quem_passa(): (any, any) if passa then return passa.c, passa end; return nil, nil end -- o carro, e a ficha da manobra (para os testes)
    -- Rua de duas faixas na mesma mao: quem passa ao lado do caminhao volta para a faixa fechada logo na frente dele, por cima dos cavaletes e de quem trabalha ali
    -- (visto no jogo em 25/12/2026: ate o onibus da cidade, a 12 m/s). O jogo nao conta cone nem cavalete quando troca de faixa, e nao ha comando para fechar um
    -- pedaco de rua. Entao, enquanto esta ao lado da equipe, ele segue reto e mais devagar na faixa em que esta; depois da ultima coisa dela, volta ao que fazia.
    -- Vale desde o primeiro cone: quando a fila do sinal chega ali, quem esta parado ao lado dos cones ve a faixa fechada vazia e troca para ela, por cima deles
    -- (visto no jogo em 25/12/2026: cinco cones derrubados em tres minutos). Por isso quem ja esta parado na fila tambem e conduzido.
    -- meia = meia largura do carro da equipe; tras, frente = metros do meio dele ate a ultima coisa atras (cone ou traseira) e ate a ultima coisa na frente
    local guiados: { [string]: any } = {}
    R.guiados, R.n_guiou = guiados, 0
    local prox_guia = 0.0
    local guiei: { [string]: number } = {} -- quem acabou de ser solto: nao pega de novo
    local linha: { [string]: any } = {} -- a linha em que cada um vinha, antes de comecar a virar
    local function reto_ali(q: any): boolean -- segue pela linha dele ate bem depois da ultima coisa da equipe
        local ok = nat("TASK::TASK_VEHICLE_DRIVE_STRAIGHT_TO_POINT", "h,h,v3,f32,f32,u32,b->", q.m, q.c, q.ax, q.ay, q.z, q.vel, 1.0, CALMO, false)
        return ok
    end
    -- Fila de um sinal na faixa do lado: com a ordem de seguir reto, o motorista do jogo nao fica quieto atras de quem parou. Ele vai e volta, e escapa pela direita,
    -- por cima da obra (visto no jogo em 25/12/2026). Entao ele espera no freio, uns 2 m atras do outro, e so segue quando esse andar.
    -- q = a ficha de quem e guiado; vao, vo = metros livres ate quem vai na frente dele, e a velocidade desse; vel = a dele. Devolve se esta esperando
    local function espera_atras(q: any, vao: number, vo: number, vel: number): boolean
        local precisa = 2.6 + max(0, vel * vel - vo * vo) / 7 -- para parar sem susto, 2,6 m atras dele
        if vo < 0.6 then precisa = max(precisa, 8) end -- parado mesmo: freia ja, antes de comecar a procurar por onde escapar
        if q.espera then
            if B.agora - q.espera > 120 then q.cansou = true end -- (o da frente nao vai mais sair dali)
            if q.cansou or vao > precisa + 2.9 or (vo > 1.2 and vel < vo and vao > 3.2) then q.espera = nil; solta(q.c); return false end
        elseif not q.cansou and vao < precisa then q.espera = B.agora
        else return false end
        segura(q.c, clamp(vao - 2, 0.5, 25), 1.5)
        return true
    end
    function R.guiar(x: number, y: number, z: number, r: number, meia: number, tras: number, frente: number, antes: number?) -- antes = metros atras da ultima coisa em que ja comeca a conduzir
        if B.agora < prox_guia then return end
        prox_guia = B.agora + 0.15
        for c, t in pairs(guiei) do if B.agora - t > 30 then guiei[c] = nil end end
        for c, q in pairs(linha) do if B.agora - q.t > 3 then linha[c] = nil end end
        local fx, fy, dx, dy = -sin(r), cos(r), cos(r), sin(r)
        local perto: { any } = {}
        for _, c in ipairs(B.listar("carro", x + fx * (frente - tras) / 2, y + fy * (frente - tras) / 2, z, (frente + tras) / 2 + 16, 60)) do
            local cx, cy = B.onde(c)
            local ao, la = if cx then (cx - x) * fx + (cy - y) * fy else 0, if cx then (cx - x) * dx + (cy - y) * dy else 99
            local mesmo = if abs(la) < meia + 9.5 then cos(R.rumo_de(c) - r) else 0
            if mesmo > 0.5 then -- so quem anda para o mesmo lado: estacionamento e outras ruas nao interessam
                local med = B.medidas(B.modelo(c))
                if mesmo > 0.995 or not linha[c] then linha[c] = { la = la, t = B.agora } else linha[c].t = B.agora end
                table.insert(perto, { c = c, ao = ao, la = la, vel = B.vel(c), mesmo = mesmo, linha = linha[c].la,
                    nariz = if med then clamp(med.y1, 1, 8) else 2.4, rabo = if med then clamp(-med.y0, 1, 8) else 2.4, larg = if med then clamp((med.x1 - med.x0) / 2, 0.4, 1.7) else 1 })
            end
        end
        local function na_frente(v: any): (number, number) -- metros livres ate o primeiro na mesma linha, e a velocidade dele
            local vao, vo = 1e9, 0.0
            for _, o in ipairs(perto) do
                local d = o.ao - o.rabo - v.ao - v.nariz
                if o ~= v and d > -1.2 and d < vao and o.mesmo > 0.7 and abs(o.la - v.la) < o.larg + v.larg + 0.1 and not (abs(o.ao) < 1.5 and abs(o.la) < 1) then vao, vo = d, o.vel end -- (menos o carro da propria equipe)
            end
            return vao, vo
        end
        for _, v in ipairs(perto) do
            local c, q = v.c, guiados[v.c]
            if passa and passa.c == c then -- quem saiu de tras da equipe e ja vai pela faixa do lado
                local p = passa
                if (p.passo or 0) >= 2 then
                    local esperava, vao, vo = p.espera, na_frente(v)
                    if espera_atras(p, vao, vo, v.vel) then p.t += 0.16 -- (a espera nao conta no tempo dele)
                    elseif esperava then seguir(p, p.frente + p.rabo + (if p.passo == 2 then p.nariz + 4 else 20), if p.passo == 2 then p.lado else p.volta, 6.5) end
                end
            elseif q then
                if not q.livre then
                    local esperava, vao, vo = q.espera, na_frente(v)
                    if espera_atras(q, vao, vo, v.vel) then q.t = B.agora elseif esperava then reto_ali(q) end
                end
            elseif not guiei[c] and not B.meus[c] and c ~= eu.carro and (v.vel >= 1 or na_frente(v) < 9) and v.la < -(meia + 0.6) and v.la > -(meia + 6.5) and v.mesmo > 0.8
                and v.ao + v.nariz > -tras - max(antes or 0, 2 + v.vel * 0.3) and v.ao - v.rabo < frente - 1 and do_jogo(c) then
                local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", c, -1)
                if ok and B.valido(m) and m ~= eu.jog and B.inteira(m) then
                    local a, l = frente + 14 + v.rabo + v.nariz, min(v.la, v.linha, -(meia + 0.7 + v.larg)) -- (o alvo fica bem adiante: perto dele o motorista freia)
                    q = { c = c, m = m, t = B.agora, x = x, y = y, z = z, fx = fx, fy = fy, ax = x + fx * a + dx * l, ay = y + fy * a + dy * l, vel = clamp(v.vel, 5, 8.5),
                        fim = frente + min(0.5 + v.rabo, 10 - v.nariz) } -- (o onibus e solto antes de o fim dele passar: a ordem nao conta o sinal vermelho, e o bico dele ja estaria na faixa de parar)
                    local vao, vo = na_frente(v)
                    if espera_atras(q, vao, vo, v.vel) or reto_ali(q) then guiados[c] = q; R.n_guiou += 1 end
                end
            end
        end
    end
    function R.cuidar_guiados(acabou: boolean?) -- a traseira passou da ultima coisa: segue a vida na mesma hora (sem ordem nova, ele ficava parado ali; medido em 25/12/2026)
        for c, q in pairs(guiados) do
            local cx, cy = B.onde(c)
            if not cx or not B.existe(c) then guiados[c] = nil; continue end
            if not B.existe(q.m) then -- fora da vista o jogo troca o motorista por outro: a ordem de seguir a vida vai para quem estiver no volante
                local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", c, -1)
                if ok and B.valido(m) and m ~= eu.jog then q.m = m end
            end
            if acabou or q.livre or B.agora - q.t > 60 or (cx - q.x) * q.fx + (cy - q.y) * q.fy > q.fim then
                q.livre = q.livre or B.agora
                if B.existe(q.m) and B.inteira(q.m) then guiados[c], guiei[c] = nil, B.agora; R.embora(q.m, c) elseif acabou or B.agora - q.livre > 90 then guiados[c] = nil end -- (longe da vista ele nao obedece: espera voce olhar)
            end
        end
    end
    function R.saindo(): boolean return passa ~= nil and (passa.re ~= nil or passa.passo == 1) end -- ainda bem atras do carro da equipe, manobrando para sair?
    function R.ocupado(): boolean return passa ~= nil end -- tem alguem passando do lado do carro da equipe agora, ou voltando para a faixa logo na frente dele?
    -- (x, y, z, r) = o carro da equipe; o = { meia, frente (metros do meio dele ate a primeira coisa na frente), traseira (ate a ultima coisa do proprio carro),
    -- cantos (de quem esta atravessado: { metros atras, metros para a direita } de cada canto),
    -- fim (ate a ultima coisa que a equipe poe na rua), postos (cada cone ja posto: { metros atras, metros para a direita }), faixa (o meio da faixa de rodar, a direita dele),
    -- porta (quanto as portas abertas passam da traseira), folga (metros entre "fim" e o bico de quem espera), espera (segundos que cada um aguarda antes de decidir; 1e9 = so segura) }
    R.porque = "" -- por que o primeiro da fila ainda nao foi (para os testes)
    R.bico = nil -- a que distancia do meio do carro da equipe esta o bico de quem espera logo atras (para a equipe nao por um cone embaixo dele)
    local quem_espera: any = nil -- e o tamanho dele: { bico, lado, meia, comp }
    function R.atrapalha(atras: number, lado: number): boolean -- um cone posto agora ali prenderia quem ja esta esperando?
        local q = quem_espera
        return R.bico ~= nil and q ~= nil and atras + 0.2 + espaco(lado - 0.2 - q.lado, q.meia, q.comp) > q.bico - 0.1
    end
    function R.contornar(x: number, y: number, z: number, r: number, o: any)
        if B.agora < prox_contorno or B.cego() then return end
        prox_contorno = B.agora + 0.35
        for c, q in pairs(na_fila) do if B.agora - q.visto > 3 then na_fila[c] = nil end end
        for c, t in pairs(gentil) do if B.agora - t > 40 then gentil[c] = nil end end
        for c, a in pairs(ao_lado) do if B.agora - a.visto > 5 then ao_lado[c] = nil end end
        local k0: number = o.k or 1 -- -1 = passa pela direita: a mesma conta, com os lados trocados
        local fx, fy, dx, dy = -sin(r), cos(r), cos(r) * k0, sin(r) * k0
        local tras, frente = o.traseira or o.fim, o.frente
        local function visto(h: any): (number, number, number, number) -- metros adiante, metros para a direita, 1 = mesmo rumo, velocidade
            local cx, cy = B.onde(h)
            if not cx then return -999, 0, 0, 0 end
            return (cx - x) * fx + (cy - y) * fy, (cx - x) * dx + (cy - y) * dy, cos(R.rumo_de(h) - r), B.vel(h)
        end
        R.bico, R.emperrado = nil, nil
        local q0 = (tras + o.fim + 20) / 2
        local atras = B.listar("carro", x - fx * q0, y - fy * q0, z, (o.fim - tras) / 2 + 12, 14)
        local primeiro: any, perto = nil, 1e9
        for _, c in ipairs(atras) do
            local ao, la, mesmo, vel = visto(c)
            local ficou = if o.largo then R.pedras[c] else nil -- outro batido, parado do lado de quem espera: nao e a fila
            if mesmo > 0.7 and not (ficou and ficou.mudo) and la < (if o.largo then max(2.4, o.meia + 0.9) else 2.4) and la > min(o.faixa, 0) - 1.6 and ao < -(o.na_faixa or tras) - 1 and ao > -o.fim - 17 and not (passa and passa.c == c) then
                local f = na_fila[c]
                if not f then f = { t = B.agora, folga = rand() * 2 }; na_fila[c] = f end
                f.visto, f.vel, f.reto = B.agora, vel, mesmo > 0.99 or (la < 0.5 and sin(R.rumo_de(c) - r) * k0 < -0.1) -- (virado para a direita: esta entrando na faixa fechada)
                if vel > 0.6 then f.t = B.agora end
                if de_equipe[c] and B.agora > (f.avisado or 0) then f.avisado = B.agora + 2; avisar("espera", c) end -- o dono dele tem paciencia
                if -ao < perto then primeiro, perto = c, -ao end
            end
        end
        local f = if primeiro then na_fila[primeiro] else nil
        if not f then return end
        local med = B.medidas(B.modelo(primeiro))
        local nariz, rabo, larg = 2.4, 2.4, 1.0 -- larg = metade da largura dele
        if med then nariz, rabo, larg = clamp(med.y1, 1, 7), clamp(-med.y0, 1, 8), clamp((med.x1 - med.x0) / 2, 0.4, 1.6) end
        local lado = -(o.meia + 1.15 + larg)
        local _, la0 = visto(primeiro)
        local bico = perto - nariz
        local sobra = bico - o.fim - o.folga -- metros ate a linha onde o primeiro espera
        local fim = tras -- o que ele tem logo a frente: o ultimo cone que ja esta posto, ou a traseira
        local cabe = tras + (o.porta or 0) + espaco(-o.meia - la0, larg, nariz + rabo) -- a que distancia o bico tem de estar para ele conseguir sair dali
        if o.cantos then -- atravessado na faixa, a traseira dele nao e reta: conta cada canto (visto em 26/12/2026: havia 2,3 m ate o canto que importa, e a conta pela traseira dava 1,1)
            cabe = 0
            for _, q in ipairs(o.cantos) do cabe = max(cabe, q[1] + espaco(q[2] - la0, larg, nariz + rabo)) end
        end
        for _, q in ipairs(o.postos or {}) do
            if q[1] < bico + 0.4 then fim = max(fim, q[1]); cabe = max(cabe, q[1] + 0.2 + espaco(q[2] - 0.2 - la0, larg, nariz + rabo)) end
        end
        R.bico, quem_espera = bico, { bico = bico, lado = la0, meia = larg, comp = nariz + rabo } -- vale tambem para quem ainda se mexe: a equipe punha o cone no lugar dele (visto em 25/12/2026)
        if f.vel > 0.6 then -- ainda andando: para na linha, em vez de ir chegando ate colar (o jogo chega a 3 m, e passa por cima dos cones)
            -- quem ja passou da linha tambem para, ali mesmo, a nao ser que ja esteja saindo para o lado por conta propria
            if sobra < 1.5 + f.vel * 1.2 and (sobra > 0.4 or f.reto) and do_jogo(primeiro) then segura(primeiro, clamp(sobra, 0.5, 30), 3) end
            return
        end
        local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", primeiro, -1)
        R.porque = "o primeiro nao e do transito"
        if not (ok and B.valido(m)) or m == eu.jog or not do_jogo(primeiro) then return end
        if f.ja and f.vel > 0.1 then R.porque = "ainda rola para tras"; return end -- a ordem de sair so vale com ele parado de vez: um caminhao ainda a 0,5 m/s para tras continuou de re por 10 s e 20 m (medido em 26/12/2026)
        R.porque = "acabou de parar"
        if sobra < 2.5 then segura(primeiro, 1.0, 2.5) end -- espera ali mesmo, com espaco para sair
        local corre = o.espera < 1e8 and de_outra(primeiro) and sim("VEHICLE::IS_VEHICLE_SIREN_ON", primeiro) -- a nossa ambulancia, o nosso caminhao de bombeiro: passa ja
        if passa or B.agora - f.t < (if corre or (f.ja and o.espera < 1e8) then 0.4 else o.espera + f.folga) then return end
        R.porque = "motorista fora da vista"
        if not B.inteira(m) then return end -- (medido em 25/12/2026: quem a camera esta vendo fica inteiro, a qualquer distancia; o resto o jogo guarda so em resumo, e ele nao recebe ordens: espera parado)
        if bico < cabe - 0.3 then -- parou perto demais para virar: da re primeiro, como qualquer um faria, se houver lugar atras dele
            local quanto = max(cabe + 0.4 - bico, 1)
            R.porque, R.emperrado = "ja deu re tres vezes", primeiro
            if (f.res or 0) >= 3 then
                if B.agora - (f.t_re or 0) < 25 then return end
                f.res = 0
            end
            R.porque = "precisa dar re"
            if B.agora < (f.olha_re or 0) then return end
            f.olha_re = B.agora + 0.6
            -- se o de tras esta colado nele, esse recua antes, e assim por diante: numa fila de verdade abrem espaco um por um, de tras para a frente
            -- (na bancada, com carros vindo de frente, o segundo da fila chegou perto demais e ficou preso para sempre entre a viatura e o terceiro)
            local quem, mot, qao, qla, qrabo, qlarg, vez = primeiro, m, -perto, la0, rabo, larg, f.res or 0
            local cauda = qao - qrabo -- o fim dele
            local atras_dele: any = nil
            local fila_toda = B.listar("carro", x + fx * (cauda - 14), y + fy * (cauda - 14), z, 19, 40)
            for k = 1, 7 do
                R.porque = "precisa dar re, mas ha um carro atras dele"
                local vago, seguinte, sao, sla = 99, nil :: any, 0.0, 0.0 -- metros livres atras dele, e quem esta ali
                for _, c in ipairs(fila_toda) do
                    local ao, la = visto(c)
                    local q = B.medidas(B.modelo(c))
                    if c ~= quem and ao < qao and abs(la - qla) < 2.2 then
                        local v = cauda - (ao + (if q then clamp(q.y1, 1, 7) else 2.4))
                        if v < vago then vago, seguinte, sao, sla = v, c, ao, la end
                    end
                end
                atras_dele = if vago < 7 then seguinte else nil
                if vago - 0.5 >= quanto then break end
                if k == 1 and vago - 0.5 >= 0.4 and bico + vago - 0.5 >= cabe - 0.3 then quanto = vago - 0.5; break end
                if k == 7 or (f.recuos or 0) >= 6 then
                    if B.agora - (f.t_recuo or 0) > 25 then f.recuos = 0 end
                    return
                end
                local okm, m2 = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", seguinte, -1)
                if not okm or not B.valido(m2) or m2 == eu.jog or not do_jogo(seguinte) or B.vel(seguinte) > 0.5 or not B.inteira(m2) then return end
                if cos(R.rumo_de(seguinte) - r) < 0.985 then return end -- atravessado: de re ele fecharia a faixa do lado (visto em 26/12/2026)
                quanto = quanto - max(vago - 0.5, 0) + 0.2
                local q = B.medidas(B.modelo(seguinte))
                quem, mot, qao, qla, vez = seguinte, m2, sao, sla, 0
                qrabo, qlarg = if q then clamp(-q.y0, 1, 8) else 2.4, if q then clamp((q.x1 - q.x0) / 2, 0.4, 1.6) else 1
                cauda = qao - qrabo
            end
            R.porque = "precisa dar re, mas ha alguem a pe atras dele"
            for _, h in ipairs(B.listar("gente", x + fx * (cauda - quanto / 2), y + fy * (cauda - quanto / 2), z, quanto / 2 + 3, 10)) do
                local ao, la = visto(h)
                if ao < cauda + 0.6 and ao > cauda - quanto - 1.5 and abs(la - qla) < qlarg + 0.7 and sim("PED::IS_PED_ON_FOOT", h) then return end
            end
            if quem ~= primeiro then
                segura(primeiro, 1.0, 5)
                if not presos[quem] then segura(quem, 1.0, 5); R.emperrado = nil; return end -- primeiro o pe no freio: quem nunca foi segurado as vezes nao sai do lugar (visto em 26/12/2026: dois de tres)
                f.recuos, f.t_recuo = (f.recuos or 0) + 1, B.agora
            end
            R.emperrado = nil
            if atras_dele and do_jogo(atras_dele) then segura(atras_dele, 0.5, 5) end -- quem esta atras nao vem chegando enquanto ele recua
            local p = { k = k0, re = qao - quanto, res = vez + 1, c = quem, para_outro = quem ~= primeiro, m = mot, x = x, y = y, z = z, r = r, t = B.agora, equipe = de_outra(quem), prox_aviso = 0.0, olha = 0.0, rabo = qrabo, larg = qlarg }
            if p.equipe then avisar("conduzindo", quem) end
            solta(quem)
            passa = p
            -- 22 = de re (medido em 25/12/2026: 0,7 m/s em 0,4 s, 2,7 em 1 s). So o tempo que precisa: nenhuma outra ordem interrompe esta, e com 4 s fixos o caminhao
            -- parava, era solto para sair e continuava de re ate o fim dos 4 s (medido em 26/12/2026, lab_comprido: 6 de 6, ate 20 m com o jogo devagar)
            p.dura = 0.7 + math.sqrt(quanto / 2.6)
            nat("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", mot, quem, 22, math.floor(p.dura * 1000))
            return
        end
        R.porque = "longe de voce"
        if dist(x + fx * (frente + 16), y + fy * (frente + 16), eu.x, eu.y) > 125 then return end -- longe demais: o jogo recolhe os carros dali, e a ordem pararia no meio
        R.porque = "nao ha outra faixa"
        if f.olhei ~= fim * k0 or (not f.da and B.agora > (f.de_novo or 0)) then -- uma vez para cada um; de novo se os cones mudaram, ou se a resposta foi nao (uma moto ficou presa por uma resposta errada, visto em 25/12/2026)
            f.olhei, f.de_novo = fim * k0, B.agora + 3
            f.da, f.nao = R.passagem(x, y, z, r, o.meia, fim, frente, lado, k0)
        end
        if not f.da then R.porque = "nao ha outra faixa: " .. tostring(f.nao); return end
        local perna = max(7.5 + nariz, (la0 - lado) / sin(SAIDA) + 1.5) -- o primeiro trecho, em diagonal: mais comprido quando ha dois batidos lado a lado para passar
        local banda = if o.largo then max(2.3, la0 - 1.9 - lado) else 2.3 -- quem vem de frente entre o muro e a linha de passagem tambem conta
        local tempo = (fim + frente + nariz + rabo + 9) / 6 + max(0, perna - 7.5 - nariz) / 5 -- segundos na outra faixa
        local carros: { [string]: boolean } = {}
        for a = -perto - 12, frente + 60, 38 do for _, c in ipairs(B.listar("carro", x + fx * a, y + fy * a, z, 24, 16)) do carros[c] = true end end -- a rua toda, de tras da fila ate quem vem la da frente
        local vem1: any, falta1, vel1 = nil, 1e9, 0.0 -- quem vem de frente, e a quantos metros de onde o outro vai passar
        local vem2: any, falta2, vel2 = nil, 1e9, 0.0 -- quem vem de tras pela faixa do lado (rua de duas faixas na mesma mao)
        local do_lado: { any } = {} -- quem esta na outra faixa, ali ao lado
        R.porque = "alguem no lugar"
        for c in pairs(carros) do -- a outra faixa e o lugar de voltar estao livres?
            if c ~= primeiro and not (o.sao and o.sao[c]) then
                local ao, la, mesmo, vel = visto(c)
                local nela = la > lado - 2.3 and la < lado + banda
                if ao > -perto + 1.5 and ao < -fim + 1 and abs(la) < 2.2 then return end -- ha alguem entre ele e a equipe (o jogador, a policia, um carro vazio)
                if nela and ao > -perto - 6 and ao < frente + 13 then table.insert(do_lado, { c = c, ao = ao, la = la, mesmo = mesmo, vel = vel }) end -- ha alguem nesse caminho
                if ao > frente + 1 and ao < frente + rabo + 14 and abs(la - o.faixa) < 1.8 and vel < 3 then return end -- nao da para voltar para a faixa
                if mesmo < 0 and ao >= frente + 13 and la < 0.5 and la > lado - 3.2 then
                    if ao - frente - 12 < falta1 then vem1, falta1, vel1 = c, ao - frente - 12, vel end
                elseif mesmo > 0 and nela and ao <= -perto - 6 and -perto - 6 - ao < falta2 then vem2, falta2, vel2 = c, -perto - 6 - ao, vel end
            end
        end
        R.porque = "vem vindo alguem"
        -- de cada lado so importa o mais perto: se ele parou, os que vem atras dele param tambem
        for _, q in ipairs({ { vem1, falta1, vel1 }, { vem2, falta2, vel2 } }) do
            local c, falta, vel = q[1], q[2], q[3]
            if c and vel > 1 and falta / vel < tempo + 0.6 then
                if B.agora - f.t > (if o.montando then 5 else 14) and not gentil[c] and falta > vel * vel / 9 + 3 and falta < 10 + vel * 1.6 and do_jogo(c) then segura_a_vez(c, falta, vel, tempo + 1) end -- a fila ja esperou bastante: este para e da a vez
                return
            end
        end
        local function a_pe(de: number, l: number): boolean -- alguem a pe no caminho?
            R.porque = "gente a pe"
            for _, h in ipairs(B.listar("gente", x + dx * l, y + dy * l, z, max(fim, frente) + 8, 16)) do
                local ao, la = visto(h)
                if ao > de and ao < frente + 9 and la < -o.meia + 0.3 and la > l - 1.8 and sim("PED::IS_PED_ON_FOOT", h) then return true end
            end
            return false
        end
        R.porque = "faixa ocupada"
        if #do_lado > 0 then
            -- parados lado a lado, um esperando o outro para sempre: a moto entre as faixas, travada ao lado do primeiro da fila, e tudo parado atras dos dois
            -- (visto no centro em 26/12/2026, mais de seis minutos). Quem esta mais a frente, com o caminho livre, passa primeiro
            local v: any = nil
            for _, q in ipairs(do_lado) do
                local a = ao_lado[q.c]
                if not a or q.vel > 0.3 or B.agora - a.visto > 3 then a = { t = B.agora, visto = 0.0 }; ao_lado[q.c] = a end
                a.visto = B.agora
                if q.vel > 0.3 then return end
                if not v or q.ao > v.ao then v = q end
            end
            local c = v.c
            if B.agora - ao_lado[c].t < 6 then return end
            local q = B.medidas(B.modelo(c))
            local nv, rv, lv = if q then clamp(q.y1, 0.5, 7) else 2.4, if q then clamp(-q.y0, 0.5, 8) else 2.4, if q then clamp((q.x1 - q.x0) / 2, 0.3, 1.6) else 1
            if v.ao + nv > -perto - 0.3 then -- (os que estao atras do meio do primeiro nao atrapalham: ficam no freio enquanto ele sai)
                local okv, mv = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", c, -1)
                if passa or v.mesmo < 0.95 or not okv or not B.valido(mv) or mv == eu.jog or not do_jogo(c) or not B.inteira(mv) or sim("VEHICLE::IS_VEHICLE_STOPPED_AT_TRAFFIC_LIGHTS", c) then return end
                local vai = min(v.la, -(o.meia + 0.55 + lv)) -- por onde ele passa: na linha dele, a pelo menos meio metro de quem esta parado a direita
                for o2 in pairs(carros) do
                    local ao, la, mesmo = visto(o2)
                    if o2 ~= c and ao > v.ao - 1 and ao < frente + rv + nv + 12 and abs(la) > 0.5 then
                        local q2 = B.medidas(B.modelo(o2))
                        local torto = math.sqrt(max(0, 1 - mesmo * mesmo))
                        local meio = (if q2 then clamp((q2.x1 - q2.x0) / 2, 0.3, 1.6) else 1) * abs(mesmo) + (if q2 then clamp((q2.y1 - q2.y0) / 2, 0.8, 7) else 2.4) * torto
                        if la > v.la then vai = min(vai, la - meio - lv - 0.35)
                        elseif la + meio > v.la - lv - 0.2 then return end -- tem alguem mesmo na frente dele: a vez e daquele
                    end
                end
                if v.la - vai > 1.3 or a_pe(v.ao, vai) then return end
                if ao_lado[c].da == nil or B.agora > (ao_lado[c].de_novo or 0) then ao_lado[c].da, ao_lado[c].de_novo = R.passagem(x, y, z, r, o.meia, min(fim, max(-v.ao, 0)), frente, vai, k0), B.agora + 3 end
                R.porque = "faixa ocupada"
                if not ao_lado[c].da then return end
                local p = { k = k0, c = c, m = mv, x = x, y = y, z = z, r = r, t = B.agora, ver = 0, prende = 0, passo = 2, fim = fim, frente = frente, nariz = nv, rabo = rv, lado = vai, volta = vai, limite = 9 + tempo * 1.6 }
                solta(c)
                p.equipe, p.prox_aviso = de_outra(c), 0.0
                if p.equipe then avisar("conduzindo", c) end
                segura(primeiro, 1.0, 5)
                if seguir(p, frente + rv + nv + 4, vai, 6.5) then ao_lado[c] = nil; passa = p elseif p.equipe then avisar("passou", c) end
                return
            end
            for _, u in ipairs(do_lado) do if do_jogo(u.c) then segura(u.c, 0.5, tempo + 1) end end
        end
        if a_pe(-fim - 6, lado) then return end
        local p = { k = k0, c = primeiro, m = m, x = x, y = y, z = z, r = r, t = B.agora, ver = 0, prende = 0, passo = 1, ao0 = -perto, fim = fim, frente = frente, nariz = nariz, rabo = rabo, lado = lado, volta = if o.largo then o.faixa else min(o.faixa, 0.4), banda = banda, limite = 9 + tempo * 1.6 }
        solta(primeiro)
        p.equipe, p.prox_aviso = de_outra(primeiro), 0.0
        if p.equipe then avisar("conduzindo", primeiro) end -- antes da ordem: o dono dele para de mandar
        -- aponta para longe, a 40 graus: assim ele vira o volante todo e sai em 4 m. Mirando logo na outra faixa ele virava pouco, ficava preso na traseira e desistia (visto em 25/12/2026)
        if seguir(p, -perto + perna * cos(SAIDA), la0 - perna * sin(SAIDA), 6) then na_fila[primeiro] = nil; passa = p; return end
        if p.equipe then avisar("passou", primeiro) end
        f.t = B.agora -- a ordem nao foi: continua parado ali e tenta de novo daqui a pouco
        segura(primeiro, 1.0, 2.5)
    end
    -- ------------------------------------------------------------------ engarrafamento sem motivo
    -- No centro, uma viatura da policia do jogo perdeu a ordem de andar e ficou torta na faixa; quem vinha atras parou, um ciclista ficou preso na saida do
    -- cruzamento, e uma minivan no meio dele, esperando a saida abrir. Ficaram todos ali mais de dez minutos, e o caminhao da obra e o furgao da entrega desistiram
    -- na fila (visto em 26/12/2026; na noite anterior foram quatro minutos no mesmo lugar). Numa rua de verdade alguem segue, e quem esta atras contorna.
    -- 1. quem esta parado fora do sinal, sem ninguem na frente e com gente esperando atras: a mesma ordem de passear que o jogo da a ele, dada de novo, basta (a
    --    minivan andou na hora, e a fila inteira atras dela);
    -- 2. quem ficou atras de um que nao anda (a viatura, um carro largado, o seu, que voce deixou no meio da rua): contorna, com a mesma manobra de quem passa
    --    pelas equipes. So a ordem de passear nao bastou: um saiu em 107 s, outro nao saiu.
    -- Policia, missao e carro de outro mod nunca recebem ordem. A lista do jogo so devolve os uns 40 carros mais perto de um ponto (no centro ha dezenas de
    -- patinetes na calcada): olha um pedaco da vizinhanca por vez
    local atolados: { [string]: any } = {} -- quem espera, com motorista e motor ligado
    local pedras: { [string]: any } = {} -- quem esta parado na frente de alguem
    R.n_desatolou, R.atolados, R.pedras = 0, atolados, pedras
    local PACIENCIA = 45 -- segundos ate alguem estranhar
    local BATIDO = 12 -- um carro queimado ou destruido nao vai sair dali: ninguem espera tanto
    local ficha: any
    local PEDACOS: { { number } } = { { 0, 0 } }
    for i = 0, 5 do table.insert(PEDACOS, { 34 * cos(i * pi / 3), 34 * sin(i * pi / 3) }) end
    for i = 0, 11 do table.insert(PEDACOS, { 64 * cos(i * pi / 6 + 0.26), 64 * sin(i * pi / 6 + 0.26) }) end
    local pedaco, prox_atolado = 0, 0.0
    local pedra: any = nil -- a que esta sendo contornada agora: { h, x, y, z, r, jeito, ate }
    -- o carro parado logo na frente de um ponto, na mesma faixa -> alca, se ele anda
    local function na_frente_de(h: any, x: number, y: number, z: number, r: number, comp: number): (any, boolean)
        local fx, fy, dx, dy = -sin(r), cos(r), cos(r), sin(r)
        local melhor: any, menor, andando = nil, 1e9, false
        for _, c in ipairs(B.listar("carro", x + fx * (comp + 5), y + fy * (comp + 5), z, 9, 40)) do
            local cx, cy = B.onde(c)
            if cx and c ~= h then
                local ao, la = (cx - x) * fx + (cy - y) * fy, (cx - x) * dx + (cy - y) * dy
                local atravessa = abs(la) >= 2.9 and abs(la) < 3.9 and ao > 0 and ao < comp + 11 and abs(la) < 1.2 + abs(sin(R.rumo_de(c) - r)) * 2.5 and ficha(c, cx, cy).batido -- um batido atravessado: o meio dele esta na outra faixa, o bico fecha esta
                if ao > 0 and ao < comp + 11 and (abs(la) < 2.9 or atravessa) and ao < menor and na_pista(cx, cy, z + 0.3) then melhor, menor, andando = c, ao, B.vel(c) > 0.4 end
            end
        end
        return melhor, andando
    end
    local function no_semaforo(c: any): boolean return sim("VEHICLE::IS_VEHICLE_STOPPED_AT_TRAFFIC_LIGHTS", c) or sim("VEHICLE::IS_VEHICLE_BEING_BROUGHT_TO_HALT", c) end -- no sinal, ou alguem segura ele
    -- Depois de um susto (explosao, tiro) muita gente larga o carro ligado no meio da rua e corre. No jogo ninguem volta: a avenida ficou fechada para sempre, com
    -- um carro destruido e quatro largados (visto em 27/12/2026). Passado o perigo, alguem que esta a pe ali por perto volta para o volante e segue viagem
    local voltando: { any } = {} -- { c = o carro, h = quem volta, t, sentou? }
    local prox_volta = 0.0
    R.n_donos, R.voltando = 0, voltando
    local recusou: { [string]: number } = {} -- quem ja tentou e nao conseguiu (preso entre dois carros, sem caminho ate a porta): por uns minutos ninguem insiste com a mesma pessoa
    -- a ordem de entrar num carro e a de numero 48 (medido em 27/12/2026: 0 = esperando, 1 = fazendo; outra coisa = acabou sem entrar)
    local function ainda_tenta(h: any): boolean
        local ok, s = nat("TASK::GET_SCRIPT_TASK_STATUS", "h,u32,b->i32", h, 48, true)
        return not ok or s == 0 or s == 1
    end
    local function entrar_no_carro(v: any, d: number)
        v.indo, v.ordem = false, B.agora
        B.ocupar(v.h, 50)
        nat("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", v.h, v.c, 45000, -1, if d > 14 then 2.0 else 1.0, 0)
    end
    local function ate_a_porta(v: any): boolean -- a pe ate o lado do motorista (ou o outro lado, se ali tem um carro encostado)
        local x, y, z = B.onde(v.c)
        if not x then return false end
        local r = R.rumo_de(v.c)
        for _, lado in ipairs({ -2.3, 2.3 }) do
            local px, py = x + cos(r) * lado, y + sin(r) * lado
            local livre = true
            for _, o in ipairs(B.listar("carro", x, y, z, 5, 12)) do
                local ox, oy = B.onde(o)
                if ox and o ~= v.c then
                    local de_lado, ao = ((ox - x) * cos(r) + (oy - y) * sin(r)) * lado, -(ox - x) * sin(r) + (oy - y) * cos(r)
                    if de_lado > 0 and de_lado < 2.6 * abs(lado) and abs(ao) < 3.2 then livre = false end -- encostado: a porta nem abre
                end
            end
            if livre then
                v.indo, v.px, v.py = true, px, py
                B.ocupar(v.h, 60)
                B.ir(v.h, px, py, z, 2)
                return true
            end
        end
        return false
    end
    -- de longe a ordem de entrar no carro morre em 2 s (visto em 27/12/2026, de 28 a 43 m; a 12 e a 21 m ela funciona): de longe a pessoa vai primeiro ate a porta
    local function mandar_voltar(h: any, c: any, d: number)
        local x, y = B.onde(h)
        local v: any = { c = c, h = h, t = B.agora, x = x, y = y, d = d }
        nat("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true) -- com o fogo e a multidao ali perto, o susto desfazia a ordem e a pessoa se afastava de novo (visto em 27/12/2026)
        if d <= 14 or not ate_a_porta(v) then entrar_no_carro(v, d) end
        table.insert(voltando, v)
    end
    local function fim_da_volta(i: number) -- entrou, desistiu ou outro assumiu: volta a reagir como qualquer um
        local v = table.remove(voltando, i) :: any
        if v and B.existe(v.h) then nat("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", v.h, false) end
    end
    function R.volte(h: any, c: any) -- o motorista de uma equipe que se desfez: volta para o furgao e vai embora
        if not B.inteira(h) or not B.existe(c) or not sim("PED::IS_PED_ON_FOOT", h) or sim("ENTITY::IS_ENTITY_DEAD", h) then return end
        local x, y = B.onde(h)
        local cx, cy = B.onde(c)
        if x and cx then mandar_voltar(h, c, dist(x, y, cx, cy)) end
    end
    -- por que mao o socorro chega mais depressa a um acidente? Conta quem esta parado, com gente ao volante, antes do lugar em cada mao. Devolve o rumo da mao
    -- livre, ou nil quando as duas estao parecidas ou a rua tem uma mao so (visto em 27/12/2026: o guincho entrou atras de uma fila de 280 m, com a outra mao vazia)
    function R.lado_livre(x: number, y: number, z: number, evita: number?): number? -- evita: a mao em que a equipe anterior ficou presa
        local nx, _, _, nr = B.estrada(x, y, z)
        if not nx then return nil end
        local function mao(quer: number): number? -- essa mao existe mesmo aqui?
            for _, q in ipairs({ { 0, 0 }, { 3, 0 }, { 6, 0 }, { 9, 0 }, { 5, 8 }, { 5, -8 } }) do
                local ax, ay, _, ar = B.estrada(x + cos(quer) * q[1] - sin(quer) * q[2], y + sin(quer) * q[1] + cos(quer) * q[2], z)
                if ax and cos(ar - quer) > 0.7 and dist(ax, ay, x, y) < 22 then return ar end
            end
            return nil
        end
        if evita then return mao(evita + pi) end
        local fx, fy, ida, volta_ = -sin(nr), cos(nr), 0, 0
        local fila: { [any]: boolean } = {}
        for k = -84, 84, 28 do for _, c in ipairs(B.listar("carro", x + fx * k, y + fy * k, z, 18, 40)) do fila[c] = true end end -- ao longo da rua: numa avenida cheia, uma lista so para nos 40 mais perto (35 m)
        for c in pairs(fila) do
            local cx, cy = B.onde(c)
            if cx and B.vel(c) < 0.6 and abs((cx - x) * cos(nr) + (cy - y) * sin(nr)) < 11 then
                local ao, mesma = (cx - x) * fx + (cy - y) * fy, cos(R.rumo_de(c) - nr)
                if (mesma > 0.7 and ao < -7) or (mesma < -0.7 and ao > 7) then
                    local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", c, -1)
                    if ok and B.valido(m) then if mesma > 0 then ida += 1 else volta_ += 1 end end
                end
            end
        end
        if abs(ida - volta_) < 3 then return nil end
        return mao(if ida < volta_ then nr else nr + pi)
    end
    -- um carro destruido ou em chamas ali por perto? (equipe de servico nenhuma comeca trabalho ao lado de um acidente)
    function R.acidente(x: number, y: number, z: number, raio: number): boolean
        local ok, n = nat("FIRE::GET_NUMBER_OF_FIRES_IN_RANGE", "v3,f32->i32", x, y, z, raio)
        if ok and type(n) == "number" and n > 0 then return true end
        for _, c in ipairs(B.listar("carro", x, y, z, raio, 48)) do
            if sim("ENTITY::IS_ENTITY_DEAD", c) then return true end
            local okv, vida = nat("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", c)
            if okv and type(vida) == "number" and vida <= 0 then return true end
        end
        return false
    end
    local function sem_perigo(x: number, y: number, z: number): boolean
        local E = B.E
        if eu.procurado > 0 or B.agora - eu.tiro < 25 or E.missao == true or (E.tornado or 1e6) < 2500 or E.furacao == "landfall" then return false end
        local ok, n = nat("FIRE::GET_NUMBER_OF_FIRES_IN_RANGE", "v3,f32->i32", x, y, z, 22.0)
        return not (ok and type(n) == "number" and n > 0)
    end
    local function sem_motorista(c: any, a: any, x: number, y: number, z: number)
        if dist(x, y, eu.x, eu.y) > 75 or not B.a_vista(x, y, z, 2.5) or not na_pista(x, y, z + 0.3) then a.so = nil; return end -- longe ou fora da vista o jogo guarda o motorista em resumo: ele pode estar la
        if sim("ENTITY::IS_ENTITY_DEAD", c) then return end
        local okd, anda = nat("VEHICLE::IS_VEHICLE_DRIVEABLE", "h,b,b->b", c, false, false)
        local okv, vida = nat("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", c)
        if (okd and anda == false) or (okv and type(vida) == "number" and (if vida > 20 then vida / 1000 else vida) < 0.5) then return end -- queimado ou estragado: ninguem volta para ele (neste jogo a saude do motor vai de 0 a 1)
        if not sem_perigo(x, y, z) then a.so = B.agora; return end
        a.so = a.so or B.agora
        if B.agora - a.so < 9 or #voltando >= 4 or (a.chamados or 0) >= 6 or B.agora < (a.chama or 0) then return end
        local ok, ultimo = nat("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
        if c == eu.carro or (ok and ultimo == c) then return end
        local usados: { [string]: boolean } = {}
        for _, v in ipairs(voltando) do if v.c == c then return end; usados[v.h] = true end
        a.chama = B.agora + 4
        local melhor: any, dm = nil, 45
        -- o jogo lembra quem dirigia, enquanto essa pessoa ainda existe: quem volta e o dono. Se ele ainda esta correndo de medo, o carro espera um pouco por ele
        local okq, dono = nat("VEHICLE::GET_LAST_PED_IN_VEHICLE_SEAT", "h,i32->h", c, -1)
        if okq and B.valido(dono) and dono ~= eu.jog and B.agora > (recusou[dono] or 0) and not usados[dono] and B.inteira(dono) and not sim("ENTITY::IS_ENTITY_DEAD", dono) then
            local hx, hy, hz = B.onde(dono)
            local d = if hx then dist(hx, hy, x, y) else 1e9
            if d < 80 and abs(hz - z) < 6 then
                if B.comum(dono) then melhor, dm = dono, d elseif B.agora - a.so < 35 then return end
            end
        end
        local era_dono = melhor ~= nil
        if not melhor then
            for _, h in ipairs(B.listar("gente", x, y, z, 45, 48)) do
                local hx, hy, hz = B.onde(h)
                if hx and not usados[h] and B.agora > (recusou[h] or 0) and abs(hz - z) < 4 then
                    local d = dist(hx, hy, x, y)
                    if d < dm and B.comum(h) then melhor, dm = h, d end
                end
            end
        end
        if not melhor then return end
        a.chamados = (a.chamados or 0) + 1
        mandar_voltar(melhor, c, dm)
        B.log(string.format("motorista volta para o carro largado em %.0f %.0f, a %.0f m dele%s", x, y, dm, if era_dono then " (o dono)" else ""))
    end
    local function cuidar_voltando()
        if #voltando == 0 or B.agora < prox_volta then return end
        prox_volta = B.agora + 0.4
        for i = #voltando, 1, -1 do
            local v = voltando[i]
            local x, y, z = B.onde(v.c)
            local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", v.c, -1)
            if not x or not B.existe(v.h) or (ok and B.valido(m) and m ~= v.h) then fim_da_volta(i) -- outro ja assumiu
            elseif ok and m == v.h then
                v.sentou = v.sentou or B.agora
                if B.agora - v.sentou > 1.6 then fim_da_volta(i); R.n_donos += 1; R.embora(v.h, v.c) end
            elseif v.indo and B.agora - v.t < 40 and sem_perigo(x, y, z) then -- ainda a caminho da porta
                local hx, hy = B.onde(v.h)
                local d = if hx then dist(hx, hy, x, y) else 0
                if d < 7 then entrar_no_carro(v, d) -- ja esta ao lado
                elseif B.agora - (v.olhou or v.t) > 5 then -- a cada 5 s: chegou mais perto?
                    v.olhou = B.agora
                    if d > v.d - 1.5 then v.indo, v.ordem = false, -1e9 end -- nao: sem caminho, deixa outra pessoa tentar
                    v.d = d
                end
            elseif B.agora - v.t > 60 or not sem_perigo(x, y, z) or v.indo or v.ordem < 0 or (B.agora - v.ordem > 1.5 and not ainda_tenta(v.h)) or (B.agora - v.ordem > 8 and v.x and dist(v.x, v.y, B.onde(v.h) or v.x, select(2, B.onde(v.h)) or v.y) < 0.4) then
                fim_da_volta(i)
                local at = atolados[v.c]
                if sem_perigo(x, y, z) then recusou[v.h] = B.agora + 240 elseif at then at.chamados = max(0, (at.chamados or 1) - 1); at.so = B.agora end -- a proxima tentativa ja e com outra pessoa (se foi por causa de outro estouro, a culpa nao e dela)
                local hx, hy = B.onde(v.h)
                B.log(string.format("motorista desistiu do carro largado em %.0f %.0f: ainda a %.0f m dele, em %.0f s", x, y, if hx then dist(hx, hy, x, y) else -1, B.agora - v.t))
                if B.inteira(v.h) then B.parar(v.h) end
            end
        end
    end
    -- o que se sabe de um carro parado na frente de alguem. serve = ele pode ser contornado; mudo = nunca recebe ordem de andar (a policia, um carro vazio, o seu)
    ficha = function(f: any, x: number, y: number): any
        local p = pedras[f]
        if not p or dist(p.x, p.y, x, y) > 1 then
            local ok, tipo = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", f)
            local policia = sim("VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE", f)
            local ok2, ultimo = nat("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
            local seu = f == eu.carro or (ok2 and ultimo == f) -- o que voce deixou no meio da rua
            local ok3, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", f, -1)
            local vazio = ok3 and not B.valido(m) and not sim("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", f)
            -- (o carro das nossas equipes, e o de uma missao, tem quem cuide da fila dele; o onibus parado no ponto ja vai sair)
            p = { x = x, y = y, desde = if atolados[f] then atolados[f].desde else B.agora, mudo = policia or seu or vazio, serve = policia or seu or (ok and tipo < 7 and tipo ~= 5) }
            pedras[f] = p
        end
        p.visto = B.agora
        if not p.batido and B.agora > (p.olha or 0) then -- queimado ou destruido? (tambem se foi depois de parar)
            p.olha = B.agora + 4
            local okd, anda = nat("VEHICLE::IS_VEHICLE_DRIVEABLE", "h,b,b->b", f, false, false)
            local okm, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", f, -1)
            if okm and not B.valido(m) and dist(x, y, eu.x, eu.y) < 75 and B.a_vista(x, y, eu.z, 2.5) then p.so = p.so or B.agora else p.so = nil end
            local at = atolados[f]
            local quebrou = at ~= nil and at.vezes >= 3 and B.agora > at.manda -- tres ordens de seguir, sem ninguem na frente, e nem se mexeu: a explosao estragou ele
            if p.serve and (quebrou or sim("ENTITY::IS_ENTITY_DEAD", f) or (okd and anda == false) or (p.so and B.agora - p.so > 40)) then p.batido, p.mudo = true, true end -- (largado ligado, e ninguem voltou)
        end
        if no_semaforo(f) or sim("FIRE::IS_ENTITY_ON_FIRE", f) then p.desde = B.agora end -- (ao lado do fogo ninguem passa: so depois de apagado)
        for _, v in ipairs(voltando) do if v.c == f then p.desde = B.agora end end -- o dono ja vem vindo
        return p
    end
    -- quem esta na ponta da fila tem um bom motivo para esperar? Entao ninguem manda ele andar, e ninguem passa por ele
    local function tem_motivo(c: any, x: number, y: number, z: number, r: number, comp: number): boolean
        local fx, fy = -sin(r), cos(r)
        for _, h in ipairs(B.listar("gente", x + fx * (comp + 2.2), y + fy * (comp + 2.2), z, 2.4, 6)) do if sim("PED::IS_PED_ON_FOOT", h) then return true end end -- alguem a pe na frente dele
        for _, o in ipairs(B.listar("carro", x + fx * (comp + 22), y + fy * (comp + 22), z, 18, 40)) do -- um carro de equipe (ou de missao) parado um pouco adiante, com os cones dele antes: quem cuida da fila e ela
            local ox, oy = B.onde(o)
            if ox and o ~= c and B.vel(o) < 0.4 and (ox - x) * fx + (oy - y) * fy > 0 and abs((ox - x) * cos(r) + (oy - y) * sin(r)) < 5 then
                local ok, tipo = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", o)
                if ok and tipo >= 7 and not sim("VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE", o) then return true end
            end
        end
        for _, q in ipairs(R.esquinas({ x = x, y = y, z = z, r = r }, 8, 30)) do -- ainda antes de uma esquina, com a saida dela cheia: quem entra fecha o cruzamento
            for _, o in ipairs(B.listar("carro", x + fx * (q.k + 11), y + fy * (q.k + 11), z, 11, 40)) do
                local ox, oy = B.onde(o)
                if ox and o ~= c and B.vel(o) < 0.6 and (ox - x) * fx + (oy - y) * fy > q.k and abs((ox - x) * cos(r) + (oy - y) * sin(r)) < 2.6 and na_pista(ox, oy, z + 0.3) then return true end
            end
        end
        return false
    end
    -- a equipe que ja encostou ali cuida da fila dela
    local function equipe_parada(x: number, y: number, z: number, raio: number): boolean
        local ok2, ultimo = nat("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
        for _, o in ipairs(B.listar("carro", x, y, z, raio, 40)) do
            if o ~= eu.carro and not (ok2 and o == ultimo) and B.vel(o) < 0.4 and not rodando[o] and not de_equipe[o] then
                local ok, tipo = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", o)
                if ok and type(tipo) == "number" and tipo >= 7 and not sim("VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE", o) then return true end
            end
        end
        return false
    end
    -- Dois carros queimados lado a lado fechavam a avenida dos dois lados, e nem o caminhao dos bombeiros nem o guincho passavam (visto em 27/12/2026). Junta ao
    -- primeiro todos os que estreitam a passagem: larg = metade da largura de quem vai passar, cx, cy = onde ele espera. Devolve false se ainda e cedo
    local function juntar_batidos(fila: { any }, q: any, rr: number, larg: number, cx: number, cy: number, k: number): boolean
        local gx, gy, ex, ey = -sin(rr), cos(rr), cos(rr) * k, sin(rr) * k
        local function ocupa(u: any): (number, number, number, number) -- metros adiante (de, ate) e para o lado (de, ate)
            local ao, la = (u.x - q.x) * gx + (u.y - q.y) * gy, (u.x - q.x) * ex + (u.y - q.y) * ey
            local c, s = abs(cos(u.r - rr)), abs(sin(u.r - rr))
            local a, l = c * u.comp + s * u.meia, c * u.meia + s * u.comp
            return ao - a, ao + a, la - l, la + l
        end
        local de, ate, esq = 1e9, -1e9, 1e9
        local ja: { [string]: boolean } = {}
        for _, u in ipairs(fila) do local a, b, c = ocupa(u); de, ate, esq = min(de, a), max(ate, b), min(esq, c); ja[u.h] = true end
        local lane = (cx - q.x) * ex + (cy - q.y) * ey + larg + 0.3 -- o lado direito da faixa de quem espera
        local outros: { any } = {}
        for _, o in ipairs(B.listar("carro", q.x, q.y, q.z, 16, 50)) do
            local ox, oy, oz = B.onde(o)
            if ox and not ja[o] and B.vel(o) < 0.2 and not B.meus[o] and not de_equipe[o] and na_pista(ox, oy, oz + 0.3) then
                local p = ficha(o, ox, oy)
                if p.serve and p.mudo then
                    local meia, comp = R.tamanho(B.modelo(o))
                    table.insert(outros, { h = o, x = ox, y = oy, z = oz, r = R.rumo_de(o), meia = meia, comp = comp, p = p })
                end
            end
        end
        local mudou = true
        while mudou and #fila < 7 do
            mudou = false
            for i, u in ipairs(outros) do
                local a, b, c, d = ocupa(u)
                if b > de - 1 and a < ate + 9 and d > esq - (1.25 + 2 * larg) and c < lane then
                    if B.agora - u.p.desde < 5 then return false end -- ainda queima, ou acabou de parar
                    de, ate, esq = min(de, a), max(ate, b), min(esq, c)
                    table.insert(fila, 1, u)
                    table.remove(outros, i)
                    mudou = true
                    break
                end
            end
        end
        return true
    end
    local function medir_pedra(q: any) -- o espaco que eles ocupam, atravessados como estao
        local k0 = q.k or 1
        local gx, gy, ex, ey = -sin(q.r), cos(q.r), cos(q.r) * k0, sin(q.r) * k0
        local tras, frente, esq, dir = -1e9, -1e9, 1e9, -1e9
        local cantos: { { number } } = {}
        local minha, na_minha = (q.cx - q.qx) * ex + (q.cy - q.qy) * ey, -1e9 -- a faixa de quem espera, e a traseira do primeiro que fecha essa faixa (outro batido, mais para tras, pode estar so do lado)
        for _, u in ipairs(q.fila) do
            local t1, e1, d1 = -1e9, 1e9, -1e9
            local ao, la = (u.x - q.qx) * gx + (u.y - q.qy) * gy, (u.x - q.qx) * ex + (u.y - q.qy) * ey
            local c, s = cos(u.r - q.r), sin(u.r - q.r)
            for _, k in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do -- cada canto dele, na linha da rua
                local l, a = k[1] * u.meia, k[2] * u.comp
                local ca, cl = ao + a * c + l * s, la + (l * c - a * s) * k0
                table.insert(cantos, { -ca, cl })
                tras, frente, esq, dir = max(tras, -ca), max(frente, ca), min(esq, cl), max(dir, cl)
                t1, e1, d1 = max(t1, -ca), min(e1, cl), max(d1, cl)
            end
            if e1 < minha + 1.1 and d1 > minha - 1.1 then na_minha = max(na_minha, t1) end
        end
        local meio = (esq + dir) / 2
        for _, k in ipairs(cantos) do k[2] -= meio end
        q.x, q.y = q.qx + ex * meio, q.qy + ey * meio
        local sao: { [string]: boolean } = {}
        for _, u in ipairs(q.fila) do sao[u.h] = true end
        q.jeito = { k = k0, sao = sao, meia = (dir - esq) / 2, na_faixa = if q.largo and na_minha > -1e8 then na_minha else nil, traseira = tras, fim = tras, frente = frente, cantos = cantos, folga = 1, espera = 1.2, largo = q.largo, faixa = clamp((q.cx - q.x) * ex + (q.cy - q.y) * ey, -2.4, if q.largo then max(1, (dir - esq) / 2 + 0.4) else 1) }
    end
    -- o muro visto por um dos lados, e se por ali da para passar agora. nil = ainda e cedo
    local function por_um_lado(cadeia: { any }, u: any, rr: number, larg: number, cx: number, cy: number, k: number): (any, boolean)
        local l = table.clone(cadeia)
        if not juntar_batidos(l, u, rr, larg, cx, cy, k) then return nil, false end
        local g: any = { fila = l, base = #l, cadeia = cadeia, u = u, qx = u.x, qy = u.y, z = u.z, r = rr, ate = B.agora + 8, cx = cx, cy = cy, largo = true, larg = larg, k = k, lado_em = B.agora }
        medir_pedra(g)
        local j = g.jeito
        local lado = -(j.meia + 1.15 + larg)
        if not R.passagem(g.x, g.y, g.z, rr, j.meia, j.fim, j.frente, lado, k) then return g, false end
        local gx, gy, ex, ey = -sin(rr), cos(rr), cos(rr) * k, sin(rr) * k
        for _, o in ipairs(B.listar("carro", g.x + ex * lado, g.y + ey * lado, g.z, (j.fim + j.frente) / 2 + 9, 40)) do -- carro estacionado, ou a fila da outra mao, bem no caminho
            local ox, oy = B.onde(o)
            if ox and not j.sao[o] and B.vel(o) < 0.5 then
                local ao, la = (ox - g.x) * gx + (oy - g.y) * gy, (ox - g.x) * ex + (oy - g.y) * ey
                if abs(la - lado) < 1.05 + larg and ao > -j.fim - 1 and ao < j.frente + 5 then return g, false end
            end
        end
        for _, d in ipairs({ lado - larg, lado + larg }) do -- poste, arvore, vaso, mureta
            local ax, ay, bx, by = g.x - gx * j.fim + ex * d, g.y - gy * j.fim + ey * d, g.x + gx * (j.frente + 3) + ex * d, g.y + gy * (j.frente + 3) + ey * d
            local az, bz = B.chao(ax, ay, g.z + 1), B.chao(bx, by, g.z + 1)
            if not az or not bz or abs(az - bz) > 2 or B.tapado(ax, ay, az + 0.7, bx, by, bz + 0.7) then return g, false end
        end
        return g, true
    end
    -- c espera ha um tempo: e a ponta da fila, ou ha uma pedra na frente dele?
    local function olhar_atolado(c: any, a: any, x: number, y: number, z: number)
        local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", c, -1)
        if ok and not B.valido(m) and a.serve then sem_motorista(c, a, x, y, z); return end
        if not ok or not B.valido(m) or m == eu.jog or not B.inteira(m) or not na_pista(x, y, z + 0.3) then return end
        local r = R.rumo_de(c)
        local fx, fy = -sin(r), cos(r)
        local _, comp = R.tamanho(B.modelo(c))
        local f, andando = na_frente_de(c, x, y, z, r, comp)
        if f == nil then
            if not a.serve or B.agora - a.desde < PACIENCIA or a.vezes >= 4 or B.agora < a.manda then return end
            local atras = false
            for _, o in ipairs(B.listar("carro", x - fx * (comp + 9), y - fy * (comp + 9), z, 11, 40)) do
                if o ~= c and B.vel(o) < 0.4 and sim("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", o) then atras = true; break end
            end
            if not atras then return end -- sozinho ali: pode estar esperando alguem
            if tem_motivo(c, x, y, z, r, comp) then return end
            a.vezes += 1
            a.manda = B.agora + 15
            R.n_desatolou += 1
            B.log(string.format("transito parado sem motivo em %.0f %.0f ha %.0f s: manda seguir", x, y, B.agora - a.desde))
            local ok3, classe = nat("VEHICLE::GET_VEHICLE_CLASS", "h->u32", c)
            nat("TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", m, c, if ok3 and classe == 13 then 5.0 else 11.0, CALMO, false) -- (13 = bicicleta)
            return
        end
        if andando or pedra then return end
        -- sobe a fila ate a ponta. Atras da viatura parada pode haver outra, que tambem nao recebe ordem (visto em 26/12/2026): as duas viram uma pedra so
        local fila: { any } = {}
        while true do
            local ux, uy, uz = B.onde(f)
            if not ux or #fila >= 4 or B.meus[f] or de_equipe[f] then return end
            local p = ficha(f, ux, uy)
            if not p.serve or B.agora - p.desde < (if p.batido then BATIDO elseif #fila == 0 then 20 else PACIENCIA) then return end
            local ru = R.rumo_de(f)
            local meia, comp2 = R.tamanho(B.modelo(f))
            table.insert(fila, { h = f, x = ux, y = uy, z = uz, r = ru, meia = meia, comp = comp2, p = p })
            local f2, anda2 = na_frente_de(f, ux, uy, uz, if p.batido then r else ru, comp2)
            if f2 == nil or (p.batido and (anda2 or not ficha(f2, B.onde(f2)).mudo)) then break end -- (depois de um batido, quem segue ja esta com a rua livre)
            if anda2 or not p.mudo or f2 == c then return end -- um motorista comum esperando alguem: a vez e dele
            f = f2
        end
        local q = fila[#fila] -- a ponta
        if B.agora - q.p.desde < (if q.p.batido then BATIDO else PACIENCIA) then return end
        if not q.p.mudo then
            if tem_motivo(q.h, q.x, q.y, q.z, q.r, q.comp) then return end
            local dele = atolados[q.h]
            if dele and dele.serve and dele.vezes < 2 and B.agora - q.p.desde < PACIENCIA + 40 then return end -- primeiro mandam ele seguir
        end
        if q.p.batido and equipe_parada(q.x, q.y, q.z, 26) then return end
        local nx, ny, _, rr = B.estrada(q.x, q.y, q.z)
        if not nx then return end
        if q.p.batido and cos(rr - r) < 0 then rr += pi end -- (o batido pode ter vindo da outra mao, e estar atravessado: vale o rumo de quem espera)
        if (not q.p.batido and cos(rr - q.r) < 0.7) or cos(rr - r) < 0.7 then return end
        for _, e in ipairs(R.esquinas({ x = q.x, y = q.y, z = q.z, r = rr }, -8, 44)) do if (e.sinal and (not q.p.batido or e.k < 28)) or abs(e.k) < 16 then q.p.desde = B.agora - PACIENCIA + 8; return end end -- perto de um sinal ou no meio da esquina: em linha reta ninguem olha o sinal (a manobra acaba uns 14 m depois do batido)
        if q.p.batido then -- pela direita, se ainda sobra rua do lado dele (ciclovia, faixa de onibus); senao pela outra mao, como sempre
            local larg = clamp((R.tamanho(B.modelo(c))), 0.4, 1.6)
            for _, k in ipairs({ -1, 1 }) do
                local g, deu = por_um_lado(fila, q, rr, larg, x, y, k)
                if g == nil then return end
                if deu or k == 1 then pedra = g; break end
            end
        else
            pedra = { fila = fila, base = #fila, qx = q.x, qy = q.y, z = q.z, r = rr, ate = B.agora + 8, cx = x, cy = y }
            medir_pedra(pedra)
        end
        B.log(string.format("%d parado(s) na faixa em %.0f %.0f ha %.0f s: quem esta atras contorna", #fila, q.x, q.y, B.agora - q.p.desde))
    end
    function R.pedra_agora(): any return pedra end -- (para os testes)
    function R.desatolar() -- em todo quadro, num script so
        local antes = R.n_passou
        R.passando()
        cuidar_voltando()
        if R.n_passou > antes then R.n_desatolou += 1 end
        local q = pedra
        if q then
            local saiu = eu.procurado > 0 or (B.agora > q.ate and not passa)
            for _, u in ipairs(q.fila) do
                local x, y = B.onde(u.h)
                if not x or dist(x, y, u.x, u.y) > 1 then saiu = true end
            end
            if saiu then pedra = nil
            else
                if passa or not R.bico then q.lado_em = B.agora
                elseif q.largo and B.agora - q.lado_em > 14 then -- deste lado ninguem consegue: tenta pelo outro
                    q.lado_em = B.agora
                    local g, deu = por_um_lado(q.cadeia, q.u, q.r, q.larg, q.cx, q.cy, -q.k)
                    if g and deu then pedra, q = g, g end
                end
                R.contornar(q.x, q.y, q.z, q.r, q.jeito)
                if R.bico then q.ate = B.agora + 8 end -- ainda ha alguem atras
                -- o primeiro nao tem como sair (colado na pedra, e outro colado nele): os de tras passam por ele tambem. A vez dele chega quando houver lugar para a re
                if passa or not R.emperrado then q.emperrou = nil else q.emperrou = q.emperrou or B.agora end
                if R.bico or passa then q.vago = nil else q.vago = q.vago or B.agora end
                if q.emperrou and B.agora - q.emperrou > 8 and #q.fila < q.base + 4 then
                    local c = R.emperrado
                    local x, y, z = B.onde(c)
                    if x then
                        local meia, comp = R.tamanho(B.modelo(c))
                        table.insert(q.fila, { h = c, x = x, y = y, z = z, r = R.rumo_de(c), meia = meia, comp = comp })
                        medir_pedra(q)
                        B.log(string.format("sem lugar para sair em %.0f %.0f: os de tras passam primeiro (%d)", x, y, #q.fila - q.base))
                    end
                    q.emperrou, q.ate = nil, B.agora + 8
                elseif q.vago and B.agora - q.vago > 2.5 and #q.fila > q.base then -- ninguem mais atras: agora ele pode dar re
                    table.remove(q.fila)
                    medir_pedra(q)
                    q.vago, q.ate = nil, B.agora + 8
                end
            end
        end
        if B.agora < prox_atolado or eu.procurado > 0 or B.cego() then return end
        prox_atolado = B.agora + 0.45
        pedaco = pedaco % #PEDACOS + 1
        if pedaco == 1 then
            for c, a in pairs(atolados) do if a.visto < B.agora - 22 then atolados[c] = nil end end
            for c, p in pairs(pedras) do if p.visto < B.agora - 25 then pedras[c] = nil end end
        end
        local p = PEDACOS[pedaco]
        local da_vez: { any } = {}
        for _, c in ipairs(B.listar("carro", eu.x + p[1], eu.y + p[2], eu.z, 21, 56)) do
            local x, y, z = B.onde(c)
            if x and c ~= eu.carro and not B.meus[c] and B.vel(c) < 0.4 then
                local a = atolados[c]
                if not a or dist(a.x, a.y, x, y) > 1 then
                    if not sim("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", c) then continue end -- estacionado, patinete
                    local ok, tipo = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", c)
                    a = { x = x, y = y, desde = B.agora, vezes = 0, manda = 0.0, prox = 0.0, visto = 0.0, serve = ok and tipo == 6 }
                    atolados[c] = a
                end
                if no_semaforo(c) then a.desde = B.agora end
                a.visto = B.agora
                if (a.serve or de_outra(c)) and B.agora - a.desde > 8 and B.agora > a.prox then table.insert(da_vez, { c = c, a = a, x = x, y = y, z = z }) end -- (o carro de uma equipe nossa, preso na fila, so entra na manobra de contorno: a viagem dele e com o dono)
            end
        end
        table.sort(da_vez, function(u, v) return u.a.prox < v.a.prox end) -- tres por vez, a comecar por quem espera ha mais tempo: na ordem da lista, o quarto da fila nunca era olhado (visto na bancada em 26/12/2026)
        for i = 1, min(3, #da_vez) do
            local u = da_vez[i]
            u.a.prox = B.agora + 6
            olhar_atolado(u.c, u.a, u.x, u.y, u.z)
        end
    end
    -- segue a vida pelas ruas, no ritmo do transito
    function R.embora(m: any, h: any)
        if B.meus[h] then rodando[h] = { m = m, t0 = B.agora, prox = 0.0 } end
        solta(h)
        nat("TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", m, h, 12.0, CALMO, false)
    end
    return R
end
