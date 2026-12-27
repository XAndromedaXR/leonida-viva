-- Leonida Viva: extras (13/12/2026). Carregado pelo script principal, que passa o contexto.
--  * Alertas de tempo severo vao para o app Tempo do celular (scripts/leonida_tempo.luau).
--  * Ajustes do mod: pagina "Ajustes" do app Tempo e, nos VISE que mostram certo, tambem o menu de opcoes do jogo.
--  * Supercelula e tornado marcados no mapa e no minimapa.
--  * Furacao: apagao das luzes distantes da cidade a noite e pista escorregadia na chegada.
--  * Florida: sol forte do meio-dia (queimadura) e mosquitos no entardecer perto de agua doce.
-- Tudo protegido: se o VISE nao tiver uma parte (celular, opcoes), ela so fica de fora.
return function(ctx: any)
    local CFG, met, cal, sc, tor, furacao, nec, hud, gps = ctx.CFG, ctx.met, ctx.cal, ctx.sc, ctx.tor,
        ctx.furacao, ctx.nec, ctx.hud, ctx.gps
    local agora, log, avisar, nat, T, L = ctx.agora, ctx.log, ctx.avisar, ctx.nat, ctx.T, ctx.L
    local clamp, em_veiculo, veiculo_do, abrigado, nivel_chuva = ctx.clamp, ctx.em_veiculo, ctx.veiculo_do,
        ctx.abrigado, ctx.nivel_chuva
    local direcao_cardinal, hora_minuto, salvar_necessidades = ctx.direcao_cardinal, ctx.hora_minuto,
        ctx.salvar_necessidades
    local G = ctx.ganchos -- modulos ligados: prev (previsao), real (mundo), corpo

    local X: any = { erros = 0 }
    local gu: any = nil
    local function ui_ok(): boolean
        if gu == nil then
            local ok, g = pcall(function() return (vise :: any).gameui end)
            gu = if ok and type(g) == "table" then g else false
        end
        if gu == false then return false end
        local ok, disp = pcall(gu.available)
        return ok and disp == true
    end

    -- ------------------------------------------------------------------ alertas no celular
    -- o aviso na tela continua sendo o do HUD; o app Tempo (scripts/leonida_tempo.luau) recebe o
    -- mesmo alerta, acende a bolinha no icone (quando o VISE tiver) e abre direto em "Alertas"
    local ultimo_alerta, ultimo_em = "", -1e9
    function X.alerta(texto: string)
        if not CFG.alertas_celular then return end
        if texto == ultimo_alerta and agora() - ultimo_em < 120 then return end
        ultimo_alerta, ultimo_em = texto, agora()
        pcall(vise.events.emit, "leonida:alerta", { texto = texto })
    end

    -- ------------------------------------------------------------------ ajustes
    -- Todos ficam na pagina "Ajustes" do app Tempo, no celular (vise.exports "leonida.ajustes"). No menu do jogo (Configuracoes, Tela,
    -- no fim da lista) cabem 8, e so do VISE 0.9.7 em diante: antes disso as linhas saiam com o nome de outros ajustes do jogo, e mexer
    -- nelas ligava o contraste alto (visto no 0.9.5 em 26/12/2026)
    local function guardar(chave: string, v: boolean)
        pcall(vise.storage.set, chave, v)
    end
    -- nome, campo do CFG, nome guardado, o que mais muda junto
    local AJUSTES: { any } = {
        { T("Clima do Leonida Viva", "Leonida Viva weather"), "diretor_de_clima", "cfg_diretor" },
        { T("Tempestades, tornados e granizo", "Storms, tornadoes and hail"), "tempo_severo", "cfg_tempo_severo" },
        { T("Furacões", "Hurricanes"), "furacoes", "cfg_furacoes" },
        { T("Maré que sobe e desce", "Rising and falling tides"), "mar_vivo", "cfg_mar" },
        { T("Pista molhada e vento no carro", "Wet roads and wind on the car"), "pista_molhada", "cfg_pista", function(v)
            CFG.vento_no_carro = v; guardar("cfg_vento_carro", v)
        end },
        { T("Alertas do tempo no celular", "Weather alerts on the phone"), "alertas_celular", "cfg_alertas_celular" },
        { T("Sol forte e mosquitos", "Strong sun and mosquitoes"), "extras_florida", "cfg_extras_florida" },
        { T("Modo sobrevivência", "Survival mode"), "necessidades", "sobrevivencia", function(v)
            if not v then nec.msg_estado, nec.descansando = "", false end
        end },
        { T("Sono, gripe e ressaca", "Sleep, flu and hangover"), "corpo_real", "cfg_corpo_real" },
        { T("Morrer de fome, sede, calor ou frio", "Die of hunger, thirst, heat or cold"), "morte_por_necessidades", "cfg_morte" },
        { T("Vibração do controle", "Controller vibration"), "vibrar_controle", "cfg_vibrar" },
        { T("Roupa conforme o tempo", "Dress for the weather"), "roupa_do_tempo", "cfg_roupa_tempo" },
    }
    -- o que foi escolhido vale nas proximas vezes (lido ao carregar)
    for _, a in ipairs(AJUSTES) do
        local v = vise.storage.get(a[3])
        if type(v) == "boolean" and a[2] ~= "necessidades" then (CFG :: any)[a[2]] = v end
    end
    do
        local v = vise.storage.get("cfg_vento_carro")
        if type(v) == "boolean" then CFG.vento_no_carro = v end
    end
    local function mudar(a: any, v: boolean)
        (CFG :: any)[a[2]] = v
        guardar(a[3], v)
        if a[4] then a[4](v) end
    end

    -- El Nino e La Nina: "vida real" = o Pacifico esquenta e esfria sozinho, ao longo dos anos, com os super bem raros
    local CASOS = { "vida_real", "super_nino", "nino", "neutro", "nina", "super_nina" }
    local NOME_CASO = { vida_real = T("Vida real", "Real life"), super_nino = "Super El Niño", nino = "El Niño",
        neutro = T("Ano neutro", "Neutral year"), nina = "La Niña", super_nina = "Super La Niña" }
    local idioma_novo = CFG.idioma == "en" -- (o idioma so troca ao reabrir o jogo; a pagina mostra o que foi escolhido)
    local refazer = false -- as linhas do Pacifico no menu do jogo mostram um caso que ja mudou

    -- a lista da pagina do app: { nome, ligado } ou { nome, texto }. "qual" muda aquele ajuste antes de responder
    local function pagina_de_ajustes(qual: number?): { any }
        local pode_pac = G.prev and G.prev.trocar_pacifico
        if type(qual) == "number" then
            local a = AJUSTES[qual - 1]
            if qual == 1 and pode_pac then
                local onde = table.find(CASOS, CFG.pacifico) or 1
                local novo = CASOS[onde % #CASOS + 1]
                G.prev.trocar_pacifico(if novo == "vida_real" then nil else novo)
                refazer = true
            elseif a then mudar(a, not (CFG :: any)[a[2]])
            elseif qual == #AJUSTES + 2 then
                idioma_novo = not idioma_novo
                pcall(vise.storage.set, "idioma", if idioma_novo then "en" else "pt")
            end
        end
        local l: { any } = { { T("El Niño e La Niña", "El Niño and La Niña"), NOME_CASO[CFG.pacifico] or NOME_CASO.vida_real } }
        for _, a in ipairs(AJUSTES) do table.insert(l, { a[1], (CFG :: any)[a[2]] == true }) end
        table.insert(l, { T("Inglês (ao reabrir o jogo)", "English (after a restart)"), idioma_novo })
        return l
    end
    pcall(vise.exports.provide, "leonida.ajustes", pagina_de_ajustes)

    -- ------------------------------------------------------------------ os mesmos, no menu do jogo
    local menu = { feito = false, tentar = 0.0, secao = nil :: number?, pacifico = {} :: { any } }
    local function menu_presta(): boolean
        local ok, v = pcall(vise.version)
        local a, b, c = string.match(if not ok then "" elseif type(v) == "table" then tostring(v.version) else tostring(v), "(%d+)%.(%d+)%.?(%d*)")
        return (tonumber(a) or 0) * 10000 + (tonumber(b) or 0) * 100 + (tonumber(c) or 0) >= 907
    end
    local function linha(rotulo: string, valor: boolean, mudou: (boolean) -> ()): any
        local ok, id = pcall(gu.settings.row_add, menu.secao, rotulo, "bool", valor, function(v: boolean)
            pcall(mudou, v == true)
        end)
        return if ok then id else nil
    end
    local function linhas_do_pacifico() -- tudo desligado = vida real. So um fica ligado por vez
        for _, id in ipairs(menu.pacifico) do pcall(gu.settings.row_remove, id) end
        menu.pacifico, refazer = {}, false
        if not (G.prev and G.prev.trocar_pacifico) then return end
        for _, c in ipairs({ "super_nino", "nino", "nina", "super_nina" }) do
            local id = linha(string.format(T("Pacífico: %s agora", "Pacific: %s now"), NOME_CASO[c]), CFG.pacifico == c, function(v)
                if v == (CFG.pacifico == c) then return end
                G.prev.trocar_pacifico(if v then c else nil)
                refazer = true -- ao fechar o menu, as outras aparecem desligadas
            end)
            if type(id) == "number" then table.insert(menu.pacifico, id) end
        end
    end
    local function cuidar_opcoes()
        if refazer and menu.secao then linhas_do_pacifico() end
        if menu.feito or agora() < menu.tentar then return end
        menu.tentar = agora() + 20
        if type(gu.settings) ~= "table" or not menu_presta() then
            menu.feito = true
            log("ajustes: na ultima pagina do app Tempo")
            return
        end
        local ok, sec = pcall(gu.settings.section_add, "Leonida Viva")
        if not ok or type(sec) ~= "number" then return end
        menu.secao, menu.feito = sec, true
        for _, i in ipairs({ 1, 2, 3, 8 }) do -- com as quatro do Pacifico, as 8 que cabem
            local a = AJUSTES[i]
            linha(a[1], (CFG :: any)[a[2]] == true, function(v) mudar(a, v) end)
        end
        linhas_do_pacifico()
        log("ajustes: na ultima pagina do app Tempo e em Configuracoes > Tela")
    end

    -- ------------------------------------------------------------------ tempestades no mapa
    local marcas: { [string]: any } = {}
    local ESTILO = 0x85C4987B -- o mesmo estilo de marcador das casas (verificado no 1.0.2.1)
    local function marcar(nome: string, ativo: boolean, x: number, y: number, z: number, cor: string)
        local m = marcas[nome]
        if not ativo then
            if m then
                local b = buffer.create(4)
                buffer.writei32(b, 0, m.id)
                nat("MAP::REMOVE_BLIP", "buf->", b)
                marcas[nome] = nil
            end
            return
        end
        if m == nil then
            local ok, idb = nat("MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", ESTILO, x, y, z)
            if ok and type(idb) == "number" and idb ~= 0 then
                marcas[nome] = { id = idb, x = x, y = y }
                nat("MAP::_BLIP_OVERRIDE_COLOUR", "i32,b,u32->b", idb, true, vise.joaat(cor))
            end
        elseif (m.x - x) ^ 2 + (m.y - y) ^ 2 > 40 * 40 then
            nat("MAP::SET_BLIP_COORDS", "i32,v3->", m.id, x, y, z)
            m.x, m.y = x, y
        end
    end
    local function cuidar_mapa(pz: number)
        marcar("supercelula", sc.ativa and sc.fase == "madura" and sc.origem ~= "tromba", sc.x, sc.y, pz, "color_red")
        marcar("tornado", tor.ativo, tor.x, tor.y, pz, "color_purple")
    end
    function X.limpar()
        for nome in pairs(marcas) do marcar(nome, false, 0, 0, 0, "") end
        nat("GRAPHICS::DISABLE_LODLIGHTS", "b->", false)
        if X.carro_escorrega then nat("VEHICLE::SET_VEHICLE_REDUCE_GRIP", "h,b->", X.carro_escorrega, false) end
        if gu and menu.secao then pcall(gu.settings.section_remove, menu.secao) end
        pcall(vise.exports.revoke, "leonida.ajustes")
    end

    -- ------------------------------------------------------------------ furacao mais forte
    local apagao = false
    local function cuidar_furacao(jog)
        local h = hora_minuto()
        local noite = h >= 19 or h < 6
        local sem_luz = G.prev ~= nil and G.prev.sem_luz == true and CFG.antes_depois_furacao
        local regiao = G.tor ~= nil and G.tor.escuro ~= nil and G.tor.escuro() -- o tornado derrubou os postes daqui
        local quer = noite and (sem_luz or regiao)
        if quer ~= apagao then
            apagao = quer
            nat("GRAPHICS::DISABLE_LODLIGHTS", "b->", quer)
            if quer and sem_luz and not furacao.ativo then avisar(T("Mais uma noite sem luz: a cidade ainda está no escuro.", "Another night without power: the city is still dark."), 1, 0.8, 0.4, 7)
            elseif quer and regiao and not sem_luz then avisar(T("Sem luz: o tornado derrubou os postes desta região.", "No power: the tornado took down the lines in this area."), 1, 0.8, 0.4, 7)
            elseif not quer then log("furacao: luzes da cidade de volta") end
        end
        if G.real then return end -- a pista molhada (e alagada) e cuidada pelo realismo
        -- pista alagada: carro escorrega com o furacao chegando e chuva forte
        local v = if em_veiculo(jog) then veiculo_do(jog) else nil
        local escorrega = v ~= nil and furacao.ativo and furacao.fase == "landfall" and nivel_chuva() > 0.6
        if X.carro_escorrega and (not escorrega or X.carro_escorrega ~= v) then
            nat("VEHICLE::SET_VEHICLE_REDUCE_GRIP", "h,b->", X.carro_escorrega, false)
            X.carro_escorrega = nil
        end
        if escorrega and X.carro_escorrega == nil then
            if nat("VEHICLE::SET_VEHICLE_REDUCE_GRIP", "h,b->", v, true) then
                X.carro_escorrega = v
                avisar(T("Pista alagada: o carro escorrega. Vá devagar.", "Flooded road: the car slides. Drive slowly."), 1, 0.75, 0.3, 6)
            end
        end
    end

    -- ------------------------------------------------------------------ coisas da Florida
    local sol = { exposto = 0.0, avisou = 0.0 }
    local mosq = { prox = 0.0 }
    local AGUA_DOCE = { ["Pântano Buckskin"] = true, ["Grassrivers"] = true, ["West Kalaga"] = true,
        ["Millport"] = true, ["Hamlet"] = true, ["Salton"] = true }
    local function cuidar_florida(jog, dt: number)
        if not CFG.extras_florida or not CFG.necessidades then sol.exposto = 0; return end
        local h = hora_minuto()
        -- sol forte: ceu aberto, fora de casa e do carro; conta o indice UV, a sombra e o protetor solar
        local uv
        if G.prev then
            uv = G.prev.uv_em(G.prev.hf or h, met.tempo)
        else
            local ceu_aberto = met.tempo == "extrasunny" or met.tempo == "clear" or met.tempo == "clouds"
            uv = if h >= 11 and h < 15 and ceu_aberto then 9 else 0
        end
        local no_sol = uv >= 5.5 and not abrigado(jog) and not em_veiculo(jog)
        if G.barras and G.barras.no_sol ~= nil then no_sol = no_sol and G.barras.no_sol -- sombra de verdade (predio, arvore, guarda-sol)
        elseif no_sol and G.real and G.real.coberto(jog) then no_sol = false end
        if no_sol and G.corpo and G.corpo.com_protetor() then no_sol = false end
        if no_sol then sol.exposto += dt * uv / 9 else sol.exposto = math.max(0, sol.exposto - dt * 2) end
        if sol.exposto > 240 then
            -- queimadura: mais sede e cansaco, corpo esquenta um pouco
            nec.sede = clamp(nec.sede - dt * 0.02, 0, 100)
            nec.energia = clamp(nec.energia - dt * 0.01, 0, 100)
            nec.corpo += dt * 0.0006
            if agora() - sol.avisou > 300 then
                sol.avisou = agora()
                G.dica("queimadura", T("O sol está queimando a pele. Procure sombra ou passe protetor.",
                    "The sun is burning your skin. Find shade or put on sunscreen."), 300, 7)
            end
        end
        -- mosquitos: entardecer/amanhecer, perto de pantano e lagos, ar umido
        local hora_mosq = (h >= 18 and h < 21) or (h >= 5 and h < 7)
        if hora_mosq and AGUA_DOCE[gps.bairro] and met.ur > 70 and not abrigado(jog) and not em_veiculo(jog)
            and agora() >= mosq.prox then
            mosq.prox = agora() + 240
            nec.energia = clamp(nec.energia - 2, 0, 100)
            G.dica("mosquitos", T("Mosquitos! O entardecer perto da água atrai muitos.", "Mosquitoes! Dusk near the water brings swarms of them."), 240, 6)
        end
    end

    -- ------------------------------------------------------------------ passo
    local prox_lento = 0.0
    function X.passo(jog, pz: number, dt: number)
        -- espera 20 s depois de carregar: o celular e o menu do jogo ja estao prontos e o log
        -- do inicio (muitas linhas "testando") nao engole as mensagens daqui
        if agora() > 20 and ui_ok() then
            cuidar_opcoes()
        end
        if agora() >= prox_lento then
            prox_lento = agora() + 1
            cuidar_mapa(pz)
            cuidar_furacao(jog)
        end
        cuidar_florida(jog, dt)
    end
    return X
end
