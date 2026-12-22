local _, WildMaps = ...
if WildMaps:GetFlavor() ~= "forever" then return end
WildMaps:AddMinimapCoarse("forever", 0, "coarse_forever_0")
WildMaps:AddMinimapCoarse("forever", 1, "coarse_forever_1")
WildMaps:AddMinimapCoarse("forever", 2991, "coarse_forever_2991")
