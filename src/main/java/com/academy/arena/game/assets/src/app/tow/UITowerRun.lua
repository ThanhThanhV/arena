local UITowerRun = class('UITowerRun', UIBase)

function UITowerRun:onInit()
	self.csbPath = "res/ccs/UITowerRun.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.closeUI))
	self:addTouchEventListenerWithType(self.nodes.Image_show_bg, handler(self, self.closeUI))
	g_loadTextureByCode(self.nodes.Image_show_bg,"res/common_bg/common_bg_103.png",self)
end

function UITowerRun.isMonsterRun(battleData)
	if g_player.lv < g_tab('TAB_GlobleValue', 10240, 'Value') then
		return
	end
	if #battleData.round > g_tab('TAB_GlobleValue', 10241, 'Value') then
		return
	end
	if battleData.returncode ~= 1 then
		return 
	end
	local totalHp = 0
	local totalOff = 0
	local recoveryHp = 0
	for i,v in ipairs(battleData.atk.warrior) do
		totalHp = totalHp + v.max_hp
	end
	for i,v in ipairs(battleData.notes) do
		if v.atk == 0 then
			totalOff = totalOff + v.hurt
			recoveryHp = recoveryHp + v.cure
		end
	end
	
	if (totalHp - totalOff + recoveryHp) / totalHp * 100 >= g_tab('TAB_GlobleValue', 10242, 'Value') then
		return true
	end
end

function UITowerRun:closeUI()
	if self._args.fight_type == GameConst.FIGHT_TYPE_2000 then
		self._args.uifrom = 'UITowerRun'
		g_openDlgWithName('UITowerEnd', nil, self._args)
		self:close()
	elseif self._args.fight_type == GameConst.FIGHT_TYPE_2001 then
		g_openDlgWithName('UITowerPurWin', nil, self._args)
		self:close()
	elseif table.indexOf(FightCache.raceFightGround,self._args.fight_type) then
		g_openDlgWithName('UIRaceTowerEnd',nil,self._args)
		self:close()
	end 
end

return UITowerRun