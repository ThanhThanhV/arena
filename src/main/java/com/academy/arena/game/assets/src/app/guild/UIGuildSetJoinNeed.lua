local UIGuildSetJoinNeed = class("UIGuildSetJoinNeed",UIBase)

function UIGuildSetJoinNeed:onInit()
	self.csbPath = "res/ccs/UIGuildSetJoinNeed.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_29.png",self)
	self.tabNeedlv = {1,10,20,30,40,60}
	self.tabNeedPower = {0,50000,100000,200000,400000,800000,1500000,3000000}
	self.verify = GuildCache.myGuildData.verify
	self.levelIndex = 1
	self.powerIndex = 1
	for i,v in ipairs(self.tabNeedlv) do
		if GuildCache.myGuildData.needlv == v then
			self.levelIndex = i
		end
	end
	for i,v in ipairs(self.tabNeedPower) do
		if GuildCache.myGuildData.needpower == v then
			self.powerIndex = i
		end
	end
	self:initUI()
	self:initBtnTouch()
end

function UIGuildSetJoinNeed:initUI()

	g_seekWidgetByName(self._root,"Text_verify")
	g_seekWidgetByName(self._root,"Text_ask")
	g_seekWidgetByName(self._root,"Text_fight")
	g_seekWidgetByName(self._root,"Text_release")
	g_seekWidgetByName(self._root,"Text_sure")

	self.Text_need = g_seekWidgetByName(self._root,"Text_need")
	self.Text_lev = g_seekWidgetByName(self._root,"Text_lev")
	self.Text_fight_num = g_seekWidgetByName(self._root,"Text_fight_num")
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_sub_lv = g_seekWidgetByName(self._root,"Button_sub_lv")
	self.Button_add_lv = g_seekWidgetByName(self._root,"Button_add_lv")
	self.Button_sub_fight = g_seekWidgetByName(self._root,"Button_sub_fight")
	self.Button_add_fight = g_seekWidgetByName(self._root,"Button_add_fight")

	g_seekWidgetByName(self._root,"Button_need_apply1",handler(self,self.setNeedApply))
	g_seekWidgetByName(self._root,"Button_need_apply2",handler(self,self.setNeedApply))
	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sureChange))
	g_seekWidgetByName(self._root,"Button_release",handler(self,self.releaseChange))

	if self.levelIndex == #self.tabNeedlv then
		g_gray(self.Button_add_lv)
	end
	if self.levelIndex <= 1 then
		g_gray(self.Button_sub_lv)
	end
	if self.powerIndex == #self.tabNeedPower then
		g_gray(self.Button_add_fight)
	end
	if self.powerIndex <= 1 then
		g_gray(self.Button_sub_fight)
	end

	self.Text_lev:setString(GuildCache.myGuildData.needlv..g_getStrById(53))
	if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
		self.Text_lev:setString(g_getStrById(53)..GuildCache.myGuildData.needlv)
	end
	self.Text_fight_num:setString(GuildCache.myGuildData.needpower)
	self:drawShowApply()
end

-- 确认条件
function UIGuildSetJoinNeed:sureChange()
	local reader = faction_pb.MSG_FACTION_CONDITION_REQ()
	print(self.tabNeedlv[self.levelIndex], self.verify, self.tabNeedPower[self.powerIndex])
	reader.lv = self.tabNeedlv[self.levelIndex]
	reader.verify = self.verify
	reader.power = self.tabNeedPower[self.powerIndex]
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_CONDITION_REQ,reader)
end

function UIGuildSetJoinNeed:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_FACTION_CONDITION_RESP and reader.returncode == 0 then
		g_showTipsById(2028)
	end
end

-- 发布招募
function UIGuildSetJoinNeed:releaseChange()
	local apply = g_tab("TAB_GuildAuthority",GuildCache.myGuildData.authority,"Enlist")
	if apply == 0 then
		return g_showTipsById(493)
	end
	local str = "492$".. GuildCache.myGuildData.lv .. "$" ..  GuildCache.myGuildData.name .. "$" .. self.tabNeedlv[self.levelIndex] .. "$" .. self.tabNeedPower[self.powerIndex]
	local reader = chat_pb.MSG_CHAT_CHANNEL_REQ()
	reader.channel = 1
	reader.playerid = g_player.id
	reader.context = '' 
	reader.appplatform = 1
	-- reader.param = tableToStr({_type = 4, context = string.format(g_getStrById(492), GuildCache.myGuildData.lv, GuildCache.myGuildData.name, self.tabNeedlv[self.levelIndex], self.tabNeedPower[self.powerIndex])})
	reader.param = json.encode({_type = 4, context = str})
	NetWorkManager.sendMsg(msg_pb.MSGID_CHAT_CHANNEL_REQ,reader)
	g_showTipsById(495)
	self:close()
end

-- 验证状态
function UIGuildSetJoinNeed:setNeedApply()
	if self.verify == 0 then
		self.verify = 1
	else
		self.verify = 0
	end
	self:drawShowApply()
end

function UIGuildSetJoinNeed:drawShowApply()
	if self.verify == 0 then
		self.Text_need:setString(g_getStrById(429))
	else
		self.Text_need:setString(g_getStrById(430))
	end
end

