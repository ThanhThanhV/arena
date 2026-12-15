local UIEquilSoulSelect = class("UIEquilSoulSelect",UIBase)

function UIEquilSoulSelect:onInit()
    self.csbPath = "res/ccs/UIEquilSoulSelect.csb"
    self:createNode()
	self.data = self._args.data
	dump(self.data)
	self.lockHero = self._args.lockHero
	g_loadTextureByCode(self.nodes.Image_2,"res/icon/UITitle/title_12.png",self)
    self.hero = {}
    local data = g_tab("TAB_HallowsRule",self._race)
    for i,v in ipairs(HeroCache.heroInfo) do
		local heroData = g_tab("TAB_Hero",v.configid)
        if heroData.HeroRace == self.data[1] and v.star == self.data[2] and v.id ~= self._args.id then
			v._type = 1
			if HeroCache.isInLineup(v.id) then
				v.sort = 1
			else
				v.sort = 0	
			end	
			table.insert( self.hero, v )
		end
	end
	local tishen = {}
	for i,v in ipairs(ItemCache.itemInfo) do
		local itemData = g_tab("TAB_Item",v.configid)
		if itemData.ItemType == 1023 and itemData.Star == self.data[2] and itemData.HeroRace == self.data[1]  then
			v.lock = -1
			v.sort = -1
			v.fight = -1
			v._type = 3
			table.insert( tishen,v )
		end
	end
	if next(tishen) then
		for i,v in ipairs(tishen) do
			for i = 1, ItemCache.getItemCount(v.configid) do
				table.insert( self.hero,v )
			end
		end
	end
	table.sort( self.hero, function ( a,b )
		return g_sort_table_min(a,b,{"lock","sort","fight"})
	end)

	g_seekWidgetByName(self._root,"Text_choose")
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
    self.Button_choose = g_seekWidgetByName(self._root,"Button_choose",handler(self,self.chose))
    local temp = {}
	temp._type = 2
	temp.id = 0

	table.insert(self.hero,temp)
    self.Panel_shards = g_seekWidgetByName(self._root,"Panel_shards")
    self.Text_select_num = g_seekWidgetByName(self._root,"Text_select_num")
	if self.lockHero then
		self.Text_select_num:setString(g_getStrById(105) .. 1 .."/".. 1)
	else
		self.Text_select_num:setString(g_getStrById(105) .. 0 .."/".. 1)	
	end  
    g_createListViewItem(self,self.ListView_hero,5,self.hero,self.Panel_shards,handler(self,self.updateItem),#self.hero)
end

function UIEquilSoulSelect:updateItem(item)
    local Panel_heroitem = g_seekWidgetByName(item,"Panel_heroitem",handler(self,self.touchHero))
	Panel_heroitem.data = item.data
	local Image_addbg = g_seekWidgetByName(item,"Image_addbg")
	local Button_add = g_seekWidgetByName(item,"Button_add",handler(self,self.showItemSourceFrom))
	local Text_heroname = g_seekWidgetByName(item,"Text_heroname")
	local nitem = nil
	if item.data._type == 1 then
		local heroData = HeroCache.getHeroInfo(item.data.id)
		Image_addbg:hide()
		Text_heroname:setString(g_tab("TAB_Hero",heroData.configid,"s_Name"))
		if Panel_heroitem.nitem then
		else
			nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
			Panel_heroitem.nitem = nitem
			Panel_heroitem:addChild(nitem)
		end
		
		if HeroCache.isInLineup(item.data.id) then
			-- Panel_heroitem.nitem:setLocked()
		end
		if self.lockHero and  item.data.id == self.lockHero.id then
			g_seekWidgetByName(nitem,"Image_selected"):show()
			self.selectItem = Panel_heroitem
		end
	elseif item.data._type == 2 then
		Image_addbg:show()
		Text_heroname:setString("")
	elseif	item.data._type == 3 then
		local heroData = ItemCache.getItemInfo(item.data.id)
		local netdata = table.clone(heroData)
		netdata.count = 0
		Image_addbg:hide()
		Text_heroname:setString(g_tab("TAB_Item",heroData.configid,"s_Name"))
		if Panel_heroitem.nitem then
		else
			nitem = G_ItemAll:icon({configid = heroData.configid,netData = netdata})
			Panel_heroitem.nitem = nitem
			Panel_heroitem:addChild(nitem)
		end
		if self.lockHero and  item.data.id == self.lockHero.id and not self.selectItem then
			g_seekWidgetByName(nitem,"Image_selected"):show()
			self.selectItem = Panel_heroitem
		end
	end
	g_setLabelScale(Text_heroname)
	if HeroCache.isInLineup(item.data.id) and nitem  then
		g_seekWidgetByName(nitem,"Image_lock_0"):show()
	end
	if Panel_heroitem.data.lock and Panel_heroitem.data.lock >= 1 and nitem  then
		g_seekWidgetByName(nitem,"Image_lock_0"):show()
	end
end
function UIEquilSoulSelect:touchHero( sender )
	if sender.data.lock == 1 then
		g_showListTips(1724)
		return 
	end
	if sender.data.id == g_player.ready_prophet_heroid then
		g_showListTips(2029)
		return 
	end
    if not sender.nitem:getSelect() and HeroCache.getHeroInfo(sender.data.id) and g_tab('TAB_Hero', HeroCache.getHeroInfo(sender.data.id).configid, 'IsCoreHero') == 1 then
		g_openDlgWithName("UISureAgain",DlgManager._border):setData(g_getStrById(2264), function()
			self:checkHeroLockSelect(sender)
		end)
	else
		self:checkHeroLockSelect(sender)
	end
end

function UIEquilSoulSelect:checkHeroLockSelect(sender)
	if UISureAgainUnloads:GcheckSureAgain({sender.data.id}) then
		g_openDlgWithName("UISureAgainUnloads",DlgManager._border,{heroids = {sender.data.id},callfun = function ( ... )
			if self.selectItem and self.selectItem.nitem then
				g_seekWidgetByName(self.selectItem.nitem,"Image_selected"):hide()
			end
			self.selectItem = sender 
			g_seekWidgetByName(sender.nitem,"Image_selected"):show()
			g_seekWidgetByName(sender.nitem,"Image_lock_0"):hide()
		end})
		return
	end
	g_seekWidgetByName(sender.nitem,"Image_selected"):show()
	g_seekWidgetByName(sender.nitem,"Image_lock_0"):hide()
    if self.selectItem and self.selectItem.nitem then
        if self.selectItem == sender then
            g_seekWidgetByName(self.selectItem.nitem,"Image_selected"):hide()
            self.selectItem = nil
        else
            g_seekWidgetByName(self.selectItem.nitem,"Image_selected"):hide()
                
            self.selectItem = sender
        end
        
    else
        self.selectItem = sender  
    end
	if self.selectItem then
        self.Text_select_num:setString(g_getStrById(105) .. 1 .."/".. 1)
    else
        self.Text_select_num:setString(g_getStrById(105) .. 0 .."/".. 1)    
    end
end

function UIEquilSoulSelect:showItemSourceFrom()
	-- print("跳转",self.heroData.configid)
	-- g_openDlgWithName("UIGetAway",nil,{self.heroData.configid})
end
function UIEquilSoulSelect:chose( )
    if self.selectItem then
        self.data = self.selectItem.data
        g_manager:find("UIEquipSoul"):choseLockHero(self.data)
    end
    self:close()
end

return UIEquilSoulSelect