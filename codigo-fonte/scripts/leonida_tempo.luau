-- Leonida Viva: aplicativos "Tempo" (clima) e "Noticias" desenhados na TELA DO CELULAR do jogo (iFruit).
--
-- Os numeros vem do leonida_viva.luau (vise.exports "leonida.tempo"): sao os mesmos do clima que
-- esta acontecendo no jogo, nada aqui e enfeite. As noticias vem do leonida_noticias.luau. Este arquivo so desenha.
--
-- Como a tela do celular e trocada pela nossa (render target no aparelho): tecnica descoberta por
-- vise-trailer (bagelshootingvertigo) e Palmshift (Piixell), usada tambem pelo phone-kit
-- (dazacode, MIT) e pelo Vice Living. Codigo escrito para o Leonida Viva.
--
-- Botoes com o app aberto: esquerda/direita (ou LB/RB) trocam de pagina, B fecha. No Noticias, cima/baixo escolhe e A le;
-- na pagina "Ajustes" do Tempo (a ultima), cima/baixo escolhe e A muda.

local N: any = vise.native
local gui: any = (vise :: any).gameui
local phone: any = gui and gui.phone
if type(phone) ~= "table" or type(phone.app_add) ~= "function" then
    vise.log("[Tempo] este VISE nao tem aplicativos no celular; app desligado")
    return
end
local F: any = require("leonida_app_letras")

local W, H = 690, 1206
local PASTA = "leonida_viva/app/"
local QUADRO = "0x030EFF3E882056A7" -- MISC::GET_FRAME_COUNT (para quando o jogo pausa)
local SPRITE = "0x9F47B86CD5A28148" -- GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV
local SPRITE_SIG = "u64,u32,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->"
local ESPERA_MAO, ACALMA, TRAVA_DEPOIS, PAUSA = 8.0, 0.5, 0.3, 0.25
local CUSTO_TICK = 26000 -- voltas de desenho por tick (o VISE corta em 120 mil)

-- controles do celular e do jogador, tirados do jogo enquanto o app esta aberto
local BLOQUEAR = {
    0x911CB09E, 0x0DC15ADD, 0x6319DB71, 0x4403F97F, 0xB1DA5574, 0x05CA7C52,
    0xAD7FCC5B, 0x1AF81D9E, 0xA65EBAB4, 0x65F9EC5B, 0x82A9B758, 0xDEB34313,
    0x43DBF61F, 0x37933367, 0xC7B5340A, 0x308588E6, 0x22A3B800, 0x156F7119,
    0xD596CFB0, 0x771D6E13, 0x7C0162C0, 0x4CF871D0,
}

local floor, min, max, abs, sqrt, sin, cos, pi = math.floor, math.min, math.max, math.abs, math.sqrt, math.sin, math.cos, math.pi
local writeu32, readu8, bfill, bcopy, readstring = buffer.writeu32, buffer.readu8, buffer.fill, buffer.copy, buffer.readstring
local byte = string.byte

local function log(s: string) vise.log("[Tempo] " .. s) end
local function relogio(): number return vise.time.clock() end
local function valido(e): boolean return type(e) == "string" and N.handle_valid(e) end

-- ============================================================================ letras
local TOK: { [number]: number } = {}
do
    local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    for i = 1, 64 do TOK[byte(B64, i)] = i - 1 end
end
local fontes: { [string]: any } = {}
for _, id in ipairs({ "p", "m", "g" }) do
    fontes[id] = { px = F[id].px, cap = F[id].cap, txt = F[id].letras, pos = 1, g = {} }
end
local letras_prontas = false
-- le as letras aos poucos; true quando acabou
local function preparar_letras(quantas: number): boolean
    if letras_prontas then return true end
    for _, id in ipairs({ "p", "m", "g" }) do
        local f = fontes[id]
        while f.txt do
            local _i, fim, cp, adv, x0, y0, w, h, d =
                string.find(f.txt, "(%d+) (%S+) (%S+) (%S+) (%d+) (%d+) (%S+)", f.pos)
            if fim == nil then
                f.txt = nil
                F[id].letras = nil
                break
            end
            f.g[tonumber(cp) :: number] = { adv = tonumber(adv), x0 = tonumber(x0), y0 = tonumber(y0),
                w = tonumber(w), h = tonumber(h), d = d }
            f.pos = fim + 1
            quantas -= 1
            if quantas <= 0 then return false end
        end
    end
    letras_prontas = true
    return true
end

local cache_cod: { [string]: { number } } = {}
local n_cod = 0
local function codigos(txt: string): { number }
    local c = cache_cod[txt]
    if c then return c end
    local out: { number } = {}
    local i, n = 1, #txt
    while i <= n do
        local b = byte(txt, i)
        if b >= 0xE0 then
            table.insert(out, (b % 16) * 4096 + ((byte(txt, i + 1) or 128) % 64) * 64 + ((byte(txt, i + 2) or 128) % 64))
            i += 3
        elseif b >= 0xC0 then
            table.insert(out, (b % 32) * 64 + ((byte(txt, i + 1) or 128) % 64))
            i += 2
        else
            table.insert(out, b)
            i += 1
        end
    end
    if n_cod > 400 then cache_cod = {}; n_cod = 0 end
    cache_cod[txt] = out
    n_cod += 1
    return out
end
local function largura(txt: string, tam: string): number
    local g, t = fontes[tam].g, 0
    for _, cp in ipairs(codigos(txt)) do
        local l = g[cp] or g[63]
        if l then t += l.adv end
    end
    return t
end
-- quebra o texto em linhas que cabem em 'larg'
local function quebrar(txt: string, tam: string, larg: number): { string }
    local linhas: { string } = {}
    local atual = ""
    for palavra in string.gmatch(txt, "%S+") do
        local tenta = if atual == "" then palavra else atual .. " " .. palavra
        if atual ~= "" and largura(tenta, tam) > larg then
            table.insert(linhas, atual)
            atual = palavra
        else
            atual = tenta
        end
    end
    if atual ~= "" then table.insert(linhas, atual) end
    return linhas
end
-- corta com reticencias
local function caber(txt: string, tam: string, larg: number): string
    if largura(txt, tam) <= larg then return txt end
    local cs = codigos(txt)
    local fim, soma = 0, largura("…", tam)
    local g = fontes[tam].g
    local bytes = 0
    for i, cp in ipairs(cs) do
        local l = g[cp] or g[63]
        soma += if l then l.adv else 0
        if soma > larg then break end
        bytes += if cp >= 0x800 then 3 elseif cp >= 0x80 then 2 else 1
        fim = bytes
    end
    return string.sub(txt, 1, fim) .. "…"
end

-- ============================================================================ pintura (camada de textos)
local TRACO = W * 4
local tela: buffer = buffer.create(0)
local custo = 0

local function limpar_tela()
    if buffer.len(tela) == 0 then tela = buffer.create(W * H * 4) end
    for x = 0, W - 1 do writeu32(tela, x * 4, 0x00FFFFFF) end
    local n = TRACO
    local total = TRACO * H
    while n < total do
        local k = min(n, total - n)
        bcopy(tela, n, tela, 0, k)
        n += k
    end
    custo += W
end

local function misturar(o: number, r: number, g: number, b: number, a: number)
    local da = readu8(tela, o + 3)
    if da == 0 or a >= 0.998 then
        writeu32(tela, o, r + g * 256 + b * 65536 + floor(a * 255 + 0.5) * 16777216)
        return
    end
    local d1 = da / 255
    local ao = a + d1 * (1 - a)
    local k = a / ao
    local dr, dg, db = readu8(tela, o), readu8(tela, o + 1), readu8(tela, o + 2)
    writeu32(tela, o, floor(dr + (r - dr) * k + 0.5) + floor(dg + (g - dg) * k + 0.5) * 256
        + floor(db + (b - db) * k + 0.5) * 65536 + floor(ao * 255 + 0.5) * 16777216)
end

local function pintar_texto(x: number, y: number, txt: string, tam: string, cor: { number }, al: string?)
    local f = fontes[tam]
    local g = f.g
    if al == "c" then x -= largura(txt, tam) / 2 elseif al == "d" then x -= largura(txt, tam) end
    local r, gc, b, alfa = cor[1], cor[2], cor[3], cor[4] or 1
    local cheia = r + gc * 256 + b * 65536 + floor(alfa * 255 + 0.5) * 16777216
    local branco = alfa >= 0.999 and r == 255 and gc == 255 and b == 255
    y = floor(y + 0.5)
    for _, cp in ipairs(codigos(txt)) do
        local l = g[cp] or g[63]
        if l == nil then continue end
        local w: number, h: number = l.w, l.h
        if w > 0 then
            local gx, gy = floor(x + l.x0 + 0.5), y + l.y0
            if gx >= 0 and gy >= 0 and gx + w <= W and gy + h <= H then
                local d: string = l.d
                local o = gy * TRACO + gx * 4
                local px = 0
                custo += #d + 20
                for i = 1, #d do
                    local t = TOK[byte(d, i)]
                    if t < 14 then
                        misturar(o + px * 4, r, gc, b, (t + 1) / 15 * alfa)
                        px += 1
                        if px == w then px = 0; o += TRACO end
                    elseif t < 39 then
                        px += t - 13
                        while px >= w do px -= w; o += TRACO end
                    else
                        local n = t - 38
                        while n > 0 do
                            local k = min(n, w - px)
                            if branco then
                                bfill(tela, o + px * 4, 255, k * 4)
                            elseif alfa >= 0.999 then
                                for q = px, px + k - 1 do writeu32(tela, o + q * 4, cheia) end
                                custo += k
                            else
                                for q = px, px + k - 1 do misturar(o + q * 4, r, gc, b, alfa) end
                                custo += k * 2
                            end
                            px += k
                            n -= k
                            if px == w then px = 0; o += TRACO end
                        end
                    end
                end
            end
        end
        x += l.adv
    end
end

-- cartao com cantos redondos (sobre fundo ainda vazio)
local function pintar_cartao(x: number, y: number, w: number, h: number, r: number, cor: { number })
    local cr, cg, cb, ca = cor[1], cor[2], cor[3], cor[4] or 1
    local cheia = cr + cg * 256 + cb * 65536 + floor(ca * 255 + 0.5) * 16777216
    local o0 = y * TRACO + x * 4
    local meio = o0 + r * TRACO
    for q = 0, w - 1 do writeu32(tela, meio + q * 4, cheia) end
    for ly = 0, h - 1 do
        local dy = if ly < r then r - ly - 0.5 elseif ly >= h - r then ly - (h - r) + 0.5 else 0
        local rec = if dy > 0 then r - sqrt(max(r * r - dy * dy, 0)) else 0
        local i0 = floor(rec)
        local parte = 1 - (rec - i0)
        local o = o0 + ly * TRACO
        if i0 == 0 and rec == 0 then
            if ly ~= r then bcopy(tela, o, tela, meio, w * 4) end
        else
            local ini = i0 + 1
            if w - 2 * ini > 0 then bcopy(tela, o + ini * 4, tela, meio, (w - 2 * ini) * 4) end
            misturar(o + i0 * 4, cr, cg, cb, ca * parte)
            misturar(o + (w - 1 - i0) * 4, cr, cg, cb, ca * parte)
        end
    end
    custo += w + h * 4
end

