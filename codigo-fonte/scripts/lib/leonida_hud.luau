-- Leonida Viva: motor de desenho do HUD so com "telas" (canvas) do VISE. (v8)
--
-- Por que: no VISE, carregar fonte (vise.ui.load_font) estraga a textura do ImGui: o texto
-- vira quadradinhos e draw_rect/draw_line somem (visto no jogo em 13/12/2026). Canvas usam
-- texturas proprias e sempre aparecem. Aqui o proprio script monta as letras (Segoe UI em
-- alta resolucao, de leonida_fonte.luau), os circulos, os aneis e os icones num atlas e
-- desenha cada pedaco com um recorte (push_clip_rect).
--
-- v8 (13/12/2026 13h): o v7 piscava sem parar. Causas e correcoes:
--  * cada texto diferente (relogio, graus...) virava uma imagem nova no atlas; o atlas enchia,
--    o motor tentava criar outro de 2 MB, a memoria do script (8 MB no VISE) acabava e o
--    desenho do quadro inteiro abortava ("not enough memory"), quadro sim, quadro nao.
--    Agora o atlas e UM so, criado no comeco, e guarda LETRAS (nao frases): o conjunto e
--    fechado (cada letra em cada tamanho uma vez), entao ele nunca enche nem aloca de novo.
--  * o atlas era enviado e desenhado no mesmo quadro. Agora ha duas telas com o mesmo
--    conteudo: envia para a de tras, espera 2 quadros e so entao troca (nada some no envio).
--  * aneis com 32 passos (eram 48) e nenhuma memoria guardada sem necessidade.
--
-- Uso: local E = require("leonida_hud")(vise.ui, require("leonida_fonte"), BASE.icones, relogio)
--   E.quadro() no comeco do desenho, E.fim() no fim (envia o que foi montado).
--   E.texto / E.medir / E.ret / E.circ / E.anel / E.icone / E.pincel / E.linha_h / E.maiusc

