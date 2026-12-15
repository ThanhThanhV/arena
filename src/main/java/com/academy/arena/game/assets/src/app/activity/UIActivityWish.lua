local UIActivityWish = class("UIActivityWish",ActBase)
function UIActivityWish:uiInit()
	self.csbPath = "res/ccs/UIActivityWish.csb"
	self:createNode()
	self.Text_last_time = g_seekWidgetByName(self._root,"Text_last_time")
	g_seekWidgetByName(self._root,"Button_0",handler(self,self.showdetail))
	self.zongzis = {}
	self.CheckBoxs = {}
	for i=1,6 do
		Panel_zongzi = g_seekWidgetByName(self._root,"Panel_zongzi_"..i)
		Panel_zongzi.index = i
		local CheckBox = g_seekWidgetByName(Panel_zongzi,"CheckBox_1",handler(self,self.select))
		CheckBox:setSelected(false)
		CheckBox.index = i
		CheckBox:hide()
		self.CheckBoxs[i] = CheckBox
		self.zongzis[i] = Panel_zongzi
	end
	g_seekWidgetByName(self._root,"Button_wish",handler(self,self.onBtnWish))
	self.Text_wish = g_seekWidgetByName(self._root,"Text_wish")
	self.Text_no_wish = g_seekWidgetByName(self._root,"Text_no_wish"):hide()
	self.selectPage = {}
	
end

function UIActivityWish:drawUI()
	-- dump(self.data)
	self.count = 0
	self.data1002 = {}
	self.data1055 = {}
	self.data1001 = {}
	self.data9006 = {}
	self.data9007 = {}
	for i,v in ipairs(self.data.rule) do
		if v.ruletype == 1002   then
			table.insert(self.data1002,v)
		elseif v.ruletype == 1055 then
			table.insert(self.data1055,v)
		elseif v.ruletype == 1001 then
			table.insert(self.data1001,v)
		elseif v.ruletype == 9006 then
			table.insert(self.data9006,v)
		elseif v.ruletype == 9007 then
			table.insert(self.data9007,v)
		end
	end
	for i,v in ipairs(self.data1002) do
		self.CheckBoxs[i].data = self.data1002[i]
	end
	self.CheckBoxs[5].data = self.data1055[1]
	self.CheckBoxs[6].data = self.data1001[1]
	-- dump(self.data)
	for i,v in ipairs(self.data9006) do
		local temp = 0
		if v.progress % 6 == 0 then
			if v.progress == 0 then
				temp = 0
			else
				temp = 6
			end
		else
			temp = v.progress % 6
		end
		if v.progress ~= 0 then
			self.CheckBoxs[temp]:setSelected(true)
			self.count  = self.count + 1
		end
		self.selectPage[i] = temp
	end
	local Image_icon
	for i,v in ipairs(self.zongzis) do
		self:initItem(i)
		if i <= 4 and self.data1002[i] and self.data1002[i].award[1] then
			local configid = self.data1002[i].award[1].configid
			g_seekWidgetByName(self.zongzis[i],"Text_terms"):setString(self.data1002[i].describe)
			Image_icon = g_seekWidgetByName(self.zongzis[i],"Image_icon")
			Image_icon:setScale(0.7)
			g_loadTextureByCode(Image_icon,"res/icon/Item/item_"..configid..".png",self)
			g_seekWidgetByName(self.zongzis[i],"Text_icon_num"):setString(self.data1002[i].award[1].count)
			g_showItemTips(Image_icon,{configid = configid})
			-- self.CheckBoxs[i].data = self.data1002[i]
			if self.data1002[i].progress >= self.data1002[i].condition[1] then
				self.CheckBoxs[i]:show()
				self:hideItem(i)
				local Panel_item = g_seekWidgetByName(self.zongzis[i],"Panel_item")
				local data = {}
				data.configid = self.data1002[i].award[1].configid
				data.count = self.data1002[i].award[1].count
				local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
				Panel_item:addChild(nitem)
				g_showItemTips(Panel_item,{configid = data.configid})
				-- g_seekWidgetByName(self.zongzis[i],"Image_bg_2"):hide()
			end
		elseif i == 5 and self.zongzis[i] and self.data1055[1] then
			Image_icon = g_seekWidgetByName(self.zongzis[i],"Image_icon")
			Image_icon:setScale(0.7)
			g_seekWidgetByName(self.zongzis[i],"Text_terms"):setString(self.data1055[1].describe)
			g_seekWidgetByName(self.zongzis[i],"Text_icon_num"):setString(self.data1055[1].award[1].count)
			-- self.CheckBoxs[i].data = self.data1055[1]
			g_loadTextureByCode(Image_icon,"res/icon/Item/item_"..self.data1055[1].award[1].configid..".png",self)
			g_showItemTips(Image_icon,{configid = self.data1055[1].award[1].configid})
			if self.data1055[1].progress >= 100 then
				self.CheckBoxs[i]:show()
				self:hideItem(i)
				local Panel_item55 = g_seekWidgetByName(self.zongzis[i],"Panel_item")
				local data55 = {}
				data55.configid = self.data1055[1].award[1].configid
				data55.count = self.data1055[1].award[1].count
				local nitem55 = G_ItemAll:icon({configid = data55.configid,netData = data55})
				Panel_item55:addChild(nitem55)
				g_showItemTips(Panel_item55,{configid = data55.configid})
			end
		elseif i == 6 and self.zongzis[i] and self.data1001[1] then
			Image_icon = g_seekWidgetByName(self.zongzis[i],"Image_icon")
			Image_icon:setScale(0.7)
			g_seekWidgetByName(self.zongzis[i],"Text_terms"):setString(self.data1001[1].describe)
			g_seekWidgetByName(self.zongzis[i],"Text_icon_num"):setString(self.data1001[1].award[1].count)
			-- self.CheckBoxs[i].data = self.data1001[1]
			g_loadTextureByCode(Image_icon,"res/icon/Item/item_"..self.data1001[1].award[1].configid..".png",self)
			g_showItemTips(Image_icon,{configid = self.data1001[1].award[1].configid})
			if self.data1001[1].progress > 0  then
				self.CheckBoxs[i]:show()
				self:hideItem(i)
				local Panel_item01 = g_seekWidgetByName(self.zongzis[i],"Panel_item")
				local data01 = {}
				data01.configid = self.data1001[1].award[1].configid
				data01.count = self.data1001[1].award[1].count
				local nitem01 = G_ItemAll:icon({configid = data01.configid,netData = data01})
				Panel_item01:addChild(nitem01)
				g_showItemTips(Panel_item01,{configid = data01.configid})
			end

		end
	end
	if self.data9007[1].progress > 0 then
		self:playEff()
		for i,v in ipairs(self.data9006) do
			if v.progress ~= 0 then
				self.selectPage[i] = 0
			end
		end
	end
	self.Text_wish:setString(g_getStrById(2782))
	self.Text_no_wish:setString(g_getStrById(2790))
