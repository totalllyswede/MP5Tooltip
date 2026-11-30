-- MP5Tooltip 1.0 for WoW: Forever 1.60.1 (Interface 16001)
-- Adds MP5 lines to the tooltip of the Mana stat on the character sheet.
-- It only post-hooks Blizzard frames and adds to GameTooltip afterwards, so it never taints
-- Blizzard's own stat code (Forever uses Midnight's secret-value rules).

local total = 0
local dirty = true
local erroredOnce = false

local function Print(msg)
  print("|cff33ff99MP5Tooltip:|r " .. tostring(msg))
end

local function IsSecret(v)
  return issecretvalue and issecretvalue(v)
end

-- Sum "X mana per 5 sec" from equipped gear (items, enchants, active set bonuses)
local function ScanSlot(slot)
  local sum = 0
  if not (C_TooltipInfo and C_TooltipInfo.GetInventoryItem) then return 0 end
  local data = C_TooltipInfo.GetInventoryItem("player", slot)
  if not data then return 0 end
  if TooltipUtil and TooltipUtil.SurfaceArgs then TooltipUtil.SurfaceArgs(data) end
  if not data.lines then return 0 end
  for _, line in ipairs(data.lines) do
    if TooltipUtil and TooltipUtil.SurfaceArgs then TooltipUtil.SurfaceArgs(line) end
    local text = line.leftText
    if text and not IsSecret(text) then
      local lower = text:lower()
      local n = lower:match("(%d+)%s+mana per 5 sec") or lower:match("(%d+)%s+mana every 5 sec")
      if n then
        local c = line.leftColor
        local inactive = c and c.g and c.g < 0.8 -- grey = inactive set bonus
        if not inactive then sum = sum + tonumber(n) end
      end
    end
  end
  return sum
end

local function Recompute()
  local sum = 0
  for slot = 1, 19 do
    local ok, n = pcall(ScanSlot, slot)
    if ok and n then sum = sum + n end
  end
  total = sum
  dirty = false
end

-- Mana regen from spirit per 5 sec: not casting, and while casting (inside the 5 second rule)
local function SpiritMP5()
  if GetManaRegenFromSpirit then
    local ok, a, b = pcall(GetManaRegenFromSpirit)
    if ok and type(a) == "number" and type(b) == "number" and not IsSecret(a) and not IsSecret(b) then
      return a * 5, b * 5
    end
    return nil
  end
  -- fallback: GetManaRegen includes gear MP5, so take the gear total back out
  if GetManaRegen then
    local ok, base, casting = pcall(GetManaRegen)
    if ok and type(base) == "number" and type(casting) == "number" and not IsSecret(base) and not IsSecret(casting) then
      return math.max(0, base * 5 - total), math.max(0, casting * 5 - total)
    end
  end
  return nil
end

local function Fmt(n)
  return (string.format("%.1f", n):gsub("%.0$", ""))
end

-- Finding the player's stat rows and hooking the Mana one
local function GetPane()
  if CharacterStatsPaneScrollBox then return CharacterStatsPaneScrollBox end
  if CharacterFrame and CharacterFrame.GetStatsPane then return CharacterFrame:GetStatsPane() end
end

local function CollectRows(root)
  local rows = {}
  local function walk(frame, depth)
    if depth > 8 then return end
    for _, c in ipairs({ frame:GetChildren() }) do
      if c.Label and c.Value then rows[#rows + 1] = c end
      walk(c, depth + 1)
    end
  end
  walk(root, 0)
  return rows
end

local function LabelText(frame)
  local fs = frame.Label
  local t = fs and fs.GetText and fs:GetText()
  if type(t) ~= "string" or IsSecret(t) then return nil end
  t = (t:gsub("|c%x%x%x%x%x%x%x%x", ""))
  t = (t:gsub("|r", ""))
  t = (t:gsub("[:%s]+$", ""))
  t = (t:gsub("^%s+", ""))
  return t
end

local function OnStatEnter(self)
  local t = LabelText(self)
  if not t or not MANA or t ~= MANA then return end
  if dirty and not InCombatLockdown() then Recompute() end
  if not GameTooltip:IsShown() then return end
  local sp, spc = SpiritMP5()
  -- same look as Blizzard's own stat tooltips: default line color, wrapped, numbers highlighted
  local hi, close = HIGHLIGHT_FONT_COLOR_CODE or "|cffffffff", FONT_COLOR_CODE_CLOSE or "|r"
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("MP5 from gear: " .. hi .. tostring(total) .. close, nil, nil, nil, true)
  if sp then
    GameTooltip:AddLine("Total MP5: " .. hi .. Fmt(total + sp) .. close, nil, nil, nil, true)
    GameTooltip:AddLine("Total MP5 while casting: " .. hi .. Fmt(total + spc) .. close, nil, nil, nil, true)
  end
  GameTooltip:Show() -- resize to fit the added lines
end

local hooked = setmetatable({}, { __mode = "k" })

local function HookRows()
  local pane = GetPane()
  if not pane then return end
  for _, r in ipairs(CollectRows(pane)) do
    if not hooked[r] and r.HookScript then
      hooked[r] = true
      r:HookScript("OnEnter", OnStatEnter)
    end
  end
end

-- Driver: our own frame only. It stays hidden (no per-frame cost) except while the character
-- window is open, and then it ticks twice a second to hook any new stat rows.
local f = CreateFrame("Frame")
f:Hide()
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
f:RegisterEvent("UNIT_INVENTORY_CHANGED")
f:RegisterEvent("GET_ITEM_INFO_RECEIVED") -- only flips a flag, so it is cheap

local function Tick()
  local ok, err = pcall(HookRows)
  if not ok and not erroredOnce then
    erroredOnce = true
    Print("error: " .. tostring(err))
  end
end

f:SetScript("OnEvent", function(self, event, arg1)
  if event == "PLAYER_LOGIN" then
    if CharacterFrame and CharacterFrame.HookScript then
      CharacterFrame:HookScript("OnShow", function() self:Show(); Tick() end)
      CharacterFrame:HookScript("OnHide", function() self:Hide() end)
      if CharacterFrame:IsShown() then self:Show() end
    end
    if hooksecurefunc and PaperDollFrame_UpdateStats then
      -- post-hook: runs after Blizzard is done, so it can never taint Blizzard's code
      hooksecurefunc("PaperDollFrame_UpdateStats", function() pcall(HookRows) end)
    end
    return
  end
  if event == "UNIT_INVENTORY_CHANGED" and arg1 ~= "player" then return end
  dirty = true
end)

local elapsed = 0
f:SetScript("OnUpdate", function(_, dt)
  elapsed = elapsed + dt
  if elapsed < 0.5 then return end
  elapsed = 0
  Tick()
end)
