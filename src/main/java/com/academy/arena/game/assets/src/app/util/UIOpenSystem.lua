local UIOpenSystem = class("UIOpenSystem",UIBase)

function UIOpenSystem:onInit()
	self.csbPath = "res/ccs/UIOpenSystem.csb"
	self:createNode()

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))

	self.Panel_tips = g_seekWidgetByName(self._root,"Panel_tips",handler(self,self.closeUI)):hide()

	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_close")

	self.Text_sys_name = g_seekWidgetByName(self._root,"Text_sys_name")
	self.Text_function_des = g_seekWidgetByName(self._root,"Text_function_des")
	self.Image_func_icon_tip = g_seekWidgetByName(self._root,"Image_func_icon_tip")

	self.Text_get = g_seekWidgetByName(self._root,"Text_get")
	self.Text_noopen = g_seekWidgetByName(self._root,"Text_noopen")	

	self.Panel_info = g_seekWidgetByName(self._root,"Panel_info")

	self.ListView_sys = g_seekWidgetByName(self._root,"ListView_sys")

	self.Button_get = g_seekWidgetByName(self._root,"Button_get",handler(self,self.gotoFunc))
	self.Button_noopen = g_seekWidgetByName(self._root,"Button_noopen",handler(self,self.noOpenFunc))
	self.Button_noopen:setTouchEnabled(false)
	self:initData()
	self:drawListView()
end

function UIOpenSystem:gotoFunc(sender)
	local data = sender.data
	self:close()
	g_openUIBySouceType(data.SoureId)
end

function UIOpenSystem:noOpenFunc(sender)
	local data = sender.data
end

function UIOpenSystem:drawListView()
	local num = 3
	local boder = 0
	local layout = nil
	self.ListView_sys:removeAllItems()
	for i,v in ipairs(self.openDatas) do
		local Panel_info = self.Panel_info:clone()
		if boder == 0 then
			boder = (self.ListView_sys:getContentSize().width - num*Panel_info:getContentSize().width) / (num - 1)
		end
		if i%num == 1 then
			layout = ccui.Layout:create()
			layout:setContentSize(self.ListView_sys:getContentSize().width ,Panel_info:getContentSize().height)
		end
		local indexNum = i%num
		if i % num == 0 then
			indexNum = num
		end
    	Panel_info:setPosition((indexNum-1)*(Panel_info:getContentSize().width+ boder),0)
		layout:addChild(Panel_info)
		if not layout:getParent() then
			self.ListView_sys:addChild(layout)
		end
		Panel_info.data = v
		self:createItem(Panel_info)
	end
	-- PushManager.checkPushs()
end