end

function UIActivityWish:hideItem(index)
	g_seekWidgetByName(self.zongzis[index],"Image_icon"):hide()
	g_seekWidgetByName(self.zongzis[index],"Image_here"):hide()
	g_seekWidgetByName(self.zongzis[index],"Image_term"):hide()
	g_seekWidgetByName(self.zongzis[index],"Image_bg_1"):hide()
	g_seekWidgetByName(self.zongzis[index],"Image_open_zongzi"):hide()
	g_seekWidgetByName(self.zongzis[index],"Panel_maybe_effect"):hide()

end

function UIActivityWish:initItem(index)
	g_seekWidgetByName(self.zongzis[index],"Image_bg_1"):hide()
	g_seekWidgetByName(self.zongzis[index],"Image_open_zongzi"):hide()
end

function UIActivityWish:select(sender)
	dump(self.selectPage)
	-- if not table.indexOf(self.selectPage,0) then
	-- 	g_showTipsById(2823)
	-- 	self.CheckBoxs[sender.index]:setSelected(true)
	-- 	return
	-- end
	-- local canSet = false
	-- for i,v in ipairs(self.data9006) do
	-- 	if sender:isSelected() then
	-- 		if v.condition[2] == sender.index then
	-- 			v.condition[2] = 0
	-- 		end
	-- 	else
	-- 		if v.condition[2] == 0 then
	-- 			v.condition[2] = sender.index
	-- 			canSet = true
	-- 		end
	-- 	end
	-- end

	-- if not canSet then
	-- 	g_showTipsById(2823)
	-- 	return
	-- end
	-- if self.isSend then
	-- 	-- sender:setSelected(false)
	-- 	-- print("=========////////////")
	-- 	return
	-- end	
	-- if self.selecting then
	-- 	self:delayFunc(function ()
	-- 		for i,v in ipairs(self.data9006) do
	-- 			if v.progress ~= 0 then
	-- 				self.CheckBoxs[v.progress]:setSelected(true)
	-- 			end
	-- 		end
	-- 	end)
	-- 	return
	-- end 
	-- self.selecting = true
	if self.data9007[1].progress > 0 then
		self.CheckBoxs[sender.index]:setSelected(false)
		return
	end
	-- local temp = 0
	-- for i,v in ipairs(self.data9006) do
	-- 	if v.progress ~= 0 then
	-- 		temp = temp + 1
	-- 	end
	-- end
	if not table.indexof(self.selectPage,0) and not sender:isSelected() then
		g_showTipsById(2834)
		self.CheckBoxs[sender.index]:setSelected(true)
		return
	end

	local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
	-- self.isSend = true
	reader.gmid = self.gmid
	local temp = 0
	for i,v in ipairs(self.data9006) do
		if v.progress % 6 == 0 then
			if v.progress == 0 then
				temp = 0
			else
				temp = 6
			end
		else
			temp = v.progress % 6
		end
		if temp == sender.index then
			v.progress = 0
			reader.index = self.data9006[i].index
			reader.param:append(0)
			break
		elseif v.progress == 0 then
			v.progress  = sender.data.index
			reader.index = self.data9006[i].index
			if table.indexof(self.selectPage,sender.index) then
			else
				reader.param:append(sender.data.index)
				break
			end
			
		end
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
 	dump(self.selectPage)

