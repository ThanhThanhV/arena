local UIHookHunterFight = class("UIHookHunterFight",UIBase)

function UIHookHunterFight:onInit()
	self.csbPath = "res/ccs/UIHookHunterFight.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.nodes.Text_level_num:setString(string.format(g_getStrById(614 ), PlayerCache.htrialRecord.floor))
	self.nodes.Image_guan:setPositionX(self.nodes.Text_level_num:getPositionX() + self.nodes.Text_level_num:getContentSize().width)
	self.nodes.Text_fight_num:setString(g_tab('TAB_HunterTrial', PlayerCache.htrialRecord.floor, 'FightValueRecommend'))
	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
	}
	for i,v in ipairs(g_tab('TAB_HunterTrial', PlayerCache.htrialRecord.floor, 'u_Monster')) do
		local Panel_hero = self.nodes.Panel_hero:clone()
		Panel_hero.data = v
		self:drawHero(Panel_hero)
		self.nodes.ListView_heros:pushBackCustomItem(Panel_hero)
	end 
	local fdrop = g_getRewardByDropId(g_tab('TAB_HunterTrial', PlayerCache.htrialRecord.floor, 'FirstDrop'))
	for i,v in ipairs(fdrop) do
		local Panel_item = self.nodes.Panel_item:clone()
		Panel_item:addChild(G_ItemAll:icon({configid = v.configid, netData = v.netData}))
		g_showItemTips(Panel_item,{configid = v.configid, netData = v} )
		self.nodes.ListView_first_reward:pushBackCustomItem(Panel_item)
	end
	self.nodes.ListView_first_reward:setTouchEnabled(false)
	self.nodes.ListView_first_reward:setPositionX(self.nodes.ListView_first_reward:getPositionX() + (self.nodes.ListView_first_reward:getContentSize().width - #fdrop * self.nodes.Panel_item:getContentSize().width - (#fdrop - 1)* self.nodes.ListView_first_reward:getItemsMargin()) / 2* self.nodes.ListView_first_reward:getScaleX())
	local cdrop = g_getRewardByDropId(g_tab('TAB_HunterTrial', PlayerCache.htrialRecord.floor, 'ClearDrop'))
	for i,v in ipairs(cdrop) do
		local Panel_item = self.nodes.Panel_item:clone()
		Panel_item:addChild(G_ItemAll:icon({configid = v.configid, netData = v.netData}))
		g_showItemTips(Panel_item,{configid = v.configid, netData = v} )
		self.nodes.ListView_sweep_reward:pushBackCustomItem(Panel_item)
	end
	self.nodes.ListView_sweep_reward:setTouchEnabled(false)
	self.nodes.ListView_sweep_reward:setPositionX(self.nodes.ListView_sweep_reward:getPositionX() + (self.nodes.ListView_sweep_reward:getContentSize().width - #cdrop * self.nodes.Panel_item:getContentSize().width - (#cdrop - 1)* self.nodes.ListView_sweep_reward:getItemsMargin()) / 2 * self.nodes.ListView_sweep_reward:getScaleX())
	if GameUserDefault.getString('hookhunter_'..g_player.id) == '' then
		self.skip = true
		GameUserDefault.setString('hookhunter_'..g_player.id, 'true')
	else
		if GameUserDefault.getString('hookhunter_'..g_player.id) == 'true' then
			self.skip = true
		else
			self.skip = false
		end
		self.nodes.CheckBox_skip:setSelected(self.skip)
	end
	self:addTouchEventListenerWithType(self.nodes.CheckBox_skip, function()	
		self.skip = not self.skip
		if self.skip then
			GameUserDefault.setString('hookhunter_'..g_player.id, 'true')
		else
			GameUserDefault.setString('hookhunter_'..g_player.id, 'false')
		end
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_fight, function()	
		if self.skip then
			g_openDlgWithNameMore("UILine",DlgManager._ui,{
				line_type = 1,
				_type = GameConst.FIGHT_TYPE_2003
			}):changeFunc()
		else
			g_openDlgWithNameMore("UILine",DlgManager._ui,{
				line_type = 1,
				_type = GameConst.FIGHT_TYPE_2003
			})
		end
		self:close()
	end)
end

function UIHookHunterFight:drawHero(item)
	local Image_line = g_seekWidgetByName(item,"Image_line")
	local Panel_hero_hold = g_seekWidgetByName(item,"Panel_hero_hold")
	local Image_type = g_seekWidgetByName(item,"Image_type")
	local Text_hero_lv = g_seekWidgetByName(item,"Text_hero_lv")
	local monsterData = item.data
	local monsterId = item.data[1]
	local monsterTabData = g_tab("TAB_Monster",monsterId)
	local animation = GameEffect.createEffect(self,0,monsterTabData.RoleShapesID,nil,nil,false)
	animation:addTo(Panel_hero_hold)
	animation:setScale(0.3)
	animation:setPosition(Panel_hero_hold:getContentSize().width/2,0)
	animation:setAnimation(0,"holdon",true)
	Text_hero_lv:setString("Lv "..monsterTabData.Level)
	Image_type:loadTexture(self.raceImgs[monsterTabData.HeroRace],1)
end

return UIHookHunterFight