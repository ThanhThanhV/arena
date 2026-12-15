--[[
错误日志 追踪
]]
local UIErrorCode = class("UIErrorCode",UIBase)

local listSize = cc.size(display.width,display.height*0.8)
local listItemSize = cc.size(display.width, display.height*0.6)


function UIErrorCode:onInit()
	self.csbPath = "res/ccs/TouchLayer.csb"
	self:createNode()	
    self.des = self._args[1]
	self:initUI()
end

function UIErrorCode:stringToTimes( timeString )  
	-- 12/23/16 11:05:12
    local Y = string.sub(timeString , 7, 8)
    if Y == nil or Y == "" then
    	return 0 
    end
    Y = "20".. Y
    local M = string.sub(timeString , 1, 2)  
    if M == nil or M == "" then
    	return 0 
    end
    local D = string.sub(timeString , 4, 5)  
    if D == nil or D == "" then
    	return 0 
    end

    local H = string.sub(timeString , 10, 11)  
    if H == nil or H == "" then
    	return 0 
    end

    local M = string.sub(timeString , 13, 14)  
    if M == nil or M == "" then
    	return 0 
    end

    local S = string.sub(timeString , 16, 17)  
    if S == nil or S == "" then
    	return 0 
    end

    return os.time({year=Y, month=M, day=D, hour=H,min=M,sec=S})  
end 

function UIErrorCode:initUI()

	-- self.listView = ccui.ListView:create()
	-- self.listView:setDirection(ccui.ScrollViewDir.vertical)
 --    self.listView:setBounceEnabled(true)
 --    self.listView:setPosition(cc.p(0,0))
 --    self.listView:setContentSize(listSize)
    -- self._root:addChild(self.listView)

    local text = ccui.Text:create()
    text:setFontName(g_getdecode("res/font/kuhei.ttf"))
    text:setFontSize(22)
    text:setAnchorPoint(cc.p(0,0))
    local size_temp = cc.size(640,0)
    text:setContentSize(size_temp)
    text:setTextAreaSize(size_temp)
    text:ignoreContentAdaptWithSize(true)
    text:setString(self.des)
    text:setColor(cc.c3b(177,0,0))
    text:setPositionY(300)
    dump(text:getContentSize())
    self._root:addChild(text)

    UIBase:addTouchEventListenerWithType(self._root,handler(self,self.close))

    
end 

return UIErrorCode
