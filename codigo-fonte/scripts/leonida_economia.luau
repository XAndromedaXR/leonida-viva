-- Leonida Viva: a economia do estado (24/12/2026).
--  * Todo dia tem preço de gasolina, de mercado, de hotel e de aluguel, emprego, turistas e bolsa (leonida_contas).
--    Sobe e desce por motivo: anos bons e ruins, alta temporada, dia da semana, feriado, geada, furacao.
--  * Aparece na rua: gente com sacola perto das lojas, mais no dia de pagamento e em liquidacao; corrida ao mercado
--    e gente levando caixas quando vem furacao; loja com prateleira vazia nos dias seguintes.
--  * Os moradores, os trabalhos de rua, as noticias do celular e os postos usam os mesmos numeros ("leonida.economia").
--  * O seu dinheiro nao entra nesta conta: nada aqui cobra, paga ou mexe no save.
local CFG = { sacolas = true, corrida = true, dicas = true }

local B = require("leonida_base")("Economia")
local seguro = require("leonida_seguro")("economia", function() return B.agora end, B.log)
local C = require("leonida_carga")(B, seguro)
local T = B.T
local Eco = require("leonida_contas")(T)
local nat, dist, clamp, log, eu = B.nat, B.dist, B.clamp, B.log, B.eu
local rand, floor, min, max, sin, cos, pi = math.random, math.floor, math.min, math.max, math.sin, math.cos, math.pi

-- ------------------------------------------------------------------ os numeros do dia
do
    local ok, s = pcall(vise.storage.get, "economia")
    if ok and type(s) == "table" and type(s.furacoes) == "table" then
        for _, n in ipairs(s.furacoes) do if type(n) == "number" then table.insert(Eco.furacoes, n) end end
    end
end
local hoje: any = nil
local dia_visto, prox_conta = -1, 0.0
local function ler(nome: string): any
    local ok, r = pcall(vise.exports.call, nome)
    return if ok and type(r) == "table" then r else {}