-- retangulo misturado (linhas, barras). Quando a linha de baixo era igual a de cima, copia a de cima ja pronta em vez de misturar ponto por
-- ponto: a faixa azul de uma La Nina forte passava do limite de passos do VISE e o app parava (26/12/2026)
local function pintar_ret(x: number, y: number, w: number, h: number, cor: { number }, redondo: boolean?)
    x, y, w, h = floor(x + 0.5), floor(y + 0.5), max(1, floor(w + 0.5)), max(1, floor(h + 0.5))
    if x < 0 or y < 0 or x + w > W or y + h > H then return end
    local r = if redondo then min(w, h) / 2 else 0
    local era: string?, pronta = nil, 0 -- como estava a ultima linha inteira antes de pintar, e onde ela ficou pintada
    for ly = 0, h - 1 do
        local dy = if ly < r then r - ly - 0.5 elseif ly >= h - r then ly - (h - r) + 0.5 else 0
        local rec = if dy > 0 then r - sqrt(max(r * r - dy * dy, 0)) else 0
        local o = (y + ly) * TRACO + x * 4
        local esta: string? = if rec == 0 and h > 1 then readstring(tela, o, w * 4) else nil
        if esta and esta == era then
            bcopy(tela, o, tela, pronta, w * 4)
            custo += 3
            continue
        end
        local i0 = floor(rec)
        for q = i0, w - 1 - i0 do
            local a = cor[4] or 1
            if (q == i0 or q == w - 1 - i0) and rec > 0 then a *= 1 - (rec - i0) end
            misturar(o + q * 4, cor[1], cor[2], cor[3], a)
        end
        custo += (w - 2 * i0) * 2 + 3
        if esta then era, pronta = esta, o end
    end
end
-- barra com degrade entre duas cores (faixa de temperatura)
local function pintar_faixa(x: number, y: number, w: number, h: number, c1: { number }, c2: { number })
    x, y, w, h = floor(x + 0.5), floor(y + 0.5), max(h, floor(w + 0.5)), h
    if x < 0 or x + w > W then return end
    local r = h / 2
    for q = 0, w - 1 do
        local t = q / max(w - 1, 1)
        local dx = if q < r then r - q - 0.5 elseif q >= w - r then q - (w - r) + 0.5 else 0
        local rec = if dx > 0 then r - sqrt(max(r * r - dx * dx, 0)) else 0
        local cr, cg, cb = floor(c1[1] + (c2[1] - c1[1]) * t), floor(c1[2] + (c2[2] - c1[2]) * t), floor(c1[3] + (c2[3] - c1[3]) * t)
        for ly = floor(rec), h - 1 - floor(rec) do
            local a = if (ly == floor(rec) or ly == h - 1 - floor(rec)) then 1 - (rec - floor(rec)) else 1
            misturar((y + ly) * TRACO + (x + q) * 4, cr, cg, cb, a)
        end
    end
    custo += w * h * 3
end

-- curva suave por pontos {x,y} (y ja em pixels), com sombreado leve embaixo ate 'chao'
local function pintar_curva(p: { { number } }, grossura: number, cor: { number }, chao: number?, corte: number?)
    local n = #p
    if n < 2 then return end
    local meia = grossura / 2
    local seg = 1
    local ant: number? = nil
    for x = floor(p[1][1]), floor(p[n][1]) do
        while seg < n - 1 and x > p[seg + 1][1] do seg += 1 end
        local a, b = p[seg], p[seg + 1]
        local t = max(0, min(1, (x - a[1]) / max(b[1] - a[1], 0.001)))
        -- cubica com inclinacao dos vizinhos (passa por todos os pontos)
        local ma = if seg > 1 then (b[2] - p[seg - 1][2]) / (b[1] - p[seg - 1][1]) else (b[2] - a[2]) / (b[1] - a[1])
        local mb = if seg < n - 1 then (p[seg + 2][2] - a[2]) / (p[seg + 2][1] - a[1]) else (b[2] - a[2]) / (b[1] - a[1])
        local d = b[1] - a[1]
        local t2, t3 = t * t, t * t * t
        local y = (2 * t3 - 3 * t2 + 1) * a[2] + (t3 - 2 * t2 + t) * ma * d + (3 * t2 - 2 * t3) * b[2] + (t3 - t2) * mb * d
        local incl = if ant then abs(y - ant) else 0
        ant = y
        local m = meia * sqrt(1 + incl * incl)
        local y0, y1 = max(0, floor(y - m)), min(H - 1, floor(y + m) + 1)
        local fraca = corte ~= nil and x < corte
        for yy = y0, y1 do
            local a1 = max(0, min(1, m - abs(yy + 0.5 - y) + 0.5)) * (cor[4] or 1) * (if fraca then 0.45 else 1)
            if a1 > 0.02 and x >= 0 and x < W then misturar(yy * TRACO + x * 4, cor[1], cor[2], cor[3], a1) end
        end
        custo += (y1 - y0) * 2 + 8
        if chao and x % 3 == 0 then
            for yy = y1 + 1, floor(chao), 6 do misturar(yy * TRACO + x * 4, cor[1], cor[2], cor[3], 0.16) end
            custo += (chao - y1) / 4
        end
    end
end

-- ============================================================================ paginas
-- cada pagina monta: ops (camada de textos) e ic (icones do atlas, desenhados a cada quadro)
local BRANCO, SUAVE, FRACO = { 255, 255, 255, 1 }, { 255, 255, 255, 0.78 }, { 255, 255, 255, 0.55 }
local AZUL = { 140, 208, 255, 1 }
local CARTAO = { 12, 26, 52, 0.36 }
local LINHA = { 255, 255, 255, 0.16 }
local COR_ALERTA = { [0] = { 40, 96, 150, 0.80 }, { 196, 138, 20, 0.86 }, { 214, 92, 24, 0.90 }, { 190, 26, 40, 0.93 } }
local COR_BANDEIRA = { verde = { 52, 199, 89 }, amarela = { 255, 204, 0 }, vermelha = { 255, 59, 48 }, dupla = { 255, 59, 48 } }

local P: any = {} -- pagina em montagem
local function novo_quadro() P = { ops = {}, ic = {}, sig = {}, alvos = {} } end
local function op(nome: string, ...: any)
    table.insert(P.ops, { nome, ... })
end
local function assina(...: any)
    for i = 1, select("#", ...) do table.insert(P.sig, tostring((select(i, ...)))) end
end
local function txt(x: number, y: number, s: string, tam: string, cor: any?, al: string?)
    op("txt", x, y, s, tam, cor or BRANCO, al)
    assina(x, y, s, tam)
end
local ESCUROS = { noite = true, noite_nuvens = true, tempestade = true, furacao = true }
local CARTAO_NOITE = { 190, 210, 255, 0.13 }
local d: any = nil -- dados do tempo
local function cartao(x: number, y: number, w: number, h: number, cor: any?)
    table.insert(P.ops, 1, { "cartao", x, y, w, h, 30, cor or (if d and ESCUROS[d.ceu] then CARTAO_NOITE else CARTAO) })
    assina(x, y, w, h, if cor then cor[1] else 0)
end
local function ret(x: number, y: number, w: number, h: number, cor: any, redondo: boolean?)
    op("ret", x, y, w, h, cor, redondo)
    assina(x, floor(y), floor(w), floor(h))
end
local function ic(nome: string, x: number, y: number, w: number, h: number?, cor: any?)
    if F.atlas[nome] then table.insert(P.ic, { nome, x, y, w, h or w, cor or BRANCO }) end
end
local function legenda(x: number, y: number, icone: string, s: string)
    ic(icone, x, y - 25, 32, 32, SUAVE)
    txt(x + 42, y, s, "p", SUAVE)
end

local function LG(pt: string, en: string): string return if d and d.en then en else pt end

local function numero_gigante(cx: number, y: number, v: number)
    local s = tostring(abs(v))
    local pecas: { string } = {}
    if v < 0 then table.insert(pecas, "n_menos") end
    for i = 1, #s do table.insert(pecas, "n_" .. string.sub(s, i, i)) end
    local tot = 0
    for _, n in ipairs(pecas) do tot += F.atlas[n][3] end
    local x = cx - tot / 2
    for _, n in ipairs(pecas) do
        local a = F.atlas[n]
        ic(n, x, y, a[3], a[4])
        x += a[3]
    end
    ic("n_grau", x - 4, y, F.atlas.n_grau[3], F.atlas.n_grau[4])
end

local function quadro(x: number, y: number, icone: string, nome: string, q: any, dir: number?)
    cartao(x, y, 309, 168)
    legenda(x + 22, y + 42, icone, nome)
    local valor = tostring(q[1])
    local tam = if largura(valor, "g") > 309 - 40 then "m" else "g" -- "Movimentada" saia do cartao
    txt(x + 22, y + (if tam == "g" then 102 else 98), valor, tam)
    txt(x + 22, y + 144, caber(tostring(q[2] or ""), "p", 268), "p", SUAVE)
    if dir then ic("s_" .. dir, x + 232, y + 54, 54, 54) end
end

