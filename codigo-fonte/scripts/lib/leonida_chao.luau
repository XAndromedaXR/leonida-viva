-- Leonida Viva: que tipo de chao existe em cada pedaco do mapa (quadrados de 250 m).
-- Feito a partir do mapa de relevo e das 161 regioes do proprio jogo (catalogo publico
-- ragetools/vi-data, 1.0.2.1). Serve para o tornado nascer so onde faz sentido, para a
-- vistoria dos estragos e para os bichos aparecerem cada um no seu lugar.
--   ~ mar aberto    b agua perto da terra (baia, canal, lago, Keys)    p pantano e mangue
--   r campo plano   m morro e mata fechada    u cidade baixa (casas)   c centro de predios altos
local X0, Y1, PASSO, NX, NY = -10250, 10000, 250, 54, 74
local TXT = "~54;~30b2~22;~28b6~20;~25b4r3brb2~18;~20r~2b7rb6~17;~17b13r2b5~17;~16b2rb5u3m2b2rbr3b2~16;~15b4rb3u2m4b4r3b3~15;~15b2r3b3m11b5~15;~16br2brb2m14b3~14;~15b7m15b3~14;~15b5um13bm2ub2~14;~13b5u3m12ubu3b3~13;~11b3pb3um13u6b4~12;~11b3pb2m16u6b4r~10;~10b3p3bm15r3u4rb3~11;~8b4p3b2m13r4u4r3b3~10;~7b9m14r4u5r2brb~10;~7b3u4b2m14r3b2u4r2b4~9;~6b3u6bm10rm4b4u5rub3~9;~6bu7b2um7r4u2mb4u8b2~9;~6b3u2b4u3rm4r5u3b4u6bub3~8;~6b2ub6u2r9u5b4u8b3~8;~6b2u2b4u2r11u5b2u10b3~7;~7b6u3r11u15bub3~7;~8b4ru3r7pr3u18b3~6;~8b2r3bu2r4p6ru16bub3~6;~9br2b2u2r5p6u15b3ub3~5;~9b5rur5p9r2u10bu3b4~4;~9b4r9p8r3u8bu3bu2b3~3;~9b3r10p8r2br2u13b3~3;~9b2r11p8r8u3b3u5b3~2;~9b2r11p3b2p3r8u3b4u5b2~2;~9b3r10p2b4p2ur4u5b7u3b2~2;~9b3r10pb5pu4rubu4b2u3bu4b3~;~9b3r10pb3pbpu11bu3b2u4b3~;~9b4r9p7u11b6u4b3~;~9b2ubu2br6pbp5u12b3ubu4b3~;~8b3u6r11bru7c4u4bu4b3~;~6p~b4u6pr8u10c3b2ub3u4b3~;~6p~b4u6p4r3bu11c4b3ub2u3b3~;~8pb5u3b4p2r2bu11c3bu5bu3b2~2;~7p2b2pb3p10ru11c3bu6b2ub2~2;~11b5p10u15b3ub7~2;~12b2pbp11u14bu3bu3b3~2;~13b4p11u11b3u3b2u2b2~3;~13bpb3p11u9bu3b2u2bu2b2~3;~13b2pb3p10u9bu3bu2b5~4;~12b3p2b6p5u10bu2bu2b5~5;~12b3p3bp9u8b4ub6~7;~13b2p3b2p3bp4u9b2ub4~10;~14b4pbu2b2ubpbu8b6~12;~15b4pu3bup2u8bu2b2~14;~16b4u4b4u8b3~15;~18b10u4bu3b3~15;~19b11ub3ub4~15;~22b~2b4p2ub6~16;~26b3pb6r~17;~25pb4pb4r~18;~25pb2pb5rb~18;~26pbpb3ub3~18;~11b5~11b5u2b2~18;~10b7~10b4u2b3~18;~9b3u3b3~9b3u2b3~19;~8b4u3b3~10b2ub4~19;~8bpbu5b2~10bu2b3~20;~8p2bu5b3~9ub4~21;~8b3u6b2~4r~30;~8b2u5b3~36;~9b9~2r~r2~30;~10b6~38;~12b~41;~54;~54"

local linhas: { string } = {}
for l in string.gmatch(TXT, "[^;]+") do
    local p = {}
    for c, n in string.gmatch(l, "(%D)(%d*)") do table.insert(p, string.rep(c, tonumber(n) or 1)) end
    table.insert(linhas, table.concat(p))
end

local C: any = { X0 = X0, Y1 = Y1, PASSO = PASSO, NX = NX, NY = NY, linhas = linhas }

-- letra do chao num ponto do mundo (fora do mapa = mar aberto)
function C.em(x: number, y: number): string
    local i, j = math.floor((x - X0) / PASSO) + 1, math.floor((Y1 - y) / PASSO) + 1
    if i < 1 or i > NX or j < 1 or j > NY then return "~" end
    return string.sub(linhas[j], i, i)
end

function C.agua(x: number, y: number): boolean
    local c = C.em(x, y)
    return c == "~" or c == "b"
end

-- quanto de cada tipo existe em volta (raio em metros): { u = 0.4, b = 0.2, ... }
function C.volta(x: number, y: number, raio: number): { [string]: number }
    local q: { [string]: number } = {}
    local n = 0
    local k = math.max(1, math.floor(raio / PASSO))
    for a = -k, k do
        for b = -k, k do
            if a * a + b * b <= k * k + 0.5 then
                local c = C.em(x + a * PASSO, y + b * PASSO)
                q[c] = (q[c] or 0) + 1
                n += 1
            end
        end
    end
    for c, v in pairs(q) do q[c] = v / n end
    return q
end

return C
