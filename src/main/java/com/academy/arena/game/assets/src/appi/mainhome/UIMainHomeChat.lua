local UIMainHomeChat = class("UIMainHomeChat",UIBase)

function UIMainHomeChat:onInit()
	self.csbPath = "res/ccs/UIMainHomeChat.csb"
	self:createNode()
	self:updateDraw()
	self:initChatBtnPos()
end

function UIMainHomeChat:updateDraw()
	self:addReddot(self.__cname, self.nodes.Button_chat, -10, -6, ChatCahe.reddotUnreadAllNum, 5)
end

function UIMainHomeChat:openChat()
	if g_manager:find("UIVideoShareTips") then
		-- return 
		g_closeDlgWithName("UIVideoShareTips")
	end
	if g_manager:find("UIGuildTask") then
		return 
	end
	g_openDlgWithName("UIChat", nil, nil, 99999)
end

function UIMainHomeChat:initChatBtnPos()
	self.Button_chat = g_seekWidgetByName(self._root,"Button_chat")
	g_player = g_player or {}
	g_player.id = g_player.id or 0
	local x = GameUserDefault.getInteger(g_player.id .."_chat_x")
	local y = GameUserDefault.getInteger(g_player.id .."_chat_y")
	local size = self.Button_chat:getContentSize()
	if x == 0 and y == 0 then
		x = size.height/2 + 100
		y = display.height/2
	else
		-- self.Button_chat:setPosition(cc.p(x,y))
	end
	self.Button_chat:setPosition(cc.p(x,y))
	if g_is_ios_check then
		self.Button_chat:hide()
	end
    self.Button_chat:addTouchEventListener(function(sender,_type)
    	if _type == TOUCH_EVENT_BEGAN then
    		AudioUtils.playButtonEffect()
    		sender.canTouch = true
    		sender.initTouchPos = sender:getTouchBeganPosition()
    		self.Button_chat.initPos = cc.p(self.Button_chat:getPosition())
    	elseif _type == TOUCH_EVENT_MOVED then
    		local touchPos = sender:getTouchMovePosition()
    		local movex = self.Button_chat.initPos.x + (touchPos.x - sender.initTouchPos.x)
    		local movey = self.Button_chat.initPos.y + (touchPos.y - sender.initTouchPos.y)

    		local pos = cc.p(movex,movey)
    		local x = math.max(pos.x,size.width/2)
    		x = math.min(x,display.width - size.width/2)

    		local y = math.max(pos.y,size.height/2 + 100)
    		y = math.min(y,display.height - size.height/2 - 100)

			if math.abs(touchPos.x - sender.initTouchPos.x) < 5 and  math.abs(touchPos.y - sender.initTouchPos.y) < 5 then
				return
			end
    		self.Button_chat:setPosition(x,y)
    		sender.canTouch = false
    		-- print("=========",x,y)
    	elseif _type == TOUCH_EVENT_ENDED then
    		if sender.canTouch then
    			self:openChat()
    		else
    			GameUserDefault.setInteger(g_player.id .."_chat_x",self.Button_chat:getPositionX())
				GameUserDefault.setInteger(g_player.id .."_chat_y",self.Button_chat:getPositionY())
    		end
    	elseif _type == TOUCH_EVENT_CANCELED then
    	end

    end)
end

function UIMainHomeChat:update()
	-- if g_manager:find("UIChat") then
	-- 	self:hide()
	-- else
	-- 	self:show()
	-- end
end

return UIMainHomeChat