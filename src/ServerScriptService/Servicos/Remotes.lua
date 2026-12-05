-- Cria a "ponte" de comunicação entre servidor e clientes (RemoteEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local pasta = ReplicatedStorage:FindFirstChild("Remotes")
if not pasta then
	pasta = Instance.new("Folder")
	pasta.Name = "Remotes"
	pasta.Parent = ReplicatedStorage
end

local EVENTOS = { "EscolherTime", "Disparar", "Recarregar", "EfeitoTiro", "Prender", "Notificar", "AbrirLoja", "Agachar", "Rolar", "Inventario", "InventarioAcao", "Energia", "DistribuirPonto", "Alerta", "Socar", "Veiculo", "Dev", "Acerto", "Mirar", "Abate", "Acessorio", "Barbearia", "Dano", "Morte", "Guarda", "Utilitario", "Explosao", "Dica", "Buzina", "FlagraAviso" }
local FUNCOES = { "Comprar", "Faccao", "Ranking", "Visual", "Imovel", "LojaRobux", "SaqueChao", "Indicacao", "Flagra" }

for _, nome in EVENTOS do
	local r = pasta:FindFirstChild(nome) or Instance.new("RemoteEvent")
	r.Name = nome
	r.Parent = pasta
	Remotes[nome] = r
end

for _, nome in FUNCOES do
	local r = pasta:FindFirstChild(nome) or Instance.new("RemoteFunction")
	r.Name = nome
	r.Parent = pasta
	Remotes[nome] = r
end

Remotes.Cores = {
	Vermelho = Color3.fromRGB(255, 85, 85),
	Verde = Color3.fromRGB(110, 230, 120),
	Amarelo = Color3.fromRGB(255, 205, 70),
	Azul = Color3.fromRGB(100, 170, 255),
}

function Remotes.notificar(player: Player, texto: string, cor: Color3?)
	Remotes.Notificar:FireClient(player, texto, cor)
end

function Remotes.notificarTodos(texto: string, cor: Color3?)
	Remotes.Notificar:FireAllClients(texto, cor)
end

return Remotes