end

function UIActivityWish:onBtnWish()
	if table.indexof(self.selectPage,0) then
		g_showTipsById(2823)
		return
	else
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(2822),function ()
			self:playEff()
			local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
			reader.gmid = self.gmid
			reader.index = self.data9007[1].index
			-- reader.param:append(self.nowSelect)
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)

			local effect = GameEffect.createEffect(self,4,150,nil,nil,false,false)
			effect:setAnimation(0, 'animation', false)
		 	effect:addTo(self.nodes.Button_wish)
		 	effect:setPosition(self.nodes.Button_wish:getContentSize().width/2,self.nodes.Button_wish:getContentSize().height)
		end)
	end

	
end

function UIActivityWish:showdetail()
	g_openDlgWithName("UIRule",DlgManager._border,{nil,self.reader.des})
end

function UIActivityWish:playEff()
	if table.indexof(self.selectPage,0) then
		return
	end
	for j,k in ipairs(self.CheckBoxs) do
		self.CheckBoxs[j]:hide()
	end
	local temp = 0
	for i,v in ipairs(self.data9006) do
		if v.progress % 6 == 0 then
			if v.progress == 0 then
				temp = 0
			else
				temp = 6
			end
		else
			temp = v.progress % 6
		end
		self:lastItem(temp)
	 	self.Text_no_wish:show()
		self.Text_wish:hide()
		g_gray(self.nodes.Button_wish)
		

	 	-- self.CheckBoxs[v.progress]:hide()
	 	
	 -- 	local Panel_item = g_seekWidgetByName(self.zongzis[v.progress],"Panel_item")
		-- local data = {}
	 -- 	if v.progress <= 4 then
		-- 	data.configid = self.data1002[v.progress].award[1].configid
		-- 	data.count = self.data1002[v.progress].award[1].count
		-- elseif v.progress == 5 then
		-- 	data.configid = self.data1055[1].award[1].configid
		-- 	data.count = self.data1055[1].award[1].count
		-- elseif v.progress == 6 then
		-- 	data.configid = self.data1001[1].award[1].configid
		-- 	data.count = self.data1001[1].award[1].count
		-- end
		-- local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
		-- Panel_item:addChild(nitem)
		-- g_showItemTips(Panel_item,{configid = data.configid})
	end
end


function UIActivityWish:lastItem(index)
	g_seekWidgetByName(self.zongzis[index],"Image_bg_2"):hide()
	g_seekWidgetByName(self.zongzis[index],"Image_bg_1"):show()
	g_seekWidgetByName(self.zongzis[index],"Image_new_zongzi"):hide()
	g_seekWidgetByName(self.zongzis[index],"Image_open_zongzi"):show()
	g_seekWidgetByName(self.zongzis[index],"Image_term"):hide()
	g_seekWidgetByName(self.zongzis[index],"Panel_maybe_effect"):hide()
	self.CheckBoxs[index]:show()

end

function UIActivityWish:update()
	if g_server_time >= self.data.endtime then
		self.Text_last_time:setString(g_getStrById(1841))
	else
	  	local str,senconds = g_getTimeLoadString(self.data.endtime)
	   	self.Text_last_time:setString(str)
	end
end

function UIActivityWish:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_OPERATION_RESP then
		-- printLog(reader)
		if reader.returncode == 0 then
			-- g_award(reader)
			self.selecting = nil
			self.isSend = false
		end
	end

end

return UIActivityWish