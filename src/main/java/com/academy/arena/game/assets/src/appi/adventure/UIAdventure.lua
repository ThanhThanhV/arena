local UIAdventure = class('UIAdventure', UIBase)

function UIAdventure:onInit()
	self.csbPath = 'res/ccs/UIAdventure.csb'
	self:createNode()

	self.tab = g_tabSrc('TAB_Adventure')

	self:initUI()
	self:drawUI()
end

function UIAdventure:initUI()
	-- self.Panel_Tran = g_seekWidgetByName(self._root, 'Panel_Tran')
	-- self.Panel_item = g_seekWidgetByName(self._root, 'Panel_item')
	-- self.ListView_Tran = g_seekWidgetByName(self._root, 'ListView_Tran')
end

function UIAdventure:drawUI()
	g_createListViewItem(self, self.nodes.ListView_Tran, 1, self.tab, self.nodes.Panel_Tran, handler(self,self.updateTran), #self.tab,nil,nil,nil,nil)
end

function UIAdventure:updateTran(item)
	local data = item.data
	item:setName("Panel_Tran_"..item.index)
	self:addTouchEventListenerWithType(item, handler(self, self.tranItemTouch))

	local Text_openlv = g_seekWidgetByName(item, 'Text_openlv')
	Text_openlv:setString(string.format(g_getStrById(7), item.data.OpenLv))
	local Image_Tran = g_seekWidgetByName(item, 'Image_Tran')
	g_loadTextureByCode(Image_Tran, 'res/icon/UIAdventure/ui_adventure_'..item.data.IconShow..'.png',self)
	local ListView_item = g_seekWidgetByName(item, 'ListView_item')
    local Text_openlv = g_seekWidgetByName(item,"Text_openlv")
    local Image_noopen = g_seekWidgetByName(item,"Image_noopen")

    if g_player.lv >=data.OpenLv then
        Image_noopen:hide()
    else
        g_gray(item)    
    end

	if item.data.OpenLv <= g_player.lv then
		Text_openlv:hide()
		item.R_OFF = nil
	else
		Text_openlv:show()
		item.R_OFF = true
	end

	if item.index == 1 then
		self:addReddot(self.__cname, item, -17, -17, InstanceCache.reddotAdvDaily, 1)
	elseif item.index == 2 then 
		self:addReddot(self.__cname, item, -17, -17, AdventureCache.reddotAdvTrial, 1)
	elseif item.index == 3 then
		self:addReddot(self.__cname, item, -17, -17, PlanewarCache.reddotAdvChampion, 3, nil, '')
	elseif item.index == 4 then
		self:addReddot(self.__cname, item, -17, -17, AdventureCache.reddotAdvTemple, 2, nil, '4')
	end

	if item.index == #item.allDatas then
		self:showReddot()
	end
	g_createListViewItemWidth(self, ListView_item, 1, item.data.u_ItemShow, self.nodes.Panel_item, handler(self,self.updateItem), #item.data.u_ItemShow,nil,nil,nil,nil)
end

function UIAdventure:tranItemTouch(sender)
	if sender.data.OpenLv <= g_player.lv then
		if FightCache.battleData[GameConst.FIGHT_TYPE_3000] and sender.data.s_OpenUI == "UIAdventureDaily" then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_3000) then
				return
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_3000,line_type = 1})
			return
		end
		if FightCache.battleData[GameConst.FIGHT_TYPE_3002] and sender.data.s_OpenUI == "UIChampion" then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_3002) then
				return
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{line_type = 8,_type = GameConst.FIGHT_TYPE_3002,back = true})
			return
		end	
		if FightCache.battleData[GameConst.FIGHT_TYPE_3001] and sender.data.s_OpenUI == "UIAdventureTrial" then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_3001) then
				return
			end
			local ctype, curchapterid, maxchapterid, over = AdventureCache.getCurchapterData()
			g_openDlgWithNameMore("UILine",DlgManager._ui,{
				_type = GameConst.FIGHT_TYPE_3001, 
				line_type = 5,
				leasehero = AdventureCache.leasehero
			})
			return
		end	
		if FightCache.battleData[GameConst.FIGHT_TYPE_3003] and sender.data.s_OpenUI == "UITemple" then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_3003) then
				return
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{
				line_type = 1,
				_type = GameConst.FIGHT_TYPE_3003
			})
			return
		end	
		if not AdventureCache.lineupHaveAliveHeros() then
			GameUserDefault.setString('adv_chooseskill'..g_player.id, 'false')
		end
		if GameUserDefault.getString('adv_chooseskill'..g_player.id) == 'true' then
			AdventureCache.trialSkill.advnoticetime = nil
			AdventureCache.setTrialSkills()
			g_openDlgWithName('UIAdventureTrialSelect', nil, {canclose = true, openline = true})
			return 
		end
		g_openDlgWithName(sender.data.s_OpenUI, DlgManager._ui)
	else
		g_openTips(string.format(g_getStrById(7), sender.data.OpenLv))
	end
end

function UIAdventure:onExit()
	if g_manager:find("UIWeakGuide") then
		g_closeDlgWithName("UIWeakGuide")
	end
end

function UIAdventure:updateItem(item)
	local icon = G_ItemAll:icon({configid = item.data})
	icon:setScale(0.63)
	item:addChild(icon)
	g_showItemTips(item,{configid = item.data})
end

return UIAdventure