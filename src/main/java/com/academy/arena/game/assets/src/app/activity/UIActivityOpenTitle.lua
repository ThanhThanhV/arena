local UIActivityOpenTitle = class('UIActivityOpenTitle', UIBase)

function UIActivityOpenTitle:onInit()
	self.csbPath = 'res/ccs/UIActivityOpenTitle.csb'
	self:createNode()
	
    self.needHideTop = true
    self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
    self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
    self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.Recharge))
    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))

    self.ListView_activity = g_seekWidgetByName(self._root,"ListView_activity")
    self.Panel_type = g_seekWidgetByName(self._root,"Panel_type")
    self.datas = {}
    for i,v in ipairs(g_tabSrc("TAB_ActivityDescribe")) do
    	if v.DownShow == 1 and g_player.lv >= v.LvOpen then
    		table.insert(self.datas,v)
    	end
    end
    print("dddddddddddddddddddddddddd")
    self:initData()
    self:drawListView()
end

function UIActivityOpenTitle:initData()
	self.nowAcDatas = {}
	for i,v in ipairs(self.datas) do
		local acData = ActivityCache.getGmdataByPicidAndActid(v.Activityid,v.Photoid)
		if acData and ActivityCache.actIsOnline(acData.gimid) then
			table.insert(self.nowAcDatas,v)
		elseif v.Activityid == 502 then
			table.insert(self.nowAcDatas,v)
		end
	end
end

function UIActivityOpenTitle:drawListView()
	for i,v in ipairs(self.nowAcDatas) do
		local Item = self.Panel_type:clone()
		local Text_type 			= g_seekWidgetByName(Item, 'Text_type')
		local Image_type 			= g_seekWidgetByName(Item, 'Image_type')
		local Text_cross_type 		= g_seekWidgetByName(Item, 'Text_cross_type')
		local Image_cross_type 		= g_seekWidgetByName(Item, 'Image_cross_type')
		
		
		local Button_crossing 		= g_seekWidgetByName(Item, 'Button_crossing', handler(self, self.selectAcPage))
		local Panel_cross_select 	= g_seekWidgetByName(Item, 'Panel_cross_select', handler(self, self.selectAcPage))
		Button_crossing.gmid  		= gmid
		if Panel_cross_select then
			Panel_cross_select.gmid  = gmid
			Text_cross_type:setString(v.s_Name)
			g_loadTextureByCode(Image_cross_type, "res/icon/UIActivity/activity_"..v.Buttonid..".png",self)
			
		end
		local data = ActivityCache.getGmdataByPicidAndActid(v.Activityid,v.Photoid) or {}
		Item.data 					= data
		Item.gmid 					= data.gmid
		Item.activityid 			= data.activityid
		Item.picture 				= data.picture
		Item.tab  					= v
		Item.Button_crossing        = Button_crossing
		Item.Panel_select_effect	= g_seekWidgetByName(Item, 'Panel_select_effect')
		Item.Image_select 			= g_seekWidgetByName(Item, 'Image_select'):hide()
		Item.Panel_cross_select 	= g_seekWidgetByName(Item, 'Panel_cross_select')
		Text_type:setString(v.s_Name)
		Button_crossing.tab = v
		Panel_cross_select.tab = v
		g_loadTextureByCode(Image_type, "res/icon/UIActivity/activity_"..v.Buttonid..".png",self)
		self:addReddot(self.__cname, Button_crossing, -20, -35, ActivityCache.reddotEachActRewards, 3, {gmid = data.gmid}, v.Activityid..v.Photoid)	

		self.ListView_activity:pushBackCustomItem(Item)
	end
	self:showReddot()
	if self.nowAcDatas[1] then
		self:selectAcPage({tab = self.nowAcDatas[1]})
	end
end

function UIActivityOpenTitle:selectAcPage(sender)
	for i,v in ipairs(self.ListView_activity:getItems()) do
		if v.tab.Activityid == sender.tab.Activityid and v.tab.Photoid == sender.tab.Photoid then
			v.Image_select:show()
			v.Panel_cross_select:show()
			v.Button_crossing:hide()
		else
			v.Image_select:hide()
			v.Panel_cross_select:hide()
			v.Button_crossing:show()
			
		end
	end
	g_closeDlgWithName("UIActivityGift")
	g_closeActivityView()
	g_openDlgWithName(ActivityCache.getActivityDesp(sender.tab.Activityid, 1).s_activity, DlgManager._ui, {guide = true, activityid = sender.tab.Activityid,picture = sender.tab.Photoid}, 9999)
end

function UIActivityOpenTitle:closeUI( ... )
	g_closeDlgWithName("UIActivityGift")
	g_closeActivityView()
	self:close()
end

function UIActivityOpenTitle:Recharge()
	--todo 充值界面
	-- g_showTipsById(161)
	self:closeUI()
	if g_player.lv < g_tab("TAB_GlobleValue",10142,"Value") then
		-- g_showListTips()
		g_openTips(string.format( g_getStrById(1865),g_tab("TAB_GlobleValue",10142,"Value") ))
		return 
	end
	g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3},9999)
end

function UIActivityOpenTitle:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
		self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
	end
end

return UIActivityOpenTitle	