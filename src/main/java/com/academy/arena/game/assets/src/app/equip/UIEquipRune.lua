local UIEquipRune = class("UIEquipRune",UIBase)

function UIEquipRune:onInit()
	self.csbPath = "res/ccs/UIEquipRune.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openHelp))
    g_seekWidgetByName(self._root,"Button_look",handler(self,self.skillShow))
    self.LoadingBar_energy = g_seekWidgetByName(self._root,"LoadingBar_energy"):setPercent(0)
    self.Panel_rune = {}
    self.Image_item = {}
    for i=1,2 do
    	local Image_rune = g_seekWidgetByName(self._root,"Image_rune_"..i)
    	local btn = g_seekWidgetByName(Image_rune,"Button_bg",handler(self,self.btnAddRune))
    	btn.index = i
    	self.Panel_rune[i] = g_seekWidgetByName(Image_rune,"Panel_rune")
    	local Image_item_bg = g_seekWidgetByName(self._root,"Image_item_bg_"..i)
    	Image_item_bg.Image_item = g_seekWidgetByName(Image_item_bg,"Image_item")
    	Image_item_bg.Text_num = g_seekWidgetByName(Image_item_bg,"Text_num")
		table.insert( self.Image_item,Image_item_bg)
    end
    self.btnWash = g_seekWidgetByName(self._root,"Button_wash",handler(self,self.btnWash))
    self.Image_yes = {}
    self.Text_tips = {}
    for i=1,3 do
    	local Image_no = g_seekWidgetByName(self._root,"Image_no_"..i)
    	self.Image_yes[i] = g_seekWidgetByName(Image_no,"Image_yes"):hide()
    	self.Text_tips[i] = g_seekWidgetByName(self._root,"Text_tips_"..i)
    end

	self.Image_rune_2 = g_seekWidgetByName(self._root,"Image_rune_2")
	self.Panel_rune_2 = g_seekWidgetByName(self.Image_rune_2,"Panel_rune",handler(self,self.showTips))
	self.Image_add_2 = g_seekWidgetByName(self.Image_rune_2,"Image_add"):hide()
	local nitem = G_ItemAll:icon({configid = g_tab("TAB_GlobleValue",10257,"Value")})
	self.Panel_rune_2:addChild(nitem)

	self.tabData = g_tabSrc("TAB_RuneRefine")
    self:drawList()
end

