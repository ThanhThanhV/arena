--
-- Author: lxx
-- Date: 2019-02-18 14:39:19
--
local UIGuildFail = class("UIGuildFail", UIBase)

function UIGuildFail:onInit()
	self.csbPath = "res/ccs/UIGuildFail.csb"
	self:createNode()
	AudioUtils.playEffect("ui/lose.mp3")

	self.fightArgs = self._args[1]
	self.fightIndex = self._args[2]
	-- self._args = self._args or {}
	-- self.parentUI = self._args.parentUI
	self.BattleData = self.fightArgs.battteData[self.fightIndex]
	self.isReplay = self.fightArgs.isReplay
	self.parentUI = self.fightArgs.parentUI
	self.award = self.fightArgs.award
	self.fightDes = self.fightArgs.fightDes
	self.otherReward = self.fightArgs.otherReward
	self.otherData = self.fightArgs.otherData

	self.Panel_touch = g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.closeFunc))
	g_seekWidgetByName(self._root, "Button_reply", handler(self, self.showReplay))
	g_seekWidgetByName(self._root, "Button_war", handler(self, self.showFightData))
	local Text_hurt_num = g_seekWidgetByName(self._root, "Text_hurt_num")
	Text_hurt_num:setString(self:getAttackAll())
	self:drawEffect()



	g_seekWidgetByName(self._root,"Text_fail")

	g_seekWidgetByName(self._root,"Text_count")
	g_seekWidgetByName(self._root,"Text_hurt")
	g_seekWidgetByName(self._root,"Text_reply")
	g_seekWidgetByName(self._root,"Text_war")
	g_seekWidgetByName(self._root,"Text_close")
	
	

	--标题特效
	-- self.Panel_effect = g_seekWidgetByName(self._root, "Panel_effect")
	-- local effect = g_playUIeffect(59,nil,nil,false,-1)
	-- effect:setPosition(self.Panel_effect:getContentSize().width/2,self.Panel_effect:getContentSize().height/2)
	-- self.Panel_effect:addChild(effect)
end

function UIGuildFail:getAttackAll( )
	local atkAllDps = 0
	for i,note in ipairs(self.BattleData.notes) do
		--wtype  1 精灵  2怪物
		local attackType, wtype ,level = self:getAttackType(note.id)
		local data = {
			id = note.id,
			configid = note.configid,
			hurt = note.hurt,
			cure = note.cure,
			star = note.star,
			all = note.cure + note.hurt,
			wtype = wtype,
			level = level
		}

		if attackType == 1 then
			atkAllDps = data.hurt + atkAllDps
		end
	end
	return atkAllDps
end

function UIGuildFail:getAttackType(id)
	for i,wave in ipairs(self.BattleData.waves) do
		for k ,warrior in ipairs(wave.atk.warrior) do 
			if warrior.id == id then
				return 1 ,warrior.wtype,warrior.level
			end
		end

		for k ,warrior in ipairs(wave.def.warrior) do 
			if warrior.id == id then
				return 2,warrior.wtype,warrior.level
			end
		end
	end
end

function UIGuildFail:drawEffect()
	self.Panel_lose_effect = g_seekWidgetByName(self._root,"Panel_lose_effect")

	AudioUtils.playEffect("ui/lose.mp3")
	local effect2 = g_playUIeffect(1057)
	effect2:setPosition(0,self.Panel_lose_effect:getContentSize().height/3)
	self.Panel_lose_effect:addChild(effect2)
	local effect = g_playUIeffect(1055,nil,nil,false,-1)
	effect:getAnimation():playWithIndex(0,-1,0)
	effect:setPosition(self.Panel_lose_effect:getContentSize().width/2,-100)
	self.Panel_lose_effect:addChild(effect)
end

function UIGuildFail:showReplay()
	if g_hava_replay then
		print("上一场回放没有结束")
		return
	end
	g_closeDlgWithName("FightUI")
	AudioUtils.stopEffect()
	g_hava_replay = true
	-- local data = {self.BattleData ,self.parentUI, true, {}, g_getStrById(74), self.otherReward}
	-- g_openDlgWithName("FightUI", DlgManager._window, data)
	g_showFightUI(self.fightArgs)
	self:close()

end

function UIGuildFail:showFightData()
	g_openDlgWithName("UIFightData",DlgManager._border,self.BattleData)
end

function UIGuildFail:closeFunc( )
	AudioUtils.stopEffect()
	AudioUtils.playMusic("music/bgm/afk")
	g_closeDlgWithName("FightUI")
	g_releaseFightRes()
	self:close()

	local UIGuildMatch = g_manager:find("UIGuildMatch")
	if UIGuildMatch then
		UIGuildMatch:updateList()
	end

end

return UIGuildFail