end
local function contar()
    if B.agora < prox_conta or B.E.num == nil then return end
    prox_conta = B.agora + 4
    local f = ler("leonida.festas")
    Eco.ler(B.E, f.chave or "", f.folga == true)
    local n = Eco.base.num
    if (B.E.furacao or "") == "landfall" and Eco.furacoes[#Eco.furacoes] ~= n and n - (Eco.furacoes[#Eco.furacoes] or -99) > 3 then
        table.insert(Eco.furacoes, n) -- bateu hoje: os preços vao sentir por semanas
        while #Eco.furacoes > 6 do table.remove(Eco.furacoes, 1) end
        pcall(vise.storage.set, "economia", { v = 1, furacoes = Eco.furacoes })
    end
    hoje = Eco.hoje()
    if n ~= dia_visto then
        dia_visto = n
        log(string.format("dia %d: gasolina $%.2f (%+.1f%% na semana), desemprego %.1f%%, turismo %.0f%%, lojas %.2f, pagamento em %d dia(s)%s", n, hoje.gasolina, hoje.gasolina_var * 100, hoje.desemprego,
            hoje.turismo * 100, hoje.compras, hoje.falta_pagamento, if hoje.falta > 0 then string.format(", prateleiras %.0f%% vazias", hoje.falta * 100) else ""))
        for _, t in ipairs(Eco.noticias(n)) do pcall(vise.events.emit, "leonida:economia", { chave = t.chave, titulo = t.titulo, texto = t.texto, peso = t.peso }) end
    end
end

-- ------------------------------------------------------------------ gente com sacola perto das lojas
local LOJAS = { "mercado", "bebidas", "posto", "cafe", "comida" }
local COMERCIO = { ["Ocean Beach"] = true, ["Washington Beach"] = true, ["Centro"] = true, ["Distrito Decor"] = true, ["Bayside"] = true, ["Little Cuba"] = true, ["Transversal"] = true, ["Peacock Bay"] = true }
local SACOLAS = { "prop_am_shopping_bag_02a", "prop_am_shopping_bag_03a", "prop_am_shopping_bag_04a", "prop_am_shopping_bag_05a", "prop_am_paper_bag_01a", "prop_am_con_bag_player_shopping_01a", "prop_am_con_bag_player_store_01a", "prop_am_con_bag_player_grocery_01a" }
local n_sacolas, prox_sacola, vez = 0, 0.0, 0
local tentadas: { [any]: number } = {}
local caidas: { any } = {} -- sacolas largadas no susto
local function rua_de_loja(): boolean
    if COMERCIO[B.E.bairro or ""] then return true end
    for _, t in ipairs(LOJAS) do if B.perto_de(t, eu.x, eu.y, 90) then return true end end
    return false
end
local function quantas(): number
    local h = tonumber(B.E.hf) or 12
    if not hoje or h < 9 or h > 22 or (B.E.chuva or 0) > 0.5 or B.E.missao == true then return 0 end
    return floor(clamp(hoje.compras * 1.7 - 0.2, 0, 4) + 0.5)
end
local function cuidar_sacolas()
    if not CFG.sacolas or B.agora < prox_sacola then return end
    prox_sacola = B.agora + 2.5
    for h, t in pairs(tentadas) do if B.agora - t > 90 then tentadas[h] = nil end end
    for i = #caidas, 1, -1 do
        local x, y, z = B.onde(caidas[i].o)
        if not x or (B.agora > caidas[i].ate and (dist(x, y, eu.x, eu.y) > 60 or not B.a_vista(x, y, z, 0.6))) then
            if x then B.apagar(caidas[i].o) end
            table.remove(caidas, i)
        end
    end
    if n_sacolas >= quantas() or B.criando() > 0 or not seguro.pode("objetos") or not rua_de_loja() then return end
    local l = B.listar("gente", eu.x, eu.y, eu.z, 55, 30)
    local olhados = 0
    for k = 1, #l do
        local h = l[(vez + k) % #l + 1]
        if not tentadas[h] and not C.sacolas[h] and not B.meus[h] and h ~= eu.jog then
            olhados += 1
            if olhados > 7 then vez += 7; return end -- um pouco por vez, para nao pesar
            local x, y, z = B.onde(h)
            local v = if x and dist(x, y, eu.x, eu.y) > 9 then B.vel(h) else 0
            if x and v > 0.5 and v < 2.2 and not B.a_vista(x, y, z, 1.5) and B.comum(h) then -- ninguem ve a sacola aparecer
                tentadas[h] = B.agora
                n_sacolas += 1
                B.objeto(SACOLAS[rand(1, #SACOLAS)], x, y, z - 0.6, function(o)
                    if not o then n_sacolas -= 1; return end
                    local x2, y2, z2 = B.onde(h)
                    if not x2 or not B.comum(h) or B.a_vista(x2, y2, z2, 0.8) then n_sacolas -= 1; tentadas[h] = B.agora - 80; B.apagar(o); return end
                    C.sacola(h, o, function(caiu)
                        n_sacolas -= 1
                        if caiu then table.insert(caidas, { o = o, ate = B.agora + 35 }) elseif B.existe(o) then B.apagar(o) end
                    end)
                end)
                return
            end
        end
    end
    vez = 0
end

-- ------------------------------------------------------------------ corrida as lojas: gente saindo com caixa nos braços
local levando: { any } = {}
local prox_levar = 0.0
local function corrida(): number -- 0 = nao; 1 = todo mundo correndo para comprar
    if not hoje then return 0 end
    if hoje.falta > 0.15 and (B.E.falta_furacao or 999) < 110 and (B.E.furacao or "") == "" then return hoje.falta end
    return if hoje.liquidacao >= 0.3 then hoje.liquidacao else 0
end
local function levar()
    if not CFG.corrida or B.agora < prox_levar then return end
    prox_levar = B.agora + 6
    local v, h = corrida(), tonumber(B.E.hf) or 12
    if v <= 0 or h < 7 or h > 22 or #levando >= 2 or not C.pode() or not seguro.pode("pessoas") or B.criando() > 0 or B.E.missao == true or B.agora - eu.tiro < 60 or (eu.v or 0) > 12 then return end
    local loja = nil
    for _, t in ipairs({ "mercado", "bebidas", "posto" }) do loja = B.perto_de(t, eu.x, eu.y, 95); if loja and dist(loja.x, loja.y, eu.x, eu.y) > 14 then break end; loja = nil end
    if not loja then return end
    local x, y, z = B.calcada(loja.x, loja.y, eu.z, 26)
    if not x or B.a_vista(x, y, z, 2) then return end
    local a = B.rumo(x, y, eu.x, eu.y) + (rand() - 0.5) * 1.2
    local w: any = { fase = "nascendo", x = x, y = y, z = z, r = a, em = B.agora }
    table.insert(levando, w)
    C.preparar("caixa")
    B.pessoa(({ "a_m_x_aa_genpop_casual_mixed_mid_00", "a_f_x_aa_genpop_casual_mixed_mid_00", "a_m_x_aa_genpopcuban_casual_mixed_mid_00", "a_f_x_aa_genpopbasic_mixed_mixed_low_00", "a_m_x_aa_genpoptowners_casual_mixed_low_00" })[rand(1, 5)], x, y, z + 0.4, a, function(p)
        if w.fora then if p then B.apagar(p) end; return end -- ja tinha desistido desta pessoa
        if not p then w.fim = true; return end
        w.h = p
        B.objeto(if v > 0.3 and hoje.falta > 0.15 then "prop_am_box_cardboard_sahara_02a_carry" else "prop_am_box_cardboard_sahara_01a", x - sin(a) * 0.6, y + cos(a) * 0.6, z + 0.02, function(o)
            if w.fora then if o then B.apagar(o) end; return end
            if not o then w.fim = true; return end
            w.o, w.fase, w.em = o, "pegando", B.agora
            C.pegar(p, "caixa", o, false, function(certo)
                if not certo or w.fora then w.fim = true; return end
                w.fase, w.em = "andando", B.agora
                local dx, dy, dz = B.calcada(eu.x + (rand() - 0.5) * 30, eu.y + (rand() - 0.5) * 30, eu.z, 30)
                w.dx, w.dy, w.dz = dx or eu.x, if dx then dy else eu.y, if dx then dz else eu.z
                B.ir(p, w.dx, w.dy, w.dz, 1)
            end)
        end)
    end)
end
local function cuidar_levando()
    for i = #levando, 1, -1 do
        local w = levando[i]
        local x, y, z = nil, 0, 0
        if w.h then x, y, z = B.onde(w.h) end
        local sumiu = w.h ~= nil and (x == nil or not B.existe(w.h))
        local susto = w.h ~= nil and not sumiu and (B.sim("PED::IS_PED_FLEEING", w.h) or B.agora - eu.tiro < 1.5)
        if w.fim or sumiu or susto or B.agora - w.em > 130 then
            table.remove(levando, i)
            w.fora = true
            if w.h then C.largar(w.h) end
            if w.o then B.sumir(w.o) end
            if w.h and not sumiu then if susto or B.a_vista(x or 0, y, z, 1) then B.passear(w.h); B.soltar(w.h) else B.apagar(w.h) end end
        elseif w.fase == "andando" and x then
            local d = dist(x, y, eu.x, eu.y)
            if d < 6 and not w.falou then
                w.falou = true
                local par = if hoje.falta > 0.15 then ({ { "Peguei a última água. Corre!", "Got the last water. Hurry!" }, { "O mercado tá uma loucura.", "The store is a madhouse." }, { "Pilha não tem mais, desiste.", "No batteries left, forget it." } })[rand(1, 3)]
                    else ({ { "Metade do preço! Aproveita!", "Half price! Go get some!" }, { "Peguei a última TV da loja.", "Got the last TV in the store." } })[rand(1, 2)]
                pcall(vise.subtitle.show, T(par[1], par[2]), 3200)
            end
            if not w.ultima and (dist(x, y, w.dx, w.dy) < 2 or B.agora - w.em > 55) then -- chegou perto de voce: segue para longe
                w.ultima = true
                w.em = B.agora
                local a = B.rumo(w.x, w.y, x, y)
                local nx, ny, nz = B.calcada(x - sin(a) * 70, y + cos(a) * 70, z, 45)
                B.ir(w.h, nx or x - sin(a) * 60, if nx then ny else y + cos(a) * 60, if nx then nz else z, 1)
            elseif w.ultima and d > 35 and not B.a_vista(x, y, z, 1.5) then w.em = -1e9 end
        end
    end
end

-- ------------------------------------------------------------------ na porta da loja
local function dicas()
    if not CFG.dicas or not hoje or not eu.pe or (tonumber(B.E.loja) or 1e9) > 14 then return end
    local tipo = B.E.loja_tipo or ""
    if tipo ~= "mercado" and tipo ~= "posto" and tipo ~= "bebidas" then return end
    if hoje.falta > 0.3 then
        local l = {}
        for _, i in ipairs(hoje.mercado) do if i.falta then table.insert(l, string.lower((string.gsub(i.nome, "%s*%(.*", "")))) end end
        B.dica("falta" .. dia_visto, T("Prateleiras quase vazias", "Shelves almost empty"), T("Hoje falta: ", "Out of stock: ") .. (if #l > 0 then (string.gsub(table.concat(l, ", "), "Á", "á")) else T("quase tudo", "nearly everything")) .. ".", 1e9, 7)
    elseif hoje.liquidacao > 0.1 then B.dica("liquidacao" .. dia_visto, T("Liquidação", "Sale"), hoje.liquidacao_nome .. ".", 1e9, 6) end
end

local prox_dica = 0.0
vise.on_tick(function()
    if not B.quadro() then return end
    seguro.passo()
    B.parte("contas", contar)
    B.parte("carga", C.cuidar)
    B.parte("sacolas", cuidar_sacolas)
    if #levando > 0 then B.parte("levando", cuidar_levando) end
    B.parte("levar", levar)
    if B.agora >= prox_dica then prox_dica = B.agora + 1; B.parte("dicas", dicas) end
end)
pcall(vise.exports.provide, "leonida.economia", function(): any
    if not hoje then return {} end
    hoje.bolsa = Eco.bolsa(hoje.num, tonumber(B.E.hf) or 12)
    return hoje
end)
pcall(vise.exports.provide, "leonida.posto", function(nome: any): any return if hoje then Eco.posto(hoje.num, tostring(nome or "")) else nil end) -- preço deste posto hoje
vise.on_unload(function()
    pcall(vise.exports.revoke, "leonida.economia")
    pcall(vise.exports.revoke, "leonida.posto")
    C.limpar()
    B.encerrar()
    seguro.encerrar()
end)
pcall(function()
    (vise :: any).__bancada.economia = { B = B, C = C, Eco = Eco, CFG = CFG, hoje = function() return hoje end, levando = levando, sacolas = function() return n_sacolas end, contar = function() prox_conta = 0; contar() end }
end)
log("carregado: preços, emprego, turismo e bolsa de cada dia")
