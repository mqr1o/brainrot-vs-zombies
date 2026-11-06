-- Shared server-only authority. Clients cannot assign themselves a role.
local RoundState = { Active = false, Mode = "Coop", Participants = {}, Generation = 0 }

function RoundState.IsDefender(player)
	return RoundState.Active and RoundState.Participants[player.UserId] == "Defender"
end

function RoundState.IsCommander(player)
	return RoundState.Active and RoundState.Mode == "Versus"
		and RoundState.Participants[player.UserId] == "Commander"
end

return RoundState
