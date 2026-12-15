local UIThreeStar = class('UIThreeStar', UIBase)

function UIThreeStar:onInit()
	self.csbPath = 'res/ccs/UIThreeStar.csb'
	self:createNode()
end

-- 种族
-- 1=科学
-- 2=魔法
-- 3=格斗
-- 4=神
-- 5=魔"

-- 精灵定位
-- 1=战士
-- 2=法师
-- 3=坦克
-- 4=辅助"

-- 1	战斗胜利
-- 3	上阵科学英雄不大于%s个
-- 5	上阵魔法英雄不大于%s个
-- 7	上阵格斗英雄不大于%s个
-- 9	上阵神明英雄不大于%s个
-- 11	上阵恶魔英雄不大于%s个
-- 2	上阵科学英雄不小于%s个
-- 4	上阵魔法英雄不小于%s个
-- 6	上阵格斗英雄不小于%s个
-- 8	上阵神明英雄不小于%s个
-- 10	上阵恶魔英雄不小于%s个
-- 13	上阵坦克英雄不大于%s个
-- 15	上阵战士英雄不大于%s个
-- 17	上阵法师英雄不大于%s个
-- 19	上阵辅助英雄不大于%s个
-- 12	上阵坦克英雄不小于%s个
-- 14	上阵战士英雄不小于%s个
-- 16	上阵法师英雄不小于%s个
-- 18	上阵辅助英雄不小于%s个
-- 22	使用灵游阵
-- 22	使用流星阵
-- 22	使用刺棘阵
-- 22	使用神道阵
-- 22	使用天启阵
-- 22	使用刃锋阵
-- 20	战斗不超过%s回合
-- 21	存活英雄血量不小于百分之%s
-- 23	无英雄阵亡

function UIThreeStar:updateAction(round, heros)
	if not self.lineups then
		self.lineups = g_player.lineups[14]
		self.heroRacenum = {}
		self.heroTypenum = {}
		for i,v in ipairs(g_tabSrc('TAB_TreasureLevel')) do
			if self._args.stage == v.Stage and self._args.level == v.Level then
				self.u_StarType = v.u_StarType
				break
			end
		end
		for i,v in ipairs(self.lineups[1].heroid) do
			if v > 0 then
				local herorace = g_tab("TAB_Hero", HeroCache.getHeroInfo(v).configid, 'HeroRace')
				local herotype = g_tab("TAB_Hero", HeroCache.getHeroInfo(v).configid, 'HeroType')
				self.heroRacenum[herorace] = self.heroRacenum[herorace] or 0
				self.heroRacenum[herorace] = self.heroRacenum[herorace] + 1
				self.heroTypenum[herotype] = self.heroTypenum[herotype] or 0
				self.heroTypenum[herotype] = self.heroTypenum[herotype] + 1
			end
		end
		self.stars = {}
	end
	for i,v in ipairs(self.u_StarType) do
		local Purtask = g_tab('TAB_PurgatoryTask', v)
		if Purtask.IsFight == 1 then
			if Purtask.Type == 20 then
				self.stars[v] = nil
				if round <= Purtask.Progress then
					self.stars[v] = true
				end
			else
				local deadNum = 0
				local highLife = true
				for i,location in ipairs(heros) do
					if location.hero then
						if location.hero.curr_hp <= 0 then
							deadNum = deadNum + 1
						elseif location.hero.curr_hp / location.hero.max_hp * 100 < Purtask.Progress then
							highLife = false
						end
					end
				end
				if Purtask.Type == 21 then --存活英雄血量不小于百分之%s
					self.stars[v] = highLife
				elseif Purtask.Type == 23 then --无英雄阵亡
					self.stars[v] = nil
					if self.lineups[1].relieferid > 0 and deadNum <= 1 then
						self.stars[v] = true
					elseif deadNum == 0 then
						self.stars[v] = true
					end
				end
			end
		else
			if not self.stars[v] then
				if Purtask.Type >= 2 and Purtask.Type <= 11 then --种族
					if Purtask.Compare == 1 then --不大于
						if not self.heroRacenum[Purtask.HeroType] or self.heroRacenum[Purtask.HeroType] <= Purtask.Progress then
							self.stars[v] = true
						end
					elseif Purtask.Compare == 2 then --不小于
						if self.heroRacenum[Purtask.HeroType] and self.heroRacenum[Purtask.HeroType] >= Purtask.Progress then
							self.stars[v] = true
						end
					end
				elseif Purtask.Type >= 12 and Purtask.Type <= 19 then --战法坦辅
					if Purtask.Compare == 1 then
						if not self.heroTypenum[Purtask.HeroType] or self.heroTypenum[Purtask.HeroType] <= Purtask.Progress then
							self.stars[v] = true
						end
					elseif Purtask.Compare == 2 then
						if self.heroTypenum[Purtask.HeroType] and self.heroTypenum[Purtask.HeroType] >= Purtask.Progress then
							self.stars[v] = true
						end
					end
				elseif Purtask.Type == 22 then
					if self.lineups[1].formationid == Purtask.Progress then
						self.stars[v] = true
					end
				end
			end 
		end
		self.nodes['Text_des_'..i]:setString(string.format(Purtask.s_Describe, Purtask.Progress))
		self.nodes['Image_star_dark_'..i]:setVisible(not self.stars[v])
	end
	self:show()
end

return UIThreeStar