local PAGINAS: { () -> () } = {}
-- 1: agora
PAGINAS[1] = function()
    local lugar = caber(d.lugar, "g", 540)
    ic("u_lugar", 345 - largura(lugar, "g") / 2 - 36, 76, 36, 36, SUAVE)
    txt(345 + 8, 110, lugar, "g", BRANCO, "c")
    txt(345, 146, d.data, "p", SUAVE, "c")
    numero_gigante(352, 152, d.t)
    txt(345, 374, caber(d.texto, "g", 630), "g", BRANCO, "c")
    txt(345, 418, LG("Máx. ", "High ") .. d.max .. "°    " .. LG("Mín. ", "Low ") .. d.min .. "°", "m", SUAVE, "c")
    local a = d.alertas[1]
    if a and a.nivel >= 1 then -- (nivel 0 = so informacao, no fim da lista)
        cartao(28, 440, 634, 98, COR_ALERTA[a.nivel] or COR_ALERTA[1])
        ic(a.icone or "u_alerta", 44, 459, 60, 60)
        txt(120, 481, caber(a.titulo, "m", 520), "m")
        txt(120, 518, caber(a.curto or a.texto, "p", 520), "p", SUAVE)
    else
        cartao(28, 440, 634, 98)
        local ls = quebrar(d.resumo, "p", 580)
        for i = 1, min(#ls, 2) do txt(52, (if #ls == 1 then 498 else 480) + (i - 1) * 36, ls[i], "p") end
    end
    cartao(28, 552, 634, 222)
    txt(52, 588, LG("PRÓXIMAS HORAS", "NEXT HOURS"), "p", FRACO)
    for i = 1, 6 do
        local h = d.horas[i]
        if h then
            local cx = 80 + (i - 1) * 106
            txt(cx, 628, if i == 1 then LG("Agora", "Now") else h.h .. "h", "p", SUAVE, "c")
            ic("t_" .. h.cod, cx - 37, 634, 74, 74)
            txt(cx, 731, h.t .. "°", "m", BRANCO, "c")
            txt(cx, 761, if h.p >= 5 then h.p .. "%" else "–", "p", AZUL, "c")
        end
    end
    local q = d.quadros
    quadro(28, 788, "u_termo", LG("SENSAÇÃO", "FEELS LIKE"), q.sens)
    quadro(353, 788, "u_gota", LG("UMIDADE", "HUMIDITY"), q.umid)
    quadro(28, 970, "u_vento", LG("VENTO", "WIND"), q.vento, d.dir8)
    quadro(353, 970, "u_uv", LG("ÍNDICE UV", "UV INDEX"), q.uv)
end
-- 2: proximas 24 horas
PAGINAS[2] = function()
    txt(36, 118, LG("Próximas 24 horas", "Next 24 hours"), "g")
    cartao(28, 146, 634, 372)
    local lo, hi = 200, -200
    for _, h in ipairs(d.horas) do lo = min(lo, h.t); hi = max(hi, h.t) end
    local pts, n = {}, min(#d.horas, 25)
    local function py(t: number): number return 372 - (t - lo) / max(hi - lo, 1) * 120 end
    for i = 1, n, 2 do table.insert(pts, { 56 + (i - 1) / (n - 1) * 578, py(d.horas[i].t) }) end
    for i = 1, n do
        local h, x = d.horas[i], 56 + (i - 1) / (n - 1) * 578
        if h.p >= 5 then ret(x - 8, 456 - h.p * 0.58, 16, max(3, h.p * 0.58), { 110, 190, 255, 0.75 }) end
        if (i - 1) % 4 == 0 then
            txt(min(max(x, 72), 622), 492, h.h .. "h", "p", SUAVE, "c")
            -- num vale entre dois picos o numero sobe, para a linha nao passar por cima dele
            local ant, prox = d.horas[max(i - 2, 1)], d.horas[min(i + 2, n)]
            local sobe = min(max((py(h.t) - min(py(ant.t), py(prox.t))) * 0.6, 0), 34)
            txt(min(max(x, 72), 622), py(h.t) - 24 - (if i == n then max(sobe, 22) else sobe), h.t .. "°", "m", BRANCO, "c")
        end
    end
    op("curva", pts, 7, { 255, 214, 110, 1 }, nil)
    assina(lo, hi)
    txt(52, 188, LG("Temperatura e chance de chuva", "Temperature and rain chance"), "p", FRACO)
    cartao(28, 534, 634, 602)
    for i = 0, 7 do
        local h = d.horas[1 + i * 3]
        if h then
            local y = 534 + i * 75
            if i > 0 then ret(52, y, 586, 2, LINHA) end
            txt(52, y + 50, if i == 0 then LG("Agora", "Now") else h.h .. "h", "m")
            ic("t_" .. h.cod, 158, y + 6, 64, 64)
            txt(236, y + 48, caber(h.txt, "p", 226), "p", SUAVE)
            txt(530, y + 48, if h.p >= 5 then h.p .. "%" else "–", "p", AZUL, "d")
            txt(638, y + 50, h.t .. "°", "m", BRANCO, "d")
        end
    end
end
-- 3: sete dias
PAGINAS[3] = function()
    txt(36, 118, LG("Próximos 7 dias", "Next 7 days"), "g")
    cartao(28, 146, 634, 924)
    local lo, hi = 200, -200
    for _, k in ipairs(d.dias) do lo = min(lo, k.min); hi = max(hi, k.max) end
    local function cor_t(t: number): { number }
        if t <= 12 then return { 90, 170, 255 } end
        if t <= 22 then local k = (t - 12) / 10; return { floor(90 + 60 * k), floor(170 + 50 * k), floor(255 - 100 * k) } end
        if t <= 29 then local k = (t - 22) / 7; return { floor(150 + 105 * k), floor(220 - 20 * k), floor(155 - 95 * k) } end
        local k = min(1, (t - 29) / 7)
        return { 255, floor(200 - 110 * k), floor(60 - 10 * k) }
    end
    for i = 1, min(#d.dias, 7) do
        local k, y = d.dias[i], 146 + (i - 1) * 132
        if i > 1 then ret(52, y, 586, 2, LINHA) end
        txt(52, y + 62, k.nome, "m")
        txt(52, y + 98, k.data, "p", FRACO)
        ic("t_" .. k.cod, 168, y + 20, 92, 92)
        txt(326, y + 82, if k.p >= 5 then k.p .. "%" else "–", "p", AZUL, "d")
        txt(404, y + 82, k.min .. "°", "m", FRACO, "d")
        local x0, larg = 420, 142
        ret(x0, y + 66, larg, 10, { 255, 255, 255, 0.18 }, true)
        local a, b = (k.min - lo) / max(hi - lo, 1), (k.max - lo) / max(hi - lo, 1)
        op("faixa", x0 + a * larg, y + 66, max(12, (b - a) * larg), 10, cor_t(k.min), cor_t(k.max))
        assina(k.min, k.max)
        txt(638, y + 82, k.max .. "°", "m", BRANCO, "d")
    end
    txt(345, 1112, LG("Quanto mais longe o dia, maior a chance de mudar", "The further out, the more it can change"), "p", FRACO, "c")
end
-- 4: detalhes do ar e do sol
PAGINAS[4] = function()
    txt(36, 118, LG("Sol e ar", "Sun and air"), "g")
    cartao(28, 146, 634, 320)
    local s = d.sol
    -- caminho do sol: meia-noite a meia-noite, linha do horizonte no nascer/por
    local meio, amp = (s.nasce + s.poe) / 2, 94
    local base = 330
    local function alt(h: number): number return cos((h - meio) / 24 * 2 * pi) end
    local zero = alt(s.nasce)
    local pts = {}
    for i = 0, 16 do local h = i * 1.5; table.insert(pts, { 52 + h / 24 * 586, base - (alt(h) - zero) * amp }) end
    op("curva", pts, 5, { 255, 255, 255, 0.7 }, nil)
    ret(52, base, 586, 2, { 255, 255, 255, 0.35 })
    assina(floor(s.nasce * 60), floor(s.poe * 60))
    local sx, sy = 52 + d.hora / 24 * 586, base - (alt(d.hora) - zero) * amp
    ic("u_brilho", sx - 60, sy - 60, 120, 120, if alt(d.hora) > zero then { 255, 226, 130, 1 } else { 170, 190, 255, 0.5 })
    ic("u_bola", sx - 15, sy - 15, 30, 30, if alt(d.hora) > zero then { 255, 220, 110, 1 } else { 150, 165, 205, 1 })
    ic("u_nascer", 50, 414, 34, 34, SUAVE)
    txt(94, 442, s.nasce_txt, "m")
    ic("u_por", 520, 414, 34, 34, SUAVE)
    txt(638, 442, s.poe_txt, "m", BRANCO, "d")
    txt(345, 440, s.dura, "p", FRACO, "c")
    local q = d.quadros
    quadro(28, 482, "u_gota", LG("ORVALHO", "DEW POINT"), q.orvalho)
    quadro(353, 482, "u_medidor", LG("PRESSÃO", "PRESSURE"), q.pressao)
    quadro(28, 666, "u_olho", LG("VISIBILIDADE", "VISIBILITY"), q.visib)
    quadro(353, 666, "u_estrada", LG("PISTA", "ROADS"), q.pista)
    quadro(28, 850, "u_raio", LG("ÚLTIMO RAIO", "LAST LIGHTNING"), q.raio)
    quadro(353, 850, "u_guarda", LG("CHUVA HOJE", "RAIN TODAY"), q.chuva_dia)
    cartao(28, 1034, 634, 102)
    local ls = quebrar(d.dica, "p", 586)
    for i = 1, min(#ls, 2) do txt(52, (if #ls == 1 then 1094 else 1075) + (i - 1) * 38, ls[i], "p") end
end
-- 5: praia, mare e lua
PAGINAS[5] = function()
    local m, l = d.mar, d.lua
    txt(36, 118, LG("Praia, maré e lua", "Beach, tide and moon"), "g")
    cartao(28, 146, 634, 112)
    ic("u_bandeira", 46, 166, 68, 68, COR_BANDEIRA[m.bandeira] or COR_BANDEIRA.verde)
    if m.bandeira == "dupla" then ic("u_bandeira", 74, 178, 60, 60, COR_BANDEIRA.vermelha)
    elseif m.roxa then ic("u_bandeira", 74, 178, 60, 60, { 175, 82, 222 }) end
    txt(142, 194, caber(m.titulo, "m", 500), "m")
    txt(142, 234, caber(m.texto, "p", 500), "p", SUAVE)
    cartao(28, 274, 634, 300)
    legenda(50, 316, "u_onda", LG("MARÉ", "TIDE"))
    txt(638, 316, m.mare_txt, "p", BRANCO, "d")
    local pts = {}
    for i, v in ipairs(m.mare) do table.insert(pts, { 52 + (i - 1) / (#m.mare - 1) * 586, 470 - v * 110 }) end
    op("curva", pts, 6, { 120, 205, 255, 1 }, nil)
    assina(floor((m.mare[1] or 0) * 40), floor((m.mare[5] or 0) * 40), floor((m.mare[9] or 0) * 40))
    ic("u_brilho", 52 - 34, 470 - (m.mare[1] or 0) * 110 - 34, 68, 68)
    ic("u_bola", 52 - 11, 470 - (m.mare[1] or 0) * 110 - 11, 22, 22)
    for i = 0, 4 do txt(if i == 0 then 52 elseif i == 4 then 638 else 52 + i * 146, 520, m.horas[i + 1] or "", "p", FRACO, if i == 0 then nil elseif i == 4 then "d" else "c") end
    txt(52, 558, m.alta, "p")
    txt(638, 558, m.baixa, "p", BRANCO, "d")
    quadro(28, 590, "u_termo", LG("ÁGUA", "WATER"), m.agua)
    quadro(353, 590, "u_onda", LG("ONDAS", "WAVES"), m.ondas)
    quadro(28, 774, "u_peixe", LG("PESCA", "FISHING"), m.pesca)
    quadro(353, 774, "u_uv", LG("NA AREIA", "ON THE SAND"), m.gente)
    cartao(28, 958, 634, 178)
    ic("l_" .. l.fase, 46, 973, 148, 148)
    txt(216, 1022, l.nome, "m")
    txt(216, 1062, l.luz, "p", SUAVE)
    txt(216, 1102, l.cheia, "p", SUAVE)
end
-- 6: tempestades: ingredientes do tornado agora e as notas dos ultimos (F1 a F5, categoria 1 a 5)
local COR_NOTA = {
    f0 = { 72, 150, 214, 1 }, f1 = { 46, 158, 92, 1 }, f2 = { 212, 156, 22, 1 }, f3 = { 226, 108, 24, 1 }, f4 = { 204, 42, 42, 1 }, f5 = { 162, 52, 170, 1 },
    c1 = { 212, 156, 22, 1 }, c2 = { 222, 128, 24, 1 }, c3 = { 226, 92, 24, 1 }, c4 = { 204, 42, 42, 1 }, c5 = { 162, 52, 170, 1 },
}
PAGINAS[6] = function()
    local s = d.tempestades
    txt(36, 118, LG("Tempestades", "Storms"), "g")
    if type(s) ~= "table" then return end
    cartao(28, 146, 634, 372)
    legenda(50, 188, "u_alerta", LG("RECEITA DO TORNADO", "TORNADO INGREDIENTS"))
    local y = 240
    for i = 1, min(#s.itens, 6) do
        local r = s.itens[i]
        ic("u_bola", 54, y - 21, 20, 20, if r[3] then { 90, 214, 120, 1 } else { 255, 255, 255, 0.28 })
        assina(r[3])
        local vl = caber(r[2], "p", 300)
        txt(638, y, vl, "p", if r[3] then BRANCO else SUAVE, "d")
        txt(92, y, caber(r[1], "p", 536 - largura(vl, "p")), "p", if r[3] then BRANCO else SUAVE)
        y += 40
    end
    ret(52, 468, 586, 2, LINHA)
    txt(52, 503, caber(s.fim, "p", 586), "p", if s.faltam == 0 then { 255, 206, 110, 1 } else SUAVE)
    cartao(28, 534, 634, 602)
    legenda(50, 576, "u_medidor", LG("ÚLTIMAS NOTAS", "LATEST RATINGS"))
    if #s.lista == 0 then
        ic("t_tornado", 275, 650, 140, 140, { 255, 255, 255, 0.55 })
        txt(345, 852, LG("Nada registrado ainda", "Nothing on record yet"), "m", BRANCO, "c")
        local ls = quebrar(LG("Depois de cada tornado ou furacão, a vistoria mede os estragos e a nota aparece aqui.",
            "After each tornado or hurricane, the survey measures the damage and the rating shows up here."), "p", 540)
        for i = 1, min(#ls, 3) do txt(345, 900 + (i - 1) * 38, ls[i], "p", SUAVE, "c") end
        return
    end
    y = 602
    for i = 1, min(#s.lista, 4) do
        local r = s.lista[i]
        if i > 1 then ret(52, y, 586, 2, LINHA) end
        ret(52, y + 24, 100, 60, COR_NOTA[r[2]] or COR_NOTA.f1, true)
        assina(r[2])
        txt(102, y + 65, r[1], "m", BRANCO, "c")
        txt(174, y + 44, caber(r[3], "m", 464), "m")
        txt(174, y + 80, caber(r[4], "p", 464), "p", SUAVE)
        txt(174, y + 114, caber(r[5], "p", 464), "p", SUAVE)
        y += 130
    end
end
-- 7: a estacao do ano, como este ano esta saindo e o que e tipico de agora
PAGINAS[7] = function()
    local e = d.estacao
    if type(e) ~= "table" then
        txt(36, 118, LG("Estação do ano", "Season"), "g")
        return
    end
    txt(36, 118, caber(e.nome, "g", 620), "g")
    cartao(28, 146, 634, 418)
    legenda(50, 188, "u_termo", LG("TEMPERATURA NO ANO", "TEMPERATURE THIS YEAR"))
    local lo, hi = 200, -200
    for _, v in ipairs(e.curva) do lo = min(lo, v[2]); hi = max(hi, v[1]) end
    local function px(k: number): number return 76 + (k - 1) / 11 * 538 end
    local function py(t: number): number return 420 - (t - lo) / max(hi - lo, 1) * 176 end
    local quente, frio = {}, {}
    for k, v in ipairs(e.curva) do
        table.insert(quente, { px(k), py(v[1]) })
        table.insert(frio, { px(k), py(v[2]) })
        txt(px(k), 470, string.sub(LG("JFMAMJJASOND", "JFMAMJJASOND"), k, k), "p", if k == e.mes then BRANCO else FRACO, "c")
        assina(floor(v[1] * 10), floor(v[2] * 10))
    end
    -- hoje: uma linha em pe na data certa
    ret(min(max(px(e.mes + e.f - 0.5), 60), 630) - 2, 214, 4, 224, { 255, 255, 255, 0.3 }, true)
    op("curva", quente, 6, { 255, 170, 80, 1 }, nil)
    op("curva", frio, 6, { 120, 195, 255, 1 }, nil)
    txt(52, 512, caber(e.media, "p", 586), "p")
    txt(52, 548, caber(e.dif, "p", 586), "p", SUAVE)
    cartao(28, 580, 634, 440)
    legenda(50, 622, "u_guarda", LG("O QUE ESPERAR", "WHAT TO EXPECT"))
    txt(638, 622, caber(e.titulo, "p", 300), "p", BRANCO, "d") -- El Nino, La Nina ou normal
    local y = 676
    for i = 1, min(#e.itens, 6) do
        local r = e.itens[i]
        ic("u_bola", 54, y - 21, 20, 20, if r[3] then { 255, 190, 80, 1 } else { 255, 255, 255, 0.28 })
        assina(r[3])
        local vl = caber(r[2], "p", 330)
        txt(638, y, vl, "p", if r[3] then BRANCO else SUAVE, "d")
        txt(92, y, caber(r[1], "p", 530 - largura(vl, "p")), "p", if r[3] then BRANCO else SUAVE)
        y += 60
    end
    cartao(28, 1036, 634, 102)
    local ls = quebrar(e.texto, "p", 586)
    for i = 1, min(#ls, 2) do txt(52, (if #ls == 1 then 1096 else 1077) + (i - 1) * 38, ls[i], "p") end
end
-- 8: o oceano Pacifico (El Nino, La Nina e os super): como esta o mar, para onde vai e o que isso faz com o proximo inverno
PAGINAS[8] = function()
    txt(36, 118, LG("Oceano Pacífico", "Pacific Ocean"), "g")
    local e = d.pacifico
    if type(e) ~= "table" or type(e.futuro) ~= "table" then return end
    local QUENTE, FRIO, MORNO = { 255, 112, 74, 1 }, { 84, 166, 255, 1 }, { 236, 240, 246, 1 }
    local function cor_de(v: number): any return if v >= 0.45 then QUENTE elseif v <= -0.45 then FRIO else MORNO end
    -- agora: quantos graus acima ou abaixo do normal, numa regua de super La Nina a super El Nino
    cartao(28, 146, 634, 290)
    legenda(50, 188, "u_onda", LG("MAR NA LINHA DO EQUADOR", "SEA ALONG THE EQUATOR"))
    txt(638, 246, e.graus, "g", cor_de(e.valor), "d")
    txt(52, 246, caber(e.titulo, "m", 560 - largura(e.graus, "g")), "m")
    local function rx(v: number): number return 345 + min(max(v / 3, -1), 1) * 293 end
    op("faixa", 52, 274, 293, 12, { 40, 110, 230 }, { 214, 224, 236 })
    op("faixa", 345, 274, 293, 12, { 236, 224, 214 }, { 226, 44, 34 })
    ret(337, 274, 16, 12, { 225, 225, 226, 1 }) -- esconde a emenda das duas metades
    for _, v in ipairs({ -1.8, -0.5, 0.5, 2 }) do ret(rx(v) - 1, 268, 3, 24, { 255, 255, 255, 0.55 }) end
    ic("u_brilho", rx(e.valor) - 34, 246, 68, 68)
    ic("u_bola", rx(e.valor) - 13, 267, 26, 26)
    txt(52, 328, "La Niña", "p", FRACO)
    txt(345, 328, LG("neutro", "neutral"), "p", FRACO, "c")
    txt(638, 328, "El Niño", "p", FRACO, "d")
    local ls = quebrar(e.texto, "p", 586)
    for i = 1, min(#ls, 2) do txt(52, 374 + (i - 1) * 38, ls[i], "p", SUAVE) end
    -- os ultimos 12 meses e a previsao dos proximos, com a faixa de duvida que vai abrindo
    cartao(28, 452, 634, 330)
    legenda(50, 494, "u_termo", LG("12 MESES E PREVISÃO", "12 MONTHS AND OUTLOOK"))
    local N, M = #e.passado, #e.futuro
    local lo, hi = -1.1, 1.1
    for _, v in ipairs(e.passado) do lo = min(lo, v); hi = max(hi, v) end
    for k = 1, M do lo = min(lo, e.baixo[k]); hi = max(hi, e.alto[k]) end
    lo, hi = max(lo, -3.4), min(hi, 3.4)
    local function px(k: number): number return 104 + (k - 1) / (N + M - 1) * 530 end
    local function py(v: number): number return 716 - (min(max(v, lo), hi) - lo) / (hi - lo) * 196 end
    ret(92, py(hi), 546, py(0.5) - py(hi), { 255, 96, 60, 0.13 })
    ret(92, py(-0.5), 546, py(lo) - py(-0.5), { 70, 150, 255, 0.15 })
    ret(92, py(0) - 1, 546, 2, { 255, 255, 255, 0.3 })
    if hi > 2.1 then ret(92, py(2) - 1, 546, 2, { 255, 112, 74, 0.55 }) end
    if lo < -1.9 then ret(92, py(-1.8) - 1, 546, 2, { 84, 166, 255, 0.6 }) end
    for _, v in ipairs({ -3, -2, -1, 0, 1, 2, 3 }) do
        if v >= lo and v <= hi and (hi - lo < 3.6 or v % 2 == 0) then txt(84, py(v) + 9, if v > 0 then "+" .. v else tostring(v), "p", FRACO, "d") end
    end
    local atual_v = e.passado[N]
    for q = 0, M * 4 - 1 do -- a duvida, em tiras finas
        local k = q / 4
        local i, f = floor(k), k % 1
        local a = if i == 0 then atual_v + (e.baixo[1] - atual_v) * f else e.baixo[i] + (e.baixo[min(i + 1, M)] - e.baixo[i]) * f
        local b = if i == 0 then atual_v + (e.alto[1] - atual_v) * f else e.alto[i] + (e.alto[min(i + 1, M)] - e.alto[i]) * f
        local x0, x1 = floor(px(N + k) + 0.5), floor(px(N + k + 0.25) + 0.5)
        ret(x0, py(b), x1 - x0, max(py(a) - py(b), 2), { 255, 255, 255, 0.15 })
    end
    local foi, vai = {}, { { px(N), py(atual_v) } }
    for k, v in ipairs(e.passado) do table.insert(foi, { px(k), py(v) }); assina(floor(v * 50)) end
    for k, v in ipairs(e.futuro) do table.insert(vai, { px(N + k), py(v) }); assina(floor(v * 50)) end
    op("curva", foi, 6, BRANCO, nil)
    op("curva", vai, 4, { 255, 255, 255, 0.6 }, nil)
    ic("u_bola", px(N) - 10, py(atual_v) - 10, 20, 20)
    for k = 1, N + M do
        if (k - N) % 2 == 0 then txt(px(k), 762, string.sub("JFMAMJJASOND", (e.mes - 1 + k - N) % 12 + 1, (e.mes - 1 + k - N) % 12 + 1), "p", if k == N then BRANCO else FRACO, "c") end
    end
    -- o proximo inverno: a chance de cada um dos cinco casos
    cartao(28, 798, 634, 270)
    legenda(50, 840, "u_guarda", LG("CHANCES NO INVERNO DE ", "ODDS FOR WINTER ") .. e.inverno)
    local CORES = { super_nino = { 226, 44, 34, 1 }, nino = QUENTE, neutro = MORNO, nina = FRIO, super_nina = { 40, 110, 230, 1 } }
    for i, c in ipairs(e.chance) do
        local y = 888 + (i - 1) * 40
        local vale = c[3] == e.maior
        txt(52, y, c[1], "p", if vale then BRANCO else SUAVE)
        ret(262, y - 17, 286, 12, { 255, 255, 255, 0.16 }, true)
        if c[2] > 0 then ret(262, y - 17, max(12, c[2] / 100 * 286), 12, CORES[c[3] ] or MORNO, true) end
        txt(638, y, c[2] .. "%", "p", if vale then BRANCO else SUAVE, "d")
    end
    if e.ultimo ~= "" then txt(345, 1114, e.ultimo, "p", FRACO, "c") end
end
-- 9: alertas (a bolinha dela acende quando ha um; o app abre direto aqui depois de um alerta grave)
local PAG_ALERTAS, PAG_AJUSTES = 9, 10
PAGINAS[PAG_ALERTAS] = function()
    txt(36, 118, LG("Alertas", "Alerts"), "g")
    local y = 146
    if #d.alertas == 0 or d.alertas[1].nivel < 1 then
        cartao(28, 146, 634, 420)
        ic("t_" .. (if d.noite then "lua" else "sol"), 265, 176, 160, 160)
        txt(345, 394, LG("Nenhum alerta agora", "No alerts right now"), "g", BRANCO, "c")
        local ls = quebrar(d.dica, "p", 560)
        for i = 1, min(#ls, 3) do txt(345, 446 + (i - 1) * 38, ls[i], "p", SUAVE, "c") end
        y = 582
    end
    for _, a in ipairs(d.alertas) do
        local ls = quebrar(a.texto, "p", 580)
        local h = 96 + #ls * 37
        if y + h > 1130 then break end
        cartao(28, y, 634, h, COR_ALERTA[a.nivel] or COR_ALERTA[1])
        ic(a.icone or "u_alerta", 44, y + 14, 60, 60)
        txt(118, y + 56, caber(a.titulo, "m", 526), "m")
        for i, s in ipairs(ls) do txt(52, y + 104 + (i - 1) * 37, s, "p") end
        y += h + 16
    end
end
-- 10: ajustes do mod (a lista vem do leonida_extras.luau; mudar vale na hora e fica guardado)
local ajuste: any = { sel = 0, by = nil, bh = 0, lista = nil } -- sel = 0: nada escolhido, A nao muda nada (quem passa as paginas com A nao mexe sem querer)
local function pedir_ajustes(qual: number?)
    local ok, l = pcall(vise.exports.call, "leonida.ajustes", qual)
    ajuste.lista = if ok and type(l) == "table" then l else nil
end
PAGINAS[PAG_AJUSTES] = function()
    txt(36, 118, LG("Ajustes", "Settings"), "g")
    if not ajuste.lista then return end
    for i, a in ipairs(ajuste.lista) do
        local y = 142 + (i - 1) * 68
        cartao(28, y, 634, 61)
        if type(a[2]) == "boolean" then
            txt(54, y + 42, caber(a[1], "p", 490), "p")
            ret(562, y + 11, 76, 40, if a[2] then { 52, 199, 89, 1 } else { 255, 255, 255, 0.26 }, true)
            assina(a[2])
            ic("u_bola", if a[2] then 601 else 565, y + 14, 34, 34)
        else
            txt(54, y + 42, a[1], "p")
            txt(638, y + 42, caber(tostring(a[2]), "p", 560 - largura(a[1], "p")), "p", AZUL, "d")
        end
        table.insert(P.alvos, { y = y, h = 61, i = i })
    end
    txt(345, 1132, LG("↑ ↓ escolher     A mudar", "↑ ↓ choose     A change"), "p", SUAVE, "c")
end
local N_TEMPO = #PAGINAS

-- ============================================================================ o app Noticias
-- Os textos vem do leonida_noticias.luau ("leonida.noticias"). Claro de dia, escuro de noite, como um celular de verdade.
local FOTOS: { [string]: { number } } = {}
do
    local nomes = string.split("tornado tromba furacao fogo resgate luz fogos natal halloween familia mercado amor cidade praia protesto policia carros obra sorvete posto frio trabalho casa turismo pesca grafico calor chuva neblina poeira algas lua bicho iguana jacare pacifico_quente pacifico_frio", " ")
    for i, n in ipairs(nomes) do FOTOS[n] = { 2 + (i - 1) % 3 * 324, 2 + (i - 1) // 3 * 153, 320, 150 } end
    for k = 1, 4 do FOTOS["canto" .. k] = { 978, 4 + (k - 1) * 44, 40, 40 } end
end
local CLARO = { fundo = { 243, 244, 247, 1 }, cartao = { 255, 255, 255, 1 }, tinta = { 25, 25, 25, 1 }, fraca = { 102, 102, 102, 1 }, linha = { 231, 231, 231, 1 }, acento = { 200, 16, 46, 1 }, serie = { 37, 125, 224, 1 }, bom = { 0, 108, 16, 1 }, mau = { 198, 47, 48, 1 } }
local ESCURO = { fundo = { 11, 11, 11, 1 }, cartao = { 25, 25, 25, 1 }, tinta = { 239, 239, 239, 1 }, fraca = { 156, 156, 156, 1 }, linha = { 48, 48, 48, 1 }, acento = { 255, 77, 98, 1 }, serie = { 51, 140, 237, 1 }, bom = { 83, 197, 86, 1 }, mau = { 235, 98, 99, 1 } }
local TEMA = CLARO
local JORNAL: { () -> () } = {}
local jornal: any = { sel = 1, materia = nil, volta = 1, by = nil, bh = 0 } -- o que esta escolhido e a materia aberta
do
    local SEC: any = { tempo = { 35, 112, 205, 1 }, cidade = { 0, 120, 106, 1 }, dinheiro = { 0, 116, 26, 1 }, policia = { 90, 69, 196, 1 }, gente = { 184, 58, 120, 1 }, natureza = { 176, 80, 26, 1 }, transito = { 138, 90, 0, 1 }, urgente = { 200, 16, 46, 1 } }
    local function foto(nome: string, x: number, y: number, w: number, h: number, fora: any, r: number, quais: string?)
        table.insert(P.ic, { if FOTOS[nome] then nome else "cidade", x, y, w, h, BRANCO })
        for k = 1, 4 do
            if quais == nil or string.find(quais, tostring(k), 1, true) then
                table.insert(P.ic, { "canto" .. k, if k % 2 == 1 then x else x + w - r, if k <= 2 then y else y + h - r, r, r, fora })
            end
        end
    end
    local function pilula(x: number, y: number, s: string, cor: any)
        ret(x, y, largura(s, "p") + 34, 42, cor, true)
        assina(cor[1])
        txt(x + 17, y + 31, s, "p", BRANCO)
    end
    local function cabeca(titulo: string)
        TEMA = if d.noite then ESCURO else CLARO
        assina(TEMA.fundo[1])
        ret(28, 76, 10, 48, TEMA.acento, true)
        txt(54, 118, titulo, "g", TEMA.tinta)
        ret(490, 72, 172, 58, { 46, 104, 176, 1 }, true) -- o tempo agora, sobre azul para o icone aparecer nos dois temas
        ic("t_" .. tostring(d.cod or "sol"), 506, 76, 50, 50)
        txt(640, 113, tostring(d.graus or ""), "m", BRANCO, "d")
        txt(54, 156, caber(tostring(d.data or ""), "p", 420), "p", TEMA.fraca)
    end
    local function dica(s: string) txt(345, 1146, s, "p", TEMA.fraca, "c") end
    local function vazio(texto: string)
        cartao(28, 172, 634, 300, TEMA.cartao)
        txt(345, 332, texto, "m", TEMA.fraca, "c")
    end
    local function linhas(s: string, tam: string, larg: number, n: number): { string }
        local ls = quebrar(s, tam, larg)
        if #ls > n then
            local resto = table.concat(ls, " ", n)
            while #ls >= n do table.remove(ls) end
            table.insert(ls, caber(resto, tam, larg))
        end
        return ls
    end
    -- cartao pequeno: foto quadrada, titulo em duas linhas, secao e quando
    local function chamada(v: any, i: number, y: number, h: number)
        cartao(28, y, 634, h, TEMA.cartao)
        local lado = h - 24
        foto(v.foto, 40, y + 12, lado, lado, TEMA.cartao, 20)
        local x = 60 + lado
        local ls = linhas(v.titulo, "p", 636 - x, 2)
        for k, s in ipairs(ls) do txt(x, y + (if #ls == 1 then 60 else 43) + (k - 1) * 35, s, "p", TEMA.tinta) end
        ret(x, y + h - 36, 14, 14, SEC[v.cor] or SEC.cidade, true)
        assina(v.cor)
        txt(x + 24, y + h - 22, caber(v.secao .. "  ·  " .. v.quando, "p", 612 - x), "p", TEMA.fraca)
        if v.nova then ic("u_bola", 640, y + 12, 12, 12, TEMA.acento) end
        table.insert(P.alvos, { y = y, h = h, i = i })
    end
    -- 1: a capa
    JORNAL[1] = function()
        cabeca(LG("Notícias", "News"))
        local v = d.lista and d.lista[1]
        if not v then vazio(LG("O jornal está abrindo…", "Opening the newsroom…")); return end
        cartao(28, 172, 634, 466, TEMA.cartao)
        foto(v.foto, 28, 172, 634, 297, TEMA.fundo, 30, "12")
        pilula(50, 486, v.secao, SEC[v.cor] or SEC.cidade)
        txt(638, 517, v.quando, "p", TEMA.fraca, "d")
        local ls = linhas(v.titulo, "m", 586, 2)
        for k, s in ipairs(ls) do txt(52, (if #ls == 1 then 594 else 572) + (k - 1) * 43, s, "m", TEMA.tinta) end
        table.insert(P.alvos, { y = 172, h = 466, i = 1 })
        for i = 2, min(#d.lista, 4) do chamada(d.lista[i], i, 652 + (i - 2) * 156, 146) end
        dica(LG("↑ ↓ escolher     A ler     ← → páginas", "↑ ↓ choose     A read     ← → pages"))
    end
    -- 2: o resto do jornal
    JORNAL[2] = function()
        cabeca(LG("Mais notícias", "More news"))
        if #d.lista < 5 then vazio(LG("Por enquanto é só.", "That's all for now.")) end
        for i = 5, min(#d.lista, 10) do chamada(d.lista[i], i, 172 + (i - 5) * 156, 146) end
        dica(LG("↑ ↓ escolher     A ler     ← → páginas", "↑ ↓ choose     A read     ← → pages"))
    end
    local function pct(v: number): string
        local s = string.format("%.1f", abs(v) * 100)
        return (if d.en then s else (string.gsub(s, "%.", ","))) .. "%"
    end
    local function variacao(v: any, bom_subir: boolean?): (string, any) -- preço que sobe e ruim; bolsa que sobe e boa
        v = tonumber(v) or 0
        if abs(v) < 0.0005 then return LG("igual", "flat"), TEMA.fraca end
        return (if v > 0 then "↑ " else "↓ ") .. pct(v), if (v > 0) == (bom_subir == true) then TEMA.bom else TEMA.mau
    end
    local function preco(v: number): string
        local s = string.format("%.2f", v)
        return "$" .. (if d.en then s else (string.gsub(s, "%.", ",")))
    end
    -- 3: gasolina (30 dias) e o preço das coisas
    JORNAL[3] = function()
        cabeca(LG("Dinheiro", "Money"))
        local e = d.eco
        if type(e) ~= "table" then vazio(LG("Sem números hoje", "No numbers today")); return end
        cartao(28, 172, 634, 404, TEMA.cartao)
        txt(52, 214, LG("GASOLINA, O GALÃO", "GAS, PER GALLON"), "p", TEMA.fraca)
        txt(52, 272, e.gas, "g", TEMA.tinta)
        local s, c = variacao(e.gas_var)
        txt(638, 240, s, "m", c, "d")
        txt(638, 274, LG("na semana", "this week"), "p", TEMA.fraca, "d")
        local h = e.hist
        local lo, hi = 1e9, -1e9
        for _, v in ipairs(h) do lo = min(lo, v); hi = max(hi, v) end
        local passo = 1
        for _, p in ipairs({ 0.05, 0.1, 0.2, 0.25, 0.5 }) do if math.ceil(hi / p - 1e-6) - floor(lo / p + 1e-6) <= 4 then passo = p; break end end
        local a, b = floor(lo / passo + 1e-6), math.ceil(hi / passo - 1e-6)
        if b == a then b += 1 end
        local function py(v: number): number return 498 - (v / passo - a) / (b - a) * 182 end
        for k = a, b do
            ret(136, py(k * passo) - 1, 502, 2, TEMA.linha)
            txt(124, py(k * passo) + 9, preco(k * passo), "p", TEMA.fraca, "d")
        end
        local pts = {}
        for i, v in ipairs(h) do table.insert(pts, { 140 + (i - 1) / (#h - 1) * 484, py(v) }) end
        op("curva", pts, 5, TEMA.serie, nil)
        for _, v in ipairs(h) do assina(floor(v * 100 + 0.5)) end
        ic("u_bola", 624 - 13, py(h[#h]) - 13, 26, 26, TEMA.cartao)
        ic("u_bola", 624 - 9, py(h[#h]) - 9, 18, 18, TEMA.serie)
        txt(136, 550, LG("há 30 dias", "30 days ago"), "p", TEMA.fraca)
        txt(638, 550, LG("hoje", "today"), "p", TEMA.fraca, "d")
        local m = e.mercado
        cartao(28, 590, 634, 66 + #m * 62, TEMA.cartao)
        txt(52, 632, LG("NO MERCADO", "AT THE STORE"), "p", TEMA.fraca)
        txt(638, 632, LG("em 30 dias", "in 30 days"), "p", TEMA.fraca, "d")
        for i, r in ipairs(m) do
            local y = 648 + (i - 1) * 62
            ret(52, y, 586, 2, TEMA.linha)
            txt(52, y + 42, caber(r.nome, "p", 330), "p", TEMA.tinta)
            if r.falta then txt(638, y + 42, LG("em falta", "sold out"), "p", TEMA.mau, "d")
            else
                txt(494, y + 42, r.preco, "p", TEMA.tinta, "d")
                local vs, vc = variacao(r.var)
                txt(638, y + 42, vs, "p", vc, "d")
            end
        end
    end
    -- 4: casa, trabalho e bolsa
    JORNAL[4] = function()
        cabeca(LG("Trabalho e casa", "Work and home"))
        local e = d.eco
        if type(e) ~= "table" then vazio(LG("Sem números hoje", "No numbers today")); return end
        local function bloco(k: number, nome: string, valor: string, sub: string, cor: any?)
            local x, y = if k % 2 == 1 then 28 else 353, 172 + (k - 1) // 2 * 160
            cartao(x, y, 309, 146, TEMA.cartao)
            txt(x + 22, y + 40, nome, "p", TEMA.fraca)
            txt(x + 22, y + 94, caber(valor, "g", 272), "g", TEMA.tinta)
            txt(x + 22, y + 130, caber(sub, "p", 272), "p", cor or TEMA.fraca)
        end
        local s, c = variacao(e.aluguel_var)
        bloco(1, LG("ALUGUEL", "RENT"), e.aluguel, s .. LG(" no ano", " this year"), c)
        bloco(2, "HOTEL", e.hotel, LG("a diária média", "average night"))
        bloco(3, LG("SALÁRIO MÍNIMO", "MINIMUM WAGE"), e.salario, LG("por hora", "per hour"))
        local dv = tonumber(e.desemprego_var) or 0
        local dn = string.format("%.1f", abs(dv))
        if not d.en then dn = string.gsub(dn, "%.", ",") end
        bloco(4, LG("DESEMPREGO", "UNEMPLOYMENT"), e.desemprego, if abs(dv) < 0.05 then LG("igual ao mês passado", "same as last month") else (if dv > 0 then "↑ " else "↓ ") .. dn .. LG(" ponto no mês", " this month"), if abs(dv) < 0.05 then nil elseif dv > 0 then TEMA.mau else TEMA.bom)
        local pg = tonumber(e.pagamento) or 0
        bloco(5, LG("PAGAMENTO", "PAYDAY"), if pg == 0 then LG("hoje", "today") elseif pg == 1 then LG("amanhã", "tomorrow") else string.format(LG("em %d dias", "in %d days"), pg), LG("sexta sim, sexta não", "every other Friday"))
        bloco(6, LG("TURISTAS", "TOURISTS"), tostring(e.turismo) .. "%", LG("do pico do ano", "of the yearly peak"))
        cartao(28, 652, 634, 456, TEMA.cartao)
        txt(52, 694, LG("BOLSA", "STOCKS"), "p", TEMA.fraca)
        txt(638, 694, if e.aberta then LG("pregão aberto", "market open") else LG("fechada", "closed"), "p", TEMA.fraca, "d")
        txt(52, 750, tostring(e.indice), "g", TEMA.tinta)
        local is, ic_ = variacao(e.indice_var, true)
        txt(638, 748, is, "m", ic_, "d")
        for i, r in ipairs(e.bolsa) do
            if i > 6 then break end
            local x, y = if i % 2 == 1 then 52 else 361, 776 + (i - 1) // 2 * 108
            if i % 2 == 1 then ret(52, y, 586, 2, TEMA.linha) end
            txt(x, y + 44, caber(r.nome, "p", 270), "p", TEMA.tinta)
            txt(x, y + 82, r.preco, "p", TEMA.fraca)
            local vs, vc = variacao(r.var, true)
            txt(x + 277, y + 82, vs, "p", vc, "d")
        end
    end
    -- 5: o que vem por ai
    JORNAL[5] = function()
        cabeca(LG("Agenda", "Coming up"))
        local l = d.agenda or {}
        if #l == 0 then vazio(LG("Nada marcado", "Nothing scheduled")) end
        for i = 1, min(#l, 6) do
            local r, y = l[i], 172 + (i - 1) * 156
            cartao(28, y, 634, 146, TEMA.cartao)
            foto(r.foto, 40, y + 12, 122, 122, TEMA.cartao, 20)
            txt(182, y + 45, caber(r.titulo, "m", 456), "m", TEMA.tinta)
            txt(182, y + 82, caber(r.texto, "p", 456), "p", TEMA.fraca)
            txt(182, y + 122, if d.en then r.mes .. " " .. tostring(r.dia) else tostring(r.dia) .. " " .. r.mes, "p", TEMA.tinta)
            txt(638, y + 122, r.falta, "p", if r.dias <= 1 then TEMA.acento else TEMA.fraca, "d")
        end
    end
    -- 6: a materia inteira (nao entra nas bolinhas: abre com A)
    JORNAL[6] = function()
        TEMA = if d.noite then ESCURO else CLARO
        assina(TEMA.fundo[1])
        local v = jornal.materia
        if not v then return end
        foto(v.foto, 28, 78, 634, 297, TEMA.fundo, 30)
        pilula(28, 394, v.secao, SEC[v.cor] or SEC.cidade)
        txt(662, 425, v.quando, "p", TEMA.fraca, "d")
        local ls = quebrar(v.titulo, "g", 634)
        local tam, salto = "g", 58
        if #ls > 3 then ls, tam, salto = linhas(v.titulo, "m", 634, 3), "m", 44 end
        local y = 494
        for k, s in ipairs(ls) do txt(28, y + (k - 1) * salto, s, tam, TEMA.tinta) end
        y += (#ls - 1) * salto + 48
        if v.lugar ~= "" then
            ic("u_lugar", 24, y - 27, 34, 34, TEMA.fraca)
            txt(62, y, caber(v.lugar, "p", 560), "p", TEMA.fraca)
            y += 22
        end
        ret(28, y, 634, 2, TEMA.linha)
        local corpo = quebrar(v.texto, "p", 634)
        local pula = min(41, floor((1106 - y) / max(#corpo, 1)))
        for k, s in ipairs(corpo) do txt(28, y + 14 + k * pula, s, "p", TEMA.tinta) end
        dica(LG("← → outra matéria     B voltar", "← → next story     B back"))
    end
end
local APPS: any = {
    tempo = { id = "leonida_tempo", nome = { "Tempo", "Weather" }, icone = "icone.png", fonte = "leonida.tempo", paginas = PAGINAS, n = N_TEMPO, tenta = 0 },
    noticias = { id = "leonida_noticias", nome = { "Notícias", "News" }, icone = "icone_noticias.png", fonte = "leonida.noticias", paginas = JORNAL, n = 5, tenta = 0, jornal = true },
}
local ORDEM = { APPS.tempo, APPS.noticias }
local atual: any = APPS.tempo -- o app que esta aberto

-- ============================================================================ imagens
local quadros = { n = nil :: number?, em = 0, ticks = 0, tempo = 0 } -- relogio do jogo (para na pausa)
local presas: { any } = {} -- imagens a devolver: {img, tick, livre_em}
local n_img = 0
local atlas: any = nil
local ceus: { [string]: any } = {}
local extras: { [string]: any } = {}

local function devolver(img: any)
    if img and img.key then table.insert(presas, { img = img, tick = quadros.ticks, em = quadros.tempo + 0.15 }) end
end
local function cuidar_presas()
    for i = #presas, 1, -1 do
        local p = presas[i]
        if quadros.ticks - p.tick >= 5 and quadros.tempo >= p.em then
            local ok, feito = pcall(gui.picture_release, p.img.key)
            if ok and feito == true then
                table.remove(presas, i)
            else -- o jogo ainda segura: pede de novo (nunca esquece, senao o mesmo arquivo nao entraria mais)
                p.vezes = (p.vezes or 0) + 1
                p.tick, p.em = quadros.ticks, quadros.tempo + (if p.vezes > 20 then 15 else 1)
            end
        end
    end
end
local function carregar(arquivo: string): any
    -- o VISE recusa (invalid_arg) um arquivo que ainda esta carregado: se ele esta na fila de devolucao, pega de volta.
    -- Era isso que fechava o Noticias quando aberto uns 6 s depois de fechar o Tempo (24/12)
    for i, p in ipairs(presas) do
        if p.img.arq == arquivo then table.remove(presas, i); return p.img end
    end
    n_img += 1
    local nome = "leonida_app_" .. n_img
    local ok, key, porque = pcall(gui.picture_load, PASTA .. arquivo, nome)
    if ok and type(key) == "string" then return { key = key, nome = vise.joaat(nome), arq = arquivo } end
    log("imagem " .. arquivo .. " nao carregou: " .. tostring(if ok then porque else key))
    return nil
end

-- desenha uma imagem na tela do celular; uv em 0..1
local function sprite(img: any, x: number, y: number, w: number, h: number, cor: any?, u1: number?, v1: number?, u2: number?, v2: number?)
    local c = cor or BRANCO
    N.call(SPRITE, SPRITE_SIG, img.key, img.nome, (x + w / 2) / W, (y + h / 2) / H, w / W, h / H, 0,
        c[1], c[2], c[3], floor((c[4] or 1) * 255 + 0.5), u1 or 0, v1 or 0, u2 or 1, v2 or 1)
end
local function peca(nome: string, x: number, y: number, w: number, h: number, cor: any?)
    local f = FOTOS[nome]
    if f then -- foto do jornal: corta os lados quando o quadro e mais estreito
        if not extras.fotos or x >= W or x + w <= 0 then return end
        local larg = min(f[3], f[4] * w / h)
        local fx = f[1] + (f[3] - larg) / 2
        sprite(extras.fotos, x, y, w, h, cor, (fx + 0.5) / 1024, (f[2] + 0.5) / 1992, (fx + larg - 0.5) / 1024, (f[2] + f[4] - 0.5) / 1992) -- 1992 = altura da folha de fotos
        return
    end
    local a = F.atlas[nome]
    if not a or x >= W or x + w <= 0 then return end
    sprite(atlas, x, y, w, h, cor, (a[1] + 0.5) / 1024, (a[2] + 0.5) / 1024, (a[1] + a[3] - 0.5) / 1024, (a[2] + a[4] - 0.5) / 1024)
end

-- ============================================================================ estado do app
local aberto = false
local aberto_em = 0
local atlas_tenta = 0
local fechando = false
local travar_ate = 0
local pagina = 1
local rt: any = { id = nil, ent = nil, original = nil, preso = false, desenhos = 0, devolvendo = false, calma = nil }
local rt_velhos: { any } = {}
local camada: any = nil -- {img, ic, pag, sig}
local camada_sai: any = nil
local desliza = 0 -- 1 -> 0 durante a troca
local sentido = 1
local obra: any = nil -- pintura em andamento
local dados_em = -1
local anim = 0
local relampago_em, relampago = 0, 0
local apertado: { [string]: boolean } = {}
local limpar_em: number? = nil
local avisos_novos = false

local function jogo_andou(): boolean
    local ok, n = pcall(N.call, QUADRO, "->i32")
    if ok and type(n) == "number" then
        if n == quadros.n then return false end
        quadros.n = n
    end
    local t = relogio()
    local falta = t - quadros.em
    quadros.em = t
    quadros.ticks += 1
    quadros.tempo += min(falta, 0.1)
    if falta > PAUSA then
        for _, p in ipairs(presas) do p.em = max(p.em, quadros.tempo + ACALMA) end
        for _, v in ipairs(rt_velhos) do v.em = quadros.tempo + ACALMA end
        if rt.calma then rt.calma = quadros.tempo + ACALMA end
    end
    return true
end

-- ---- aparelho na mao
local function aparelho(): string?
    local ped = N.call("PLAYER::PLAYER_PED_ID", "->h")
    if not valido(ped) then return nil end
    local modelo = N.call("MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u32", ped)
    if type(modelo) ~= "number" or modelo == 0 then return nil end
    for _, nome in ipairs({ "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" }) do
        local e = N.call(nome, "h->h", ped)
        if valido(e) and N.call("ENTITY::GET_ENTITY_MODEL", "h->u32", e) == modelo then return e end
    end
    return nil
end
local function por_tela(e: string, id: number) N.call("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", e, 0, id) end
local function rt_novo() return { id = nil, ent = nil, original = nil, preso = false, desenhos = 0, devolvendo = false, calma = nil } end
local function soltar_rt(id: number) pcall(N.call, "GRAPHICS::_DEALLOCATE_RENDER_TARGET", "i32->", id) end

-- devolve ao celular a tela dele e solta a nossa (em segundo plano); true quando terminou
local function devolver_tela(): boolean
    if not rt.id then return true end
    if not rt.devolvendo then
        rt.devolvendo = true
        if rt.preso and valido(rt.ent) then
            local ok, err = pcall(por_tela, rt.ent, rt.original)
            if not ok then
                log("nao deu para devolver a tela: " .. tostring(err))
                rt = rt_novo()
                return true
            end
        end
        rt.calma = quadros.tempo + ACALMA
        return false
    end
    if quadros.tempo < rt.calma then return false end
    soltar_rt(rt.id)
    rt = rt_novo()
    return true
end

-- ---- pintura aos poucos
local PINTAR: { [string]: (...any) -> () } = {
    txt = pintar_texto, cartao = pintar_cartao, ret = pintar_ret, faixa = pintar_faixa, curva = pintar_curva,
}
local function montar_pagina(n: number): any
    novo_quadro()
    atual.paginas[n]()
    P.pag, P.tema = n, TEMA
    P.assinatura = n .. "|" .. table.concat(P.sig, "|")
    P.sig = nil
    return P
end
local function pedir_pagina(n: number, animar: boolean)
    if not d or not letras_prontas then return end
    local ok, p = pcall(montar_pagina, n)
    if not ok then
        log("pagina " .. n .. ": " .. tostring(p))
        return
    end
    if camada and camada.pag == n and camada.sig == p.assinatura and not animar then
        camada.ic, camada.alvos = p.ic, p.alvos
        if obra and obra.p.pag == n then obra = nil end
        return
    end
    if obra and obra.p.assinatura == p.assinatura then return end
    obra = { p = p, i = 0, animar = animar }
end
local function trabalhar()
    local o = obra
    if not o then return end
    custo = 0
    if o.i == 0 then
        limpar_tela()
        o.i = 1
    end
    local ops = o.p.ops
    while o.i <= #ops and custo < CUSTO_TICK do
        local k = ops[o.i]
        PINTAR[k[1]](select(2, table.unpack(k, 1, 8)))
        o.i += 1
    end
    if o.i <= #ops then return end
    n_img += 1
    local nome = "leonida_app_" .. n_img
    local ok, key, porque = pcall(gui.picture_rgba, nome, W, H, tela)
    if not ok or type(key) ~= "string" then
        log("pagina nao subiu: " .. tostring(if ok then porque else key))
        obra = nil
        return
    end
    local nova = { img = { key = key, nome = vise.joaat(nome) }, ic = o.p.ic, pag = o.p.pag, sig = o.p.assinatura, alvos = o.p.alvos, tema = o.p.tema }
    if camada then
        if o.animar then
            if camada_sai then devolver(camada_sai.img) end
            camada_sai = camada
            desliza = 1
        else
            devolver(camada.img)
        end
    end
    camada = nova
    obra = nil
end

-- ---- desenho de cada quadro
local function desenhar_camada(c: any, dx: number)
    sprite(c.img, dx, 0, W, H)
    for _, k in ipairs(c.ic) do peca(k[1], k[2] + dx, k[3], k[4], k[5], k[6]) end
end
-- a barra que mostra o que esta escolhido (noticia ou ajuste): desliza de um para o outro
local function marcar_escolha(e: any, dt: number, cor: any)
    local alvo = camada and desliza <= 0 and camada.alvos and camada.alvos[e.sel]
    if not alvo then e.by = nil; return end
    if not e.by then e.by, e.bh = alvo.y, alvo.h end
    local k = min(1, dt * 16)
    e.by += (alvo.y - e.by) * k
    e.bh += (alvo.h - e.bh) * k
    peca("u_cheio", 10, e.by + 16, 9, e.bh - 32, cor)
end
-- fundo liso do jornal
local function fundo_do_jornal(dt: number, tema: any)
    peca("u_cheio", -2, -2, W + 4, H + 4, tema.fundo)
    marcar_escolha(jornal, dt, tema.acento)
end
-- ceu claro demais apaga as letras brancas na tela do celular (visto num quarto escuro, em dia nublado): nesses, um tom mais fechado
local FECHA: { [string]: { number } } = { nublado = { 150, 160, 178, 1 }, neblina = { 158, 166, 180, 1 }, chuva = { 196, 202, 214, 1 }, dia_nuvens = { 206, 214, 228, 1 } }
local function ceu_do_tempo(dt: number)
    local nome = (d and d.ceu) or "dia"
    local c = ceus[nome]
    if c == nil and next(ceus) ~= nil then
        for _, v in pairs(ceus) do if v then c = v end end
    end
    if c then sprite(c, 0, 0, W, H, FECHA[nome]) else peca("u_cheio", 0, 0, W, H, { 26, 62, 110, 1 }) end
    -- nuvens andando com o vento
    if extras.nuvens and d then
        local v = 8 + min(60, d.vento_n or 0) * 0.9
        local x = (anim * v) % 1400
        local t = if d.noite then { 150, 165, 205, 0.55 } elseif nome == "nublado" or nome == "neblina" then { 186, 194, 208, 0.5 } else { 255, 255, 255, 0.75 }
        sprite(extras.nuvens, x - 1400, 40, 1400, 560, t)
        if x < W then sprite(extras.nuvens, x, 40, 1400, 560, t) end
    end
    if extras.chuva and d and (d.chuva or 0) > 0.02 then
        local a = min(1, 0.35 + d.chuva * 0.65)
        for i = 1, if d.chuva > 0.45 then 2 else 1 do
            local esc = if i == 1 then 1 else 1.45
            local y = (anim * (1500 + 500 * i)) % (H * esc)
            sprite(extras.chuva, 0, y - H * esc, W * esc, H * esc, { 255, 255, 255, a })
            sprite(extras.chuva, 0, y, W * esc, H * esc, { 255, 255, 255, a })
        end
    end
    if d and d.raios then
        if anim > relampago_em then
            relampago_em = anim + 2.5 + math.random() * 6
            relampago = 1
        end
        if relampago > 0.02 then
            peca("u_cheio", 0, 0, W, H, { 225, 232, 255, relampago * 0.5 })
            relampago *= 0.72
        end
    end
end
local function desenhar(dt: number)
    anim += dt
    local tinta = BRANCO
    if atual.jornal then
        local tema = (camada and camada.tema) or TEMA -- as cores sao as da pagina que ja esta na tela
        fundo_do_jornal(dt, tema)
        tinta = tema.tinta
    else ceu_do_tempo(dt) end
    -- paginas
    if desliza > 0 then
        desliza = max(0, desliza - dt / 0.26)
        local e = desliza * desliza * (3 - 2 * desliza)
        if camada_sai then desenhar_camada(camada_sai, -sentido * W * (1 - e)) end
        if camada then desenhar_camada(camada, sentido * W * e) end
        if desliza <= 0 and camada_sai then
            devolver(camada_sai.img)
            camada_sai = nil
        end
    elseif camada then
        desenhar_camada(camada, 0)
        if not atual.jornal and camada.pag == PAG_AJUSTES then marcar_escolha(ajuste, dt, AZUL) end
    end
    -- barra de cima: relogio do jogo, sinal e bateria
    if d then
        local h, m = floor(d.hora) % 24, floor((d.hora % 1) * 60)
        local x = 46
        for ch in string.gmatch(string.format("%d:%02d", h, m), ".") do
            local n = if ch == ":" then "c_p" else "c_" .. ch
            local a = F.atlas[n]
            peca(n, x, 16, a[3], a[4], tinta)
            x += a[3]
        end
        peca("u_sinal", 556, 18, 36, 36, tinta)
        peca("u_bateria", 600, 16, 44, 44, tinta)
    end
    if pagina > atual.n then return end -- materia aberta: sem bolinhas
    for i = 1, atual.n do
        local on = i == pagina
        local s = if on then 20 else 15
        local cor = { tinta[1], tinta[2], tinta[3], if on then 1 else 0.4 }
        if d and d.alertas and i == PAG_ALERTAS and #d.alertas > 0 and d.alertas[1].nivel >= 1 then cor = { 255, 120, 90, if on then 1 else 0.85 } end
        peca("u_bola", 345 + (i - (atual.n + 1) / 2) * 34 - s / 2, 1172 - s / 2, s, s, cor)
    end
end

local function renderizar(dt: number)
    local e = aparelho()
    if not e then
        if not rt.preso and relogio() - aberto_em < ESPERA_MAO then return end
        error("o celular nao esta na mao")
    end
    if rt.id and rt.ent ~= e then
        if valido(rt.ent) then error("o celular mudou") end
        table.insert(rt_velhos, { id = rt.id, em = quadros.tempo + ACALMA })
        rt = rt_novo()
    end
    if not rt.id then
        local id = N.call("GRAPHICS::_ALLOCATE_RENDER_TARGET", "i32,i32,i32,b->i32", W, H, 28, false)
        if type(id) ~= "number" or id <= 0 then error("sem render target") end
        rt.id, rt.ent = id, e
    end
    if rt.desenhos >= 3 and not rt.preso then
        local orig = N.call("HUD::_GET_ENTITY_RENDER_TARGET_ID", "h,i32->i32", e, 0)
        if type(orig) ~= "number" or orig <= 0 or orig == rt.id then error("o celular nao tem tela para trocar") end
        rt.original, rt.preso = orig, true
        por_tela(e, rt.id)
    end
    local padrao = N.call("HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID", "->i32")
    N.call("HUD::SET_TEXT_RENDER_ID", "i32->", rt.id)
    local ok, err = pcall(desenhar, dt)
    N.call("HUD::SET_TEXT_RENDER_ID", "i32->", padrao)
    if not ok then error(err) end
    rt.desenhos += 1
end

-- ---- abrir e fechar
local function fechar(motivo: string)
    if not aberto then return end
    aberto = false
    log("fechou (" .. motivo .. ")")
    if atual.tile and type(phone.overlay_set) == "function" then pcall(phone.overlay_set, atual.tile, false) end
    fechando = rt.id ~= nil
    obra = nil
    travar_ate = relogio() + TRAVA_DEPOIS
    limpar_em = relogio() + 6
end
local function abrir(app: any)
    if aberto then return end
    aberto, aberto_em, atlas_tenta = true, relogio(), 0
    if app ~= atual then -- outro app: as paginas do anterior nao servem
        atual.d = d
        for _, c in ipairs({ camada or false, camada_sai or false }) do if c then devolver((c :: any).img) end end
        camada, camada_sai, desliza, obra = nil, nil, 0, nil
        atual, d = app, app.d
    end
    if fechando and rt.id then
        fechando = false
        if rt.devolvendo then rt.preso = false end
        rt.devolvendo, rt.calma = false, nil
    end
    limpar_em = nil
    dados_em = -1
    if app.jornal then
        pagina, jornal.sel, jornal.materia, jornal.by = 1, 1, nil, nil
        pcall(vise.exports.call, app.fonte, "vistas")
    else
        pagina = if avisos_novos then PAG_ALERTAS else 1
        avisos_novos, ajuste.sel = false, 0
    end
    app.ponto = false
    if app.tile and type(phone.app_dot) == "function" then pcall(phone.app_dot, app.tile, false) end
    if app.tile and type(phone.overlay_set) == "function" then pcall(phone.overlay_set, app.tile, true, app.rotulo or app.nome[1]) end
    -- um botao ja apertado (o que abriu o app) so vale depois de solto
    for _, b in ipairs({ "esq", "dir", "volta", "ok", "cima", "baixo" }) do apertado[b] = true end
    log("aberto: " .. app.id)
end
local BOTOES = {
    { "esq", { "DPAD_LEFT", "LB" }, { "LEFT" } },
    { "dir", { "DPAD_RIGHT", "RB" }, { "RIGHT" } },
    { "volta", { "B" }, { "BACKSPACE", "R", "ESCAPE" } },
    { "ok", { "A" }, { "RETURN" } },
    { "cima", { "DPAD_UP" }, { "UP" } },
    { "baixo", { "DPAD_DOWN" }, { "DOWN" } },
}
local function botao(k: any): boolean -- true so no momento em que aperta
    local down = false
    for _, b in ipairs(k[2]) do
        local ok, v = pcall(vise.input.pad_is_down, b)
        if ok and v then down = true end
    end
    for _, b in ipairs(k[3]) do
        local ok, v = pcall(vise.input.is_down, b)
        if ok and v then down = true end
    end
    local antes = apertado[k[1]]
    apertado[k[1]] = down
    return down and not antes
end
local function soltar_imagens()
    for _, c in ipairs({ camada or false, camada_sai or false }) do if c then devolver((c :: any).img) end end
    camada, camada_sai, desliza = nil, nil, 0
    for _, v in pairs(ceus) do if v then devolver(v) end end
    for _, v in pairs(extras) do if v then devolver(v) end end
    if atlas then devolver(atlas) end
    ceus, extras, atlas = {}, {}, nil
    tela = buffer.create(0)
end

-- os dois icones na tela inicial do celular (o de noticias so com a redacao funcionando) e a bolinha de novidade
local comecou = relogio()
local prox_ponto = 0
local function cuidar_dos_icones(t: number)
    for _, a in ipairs(ORDEM) do
        if a.tile == nil and t >= a.tenta then
            a.tenta = t + 3
            local tem = vise.exports.has(a.fonte)
            if gui.available() and (tem or (not a.jornal and t - comecou > 25)) then
                local ok, e = pcall(vise.exports.call, "leonida.estado")
                a.rotulo = a.nome[if ok and type(e) == "table" and e.en == true then 2 else 1]
                a.img = a.img or carregar(a.icone)
                local id, err = phone.app_add(a.id, a.rotulo, a.img and a.img.key or nil)
                if type(id) == "number" then
                    a.tile = id
                    log("app " .. a.rotulo .. " na tela inicial do celular")
                elseif err ~= "unavailable" then
                    a.tenta = t + 20
                    log("o celular ainda nao aceitou o app " .. a.rotulo .. " (" .. tostring(err) .. ")")
                end
            end
        end
    end
    local j = APPS.noticias
    if t >= prox_ponto and j.tile and not aberto and type(phone.app_dot) == "function" then
        prox_ponto = t + 5
        local ok, r = pcall(vise.exports.call, j.fonte, "novas")
        local tem = ok and type(r) == "table" and (tonumber(r.novas) or 0) > 0
        if tem ~= (j.ponto == true) then j.ponto = tem; pcall(phone.app_dot, j.tile, tem) end
    end
end
-- botoes do jornal: escolher, ler, voltar para a lista; devolve quantas paginas andar e se fechou
local function botoes_do_jornal(): (number, boolean)
    local cima, baixo, ok, volta = botao(BOTOES[5]), botao(BOTOES[6]), botao(BOTOES[4]), botao(BOTOES[3])
    local esq, dir = botao(BOTOES[1]), botao(BOTOES[2])
    local lista = d and d.lista or {}
    if desliza > 0 or (obra and obra.animar) then return 0, false end
    local function abrir_materia(i: number, lado: number)
        local v = lista[i]
        if not v then return end
        jornal.materia = v
        pcall(vise.exports.call, atual.fonte, "ler", v.k)
        v.nova = false
        if pagina <= atual.n then jornal.volta = pagina end
        pagina, sentido, obra = atual.n + 1, lado, nil
        pedir_pagina(pagina, true)
    end
    if pagina > atual.n then -- lendo
        if volta then
            jornal.materia = nil
            pagina, sentido, obra = jornal.volta, -1, nil
            pedir_pagina(pagina, true)
        elseif dir or esq then -- a lista pode ter mudado enquanto lia: acha a materia pela chave
            local onde = 0
            for i, v in ipairs(lista) do if jornal.materia and v.k == jornal.materia.k then onde = i end end
            abrir_materia(onde + (if dir then 1 else -1), if dir then 1 else -1)
        end
        return 0, false
    end
    if volta then return 0, true end
    local alvos = camada and camada.alvos or {}
    if #alvos > 0 then
        if baixo then jornal.sel = min(#alvos, jornal.sel + 1) elseif cima then jornal.sel = max(1, jornal.sel - 1) end
        jornal.sel = max(1, min(#alvos, jornal.sel))
        if ok then abrir_materia(alvos[jornal.sel].i, 1); return 0, false end
    end
    local vai = if dir then 1 elseif esq then -1 else 0
    if vai ~= 0 and pagina + vai >= 1 and pagina + vai <= atual.n then jornal.sel, jornal.by = 1, nil end
    return vai, false
end

local function tick(dt: number)
    local t = relogio()
    cuidar_dos_icones(t)
    if not N.available() then
        if aberto then fechar("jogo indisponivel") end
        return
    end
    local andou = jogo_andou()
    local abre: any = nil
    for _, a in ipairs(ORDEM) do
        if a.tile then
            local n = phone.app_poll(a.tile)
            if type(n) == "number" and n > 0 then abre = a end
        end
    end
    if t < travar_ate then
        for _, c in ipairs(BLOQUEAR) do N.call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, false) end
    end
    if andou then
        cuidar_presas()
        if fechando and devolver_tela() then fechando = false end
        for i = #rt_velhos, 1, -1 do
            if quadros.tempo >= rt_velhos[i].em then soltar_rt(table.remove(rt_velhos, i).id) end
        end
        if limpar_em and t > limpar_em and not fechando and not aberto then
            limpar_em = nil
            soltar_imagens()
        end
    end
    if abre and phone.is_open() then abrir(abre) end
    if not aberto then return end
    if not phone.is_open() then
        fechar("celular guardado")
        return
    end
    for _, c in ipairs(BLOQUEAR) do N.call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, c, false) end
    local vai, sair = 0, false
    if atual.jornal then vai, sair = botoes_do_jornal()
    else
        sair = botao(BOTOES[3])
        local esq, dir, ok = botao(BOTOES[1]), botao(BOTOES[2]), botao(BOTOES[4])
        local cima, baixo = botao(BOTOES[5]), botao(BOTOES[6])
        if pagina == PAG_AJUSTES then
            local n = if ajuste.lista then #ajuste.lista else 0
            if baixo then ajuste.sel = min(n, ajuste.sel + 1) elseif cima then ajuste.sel = max(min(1, n), ajuste.sel - 1) end
            if ok and ajuste.sel > 0 and desliza <= 0 then
                pedir_ajustes(ajuste.sel)
                dados_em = -1 -- mostra ja
            end
            ok = false
        end
        if esq then vai = -1 elseif dir or ok then vai = 1 end
    end
    if sair then
        fechar("voltar")
        return
    end
    if not andou then return end
    -- uma imagem nova por tick, para nao travar
    if not atlas then
        if t < atlas_tenta then return end
        atlas = carregar("atlas.png")
        if not atlas then -- tenta de novo por uns segundos; ate la a tela continua a do proprio celular
            if t - aberto_em > 4 then error("sem o atlas do app") end
            atlas_tenta = t + 0.4
            return
        end
    elseif preparar_letras(70) then
        local falta = not atual.jornal and d and d.ceu and ceus[d.ceu] == nil and d.ceu
        if atual.jornal then
            if extras.fotos == nil then extras.fotos = carregar("fotos.png") or false end
        elseif falta then
            local velho = nil
            for k, v in pairs(ceus) do velho = k; if v then devolver(v) end end
            if velho then ceus[velho] = nil end
            ceus[falta] = carregar("ceu_" .. falta .. ".png") or false
        elseif extras.nuvens == nil then
            extras.nuvens = carregar("nuvens.png") or false
        elseif extras.chuva == nil then
            extras.chuva = carregar("chuva.png") or false
        end
    end
    if t - dados_em > 1 or dados_em < 0 then
        dados_em = t
        local ok, r = pcall(vise.exports.call, atual.fonte)
        if ok and type(r) == "table" and (r.horas or (atual.jornal and r.lista and r.eco)) then d = r; atual.d = r end
        if d and atual.jornal then TEMA = if d.noite then ESCURO else CLARO end
        if pagina == PAG_AJUSTES and not atual.jornal then pedir_ajustes() end
        if d and desliza <= 0 then pedir_pagina(pagina, false) end
    end
    if d and vai ~= 0 and desliza <= 0 and not (obra and obra.animar) then
        local nova = pagina + vai
        if nova >= 1 and nova <= atual.n then
            pagina, sentido, ajuste.sel = nova, vai, 0
            obra = nil
            if nova == PAG_AJUSTES and not atual.jornal then pedir_ajustes() end
            pedir_pagina(pagina, true)
        end
    end
    trabalhar()
    if atlas then renderizar(dt) end
end

local ultimo_erro: string? = nil
vise.on_tick(function(dt)
    local ok, err = pcall(tick, dt or 1 / 30)
    if not ok then
        local e = tostring(err)
        if aberto then fechar("erro: " .. e) elseif e ~= ultimo_erro then log(e) end
        ultimo_erro = e
    end
end)

-- alerta grave do Leonida Viva: bolinha no icone e o app abre direto na pagina de alertas
vise.events.on("leonida:alerta", function(m)
    if type(m) ~= "table" or aberto then return end
    avisos_novos = true
    if APPS.tempo.tile and type(phone.app_dot) == "function" then pcall(phone.app_dot, APPS.tempo.tile, true) end
end)

vise.on_unload(function(motivo)
    if aberto then fechar("descarregando") end
    if not rt.devolvendo then pcall(devolver_tela) end
    if motivo ~= "shutdown" then for _, a in ipairs(ORDEM) do if a.tile then pcall(phone.app_remove, a.tile) end end end
end)

-- para a bancada de testes (fora do jogo)
local _okb, bancada = pcall(function() return (vise :: any).__bancada end)
if type(bancada) == "table" then
    bancada.tempo = {
        dados = function(x) d = x end, letras = preparar_letras, pedir = pedir_pagina, trabalhar = trabalhar,
        desenhar = desenhar, camada = function() return camada, tela, obra end, paginas = N_TEMPO, jornal = jornal, ajuste = ajuste, APPS = APPS,
        app = function(n) atual = APPS[n] end, tick = tick, estado = function() return { aberto = aberto, pagina = pagina, desliza = desliza, app = atual.id, erro = ultimo_erro } end,
        imagens = function() atlas = atlas or carregar("atlas.png"); if atual.jornal then extras.fotos = extras.fotos or carregar("fotos.png"); return end; extras.nuvens = extras.nuvens or carregar("nuvens.png"); extras.chuva = extras.chuva or carregar("chuva.png"); ceus[d.ceu] = ceus[d.ceu] or carregar("ceu_" .. d.ceu .. ".png") end,
        pagina = function(n) pagina = n end, custo = function() return custo end, caber = caber,
    }
end
log("pronto")