return function(ui: any, F: any, icones_rle: string?, relogio: (() -> number)?)
    local E: any = { ok = false, motivo = "", n = 0, n_montados = 0, quadro_n = 0, pronto = false, limpezas = 0 }
    if type(ui) ~= "table" or type(ui.canvas_create) ~= "function" or type(ui.canvas_draw) ~= "function"
        or type(ui.canvas_update) ~= "function" or type(ui.push_clip_rect) ~= "function" then
        E.motivo = "VISE sem canvas/recorte"
        return E
    end
    if type(F) ~= "table" or type(F.r) ~= "table" or type(F.b) ~= "table" then
        E.motivo = "sem letras (leonida_fonte)"
        return E
    end

    local floor, ceil, max, min, sqrt = math.floor, math.ceil, math.max, math.min, math.sqrt
    local function arred(v: number): number return floor(v + 0.5) end

    -- ---------------------------------------------------------------- dados compactados
    local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local TOK: { [number]: number } = {}
    for i = 1, 64 do TOK[string.byte(B64, i)] = i - 1 end
    -- transparencia (0..255) de n pixels
    local function decodificar(s: string, n: number): buffer
        local b = buffer.create(max(n, 1))
        local pos = 0
        for i = 1, #s do
            local t = TOK[string.byte(s, i)]
            if t then
                if t < 14 then
                    if pos < n then buffer.writeu8(b, pos, (t + 1) * 17) end
                    pos += 1
                elseif t < 39 then
                    pos += t - 13
                else
                    local run = t - 38
                    local fim = min(pos + run, n)
                    if fim > pos then buffer.fill(b, pos, 255, fim - pos) end
                    pos += run
                end
                if pos >= n then break end
            end
        end
        return b
    end

    -- ---------------------------------------------------------------- letras
    -- IMPORTANTE: nada pesado aqui. O VISE recusa o script inteiro se o carregamento passar do
    -- tempo ("Luau execution budget exceeded"). As letras e a pincelada sao preparadas aos
    -- poucos em E.quadro(), alguns milissegundos por quadro.
    local FONTES: { [string]: any } = {}
    for _, id in ipairs({ "r", "b" }) do
        local f = F[id]
        FONTES[id] = { em = f.em, asc = f.asc, desc = f.desc, cap = f.cap or (f.em * 0.7), g = {},
            pos = 1, pronta = false }
    end
    E.CAPITAL = FONTES.r.cap / FONTES.r.em
    local PADRAO_LETRA = "(%d+) (%S+) (%S+) (%S+) (%d+) (%d+) (%S+)"
    -- le ate 'max_n' letras da fonte; devolve true quando terminou
    local function ler_letras(id: string, max_n: number): boolean
        local f = FONTES[id]
        if f.pronta then return true end
        local txt = F[id].letras
        if type(txt) ~= "string" then f.pronta = true; return true end
        for _ = 1, max_n do
            local _i, fim, cp, adv, x0, y0, w, h, d = string.find(txt, PADRAO_LETRA, f.pos)
            if fim == nil then
                f.pronta = true
                F[id].letras = nil -- libera ~45 KB (cada letra ja guardou o seu pedaco)
                return true
            end
            f.g[tonumber(cp) :: number] = {
                adv = tonumber(adv) or 0, x0 = tonumber(x0) or 0, y0 = tonumber(y0) or 0,
                w = tonumber(w) or 0, h = tonumber(h) or 0, d = d,
            }
            f.pos = fim + 1
        end
        return false
    end

    -- UTF-8 -> codigos (o Luau do VISE nao tem utf8)
    local cache_cod: { [string]: { number } } = {}
    local n_cod = 0
    local function codigos(txt: string): { number }
        local c = cache_cod[txt]
        if c then return c end
        local out = {}
        local i, n = 1, #txt
        while i <= n do
            local b = string.byte(txt, i)
            local cp, len = b, 1
            if b >= 0xF0 then
                cp = (b % 8) * 262144 + ((string.byte(txt, i + 1) or 128) % 64) * 4096
                    + ((string.byte(txt, i + 2) or 128) % 64) * 64 + ((string.byte(txt, i + 3) or 128) % 64)
                len = 4
            elseif b >= 0xE0 then
                cp = (b % 16) * 4096 + ((string.byte(txt, i + 1) or 128) % 64) * 64 + ((string.byte(txt, i + 2) or 128) % 64)
                len = 3
            elseif b >= 0xC0 then
                cp = (b % 32) * 64 + ((string.byte(txt, i + 1) or 128) % 64)
                len = 2
            end
            table.insert(out, cp)
            i += len
        end
        if n_cod > 300 then cache_cod = {}; n_cod = 0 end
        cache_cod[txt] = out
        n_cod += 1
        return out
    end
    local function utf8_de(cp: number): string
        if cp < 0x80 then return string.char(cp) end
        if cp < 0x800 then return string.char(0xC0 + floor(cp / 64), 0x80 + cp % 64) end
        return string.char(0xE0 + floor(cp / 4096), 0x80 + floor(cp / 64) % 64, 0x80 + cp % 64)
    end
    -- MAIUSCULAS com acentos (titulos)
    local cache_mai: { [string]: string } = {}
    local n_mai = 0
    function E.maiusc(txt: string): string
        local c = cache_mai[txt]
        if c then return c end
        local out = {}
        for _, cp in ipairs(codigos(txt)) do
            if (cp >= 97 and cp <= 122) or (cp >= 0xE0 and cp <= 0xFE and cp ~= 0xF7) then cp -= 32 end
            table.insert(out, utf8_de(cp))
        end
        c = table.concat(out)
        if n_mai > 100 then cache_mai = {}; n_mai = 0 end
        cache_mai[txt] = c
        n_mai += 1
        return c
    end

    local function letra(f: any, cp: number): any
        local g = f.g[cp]
        if g then return g end
        if cp == 0x2212 then return f.g[45] or f.g[63] end
        return f.g[63] or f.g[32] or { adv = 0, x0 = 0, y0 = 0, w = 0, h = 0, d = "-" }
    end

    -- pesos de reamostragem por area (serve para diminuir e para aumentar)
    local function pesos(nsrc: number, esc: number, off: number): (number, { { number } })
        local nt = max(1, ceil(nsrc * esc + off))
        local lista = {}
        for i = 0, nt - 1 do
            local a = (i - off) / esc
            local b = (i + 1 - off) / esc
            local item = {}
            local j0 = max(0, floor(a))
            local j1 = min(nsrc - 1, ceil(b) - 1)
            item[1] = j0
            for j = j0, j1 do
                local ov = min(b, j + 1) - max(a, j)
                table.insert(item, if ov > 0 then ov * esc else 0)
            end
            lista[i + 1] = item
        end
        return nt, lista
    end
    -- reamostra um bitmap de transparencia (w x h) para a escala esc, com deslocamento subpixel
    local function reamostrar(src: buffer, w: number, h: number, esc: number, offx: number, offy: number): (buffer, number, number)
        local tw, px = pesos(w, esc, offx)
        local th, py = pesos(h, esc, offy)
        local tmp = buffer.create(tw * h * 4) -- f32 (passada horizontal)
        for y = 0, h - 1 do
            local base = y * w
            for x = 0, tw - 1 do
                local it = px[x + 1]
                local j0 = it[1]
                local s = 0
                for k = 2, #it do
                    s += buffer.readu8(src, base + j0 + k - 2) * it[k]
                end
                buffer.writef32(tmp, (y * tw + x) * 4, s)
            end
        end
        local out = buffer.create(tw * th)
        for y = 0, th - 1 do
            local it = py[y + 1]
            local j0 = it[1]
            for x = 0, tw - 1 do
                local s = 0
                for k = 2, #it do
                    s += buffer.readf32(tmp, ((j0 + k - 2) * tw + x) * 4) * it[k]
                end
                buffer.writeu8(out, y * tw + x, min(255, arred(s)))
            end
        end
        return out, tw, th
    end

    -- ---------------------------------------------------------------- atlas
    -- Um buffer so de 1024 x 256 RGBA (1 MB), criado aqui e reaproveitado: a memoria do script
    -- (8 MB no VISE, e o resto do mod ja usa uns 4) nunca cresce. O atlas "ativo" tem duas telas com o mesmo conteudo: desenha-se sempre da
    -- "frente"; o envio vai para a "de tras", que vira a frente 2 quadros depois (nada some no
    -- envio). Quando o ativo enche, ele e "selado": as duas telas recebem o conteudo final, a de
    -- tras e apagada e a da frente fica na placa de video para sempre; o buffer recomeca vazio
    -- num atlas novo. Ate 10 selados (limite do VISE: 16 telas por script; o motor usa no
    -- maximo 14: 10 selados + 2 do ativo + branco + pincelada).
    local AW, AH = 1024, 256
    local MAX_SELADOS = 10
    local BUF = buffer.create(AW * AH * 4)
    local atlas: { any } = {}
    local ativo: any = nil
    local function novo_ativo(): boolean
        local ok1, id1 = pcall(ui.canvas_create, AW, AH)
        if not ok1 or type(id1) ~= "number" then return false end
        local ok2, id2 = pcall(ui.canvas_create, AW, AH)
        buffer.fill(BUF, 0, 0)
        local at = {
            ids = { id1, if ok2 and type(id2) == "number" then id2 else id1 },
            frente = 1, ver = { 0, 0 }, quando = 0, esperando = false,
            prat = {}, ylivre = 0, gen = 0, usado = 0, fase = "ativo",
        }
        at.dupla = at.ids[1] ~= at.ids[2]
        table.insert(atlas, at)
        ativo = at
        return true
    end
    if not novo_ativo() then
        E.motivo = "nao criou o atlas (canvas)"
        return E
    end
    local itens: { [string]: any } = {}
    -- tamanhos de letra ja usados: numeros e sinais de cada um sao montados em segundo plano
    -- (E.fim), para que relogio, graus e porcentagens nunca esperem uma letra nova; e tamanhos
    -- de anel ja usados: as 28 pecas de cada um tambem
    local tam_vistos: { [string]: any } = {}
    local aquecer_letras: { any } = {}
    local aneis_vistos: { [string]: any } = {}
    local aquecer_aneis: { any } = {}

    -- todos os atlas cheios (quase impossivel): apaga tudo e recomeca
    local function recomecar()
        for _, at in ipairs(atlas) do
            pcall(ui.canvas_destroy, at.ids[1])
            if at.ids[2] ~= at.ids[1] then pcall(ui.canvas_destroy, at.ids[2]) end
        end
        atlas = {}
        ativo = nil
        itens = {}
        tam_vistos, aquecer_letras, aneis_vistos, aquecer_aneis = {}, {}, {}, {}
        E.limpezas += 1
        novo_ativo()
    end
    local function visivel(it: any): boolean
        local at = it.at
        return it.gen <= at.ver[at.frente]
    end
    local function lugar(at: any, w: number, h: number): (number?, number?)
        for _, p in ipairs(at.prat) do
            if p.h >= h and p.h <= h + 4 + floor(h / 5) and AW - p.x >= w then
                local x = p.x
                p.x += w
                return x, p.y
            end
        end
        if at.ylivre + h <= AH then
            local p = { y = at.ylivre, h = h, x = w }
            at.ylivre += h
            table.insert(at.prat, p)
            return 0, p.y
        end
        return nil, nil
    end
    -- reserva um retangulo w x h (com 1 px de folga em volta) no atlas ativo
    local function reservar(w: number, h: number): (boolean, number, number)
        local W, H = w + 2, h + 2
        if W > AW or H > AH then return false, 0, 0 end
        local at = ativo
        if at == nil or at.fase ~= "ativo" then return false, 0, 0 end -- selando: espera uns quadros
        local x, y = lugar(at, W, H)
        if x == nil then
            at.fase = "selando" -- cheio: sela este e abre outro (E.fim)
            return false, 0, 0
        end
        at.usado += W * H
        return true, (x :: number) + 1, (y :: number) + 1
    end
    -- escreve transparencia (0..255) no atlas ativo, pixel branco; mantem o maior valor
    local function pintar(x: number, y: number, a: number)
        local o = (y * AW + x) * 4
        if buffer.readu8(BUF, o + 3) < a then
            buffer.writeu32(BUF, o, 0x00FFFFFF + a * 16777216)
        end
    end

    -- orcamento de montagem por quadro (para nao travar o jogo)
    local inicio_quadro = 0
    local montados_quadro = 0
    local function pode_montar(): boolean
        if ativo == nil or ativo.fase ~= "ativo" then return false end -- selando: espera
        if relogio then
            if montados_quadro == 0 then return true end
            return (relogio() - inicio_quadro) < 0.0015 -- pouco por quadro: o VISE corta chamadas lentas
        end
        return montados_quadro < 8
    end

    local function novo_item(chave: string, w: number, h: number, ox: number, oy: number, larg: number,
        pintor: (x0: number, y0: number) -> ()): any
        local ok, x, y = reservar(w, h)
        if not ok then return nil end
        pintor(x, y)
        local at = ativo
        at.gen += 1
        local it: any = { at = at, x = x, y = y, w = w, h = h, ox = ox, oy = oy, gen = at.gen, larg = larg }
        itens[chave] = it
        montados_quadro += 1
        E.n_montados += 1
        return it
    end

    -- desenha um pedaco (sx, sy, sw, sh) de um item na tela em (x, y); false se ainda nao esta visivel
    local function desenhar(it: any, x: number, y: number, r: number, g: number, b: number, a: number,
        sx: number?, sy: number?, sw: number?, sh: number?): boolean
        local at = it.at
        if it.gen > at.ver[at.frente] then return false end -- ainda nao chegou na tela da frente
        local ox, oy = sx or 0, sy or 0
        local w, h = sw or it.w, sh or it.h
        if w <= 0 or h <= 0 then return true end
        x, y = floor(x + 0.5), floor(y + 0.5)
        ui.push_clip_rect(x, y, w, h)
        pcall(ui.canvas_draw, at.ids[at.frente], x - it.x - ox, y - it.y - oy, AW, AH, r, g, b, a)
        ui.pop_clip_rect()
        E.n += 1
        return true
    end

    -- ---------------------------------------------------------------- texto (letra por letra)
    -- letra no tamanho T (px do "em"), guardada no atlas uma vez so
    local function item_letra(fid: string, T: number, cp: number, g: any): any
        local chave = fid .. T .. "|" .. cp
        local it = itens[chave]
        if it then return it end
        if not pode_montar() then return nil end
        local f = FONTES[fid]
        local esc = T / f.em
        if g.src == nil then g.src = decodificar(g.d, g.w * g.h) end
        local fx, fy = g.x0 * esc, g.y0 * esc
        local ix, iy = floor(fx), floor(fy)
        local bm, tw, th = reamostrar(g.src :: buffer, g.w, g.h, esc, fx - ix, fy - iy)
        return novo_item(chave, tw, th, ix, iy, g.adv * esc, function(ax, ay)
            for yy = 0, th - 1 do
                local lin = yy * tw
                for xx = 0, tw - 1 do
                    local a = buffer.readu8(bm, lin + xx)
                    if a > 0 then pintar(ax + xx, ay + yy, a) end
                end
            end
        end)
    end

    -- largura de um texto (sem montar nada)
    local med_cache: { [string]: number } = {}
    local n_med = 0
    function E.medir(txt: string, tam: number, negrito: boolean?): number
        if txt == nil or txt == "" or not E.pronto then return 0 end
        local T = max(4, arred(tam))
        local fid = if negrito then "b" else "r"
        local chave = fid .. T .. "|" .. txt
        local w = med_cache[chave]
        if w then return w end
        local f = FONTES[fid]
        local esc = T / f.em
        w = 0
        for _, cp in ipairs(codigos(txt)) do w += letra(f, cp).adv * esc end
        if n_med > 400 then med_cache = {}; n_med = 0 end
        med_cache[chave] = w
        n_med += 1
        return w
    end

    -- texto: (x, y) = topo das MAIUSCULAS; devolve a largura.
    -- Se alguma letra ainda nao esta pronta, o texto inteiro espera (nunca aparece pela metade).
    local lista_it: { any } = {}
    local lista_x: { number } = {}
    local AQUECER = codigos("0123456789:.,%\u{00B0}-")
    function E.texto(txt: string, tam: number, negrito: boolean?, x: number, y: number,
        r: number, g: number, b: number, a: number, sombra: boolean?): number
        if txt == nil or txt == "" or not E.pronto then return 0 end
        local largura = E.medir(txt, tam, negrito)
        if a <= 0.003 then return largura end
        local T = max(4, arred(tam))
        local fid = if negrito then "b" else "r"
        local f = FONTES[fid]
        local esc = T / f.em
        local tk = fid .. T
        if tam_vistos[tk] == nil then tam_vistos[tk] = { fid, T, 1 }; table.insert(aquecer_letras, tam_vistos[tk]) end
        local base = floor(y + f.cap * esc + 0.5)
        local pen = x
        local n = 0
        local falta = false
        for _, cp in ipairs(codigos(txt)) do
            local gl = letra(f, cp)
            if gl.w > 0 and gl.d ~= "-" then
                local it = item_letra(fid, T, cp, gl)
                if it == nil or not visivel(it) then
                    falta = true
                else
                    n += 1
                    lista_it[n] = it
                    lista_x[n] = floor(pen + 0.5) + it.ox
                end
            end
            pen += gl.adv * esc
        end
        if falta then return largura end
        if sombra then
            local off = max(1, floor(T * 0.07 + 0.5))
            local sa = a * 0.55
            for i = 1, n do
                local it = lista_it[i]
                desenhar(it, lista_x[i] + off, base + it.oy + off, 0, 0, 0, sa)
            end
        end
        for i = 1, n do
            local it = lista_it[i]
            desenhar(it, lista_x[i], base + it.oy, r, g, b, a)
        end
        return largura
    end

    -- ---------------------------------------------------------------- formas
    local function item_disco(d: number): any
        local chave = "disco|" .. d
        local it = itens[chave]
        if it then return it end
        if not pode_montar() then return nil end
        local raio = d / 2
        return novo_item(chave, d, d, 0, 0, d, function(ax, ay)
            for y = 0, d - 1 do
                for x = 0, d - 1 do
                    local dx, dy = x + 0.5 - raio, y + 0.5 - raio
                    local cob = raio - sqrt(dx * dx + dy * dy) + 0.5
                    if cob > 0 then pintar(ax + x, ay + y, min(255, floor(cob * 255 + 0.5))) end
                end
            end
        end)
    end
    -- anel (medidor do RDR2): espessura esp, preenchido de 0 a nivel (0..1) no sentido horario
    -- a partir do topo. 32 passos = 4 quartos x 8. Para caber no atlas fixo, o anel e desenhado
    -- assim: quartos cheios saem do anel inteiro (recortado) e so o quarto incompleto e uma
    -- peca propria (4 quartos x 7 pedacos por tamanho, em vez de 32 aneis inteiros).
    local PASSOS_ANEL = 32
    -- retangulo de cada quarto (0 = cima-direita, 1 = baixo-direita, 2 = baixo-esquerda, 3 = cima-esquerda)
    local function quarto(d: number, k: number): (number, number, number, number)
        local hd = floor(d / 2)
        if k == 0 then return hd, 0, d - hd, hd end
        if k == 1 then return hd, hd, d - hd, d - hd end
        if k == 2 then return 0, hd, hd, d - hd end
        return 0, 0, hd, hd
    end
    -- k = quarto (-1 = anel inteiro), p = oitavos do quarto (so para a peca incompleta)
    local function item_anel(d: number, esp: number, k: number, p: number): any
        local chave = "anel|" .. d .. "|" .. esp .. "|" .. k .. "|" .. p
        local it = itens[chave]
        if it then return it end
        if not pode_montar() then return nil end
        local raio = d / 2
        local rm = raio - esp / 2 - 0.5
        local qx, qy, qw, qh = 0, 0, d, d
        if k >= 0 then qx, qy, qw, qh = quarto(d, k) end
        local fim = ((k * 8 + p) / PASSOS_ANEL) * 2 * math.pi
        return novo_item(chave, qw, qh, 0, 0, d, function(ax, ay)
            for y = qy, qy + qh - 1 do
                for x = qx, qx + qw - 1 do
                    local dx, dy = x + 0.5 - raio, y + 0.5 - raio
                    local dist = sqrt(dx * dx + dy * dy)
                    local cob = math.clamp(esp / 2 - math.abs(dist - rm) + 0.5, 0, 1)
                    if cob > 0 and k >= 0 then
                        local ang = math.atan2(dx, -dy)
                        if ang < 0 then ang += 2 * math.pi end
                        cob *= math.clamp((fim - ang) * dist + 0.5, 0, 1)
                    end
                    if cob > 0 then pintar(ax + x - qx, ay + y - qy, min(255, floor(cob * 255 + 0.5))) end
                end
            end
        end)
    end

    -- icones (64 x 64, de leonida_dados: pares "valor quantidade" em hex)
    local ICN: { [string]: string } = {}
    for nome, hx in string.gmatch(icones_rle or "", "(%a+) (%x+)") do ICN[nome] = hx end
    local function item_icone(nome: string, px: number): any
        local chave = "ic|" .. nome .. "|" .. px
        local it = itens[chave]
        if it then return it end
        local hx = ICN[nome]
        if not hx then return nil end
        if not pode_montar() then return nil end
        local src = buffer.create(4096)
        local pos = 0
        for k = 1, #hx - 3, 4 do
            local v = tonumber(string.sub(hx, k, k + 1), 16) or 0
            local n = tonumber(string.sub(hx, k + 2, k + 3), 16) or 0
            local fim = min(pos + n, 4096)
            if fim > pos and v > 0 then buffer.fill(src, pos, v, fim - pos) end
            pos += n
        end
        local bb, tw, th = reamostrar(src, 64, 64, px / 64, 0, 0)
        return novo_item(chave, tw, th, 0, 0, px, function(ax, ay)
            for y = 0, th - 1 do
                for x = 0, tw - 1 do
                    local a = buffer.readu8(bb, y * tw + x)
                    if a > 0 then pintar(ax + x, ay + y, a) end
                end
            end
        end)
    end
    function E.tem_icone(nome: string): boolean return ICN[nome] ~= nil end
    function E.icone(nome: string, x: number, y: number, tam: number, r: number, g: number, b: number, a: number): boolean
        if a <= 0.003 then return true end
        local it = item_icone(nome, max(4, arred(tam)))
        if it then desenhar(it, x, y, r, g, b, a) end
        return ICN[nome] ~= nil
    end

    -- canvas branco (retangulos) e a pincelada (faixa de tinta do cartao do lugar)
    local branco: number? = nil
    local branco_desde = 0
    do
        local ok, id = pcall(ui.canvas_create, 4, 4)
        if ok and type(id) == "number" then
            local b = buffer.create(64)
            buffer.fill(b, 0, 255)
            pcall(ui.canvas_update, id, b)
            branco = id
        end
    end
    if branco == nil then
        E.motivo = "nao criou canvas"
        return E
    end
    local pincel: number? = nil -- so fica pronto depois de montado (aos poucos, em E.quadro)
    local pincel_desde = 0
    local pinc: any = nil
    if type(F.pincel) == "table" and type(F.pincel.dado) == "string" then
        local pw, ph = F.pincel.w, F.pincel.h
        local ok, id = pcall(ui.canvas_create, pw, ph)
        if ok and type(id) == "number" then
            pinc = { id = id, n = pw * ph, s = F.pincel.dado, i = 1, pos = 0, b = buffer.create(pw * ph * 4) }
        end
    end
    -- monta ate 'max_t' simbolos da pincelada direto em RGBA; devolve true quando terminou
    local function montar_pincel(max_t: number): boolean
        local p = pinc
        if p == nil then return true end
        local s, n, b = p.s, p.n, p.b
        local i, pos = p.i, p.pos
        local fim_s = min(#s, i + max_t - 1)
        while i <= fim_s and pos < n do
            local t = TOK[string.byte(s, i)]
            i += 1
            if t then
                if t < 14 then
                    buffer.writeu32(b, pos * 4, 0x00FFFFFF + ((t + 1) * 17) * 16777216)
                    pos += 1
                elseif t < 39 then
                    pos += t - 13
                else
                    local fim = min(pos + t - 38, n)
                    for k = pos, fim - 1 do buffer.writeu32(b, k * 4, 0xFFFFFFFF) end
                    pos = fim
                end
            end
        end
        p.i, p.pos = i, pos
        if i > #s or pos >= n then
            pcall(ui.canvas_update, p.id, b)
            pincel = p.id
            pincel_desde = E.quadro_n
            pinc = nil
            F.pincel.dado = nil -- libera a memoria
            return true
        end
        return false
    end

    local function quadrado(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number)
        if w <= 0 or h <= 0 or E.quadro_n - branco_desde < 2 then return end
        pcall(ui.canvas_draw, branco, x, y, w, h, r, g, b, a)
        E.n += 1
    end
    -- retangulo com cantos arredondados (sem sobrepor: transparencia uniforme)
    function E.ret(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number, raio: number?)
        if a <= 0.003 or w <= 0 or h <= 0 then return end
        x, y, w, h = arred(x), arred(y), arred(w), arred(h)
        if w <= 0 or h <= 0 then return end
        local rr = min(arred(raio or 0), floor(w / 2), floor(h / 2))
        if rr < 2 then quadrado(x, y, w, h, r, g, b, a); return end
        local d = rr * 2
        local it = item_disco(d)
        if it == nil or not visivel(it) then return end -- o disco fica pronto em 2 quadros
        -- quatro cantos (um quarto do disco cada)
        desenhar(it, x, y, r, g, b, a, 0, 0, rr, rr)
        desenhar(it, x + w - rr, y, r, g, b, a, rr, 0, rr, rr)
        desenhar(it, x, y + h - rr, r, g, b, a, 0, rr, rr, rr)
        desenhar(it, x + w - rr, y + h - rr, r, g, b, a, rr, rr, rr, rr)
        -- faixas
        quadrado(x + rr, y, w - d, rr, r, g, b, a)
        quadrado(x, y + rr, w, h - d, r, g, b, a)
        quadrado(x + rr, y + h - rr, w - d, rr, r, g, b, a)
    end
    function E.circ(x: number, y: number, d: number, r: number, g: number, b: number, a: number)
        if a <= 0.003 or d < 1 then return end
        local it = item_disco(arred(d))
        if it then desenhar(it, x, y, r, g, b, a) end
    end
    function E.anel(x: number, y: number, d: number, esp: number, nivel: number, r: number, g: number, b: number, a: number)
        if a <= 0.003 or d < 4 then return end
        local di, ei = arred(d), math.clamp(arred(esp), 1, 32)
        local q = math.clamp(floor((nivel or 0) * PASSOS_ANEL + 0.5), 0, PASSOS_ANEL)
        if q == 0 then return end
        local cheio = item_anel(di, ei, -1, 0)
        if cheio == nil or not visivel(cheio) then return end
        local ck = di .. "|" .. ei
        if aneis_vistos[ck] == nil then aneis_vistos[ck] = { di, ei, 0 }; table.insert(aquecer_aneis, aneis_vistos[ck]) end
        if q == PASSOS_ANEL then desenhar(cheio, x, y, r, g, b, a); return end
        local nq, p = floor(q / 8), q % 8
        local parte: any = nil
        if p > 0 then
            parte = item_anel(di, ei, nq, p)
            -- peca ainda nao pronta (so nos primeiros segundos): mostra os quartos cheios
            if parte ~= nil and not visivel(parte) then parte = nil end
        end
        x, y = floor(x + 0.5), floor(y + 0.5)
        for k = 0, nq - 1 do
            local qx, qy, qw, qh = quarto(di, k)
            desenhar(cheio, x + qx, y + qy, r, g, b, a, qx, qy, qw, qh)
        end
        if parte then
            local qx, qy = quarto(di, nq)
            desenhar(parte, x + qx, y + qy, r, g, b, a)
        end
    end
    -- faixa de tinta (cartao do lugar, no estilo do RDR2)
    function E.pincel(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number)
        if a <= 0.003 then return end
        if pincel and E.quadro_n - pincel_desde >= 2 then
            pcall(ui.canvas_draw, pincel, arred(x), arred(y), arred(w), arred(h), r, g, b, a)
            E.n += 1
        elseif pinc == nil and pincel == nil then
            E.ret(x, y + h * 0.15, w, h * 0.7, r, g, b, a, 6) -- sem pincelada: faixa lisa
        end
    end
    -- linha reta (horizontal/vertical) feita de retangulo
    function E.linha_h(x: number, y: number, w: number, esp: number, r: number, g: number, b: number, a: number)
        if a <= 0.003 then return end
        quadrado(arred(x), arred(y), arred(w), max(1, arred(esp)), r, g, b, a)
    end

    -- ---------------------------------------------------------------- quadro
    -- preparo aos poucos (letras e pincelada): ~2 ms por quadro, nunca tudo de uma vez
    local function preparar()
        local t0 = if relogio then relogio() else 0
        local function tem_tempo(): boolean
            if relogio then return (relogio() - t0) < 0.001 end
            return false
        end
        repeat
            local feito = ler_letras("r", 12) and ler_letras("b", 12)
            if feito then E.pronto = true; break end
        until not tem_tempo()
        if E.pronto then
            repeat
                if montar_pincel(700) then break end
            until not tem_tempo()
        end
    end
    function E.quadro()
        E.quadro_n += 1
        montados_quadro = 0
        -- troca de tela: a de tras recebeu o atlas novo ha 2 quadros
        local at = ativo
        if at and at.esperando and E.quadro_n - at.quando >= 2 then
            at.frente = 3 - at.frente
            at.esperando = false
        end
        if relogio then inicio_quadro = relogio() end
        if not E.pronto or pinc ~= nil then
            preparar()
            if relogio then inicio_quadro = relogio() end
            montados_quadro = 1 -- quadro de preparo: monta menos
        end
    end
    -- monta em segundo plano (com o tempo que sobrou no quadro) as pecas que logo vao ser usadas
    local function aquecer()
        local lista = aquecer_letras
        while #lista > 0 do
            local w = lista[1]
            local fid, T, i = w[1], w[2], w[3]
            local f = FONTES[fid]
            while i <= #AQUECER do
                local cp = AQUECER[i]
                local gl = f.g[cp]
                if gl and gl.w > 0 and gl.d ~= "-" and itens[fid .. T .. "|" .. cp] == nil then
                    if not pode_montar() or item_letra(fid, T, cp, gl) == nil then w[3] = i; return end
                    if lista ~= aquecer_letras then return end -- o atlas recomecou
                end
                i += 1
            end
            table.remove(lista, 1)
        end
        local la = aquecer_aneis
        while #la > 0 do
            local w = la[1]
            local d, e, i = w[1], w[2], w[3]
            while i < 28 do
                local k, p = floor(i / 7), i % 7 + 1
                if itens["anel|" .. d .. "|" .. e .. "|" .. k .. "|" .. p] == nil then
                    if not pode_montar() or item_anel(d, e, k, p) == nil then w[3] = i; return end
                    if la ~= aquecer_aneis then return end
                end
                i += 1
            end
            table.remove(la, 1)
        end
    end
    -- envia o atlas ativo (se mudou) para a tela de tras; ela vira a da frente 2 quadros depois.
    -- Se o ativo esta selando: quando as duas telas tem o conteudo final, apaga a de tras,
    -- guarda a da frente e abre um atlas novo no mesmo buffer.
    function E.fim()
        if E.pronto and (#aquecer_letras > 0 or #aquecer_aneis > 0) then aquecer() end
        local at = ativo
        if at == nil then recomecar(); return end
        if at.esperando then return end
        if not at.dupla then
            if at.gen > at.ver[1] then
                if pcall(ui.canvas_update, at.ids[1], BUF) then at.ver[1] = at.gen end
            end
        else
            local tras = 3 - at.frente
            if at.gen > at.ver[tras] then
                if pcall(ui.canvas_update, at.ids[tras], BUF) then
                    at.ver[tras] = at.gen
                    at.quando = E.quadro_n
                    at.esperando = true
                end
                return
            end
        end
        if at.fase == "selando" and at.ver[at.frente] >= at.gen
            and (not at.dupla or at.ver[3 - at.frente] >= at.gen) then
            local fica = at.ids[at.frente]
            if at.dupla then pcall(ui.canvas_destroy, at.ids[3 - at.frente]) end
            at.ids = { fica, fica }
            at.frente = 1
            at.ver = { at.gen, at.gen }
            at.fase = "selado"
            at.dupla = false
            ativo = nil
            if #atlas > MAX_SELADOS or not novo_ativo() then recomecar() end
        end
    end
    -- atlas em uso e quanto do ativo esta ocupado (%)
    function E.atlas_usados(): number return #atlas end
    function E.ocupado(): number
        if ativo == nil then return 100 end
        return floor(ativo.usado * 100 / (AW * AH) + 0.5)
    end

    E.ok = true
    return E
end
