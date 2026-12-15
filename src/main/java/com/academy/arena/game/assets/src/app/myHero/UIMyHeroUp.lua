local UIMyHeroUp = class("UIMyHeroUp",UIBase)

function UIMyHeroUp:onInit()
	self.csbPath = "res/ccs/UIMyHeroUp.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_2,"res/icon/UITitle/title_12.png",self)
	self.needRace = self._args.needRace 
	self.needStar = self._args.needStar 
	self.needNum  = self._args.needNum  
	dump(self.needNum)
	-- print('self.needRace, self.needStar, self.needNum')
	-- print(self.needRace, self.needStar, self.needNum)
	self.index = self._args.index
	self.heroData = self._args.heroData
	self.addData = {}
	
	if self.needRace == 0 then
		self.addData = self._args.heroData
	elseif self.needRace == 1 or self.needRace == 2 or self.needRace == 3 or self.needRace == 4 or self.needRace == 5 or self.needRace == -1 then
		self.addData = self._args.heroData
	else
		self.addData.configid = self.needRace
		self.addData.star = self.needStar
	end
	self.starUpNeedHeros = table.clone(self._args.selectDatas)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	--dump(self._args)

	self.Panel_shards = g_seekWidgetByName(self._root,"Panel_shards")
	self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
	self.Button_choose = g_seekWidgetByName(self._root,"Button_choose",handler(self,self.sure))
	g_seekWidgetByName(self._root,"Text_choose")
	g_seekWidgetByName(self._root,"Text_des")
	g_seekWidgetByName(self._root,"Text_title")
	self.Text_select_num = g_seekWidgetByName(self._root,"Text_select_num")

	self.Button_one_key = g_seekWidgetByName(self._root,"Button_one_key",handler(self,self.oneKeyCall))
	self.Text_onekey = g_seekWidgetByName(self._root,"Text_onekey")

	self:initDatas()
	self:updateDraw()

	if self.needStar == 4 and self.needRace >= 1 and self.needRace <= 5 and self:getRaceNum(self.needRace) >= g_tab("TAB_GlobleValue", 10156 + self.needRace, 'Value') then --放置4星任意英雄
	else
		self.nodes.Text_des_0:hide()
		self.Button_one_key:hide()
		self.Button_choose:setPositionX(self._root:getContentSize().width/2)
	end
end

function UIMyHeroUp:getRaceNum(needRace)
	local racenum = 0
	for i,v in ipairs(HeroCache.heroInfo) do
		if g_tab("TAB_Hero", v.configid, 'HeroRace') == needRace and v.star == 4 then
			racenum = racenum + 1
		end
	end
	return racenum
end

function UIMyHeroUp:canAddOneKey(id,_type)
	for i,v in ipairs(self.starUpNeedHeros[self.index]) do
		if v.id == id and v._type == _type then
			return false
		end
	end
	return true
end

