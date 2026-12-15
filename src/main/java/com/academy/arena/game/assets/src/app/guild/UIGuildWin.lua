--
-- Author: lxx
-- Date: 2019-02-18 14:38:54
--
local UIGuildWin = class("UIGuildWin", UIBase)

function UIGuildWin:onInit()
	self.csbPath = "res/ccs/UIGuildWin.csb"
	self:createNode()
	AudioUtils.playEffect("ui/win.mp3")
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
	g_seekWidgetByName(self._root,"Text_count")
	g_seekWidgetByName(self._root,"Text_hurt")
	g_seekWidgetByName(self._root,"Text_1")
	g_seekWidgetByName(self._root,"Text_2")
	g_seekWidgetByName(self._root,"Text_close")
	



	-- self.nowFightUI = self._args.nowFightUI
	-- self.award = self._args.award
	-- self.otherReward = self._args.otherReward

	self.Panel_touch = g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.closeFunc))
	g_seekWidgetByName(self._root, "Button_reply", handler(self, self.showReplay))
	g_seekWidgetByName(self._root, "Button_war", handler(self, self.showFightData))
	-- self.LoadingBar_exp = g_seekWidgetByName(self._root,"LoadingBar_exp")
	-- self.Text_ExpNum = g_seekWidgetByName(self._root,"Text_Exp")
	-- self.Text_level = g_seekWidgetByName(self._root,"Text_level")
	self.Text_hurt_num = g_seekWidgetByName(self._root, "Text_hurt_num")
	self.Text_win = g_seekWidgetByName(self._root, "Text_win")
	self.Text_win:setString(string.format(g_getStrById(640), self.fightDes)) 

	-- self.Panel_effect = g_seekWidgetByName(self._root, "Panel_effect")--标题特效
	self:drawEffect()
	self:updateBoard()
end

function UIGuildWin:drawEffect()
	self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
	AudioUtils.playEffect("ui/win.mp3")
	local effect3 = g_playUIeffect(1076)
	effect3:getAnimation():playWithIndex(0,-1,1)
	effect3:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2+50)
	self.Panel_win_effect:addChild(effect3)

	if g_is_ios_check then
	else
		local effect2 = g_playUIeffect(1059)
		effect2:setPosition(0,self.Panel_win_effect:getContentSize().height/2-20)
		self.Panel_win_effect:addChild(effect2)
	end
	local effect = g_playUIeffect(1058,nil,nil,false,-1)
	effect:getAnimation():playWithIndex(0,-1,0)
	effect:setPosition(self.Panel_win_effect:getContentSize().width/2,-310)
	self.Panel_win_effect:addChild(effect)

end

function UIGuildWin:updateBoard( )
	-- local effect = g_playUIeffect(58,nil,nil,false,-1)
	-- effect:setPosition(self.Panel_effect:getContentSize().width/2,self.Panel_effect:getContentSize().height/2)
	-- self.Panel_effect:addChild(effect)

	-- local exp = g_player.exp or 0
	-- local maxExp = g_tab("TAB_RoleExp",g_player.lv or 1,"Exp") or g_tab("TAB_RoleExp",tonumber(g_player.lv - 1),"Exp")
	-- self.Text_ExpNum:setString(exp .. "/" .. maxExp)
	-- self.LoadingBar_exp:setPercent(exp/maxExp*100)
	-- self.Text_level:setString("Lv"..g_player.lv)

	local atkAllDps = 0
	for i,note in ipairs(self.BattleData.notes) do
		--wtype  1 精灵  2怪物
		local attackType, wtype ,level = self:getAttackType(note.id)
		if attackType == 1 then
			atkAllDps = note.hurt + atkAllDps
		end
	end

	self.Text_hurt_num:setString(atkAllDps)

end

function UIGuildWin:getAttackType(id)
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

function UIGuildWin:showReplay()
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

function UIGuildWin:showFightData()
	g_openDlgWithName("UIFightData",DlgManager._border,self.BattleData)
end

function UIGuildWin:closeFunc( )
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

return UIGuildWin