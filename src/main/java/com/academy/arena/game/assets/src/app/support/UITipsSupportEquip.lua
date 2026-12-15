local UITipsSupportEquip = class("UITipsSupportEquip",UIBase)

function UITipsSupportEquip:onInit()
	self.csbPath = 'res/ccs/UITipsSupportEquip.csb'
	self:createNode()
	self.pos = self._args.pos
	g_seekWidgetByName(self._root,"Panel_touch", handler(self, self.close))
	self.Panel_tips_show = g_seekWidgetByName(self._root,"Panel_tips_show")
	self.Panel_basic = g_seekWidgetByName(self._root,"Panel_basic")
	self.Panel_suits = g_seekWidgetByName(self._root,"Panel_suits")
	self.Panel_put_btn = g_seekWidgetByName(self._root,"Panel_put_btn")
	-- self.Panel_view_2 = g_seekWidgetByName(self.Panel_tips_show,"Panel_view_2"):hide()
	self.ListView_2 = g_seekWidgetByName(self.Panel_tips_show,"ListView_2")
	self.Panel_item = g_seekWidgetByName(self.Panel_tips_show,"Panel_item")
	self.Image_black = g_seekWidgetByName(self.Panel_tips_show,"Image_black")
	self.Text_name = g_seekWidgetByName(self.Panel_tips_show,"Text_name")
	self.Text_type_name = g_seekWidgetByName(self.Panel_tips_show,"Text_type_name")
	self.Panel_items = {self.nodes.Panel_item_1,self.nodes.Panel_item_2}
	self:initData()
	
end

function UITipsSupportEquip:initData()
	self.configid = 0
	self.star = 0
	self.oldCalcui = HeartenCache.calsuit() or 0
	if HeartenCache.HeartenEquip then
		for i,v in ipairs(HeartenCache.HeartenEquip) do
			if v.pos == self.pos then
				self.star = v.star
				self.configid = v.configid
			end
		end
	end
	dump(self.star)
	for _i,_v in ipairs(g_tabSrc("TAB_HeartenEquipComp")) do
		if _v.Position == self.pos then
			if _v.Amount == self.star then
				self.data = _v
			end
			if _v.Amount == math.min(self.star + 1,_v.Amount)  then
				self.nextData = _v
			end
			self.maxstar = _v.Amount
		end
	end
	dump(self.data)
	self:drawUI()
end