function UIEquipRune:drawCost( ... )
	local lv = self.selectData.refinelv
	self:drawList()
	if self.selectData.configid == g_tab("TAB_GlobleValue",10257,"Value") then
		self.selectData = {}
		if lv == 0 then
			lv = 3
			self.selectData = nil
			self.Panel_rune[1]:removeAllChildren()
		end
	else
		local nitem = G_ItemAll:icon({configid = self.selectData.configid})
		self.Panel_rune[1]:removeAllChildren()
		self.Panel_rune[1]:addChild(nitem)
		g_seekWidgetByName(nitem,"Text_num"):hide()
		g_disGray(self.btnWash)	
	end
	
	
	self:updataBar()
	if lv ~= 3 and next(self.tabData[lv + 1]) then
		for i,v in ipairs(self.tabData[lv + 1].u_Cost) do
			self.Image_item[i]:show()
			g_loadTextureByCode(self.Image_item[i].Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",v[1],"Icon")..".png",self)
			g_showItemTips(self.Image_item[i].Image_item,{configid = v[1]})
			self.Image_item[i].Text_num:setString(g_getBigNumString(ItemCache.getItemCount(v[1])).."/"..v[2])
			if v[2] > ItemCache.getItemCount(v[1])then
				self.Image_item[i].Text_num:setColor(g_convertColor("ff6060"))
			else
				self.Image_item[i].Text_num:setColor(g_convertColor("FFFFFF"))
			end
		end

		
	end
	-- self:DrawRunes(self.selectData)
	
end

function UIEquipRune:showTips()
	if self.selectData and next(self.selectData) then
		local itemData = g_tab("TAB_Item",self.selectData.configid)
		local data  = {notuse = true, refineData = self.tabData[self.selectData.refinelv + 1], score = self.selectData.score, configid = self.selectData.configid,Quality = itemData.Quality,ItemType = itemData.ItemType, star = itemData.Star,type = itemData.ButtonType,count = self.selectData.count,data = self.selectData}
		g_openDlgWithName("UITipsRunes",nil,data)
	else
		local configid = g_tab("TAB_GlobleValue",10257,"Value")
		local itemData	= g_tab("TAB_Item",configid) 
		local d = table.clone( itemData)
		d.configid = configid
		g_openDlgWithName("UITipsItem",DlgManager._tips,d)
	end
end

function UIEquipRune:drawList()
	for i,v in ipairs(self.tabData[ 1].u_Cost) do
		self.Image_item[i]:show()
		g_loadTextureByCode(self.Image_item[i].Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",v[1],"Icon")..".png",self)
		g_showItemTips(self.Image_item[i].Image_item,{configid = v[1]})
		self.Image_item[i].Text_num:setString(g_getBigNumString(ItemCache.getItemCount(v[1])).."/"..v[2])
		if v[2] > ItemCache.getItemCount(v[1])then
			self.Image_item[i].Text_num:setColor(g_convertColor("ff6060"))
		else
			self.Image_item[i].Text_num:setColor(g_convertColor("FFFFFF"))
		end
	end

	for i,v in ipairs(self.Text_tips) do
		if self.selectData and i <= self.selectData.refinelv then
			v:setColor(g_convertColor("6cfc8a"))
			self.Image_yes[i]:show()
		else
			v:setColor(g_convertColor("FFFFFF"))
			self.Image_yes[i]:hide()
		end
	end
end
function UIEquipRune:DrawRunes(sender)
	dump(sender)
	if not sender then
		self.Panel_rune[1]:removeAllChildren()
		self.selectData = nil
		self:drawList()
		self.LoadingBar_energy:setPercent(0)
		return 
	end
	self.selectData = sender
	self.selectData.refinelv = self.selectData.refinelv or 1
	self:drawCost()

	-- local nitem = G_ItemAll:icon({configid = sender.configid})
	-- self.Panel_rune[1]:addChild(nitem)
	-- g_seekWidgetByName(nitem,"Text_num"):hide()
end

function UIEquipRune:btnAddRune(sender)

	if sender.index == 1 then
		g_openDlgWithName("UIEquipRuneList",nil,{selectPage = self.selectData})
	else

	end

end

function UIEquipRune:updataBar()
	if self.selectData and next(self.selectData) then
		self.LoadingBar_energy:setPercent(self.selectData.refinelv/3 *100)
	else
		self.LoadingBar_energy:setPercent(0)
	end
end

function UIEquipRune:btnWash()
	if not self.selectData then
		return  g_showTipsById(2944)
	end
	for i,v in ipairs(self.tabData[self.selectData.refinelv + 1].u_Cost) do
		if v[2] > ItemCache.getItemCount(v[1])then
			g_showItemNotEnough(v[1])
			return 
		end
	end
	if self.selectData.refinelv == 0 then
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(2948), function()
			local reader = item_pb.MSG_ITEM_REFINE_REQ()
			reader.itemid = self.selectData.id
			NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_REFINE_REQ,reader)
		end)
	else
		local reader = item_pb.MSG_ITEM_REFINE_REQ()
		reader.itemid = self.selectData.id
		NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_REFINE_REQ,reader)
	end
	-- local old_data = table.clone(self.selectData)
	-- old_data.refinelv = 0
	-- local curr_data = table.clone(self.selectData)
	-- curr_data.refinelv = 1
	-- local att = {}
	-- att.id = 10
	-- att.value = 500
	-- table.insert( curr_data.prop, att )
	-- g_openDlgWithName("UIEquipRuneWin",DlgManager._tips,{old_data = old_data,curr_data = curr_data})

end

function UIEquipRune:openHelp()
	g_openDlgWithName("UIRule",nil,{79})
end

function UIEquipRune:skillShow()
	g_openDlgWithName("UIMyHeroSkill")
end

function UIEquipRune:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_ITEM_REFINE_RESP then
		if reader.returncode == 0 then
			self.selectData = ItemCache.newReaderData(reader.curr_data)
			self:drawCost()
			g_openDlgWithName("UIEquipRuneWin",DlgManager._window,reader)
			
		end
		
	end
end



return UIEquipRune