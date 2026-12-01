-- Escreve o texto das placas: qualquer peça chamada "Placa_ALGUMA COISA"
-- ganha o texto depois do "_" nas duas faces largas.
local function faces(parte: BasePart)
	local s = parte.Size
	if s.X <= s.Z and s.X <= s.Y then
		return { Enum.NormalId.Left, Enum.NormalId.Right }
	end
	return { Enum.NormalId.Front, Enum.NormalId.Back }
end

for _, obj in workspace:GetDescendants() do
	if obj:IsA("BasePart") and obj.Name:sub(1, 6) == "Placa_" then
		local texto = obj.Name:sub(7)
		for _, face in faces(obj) do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.Parent = obj
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Text = texto
			label.TextScaled = true
			label.Font = Enum.Font.GothamBlack
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextStrokeTransparency = 0.4
			label.Parent = gui
		end
	end
end