function UITipsSupportEquip:drawUI()
	local nItem = G_ItemAll:icon({configid = self.data.ItemID })
	-- nItem:setPosition(cc.p(self.Panel_item:getContentSize().width / 4,self.Panel_item:getContentSize().height/ 4))
	self.Panel_item:addChild(nItem)
	local itemInfo =  g_tab("TAB_Item",self.data.ItemID)
	self.Text_name:setString(itemInfo.s_Name)
	self.Text_type_name:setString(itemInfo.s_TypeDesc)
	self.nodes.Text_duan_0:setString(string.format( g_getStrById(3802),g_getStrById(3803 + self.star)))
	-- self.nodes.ListView_basic:removeAllChildren()
	-- local Panel_basic = self.Panel_basic:clone()
	-- local Panel_suits = self.Panel_suits:clone()
	local ListView_basic = g_seekWidgetByName(self.Panel_basic,"ListView_basic")
	local ListView_suits = g_seekWidgetByName(self.Panel_suits,"ListView_suits")
	ListView_basic:removeAllChildren()
	ListView_suits:removeAllChildren()
	for _i,_v in ipairs(self.data.u_Attributes) do
		local Panel_basic_att = self.nodes.Panel_basic_att:clone()
		local Text_basic_name = g_seekWidgetByName(Panel_basic_att,"Text_basic_name")
		local Text_basic_num = g_seekWidgetByName(Panel_basic_att,"Text_basic_num")
		local Image_att_type = g_seekWidgetByName(Panel_basic_att,"Image_att_type")
		local Text_basic_num_0 = g_seekWidgetByName(Panel_basic_att,"Text_basic_num_0")
		local Image_go = g_seekWidgetByName(Panel_basic_att,"Image_go")
		if _v and #_v > 0 then
			local att = g_tab('TAB_Attribute', _v[1])
			local attstr = 0
			local nextattstr = 0
			if att.Percent == 1 then
				attstr = _v[2]
			else
				attstr = (_v[2]/100)..'%'
			end
			Text_basic_num:setString(attstr)
		else
			Text_basic_num:setString(0)
		end
		local nextatt = g_tab('TAB_Attribute', self.nextData.u_Attributes[_i][1])
		Text_basic_name:setString(nextatt.s_Describe)
		g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..nextatt.Icon..".png",self)
		if nextatt.Percent == 1 then
			nextattstr = self.nextData.u_Attributes[_i][2]
		else
			nextattstr = (self.nextData.u_Attributes[_i][2]/100)..'%'
		end
		if self.star >= self.maxstar then
			Image_go:hide()
			Text_basic_num_0:hide()
		end
		Text_basic_num_0:setString(nextattstr)
		ListView_basic:pushBackCustomItem(Panel_basic_att)
	end
	for i,v in ipairs(g_tabSrc("TAB_HeartenEquipSuite")) do
		local Panel_single_att = self.nodes.Panel_single_att:clone()
		local Text_suits_name = g_seekWidgetByName(Panel_single_att,"Text_suits_name")
		if i <= HeartenCache.calsuit() then
			Text_suits_name:setColor(g_getColorOfRGB("008000"))
			g_seekWidgetByName(Panel_single_att,"Image_light"):show()
		else
			Text_suits_name:setColor(g_getColorOfRGB("4D4D4D"))
			g_seekWidgetByName(Panel_single_att,"Image_light"):hide()
		end
		Text_suits_name:setString(v.s_Desc)
		ListView_suits:pushBackCustomItem(Panel_single_att)
	end
	-- self.ListView_2:pushBackCustomItem(Panel_basic)
	-- self.ListView_2:pushBackCustomItem(Panel_suits)
	local Text_jihuo = g_seekWidgetByName(self.Panel_basic,"Text_jihuo")
	
	-- local Panel_put_btn = self.Panel_put_btn:clone()
	local Text_put = g_seekWidgetByName(self.Panel_put_btn,"Text_put")
	local Button_put = g_seekWidgetByName(self.Panel_put_btn,"Button_put",handler(self,self.jihuo))
	local Panel_item = g_seekWidgetByName(self.Panel_put_btn,"Panel_item"):hide()
	local Text = g_seekWidgetByName(self.Panel_put_btn,"Text_cost"):hide()
	local str = ""
	-- self.Text_chat_info_content , self.calWidth = g_createRichLabelByCopy(Text,str,OUTLINE_FLAG)
	-- for j=1,5 do
	-- 	local Image_star = g_seekWidgetByName(self.Panel_tips_show,"Image_star_"..j)
	-- 	if self.star <= 5 then
	-- 		Image_star:loadTexture('star_1.png',1)
	-- 		if j <= self.star then
	-- 			g_disGray(Image_star)
	-- 		else
	-- 			g_gray(Image_star)
	-- 		end
	-- 	else
	-- 		Image_star:loadTexture('star_2.png',1)
	-- 		if j+5 <= self.star then
	-- 			g_disGray(Image_star)
	-- 		else
	-- 			g_gray(Image_star)
	-- 			if j + 5 == 10 then
	-- 				Image_star:hide()
	-- 			end
	-- 		end
	-- 	end
	-- end
	if self.star >=  self.maxstar then
		self.Image_black:hide()
		-- self.Text_chat_info_content:hide()
		Panel_item:hide()
		self.Panel_items[1]:hide()
		self.Panel_items[2]:hide()
		Text_put:setString("MAX")
		Button_put:hide()
		self.nodes.Text_max:show()
	else
		self.nodes.Text_max:hide()
		self.isAllenough = {}
		for i,v in ipairs(self.data.u_Consume) do
			local Text_num = g_seekWidgetByName(self.Panel_items[i],"Text_num")
			local configid = v[1]
			local count = v[2]
			Button_put.configid = configid
			Button_put.count = count
			str = string.format(string.format(g_getStrById(1108),g_getBigNumString(ItemCache.getItemCount(configid)),g_getBigNumString(count)))
			if self.configid == 0 then
				self.Image_black:show()
				Text_jihuo:show()
				Text_put:setString(g_getStrById(231))
			else
				self.Image_black:hide()
				Text_jihuo:hide()
				Text_put:setString(g_getStrById(3813))
			end
			if ItemCache.getItemCount(configid) >= count then
				Text_num:setColor(g_getColorOfRGB("00D300"))
			else
				Text_num:setColor(g_getColorOfRGB("FF3519"))
			end
			Text_num:setString(str)
			local nitem = G_ItemAll:icon({configid = configid})
			self.Panel_items[i]:addChild(nitem)
			if ItemCache.getItemCount(configid) < count then
				if i == 2 then
					UIBase:addTouchEventListenerWithType(self.Panel_items[i],function()
						g_showItemNotEnough(self.data.ItemID)
					end)
				else
					UIBase:addTouchEventListenerWithType(self.Panel_items[i],function()
						g_showItemNotEnough(configid)
					end)
				end
				
			else
				g_showItemTips(self.Panel_items[i],{configid = configid})
			end
		end
	end
end



function UITipsSupportEquip:jihuo(sender)
	if self.star >= self.maxstar then
		g_showTipsById(3380)
		return
	end
	for i,v in ipairs(self.data.u_Consume) do
		if ItemCache.getItemCount(v[1]) < v[2] then
			g_showItemNotEnough(v[1])
			return
		end
	end
	self.power = g_player.fightpower
	local reader = hearten_pb.MSG_HEARTEN_EQUIP_STARUP_REQ()
	reader.equipid = self.pos
	NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_EQUIP_STARUP_REQ,reader)
end

function UITipsSupportEquip:onExit()
	local UISupport = g_manager:find("UISupport")
	
	if UISupport then
		UISupport.isPlay = true
		UISupport:runActionequips()
	end
end

function UITipsSupportEquip:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_HEARTEN_EQUIP_STARUP_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_EQUIP_LIST_REQ)
		self.isShowUP = true
	elseif msgid == msg_pb.MSGID_HEARTEN_EQUIP_LIST_RESP and reader.returncode == 0 then
		-- g_showTipsById(1104)
		
		if self.isShowUP then
			dump("self.oldCalcui",self.oldCalcui)
			dump("HeartenCache.calsuit()",HeartenCache.calsuit())
			
			g_openDlgWithName("UISupportEquipUp",nil,{pos = self.pos,power = self.power,isShowLabel = (self.oldCalcui ~= HeartenCache.calsuit())})
			self:initData()
			self.isShowUP = false
			local UISupport = g_manager:find("UISupport")
			if UISupport then
				UISupport:showPanelequip()
			end
			NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_LIST_REQ)
		end
		

	end
end

return UITipsSupportEquip