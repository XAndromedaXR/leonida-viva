-- Leonida Viva: a redacao do jornal (24/12/2026). Escreve as noticias do app "Noticias" do celular.
--  * So noticia o que aconteceu de verdade no seu mundo: tornado e furacao com a nota da vistoria, queimada, resgate, luz
--    que voltou, festa, protesto, batida, furto, obra, gasolina, mercado, emprego, e ate a sua fuga da policia.
--  * De manha sai a previsao do dia; nas datas certas, o que e da epoca (furacoes, tartarugas, peixe-boi, iguana no frio).
--  * Guarda as ultimas noticias entre uma partida e outra. Quem desenha e o leonida_tempo.luau ("leonida.noticias").
local CFG = { ligadas = true, guardar = 26, dias = 9, perseguicao = true, loteria = true }

local B = require("leonida_base")("Noticias")
local T = B.T
local Eco = require("leonida_contas")(T)
local dist, clamp, log, eu = B.dist, B.clamp, B.log, B.eu
local rand, floor, min, max, abs = math.random, math.floor, math.min, math.max, math.abs

local function ler(nome: string): any
    local ok, r = pcall(vise.exports.call, nome)
    return if ok and type(r) == "table" then r else {}
end
local function um(l: { any }): any return l[rand(1, #l)] end
local function num(v: any, casas: number?): string -- 1.234,5 em portugues, 1,234.5 em ingles
    return (string.gsub(Eco.usd(tonumber(v) or 0, casas or 0), "^%$", ""))
end
local function plural(n: number, s: string, p: string): string return num(n) .. " " .. (if n == 1 then s else p) end

-- ------------------------------------------------------------------ onde foi
local pontos: { any }? = nil
local traduzir = B.nome
local function bairro_de(x: any, y: any): string
    if type(x) ~= "number" or type(y) ~= "number" then return traduzir(tostring(B.E.bairro or "")) end
    if pontos == nil then
        local l = {}
        pontos = l
        pcall(function()
            local nomes: { string }? = nil
            for s in string.gmatch((require("leonida_dados") :: any).bairros or "", "[^\n]+") do
                if nomes == nil then nomes = string.split(s, "|")
                else
                    local i, bx, by = string.match(s, "^(%d+) (%-?[%d%.]+) (%-?[%d%.]+)")
                    if i then table.insert(l, { tonumber(bx), tonumber(by), (nomes :: any)[tonumber(i) :: number] }) end
                end
            end
        end)
    end
    local melhor, dm = nil, 3500 * 3500
    for _, p in ipairs(pontos :: any) do
        local d = (p[1] - x) ^ 2 + (p[2] - y) ^ 2
        if d < dm then melhor, dm = p[3], d end
    end
    return traduzir(melhor or "Leonida")
end
local COM_NO = { "^Aeroporto", "^Centro$", "^Distrito", "^Estaleiro", "^Lado Sul", "^Pântano", "^Sul do", "^Design District", "^Condado" }
local function em(nome: string): string -- "no Centro", "em Little Cuba", "in Downtown"
    if B.E.en == true then
        return (if string.find(nome, "Airport") then "at " elseif nome == "Everglades" or nome == "Design District" then "in the " else "in ") .. (if nome == "Downtown" or nome == "Crosstown" then string.lower(nome) else nome)
    end
    if nome == "Transversal" or nome == "Flórida" then return "na " .. nome end
    if nome == "Everglades" then return "nos Everglades" end
    for _, p in ipairs(COM_NO) do if string.find(nome, p) then return "no " .. nome end end
    return "em " .. nome
end

-- ------------------------------------------------------------------ o arquivo do jornal
-- cada noticia: k chave, t titulo, c texto, s secao, f foto, n dia, h hora, p peso (1 a 5), b bairro, u ja lida
local lista: { any } = {}
local feito: { [string]: number } = {} -- quando cada assunto saiu pela ultima vez
local conta: { [string]: number } = {} -- numeros que continuam: premio acumulado e o dia mais quente do ano
local mudou_em, versao, novas = 0.0, 0, 0
local lido_do_disco = false
local function agora(): (number, number) return floor(tonumber(B.E.num) or 0), tonumber(B.E.hf) or 12 end
local function idade(v: any): number -- em horas do jogo
    local n, h = agora()
    return (n - v.n) * 24 + (h - v.h)
end
local function nota(v: any): number return v.p - max(0, idade(v)) * (if v.p >= 4.5 then 0.05 elseif v.p >= 3 then 0.075 else 0.1) end
local function carregar()
    lido_do_disco = true
    local ok, g = pcall(vise.storage.get, "jornal")
    if not ok or type(g) ~= "table" then return end
    for _, v in ipairs(if type(g.lista) == "table" then g.lista else {}) do
        if type(v) == "table" and type(v.t) == "string" and type(v.n) == "number" and type(v.h) == "number" and type(v.p) == "number" and type(v.c) == "string" and idade(v) > -2 and idade(v) < CFG.dias * 24 then table.insert(lista, v) end
    end
    for k, n in pairs(if type(g.feito) == "table" then g.feito else {}) do if type(n) == "number" and n <= (agora()) + 1 then feito[k] = n end end
    for k, v in pairs(if type(g.conta) == "table" then g.conta else {}) do if type(v) == "number" and v == v then conta[k] = v end end
end
local function salvar()
    mudou_em = 0
    local n = (agora())
    for k, d in pairs(feito) do if n - d > 400 then feito[k] = nil end end
    pcall(vise.storage.set, "jornal", { v = 1, lista = lista, feito = feito, conta = conta })
end
local function arrumar()
    for i = #lista, 1, -1 do if idade(lista[i]) > CFG.dias * 24 or idade(lista[i]) < -2 then table.remove(lista, i) end end
    while #lista > CFG.guardar do -- sai a que menos importa agora
        local pior, np = 1, 1e9
        for i, v in ipairs(lista) do local x = nota(v); if x < np then pior, np = i, x end end
        table.remove(lista, pior)
    end
end
-- publica (ou atualiza, se a chave ja saiu hoje); devolve a noticia
local function publicar(o: any): any
    if not CFG.ligadas then return nil end
    local n, h = agora()
    o.n, o.h, o.b = o.n or n, floor((o.h or h) * 100 + 0.5) / 100, o.b or ""
    for _, v in ipairs(lista) do
        if v.k == o.k then
            if v.t ~= o.t or v.c ~= o.c then
                if o.p > v.p then v.u = nil end
                v.t, v.c, v.p, v.f, v.s, v.b, v.n, v.h = o.t, o.c, max(o.p, v.p), o.f, o.s, o.b, o.n, o.h
                versao += 1
                mudou_em = B.agora
            end
            return v
        end
    end
    table.insert(lista, 1, o)
    arrumar()
    versao += 1
    mudou_em = B.agora
    if o.p >= 3 and o.n == n then novas += 1 end
    log(string.format("%s (%d): %s", o.s, o.p, o.t))
    return o
end
-- assunto que nao pode se repetir antes de 'dias'
local function vale(chave: string, dias: number): boolean
    local n = (agora())
    if n - (feito[chave] or -1e6) < dias then return false end
    feito[chave] = n
    return true
end
local function achar(prefixo: string, horas: number, foto: string?): any
    for _, v in ipairs(lista) do if string.sub(v.k, 1, #prefixo) == prefixo and idade(v) < horas and (foto == nil or v.f == foto) then return v end end
    return nil
end

-- ------------------------------------------------------------------ tempestades
local function sobre_tornado(f: any)
    local n, h = agora()
    local onde = tostring(f.onde or "Leonida")
    local curto = string.match(onde, "^(.-) \u{2192}") or onde
    local k = string.format("tor%d_%d_%d", n, f.h or h, f.mi or 0)
    if f.tipo == "tromba" then
        publicar({ k = k, s = "tempo", f = "tromba", p = 2, b = curto, t = T("Tromba-d'água assusta quem estava na água", "Waterspout scares boaters"),
            c = string.format(T("O funil apareceu perto de %s e durou %d min. O vento foi estimado em %d km/h. Ele não chegou à terra e ninguém se feriu. Quem estava no mar voltou às pressas para a praia.",
                "The funnel showed up near %s and lasted %d min. Winds were estimated at %d km/h. It never reached land and no one was hurt. People in the water rushed back to the beach."), curto, f.min or 1, f.vento or 0) })
        return
    end
    local forte = (f.nota or 0)
    local estragos = {}
    if (f.casas or 0) > 0 then table.insert(estragos, plural(f.casas, T("construção atingida", "building hit"), T("construções atingidas", "buildings hit")) .. (if (f.destruidas or 0) > 0 then string.format(T(" (%d no chão)", " (%d destroyed)"), f.destruidas) else "")) end
    if (f.arvores or 0) > 0 then table.insert(estragos, plural(f.arvores, T("árvore derrubada", "tree down"), T("árvores derrubadas", "trees down"))) end
    if (f.carros or 0) > 0 then table.insert(estragos, plural(f.carros, T("carro danificado", "car damaged"), T("carros danificados", "cars damaged"))) end
    local fim = if forte >= 3 then T("Equipes de resgate seguem procurando gente nos escombros e a companhia de luz diz que o conserto leva dias.", "Rescue crews are still searching the rubble, and the power company says repairs will take days.")
        elseif forte >= 1 then T("As equipes já estão tirando galhos e telhas das ruas.", "Crews are already clearing branches and shingles off the streets.") else T("O susto foi maior que o estrago.", "The scare was bigger than the damage.")
    publicar({ k = k, s = "tempo", f = "tornado", p = if forte >= 3 then 5 elseif forte >= 1 then 4 else 3, b = curto,
        t = string.format(T("Tornado F%d atinge %s", "F%d tornado hits %s"), forte, curto),
        c = string.format(T("A vistoria confirmou um tornado F%d, com ventos de %d km/h. Ele andou %s km em %d min e chegou a %s m de largura. ", "The survey confirmed an F%d tornado with winds of %d km/h. It traveled %s km in %d min and grew to %s m wide. "),
            forte, f.vento or 0, num(f.km, 1), f.min or 1, num(f.larg)) .. (if #estragos > 0 then T("O balanço: ", "The toll: ") .. table.concat(estragos, ", ") .. ". " else "") .. fim })
end
local function sobre_furacao(f: any)
    local n = (agora())
    local nome = T("Furacão", "Hurricane") .. (if f.nome then " " .. tostring(f.nome) else "")
    publicar({ k = "fur" .. n, s = "tempo", f = "furacao", p = 5, b = "Leonida", t = string.format(T("%s: o balanço da categoria %d", "%s: the category %d toll"), nome, f.nota or 1),
        c = string.format(T("Os ventos chegaram a %d km/h, a pressão caiu a %d hPa e o mar subiu %s m. Choveu %d mm. Falta luz em muitos bairros e vários postos estão sem combustível. Fique longe de fios caídos e não dirija em rua alagada.",
            "Winds reached %d km/h, pressure fell to %d hPa and the sea rose %s m. Rain totaled %d mm. Many neighborhoods have no power and several gas stations are dry. Stay away from downed lines and don't drive through flooded streets."),
            f.vento or 119, f.pressao or 980, num(f.mare, 1), f.chuva or 0) })
end
vise.events.on("leonida:fenomeno", function(f: any)
    if type(f) ~= "table" then return end
    if f.tipo == "furacao" then sobre_furacao(f) else sobre_tornado(f) end
end)

-- ------------------------------------------------------------------ o que o tempo manda publicar
local dados: any = nil -- "leonida.tempo", lido de vez em quando
local function sobre_alertas()
    local n = (agora())
    for _, a in ipairs(dados.alertas or {}) do
        local furacao, tornado = a.icone == "t_furacao", a.icone == "t_tornado"
        if (a.nivel or 1) >= 2 and (furacao or tornado) then
            local curto = string.gsub(tostring(a.titulo), "[%d,]+", "")
            local v = publicar({ k = "al" .. n .. curto, s = if a.nivel >= 3 then "urgente" else "tempo", f = if furacao then "furacao" else "tornado", p = if a.nivel >= 3 then 5 else 3.5, b = "Leonida",
                t = tostring(a.titulo) .. (if furacao and a.curto and #a.curto < 44 then ": " .. string.lower(string.sub(a.curto, 1, 1)) .. string.gsub(string.sub(a.curto, 2), "%.$", "") else ""),
                c = tostring(a.texto) .. " " .. (if furacao then T("Os abrigos estão abertos e as pontes fecham quando o vento passar de 65 km/h. Encha a banheira de água, tire tudo da varanda e tenha lanterna e pilhas à mão.", "Shelters are open and bridges close once winds top 65 km/h. Fill the tub with water, clear the porch and keep a flashlight and batteries handy.")
                    else T("Se estiver na rua, entre num prédio firme. Dentro de casa, fique num cômodo sem janela, no andar mais baixo.", "If you're outside, get into a sturdy building. At home, go to a windowless room on the lowest floor.")) })
            if v and a.nivel >= 3 then v.n, v.h = agora() end -- enquanto durar, segue no alto
        elseif a.icone == "t_chuva" and vale("alagou", 3) then
            publicar({ k = "agua" .. n, s = "tempo", f = "chuva", p = if a.nivel >= 2 then 4 else 2.6, b = dados.lugar, t = string.format(T("Chuva alaga ruas %s", "Rain floods streets %s"), em(dados.lugar)),
                c = tostring(a.texto) .. " " .. T("O asfalto não dá conta quando a chuva cai com a maré alta. Se a água cobrir metade da roda, dê meia-volta: é assim que o motor morre.", "Drains can't keep up when heavy rain meets high tide. If water covers half your wheel, turn around: that's how engines die.") })
        end
    end
end
local function boletim() -- a previsao do dia, as seis da manha
    local n, h = agora()
    if h < 6 or h > 20 or feito.boletim == n then return end
    feito.boletim = n
    local d, hs = dados, dados.horas or {}
    local pico, quando = 0, 0
    for i = 1, min(#hs, 15) do if (hs[i].p or 0) > pico and hs[i].h >= 6 then pico, quando = hs[i].p, hs[i].h end end
    local cod = d.cod or "sol"
    local dia = d.dias and d.dias[1]
    local foto = if (d.max or 25) >= 33 then "calor" elseif (d.max or 25) <= 17 then "frio" elseif dia and (dia.cod == "chuva" or dia.cod == "tempestade") then "chuva" elseif cod == "neblina" then "neblina" else "praia"
    local ceu = if dia and dia.cod == "tempestade" then T("trovoadas", "thunderstorms") elseif dia and dia.cod == "chuva" then T("chuva", "rain") elseif pico >= 50 then T("sol e pancadas", "sun and showers") elseif dia and dia.cod == "nublado" then T("céu fechado", "overcast skies") elseif cod == "neblina" then T("neblina cedo", "morning fog") else T("sol", "sunshine")
    local chuva = if pico >= 15 then string.format(T(" A chance de chuva chega a %d%% por volta das %dh.", " Rain chances peak at %d%% around %d:00."), pico, quando) else T(" Não deve chover.", " No rain expected.")
    local praia = if d.mar and d.mar.agua then string.format(T(" Na praia: %s; água a %s.", " At the beach: %s; water at %s."), string.lower(string.sub(tostring(d.mar.titulo), 1, 1)) .. string.sub(tostring(d.mar.titulo), 2), tostring(d.mar.agua[1])) else ""
    publicar({ k = "bol" .. n, s = "tempo", f = foto, p = 2.4, b = "Leonida",
        t = string.format(T("%s: %s, máxima de %d°", "%s: %s, high of %d°"), string.match(tostring(d.data), "^[^,]+") or T("Hoje", "Today"), ceu, d.max or 25),
        c = string.format(T("A mínima foi de %d° e a máxima fica em %d°.", "The low was %d° and the high will reach %d°."), d.min or 18, d.max or 25) .. chuva .. praia
            .. (if d.sol then string.format(T(" O sol se põe às %s.", " Sunset is at %s."), tostring(d.sol.poe_txt)) else "") .. " " .. tostring(d.dica or "") })
end
-- o boletim do Pacifico sai uma vez por mes, na segunda semana, como o de verdade: vigilancia, comeco, super e fim de cada El Nino e La Nina,
-- e o que isso faz com o inverno, com o mato e com os furacoes daqui
local function do_pacifico()
    local p, E = dados.pacifico, B.E
    local n = (agora())
    local m, d = tonumber(E.mes) or 6, tonumber(E.dia) or 1
    if type(p) ~= "table" or type(p.caso) ~= "string" then return end
    local quente, super = p.caso == "nino" or p.caso == "super_nino", p.caso == "super_nino" or p.caso == "super_nina"
    local valor = abs(tonumber(p.valor) or 0)
    local function sai(chave: string, dias: number, secao: string, foto: string, peso: number, tp: string, te: string, cp: string, ce: string)
        if vale(chave, dias) then publicar({ k = chave .. n, s = secao, f = foto, p = peso, b = "Leonida", t = T(tp, te), c = T(cp, ce) }) end
    end
    if d >= 9 then
        local ultimo = if type(p.ultimo) == "string" and p.ultimo ~= "" then " " .. p.ultimo .. "." else ""
        if p.fase == "vigia" and p.vem == "nino" then sai("pac_vig_q", 240, "tempo", "pacifico_quente", 2.4, "Pacífico esquenta: vigilância de El Niño", "The Pacific is warming: El Niño watch issued",
            string.format("O boletim do mês dá %d%% de chance de ele começar em até seis meses. Se vier, o inverno de Leonida fica mais chuvoso, com mais frentes frias, e a temporada de furacões perde força.", p.logo or 50),
            string.format("This month's bulletin gives a %d%% chance it starts within six months. If it does, Leonida's winter turns wetter, with more cold fronts, and hurricane season loses steam.", p.logo or 50))
        elseif p.fase == "vigia" then sai("pac_vig_f", 240, "tempo", "pacifico_frio", 2.4, "Pacífico esfria: vigilância de La Niña", "The Pacific is cooling: La Niña watch issued",
            string.format("O boletim do mês dá %d%% de chance de ela começar em até seis meses. Se vier, o inverno de Leonida fica seco e quente, com mais queimadas, e a temporada de furacões ganha força.", p.logo or 50),
            string.format("This month's bulletin gives a %d%% chance it starts within six months. If it does, Leonida's winter turns dry and warm, with more wildfires, and hurricane season gains strength.", p.logo or 50))
        elseif p.caso == "super_nino" and p.fase ~= "perdendo" then sai("pac_super_q", 300, "tempo", "pacifico_quente", 4.4, "É um super El Niño: o Pacífico passou de 2 graus", "It's a super El Niño: the Pacific tops 2 degrees",
            "Isso só acontece uma vez a cada 15 ou 20 anos." .. ultimo .. " A previsão é de um inverno com uma tempestade atrás da outra, ruas alagadas e tornado até de madrugada. A hora de limpar a calha e olhar o telhado é agora.",
            "It happens only once every 15 to 20 years." .. ultimo .. " Forecasters expect one storm after another this winter, flooded streets and tornadoes even overnight. Now is the time to clear gutters and check your roof.")
        elseif p.caso == "super_nina" and p.fase ~= "perdendo" then sai("pac_super_f", 300, "tempo", "pacifico_frio", 4.4, "É uma super La Niña: o Pacífico não ficava tão frio há anos", "It's a super La Niña: coldest Pacific in years",
            "Isso só acontece uma vez a cada 20 anos." .. ultimo .. " Os bombeiros se preparam para um dos invernos mais secos em décadas, com o mato pronto para queimar, e a próxima temporada de furacões deve ser das mais fortes.",
            "It happens only once every 20 years or so." .. ultimo .. " Firefighters are bracing for one of the driest winters in decades, with brush ready to burn, and the next hurricane season should be among the strongest.")
        elseif p.caso == "nino" and (p.desde or 9) <= 3 then sai("pac_ini_q", 240, "tempo", "pacifico_quente", 3, "El Niño está de volta", "El Niño is back",
            "O Pacífico passou de meio grau acima do normal na linha do Equador e o vento de lá enfraqueceu. Aqui o efeito vem de dezembro a março: mais chuva, mais frentes frias e mais tempestades fortes.",
            "The Pacific is more than half a degree Celsius above normal along the Equator and the trade winds have weakened. Here it shows up from December to March: more rain, more cold fronts and more strong storms.")
        elseif p.caso == "nina" and (p.desde or 9) <= 3 then sai("pac_ini_f", 240, "tempo", "pacifico_frio", 3, "La Niña começou, confirma o boletim", "La Niña has arrived, forecasters confirm",
            "A água fria do fundo subiu na costa da América do Sul e o Pacífico ficou meio grau abaixo do normal. Para Leonida, isso costuma dar inverno seco e quente, mato fácil de queimar e mais furacões no Atlântico.",
            "Cold deep water rose off South America and the Pacific fell half a degree Celsius below normal. For Leonida that usually means a dry, warm winter, brush that burns easily and more Atlantic hurricanes.")
        elseif p.acabou == "super_nino" then sai("pac_fim_q", 240, "tempo", "pacifico_quente", 3, "O super El Niño acabou. Agora o risco é a seca", "The super El Niño is over. Now the risk is drought",
            "O mar voltou ao normal, mas a chuva parou de repente e o mato que cresceu no inverno está secando. Foi assim em 1998, quando os incêndios do começo do verão queimaram uma área maior que muita cidade.",
            "The ocean is back to normal, but the rain shut off suddenly and all that winter growth is drying out. It happened in 1998, when early-summer wildfires burned an area larger than many cities.")
        elseif p.acabou == "nino" then sai("pac_fim_q", 240, "tempo", "pacifico_quente", 2.2, "El Niño chega ao fim", "El Niño comes to an end",
            "O Pacífico voltou ao normal e as próximas estações devem seguir a média. Às vezes o mar passa direto para o outro lado e vira La Niña; o boletim do mês que vem dirá.",
            "The Pacific is back to normal and the coming seasons should follow the average. Sometimes the ocean swings straight to La Niña; next month's bulletin will tell.")
        elseif p.acabou == "nina" or p.acabou == "super_nina" then sai("pac_fim_f", 240, "tempo", "pacifico_frio", 2.2, "La Niña chega ao fim", "La Niña comes to an end",
            "O Pacífico voltou ao normal. A chuva de inverno deve voltar à média, e os reservatórios, que baixaram bastante, começam a se recuperar.",
            "The Pacific is back to normal. Winter rain should return to average, and reservoirs, which dropped a lot, can start to recover.") end
    end
    -- o que se sente na rua
    local hoje_ = dados.dias and dados.dias[1]
    local chove = hoje_ and (hoje_.cod == "chuva" or hoje_.cod == "tempestade")
    if quente and valor >= 1 and (m == 12 or m <= 3) and chove then sai("pac_chuva", 200, "cidade", "chuva", 2.6, "Por que chove tanto neste inverno? A culpa é do Pacífico", "Why is this winter so wet? Blame the Pacific",
        "O El Niño puxa a corrente de vento para cima do Golfo, e cada onda dela traz uma tempestade para Leonida. " .. (if super then "Neste ano passa uma a cada três ou quatro dias" else "Nos anos fortes passa uma a cada três ou quatro dias") .. ". O solo já está cheio de água, e qualquer pancada alaga.",
        "El Niño pulls the jet stream over the Gulf, and every ripple in it sends a storm to Leonida. " .. (if super then "This year one comes through every three or four days" else "In strong years one comes through every three or four days") .. ". The ground is already soaked, so any downpour floods.") end
    if (p.caso == "nina" or p.caso == "super_nina") and valor >= 0.8 and (m >= 1 and m <= 4) and not chove and (tonumber(E.risco_fogo) or 0) >= 0.3 then sai("pac_rega", 200, "cidade", "calor", 2.4, "Inverno seco: rega de jardim só duas vezes por semana", "Dry winter: lawn watering limited to twice a week",
        "A La Niña empurra as frentes para o norte e quase não chove desde novembro. Os reservatórios baixaram e quem regar fora do dia leva multa. Lavar carro, só com balde ou esguicho que fecha.",
        "La Niña pushes the fronts north and it has barely rained since November. Reservoirs are low and watering on the wrong day means a fine. Wash cars with a bucket or a shut-off nozzle only.") end
    if m == 8 and d >= 6 and p.caso ~= "neutro" then sai("pac_furacao", 240, "tempo", "furacao", 2.8,
        if quente then "Com o El Niño, cai a previsão de furacões" else "Com a La Niña, sobe a previsão de furacões", if quente then "El Niño trims the hurricane outlook" else "La Niña raises the hurricane outlook",
        if quente then "O vento forte lá no alto corta as tempestades antes de elas crescerem. Mas ninguém deve relaxar: mesmo em ano fraco, basta um furacão bater aqui para o ano ser ruim." else "Sem o vento lá no alto para atrapalhar, as tempestades crescem mais e a temporada se estica até novembro. Confira a rota de saída do seu bairro e o seguro da casa.",
        if quente then "Strong winds aloft tear storms apart before they can grow. Nobody should relax, though: even in a quiet year, one hurricane landing here is enough to make it a bad one." else "Without strong winds aloft to disrupt them, storms grow bigger and the season stretches into November. Check your evacuation route and home insurance.") end
end
local ano_max: any = nil -- { ano, temp }
local function da_epoca() -- o que e noticia nesta altura do ano
    local E = B.E
    local n = (agora())
    local m, d, temp, sens = tonumber(E.mes) or 6, tonumber(E.dia) or 1, tonumber(E.temp) or 25, tonumber(E.sens) or 25
    local est = if type(dados.estacao) == "table" then dados.estacao else {}
    local function sai(chave: string, dias: number, foto: string, secao: string, peso: number, tp: string, te: string, cp: string, ce: string)
        if vale(chave, dias) then publicar({ k = chave .. n, s = secao, f = foto, p = peso, b = "Leonida", t = T(tp, te), c = T(cp, ce) }) end
    end
    if m == 6 and d <= 5 then sai("temporada", 200, "furacao", "tempo", 3, "Começa a temporada de furacões", "Hurricane season begins",
        "Ela vai até 30 de novembro e o pico é em setembro. " .. (if est.titulo then "Este ano: " .. string.lower(tostring(est.titulo)) .. ". " else "") .. "A dica é montar o estoque agora: três dias de água, comida que não estraga, pilhas e remédios.",
        "It runs through November 30 and peaks in September. " .. (if est.titulo then "This year: " .. tostring(est.titulo) .. ". " else "") .. "Stock up now: three days of water, shelf-stable food, batteries and medicine.") end
    if m == 11 and d == 30 then
        local q, pior = 0, 0
        for _, f in ipairs(ler("leonida.fenomenos")) do if f.tipo == "furacao" and f.ano == E.ano then q += 1; pior = max(pior, f.nota or 1) end end
        sai("fim_temporada", 200, "praia", "tempo", 3, "Termina a temporada de furacões", "Hurricane season ends",
            if q == 0 then "Nenhum furacão bateu em Leonida este ano. As seguradoras respiram, e quem guardou água e pilha também." else string.format("Este ano %s em Leonida; o mais forte foi de categoria %d. Muita gente ainda espera o seguro pagar o telhado.", if q == 1 then "um furacão bateu" else q .. " furacões bateram", pior),
            if q == 0 then "No hurricane hit Leonida this year. Insurers are breathing easier, and so is everyone who stocked up." else string.format("%s hit Leonida this year; the strongest was a category %d. Many are still waiting for insurance to pay for the roof.", if q == 1 then "One hurricane" else q .. " hurricanes", pior))
    end
    if m == 3 and d <= 6 then sai("tartaruga", 200, "praia", "natureza", 2, "Tartarugas marinhas começam a desovar", "Sea turtle nesting season begins",
        "Elas sobem a areia à noite até outubro. Quem mora de frente para o mar deve apagar a luz da varanda: o filhote segue o brilho e se perde.", "They come ashore at night through October. Beachfront residents should switch off porch lights: hatchlings follow the glow and get lost.") end
    if (m == 12 or m <= 3) and temp < 14 then sai("peixe_boi", 120, "bicho", "natureza", 2, "Frio leva peixes-boi para os canais", "Cold snap sends manatees into the canals",
        "Eles procuram água morna perto da cidade. Barco deve andar bem devagar nesses trechos, e não se deve jogar água nem comida para eles.", "They look for warm water near the city. Boats must idle in these stretches, and nobody should feed them or give them water.") end
    if m <= 3 and temp >= 14 then sai("tubaroes", 200, "praia", "natureza", 1.6, "Tubarões-galha-preta passam perto da areia", "Blacktip sharks cruise just off the sand",
        "Todo inverno eles descem a costa atrás de água morna e comida, às vezes a menos de cem metros da praia. Evite nadar ao amanhecer, ao entardecer e no meio de cardume.", "Every winter they follow warm water and food down the coast, sometimes less than a hundred yards offshore. Avoid swimming at dawn, at dusk and near schools of fish.") end
    if temp <= 7.5 then sai("iguana_frio", 40, "iguana", "natureza", 3, "Cuidado: iguanas podem cair das árvores", "Heads up: iguanas may fall from trees",
        "Com menos de 7 graus elas ficam duras e despencam dos galhos, mas não estão mortas. Não leve para casa: quando esquentam, acordam assustadas.", "Below about 45°F they stiffen up and drop from branches, but they aren't dead. Don't take one home: once warm, they wake up scared.") end
    if (m == 4 or m == 5) and temp > 24 then sai("jacare", 200, "jacare", "natureza", 2, "Jacarés estão mais ativos: fique longe da beira", "Gators are on the move: stay back from the water",
        "É época de acasalamento e eles andam bastante, até por quintal e campo de golfe. Não passeie com cachorro perto de lago ao entardecer.", "It's mating season and they roam, even through yards and golf courses. Don't walk dogs near ponds at dusk.") end
    if (m == 5 or m == 9) and d >= 5 then sai("lovebug", 100, "carros", "natureza", 1, "Nuvens de lovebugs sujam os carros", "Lovebugs are coating the cars",
        "Os insetos voam em pares e grudam na frente do carro. Lave logo: em dois dias eles comem a pintura.", "The bugs fly in pairs and splatter on the front of cars. Wash them off soon: in two days they eat into the paint.") end
    if m == 6 and d == 21 then sai("solsticio_v", 200, "praia", "tempo", 1.4, "Hoje é o dia mais longo do ano", "Today is the longest day of the year",
        "São " .. tostring(dados.sol and dados.sol.dura or "quase 14 h de luz") .. ". O verão começa, mas o calor de verdade ainda vai apertar em agosto.", tostring(dados.sol and dados.sol.dura or "Nearly 14 h of light") .. ". Summer begins, but the real heat peaks in August.") end
    if m == 12 and d == 21 then sai("solsticio_i", 200, "frio", "tempo", 1.4, "Hoje é o dia mais curto do ano", "Today is the shortest day of the year",
        "São só " .. tostring(dados.sol and dados.sol.dura or "10 h e meia de luz") .. ". Daqui para a frente o sol se põe um pouco mais tarde a cada dia.", "Just " .. tostring(dados.sol and dados.sol.dura or "10 and a half hours of light") .. ". From here on, the sun sets a little later each day.") end
    if (tonumber(E.poeira) or 0) > 0.55 then sai("poeira", 12, "poeira", "tempo", 2.4, "Poeira do Saara cobre o céu de Leonida", "Saharan dust covers Leonida's sky",
        "A nuvem atravessou o Atlântico em uma semana. O céu fica leitoso, a chuva some e quem tem asma sente mais. Em compensação, o pôr do sol fica laranja forte.", "The plume crossed the Atlantic in a week. Skies turn milky, showers fade and asthma flares up. The upside: deep orange sunsets.") end
    if (tonumber(E.sargaco) or 0) > 0.55 then sai("sargaco", 25, "algas", "natureza", 2.2, "Sargaço toma as praias do leste", "Sargassum blankets the east beaches",
        "A faixa marrom chega a metros de largura. Quando apodrece, solta gás com cheiro de ovo podre. Os tratores passam cedo, antes dos banhistas.", "The brown band is yards wide. As it rots it smells like bad eggs. Tractors clear it early, before beachgoers arrive.") end
    if sens >= 41 then sai("calor", 6, "calor", "tempo", 3, string.format("Calor perigoso: sensação de %d°", floor(sens + 0.5)), string.format("Dangerous heat: feels like %d°", floor(sens + 0.5)),
        "Das 11h às 16h, fique na sombra e beba água mesmo sem sede. Tontura e pele seca são sinais de insolação: procure ajuda.", "From 11 AM to 4 PM, stay in the shade and drink water even if you're not thirsty. Dizziness and dry skin are signs of heat stroke: get help.") end
    if (tonumber(E.risco_fogo) or 0) >= 0.75 and not achar("fogo", 60) then sai("seca", 14, "fogo", "natureza", 2.6, "Mato seco: qualquer faísca vira queimada", "Tinder-dry brush: any spark can start a fire",
        "Fogueira e queima de lixo estão proibidas em todo o estado até voltar a chover. Bituca pela janela do carro dá multa.", "Campfires and yard burning are banned statewide until rain returns. Tossing a cigarette out the window means a fine.") end
    if dados.lua and dados.lua.fase == 4 and (tonumber(E.hf) or 0) > 15 then sai("lua", 25, "lua", "tempo", 1.2, "Lua cheia ilumina a praia esta noite", "Full moon lights up the beach tonight",
        "Ela nasce em cima do mar logo depois do pôr do sol. A maré fica mais alta que o normal hoje e amanhã.", "It rises over the ocean right after sunset. Tides will run higher than usual today and tomorrow.") end
    if E.roxa == true and (m >= 11 or m <= 4) then sai("aguaviva", 14, "algas", "natureza", 2, "Bandeira roxa: caravelas na praia", "Purple flag: man o' war at the beach",
        "O vento trouxe caravelas para a areia. Não toque nem nas que parecem mortas. Se queimar, lave com água do mar e chame o salva-vidas.", "Wind pushed Portuguese man o' war ashore. Don't touch them, even if they look dead. If stung, rinse with seawater and find a lifeguard.") end
    if (tonumber(E.mare_rei) or 0) > 0 and (E.chuva or 0) < 0.05 then sai("mare_rei", 20, "praia", "tempo", 2.4, "Maré-rei alaga ruas de Vice City com o céu aberto", "King tide floods Vice City streets on a sunny day",
        "É a época: de setembro a novembro, perto da lua cheia e da nova, o mar sobe pelos bueiros. A água é salgada: não dirija por ela, porque enferruja o carro por baixo.", "It's the season: from September to November, near the full and new moons, the sea comes up through the storm drains. It's salt water: don't drive through it, it rusts the car from below.") end
    -- recorde do ano
    if ano_max == nil or ano_max[1] ~= E.ano then ano_max = { E.ano, math.max(33, temp) } end
    if temp > ano_max[2] + 0.4 and m >= 5 then
        ano_max[2] = temp
        sai("recorde", 4, "calor", "tempo", 2.5, string.format("%d°: o dia mais quente do ano até aqui", floor(temp + 0.5)), string.format("%d°: hottest day of the year so far", floor(temp + 0.5)),
            "O recorde anterior era deste mesmo verão. O consumo de luz subiu com o ar-condicionado no máximo.", "The previous high was set earlier this summer. Power use climbed as air conditioners ran flat out.")
    end
end

-- ------------------------------------------------------------------ fogo, resgate, luz
vise.events.on("leonida:queimada", function(f: any)
    if type(f) ~= "table" then return end
    local n = (agora())
    local onde = traduzir(tostring(f.nome or "Leonida"))
    if f.fase == "comeco" then
        if f.tipo == "mato" then publicar({ k = "fogo" .. n, s = "natureza", f = "fogo", p = 4, b = onde, t = string.format(T("Queimada avança no mato %s", "Brush fire spreads %s"), em(onde)),
            c = T("A fumaça é vista de longe. O mato seco e o vento ajudam o fogo a andar, e os bombeiros pedem que ninguém pare no acostamento para filmar. Quem mora perto deve fechar as janelas.", "The smoke can be seen for miles. Dry brush and wind are pushing the flames, and firefighters ask drivers not to stop on the shoulder to film. Nearby residents should close their windows.") })
        elseif f.tipo == "controlada" and vale("controlada", 10) then publicar({ k = "ctrl" .. n, s = "natureza", f = "fogo", p = 1.6, b = onde, t = string.format(T("A fumaça %s é queima controlada", "Smoke %s is a prescribed burn"), em(onde)),
            c = T("Guardas florestais queimam o mato no inverno, com vento fraco, para faltar combustível na seca. O fogo é vigiado do começo ao fim.", "Rangers burn brush in winter, on calm days, so there's less fuel in the dry season. Crews watch it from start to finish.") })
        elseif f.tipo == "cana" and vale("cana", 9) then publicar({ k = "cana" .. n, s = "natureza", f = "fogo", p = 1.4, b = onde, t = T("Queima da cana escurece o céu do interior", "Sugar cane burns darken inland skies"),
            c = T("A palha é queimada antes da colheita e a fumaça some em uma ou duas horas. A cinza que cai nos carros tem apelido: neve preta.", "Leaves are burned off before harvest and the smoke clears in an hour or two. The ash that falls on cars has a nickname: black snow.") }) end
    elseif f.fase == "fim" and f.tipo == "mato" and (f.motivo == "bombeiros" or f.motivo == "chuva" or f.motivo == "queimou tudo") then
        local ha = max(1, floor((tonumber(f.area) or 1) + 0.5))
        publicar({ k = "fogo" .. n, s = "natureza", f = "fogo", p = 3, b = onde, t = if f.motivo == "bombeiros" then string.format(T("Bombeiros apagam queimada %s", "Firefighters put out brush fire %s"), em(onde)) elseif f.motivo == "chuva" then string.format(T("Chuva apaga queimada %s", "Rain puts out brush fire %s"), em(onde)) else string.format(T("Queimada %s chega ao fim", "Brush fire %s burns out"), em(onde)),
            c = string.format(T("O fogo queimou %s de mato. Nenhuma casa foi atingida. As equipes ficam no local para apagar as brasas, que podem acender de novo com o vento.", "The fire burned %s of brush. No homes were lost. Crews will stay to put out hot spots that could flare up again in the wind."), plural(ha, T("hectare", "hectare"), T("hectares", "hectares"))) })
    end
end)
vise.events.on("leonida:socorro", function(o: any)
    if type(o) ~= "table" or (o.tipo ~= "tornado" and o.tipo ~= "furacao") then return end
    local n, onde, s = (agora()), bairro_de(o.x, o.y), tonumber(o.salvos) or 0
    publicar({ k = "res" .. n, s = "gente", f = "resgate", p = 3.4, b = onde, t = if s > 0 then string.format(T("Resgate tira %s dos escombros", "Crews pull %s from the rubble"), plural(s, T("pessoa", "person"), T("pessoas", "people"))) else string.format(T("Equipes vasculham casas %s", "Crews search homes %s"), em(onde)),
        c = (if s > 0 then T("Elas foram levadas para o hospital e passam bem. ", "They were taken to the hospital and are doing well. ") else T("Ninguém ficou preso, segundo os bombeiros. ", "No one was trapped, firefighters say. "))
            .. T("Vizinhos ajudaram com lanterna e pá até a ambulância chegar. A prefeitura abriu um ponto para doar água, cobertor e fralda.", "Neighbors helped with flashlights and shovels until the ambulance arrived. The city opened a drop-off for water, blankets and diapers.") })
end)
vise.events.on("leonida:luz_voltou", function(o: any)
    if type(o) ~= "table" then return end
    local onde = bairro_de(o.x, o.y)
    if o.geral then publicar({ k = "luz" .. (agora()), s = "cidade", f = "luz", p = 3, b = onde, t = string.format(T("A luz voltou %s", "Power is back %s"), em(onde)),
        c = T("As equipes trocaram postes e transformadores trabalhando em turnos. A companhia pede para religar os aparelhos aos poucos, para a rede não cair de novo.", "Crews replaced poles and transformers working in shifts. The company asks people to switch appliances back on gradually so the grid doesn't trip again.") })
    elseif vale("luz", 5) then publicar({ k = "luz" .. (agora()), s = "cidade", f = "luz", p = 1.4, b = onde, t = string.format(T("Conserto na rede deixa quarteirão sem luz %s", "Grid repair leaves a block without power %s"), em(onde)),
        c = T("Foi rápido: a equipe trocou uma peça no poste e a energia voltou no mesmo dia.", "It was quick: the crew swapped a part on the pole and service was back the same day.") }) end
end)
vise.events.on("leonida:reportagem", function(o: any) -- a equipe de TV esteve la: a materia ganha uma frase
    if type(o) ~= "table" then return end
    local v = (if o.tipo == "queimada" then achar("fogo", 30) elseif o.tipo == "furacao" then achar("fur", 30) else achar("tor", 30, "tornado")) or achar("res", 30)
    if v and not v.tv then
        v.tv = true
        v.c = v.c .. " " .. T("Nossa equipe esteve no local e ouviu os moradores.", "Our crew was on scene and spoke with residents.")
        versao += 1
        mudou_em = B.agora
    end
end)
vise.events.on("leonida:caido", function(o: any)
    if type(o) ~= "table" or o.motivo ~= "calor" or not vale("desmaio", 8) then return end
    local onde = bairro_de(o.x, o.y)
    publicar({ k = "desm" .. (agora()), s = "gente", f = "calor", p = 1.9, b = onde, t = string.format(T("Calor faz pedestre desmaiar %s", "Pedestrian faints in the heat %s"), em(onde)),
        c = T("Quem estava por perto pôs a pessoa na sombra e chamou a ambulância. Ela já está bem. Os médicos lembram: água antes da sede e boné depois das dez.", "Bystanders moved the person into the shade and called an ambulance. They're doing fine. Doctors' advice: water before you're thirsty and a hat after ten.") })
end)

-- ------------------------------------------------------------------ festas, rua, trabalho, dinheiro
local FOTO_FESTA = { natal_vespera = "natal", natal = "natal", reveillon = "fogos", ano_novo = "fogos", quatro = "fogos", halloween = "halloween", gracas = "familia", black_friday = "mercado", namorados = "amor", super_bowl = "cidade", memorial = "praia", trabalho = "praia", calle = "protesto", pascoa = "familia", maes = "familia", pais = "familia", primavera = "praia" }
vise.events.on("leonida:festa", function(f: any)
    if type(f) ~= "table" or type(f.chave) ~= "string" or not vale("festa_" .. f.chave, if f.chave == "primavera" then 60 else 1) then return end
    publicar({ k = "festa" .. (agora()) .. f.chave, s = "gente", f = FOTO_FESTA[f.chave] or "cidade", p = 3, b = "Leonida", t = T("Hoje é ", "Today is ") .. (if f.chave == "natal" or f.chave == "ano_novo" or f.chave == "halloween" or f.chave == "memorial" or f.chave == "black_friday" or f.chave == "pascoa" or f.chave == "calle" or f.chave == "quatro" then T(tostring(f.pt), tostring(f.en)) else T(if f.chave == "primavera" then "o primeiro dia das férias de primavera" else string.lower(string.sub(tostring(f.pt), 1, 1)) .. string.sub(tostring(f.pt), 2), tostring(f.en))),
        c = T(tostring(f.corpo_pt), tostring(f.corpo_en)) .. " " .. (if Eco.hoje().liquidacao > 0 then T("Nas lojas: ", "In stores: ") .. Eco.hoje().liquidacao_nome .. "." else T("Ônibus rodam com horário de feriado e o trânsito muda perto da praia.", "Buses run on a holiday schedule and traffic changes near the beach.")) })
end)
vise.events.on("leonida:show", function(o: any)
    if type(o) ~= "table" or o.fase ~= "fim" then return end
    local q, onde = tonumber(ler("leonida.festas").publico) or 0, bairro_de(o.x, o.y)
    publicar({ k = "show" .. (agora()), s = "gente", f = "fogos", p = 3, b = onde, t = string.format(T("Queima de fogos lota a orla %s", "Fireworks pack the waterfront %s"), em(onde)),
        c = T("Teve gente que guardou lugar desde a tarde. O show durou alguns minutos e terminou em aplauso. Quem tem cachorro sofreu: os abrigos pedem para olhar a coleira de quem fugiu de susto.", "Some people saved their spot since the afternoon. The show lasted a few minutes and ended in applause. Dogs had it rough: shelters ask people to check the tags of scared runaways.") .. (if q >= 6 then T(" O trânsito levou uma hora para andar.", " Traffic took an hour to clear.") else "") })
end)
vise.events.on("leonida:virada", function(o: any)
    local a = if type(o) == "table" then tonumber(o.ano) else nil
    if a then publicar({ k = "ano" .. a, s = "gente", f = "fogos", p = 4, b = "Leonida", t = string.format(T("Feliz %d!", "Happy %d!"), a), c = T("Leonida virou o ano com contagem, buzina, navio apitando no porto e fogos em cima da água. Hoje quase tudo abre mais tarde.", "Leonida rang in the new year with a countdown, car horns, ships' whistles in the port and fireworks over the water. Most places open late today.") }) end
end)
local RUA = { briga = { "policia", "policia" }, batidinha = { "transito", "carros" }, pedido = { "gente", "amor" }, protesto = { "cidade", "protesto" }, furto = { "policia", "policia" } }
vise.events.on("leonida:situacao", function(o: any)
    if type(o) ~= "table" or o.fase ~= "comeco" or type(o.pt) ~= "string" then return end
    local r = RUA[o.tipo or ""] or { "cidade", "cidade" }
    local onde = bairro_de(o.x, o.y)
    if not vale("rua_" .. tostring(o.tipo), if o.tipo == "pedido" or o.tipo == "protesto" then 2 else 4) then return end
    publicar({ k = "rua" .. (agora()) .. tostring(o.tipo), s = r[1], f = r[2], p = if o.tipo == "protesto" then 2.2 else 1.7, b = onde, t = T(o.pt, tostring(o.en)),
        c = T(tostring(o.corpo_pt), tostring(o.corpo_en)) .. " " .. string.format(T("Foi %s, por volta das %dh.", "It happened %s, around %d:00."), em(onde), floor(select(2, agora()))) })
end)
vise.events.on("leonida:trabalho", function(o: any)
    if type(o) ~= "table" or o.fase ~= "fim" then return end
    local onde = bairro_de(o.x, o.y)
    if o.tipo == "obra na pista" and vale("obra", 4) then
        publicar({ k = "obra" .. (agora()), s = "transito", f = "obra", p = 1.5, b = onde, t = string.format(T("Asfalto novo: obra libera a pista %s", "Fresh asphalt: lane reopens %s"), em(onde)),
            c = T("A faixa ficou fechada enquanto a equipe tapava os buracos. O trânsito já voltou ao normal.", "The lane was closed while crews patched potholes. Traffic is back to normal.") })
    elseif o.tipo == "carro do sorvete" and (tonumber(B.E.temp) or 0) > 27 and vale("sorvete", 20) then
        publicar({ k = "sorv" .. (agora()), s = "gente", f = "sorvete", p = 1.1, b = onde, t = string.format(T("Carro do sorvete faz fila %s", "Ice cream truck draws a line %s"), em(onde)),
            c = T("Com esse calor, a musiquinha mal começou e já tinha gente na calçada. O campeão de vendas é o de chocolate, a seis dólares.", "In this heat, the jingle had barely started and people were already on the sidewalk. The bestseller is chocolate, at six dollars.") })
    end
end)
local FOTO_ECO = { gasolina = "posto", ovos = "mercado", laranja = "frio", emprego = "trabalho", aluguel = "casa", turismo = "turismo", pesca = "pesca", cana = "fogo", salario = "trabalho", falta = "mercado", seguro = "casa", bolsa = "grafico" }
local function dinheiro(t: any, n: number, h: number)
    publicar({ k = "eco" .. n .. tostring(t.chave), s = "dinheiro", f = FOTO_ECO[t.chave or ""] or "grafico", p = if (t.peso or 1) >= 5 then 4.6 else (t.peso or 1) + 0.2, b = "Leonida", n = n, h = h, t = tostring(t.titulo), c = tostring(t.texto) })
end
vise.events.on("leonida:economia", function(t: any)
    if type(t) == "table" then local n, h = agora(); dinheiro(t, n, min(h, 7)) end
end)

-- ------------------------------------------------------------------ voce virou noticia
local caca: any = nil
local function perseguicao()
    if not CFG.perseguicao or B.E.missao == true then caca = nil; return end
    local w = eu.procurado or 0
    if w >= 2 then
        if not caca then caca = { em = B.agora, x = eu.x, y = eu.y, pior = w, tiros = false, carro = false, km = 0, ux = eu.x, uy = eu.y } end
        caca.pior, caca.visto = max(caca.pior, w), B.agora
        if B.agora - eu.tiro < 1 then caca.tiros = true end
        if eu.carro then caca.carro = true end
        if not caca.fim then
            local _, morto = B.nat("PED::IS_PED_DEAD_OR_DYING", "h,b->b", eu.jog, true)
            local _, preso = B.nat("PLAYER::IS_PLAYER_BEING_ARRESTED", "h,b->b", eu.jog, true)
            caca.fim = if morto == true then "baleado" elseif preso == true then "preso" else nil
            if caca.fim then caca.fx, caca.fy = eu.x, eu.y end
        end
        local d = dist(eu.x, eu.y, caca.ux, caca.uy)
        if d > 60 and d < 900 then caca.km += d / 1000; caca.ux, caca.uy = eu.x, eu.y elseif d >= 900 then caca.ux, caca.uy = eu.x, eu.y end
    elseif caca and B.agora - (caca.visto or 0) > 6 then
        local c = caca
        caca = nil
        local seg = (c.visto or B.agora) - c.em
        if seg < 40 or (c.pior < 3 and not vale("fuga_leve", 2)) then return end
        local de, ate = bairro_de(c.x, c.y), bairro_de(c.fx or eu.x, c.fy or eu.y)
        local minutos = max(1, floor(seg / 60 + 0.5))
        publicar({ k = "fuga" .. (agora()) .. "_" .. floor(select(2, agora()) * 10), s = "policia", f = "policia", p = min(4.4, 1.6 + c.pior * 0.6), b = de,
            t = if c.fim == "preso" then string.format(T("Polícia prende suspeito depois de perseguição %s", "Police arrest suspect after chase %s"), em(de)) elseif c.fim then string.format(T("Suspeito é baleado em perseguição %s", "Suspect shot during police chase %s"), em(de))
                elseif c.carro then string.format(T("Suspeito escapa de perseguição %s", "Suspect slips away from chase %s"), em(de)) else string.format(T("Suspeito some a pé depois de cerco %s", "Suspect vanishes on foot after manhunt %s"), em(de)),
            c = string.format(T("A busca durou %d min", "The search lasted %d min"), minutos) .. (if c.km >= 1.5 then string.format(T(" e passou por %s km de ruas", " and covered %s km of streets"), num(c.km, 1)) else "")
                .. (if ate ~= de then string.format(T(", terminando %s. ", ", ending %s. "), em(ate)) else ". ") .. (if c.tiros then T("Houve tiros, e moradores se jogaram no chão. ", "Shots were fired and residents hit the ground. ") else "")
                .. (if c.pior >= 4 then T("Até o helicóptero entrou na caçada. ", "Even the helicopter joined the hunt. ") else "") 
                .. (if c.fim == "preso" then T("Ele foi levado para a delegacia e deve pagar fiança.", "The suspect was taken in and is expected to post bail.") elseif c.fim then T("Ele foi levado para o hospital, sob escolta.", "The suspect was taken to the hospital under guard.") else T("A polícia pede vídeos de quem estava por perto.", "Police are asking anyone nearby for video.")) })
    end
end
local function loteria() -- quarta e sabado, as onze da noite
    local n, h = agora()
    local s = tonumber(B.E.semana) or 0
    if not CFG.loteria or h < 23 or (s ~= 3 and s ~= 6) or feito.loteria == n then return end
    feito.loteria = n
    local premio = (conta.premio or 3) + rand(1, 3)
    local ganhou = rand() < 0.13
    conta.premio = if ganhou then 2 else min(premio, 90)
    local usados, l = {}, {}
    while #l < 6 do local k = rand(1, 53); if not usados[k] then usados[k] = true; table.insert(l, k) end end
    table.sort(l)
    publicar({ k = "loto" .. n, s = "dinheiro", f = "grafico", p = if ganhou then 2 else 1.1, b = "Leonida", t = if ganhou then string.format(T("Bilhete único leva $%d milhões na loteria", "Single ticket wins $%d million jackpot"), premio) else string.format(T("Loteria acumula e vai a $%d milhões", "Lottery jackpot rolls to $%d million"), premio + 1),
        c = T("Os números de hoje: ", "Tonight's numbers: ") .. table.concat(l, ", ") .. ". " .. (if ganhou then string.format(T("O bilhete saiu de uma loja de conveniência %s. O dono ainda não apareceu e tem 180 dias para isso.", "The ticket was sold at a convenience store %s. The winner has yet to come forward and has 180 days to do so."), em(bairro_de(eu.x, eu.y)))
            else T("Ninguém acertou os seis. O próximo sorteio é ", "No one matched all six. The next drawing is ") .. (if s == 3 then T("sábado", "Saturday") else T("quarta", "Wednesday")) .. ".") })
end

-- ------------------------------------------------------------------ dia parado: materia de servico, sempre com os numeros de verdade
local SERVICO: { any } = {
    { "custo", "dinheiro", "casa", function(e: any): any return T("Quanto custa morar em Leonida", "What it costs to live in Leonida"),
        string.format(T("Um quarto alugado sai por %s ao mês em média, o seguro da casa por %s ao ano e o galão de gasolina por %s. O salário mínimo é de %s a hora: só o aluguel leva %d horas de trabalho.", "A one-bedroom rents for %s a month on average, home insurance runs %s a year and a gallon of gas is %s. Minimum wage is %s an hour: rent alone takes %d hours of work."),
            Eco.usd(e.aluguel, 0), Eco.usd(e.seguro, 0), Eco.usd(e.gasolina), Eco.usd(e.salario), floor(e.aluguel / e.salario + 0.5)) end },
    { "hoteis", "dinheiro", "turismo", function(e: any): any return string.format(T("Hotéis com %d%% dos quartos ocupados", "Hotels are %d%% full"), clamp(floor(38 + e.turismo * 58 + 0.5), 30, 97)),
        string.format(T("A diária média está em %s. Quem quer pagar menos vem em setembro; quem quer sol sem chuva vem entre dezembro e abril.", "The average night costs %s. For lower rates, come in September; for dry, sunny days, come between December and April."), Eco.usd(e.hotel, 0)) end },
    { "vagas", "dinheiro", "trabalho", function(e: any): any return if e.desemprego < 3.6 then T("Sobra vaga em cozinha, hotel e obra", "Kitchens, hotels and builders can't find workers") else T("Procurar emprego está levando mais tempo", "Job hunts are taking longer"),
        string.format(T("O desemprego está em %s. O começo é de %s a hora, e quem trabalha de madrugada recebe um pouco mais. Cartazes de contratação apareceram nas vitrines do centro.", "Unemployment stands at %s. Starting pay is %s an hour, a bit more for overnight shifts. Hiring signs are up in downtown windows."), Eco.pct(e.desemprego / 100), Eco.usd(e.salario)) end },
    { "pesca", "natureza", "pesca", function(e: any): any return T("O que dá para pescar agora", "What's biting right now"),
        e.caranguejo .. T(". No mar, a melhor hora é a virada da maré, perto do nascer e do pôr do sol. Peixe pequeno volta para a água: a régua do fiscal não perdoa.", ". At sea, the best time is the turn of the tide, near sunrise and sunset. Small fish go back in the water: wardens carry a ruler.") end },
    { "eletrico", "dinheiro", "posto", function(e: any): any return T("Encher o tanque ou a bateria?", "Fill the tank or the battery?"),
        string.format(T("Com o galão a %s, rodar 100 km de sedã custa uns %s. No elétrico, a %s o kWh, sai por %s. A conta muda na praia, onde o carregador rápido cobra mais.", "With gas at %s a gallon, 60 miles in a sedan cost about %s. In an electric car, at %s per kWh, it's %s. Fast chargers by the beach charge more."),
            Eco.usd(e.gasolina), Eco.usd(e.gasolina * 100 / 3.785 / 12.2), Eco.usd(e.recarga), Eco.usd(e.recarga * 17)) end },
    { "mercado", "dinheiro", "mercado", function(e: any): any
        local sobe, desce = e.mercado[1], e.mercado[1]
        for _, i in ipairs(e.mercado) do if i.var > sobe.var then sobe = i end; if i.var < desce.var then desce = i end end
        return T("O que subiu e o que caiu no mercado", "What went up and down at the store"),
            string.format(T("Em um mês, o que mais subiu foi %s: %s a mais, agora %s. O que mais caiu foi %s: %s a menos, agora %s.", "Over a month, the biggest jump was %s: up %s, now %s. The biggest drop was %s: down %s, now %s."), string.lower(sobe.nome), Eco.pct(max(0, sobe.var)), Eco.usd(sobe.preco), string.lower(desce.nome), Eco.pct(abs(min(0, desce.var))), Eco.usd(desce.preco)) end },
    { "praia", "natureza", "praia", function(_e: any): any return T("Corrente de retorno: como sair dela", "Rip currents: how to get out"),
        T("Se o mar puxar, não nade contra. Boie, levante o braço e nade de lado, paralelo à areia, até a água soltar. A maioria dos afogamentos na praia acontece com bandeira amarela, quando ninguém leva a sério.", "If the sea pulls you out, don't fight it. Float, raise an arm and swim sideways, parallel to the sand, until it lets go. Most beach drownings happen under a yellow flag, when nobody takes it seriously.") end },
    { "direcao", "transito", "carros", function(_e: any): any return T("Primeira chuva deixa a pista um sabão", "First rain turns roads to soap"),
        T("O óleo acumulado no asfalto sobe com a água e o carro demora bem mais para parar. Nos primeiros dez minutos, solte o acelerador e dobre a distância do carro da frente.", "Oil built up on the asphalt rises with the water and cars take much longer to stop. For the first ten minutes, ease off the gas and double your following distance.") end },
    { "calcada", "gente", "cidade", function(_e: any): any return T("Vizinhos voltam a pôr cadeira na calçada", "Neighbors bring back chairs on the sidewalk"),
        T("No fim da tarde, quando o calor alivia, a conversa vai até a noite. Tem dominó, café coado e quem saiba de tudo o que aconteceu na rua antes deste jornal.", "Late in the day, when the heat eases, the talk goes on into the night. There's dominoes, strong coffee and people who know all the street news before this paper does.") end },
}
local function servico(n: number, h: number, peso: number): boolean
    local e = Eco.hoje()
    local op = {}
    for _, s in ipairs(SERVICO) do if n - (feito["srv_" .. s[1]] or -1e6) > 24 then table.insert(op, s) end end
    if #op == 0 then return false end
    local s = um(op)
    local titulo, texto = s[4](e)
    feito["srv_" .. s[1]] = n
    publicar({ k = "srv" .. n .. s[1], s = s[2], f = s[3], p = peso, b = "Leonida", n = n, h = h, t = titulo, c = texto })
    return true
end
local function dia_parado() -- jornal magro: sai uma materia de servico as dez
    local n, h = agora()
    if h < 10 or h > 21 or feito.servico == n then return end
    feito.servico = n
    local frescas = 0
    for _, v in ipairs(lista) do if idade(v) < 40 then frescas += 1 end end
    if frescas < 5 then servico(n, 10, 1.5) end
end

-- ------------------------------------------------------------------ na primeira vez o jornal ja tem historia
local function primeira_edicao()
    local n, h = agora()
    for k = 1, 5 do servico(if k <= 2 and h > 8 then n else n - (k // 2), if k <= 2 and h > 8 then 8 - k else 7 + k * 2, 1.9 - k * 0.1) end
    for k = 12, 1, -1 do
        local l = Eco.noticias(n - k)
        for i = 1, min(#l, 1) do
            local t = l[i]
            if t.peso >= 2 or k <= 3 then dinheiro(t, n - k, 7) end
        end
    end
    novas = 0
end

-- ------------------------------------------------------------------ para o aplicativo
local SECAO: any = { tempo = { "TEMPO", "WEATHER" }, cidade = { "CIDADE", "CITY" }, dinheiro = { "DINHEIRO", "MONEY" }, policia = { "POLÍCIA", "CRIME" }, gente = { "GENTE", "PEOPLE" }, natureza = { "NATUREZA", "NATURE" }, transito = { "TRÂNSITO", "TRAFFIC" }, urgente = { "URGENTE", "BREAKING" } }
local function quando(v: any): string
    local i = idade(v)
    local n = (agora())
    if i < 0.6 then return T("agora", "just now") end
    if i < 1.5 then return T("há 1 hora", "1 hour ago") end
    if v.n == n or i < 11 then return string.format(T("há %d horas", "%d hours ago"), floor(i + 0.5)) end
    if n - v.n == 1 then return T("ontem", "yesterday") end
    return string.format(T("há %d dias", "%d days ago"), n - v.n)
end
local MESES = { { "JAN", "JAN" }, { "FEV", "FEB" }, { "MAR", "MAR" }, { "ABR", "APR" }, { "MAI", "MAY" }, { "JUN", "JUN" }, { "JUL", "JUL" }, { "AGO", "AUG" }, { "SET", "SEP" }, { "OUT", "OCT" }, { "NOV", "NOV" }, { "DEZ", "DEC" } }
local TEXTO_FESTA: any = { natal_vespera = { "Lojas fecham cedo", "Stores close early" }, natal = { "Feriado; praia à tarde", "Holiday; beach in the afternoon" }, reveillon = { "Contagem e fogos à meia-noite", "Fireworks at midnight" }, ano_novo = { "Feriado; tudo abre tarde", "Holiday; late openings" },
    quatro = { "Fogos às 21h em cima da água", "Fireworks at 9 PM over the water" }, halloween = { "Festa nos bares à noite", "Bar parties at night" }, gracas = { "Rua vazia depois do almoço", "Quiet streets after lunch" }, black_friday = { "Lojas cheias, até 40% menos", "Packed stores, up to 40% off" },
    namorados = { "Restaurantes cheios", "Packed restaurants" }, super_bowl = { "Todo mundo na TV às 18h30", "Everyone's watching at 6:30 PM" }, memorial = { "Feriado; praia lotada", "Holiday; packed beaches" }, trabalho = { "Feriado; fim do verão", "Holiday; end of summer" },
    calle = { "Rua fechada em Little Cuba", "Streets closed in Little Cuba" }, pascoa = { "Igreja e parque com a família", "Church and park with family" }, maes = { "Almoço fora: reserve mesa", "Brunch day: book a table" }, pais = { "Pescaria e churrasco", "Fishing and barbecue" }, primavera = { "Estudantes na praia", "Students on the beach" } }
local function agenda(): { any }
    local n = (agora())
    local l = {}
    local function por(dias: number, titulo: string, texto: string, foto: string, m: number?, d: number?)
        if dias < 0 then return end
        local mm, dd = m, d
        if not mm then mm, dd = Eco.data(n + dias) end
        table.insert(l, { dias = dias, dia = dd, mes = MESES[mm :: number][if B.E.en == true then 2 else 1], titulo = titulo, texto = texto, foto = foto,
            falta = if dias == 0 then T("hoje", "today") elseif dias == 1 then T("amanhã", "tomorrow") else string.format(T("em %d dias", "in %d days"), dias) })
    end
    for _, p in ipairs(ler("leonida.festas").proximas or {}) do local t = TEXTO_FESTA[p.chave]; por(p.dias, T(p.pt, p.en), if t then T(t[1], t[2]) else "", FOTO_FESTA[p.chave] or "cidade", p.mes, p.dia) end
    por(Eco.dias_para_pagamento(n), T("Dia de pagamento", "Payday"), T("Mercados e bares mais cheios", "Busier stores and bars"), "mercado")
    local alvo = { { 6, 1, "Temporada de furacões", "Hurricane season starts", "Começa e vai até 30 de novembro", "Runs through November 30", "furacao" }, { 11, 30, "Fim dos furacões do ano", "Hurricane season ends", "Volta em 1º de junho", "Back on June 1", "praia" }, { 10, 15, "Abre a pesca do caranguejo", "Stone crab season opens", "Até 1º de maio", "Until May 1", "pesca" }, { 8, 6, "Abre a pesca da lagosta", "Lobster season opens", "Até 31 de março", "Until March 31", "pesca" }, { 12, 2, "Alta temporada de turistas", "Tourist high season", "Hotéis mais caros até abril", "Pricier hotels until April", "turismo" } }
    local perto: any, dp = nil, 1e9
    for k = 0, 300 do
        local m, d = Eco.data(n + k)
        for _, a in ipairs(alvo) do if a[1] == m and a[2] == d and k < dp then perto, dp = a, k end end
        if perto then break end
    end
    if perto then por(dp, T(perto[3], perto[4]), T(perto[5], perto[6]), perto[7], perto[1], perto[2]) end
    local cheia = dados and dados.lua and tonumber(string.match(tostring(dados.lua.cheia), "%d+"))
    if cheia and cheia > 0 then por(cheia, T("Lua cheia", "Full moon"), T("Maré mais alta que o normal", "Higher tides than usual"), "lua") end
    local f = tonumber(B.E.falta_furacao) or 999
    if f < 200 and f > 0 then por(floor(f / 24 + 0.5), T("Chegada do furacão", "Hurricane arrival"), T("Prepare água, comida e combustível", "Get water, food and fuel ready"), "furacao") end
    table.sort(l, function(a: any, b: any) return a.dias < b.dias end)
    while #l > 6 do table.remove(l) end
    return l
end
local pronto: any = nil
local pronto_em, pronto_v = -1e9, -1
local lendo_ate = 0.0
local function para_o_app(): any
    lendo_ate = B.agora + 6
    if pronto and pronto_v == versao and B.agora - pronto_em < 5 then
        pronto.hora = tonumber(B.E.hf) or 12
        return pronto
    end
    pronto_em, pronto_v = B.agora, versao
    if dados == nil then dados = ler("leonida.tempo") end
    local ordem = table.clone(lista)
    local valor = {}
    for _, v in ipairs(ordem) do valor[v] = nota(v) end
    table.sort(ordem, function(a: any, b: any) return if valor[a] == valor[b] then a.t < b.t else valor[a] > valor[b] end)
    -- duas da mesma foto seguidas cansam: a segunda desce
    for i = 2, #ordem - 1 do if ordem[i].f == ordem[i - 1].f and ordem[i + 1].f ~= ordem[i].f and valor[ordem[i]] - valor[ordem[i + 1]] < 1.2 then ordem[i], ordem[i + 1] = ordem[i + 1], ordem[i] end end
    local l = {}
    for i = 1, min(#ordem, 13) do
        local v = ordem[i]
        l[i] = { k = v.k, titulo = B.texto(v.t), texto = B.texto(v.c), secao = T(SECAO[v.s][1], SECAO[v.s][2]), cor = v.s, foto = v.f, lugar = B.nome(v.b), quando = quando(v), nova = v.u ~= true and idade(v) < 30, peso = v.p }
    end
    local e = ler("leonida.economia")
    if not e.gasolina then e = Eco.hoje() end
    local tempo = dados or {}
    pronto = { en = B.E.en == true, hora = tonumber(B.E.hf) or 12, noite = B.E.noite == true, data = tostring(tempo.data or ""), graus = tostring(tempo.t or floor((tonumber(B.E.temp) or 25) + 0.5)) .. "°", cod = tempo.cod or "sol", lista = l, agenda = agenda(), novas = novas,
        eco = { gas = Eco.usd(e.gasolina), gas_var = e.gasolina_var, gas_mes = e.gasolina_mes, hist = e.hist_gas, recarga = Eco.usd(e.recarga), mercado = (function()
                local m = {}
                for i = 1, min(#e.mercado, 7) do local x = e.mercado[i]; m[i] = { nome = x.nome, preco = Eco.usd(x.preco), var = x.var, falta = x.falta } end
                return m
            end)(), falta = e.falta, bolsa = (function()
                local b = {}
                for i, x in ipairs(e.bolsa.lista) do b[i] = { nome = x.nome, preco = Eco.usd(x.preco), var = x.var } end
                return b
            end)(), indice = num(e.bolsa.indice), indice_var = e.bolsa.var, aberta = e.bolsa.aberta, desemprego = Eco.pct((e.desemprego or 0) / 100), desemprego_var = (e.desemprego or 0) - (e.desemprego_antes or 0), salario = Eco.usd(e.salario), aluguel = Eco.usd(e.aluguel, 0), aluguel_var = e.aluguel_var, hotel = Eco.usd(e.hotel, 0), seguro = Eco.usd(e.seguro, 0),
            inflacao = Eco.pct((e.inflacao or 0) / 100), turismo = floor((e.turismo or 0) * 100 + 0.5), pagamento = e.falta_pagamento, liquidacao = e.liquidacao_nome or "", pesca = e.caranguejo or "" } }
    return pronto
end
pcall(vise.exports.provide, "leonida.noticias", function(acao: any, chave: any): any
    if acao == "novas" then return { novas = novas } end
    if acao == "vistas" then novas = 0; return { novas = 0 } end
    if acao == "ler" then -- abriu a materia
        for _, v in ipairs(lista) do if v.k == chave and not v.u then v.u = true; versao += 1; mudou_em = B.agora end end
        return { ok = true }
    end
    if not lido_do_disco then return { lista = {}, agenda = {} } end
    local ok, r = pcall(para_o_app)
    if not ok then log("app: " .. tostring(r)); return { lista = {}, agenda = {} } end
    return r
end)

-- ------------------------------------------------------------------ relogio da redacao
local prox_leitura, prox_caca = 0.0, 0.0
local function redacao()
    if B.agora < prox_leitura or B.E.num == nil then return end
    prox_leitura = B.agora + (if B.agora < lendo_ate then 6 else 14)
    dados = ler("leonida.tempo")
    local f = ler("leonida.festas")
    Eco.ler(B.E, f.chave or "", f.folga == true)
    if not lido_do_disco then
        carregar()
        if #lista < 4 then primeira_edicao() end
        if conta.calor_ano and conta.calor_max then ano_max = { conta.calor_ano, conta.calor_max } end
    end
    if dados.alertas then
        B.parte("alertas", sobre_alertas)
        B.parte("boletim", boletim)
        B.parte("epoca", da_epoca)
        B.parte("pacifico", do_pacifico)
    end
    B.parte("loteria", loteria)
    B.parte("servico", dia_parado)
    if ano_max then conta.calor_ano, conta.calor_max = ano_max[1], ano_max[2] end
    arrumar()
    if mudou_em > 0 and B.agora - mudou_em > 8 then salvar() end
end
vise.on_tick(function()
    if not B.quadro() then return end
    B.parte("redacao", redacao)
    if B.agora >= prox_caca then prox_caca = B.agora + 0.5; B.parte("perseguicao", perseguicao) end
end)
vise.on_unload(function()
    if lido_do_disco and mudou_em > 0 then salvar() end
    pcall(vise.exports.revoke, "leonida.noticias")
    B.encerrar()
end)
pcall(function()
    (vise :: any).__bancada.noticias = { B = B, CFG = CFG, Eco = Eco, lista = function() return lista end, feito = feito, conta = conta, publicar = publicar, app = para_o_app, agenda = agenda, bairro = bairro_de, em = em, ja = function() prox_leitura = 0 end, novas = function() return novas end }
end)
log("redacao aberta")
