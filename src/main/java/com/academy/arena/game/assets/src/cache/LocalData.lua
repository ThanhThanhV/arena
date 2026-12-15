 LocalData = {}

LocalData.myLocalDatas = {}
LocalData.starModel = {}
LocalData.breakModel = {}
LocalData.skillModel = {}
LocalData.elevateStarModel = {}
LocalData.instanceData = {}
LocalData.chaosData = {}
LocalData.artifactData = {}
LocalData.stageClearData = {}
LocalData.areaData = {}
function LocalData.initLocalData()
	LocalData.initStarModel()
	LocalData.initBreakData()
	LocalData.initSkillData()
	LocalData.initElevateStarModel()
	LocalData.initInstanceData()
	-- LocalData.initArtifactData()
	LocalData.initChaosData()
	LocalData.initEndlessLevelData()
	LocalData.initStageClearData()
	LocalData.initAreaData()
	LocalData.initNationalData()
end

-- function LocalData.initArtifactData()
-- 	LocalData.artifactData = {}
-- 	for i,v in pairs(g_tabSrc("TAB_ArtifactUpgrade")) do
-- 		LocalData.artifactData[v.ArtifactID] = LocalData.artifactData[v.ArtifactID] or {}
-- 		LocalData.artifactData[v.ArtifactID][v.Lv] = v
-- 	end
-- end

-- function LocalData.getArtifactData(ArtifactID,Lv)
-- 	return LocalData.artifactData[ArtifactID][Lv]
-- end


function LocalData.initInstanceData()
	for i,v in ipairs(g_tabSrc("TAB_Instance")) do
		LocalData.instanceData[v.Type] = LocalData.instanceData[v.Type] or {}
		LocalData.instanceData[v.Type][v.Difficulty] = v
	end
end

function LocalData.initChaosData()
	for i,v in ipairs(g_tabSrc("TAB_ChaosLevel")) do
		LocalData.chaosData[v.Race] = LocalData.chaosData[v.Race] or {}
		LocalData.chaosData[v.Race][v.Level] = v
	end
end

function LocalData.initElevateStarModel( ... )
	for i,v in ipairs(g_tabSrc("TAB_ElevateStar")) do
		LocalData.elevateStarModel[v.StarID] = LocalData.elevateStarModel[v.StarID] or {}
		LocalData.elevateStarModel[v.StarID][v.StarLevel] = v
	end
end

function LocalData.initSkillData()
	for i,v in ipairs(g_tabSrc("TAB_Skill")) do
		LocalData.skillModel[v.GroupID] = LocalData.skillModel[v.GroupID] or {}
		LocalData.skillModel[v.GroupID][v.Level] = v
	end
end

function LocalData.initBreakData( ... )
	LocalData.breakModel = {}
	for i,v in ipairs(g_tabSrc("TAB_BreakThrough")) do
		LocalData.breakModel[v.BreakID] = LocalData.breakModel[v.BreakID] or {}
		LocalData.breakModel[v.BreakID][v.BreakLv] = v
	end
end

function LocalData.initStarModel()
	LocalData.starModel = {}
	for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
		LocalData.starModel[v.HeroId] = LocalData.starModel[v.HeroId] or {}
		LocalData.starModel[v.HeroId][v.Star] = v
	end
end

function LocalData.initNationalData()
	LocalData.nationalHero = {}
	for i,v in ipairs(g_tabSrc("TAB_NationalHero")) do
		LocalData.nationalHero[v.Rank] = LocalData.nationalHero[v.Rank] or {}
		local hero = table.clone(v)
		hero.id = v.Heroid * 10000 + v.Rank
		hero.configid = v.Heroid
		hero.lv = v.HeroLv
		hero.fight = v.HeroLv
		hero.star = v.HeroStar
		hero.breaklv = v.HeroBreak
		hero.skinid = 0
		hero.herofight = v.HeroFight
		hero.attribute = {}
		LocalData.nationalHero[v.Rank][v.Heroid] = hero
	end
end

function LocalData.getNationalData(Heroid, Rank)
	if LocalData.nationalHero[Rank] then
		return LocalData.nationalHero[Rank][Heroid]
	end
end

function LocalData.getNationalRank(Rank)
	return LocalData.nationalHero[Rank]
end

function LocalData.getMonsterBaseInfo(configid,star)
	local  RoleShapesID = g_tab("TAB_Monster",configid,"RoleShapesID")
	return LocalData.getHeroBaseInfo(RoleShapesID)
end

function LocalData.getHeroBaseInfo(configid,star)
	if not star then
		star = g_tab("TAB_Hero",configid,"InitialStar")
	end
	if LocalData.starModel[configid] and LocalData.starModel[configid][star] then
		return LocalData.starModel[configid][star]
	end
end


function LocalData.getHeroBreakInfo(configid,BreakLv)
	if LocalData.breakModel[configid][BreakLv] then
		return LocalData.breakModel[configid][BreakLv]
	end
end

function LocalData.getElevateStarInfo(starId,starLv)
	-- print('-=-=-=-=-=-=-starId,starLv', starId,starLv)
	if not LocalData.elevateStarModel[starId] then
		print('没有ElevateStar starId:', starId, starLv)
	end
	return LocalData.elevateStarModel[starId][starLv]
end

function LocalData.initEndlessLevelData()
	LocalData.endlessLevelData = {}
	for i,v in ipairs(g_tabSrc("TAB_EndlessLevel")) do
		LocalData.endlessLevelData[v.Type] = LocalData.endlessLevelData[v.Type] or {}
		LocalData.endlessLevelData[v.Type][v.Level] = v
	end
	return LocalData.endlessLevelData
end

function LocalData.getEndlessLevelData(ctype,level)
	return LocalData.endlessLevelData[ctype][level]
end

function LocalData.initStageClearData()
	for i,v in ipairs(g_tabSrc("TAB_StageClear")) do
		LocalData.stageClearData[v.Type] = LocalData.stageClearData[v.Type] or {}
		LocalData.stageClearData[v.Type][v.RewardIndex] = v
	end
end

function LocalData.getStageClearData(Type,RewardIndex)
	return LocalData.stageClearData[Type][RewardIndex]
end

function LocalData.initAreaData()
	for i,v in ipairs(g_tabSrc("TAB_Area")) do
		LocalData.areaData[v.ProvinceId] = LocalData.areaData[v.ProvinceId] or {}
		LocalData.areaData[v.ProvinceId][v.CityId] = v
	end
end

function LocalData.getAreaData(ProvinceId,CityId)
	return LocalData.areaData[ProvinceId][CityId]
end

return LocalData