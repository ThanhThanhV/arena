local UIWarEnd = class('UIWarEnd', UIBase)

function UIWarEnd:onInit()
	self.csbPath = 'res/ccs/UIWarEnd.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.backToSystem))
	self:addTouchEventListenerWithType(self.nodes.Button_data, handler(self, self.showBattle))
	if #self._args.award > 0 then
		g_centerDrawAward(self._args.award, self.nodes.ListView_reward, self.nodes.Panel_goods)
		local layout = self.nodes.ListView_reward:getChildren()[1]
		for i,v in ipairs(layout:getChildren()) do
	 		local Image_21 = g_seekWidgetByName(v, 'Image_21')
			Image_21:setZOrder(99)
			if not self._args.thefirst then
				Image_21:hide()
			end
			local Text_name = g_seekWidgetByName(v, 'Text_name')
			Text_name:setString(g_tab("TAB_Item", self._args.award[i].configid, 's_Name'))
		end
	end
	local level
	for i,v in ipairs(g_tabSrc('TAB_TreasureLevel')) do
		if v.Stage == self._args.stage and v.Level == self._args.level then
			level = v
			self.level = level
			break
		end
	end
	for i=1,math.max(#level.u_StarType, 3) do
		local Image_star_light = g_seekWidgetByName(self.nodes.Panel_action1, 'Image_star_light_'..i):hide()
		local Text_cond = g_seekWidgetByName(self.nodes.Panel_action1, 'Text_cond_'..i)
		if i <= #level.u_StarType then
			local PurTask = g_tab('TAB_PurgatoryTask', level.u_StarType[i])
			Text_cond:setString(string.format(PurTask.s_Describe, PurTask.Progress))
			if table.indexOf(self._args.startype, level.u_StarType[i]) then
				Image_star_light:show()
			end
		else
			Text_cond:setString('')
		end
	end
	local anikey = ''
	if #self._args.datalist == 1 then
		if self._args.datalist[1].returncode == 1 then
			anikey = 'animation_2'
		else
			anikey = 'animation_3'
		end
	else
		if self._args.datalist[2].returncode == 1 then
			anikey = 'animation_2'
		else
			anikey = 'animation_3'
		end
	end
	local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,anikey,false)
    effect:addTo(self.nodes.Panel_win_effect)
    AudioUtils.playEffect('win')
end

function UIWarEnd:backToSystem()
	if not g_manager:find('UIWarMain') then
		if self._args.level == 10 then
			if self._args.stage < #g_tabSrc('TAB_TreasureStage') and TreasureCache.tolstar >= g_tab('TAB_TreasureStage', self._args.stage + 1, 'Progress') then
				g_openDlgWithName('UIWarMain', DlgManager._ui, {stage = self._args.stage + 1})
			else
				g_openDlgWithName('UIWarMain', DlgManager._ui, {stage = self._args.stage})
			end
		else
			g_openDlgWithName('UIWarMain', DlgManager._ui, {stage = self._args.stage})
		end
	end
	self:close()
end

function UIWarEnd:showBattle()
	if #self._args.datalist == 1 then
		g_openDlgWithName("UIFightData",nil,{notes = self._args.datalist[1].notes,leftName = g_player.name,rightName = self.level.s_Name, battledata = self._args.datalist[1], otherdata = self._args})
	else
		g_openDlgWithName("UIWarVideoList",nil, {otherdata = self._args, level = self.level})
	end
end

return UIWarEnd