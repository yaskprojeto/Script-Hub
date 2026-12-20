--[[
    URBAN ESP — Loader
    Cola no Delta:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/yaskprojeto/Script-Hub/main/Loader.lua"))()

    Tenta 3 mirrors e mostra no console (e na tela, se der) o motivo de qualquer falha.
    Versao do script: commit 3490241
--]]

local VERSION = "3490241"

local sources = {
    "https://raw.githubusercontent.com/yaskprojeto/Script-Hub/" .. VERSION .. "/UrbanESP.lua",
    "https://cdn.jsdelivr.net/gh/yaskprojeto/Script-Hub@" .. VERSION .. "/UrbanESP.lua",
    "https://raw.githack.com/yaskprojeto/Script-Hub/" .. VERSION .. "/UrbanESP.lua",
}

local function notify(text)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Urban ESP",
            Text = text,
            Duration = 10,
        })
    end)
end

local errors = {}

for _, url in ipairs(sources) do
    local ok, err = pcall(function()
        local code = game:HttpGet(url)
        if type(code) ~= "string" or #code < 100 then
            error("resposta vazia/curta do servidor (" .. tostring(code and #code) .. " bytes)")
        end
        local fn, compile_err = loadstring(code)
        if not fn then
            error("loadstring falhou: " .. tostring(compile_err))
        end
        fn()
    end)
    if ok then
        print("[Urban ESP] loader ok via " .. url)
        return
    end
    errors[#errors + 1] = url .. " -> " .. tostring(err)
    warn("[Urban ESP] mirror falhou: " .. url .. " -> " .. tostring(err))
end

local msg = "[Urban ESP] nao carregou em nenhum mirror. Detalhes no console."
warn(msg)
for _, line in ipairs(errors) do
    warn("  " .. line)
end
notify("Falhou ao carregar. Abra o console do Delta e copie as linhas [Urban ESP].")
error(msg .. " | " .. table.concat(errors, " | "))
