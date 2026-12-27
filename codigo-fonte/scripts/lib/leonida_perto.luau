-- Leonida Viva: lista segura do que esta perto de um ponto (24/12/2026). Usada pela base, pelo funil e pelo tornado.
-- O jogo guarda todas as listas (as dele, as do Open Access, as nossas) num espaco so, de uns 380 itens; o Open Access
-- chega a ocupar 256. Quando um pedido nao cabe, o jogo pode fechar na hora (3 quedas medidas, com objetos a 45, 60 e
-- 80 m). Por isso: comeca num raio pequeno, cresce aos poucos, para antes de juntar coisa demais e devolve o espaco no
-- mesmo instante. NENHUM outro script deve chamar _GET_ENTITIES_NEAR_POINT.
--   local Perto = require("leonida_perto")(nat)
--   local alcas, ate = Perto.listar(Perto.CARRO, x, y, z, 70, 24)   -- no maximo 24; ate = raio que deu para olhar
--   local alcas = Perto.do_modelo(codigo, x, y, z, 1.5)              -- objetos iguais a este, ate os que a lista nao mostra
-- MOMENTO CEGO (27/12/2026): a cada poucos segundos, por 0,8 a 1,1 s, toda lista do jogo volta vazia, mesmo com 25 pessoas em volta (18 de 100 perguntas).
-- Quem passa o segundo argumento, { agora = funcao, eu = tabela x y z, onde = funcao }, recebe nesses instantes a ultima resposta boa (ate 3 s) que cobria o
-- mesmo lugar. Sem nenhuma que o cubra todo, vem quem se sabe que esta ali e P.as_cegas = true: "nao vi ninguem" nao quer dizer "nao ha ninguem".
--   if Perto.vazio(Perto.CARRO, x, y, z, 8) then ... end             -- vazio de verdade (falso num momento cego)
--   if Perto.cego() then return end                                 -- quem vai decidir uma vez so espera passar (cerca de 1 s)
return function(nat: (string, string, ...any) -> (boolean, ...any), ctx: any?): any
    local min, max, sqrt = math.min, math.max, math.sqrt
    local P: any = { GENTE = 1, CARRO = 2, OBJETO = 3, as_cegas = false, cego_em = -1e9, cegas = 0 }
    local boas: { any } = {} -- as ultimas listas que deram certo: { tipo, x, y, r, t, l }
    local function lembrar(tipo: number, x: number, y: number, r: number, l: { string }, inteira: boolean)
        if tipo == 3 or not inteira then return end -- objeto do cenario muda de alca a cada pergunta: nao da para guardar
        local t = (ctx :: any).agora()
        for i = #boas, 1, -1 do
            local g = boas[i]
            if t - g.t > 3 or (g.tipo == tipo and g.r <= r + 0.1 and (g.x - x) ^ 2 + (g.y - y) ^ 2 < 1) then table.remove(boas, i) end
        end
        if #boas >= 10 then table.remove(boas, 1) end
        table.insert(boas, { tipo = tipo, x = x, y = y, r = r, t = t, l = l })
    end
    local bper = buffer.create(16)
    local function lembrada(tipo: number, x: number, y: number, z: number, raio: number, maximo: number): ({ string }, boolean) -- quem estava ali ha pouco, e se isso cobre o lugar todo
        local t = (ctx :: any).agora()
        local l, ja, cobre = {}, {}, false
        local function por(h: string)
            if ja[h] or #l >= maximo then return end
            ja[h] = true
            local hx, hy = (ctx :: any).onde(h)
            if hx and (hx - x) ^ 2 + (hy - y) ^ 2 <= raio * raio then table.insert(l, h) end
        end
        for i = #boas, 1, -1 do
            local g = boas[i]
            local d = sqrt((g.x - x) ^ 2 + (g.y - y) ^ 2)
            if g.tipo == tipo and t - g.t <= 3 and d < g.r + raio then
                for _, h in ipairs(g.l) do por(h) end
                if d + min(raio, g.r) <= g.r + 4 then cobre = true; break end
            end
        end
        if tipo == 1 and not cobre then -- "a pessoa mais perto daqui" responde certo ate nesses instantes; num lugar pequeno, basta
            for _, q in ipairs({ { 0, 0 }, { 0.6, 0 }, { -0.6, 0 }, { 0, 0.6 }, { 0, -0.6 } }) do
                buffer.fill(bper, 0, 0)
                local ok, tem = nat("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x + q[1] * raio, y + q[2] * raio, z, raio, true, true, bper, false, false, false, false)
                if not ok then break end
                if tem == true then
                    local h = buffer.readstring(bper, 0, 16)
                    if vise.native.handle_valid(h) then por(h) end
                end
            end
            cobre = raio <= 6
        end
        return l, cobre
    end
    local desde, ultimo = 0.0, -1e9
    local function mesmo_cego(): boolean -- os momentos cegos duram 1 s. Passou de 8 s sem parar: nao e isso (ele esta fora do mundo), e a resposta vazia vale
        local t = (ctx :: any).agora()
        if t - ultimo > 1 then desde = t end
        ultimo = t
        return t - desde < 8
    end
    local function nao_ve(conj: number): boolean -- o proprio personagem tem de aparecer na lista feita onde ele esta
        local eu = (ctx :: any).eu
        if eu.x == 0 and eu.y == 0 then return false end
        local ok, n = nat("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", eu.x, eu.y, eu.z, 3, conj, 1)
        return ok and n == 0 and mesmo_cego()
    end
    local prox, resposta = -1.0, false
    function P.cego(): boolean
        if not ctx then return false end
        local t = ctx.agora()
        if t < prox and t > prox - 1 then return resposta end
        prox, resposta = t + 0.1, false
        local ok, conj = nat("ITEMSETS::CREATE_ITEMSET", "b->i32", true)
        if not ok then return false end
        resposta = nao_ve(conj)
        nat("ITEMSETS::DESTROY_ITEMSET", "i32->", conj)
        return resposta
    end
    local PEGA = { "MISC::_GET_PED_FROM_INDEXED_ITEM", "MISC::_GET_VEHICLE_FROM_INDEXED_ITEM", "MISC::_GET_OBJECT_FROM_INDEXED_ITEM" }
    local COMECO = { 14, 22, 3 } -- primeiro raio de cada tipo, m
    local BASTA, CABE = 40, 56 -- com 40 na mao ja nao cresce; nunca cresce para um raio onde se esperam mais de 56
    P.OBJETO_MAX = 3 -- objetos: ate 41 em 3 m (dentro de uma casa cheia); acima disso, nunca
    function P.listar(tipo: number, x: number, y: number, z: number, raio: number, maximo: number): ({ string }, number)
        local l: { string } = {}
        if tipo == 3 then raio = min(raio, P.OBJETO_MAX) end
        local ok, conj = nat("ITEMSETS::CREATE_ITEMSET", "b->i32", true)
        if not ok then return l, 0 end
        local r = min(raio, COMECO[tipo])
        local n = 0
        P.as_cegas = false
        local provado = ctx == nil
        for _ = 1, 8 do
            local okn, achou = nat("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", x, y, z, r, conj, tipo)
            n = if okn and type(achou) == "number" then achou else 0
            if n == 0 and okn and not provado then -- vazio de verdade? O proprio personagem tem de aparecer na lista feita onde ele esta
                provado = true
                nat("ITEMSETS::_CLEAR_ITEMSET", "i32->", conj)
                local cego = nao_ve(conj)
                nat("ITEMSETS::_CLEAR_ITEMSET", "i32->", conj)
                if cego then
                    nat("ITEMSETS::DESTROY_ITEMSET", "i32->", conj)
                    P.cego_em = (ctx :: any).agora()
                    P.cegas += 1
                    P.as_cegas = true
                    if tipo == 3 then return l, 0 end
                    local g, cobre = lembrada(tipo, x, y, z, raio, maximo)
                    P.as_cegas = not cobre
                    return g, if cobre then raio else 0
                end
            end
            local cresce = if n >= BASTA then 1 else min(1.6, sqrt(CABE / max(n, 1)))
            if not okn or r >= raio or cresce < 1.2 then break end
            nat("ITEMSETS::_CLEAR_ITEMSET", "i32->", conj)
            r = min(raio, r * cresce)
        end
        if n > 0 then
            local okt, tam = nat("ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", conj)
            n = if okt and type(tam) == "number" then tam else 0
            local comeco = if n > maximo then math.random(0, n - 1) else 0 -- nao cabem todos: cada vez uns
            for i = 0, min(n, maximo) - 1 do
                local oki, item = nat("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", (comeco + i) % n, conj)
                if oki then
                    local okh, h = nat(PEGA[tipo], "i32->h", item)
                    if okh and vise.native.handle_valid(h) then table.insert(l, h) end
                end
            end
        end
        nat("ITEMSETS::DESTROY_ITEMSET", "i32->", conj)
        if ctx then lembrar(tipo, x, y, r, l, n <= maximo) end
        return l, r
    end
    function P.vazio(tipo: number, x: number, y: number, z: number, raio: number): boolean
        local l = P.listar(tipo, x, y, z, raio, 3)
        return #l == 0 and not P.as_cegas
    end
    -- Objetos de um modelo em volta de um ponto. A lista acima esquece PARA SEMPRE os que nascem em certos segundos (26/12/2026:
    -- 11 em 270, em grupos seguidos; todos estavam la, inteiros), e o objeto ficava sem dono, solto no mundo. "O deste modelo mais
    -- perto daqui" acha todos, mas responde um so: pergunta tambem dos lados, para um igual por perto nao esconder o outro.
    -- serve(h) = true: e esse, pode parar.
    local LADOS = { { 0, 0, 0 }, { 0.6, 0, 0 }, { -0.6, 0, 0 }, { 0, 0.6, 0 }, { 0, -0.6, 0 }, { 0, 0, 0.6 }, { 0, 0, -0.6 } }
    function P.do_modelo(cod: string, x: number, y: number, z: number, raio: number, serve: ((string) -> boolean)?): ({ string }, string?)
        local l: { string } = {}
        for _, d in ipairs(LADOS) do
            local ok, h = nat("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,b,b,b->h", x + d[1], y + d[2], z + d[3], raio, cod, false, false, false)
            if not ok then break end
            if vise.native.handle_valid(h) and not table.find(l, h) then
                table.insert(l, h)
                if serve and serve(h) then return l, h end
            end
        end
        return l, nil
    end
    return P
end
