local button = script.Parent
local frame = button.Parent

-- Проверяем, был ли Frame скрыт ранее (атрибут сохраняется при пересоздании GUI)
local function wasFrameHidden()
    return frame:GetAttribute("WasHidden") == true
end

-- При запуске сразу скрываем Frame, если он был скрыт ранее
if wasFrameHidden() then
    frame.Visible = false
end

button.MouseButton1Click:Connect(function()
    frame.Visible = false
    frame:SetAttribute("WasHidden", true)
end)

-- Следим за попытками сделать Frame видимым снова
task.spawn(function()
    while true do
        task.wait(0.1)
        if wasFrameHidden() and frame.Visible == true then
            frame.Visible = false
        end
    end
end)

