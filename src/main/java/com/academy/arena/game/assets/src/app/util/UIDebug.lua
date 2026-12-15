local UIDebug = class("UIDebug",UIBase)

function UIDebug:onInit()
	self.csbPath = "res/ccs/UIDebug.csb"
	self:createNode()

	self.ListView_gm = g_seekWidgetByName(self._root,"ListView_gm")

	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	UIBase:addTouchEventListenerWithType(self._root,handler(self,self.close))

	self.TextField_num = g_seekWidgetByName(self._root,"TextField_num")
	self.TextField_id = g_seekWidgetByName(self._root,"TextField_id")
	self.Button_get_h = g_seekWidgetByName(self._root,"Button_get_h",handler(self,self.getInfo))
	loadTabToKeyTab("Gm")
	for i,v in ipairs(g_tabSrc("TAB_Gm")) do
		local Panel_item = self.Panel_item:clone():show()
		self.ListView_gm:addChild(Panel_item)
		local Button_get = g_seekWidgetByName(Panel_item,"Button_get",handler(self,self.getReward))
		Button_get.text:setString(v.s_Des)
		Button_get.data = v.u_Item
		local ListView_reward = g_seekWidgetByName(Panel_item,"ListView_reward")
		local index = 1
		for k,reward in pairs(v.u_Item) do
			local id = reward[1]
			-- print("--------id----",id)
			local num = reward[2]
			-- local item = G_ItemAll:icon()
			-- g_creatItem(nil,item,id)
			-- local panel = ccui.Layout:create()
			-- panel:addChild()
			local item = G_ItemAll:icon({configid = id, netData = {count = reward[2]}})
			item:setScale(0.8)
			item:setPositionX(item:getContentSize().width * (index - 1))
			ListView_reward:addChild(item)
			break
		end
	end

	-- local effect = g_playUIeffect(1032,nil,nil,false,1)
	-- effect:setAnchorPoint(0.5,0.5)
	-- effect:setPosition(self._root:getContentSize().width/2,self._root:getContentSize().height/2)
	-- self._root:addChild(effect)
end

function UIDebug:getInfo()
	-- print("-----------self.TextField_id:getString()--",self.TextField_id:getString())
	local id = tonumber(self.TextField_id:getString())
	local num = tonumber(self.TextField_num:getString())
	if not id or not num then
		g_openTips("id非法")
		return
	end
	local reader = item_pb.MSG_ITEM_DEBUG_REQ()

	-- local ItemType = g_tab("TAB_Item",id,"ItemType")
  --   if ItemType == GameConst.IT_HERO_ITEM then
  --   	local reader = hero_pb.MSG_HERO_DEBUG_REQ()
		-- reader.configid:append(id)
		-- NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DEBUG_REQ,reader)
		-- return
  --  end     	
	reader.configid = id
	reader.count = num
	NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_DEBUG_REQ,reader)
	-- self:close()
end


function UIDebug:getReward(sender)
	local data = sender.data
	-- dump(data)
	for i,v in ipairs(data) do
		local reader = item_pb.MSG_ITEM_DEBUG_REQ()
		reader.configid = v[1]
		reader.count = v[2]
		NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_DEBUG_REQ,reader)
	end
	g_gm_playerlv = g_player.lv
end

function UIDebug:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLAYER_DEBUG_JSON_RESP then
		if reader.returncode == 0 then
			g_openTips("哎呦，更新对了哦")
		else
			g_openTips("臭傻逼，表又填错了，更新失败")
		end
	end
end

return UIDebug