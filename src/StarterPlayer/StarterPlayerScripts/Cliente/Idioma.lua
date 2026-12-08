-- Troca sozinho o texto de TODAS as telas para o idioma do jogador (07/12/2026).
-- Todo TextLabel/TextButton (Text) e TextBox (só o PlaceholderText: o que o jogador digita não muda) do PlayerGui e
-- das placas do mundo (BillboardGui/SurfaceGui) passa pelo `Traducao.t`. O código do jogo continua escrevendo em
-- português; quando ele muda um texto, este módulo traduz de novo. Atributo "SemTraducao" num objeto = não traduz.
-- Trocar de idioma (app 📖 Guia do celular) retraduz tudo na hora.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Traducao = require(ReplicatedStorage:WaitForChild("Traducao"))

local player = Players.LocalPlayer
local Idioma = {}

local originais = setmetatable({}, { __mode = "k" }) -- [obj] = { [prop] = texto em português }
local escritos = setmetatable({}, { __mode = "k" }) -- [obj] = { [prop] = texto que ESTE módulo escreveu }
local ligados = setmetatable({}, { __mode = "k" })
local atual = Traducao.idioma()

local function aplicar(obj: Instance, prop: string)
	local agora = obj[prop]
	local e = escritos[obj]
	if e and e[prop] == agora then
		return -- fomos nós que escrevemos
	end
	local o = originais[obj]
	if not o then
		o = {}
		originais[obj] = o
	end
	o[prop] = agora
	if atual == "pt" then
		if e then
			e[prop] = nil
		end
		return
	end
	local tr = Traducao.t(agora, atual)
	if tr ~= agora then
		if not e then
			e = {}
			escritos[obj] = e
		end
		e[prop] = tr
		obj[prop] = tr
	elseif e then
		e[prop] = nil
	end
end

local function ligar(obj: Instance)
	if ligados[obj] then
		return
	end
	local prop
	if obj:IsA("TextLabel") or obj:IsA("TextButton") then
		prop = "Text"
	elseif obj:IsA("TextBox") then
		prop = "PlaceholderText"
	else
		return
	end
	if obj:GetAttribute("SemTraducao") then
		return
	end
	-- telas do próprio Roblox (chat antigo, balões) já vêm no idioma do jogador
	local tela = obj:FindFirstAncestorWhichIsA("LayerCollector")
	if tela and (tela.Name == "Chat" or tela.Name == "BubbleChat" or tela.Name == "Freecam") then
		return
	end
	ligados[obj] = true
	aplicar(obj, prop)
	obj:GetPropertyChangedSignal(prop):Connect(function()
		aplicar(obj, prop)
	end)
end

local function vigiar(raiz: Instance)
	for _, d in raiz:GetDescendants() do
		ligar(d)
	end
	raiz.DescendantAdded:Connect(ligar)
end

-- retraduz tudo (trocou de idioma)
local function retraduzir()
	local novo = Traducao.idioma()
	if novo == atual then
		return
	end
	atual = novo
	for obj, o in originais do
		local e = escritos[obj]
		for prop, pt in o do
			if obj.Parent ~= nil then
				local tr = if atual == "pt" then pt else Traducao.t(pt, atual)
				if not e then
					e = {}
					escritos[obj] = e
				end
				e[prop] = tr
				obj[prop] = tr
			end
		end
	end
end

function Idioma.atual(): string
	return atual
end

function Idioma.iniciar()
	player:GetAttributeChangedSignal("Idioma"):Connect(retraduzir)
	vigiar(player:WaitForChild("PlayerGui"))
	vigiar(workspace)
end

return Idioma