-- 档位操作绑定
function UIGuildSetJoinNeed:initBtnTouch()
	self.Button_add_lv:addTouchEventListener(function(sender,_type)
    	if _type == TOUCH_EVENT_BEGAN then
    		sender.comLevel = true
    		self:addComLevel(1)
    	elseif _type == TOUCH_EVENT_MOVED then
    	elseif _type == TOUCH_EVENT_ENDED then
    		self:addLv()
    		sender.comLevel = false
    	elseif _type == TOUCH_EVENT_CANCELED then
    		sender.comLevel = false
    	end
    end)

	self.Button_sub_lv:addTouchEventListener(function(sender,_type)
    	if _type == TOUCH_EVENT_BEGAN then
    		sender.comLevel = true
    		self:subComLevel(1)
    	elseif _type == TOUCH_EVENT_MOVED then
    	elseif _type == TOUCH_EVENT_ENDED then
    		self:subLv()
    		sender.comLevel = false
    	elseif _type == TOUCH_EVENT_CANCELED then
    		sender.comLevel = false
    	end
    end)

    self.Button_add_fight:addTouchEventListener(function(sender,_type)
    	if _type == TOUCH_EVENT_BEGAN then
    		-- sender.comLevel = true
    		self:addComPower(1)
    	elseif _type == TOUCH_EVENT_MOVED then
    	elseif _type == TOUCH_EVENT_ENDED then
    		self:addPower()
    		-- sender.comLevel = false
    	elseif _type == TOUCH_EVENT_CANCELED then
    		-- sender.comLevel = false
    	end
    end)

	self.Button_sub_fight:addTouchEventListener(function(sender,_type)
    	if _type == TOUCH_EVENT_BEGAN then
    		-- sender.comLevel = true
    		self:subComPower(1)
    	elseif _type == TOUCH_EVENT_MOVED then
    	elseif _type == TOUCH_EVENT_ENDED then
    		self:subPower()
    		-- sender.comLevel = false
    	elseif _type == TOUCH_EVENT_CANCELED then
    		-- sender.comLevel = false
    	end
    end)
end

-- 等级档位
function UIGuildSetJoinNeed:addComLevel(time)
	local newT = time or 0.05
	local delay = cc.DelayTime:create(newT)
	local call = cc.CallFunc:create(function ()
		if self.Button_add_lv.comLevel then
			self:addLv()
			self:addComLevel()
		end
	end)
	local seq = cc.Sequence:create(delay,call)
	self.Button_add_lv:runAction(seq)
end

function UIGuildSetJoinNeed:addLv()
	if self.levelIndex == #self.tabNeedlv then
		return 
	end
	g_disGray(self.Button_add_lv)
	self.levelIndex = self.levelIndex + 1
	self.Text_lev:setString(self.tabNeedlv[self.levelIndex]..g_getStrById(53))
	if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
		self.Text_lev:setString(g_getStrById(53)..self.tabNeedlv[self.levelIndex])
	end
	if self.levelIndex == #self.tabNeedlv then
		return g_gray(self.Button_add_lv)
	end
	if self.levelIndex > 1 then
		g_disGray(self.Button_sub_lv)
	end
end

function UIGuildSetJoinNeed:subComLevel(time)
	local newT = time or 0.05
	local delay = cc.DelayTime:create(newT)
	local call = cc.CallFunc:create(function ()
		if self.Button_sub_lv.comLevel then
			self:subLv()
			self:subComLevel()
		end
	end)

	local seq = cc.Sequence:create(delay,call)
	self.Button_sub_lv:runAction(seq)
end

function UIGuildSetJoinNeed:subLv()
	if self.levelIndex <= 1 then
		return 
	end
	g_disGray(self.Button_sub_lv)
	self.levelIndex = self.levelIndex - 1
	self.Text_lev:setString(self.tabNeedlv[self.levelIndex]..g_getStrById(53))
	if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
		self.Text_lev:setString(g_getStrById(53)..self.tabNeedlv[self.levelIndex])
	end
	if self.levelIndex <= 1 then
		return g_gray(self.Button_sub_lv)
	end
	if self.levelIndex < #self.tabNeedlv then
		g_disGray(self.Button_add_lv)
	end
end

-- 战力档位
function UIGuildSetJoinNeed:addComPower(time)
	local newT = time or 0.05
	local delay = cc.DelayTime:create(newT)
	local call = cc.CallFunc:create(function ()
		if self.Button_add_fight.comLevel then
			self:addPower()
			self:addComPower()
		end
	end)
	local seq = cc.Sequence:create(delay,call)
	self.Button_add_fight:runAction(seq)
end

function UIGuildSetJoinNeed:addPower()
	if self.powerIndex == #self.tabNeedPower then
		return
	end
	g_disGray(self.Button_add_fight)
	self.powerIndex = self.powerIndex + 1
	self.Text_fight_num:setString(self.tabNeedPower[self.powerIndex])
	if self.powerIndex == #self.tabNeedPower then
		return g_gray(self.Button_add_fight)
	end
	if self.powerIndex > 1 then
		g_disGray(self.Button_sub_fight)
	end
end

function UIGuildSetJoinNeed:subComPower(time)
	local newT = time or 0.05
	local delay = cc.DelayTime:create(newT)
	local call = cc.CallFunc:create(function ()
		if self.Button_sub_fight.comLevel then
			self:subPower()
			self:subComPower()
		end
	end)

	local seq = cc.Sequence:create(delay,call)
	self.Button_sub_fight:runAction(seq)
end

function UIGuildSetJoinNeed:subPower()
	if self.powerIndex <= 1 then
		return
	end
	g_disGray(self.Button_sub_fight)
	self.powerIndex = self.powerIndex - 1
	self.Text_fight_num:setString(self.tabNeedPower[self.powerIndex])
	if self.powerIndex <= 1 then
		g_gray(self.Button_sub_fight)
	end
	if self.powerIndex < #self.tabNeedPower then
		g_disGray(self.Button_add_fight)
	end
end

return UIGuildSetJoinNeed