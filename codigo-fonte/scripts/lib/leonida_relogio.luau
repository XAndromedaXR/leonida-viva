--!nonstrict
-- Leonida Viva: o tempo do mod e o do proprio jogo (26/12/2026).
-- Antes cada script contava os segundos pelo relogio de parede. Uns minutos no mapa do jogo, e todos os prazos venciam de uma vez: a equipe largava a obra e
-- ia embora assim que voce voltava. E com o jogo lento (a um terco do passo, depois de 16 horas aberto) o caminhao desistia no meio de um sinal comum.
-- O cronometro do jogo (GET_GAME_TIMER) para na pausa e anda no passo das pessoas e dos carros.
-- Uso: local tempo = require("leonida_relogio")(nat)     em cada quadro: local agora, passou, andando = tempo()     (andando = false: o jogo esta parado)
return function(nat: (string, string, ...any) -> (boolean, any)): () -> (number, number, boolean)
    local parede = vise.time.clock()
    local agora, andou = parede, parede
    local cronometro: number? = nil
    return function(): (number, number, boolean)
        local real = vise.time.clock()
        local passou = math.max(real - parede, 0)
        parede = real
        local ok, t = nat("MISC::GET_GAME_TIMER", "->i32")
        if ok and type(t) == "number" then
            local antes = cronometro
            cronometro = t
            if antes and t >= antes then passou = math.min((t - antes) / 1000, passou + 0.1) -- (nunca mais do que passou de verdade)
            else passou = math.min(passou, 0.25) end -- (ao carregar outro jogo salvo o cronometro volta para tras)
            if passou > 0 then andou = real end
        else
            andou = real -- sem o cronometro do jogo vale o de parede
        end
        agora += passou
        return agora, passou, real - andou < 1
    end
end
