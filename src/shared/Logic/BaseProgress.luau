--!strict
-- Quanto a base já cresceu: soma dos níveis das construções e os marcos de enfeite alcançados.

local BaseProgress = {}

export type Milestone = { Levels: number, Name: string }
export type Progress = { total: number, max: number, stage: number, next: Milestone? }

function BaseProgress.get(config: any, buildings: { [string]: number }): Progress
	local total, max = 0, 0
	for _, def in config.Base.Buildings do
		total += math.clamp(buildings[def.Id] or 0, 0, #def.Costs)
		max += #def.Costs
	end
	local stage = 0
	local upcoming: Milestone? = nil
	for _, milestone in config.Base.Milestones do
		if total >= milestone.Levels then
			stage += 1
		else
			upcoming = milestone
			break
		end
	end
	return { total = total, max = max, stage = stage, next = upcoming }
end

return BaseProgress