function UIOpenSystem:createItem(Panel_info)
	local data = Panel_info.data
	local Image_func_icon = g_seekWidgetByName(Panel_info,"Image_func_icon")
	local path = "res/icon/UIOpenSystem/open_system_icon_"..data.Icon..".png"
	local Text_open_des = g_seekWidgetByName(Panel_info,"Text_open_des")
	g_loadTextureByCode(Image_func_icon,path,self)
	Text_open_des:setString(string.format(g_getStrById(1083),data.GradeNum))
	local Text_name = g_seekWidgetByName(Panel_info,"Text_name")
	Text_name:setString(data.s_Name)
	local Panel_item = g_seekWidgetByName(Panel_info,"Panel_item")

	Panel_item.endFunc = function (sender)
		self:getReward(sender)
	end
	local chapterdata = g_getRewardByDropId(data.OpenReward) or {}

	assert(chapterdata[1],"奖励id错误"..data.OpenReward)
	g_creatItem(nil,Panel_item,chapterdata[1].itemId)
	local Text_num = g_seekWidgetByName(Panel_info,"Text_num")
	Text_num:setString(chapterdata[1].itemNum)
	local Image_bg_over = g_seekWidgetByName(Panel_info,"Image_bg_over")
	local Image_bg_get = g_seekWidgetByName(Panel_info,"Image_bg_get")
	local Image_mask = g_seekWidgetByName(Panel_info,"Image_mask")
	local Panel_effect_get = g_seekWidgetByName(Panel_info,"Panel_effect_get")
	if Panel_effect_get.effect then
		Panel_effect_get.effect:removeFromParent()
	end
	-- PushManager.addPush(Panel_item,PushManager.checkOpenFunctionGet,nil,data.isRewarded)
	if data.isRewarded == 0 then
		Image_mask:show()
		Image_bg_get:hide()
		Image_bg_over:show()
		if Panel_effect_get.effect then
			Panel_effect_get.effect:hide()
		end
		Text_open_des:setString(g_getStrById(1273))
		Text_open_des:setColor(cc.c3b(221,221,221))
	elseif data.isRewarded == 2 then
		Image_mask:hide()
		Image_bg_get:show()
		Image_bg_over:hide()
		Panel_effect_get.effect = g_playUIeffect(1098)
		Panel_effect_get.effect:setPosition(cc.p(Panel_effect_get:getContentSize().width/2-1,Panel_effect_get:getContentSize().height/2))
		Panel_effect_get:addChild(Panel_effect_get.effect)
		Panel_effect_get.effect:show()
		Text_open_des:setString(g_getStrById(1273))
		Text_open_des:setColor(cc.c3b(26,241,167))
	elseif data.isRewarded == 1 then
		Image_mask:hide()
		Image_bg_get:hide()
		Image_bg_over:show()
		if Panel_effect_get.effect then
			Panel_effect_get.effect:hide()
		end

	end

	if data.GradeNum <= g_player.lv then
		Image_bg_over:hide()
		Image_bg_get:show()
	end
	Panel_item.data = data
	Image_func_icon.data = data
	UIBase:addTouchEventListenerWithType(Image_func_icon,handler(self,self.touchItem))
end

function UIOpenSystem:touchItem(sender)
	local data = sender.data
	self.Text_sys_name:setString(data.s_Name)
	self.Text_function_des:setString(data.s_Describe)
	local path = "res/icon/UIOpenSystem/open_system_icon_"..data.Icon..".png"
	g_loadTextureByCode(self.Image_func_icon_tip,path,self)

	self.Button_noopen.data = data
	self.Button_get.data = data

	if data.GradeNum <= g_player.lv then
		self.Button_get:show()
		self.Button_noopen:hide()
	else
		self.Button_get:hide()
		self.Button_noopen:show()
	end
	self.Text_noopen:setString(string.format(g_getStrById(1083),data.GradeNum))
	self.Panel_tips:show()
end

function UIOpenSystem:initData(isneedSort)
	self.openDatas = {}
	g_player.funid = g_player.funid or 0
	for i,v in ipairs(g_tabSrc("TAB_OpenSystem")) do
		if g_isFinishByIndex(g_player.funid,v.id) then -- 已经领取了
			v.isRewarded = 0
		elseif v.GradeNum > g_player.lv then -- 不能领取
			v.isRewarded = 1
		else
			v.isRewarded = 2
		end
		table.insert(self.openDatas,v)
	end
	if not isneedSort then
		table.sort( self.openDatas,function (a,b)
			return a.isRewarded > b.isRewarded or a.isRewarded == b.isRewarded and a.GradeNum<b.GradeNum
		end)
	end

	-- dump(self.openDatas)
end

function UIOpenSystem:updateDatas()
	for i,v in ipairs(self.openDatas) do
		if g_isFinishByIndex(g_player.funid,v.id) then -- 已经领取了
			v.isRewarded = 0
		elseif v.GradeNum > g_player.lv then -- 不能领取
			v.isRewarded = 1
		else
			v.isRewarded = 2
		end
	end
end
function UIOpenSystem:closeUI()
	if self.Panel_tips:isVisible() then
		self.Panel_tips:hide()
	else
		self:close()
	end
end

function UIOpenSystem:getReward(sender)
	local reader = player_pb.MSG_PLAYER_OPEN_FUN_REQ()
	print("-0---------",sender.data.id)
	if sender.isRewarded == 0 then
		return
	end
	reader.configid = sender.data.id
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_OPEN_FUN_REQ,reader)
end

function UIOpenSystem:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLAYER_OPEN_FUN_RESP then
		if reader.returncode == 0 then
			-- self:initData(true)
			self:updateDatas()
			self:drawListView()
		end
	end
end

return UIOpenSystem