function UIMyHeroUp:oneKeyCall()
	local needNum = self.needNum - #self.starUpNeedHeros[self.index]
	if needNum == 0 then
		return
	end
	
	local saveHero = {}
	if self.needStar == 4 then
		for i,v in ipairs(self.nowDatas) do
			if v._type == 1 and self:canAddOneKey(v.id,v._type) and v.id ~= 0 then
				if not saveHero[v.configid] then
					saveHero[v.configid] = {}
				end
				if #saveHero[v.configid] < g_tab("TAB_GlobleValue",10129,"Value") then --每个英雄保留X个同名英雄
					table.insert(saveHero[v.configid], v)
				else
					if not UISureAgainUnloads:GcheckSureAgain({v.id}) then
						if #self.starUpNeedHeros[self.index] < self.needNum then
							table.insert(self.starUpNeedHeros[self.index],v)
						else
							break
						end
					end
				end
			end
		end
	end
	if #self.starUpNeedHeros[self.index] < self.needNum and self.needStar == 4 then
		g_showTipsById(1625)
	end
	self:updateAllItem()
	self.Text_select_num:setString(g_getStrById(105) .. #self.starUpNeedHeros[self.index].."/"..self.needNum)
end

function UIMyHeroUp:heroIsInHaveTabs(id)
	for i,v in ipairs(self.starUpNeedHeros) do
		for k,m in ipairs(v) do
			if m._type == 1 and i ~= self.index then
				if m.id == id then
					return true
				end
			end
		end
	end
	if id == self.heroData.id then
		return true
	end
	return false
end

function UIMyHeroUp:heroIsInHaveTabsNoIndex(id, star)
	for i,v in ipairs(self.starUpNeedHeros) do
		for k,m in ipairs(v) do
			if m._type == 1 then
				if m.id == id then
					return true
				end
			end
			if m._type == 0 then
				if m.index == id and m.Star == star then
					return true
				end
			end
		end
	end
	if id == self.heroData.id then
		return true
	end
	return false
end

function UIMyHeroUp:itemNumHave(id)
	local num = 0
	for i,v in ipairs(self.starUpNeedHeros) do
		for k,m in ipairs(v) do
			if m._type == 1 then
				if m.id == id then
					num = num + 1
				end
			end
		end
	end
	local count = ItemCache.getItemInfo(id).count
	if count - num > 0 then
		return count - num 
	end
	return 0
end

function UIMyHeroUp:initDatas()
	self.nowDatas = {}
	local heroInfos = table.clone(HeroCache.heroInfo)
	local itemInfos = table.clone(ItemCache.itemInfo)
	for i,v in ipairs(heroInfos) do
		local HeroRace = g_tab("TAB_Hero",v.configid,"HeroRace")
		if v.star == self.needStar then
			if self.needRace == HeroRace then
				local temp = {}
				temp._type = 1
				temp.id = v.id
				temp.lv = v.lv
				temp.lock = v.lock
				temp.configid = v.configid
				if not self:heroIsInHaveTabs(v.id) then
					table.insert(self.nowDatas,temp)
				end
			end
			if self.needRace == -1 then
				local temp = {}
				temp._type = 1
				temp.id = v.id
				temp.lv = v.lv
				temp.lock = v.lock
				temp.configid = v.configid
				if not self:heroIsInHaveTabs(v.id) then
					table.insert(self.nowDatas,temp)
				end
			end
			if self.needRace == 0 then
				if (self._args.from == "UIResearch" and self.heroData.StarID == v.configid) or self.heroData.configid == v.configid then
					local temp = {}
					temp._type = 1
					temp.id = v.id
					temp.lv = v.lv
					temp.lock = v.lock
					temp.configid = v.configid
					if not self:heroIsInHaveTabs(v.id) then
						table.insert(self.nowDatas,temp)
					end
				end
			end
			if self.needRace ~= 0 and self.needRace ~= -1 and self.needRace ~= 1 and self.needRace ~= 2 and self.needRace ~= 3 and self.needRace ~= 4 and self.needRace ~= 5 then
				local needRace = g_tab("TAB_Hero",self.needRace,"HeroRace")
				if v.configid == self.needRace then
					local temp = {}
					temp._type = 1
					temp.id = v.id
					temp.lv = v.lv
					temp.lock = v.lock
					temp.configid = v.configid
					if not self:heroIsInHaveTabs(v.id) then
						table.insert(self.nowDatas,temp)
					end
				end
			end
		end
	end

	table.sort(self.nowDatas, function (a,b)
		return g_sort_table_min(a,b,{"lock","lv","configid","id"})
    end )

    for i,v in ipairs(itemInfos) do
		local itemData = g_tab("TAB_Item",v.configid)
		if itemData.ItemType == 1023 then
			local HeroRace = itemData.HeroRace
			if itemData.Star == self.needStar then
				if self.needRace == HeroRace and self.needRace ~= 0 then
					local num = self:itemNumHave(v.id)
					for i=1,num do
						local temp = {}
						temp._type = 0
						temp.id = v.id
						temp.index = i + HeroRace * 10000
						temp.Star = self.needStar
						table.insert(self.nowDatas,1,temp)
					end
				end
				if self.needRace == -1 then
					local num = self:itemNumHave(v.id)
					for i=1,num do
						local temp = {}
						temp._type = 0
						temp.id = v.id
						temp.index = i + HeroRace * 10000
						temp.Star = self.needStar
						table.insert(self.nowDatas,1,temp)
					end
				end
				if self.needRace == 0 then
					if self.heroData.configid == v.configid then
						local num = self:itemNumHave(v.id)
						for i=1,num do
							local temp = {}
							temp._type = 0
							temp.id = v.id
							temp.index = i + HeroRace * 10000
							temp.Star = self.needStar
							table.insert(self.nowDatas,1,temp)
						end
					end
				end
				if self.needRace ~= 0 and self.needRace ~= -1 and self.needRace ~= 1 and self.needRace ~= 2 and self.needRace ~= 3 and self.needRace ~= 4 and self.needRace ~= 5 then
					local needRace = g_tab("TAB_Hero",self.needRace,"HeroRace")
					if v.configid == self.needRace then
						local num = self:itemNumHave(v.id)
						for i=1,num do
							local temp = {}
							temp._type = 0
							temp.id = v.id
							temp.index = i + HeroRace * 10000
							temp.Star = self.needStar
							table.insert(self.nowDatas,1,temp)
						end
					end
				end

			end
		end
	end

	if g_is_ios_check or self._args.from == "UIHeroUploadFall" then 
	else
		local temp = {}
		temp._type = 2
		temp.id = 0
		table.insert(self.nowDatas,temp)
	end
end

function UIMyHeroUp:updateDraw( ... )
	dump(self.starUpNeedHeros)
	self.Text_select_num:setString(g_getStrById(105) .. #self.starUpNeedHeros[self.index].."/"..self.needNum)
	self.itemCount = 0
	for i,v in ipairs(self.starUpNeedHeros[self.index]) do
		if v._type == 0 then
			self.itemCount = self.itemCount + 1
		end
	end
	self.itemCountHave = 0
	-- table.sort( self.nowDatas,function(a,b) 
	-- 	return a.lock < b.lock
	-- end)

	-- if self._args.from == "UIAidProject" then
	-- 	local data = table.clone(self.nowDatas)
	-- 	self.nowDatas = {}
	-- 	for i,v in ipairs(data) do
	-- 		if v._type == 1 then
	-- 			table.insert(self.nowDatas,v)
	-- 		end
	-- 	end
	-- end 
	g_createListViewItem(self,self.ListView_hero,5,self.nowDatas,self.Panel_shards,handler(self,self.updateFunc))
end

function UIMyHeroUp:showItemSourceFrom()
	print("跳转",self.addData.configid)
	g_openDlgWithName("UIGetAway",nil,{self.addData.configid,self.addData})
end

function UIMyHeroUp:updateFunc(item)
	local Panel_heroitem = g_seekWidgetByName(item,"Panel_heroitem",handler(self,self.touchHero))
	Panel_heroitem.data = item.data
	local Image_addbg = g_seekWidgetByName(item,"Image_addbg")
	local Button_add = g_seekWidgetByName(item,"Button_add",handler(self,self.showItemSourceFrom))
	local Text_heroname = g_seekWidgetByName(item,"Text_heroname")
	local nitem = nil
	if item.data._type == 0 then
		local itemData = ItemCache.getItemInfo(item.data.id)
		local data = g_tab("TAB_Item",itemData.configid)
		local name = 0
		Image_addbg:hide()
		Text_heroname:setString(data.s_Name)
		g_setLabelScale(Text_heroname)
		if Panel_heroitem.nitem then
		else
			nitem = G_ItemAll:icon({configid = itemData.configid,netData = {star = data.Star}})
			Panel_heroitem.nitem = nitem
			Panel_heroitem:addChild(nitem)
		end
		if  self:heroIsInHaveTabsNoIndex(item.data.index, data.Star) then --self.itemCountHave < self.itemCount and
			self.itemCountHave = self.itemCountHave + 1
			Panel_heroitem.nitem:setSelect(true)
		else
			Panel_heroitem.nitem:setSelect(false)
		end
		
	elseif item.data._type == 1 then
		local heroData = HeroCache.getHeroInfo(item.data.id)
		Image_addbg:hide()
		Text_heroname:setString(g_tab("TAB_Hero",heroData.configid,"s_Name"))
		if Panel_heroitem.nitem then
		else
			nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
			Panel_heroitem.nitem = nitem
			Panel_heroitem:addChild(nitem)
			
		end
		if self:heroIsInHaveTabsNoIndex(item.data.id) then
			Panel_heroitem.nitem:setSelect(true)
		else
			Panel_heroitem.nitem:setSelect(false)
		end
		
		-- if HeroCache.isInLineup(item.data.id) then
		-- 	Panel_heroitem.nitem:setLocked()
		-- end

	elseif item.data._type == 2 then
		Image_addbg:show()
		Text_heroname:setString("")
	end
	
	if self.index == 1 and self._args.from == "UIResearch" then
	else
		if Panel_heroitem.nitem then
			Panel_heroitem.nitem:hide_Image_lock()
			if UISureAgainUnloads:GcheckSureAgain({item.data.id}) then
				g_seekWidgetByName(Panel_heroitem.nitem,"Image_lock_0"):show()
			end
			if item.data.lock and  item.data.lock >= 1 then
				g_seekWidgetByName(Panel_heroitem.nitem,"Image_lock_0"):show()
			end
		end
		if nitem  then
			if UISureAgainUnloads:GcheckSureAgain({item.data.id}) then
				g_seekWidgetByName(nitem,"Image_lock_0"):show()
			end
			if item.data.lock and  item.data.lock >= 1 then
				g_seekWidgetByName(nitem,"Image_lock_0"):show()
			end
		end
	end
end

function UIMyHeroUp:updateAllItem( ... )
	self.itemCount = 0
	for i,v in ipairs(self.starUpNeedHeros[self.index]) do
		if v._type == 0 then
			self.itemCount = self.itemCount + 1
		end
	end
	self.itemCountHave = 0
	for i,v in ipairs(self.ListView_hero:getItems()[1]:getChildren()) do
		self:updateFunc(v)
	end
end

function UIMyHeroUp:removeHeroId(data)
	local index = 0
	for i,v in ipairs(self.starUpNeedHeros[self.index]) do
		if v._type == data._type and v.id == data.id then
			index = i
		end
	end
	table.remove(self.starUpNeedHeros[self.index],index)
end

function UIMyHeroUp:addHeroId(data)
	table.insert(self.starUpNeedHeros[self.index],data)
end

function UIMyHeroUp:touchHero(sender)
	if sender.data.lock == 1 then
		g_showListTips(1724)
		return 
	end
	if sender.data.id == g_player.ready_prophet_heroid then
		g_showListTips(2029)
		return 
	end
	if not sender.nitem:getSelect() and (self.needRace == -1 or self.needRace >= 1 and self.needRace <= 5) and HeroCache.getHeroInfo(sender.data.id) and g_tab('TAB_Hero', HeroCache.getHeroInfo(sender.data.id).configid, 'IsCoreHero') == 1 then
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(2264), function()
			self:checkHeroLockSelect(sender)
		end)
	else
		self:checkHeroLockSelect(sender)
	end
end

function UIMyHeroUp:checkHeroLockSelect(sender)
	if UISureAgainUnloads:GcheckSureAgain({sender.data.id}) and not (self.index == 1 and self._args.from == "UIResearch") then
		g_openDlgWithName("UISureAgainUnloads",DlgManager._border,{heroids = {sender.data.id},callfun = function ( ... )
				self.sender = sender
				self:sureunloads()
			end}
		)
		return
		-- return g_showFloatText(string.format( g_getStrById(743),g_getStrById(GameConst.GameLineType[HeroCache.isInLineup(sender.data.id)[2]] )))
	end
	self.sender = sender
	if not self.sender.nitem:getSelect() and UISureAgainUnloads:GcheckSureAgain({sender.data.id}) then
		g_openDlgWithName('UISureAgainUnloads', nil, {heroids = {sender.data.id}, callfun = handler(self, self.sureunloads)})
	else
		self:sureunloads()
	end
end

function UIMyHeroUp:sureunloads()
	if self.sender.nitem then
		if self.sender.nitem:getSelect() then
			self:removeHeroId(self.sender.data)
		else
			if #self.starUpNeedHeros[self.index] >= self.needNum then
				g_showTipsById(272)
				return
			end
			self:addHeroId(self.sender.data)
		end
	end
	self:updateAllItem()
	self.Text_select_num:setString(g_getStrById(105) .. #self.starUpNeedHeros[self.index].."/"..self.needNum)
end

function UIMyHeroUp:sure( ... )
	g_manager:find(self._args.from):setStarUpNeedHeros(self.starUpNeedHeros)
	g_manager:find(self._args.from):drawStarHeroNum({second = true})
	self:close()
end

function UIMyHeroUp:closeUI( ... )
	self:close()
end

function UIMyHeroUp:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_LINEUP_SAVE_RESP or msgId == msg_pb.MSGID_RESONATE_DEATTACH_RESP then
		if reader.returncode == 0 then
			-- self:updateDraw()
			self:updateAllItem()
		end
	end
end

return UIMyHeroUp