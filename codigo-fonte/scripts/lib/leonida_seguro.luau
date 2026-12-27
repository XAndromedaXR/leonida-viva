-- Leonida Viva: disjuntor. Cada parte nova que mexe no mundo (objetos, efeitos, carros...) e
-- vigiada na primeira vez: se o jogo fechar menos de 20 s depois de ligada, duas partidas
-- seguidas, ela fica desligada sozinha na proxima e o resto do mod continua funcionando.
--   local seguro = require("leonida_seguro")("tornado", agora, log)
--   seguro.passo()                        -- todo quadro
--   if seguro.pode("carros") then ... end -- antes de usar a parte
return function(nome: string, agora: () -> number, log: (string) -> ())
    local chave = "disjuntor_" .. nome
    local VERSAO = 1
    local ok, d = pcall(vise.storage.get, chave)
    if not ok or type(d) ~= "table" or d.v ~= VERSAO or type(d.p) ~= "table" then d = { v = VERSAO, p = {} } end
    local vigiando: { [string]: number } = {}
    local function salvar() pcall(vise.storage.set, chave, d) end
    local S = {}
    function S.pode(parte: string): boolean
        local e = d.p[parte]
        if e == "ok" or vigiando[parte] then return true end
        if e == "off" then return false end
        if e == "teste2" then
            d.p[parte] = "off"
            salvar()
            log("DISJUNTOR: '" .. parte .. "' ficou desligado (o jogo fechou duas vezes logo depois de usar)")
            return false
        end
        d.p[parte] = if e == "teste" then "teste2" else "teste"
        vigiando[parte] = agora() + 20
        salvar()
        log("primeira vez usando: " .. parte)
        return true
    end
    -- passaram 20 s e o jogo continua de pe: a parte esta aprovada para sempre
    function S.passo()
        for parte, ate in pairs(vigiando) do
            if agora() >= ate then
                d.p[parte] = "ok"
                vigiando[parte] = nil
                salvar()
                log("funcionou: " .. parte)
                return
            end
        end
    end
    -- fechou o jogo normalmente (ou recarregou o script): o que estava em teste nao teve culpa
    function S.encerrar()
        for parte in pairs(vigiando) do d.p[parte] = nil end
        if next(vigiando) ~= nil then salvar() end
        table.clear(vigiando)
    end
    return S
end
