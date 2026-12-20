local _, WildMaps = ...
do
	local toc = select(4, GetBuildInfo()) or 0
	if toc >= 50000 and toc < 60000 then
		WildMaps.flavor = "mists"
	elseif toc >= 40000 and toc < 50000 then
		WildMaps.flavor = "cata"
	elseif toc >= 30000 and toc < 40000 then
		WildMaps.flavor = "wrath"
	elseif toc >= 20000 and toc < 30000 then
		WildMaps.flavor = "tbc"
	elseif toc >= 16000 and toc < 20000 then
		WildMaps.flavor = "forever"
	elseif toc >= 11000 and toc < 16000 then
		WildMaps.flavor = "era"
	end
end

function WildMaps:GetFlavor()
	return WildMaps.flavor
end
