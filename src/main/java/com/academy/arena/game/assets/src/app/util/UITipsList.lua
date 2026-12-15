local UITipsList = class("UITipsList",UIBase)

function UITipsList:onInit()
    self.csbPath = "res/ccs/UITipsList.csb"
	self:createNode()
    self.panel_text = g_seekWidgetByName(self._root,"panel_text")
    self.Image_tips = g_seekWidgetByName(self._root,"Image_tips")
    self.Panel_tips = g_seekWidgetByName(self._root,"Panel_tips")
    self.waitlist   = {}  
    self.showlist   = {}  
    self.WAIT_MAX   = 3  --最多存10条提示消息
    self.SHOW_MAX   = 3   --最多显示3条
end

function UITipsList:addMsg(msg,color,_type,isHideBg)
    if msg == string.format( g_getStrById(1621),999 ) then
        msg = g_getStrById(161)
    end
    if msg == string.format( g_getStrById(1621),9999 ) then
        msg = g_getStrById(2253)
    end
    
    local now_color = color
    local now_type = _type or 1
    self.isHideBg = isHideBg
    if #self.waitlist == self.WAIT_MAX then
        table.remove(self.waitlist, 1)
    end
    table.insert(self.waitlist, {msg = msg , now_type = now_type ,now_color = now_color})
    if #self.showlist == self.SHOW_MAX then
        local Msg = self.showlist[1]
        table.remove(self.showlist, 1)
        Msg:stopAllActions()
        Msg:removeFromParent()
    end    
    self:createMsg()
end

function UITipsList:createMsg()
    if #self.waitlist > 0  then
        for i,v in ipairs(self.showlist) do
            self:addAction(v, 0.3, self.SHOW_MAX - 1 + #self.showlist - i, 1 + i * 0.4, 0.1)
        end
        local Msg = self.panel_text:clone()
        local Text_des = g_seekWidgetByName(Msg,"Text_des")
        if self.waitlist[1].now_type == 1 then
            Text_des:setString(self.waitlist[1].msg)
            if self.waitlist[1].now_color then
                Text_des:setColor(cc.c3b(self.waitlist[1].now_color))
            end
            
        else
            g_createRichLabelByCopy(Text_des,self.waitlist[1].msg,OUTLINE_FLAG)    
        end
        if self.isHideBg then
            self.Image_tips:hide()
        end
        table.remove(self.waitlist, 1)
        Msg:setPosition(cc.p(self.Panel_tips:getContentSize().width/2, 0))
        Msg:setTouchEnabled(false)
        self.Panel_tips:addChild(Msg)
        table.insert(self.showlist, Msg)
        self:addAction(Msg, 0.3, 1, 1 + #self.showlist * 0.4, 0.1)
    else
        self:close()
    end
end

function UITipsList:addAction(node, movetime, toindex, delaytime, fadetime)
    node:stopAllActions()
    node:setOpacity(255)
    node:setPosition(cc.p(self.Panel_tips:getContentSize().width/2, node:getContentSize().height * (toindex - 1)))
    local move = cc.MoveTo:create(movetime, cc.p(self.Panel_tips:getContentSize().width/2, node:getContentSize().height * toindex))
    local delay = cc.DelayTime:create(delaytime)
    local fade = cc.FadeOut:create(fadetime)
    local call = cc.CallFunc:create(function () 
        node:removeFromParent() 
        for i,v in ipairs(self.showlist) do
            if v == node then
                table.remove(self.showlist, i)
            end
        end
        self:createMsg() 
    end)
    local seq = cc.Sequence:create(move, delay, fade, call)
    node:runAction(seq)
end

return UITipsList