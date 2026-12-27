-- Leonida Viva: vida ao ar livre (inspirado no RDR2): acampamento com fogueira, caca,
-- pesca, binoculo e rastros, sujeira do corpo e do carro. Tudo com o que o proprio GTA VI
-- tem: cenarios, efeito de fogueira, especies de animais e o sistema de sujeira.
-- Carregado pelo script principal (scripts/leonida_viva.luau), que passa o contexto.
-- Formatos dos comandos: documentacao do GTA VI 1.0.2.1 (ragetools/vi-natives).
return function(ctx: any)
    local campo, CFG, FORMAS, BASE, cam, vis, met, hud = ctx.campo, ctx.CFG, ctx.FORMAS, ctx.BASE, ctx.cam,
        ctx.vis, ctx.met, ctx.hud
    local loja, gps, cal, tor, nec = ctx.loja, ctx.gps, ctx.cal, ctx.tor, ctx.nec
    local agora = ctx.agora
    local chamar, nat, F, id, avisar, log, coords = ctx.chamar, ctx.nat, ctx.F, ctx.id, ctx.avisar, ctx.log, ctx.coords
    local velocidade, existe, a_pe, em_veiculo, na_agua = ctx.velocidade, ctx.existe, ctx.a_pe, ctx.em_veiculo, ctx.na_agua
    local dentro_de_casa, em_casa_propria, em_cenario = ctx.dentro_de_casa, ctx.em_casa_propria, ctx.em_cenario
    local veiculo_do, hora_minuto, nivel_chuva = ctx.veiculo_do, ctx.hora_minuto, ctx.nivel_chuva
    local direcao_cardinal, salvar_necessidades = ctx.direcao_cardinal, ctx.salvar_necessidades
    local aleatorio, chance, clamp = ctx.aleatorio, ctx.chance, ctx.clamp
    -- idioma: T("portugues", "ingles") e L(nome) para nomes de bichos, peixes e lugares
    local T: (string, string) -> string = ctx.T or function(pt: string, _en: string) return pt end
    local L: (string) -> string = ctx.L or function(n: string) return n end
    local INGLES = T("pt", "en") == "en"

    local c = campo
    local FA = {
        modelo = { F("h->u64", id) },
        sim = { F("h->b", id) },
        perto = {
            F("v3,f32,b,b,buf,b,b,b,b->b", function(x, y, z, r, out) return x, y, z, r, true, true, out, false, false, true, false end),
        },
        agua = { F("v3,buf->b", id) },
        chao = { F("v3,buf,buf->b", id) },
        frente = { F("h->v3", id) },
        rumo = { F("h->f32", id) },
        por_rumo = { F("h,f32->", id) },
        relogio = { F("i32,i32,i32->", id) },
        hash = { F("u32->", id) },
        hash_b = { F("u32->b", id) },
        fx = {
            F("u32,v3,v3,f32,b,b,b,b,i32->i32", function(e, x, y, z, esc) return e, x, y, z, 0, 0, 0, esc, false, false, false, false, 0 end),
        },
        fx_parar = { F("i32,b->", id) },
        fogo = { F("v3,f32,str,f32,i32->i32", function(x, y, z) return x, y, z, 1.0, "", 1.0, 0 end) },
        fogos = { F("v3,f32->i32", id) },
        apagar = { F("v3,f32->", id) },
        luz = { F("v3,i32,i32,i32,f32,f32->", id) },
        pers = { F("i32->u32", id) },
        pers_idx = { F("h->h", id) },
        pers_info = { F("h->u32", id) },
        sujar = { F("u32,i32,i32->b", id) },
        limpar_um = { F("u32,i32->b", id) },
        limpar_tudo = { F("u32->", id) },
        ped = { F("h->", id) },
        ped_f = { F("h->f32", id) },
        usando = { F("h,u32->b", id) },
        tipo_modelo = { F("u64->b", id) },
    }

    -- ------------------------------------------------------------------ dados
    -- especies do GTA VI (modelos do jogo): nome, genero, tipo, carne, perigoso, deixa rastro
    local BICHOS: { [string]: { any } } = {}
    for hx, nome, g, tipo, carne, fl in string.gmatch((BASE.bichos or ""), "(%x+)|([^|\n]+)|(%a)|(%a+)|(%d+)|([%a%-]+)") do
        BICHOS["0X" .. hx] = { nome, g, tipo, tonumber(carne) or 0,
            string.find(fl, "p", 1, true) ~= nil, string.find(fl, "r", 1, true) ~= nil }
    end
    -- veiculos sem combustivel (bicicletas, cadeira de rodas, carrinho de golfe...) e eletricos
    local TIPO_VEIC: { [string]: string } = {}
    for hx, t in string.gmatch((BASE.veiculos or ""), "(%x+)|(%a+)") do
        TIPO_VEIC["0X" .. hx] = t
    end
    -- lava-rapidos e Pay 'n' Spray (ViceNet, MIT) e carregadores de carro eletrico
    local LAVAGENS: { { any } } = {}
    for x, y, nome in string.gmatch((BASE.lavagens or ""), "([%-%d]+)|([%-%d]+)|([^\n]+)") do
        table.insert(LAVAGENS, { tonumber(x), tonumber(y), nome })
    end
    local CARREG: { { number } } = {}
    for x, y in string.gmatch((BASE.carregadores or ""), "([%-%d]+)|([%-%d]+)") do
        table.insert(CARREG, { tonumber(x) :: number, tonumber(y) :: number })
    end
    -- peixes da Flórida (as especies que o GTA VI tem): nome, genero, kg min, kg max, peso, soltar
    local PEIXES_DOCE = {
        { "black bass", "m", 0.5, 5.0, 10, "" },
        { "peixe-sol", "m", 0.1, 0.5, 9, "" },
        { "peixe-sol-de-peito-vermelho", "m", 0.1, 0.4, 6, "" },
        { "bagre-do-canal", "m", 0.5, 8.0, 9, "" },
        { "peixe-agulha-da-flórida", "m", 1.0, 4.0, 5, "" },
        { "lúcio-de-barbatana-vermelha", "m", 0.2, 0.8, 4, "" },
        { "enguia-americana", "f", 0.5, 2.0, 3, "" },
        { "robalo-listrado", "m", 2.0, 10.0, 3, "" },
        { "carpa koi", "f", 0.5, 5.0, 2, T("Carpa koi é peixe ornamental: você soltou.", "Koi is an ornamental fish: you let it go.") },
    }
    local PEIXES_MAR = {
        { "robalo", "m", 1.0, 9.0, 9, "" },
        { "guaiúba", "f", 0.4, 2.0, 9, "" },
        { "roncador", "m", 0.2, 0.6, 8, "" },
        { "sargo", "m", 0.3, 1.0, 8, "" },
        { "pargo-vermelho", "m", 1.0, 8.0, 6, "" },
        { "cavala", "f", 1.0, 4.0, 6, "" },
        { "corvina-preta", "f", 2.0, 15.0, 5, "" },
        { "budião-porco", "m", 1.0, 5.0, 4, "" },
        { "peixe-enxada", "m", 0.5, 3.0, 4, "" },
        { "peixe-leão", "m", 0.3, 1.0, 4, "" },
        { "barracuda", "f", 2.0, 15.0, 4, "" },
        { "pampo-galhudo", "m", 3.0, 15.0, 3, "" },
        { "garoupa-preta", "f", 3.0, 25.0, 3, "" },
        { "bijupirá", "m", 5.0, 25.0, 2, "" },
        { "olho-de-boi", "m", 5.0, 30.0, 2, "" },
        { "tarpão", "m", 10.0, 60.0, 3, T("Na Flórida o tarpão é só pesque-e-solte: você soltou.", "In Florida tarpon is catch-and-release only: you let it go.") },
        { "peixe-papagaio", "m", 0.5, 3.0, 2, T("O peixe-papagaio é protegido: você soltou.", "Parrotfish are protected: you let it go.") },
        { "mero", "m", 20.0, 150.0, 1, T("O mero é protegido por lei: você soltou.", "Goliath grouper is protected by law: you let it go.") },
        { "raia", "f", 3.0, 20.0, 2, T("Raia não se leva: você soltou com cuidado.", "You don't keep stingrays: you released it carefully.") },
        { "tubarão-galha-preta", "m", 10.0, 40.0, 1, T("Tubarão: você soltou com cuidado.", "Shark: you released it carefully.") },
    }
    -- bairros de agua salgada (mar, baia, ilhas) e de agua doce (pantano, rios, lagos)
    local SALGADA = { ["Ocean Beach"] = true, ["Washington Beach"] = true, ["Key Lento"] = true,
        ["Watson Bay"] = true, ["Port Gellhorn"] = true, ["Gellhorn"] = true, ["Peacock Bay"] = true,
        ["Dalton Island"] = true, ["Waxman Island"] = true, ["Aeroporto Internacional de Vice City"] = true,
        ["Bayside"] = true, ["Estaleiro"] = true, ["La Perle"] = true, ["Capri"] = true, ["Centro"] = true,
        ["Distrito Decor"] = true, ["Little Cuba"] = true, ["Lado Sul"] = true, ["Balsero"] = true,
        ["Areias Poentes"] = true }
    local C_CHUVEIRO = vise.joaat("prop_beachshower_wash") % 4294967296
    local C_PIA = vise.joaat("prop_sink_wash_hands") % 4294967296
    local C_BANHEIRA = vise.joaat("prop_hottub_sitin") % 4294967296
    local ASSET_CORE = vise.joaat("core") % 4294967296
    local FX_FOGUEIRA = vise.joaat("ent_amb_fire_bonfire") % 4294967296

    -- ------------------------------------------------------------------ utilidades
    local function d2(ax: number, ay: number, bx: number, by: number): number
        local dx, dy = ax - bx, ay - by
        return dx * dx + dy * dy
    end
    -- ms = -1 (sem fim): nesta versao do jogo -1 vira o tempo padrao do cenario e o personagem
    -- levantava sozinho (sentava e levantava em ciclo na fogueira, 13/12). Sem fim = 1 hora;
    -- mexer o personagem continua levantando na hora.
    local function cenario(jog, nome: string, ms: number): boolean
        if ms < 0 then ms = 3600000 end
        local ok = chamar("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", FORMAS.cenario, jog, vise.joaat(nome), ms)
        return ok
    end
    -- seta para cima = quer o celular: o jogo so o abre fora de uma cena
    local function pediu_celular(): boolean
        local quer = false
        pcall(function() quer = vise.input.is_down("UP") == true or vise.input.pad_is_down("DPAD_UP") == true end)
        return quer
    end
    local function celular_aberto(): boolean
        return select(2, pcall(function() return (vise :: any).gameui.phone.is_open() end)) == true
    end
    local function largar(jog)
        -- sem a animacao de saida (3 s): o celular abre na hora
        if pediu_celular() then nat("PED::SET_PED_SHOULD_PLAY_IMMEDIATE_SCENARIO_EXIT", "h->", jog) end
        local ok = chamar("TASK::CLEAR_PED_TASKS", FORMAS.largar_tarefa, jog)
        if not ok then nat("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", jog, false, false) end
    end
    local function mexendo(): boolean
        if pediu_celular() then return true end
        local mov = false
        pcall(function()
            local lx, ly = vise.input.pad_axis("LX"), vise.input.pad_axis("LY")
            mov = math.abs(lx) > 0.4 or math.abs(ly) > 0.4
                or vise.input.is_down("W") or vise.input.is_down("A") or vise.input.is_down("S") or vise.input.is_down("D")
        end)
        return mov
    end
    local function artigo(info): string
        return if info[2] == "f" then "a" else "o"
    end
    local function dia_atual(): number
        return cal.ano_dia or 0
    end
    -- vira o personagem para uma direcao (o rumo do jogo e em radianos; confere o sentido
    -- comparando com o vetor "para frente" do proprio jogo)
    local function virar_para(jog, dx: number, dy: number)
        local okr, r = chamar("ENTITY::GET_ENTITY_HEADING", FA.rumo, jog)
        local okf, fx, fy = chamar("ENTITY::GET_ENTITY_FORWARD_VECTOR", FA.frente, jog)
        if not (okr and okf) or type(r) ~= "number" or type(fx) ~= "number" or type(fy) ~= "number" then return end
        local a0, a1 = math.atan2(fy, fx), math.atan2(dy, dx)
        local delta = math.atan2(math.sin(a1 - a0), math.cos(a1 - a0))
        -- sentido anti-horario (padrao do RAGE: frente = (-sen r, cos r)) ou horario
        local anti = math.abs(fx + math.sin(r)) + math.abs(fy - math.cos(r)) < 0.3
        chamar("ENTITY::SET_ENTITY_HEADING", FA.por_rumo, jog, if anti then r + delta else r - delta)
    end
    -- leitura de um Vector3 devolvido pelo jogo num buffer: acha a altura (z)
    local bv, bn = buffer.create(32), buffer.create(32)
    local function ler_z(b: buffer, x: number, y: number): number
        local a0, a4, a8, a16 = buffer.readf32(b, 0), buffer.readf32(b, 4), buffer.readf32(b, 8), buffer.readf32(b, 16)
        if math.abs(a0 - x) < 2 and math.abs(a4 - y) < 2 then return a8 end
        if math.abs(a0 - x) < 2 and math.abs(a8 - y) < 2 then return a16 end
        if a0 == 0 and a4 == 0 then return a8 end
        return a0
    end
    local log_agua = false
    local function altura_agua(x: number, y: number, z: number): number?
        buffer.fill(bv, 0, 0)
        local ok, tem = chamar("WATER::GET_WATER_HEIGHT_NO_WAVES", FA.agua, x, y, z, bv)
        if not ok or tem ~= true then return nil end
        local h = ler_z(bv, x, y)
        if not log_agua then
            log_agua = true
            log(string.format("agua: bruto %.2f %.2f %.2f %.2f %.2f -> altura %.2f", buffer.readf32(bv, 0),
                buffer.readf32(bv, 4), buffer.readf32(bv, 8), buffer.readf32(bv, 12), buffer.readf32(bv, 16), h))
        end
        if h ~= h or math.abs(h) > 3000 then return nil end
        return h
    end
    local function altura_chao(x: number, y: number, z: number): number?
        buffer.fill(bv, 0, 0)
        buffer.fill(bn, 0, 0)
        local ok, tem = chamar("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", FA.chao, x, y, z, bv, bn)
        if not ok or tem ~= true then return nil end
        local h = ler_z(bv, x, y)
        if h ~= h or math.abs(h) > 3000 then return nil end
        return h
    end
    -- beira da agua: procura agua aberta em volta (3,5 m e 6 m), mais baixa que o chao onde voce esta
    local function achar_beira(jog, px: number, py: number, pz: number): (number?, number?, number?)
        if na_agua(jog) then return nil, nil, nil end
        for _, r in ipairs({ 3.5, 6.0 }) do
            for k = 0, 7 do
                local ang = k * 0.7854
                local x, y = px + math.cos(ang) * r, py + math.sin(ang) * r
                local hw = altura_agua(x, y, pz + 2)
                if hw and pz - hw > 0.3 and pz - hw < 12 then
                    local hg = altura_chao(x, y, pz + 2)
                    if hg == nil or hg < hw - 0.2 then return x, y, hw end
                end
            end
        end
        return nil, nil, nil
    end

    -- ------------------------------------------------------------------ animais (rastros e caca)
    local bichos: { any } = {}
    local por_handle: { [string]: any } = {}
    local function info_do_bicho(h): { any }
        local ok, m = chamar("ENTITY::GET_ENTITY_MODEL", FA.modelo, h)
        if ok and type(m) == "string" then
            local i = BICHOS[string.upper(m)]
            if i then return i end
            log("animal sem nome na tabela: modelo " .. m)
        end
        local okg, g = chamar("ENTITY::_GET_IS_LARGE_ANIMAL", FA.sim, h)
        local okp, p = chamar("ENTITY::_GET_IS_DANGEROUS_ANIMAL", FA.sim, h)
        local grande, perig = okg and g == true, okp and p == true
        return { if grande then "animal grande" else "animal", "m", if perig then "perigoso" else "caca",
            if grande then 3 else 1, perig, true }
    end
    local function lembrar(h, x: number, y: number, z: number, px: number, py: number)
        if por_handle[h] then return end
        local info = info_do_bicho(h)
        if info[3] == "ignorar" then return end
        if #bichos >= 24 then
            -- esquece o mais longe
            local pior, pd = 1, -1
            for i, b in ipairs(bichos) do if b.d > pd then pior, pd = i, b.d end end
            por_handle[bichos[pior].h] = nil
            table.remove(bichos, pior)
        end
        local b = { h = h, info = info, x = x, y = y, z = z, d = math.sqrt(d2(x, y, px, py)),
            morto = false, usado = false, avisado = -1e9 }
        table.insert(bichos, b)
        por_handle[h] = b
    end
    local b_ped = buffer.create(16)
    -- procura o ped mais perto de um ponto; guarda se for animal
    local function sondar(jog, x: number, y: number, z: number, raio: number, px: number, py: number)
        local ok, achou = chamar("PED::GET_CLOSEST_PED", FA.perto, x, y, z, raio, b_ped)
        if not ok or achou ~= true then return end
        local h = buffer.readstring(b_ped, 0, 16)
        if not vise.native.handle_valid(h) or h == jog or por_handle[h] then return end
        local oka, eh = chamar("ENTITY::GET_IS_ANIMAL", FA.sim, h)
        if not oka or eh ~= true then return end
        local okc, bx, by, bz = coords(h)
        if not okc then return end
        lembrar(h, bx, by, bz, px, py)
    end
    local function atualizar_bichos(px: number, py: number)
        for i = #bichos, 1, -1 do
            local b = bichos[i]
            local remover = not existe(b.h)
            if not remover then
                local ok, x, y, z = coords(b.h)
                if ok then b.x, b.y, b.z = x, y, z end
                b.d = math.sqrt(d2(b.x, b.y, px, py))
                if not b.morto then
                    local okm, m = chamar("ENTITY::IS_ENTITY_DEAD", FA.sim, b.h)
                    if okm and m == true then b.morto = true end
                end
                remover = b.d > 500 or (b.usado and b.d > 60)
            end
            if remover then
                por_handle[b.h] = nil
                table.remove(bichos, i)
            end
        end
    end

    -- ------------------------------------------------------------------ estado
    local limpeza = { ativa = false, ate = 0.0, b = nil :: any, x = 0.0, y = 0.0 }
    local pesca = { ativo = false, inicio = 0.0, mordida = 0.0, fisgado = false, luta_ate = 0.0,
        salgada = false, conferir = 0.0, peixes = 0 }
    local acamp = { ativo = false, x = 0.0, y = 0.0, z = 0.0, fx = 0, fogo_real = false, fx_estado = "",
        fx_prazo = 0.0, desde = 0.0, cozinha = 0.0, conferir = 0.0, sentou = false, parado = 0.0 }
    local sono = { fase = "", t = 0.0, h = 0, m = 0, baixo = 0.0, chao = 0.0 }
    local Ponto = require("leonida_ponto")(nat)
    local cama: string? = nil -- o ponto de cenario onde ele deita
    local bino = { ativo = false, inicio = 0.0, prox = 0.0, conferir = 0.0, txt = "" }
    local suj = { pers = 0, prox_pers = 0.0, tentativas = 0, aplicado = 0, prox = 0.0, iniciado = false, banho = 0.0,
        nivel_aviso = 0, lama_ate = 0.0, log_n = 0 }
    local carro = { prox = 0.0, lavando = false, avisou = false, log = false }
    local tipos_cache: { [string]: string } = {}
    local n_tipos = 0
    local prox_busca, prox_bichos, prox_meio, prox_lento = 0.0, 0.0, 0.0, 0.0
    local no_mato = false

    -- ------------------------------------------------------------------ veiculos
    function c.tipo_veiculo(v): string
        local k = v :: string
        local t = tipos_cache[k]
        if t then return t end
        t = "carro"
        local okm, m = chamar("ENTITY::GET_ENTITY_MODEL", FA.modelo, v)
        if okm and type(m) == "string" then
            t = TIPO_VEIC[string.upper(m)] or "carro"
            if t == "carro" then
                local TESTES = { { "VEHICLE::IS_THIS_MODEL_A_BOAT", "barco" }, { "VEHICLE::IS_THIS_MODEL_A_BICYCLE", "fora" },
                    { "VEHICLE::IS_THIS_MODEL_A_HELI", "fora" }, { "VEHICLE::IS_THIS_MODEL_A_PLANE", "fora" },
                    { "VEHICLE::IS_THIS_MODEL_A_TRAIN", "fora" } }
                for _, tt in ipairs(TESTES) do
                    local ok, r = chamar(tt[1], FA.tipo_modelo, m)
                    if ok and r == true then t = tt[2]; break end
                end
            end
            log(string.format("veiculo: modelo %s -> %s", m, t))
        end
        n_tipos += 1
        if n_tipos > 300 then tipos_cache = {}; n_tipos = 0 end
        tipos_cache[k] = t
        return t
    end

    -- ------------------------------------------------------------------ sujeira do corpo (sistema do jogo)
    -- personagem do jogador no sistema PERSCHAR (Jason = joaat "player_jason" 0x072B3FF4,
    -- Lucia = "player_lucia" 0xD058819F). No comeco do jogo a leitura pode dar 0 (save ainda
    -- carregando): tenta de novo a cada 10 s e confere a cada minuto (troca de protagonista).
    local CONHECIDOS = { [0x072B3FF4] = "Jason", [0xD058819F] = "Lucia" }
    local function pers_do_jogador(jog: any): number
        if agora() < suj.prox_pers then return suj.pers end
        suj.tentativas += 1
        local achado = 0
        local ok, hsh = chamar("PLAYER::_GET_PLAYER_CHARACTER_HASH", FA.pers, 0)
        if ok and type(hsh) == "number" and hsh ~= 0 then achado = hsh % 4294967296 end
        if achado == 0 and jog ~= nil then
            -- plano B: o "perschar" do proprio ped do jogador e o hash do id dele
            local oki, idx = chamar("PERSCHAR::_GET_PERSCHAR_INDEX_FROM_PED_INDEX", FA.pers_idx, jog)
            if oki and idx ~= nil and idx ~= 0 and idx ~= "0x0000000000000000" then
                local okh, h2 = chamar("PERSCHAR::_GET_PERSCHAR_INFO_HASH", FA.pers_info, idx)
                if okh and type(h2) == "number" and h2 ~= 0 then achado = h2 % 4294967296 end
            end
        end
        if achado ~= 0 then
            if achado ~= suj.pers then
                log(string.format("sujeira: personagem 0x%08X (%s)", achado, CONHECIDOS[achado] or "outro"))
                suj.pers = achado
                suj.iniciado = false -- personagem novo: comeca limpo e reaplica a camada certa
                suj.aplicado = 0
            end
            suj.prox_pers = agora() + 60
        else
            if suj.tentativas <= 3 or suj.tentativas % 30 == 0 then
                log(string.format("sujeira: personagem ainda nao lido (tentativa %d); tento de novo em 10 s", suj.tentativas))
            end
            suj.prox_pers = agora() + 10
        end
        return suj.pers
    end
    local function limpar_visual(jog)
        chamar("PED::CLEAR_PED_ENV_DIRT", FA.ped, jog)
        chamar("PED::CLEAR_PED_BLOOD_DAMAGE", FA.ped, jog)
        local p = pers_do_jogador(jog)
        if p ~= 0 then chamar("PERSCHAR::_RESET_PERSCHAR_DIRT", FA.limpar_tudo, p) end
        suj.aplicado = 0
    end
    function c.banho(jog, msg: string?)
        c.sujeira = 0
        suj.nivel_aviso = 0
        limpar_visual(jog)
        if msg then avisar(msg, 0.6, 0.9, 1, 5) end
    end
    local function aplicar_sujeira(jog)
        local p = pers_do_jogador(jog)
        if p == 0 or not CFG.sujeira then return end
        if not suj.iniciado then
            suj.iniciado = true
            limpar_visual(jog)
        end
        if agora() < suj.prox then return end
        local alvo = math.floor(c.sujeira / 20 + 0.0001) -- 0 a 5 (as cinco camadas de sujeira do jogo)
        if alvo > suj.aplicado then
            chamar("PERSCHAR::_EVOLVE_PERSCHAR_DIRT_LEVELS", FA.sujar, p, 1, 1)
            suj.aplicado += 1
            suj.prox = agora() + 2.5
        elseif alvo < suj.aplicado then
            if alvo <= 0 then
                limpar_visual(jog)
            else
                chamar("PERSCHAR::_DECREASE_PERSCHAR_DIRT_LEVELS", FA.limpar_um, p, alvo)
                suj.aplicado -= 1
            end
            suj.prox = agora() + 2.5
        else
            return
        end
        if suj.log_n < 6 then
            suj.log_n += 1
            local ok, d = chamar("PED::_GET_PED_DIRT_LEVEL", FA.ped_f, jog)
            log(string.format("sujeira: %.0f%% -> camada %d (o jogo mede %.2f)", c.sujeira, suj.aplicado,
                if ok and type(d) == "number" then d else -1))
        end
    end
    local function atualizar_sujeira(jog, dt: number, vel: number)
        if not CFG.sujeira then c.sujeira = 0; return end
        local s = c.sujeira
        local chuva = nivel_chuva()
        if chuva > 0.3 then suj.lama_ate = agora() + 900 end -- o barro fica um tempo depois da chuva
        local carro_ = em_veiculo(jog)
        if na_agua(jog) then
            s -= 12 * dt -- nadar lava
        elseif not carro_ then
            if vel > 0.5 then
                local k = if no_mato then (if vel > 3.5 then 0.10 else 0.05) else 0.004
                if no_mato and agora() < suj.lama_ate then k *= 2.5 end -- lama
                s += k * dt
            end
            if c.repouso or pesca.ativo then s += 0.012 * dt end -- sentado no chao
            if chuva > 0.3 and not vis.abrigado and not (no_mato and vel > 0.5) then s -= 0.25 * chuva * dt end
            -- chuveiro de praia, pia e banheira de hidromassagem do proprio jogo
            if vel < 0.5 then
                local oku, u = chamar("PED::IS_PED_USING_SCENARIO_HASH", FA.usando, jog, C_CHUVEIRO)
                if oku and u == true then s -= 15 * dt end
                local okp, up = chamar("PED::IS_PED_USING_SCENARIO_HASH", FA.usando, jog, C_PIA)
                if okp and up == true then s -= 2 * dt end
                local okb, ub = chamar("PED::IS_PED_USING_SCENARIO_HASH", FA.usando, jog, C_BANHEIRA)
                if okb and ub == true then s -= 5 * dt end
            end
        else
            local okb, moto = nat("PED::IS_PED_ON_ANY_BIKE", "h->b", jog)
            if okb and moto == true and no_mato and vel > 3 then
                s += (if agora() < suj.lama_ate then 0.15 else 0.06) * dt
            end
        end
        -- banho em casa: um minuto dentro de casa com o corpo sujo
        if em_casa_propria() and s > 15 and not carro_ then
            suj.banho += dt
            if suj.banho >= 60 then
                suj.banho = 0
                c.banho(jog, T("Você tomou um banho em casa. Limpinho!", "You took a shower at home. Squeaky clean!"))
                return
            end
        else
            suj.banho = 0
        end
        s = clamp(s, 0, 100)
        if s <= 0 and c.sujeira > 0 and suj.aplicado > 0 then limpar_visual(jog) end
        c.sujeira = s
        local nivel = if s >= 75 then 2 elseif s >= 40 then 1 else 0
        if nivel > suj.nivel_aviso then
            if nivel == 1 then
                avisar(T("Você está ficando sujo.", "You're getting dirty."), 0.85, 0.75, 0.55, 5)
            else
                avisar(T("Você está imundo: tome um banho (mar, rio, chuveiro de praia ou em casa).", "You're filthy: take a bath (sea, river, beach shower or at home)."), 0.9, 0.7, 0.45, 7)
            end
        end
        suj.nivel_aviso = nivel
        aplicar_sujeira(jog)
    end

    -- ------------------------------------------------------------------ carro sujo e lavagem
    local function atualizar_carro(jog, dt: number)
        c.carro_txt = ""
        if not CFG.sujeira_carro or not em_veiculo(jog) then carro.lavando = false; return end
        local v = veiculo_do(jog)
        if not v then return end
        local tipo = c.tipo_veiculo(v)
        if tipo == "barco" then return end
        local ok, d = chamar("VEHICLE::GET_VEHICLE_DIRT_LEVEL", FA.ped_f, v)
        if not ok or type(d) ~= "number" then return end
        if not carro.log then carro.log = true; log(string.format("carro: sujeira do jogo %.2f (0 a 15)", d)) end
        local MAX = 15.0
        local vel = velocidade(v)
        local chuva = nivel_chuva()
        local inc = 0.0
        if vel > 3 then
            if no_mato then
                inc = if chuva > 0.15 or agora() < suj.lama_ate then 0.3 else 0.12 -- lama ou poeira de terra
            else
                inc = 0.005 + (if chuva > 0.15 then 0.01 else 0) -- poeira e respingo da estrada
            end
        end
        if chuva > 0.5 and not no_mato and d > 2 then inc -= 0.02 * chuva end -- chuva forte enxagua um pouco
        local lavando = c.lavagem_dist <= 18 and vel < 1.5
        if lavando and d > 0.05 then
            inc = -1.5
            if not carro.lavando then avisar(T("Lavando o carro em ", "Washing the car at ") .. L(c.lavagem_nome) .. "...", 0.6, 0.85, 1, 4) end
        elseif carro.lavando and d <= 0.05 then
            avisar(T("Carro lavado!", "Car washed!"), 0.6, 1, 0.7, 4)
        end
        carro.lavando = lavando and d > 0.05
        local novo = clamp(d + inc * dt, 0, MAX)
        if math.abs(novo - d) > 0.0005 then chamar("VEHICLE::SET_VEHICLE_DIRT_LEVEL", FA.por_rumo, v, novo) end
        if carro.lavando then
            c.carro_txt = string.format(T("lavando  %.0f%%", "washing  %.0f%%"), (1 - novo / MAX) * 100)
        elseif novo >= 10 then
            c.carro_txt = T("carro imundo", "filthy car")
        elseif novo >= 6 then
            c.carro_txt = T("carro sujo", "dirty car")
        end
        if novo >= 10 and not carro.avisou then
            carro.avisou = true
            avisar(string.format(T("O carro está imundo. Lave em %s (%.1f km ao %s).", "The car is filthy. Wash it at %s (%.1f km to the %s)."), L(c.lavagem_nome),
                c.lavagem_dist / 1000, c.lavagem_dir), 0.85, 0.8, 0.6, 7)
        elseif novo < 6 then
            carro.avisou = false
        end
    end

    -- ------------------------------------------------------------------ fogueira (efeito do jogo)
    local function acender_fogueira()
        -- o efeito de fogueira do proprio jogo (so visual: nao queima o mato)
        chamar("STREAMING::REQUEST_NAMED_PTFX_ASSET", FA.hash, ASSET_CORE)
        acamp.fx_estado = "carregando"
        acamp.fx_prazo = agora() + 4
    end
    local function fogo_de_verdade()
        -- plano B: um fogo pequeno de verdade (sem espalhar); se crescer, o mod apaga
        local ok, f = chamar("FIRE::START_SCRIPT_FIRE", FA.fogo, acamp.x, acamp.y, acamp.z)
        acamp.fogo_real = ok
        log("fogueira: fogo do jogo " .. (if ok then "aceso (" .. tostring(f) .. ")" else "falhou"))
    end
    local function cuidar_fogueira()
        if acamp.fx_estado == "carregando" then
            local ok, pronto = chamar("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", FA.hash_b, ASSET_CORE)
            if ok and pronto == true then
                chamar("GRAPHICS::USE_PARTICLE_FX_ASSET", FA.hash, ASSET_CORE)
                local okf, hfx = chamar("GRAPHICS::_START_PTFX_LOOPED_AT_COORD", FA.fx, FX_FOGUEIRA,
                    acamp.x, acamp.y, acamp.z, 0.55)
                if okf and type(hfx) == "number" and hfx > 0 then
                    acamp.fx = hfx
                    acamp.fx_estado = "acesa"
                    log("fogueira: efeito do jogo aceso (" .. tostring(hfx) .. ")")
                    return
                end
                log("fogueira: efeito do jogo nao abriu (" .. tostring(hfx) .. ")")
            end
            if agora() >= acamp.fx_prazo or ok == false or (ok and pronto == true) then
                acamp.fx_estado = "fogo"
                fogo_de_verdade()
            end
        elseif acamp.fogo_real and agora() >= acamp.conferir then
            acamp.conferir = agora() + 5
            local ok, n = chamar("FIRE::GET_NUMBER_OF_FIRES_IN_RANGE", FA.fogos, acamp.x, acamp.y, acamp.z, 8.0)
            if ok and type(n) == "number" then
                if n > 3 then
                    -- comecou a espalhar: apaga tudo em volta
                    chamar("FIRE::STOP_FIRE_IN_RANGE", FA.apagar, acamp.x, acamp.y, acamp.z, 12.0)
                    acamp.fogo_real = false
                    avisar(T("O fogo começou a se espalhar: você apagou.", "The fire started to spread: you put it out."), 1, 0.7, 0.4, 5)
                    log("fogueira: fogo espalhando (" .. n .. "), apagado")
                elseif n == 0 then
                    fogo_de_verdade() -- alimenta a fogueira
                end
            end
        end
    end
    local function apagar_fogueira(msg: string?)
        if acamp.fx > 0 then
            chamar("GRAPHICS::STOP_PARTICLE_FX_LOOPED", FA.fx_parar, acamp.fx, false)
            chamar("GRAPHICS::REMOVE_PARTICLE_FX", FA.fx_parar, acamp.fx, false)
        end
        if acamp.fogo_real then chamar("FIRE::STOP_FIRE_IN_RANGE", FA.apagar, acamp.x, acamp.y, acamp.z, 4.0) end
        acamp.fx, acamp.fogo_real, acamp.fx_estado = 0, false, ""
        acamp.ativo = false
        c.perto_fogo, c.repouso = false, false
        if msg then avisar(msg, 0.85, 0.8, 0.7, 5) end
    end
    function c.limpar()
        apagar_fogueira(nil)
        if cama then Ponto.apagar(cama); cama = nil end
    end

    local function pode_acampar(jog, vel: number): string?
        if em_veiculo(jog) or not a_pe(jog) then return T("Saia do veículo para acampar.", "Get out of the vehicle to camp.") end
        if na_agua(jog) then return T("Não dá para acampar dentro da água.", "You can't camp in the water.") end
        if dentro_de_casa(jog) or vis.abrigado then return T("Acampamento é ao ar livre.", "Camping is done outdoors.") end
        if loja.dist < 200 or em_casa_propria() then return T("Aqui é cidade: acampe no mato, longe das lojas e casas.", "This is the city: camp in the wild, away from shops and houses.") end
        if vel > 0.6 then return T("Pare para montar o acampamento.", "Stop to set up camp.") end
        if nivel_chuva() > 0.35 then return T("Está chovendo: não dá para acender a fogueira.", "It's raining: you can't light a campfire.") end
        if hud.vento > 45 then return T("Vento forte demais para acender fogueira.", "Too windy to light a campfire.") end
        return nil
    end

    function c.acampar(jog)
        local okp, px, py, pz = coords(jog)
        if not okp then return end
        local motivo = pode_acampar(jog, velocidade(jog))
        if motivo then avisar(motivo, 1, 0.8, 0.5, 5); return end
        local okf, fx, fy = chamar("ENTITY::GET_ENTITY_FORWARD_VECTOR", FA.frente, jog)
        if not okf or type(fx) ~= "number" then fx, fy = 0, 1 end
        local x, y = px + fx * 1.6, py + fy * 1.6
        local chao = altura_chao(x, y, pz + 1.5)
        acamp.x, acamp.y = x, y
        acamp.z = if chao and math.abs(chao - (pz - 1)) < 3 then chao else pz - 0.95
        acamp.ativo, acamp.desde, acamp.cozinha, acamp.sentou = true, agora(), agora() + 25, false
        acender_fogueira()
        if cenario(jog, "sit_ground", -1) then acamp.sentou = true end
        avisar(T("Acampamento montado e fogueira acesa. Sentado aqui você descansa e se aquece; carne e peixe crus assam "
            .. "sozinhos. Segure ↓ (ou Num +) perto do fogo para dormir; segure ← (ou Num /) para apagar.",
            "Camp set up and campfire lit. Sitting here you rest and warm up; raw meat and fish grill by themselves. "
            .. "Hold ↓ (or Num +) near the fire to sleep; hold ← (or Num /) to put it out."), 1, 0.85, 0.5, 9)
        log(string.format("acampamento em %.0f %.0f %.1f", x, y, acamp.z))
    end

    -- ------------------------------------------------------------------ dormir no acampamento
    -- O gesto de deitar so pega por um ponto de cenario no chao: mandado no lugar, ele passava a noite em pe (visto no jogo em 24/12/2026).
    -- Medido em 25/12/2026: leva uns 8 s para deitar; a cabeca fica 0,6 m para tras do rumo do ponto, os pes 0,7 m para a frente e o rosto olha para a
    -- esquerda. Por isso ele deita ao longo do fogo, virado para ele, e nunca com a cabeca ou os pes na brasa
    local function deitar(jog): boolean
        local okp, px, py, pz = coords(jog)
        if not okp then return false end
        local dx, dy = px - acamp.x, py - acamp.y
        local d = math.sqrt(dx * dx + dy * dy)
        if d < 0.1 then dx, dy, d = 1, 0, 1 end
        dx, dy = dx / d, dy / d
        local longe = clamp(d, 1.5, 2.4)
        local x, y = acamp.x + dx * longe, acamp.y + dy * longe
        sono.chao = altura_chao(x, y, pz + 0.6) or pz - 1
        if cama then Ponto.apagar(cama) end
        cama = Ponto.criar(jog, "lying_ground_sleep_pillow", x, y, sono.chao, math.atan2(dx, -dy) - math.pi / 2)
        return cama ~= nil and Ponto.usar(jog, cama :: string, -1)
    end
    local function no_gesto(jog): boolean
        local ok, r = nat("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", jog, true)
        return ok and r == true
    end
    local function deitado(jog): boolean -- a cabeca ja esta perto do chao?
        local ok, i = nat("PED::GET_PED_BONE_INDEX", "h,u32->i32", jog, vise.joaat("SKEL_Head"))
        if not ok or type(i) ~= "number" or i < 0 then return false end
        local ok2, _, _, z = nat("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", jog, i)
        return ok2 and type(z) == "number" and z - sono.chao < 0.45
    end
    local function dormir(jog, h: number, mi: number)
        if sono.fase ~= "" then return end
        if nivel_chuva() > 0.35 then avisar(T("Chovendo: impossível dormir ao relento.", "Raining: you can't sleep outdoors."), 1, 0.8, 0.5, 5); return end
        for _, b in ipairs(bichos) do
            if not b.morto and b.info[5] and b.d < 50 then
                avisar(if INGLES then string.format("There's a %s %.0f m away: it's not safe to sleep.", L(b.info[1]), b.d)
                    else string.format("Tem %s %s a %.0f m: não é seguro dormir.", if b.info[2] == "f" then "uma" else "um",
                    b.info[1], b.d), 1, 0.5, 0.4, 6)
                return
            end
        end
        local noite = h >= 19 or h < 5
        if not noite and nec.energia > 85 then avisar(T("Você não está com sono.", "You're not sleepy."), 0.8, 0.8, 0.8, 4); return end
        local minutos = 120 -- cochilo de 2 h de dia
        if noite then minutos = ((6 * 60 + 30) - (h * 60 + mi)) % 1440 end
        sono.h, sono.m = math.floor(minutos / 60), minutos % 60
        largar(jog)
        local foi = deitar(jog)
        acamp.sentou = false
        sono.fase, sono.t, sono.baixo = if foi then "deitando" else "escurecendo", agora(), 0
        nec.animacao_do_mod = true
        log("dormir ao relento: " .. if foi then "deitando perto do fogo" else "sem o ponto de deitar")
    end
    local function atualizar_sono(jog)
        if sono.fase == "" then c.escuro = math.max(0, c.escuro - 0.02); return end
        local t = agora() - sono.t
        if sono.fase == "deitando" then -- a tela so escurece com ele ja no chao
            c.escuro = math.max(0, c.escuro - 0.02)
            if t > 1 and mexendo() then -- mudou de ideia
                sono.fase, sono.t = "levantando", agora()
                largar(jog)
                return
            end
            if deitado(jog) then if sono.baixo == 0 then sono.baixo = agora() end else sono.baixo = 0 end
            if (sono.baixo > 0 and agora() - sono.baixo > 0.8) or t > 14 then sono.fase, sono.t = "escurecendo", agora() end
        elseif sono.fase == "escurecendo" then
            c.escuro = clamp(t / 2.5, 0, 1)
            if t >= 2.5 then
                c.sono_em = agora()
                chamar("CLOCK::ADD_TO_CLOCK_TIME", FA.relogio, sono.h, sono.m, 0)
                sono.fase, sono.t = "dormindo", agora()
            end
        elseif sono.fase == "dormindo" then
            c.escuro = 1
            if t >= 2.5 then sono.fase, sono.t = "acordando", agora(); largar(jog) end -- clareia com ele ainda no chao, se espreguicando
        elseif sono.fase == "acordando" then
            c.escuro = clamp(1 - t / 2.5, 0, 1)
            if t >= 2.5 then
                sono.fase, sono.t = "levantando", agora()
                c.escuro = 0
                apagar_fogueira(T("A fogueira virou brasa enquanto você dormia.", "The campfire burned down to embers while you slept."))
            end
        elseif sono.fase == "levantando" then -- ele se levanta sozinho; mexer o personagem corta a cena
            if t > 15 or (t > 0.6 and (mexendo() or not no_gesto(jog))) then
                sono.fase = ""
                nec.animacao_do_mod = false
                if cama then Ponto.apagar(cama); cama = nil end
            end
        end
    end
    -- chamado quando o relogio pula (cama do jogo ou acampamento)
    function c.dormiu_acampado(): boolean
        return agora() - c.sono_em < 30
    end

    -- ------------------------------------------------------------------ pesca
    local function sortear_peixe(salgada: boolean): ({ any }, number)
        local lista = if salgada then PEIXES_MAR else PEIXES_DOCE
        local total = 0
        for _, p in ipairs(lista) do total += p[5] end
        local r = aleatorio() * total
        local escolhido = lista[1]
        for _, p in ipairs(lista) do
            r -= p[5]
            if r <= 0 then escolhido = p; break end
        end
        local kg = escolhido[3] + (escolhido[4] - escolhido[3]) * aleatorio() ^ 2.2
        return escolhido, kg
    end
    local function tempo_mordida(h: number): number
        local k = 1.0
        local prev = ctx.ganchos and ctx.ganchos.prev
        if prev then
            -- o mesmo indice do app Tempo: hora do dia, mare correndo, lua e frente fria
            local ok, p = pcall(prev.pesca_em, (cal.num or 730000 + cal.ano_dia) * 24 + (prev.hf or h))
            if ok and type(p) == "number" then k = 1.55 - 1.15 * p end
        else
            if (h >= 5 and h <= 8) or (h >= 17 and h <= 20) then k *= 0.6 end -- amanhecer e entardecer
            if h >= 21 or h <= 4 then k *= 1.1 end
        end
        if h >= 11 and h <= 15 and met.temp > 30 then k *= 1.5 end -- sol a pino: peixe no fundo
        local chuva = nivel_chuva()
        if chuva > 0.05 and chuva < 0.5 then k *= 0.8 end
        if met.pressao < 1008 then k *= 0.85 end
        if hud.vento > 30 then k *= 1.3 end
        return 35 * k * (0.5 + aleatorio())
    end
    local function parar_pesca(jog, msg: string?)
        if not pesca.ativo then return end
        pesca.ativo = false
        largar(jog)
        nec.animacao_do_mod = false
        if msg then avisar(msg, 0.8, 0.85, 0.9, 4) end
    end
    function c.pescar(jog)
        if pesca.ativo then
            parar_pesca(jog, if INGLES then string.format("Stopped fishing (%d fish).", pesca.peixes)
                else string.format("Parou de pescar (%d peixe%s).", pesca.peixes, if pesca.peixes == 1 then "" else "s"))
            return
        end
        if em_veiculo(jog) or not a_pe(jog) then avisar(T("Saia do veículo para pescar.", "Get out of the vehicle to fish."), 1, 0.8, 0.5, 4); return end
        if met.tempo == "thunder" or met.tempo == "hurricane" or (tor.ativo and tor.dist < 8000) then
            avisar(T("Com raios por perto é perigoso pescar: a vara atrai raio.", "Fishing with lightning around is dangerous: the rod attracts it."), 1, 0.6, 0.4, 6)
            return
        end
        local okp, px, py, pz = coords(jog)
        if not okp then return end
        local wx, wy, wh = achar_beira(jog, px, py, pz)
        if not (wx and wy and wh) then
            avisar(T("Chegue na beira da água (rio, lago, mar ou píer) para pescar.", "Go to the water's edge (river, lake, sea or pier) to fish."), 1, 0.8, 0.5, 5)
            return
        end
        virar_para(jog, wx - px, wy - py)
        if not cenario(jog, "stand_fishing", -1) then avisar(T("Não deu para pescar aqui.", "Couldn't fish here."), 1, 0.8, 0.5, 4); return end
        local h = hora_minuto()
        pesca.ativo, pesca.inicio, pesca.fisgado, pesca.peixes = true, agora(), false, 0
        pesca.salgada = if wh > 1.5 then false else (SALGADA[gps.bairro] == true or (gps.bairro == "" and wh < 0.6))
        pesca.mordida = agora() + tempo_mordida(h)
        pesca.conferir = agora() + 2
        nec.animacao_do_mod = true
        avisar(if pesca.salgada then T("Pescando no mar. Mexa-se para parar.", "Fishing in the sea. Move to stop.") else T("Pescando em água doce. Mexa-se para parar.", "Fishing in fresh water. Move to stop."),
            0.6, 0.85, 1, 5)
    end
    local function atualizar_pesca(jog, h: number)
        if not pesca.ativo then return end
        if agora() - pesca.inicio > 1.5 and mexendo() then parar_pesca(jog, nil); return end
        if met.tempo == "thunder" or met.tempo == "hurricane" then
            parar_pesca(jog, T("Tempestade chegando: largue a vara e procure abrigo.", "Storm coming: drop the rod and find shelter."))
            return
        end
        if agora() >= pesca.conferir then
            pesca.conferir = agora() + 2
            local sabe, usando = em_cenario(jog)
            if sabe and not usando and agora() - pesca.inicio > 3 then parar_pesca(jog, nil); return end
        end
        if not pesca.fisgado then
            if agora() >= pesca.mordida then
                pesca.fisgado = true
                pesca.luta_ate = agora() + 2 + aleatorio() * 4
                avisar(T("Beliscou! Puxando...", "A bite! Reeling in..."), 0.5, 0.9, 1, 3)
            end
            return
        end
        if agora() < pesca.luta_ate then return end
        pesca.fisgado = false
        pesca.mordida = agora() + tempo_mordida(h)
        local p, kg = sortear_peixe(pesca.salgada)
        local chance_ok = if kg < 3 then 0.8 elseif kg < 10 then 0.65 else 0.45
        if not chance(chance_ok) then
            avisar(T("O peixe escapou!", "The fish got away!"), 0.8, 0.8, 0.85, 4)
            return
        end
        local kg_txt = string.format("%.1f", kg)
        if not INGLES then kg_txt = (string.gsub(kg_txt, "%.", ",")) end
        local nome = if INGLES then string.format("a %s kg %s", kg_txt, L(p[1]))
            else string.format("%s %s de %s kg", if p[2] == "f" then "uma" else "um", p[1], kg_txt)
        if p[6] ~= "" then
            avisar(T("Pegou ", "Caught ") .. nome .. "! " .. p[6], 0.6, 0.9, 1, 7)
            return
        end
        local mm: any = nec.mochila
        local porcoes = clamp(math.floor(kg / 4) + 1, 1, 3)
        if (mm.peixe or 0) >= 8 then
            avisar(T("Pegou ", "Caught ") .. nome .. T(", mas a mochila está cheia de peixe: você soltou.", ", but your backpack is full of fish: you let it go."), 0.8, 0.85, 0.9, 6)
            return
        end
        mm.peixe = math.min(8, (mm.peixe or 0) + porcoes)
        mm.cru_dia = dia_atual()
        pesca.peixes += 1
        local extra = if p[1] == "peixe-leão" then T(" Espécie invasora: pescar ajuda o recife.", " Invasive species: fishing it helps the reef.") else ""
        avisar(if INGLES then string.format("Caught %s! +%d raw fish portion%s in your backpack (grill it on a campfire).%s",
                nome, porcoes, if porcoes > 1 then "s" else "", extra)
            else string.format("Pegou %s! +%d peixe%s cru%s na mochila (asse numa fogueira).%s", nome, porcoes,
            if porcoes > 1 then "s" else "", if porcoes > 1 then "s" else "", extra), 0.5, 1, 0.7, 7)
        salvar_necessidades()
    end

    -- ------------------------------------------------------------------ caca: limpar o animal abatido
    local function terminar_limpeza(jog)
        limpeza.ativa = false
        nec.animacao_do_mod = false
        largar(jog)
        local b = limpeza.b
        if not b then return end
        local okp, px, py = coords(jog)
        if okp and d2(px, py, limpeza.x, limpeza.y) > 9 then
            avisar(T("Você saiu de perto: deixou o animal.", "You walked away: you left the animal."), 0.8, 0.8, 0.8, 4)
            b.usado = false
            return
        end
        local info = b.info
        local mm: any = nec.mochila
        local carne = info[4]
        local cabe = 10 - (mm.carne or 0)
        local n = math.min(carne, cabe)
        if n <= 0 then avisar(T("A mochila está cheia de carne.", "Your backpack is full of meat."), 1, 0.8, 0.5, 5); return end
        mm.carne = (mm.carne or 0) + n
        mm.cru_dia = dia_atual()
        c.sujeira = clamp(c.sujeira + 12, 0, 100)
        local extra = ""
        if info[3] == "invasora" then extra = T(" Espécie invasora: caçar ajuda a natureza da Flórida.", " Invasive species: hunting it helps Florida's wildlife.") end
        if info[1] == "tatu" then extra = T(" Tatus podem transmitir hanseníase: asse bem.", " Armadillos can carry leprosy: cook it well.") end
        avisar(if INGLES then string.format("You dressed the %s: +%d raw meat portion%s. Grill it on a campfire.%s",
                L(info[1]), n, if n > 1 then "s" else "", extra)
            else string.format("Você limpou %s %s: +%d carne%s crua%s. Asse numa fogueira.%s", artigo(info), info[1], n,
            if n > 1 then "s" else "", if n > 1 then "s" else "", extra), 0.9, 0.85, 0.6, 8)
        salvar_necessidades()
    end
    local function cuidar_carcacas(jog, vel: number)
        if limpeza.ativa then
            if agora() >= limpeza.ate then terminar_limpeza(jog) end
            return
        end
        if not CFG.caca or vel > 1.2 or em_veiculo(jog) or pesca.ativo or c.repouso then return end
        for _, b in ipairs(bichos) do
            if b.morto and not b.usado and b.d <= 2.8 then
                b.usado = true
                local info = b.info
                local tipo = info[3]
                local nome = artigo(info) .. " " .. info[1]
                if tipo == "protegido" then
                    avisar(if INGLES then string.format("The %s is protected by law in Florida. Leave it alone.", L(info[1]))
                        else string.format("%s é protegid%s por lei na Flórida. Deixe-%s em paz.",
                        (string.gsub(nome, "^%l", string.upper)), artigo(info), artigo(info)), 1, 0.7, 0.5, 6)
                elseif tipo == "domestico" then
                    avisar(T("É um animal doméstico, não é caça.", "That's a domestic animal, not game."), 1, 0.75, 0.5, 5)
                elseif tipo == "veneno" then
                    avisar(if INGLES then string.format("The %s is venomous: it's not edible.", L(info[1]))
                        else string.format("%s é venenos%s: não se come.", (string.gsub(nome, "^%l", string.upper)),
                        artigo(info)), 1, 0.75, 0.5, 5)
                elseif tipo == "nao" or info[4] <= 0 then
                    avisar(T("Esse bicho não vale a pena.", "That animal isn't worth it."), 0.85, 0.85, 0.85, 4)
                elseif cenario(jog, "kneel_inspect_ground", 7000) then
                    limpeza.ativa, limpeza.ate, limpeza.b = true, agora() + 6, b
                    local _, px, py = coords(jog)
                    limpeza.x, limpeza.y = px, py
                    nec.animacao_do_mod = true
                    avisar(if INGLES then string.format("Dressing the %s...", L(info[1])) else string.format("Limpando %s...", nome),
                        0.9, 0.85, 0.6, 5)
                else
                    b.usado = false
                end
                return
            end
        end
    end

    -- ------------------------------------------------------------------ binoculo
    function c.binoculo(jog)
        if bino.ativo then
            bino.ativo = false
            largar(jog)
            nec.animacao_do_mod = false
            return
        end
        if em_veiculo(jog) or not a_pe(jog) then avisar(T("Saia do veículo para usar o binóculo.", "Get out of the vehicle to use the binoculars."), 1, 0.8, 0.5, 4); return end
        if pesca.ativo then parar_pesca(jog, nil) end
        if not cenario(jog, "stand_binoculars", -1) then avisar(T("Não deu para usar o binóculo aqui.", "Couldn't use the binoculars here."), 1, 0.8, 0.5, 4); return end
        bino.ativo, bino.inicio = true, agora()
        nec.animacao_do_mod = true
        avisar(T("Binóculo: olhe em volta com a câmera. Mexa-se para guardar.", "Binoculars: look around with the camera. Move to put them away."), 0.8, 0.9, 1, 5)
    end
    local function atualizar_binoculo(jog, px: number, py: number, pz: number)
        if not bino.ativo then bino.txt = ""; return end
        if agora() - bino.inicio > 1.5 and mexendo() then
            bino.ativo = false
            largar(jog)
            nec.animacao_do_mod = false
            return
        end
        if agora() >= bino.conferir then
            bino.conferir = agora() + 2
            local sabe, usando = em_cenario(jog)
            if sabe and not usando and agora() - bino.inicio > 3 then
                bino.ativo = false
                nec.animacao_do_mod = false
                return
            end
        end
        if not cam.ok then return end
        local cp = math.cos(cam.rx)
        local fx, fy = -math.sin(cam.rz) * cp, math.cos(cam.rz) * cp
        local n = math.sqrt(fx * fx + fy * fy)
        if n < 0.05 then return end
        fx, fy = fx / n, fy / n
        if agora() >= bino.prox then
            bino.prox = agora() + 0.2
            local d = 40 + aleatorio() * 380
            local lado = (aleatorio() - 0.5) * d * 0.25
            sondar(jog, px + fx * d - fy * lado, py + fy * d + fx * lado, pz, 30 + d * 0.06, px, py)
        end
        -- o que esta no campo de visao (ate 20 graus do centro)
        local vistos: { string } = {}
        for _, b in ipairs(bichos) do
            if not b.morto and b.d > 8 and b.d < 500 then
                local dx, dy = (b.x - px) / b.d, (b.y - py) / b.d
                if dx * fx + dy * fy > 0.94 then
                    table.insert(vistos, string.format("%s %.0f m", L(b.info[1]), b.d))
                    if #vistos >= 3 then break end
                end
            end
        end
        bino.txt = if #vistos > 0 then T("Binóculo: ", "Binoculars: ") .. table.concat(vistos, "  ·  ") else T("Binóculo: nenhum animal à vista", "Binoculars: no animals in sight")
    end

    -- ------------------------------------------------------------------ comida assada
    -- Come sozinho (sem animacao com objeto na mao): logo que assa, se estiver com fome; e o
    -- que ficou guardado, quando a fome apertar. Nada de botao para comer.
    local prox_fome_auto = 0.0
    local function comer_assado(): boolean
        local mm: any = nec.mochila
        local peixe = (mm.peixe_assado or 0) > 0
        if not peixe and (mm.carne_assada or 0) <= 0 then return false end
        -- quanto mais dias guardado, maior o risco de passar mal
        if ctx.ganchos then ctx.ganchos.rodar("corpo", "consumiu", "assado", (dia_atual() - (mm.assado_dia or dia_atual())) % 365) end
        if peixe then mm.peixe_assado -= 1 else mm.carne_assada -= 1 end
        nec.fome = clamp(nec.fome + (if peixe then 35 else 45), 0, 100)
        nec.sede = clamp(nec.sede - 3, 0, 100)
        avisar(if peixe then T("Comeu o peixe assado.", "Ate the grilled fish.") else T("Comeu a carne assada.", "Ate the grilled meat."),
            1, 0.85, 0.5, 5)
        salvar_necessidades()
        return true
    end

    -- ------------------------------------------------------------------ comida que estraga
    local function conferir_validade()
        local mm: any = nec.mochila
        local hoje = dia_atual()
        local cru = (mm.carne or 0) + (mm.peixe or 0)
        if cru > 0 and mm.cru_dia and (hoje - mm.cru_dia) % 365 >= 2 then
            mm.carne, mm.peixe = 0, 0
            avisar(T("A carne e o peixe crus estragaram: sem gelo, no calor da Flórida, duram pouco.", "The raw meat and fish went bad: without ice, in the Florida heat, they don't last."), 0.9, 0.7, 0.5, 7)
            salvar_necessidades()
        end
        local assado = (mm.carne_assada or 0) + (mm.peixe_assado or 0)
        if assado > 0 and mm.assado_dia and (hoje - mm.assado_dia) % 365 >= 4 then
            mm.carne_assada, mm.peixe_assado = 0, 0
            avisar(T("A comida assada da mochila estragou.", "The grilled food in your backpack went bad."), 0.9, 0.7, 0.5, 6)
            salvar_necessidades()
        end
    end

    -- ------------------------------------------------------------------ acao do lugar (segurar ↓)
    local beira_cache = { ate = 0.0, ok = false }
    local function perto_do_fogo(px: number, py: number): number
        if not acamp.ativo then return 1e9 end
        return math.sqrt(d2(px, py, acamp.x, acamp.y))
    end
    function c.acao_do_lugar(jog)
        local okp, px, py, pz = coords(jog)
        if not okp then return end
        if acamp.ativo and perto_do_fogo(px, py) <= 4.5 then
            local h, mi = hora_minuto()
            dormir(jog, h, mi)
        elseif pesca.ativo then
            c.pescar(jog)
        elseif CFG.pesca and a_pe(jog) and not em_veiculo(jog) and achar_beira(jog, px, py, pz) then
            c.pescar(jog)
        elseif CFG.acampamento then
            c.acampar(jog)
        end
    end
    -- apagar a fogueira de proposito (segurar ← perto dela, ou Num /): levanta e apaga
    function c.apagar_fogueira(jog)
        if sono.fase ~= "" then return end
        local okp, px, py = coords(jog)
        if not okp or not acamp.ativo or perto_do_fogo(px, py) > 4.5 then
            avisar(T("Não há fogueira aqui perto.", "There's no campfire nearby."), 0.85, 0.8, 0.7, 4)
            return
        end
        if acamp.sentou then largar(jog); acamp.sentou = false end
        nec.animacao_do_mod = false
        apagar_fogueira(T("Você apagou a fogueira.", "You put out the campfire."))
        log("fogueira: apagada pelo jogador")
    end
    function c.onde_o_fogo(): (number, number) return acamp.x, acamp.y end -- (para os testes)
    function c.acampar_ou_dormir(jog)
        local okp, px, py = coords(jog)
        if not okp then return end
        if acamp.ativo and perto_do_fogo(px, py) <= 4.5 then
            local h, mi = hora_minuto()
            dormir(jog, h, mi)
        else
            c.acampar(jog)
        end
    end

    -- ------------------------------------------------------------------ passo (chamado a cada quadro)
    function c.passo(jog, px: number, py: number, pz: number, h: number, dt: number)
        atualizar_sono(jog)
        local vel = velocidade(jog)
        -- fogueira: luz quente a noite (a cada quadro) e cuidados
        if acamp.ativo then
            local d = perto_do_fogo(px, py)
            if acamp.fx_estado ~= "" and d < 120 and (h >= 18 or h < 7) then
                local tremula = 3.2 + math.sin(agora() * 9.1) * 0.4 + math.sin(agora() * 23.7) * 0.3
                chamar("GRAPHICS::DRAW_LIGHT_WITH_RANGE", FA.luz, acamp.x, acamp.y, acamp.z + 0.6, 255, 140, 60, 9.0, tremula)
            end
            c.perto_fogo = acamp.fx_estado ~= "" and d <= 6
            c.repouso = d <= 3.5 and vel < 0.3 and not em_veiculo(jog)
            -- parado perto do fogo por uns segundos: senta no chao
            if d <= 3 and vel < 0.2 and sono.fase == "" and not pesca.ativo and not bino.ativo and not limpeza.ativa then
                if pediu_celular() or celular_aberto() then
                    -- levanta para usar o celular e so torna a sentar depois que ele for guardado
                    if pediu_celular() then
                        local sabe, usando = em_cenario(jog)
                        if sabe and usando then largar(jog); acamp.sentou = false end
                    end
                    acamp.parado = agora()
                end
                if acamp.parado == 0 then acamp.parado = agora() end
                if agora() - acamp.parado > 4 then
                    acamp.parado = agora() + 1e6 -- uma vez por parada
                    local sabe, usando = em_cenario(jog)
                    if sabe and not usando then cenario(jog, "sit_ground", -1) end
                end
            elseif vel >= 1.0 or d > 4 then
                -- so conta como "saiu" andando de verdade ou se afastando do fogo: o movimento
                -- de levantar/sentar (bem lento) nao reinicia a contagem (evita o ciclo)
                acamp.parado = 0
            end
        end
        if pesca.ativo then
            atualizar_pesca(jog, h)
        end
        atualizar_binoculo(jog, px, py, pz)

        -- a cada 0,25 s: animais por perto e carcacas
        if agora() >= prox_bichos then
            prox_bichos = agora() + 0.25
            if CFG.caca and not bino.ativo and agora() >= prox_busca then
                prox_busca = agora() + (if no_mato then 0.4 else 1.5)
                local ang = aleatorio() * 6.2832
                local dd = 15 + aleatorio() * 145
                sondar(jog, px + math.cos(ang) * dd, py + math.sin(ang) * dd, pz, 25, px, py)
                -- logo a frente dos pes (animal abatido ali)
                if vel < 1.2 and a_pe(jog) then
                    local okf, fx, fy = chamar("ENTITY::GET_ENTITY_FORWARD_VECTOR", FA.frente, jog)
                    if okf and type(fx) == "number" then sondar(jog, px + fx * 1.3, py + fy * 1.3, pz, 2.0, px, py) end
                end
            end
            cuidar_carcacas(jog, vel)
        end

        -- a cada 0,5 s: sujeira, fogueira, cozinhar, textos do HUD
        if agora() >= prox_meio then
            local dtm = clamp(agora() - (prox_meio - 0.5), 0.1, 1.0)
            prox_meio = agora() + 0.5
            no_mato = loja.dist > 200 and not em_casa_propria()
            campo.no_mato = no_mato
            atualizar_bichos(px, py)
            atualizar_sujeira(jog, dtm, vel)
            -- lava-rapido e carregador mais perto (no carro)
            if em_veiculo(jog) then
                local ml, lav, mc = 1e18, nil :: { any }?, 1e18
                for _, l in ipairs(LAVAGENS) do
                    local dd = d2(l[1], l[2], px, py)
                    if dd < ml then ml, lav = dd, l end
                end
                for _, p in ipairs(CARREG) do
                    local dd = d2(p[1], p[2], px, py)
                    if dd < mc then mc = dd end
                end
                if lav then
                    c.lavagem_dist, c.lavagem_nome = math.sqrt(ml), lav[3]
                    c.lavagem_dir = direcao_cardinal(lav[1] - px, lav[2] - py)
                end
                c.carregador_dist = math.sqrt(mc)
            end
            atualizar_carro(jog, dtm)
            if acamp.ativo then
                cuidar_fogueira()
                local d = perto_do_fogo(px, py)
                if nivel_chuva() > 0.45 then
                    apagar_fogueira(T("A chuva apagou a fogueira.", "The rain put out the campfire."))
                elseif d > 150 then
                    apagar_fogueira(T("Você deixou o acampamento para trás.", "You left the camp behind."))
                elseif d <= 3.5 and sono.fase == "" then
                    local mm: any = nec.mochila
                    if (mm.peixe or 0) + (mm.carne or 0) > 0 then
                        if agora() >= acamp.cozinha then
                            acamp.cozinha = agora() + 25
                            if (mm.peixe or 0) > 0 then
                                mm.peixe -= 1
                                mm.peixe_assado = (mm.peixe_assado or 0) + 1
                                avisar(T("Peixe assado na fogueira.", "Fish grilled on the campfire."), 1, 0.85, 0.5, 4)
                            else
                                mm.carne -= 1
                                mm.carne_assada = (mm.carne_assada or 0) + 1
                                avisar(T("Carne assada na fogueira.", "Meat grilled on the campfire."), 1, 0.85, 0.5, 4)
                            end
                            mm.assado_dia = dia_atual()
                            salvar_necessidades()
                            if CFG.necessidades and nec.fome < 85 then comer_assado() end
                        end
                    else
                        acamp.cozinha = math.max(acamp.cozinha, agora() + 5)
                    end
                end
            end
            -- textos do HUD
            local txt = ""
            if sono.fase ~= "" then
                txt = T("Dormindo ao relento...", "Sleeping outdoors...")
            elseif limpeza.ativa then
                txt = T("Limpando o animal...", "Dressing the animal...")
            elseif pesca.ativo then
                txt = if INGLES then string.format("Fishing in %s water%s  ·  %d fish", if pesca.salgada then "salt" else "fresh",
                        if pesca.fisgado then "  ·  reeling in!" else "", pesca.peixes)
                    else string.format("Pescando em água %s%s  ·  %d peixe%s", if pesca.salgada then "salgada" else "doce",
                    if pesca.fisgado then T("  ·  puxando!", "  ·  reeling in!") else "", pesca.peixes, if pesca.peixes == 1 then "" else "s")
            elseif bino.ativo then
                txt = bino.txt
            elseif acamp.ativo then
                local mm: any = nec.mochila
                local cru = (mm.peixe or 0) + (mm.carne or 0)
                txt = T("Acampamento: fogueira acesa", "Camp: campfire lit")
                if cru > 0 and perto_do_fogo(px, py) <= 3.5 then
                    txt ..= string.format(T("  ·  assando %s (%.0f s)", "  ·  grilling %s (%.0f s)"), if (mm.peixe or 0) > 0 then T("peixe", "fish") else T("carne", "meat"),
                        math.max(0, acamp.cozinha - agora()))
                end
            elseif CFG.caca and no_mato and a_pe(jog) then
                local melhor: any = nil
                for _, b in ipairs(bichos) do
                    if not b.morto and b.info[6] and b.d < 220 and (melhor == nil or b.d < melhor.d) then melhor = b end
                end
                if melhor then
                    txt = string.format(T("Rastros de %s: ~%.0f m ao %s", "%s tracks: ~%.0f m to the %s"), L(melhor.info[1]), math.floor(melhor.d / 10 + 0.5) * 10,
                        direcao_cardinal(melhor.x - px, melhor.y - py))
                end
            end
            c.txt = txt
            -- perigo por perto
            if a_pe(jog) then
                for _, b in ipairs(bichos) do
                    if not b.morto and b.info[5] and b.d < 30 and agora() - b.avisado > 120 then
                        b.avisado = agora()
                        avisar(string.format(T("Cuidado: %s a %.0f m (%s)!", "Careful: %s %.0f m away (%s)!"), L(b.info[1]), b.d, direcao_cardinal(b.x - px, b.y - py)),
                            1, 0.45, 0.35, 6)
                    end
                end
            end
            -- acao do lugar (aparece no menu do direcional)
            c.fogo_aqui = acamp.ativo and perto_do_fogo(px, py) <= 4.5
            if agora() < hud.menu_ate then
                if c.fogo_aqui then
                    c.acao = "dormir"
                elseif pesca.ativo then
                    c.acao = "parar de pescar"
                else
                    if agora() >= beira_cache.ate then
                        beira_cache.ate = agora() + 1.5
                        beira_cache.ok = CFG.pesca and a_pe(jog) and vel < 2 and achar_beira(jog, px, py, pz) ~= nil
                    end
                    if beira_cache.ok then
                        c.acao = "pescar"
                    elseif CFG.acampamento and pode_acampar(jog, vel) == nil then
                        c.acao = "acampar"
                    else
                        c.acao = ""
                    end
                end
            end
        end

        -- a cada 30 s: comida que estraga
        if agora() >= prox_lento then
            prox_lento = agora() + 30
            conferir_validade()
            -- fome apertando e comida assada guardada: come sozinho (no maximo 1 por minuto)
            if CFG.necessidades and nec.fome < 35 and agora() >= prox_fome_auto and not em_veiculo(jog) then
                prox_fome_auto = agora() + 60
                comer_assado()
            end
        end
    end
end
