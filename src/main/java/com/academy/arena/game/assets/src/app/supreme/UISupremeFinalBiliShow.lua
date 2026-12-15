local UISupremeFinalBiliShow = class("UISupremeFinalBiliShow",UIBase)

function UISupremeFinalBiliShow:onInit( ... )
    self.csbPath = "res/ccs/UISupremeFinalBiliShow.csb"
    self:createNode()
    self.Panel_bilibili = g_seekWidgetByName(self._root,"Panel_bilibili")
    self.Panel_bili_show = g_seekWidgetByName(self._root,"Panel_bili_show")
    self.time = g_tabSrc("TAB_BilibiliSpeed")
    self.color = g_tabSrc("TAB_BilibiliColor")
    self:bilibiliAction(TopCompetitionCache.final.bullet,1)    
end
function UISupremeFinalBiliShow:bilibiliAction(data,index)
    if not data or #data == 0 then
        return
    end
    local textData = data[index]    
    local actions = {}
    local node = self.Panel_bili_show:clone()
    local text = g_seekWidgetByName(node,"Text_bilibili")
    local Image_select = g_seekWidgetByName(node,"Image_select"):hide()
    -- self.color 
    text:setString(textData.context)
    if textData.playerid == g_player.id then
        Image_select:show()
        -- local wight = g_getWigthForFont(textData.context,20)
        -- dump(wight)
        node:setContentSize(text:getContentSize().width+10,30)
        Image_select:setContentSize(text:getContentSize().width+10,30)
    end    
    -- dump(textData)
    local color = self.color[math.random( 1,#self.color )].s_Color
    text:setColor(g_getColorOfRGB(color))
    self.Panel_bilibili:addChild(node)
    local posY = self.Panel_bilibili:getContentSize().height/100*math.random( 1,100 )
    local posX = self.Panel_bilibili:getContentSize().width
    node:setPosition(posX,posY)
    local moveTo = cc.MoveTo:create(tonumber(self.time[math.random( 1,math.random(1,#self.time) )].s_Speed) * 2, cc.p(0 - node:getContentSize().width, posY  ))
    actions[#actions+1] = cc.Spawn:create(moveTo)
    actions[#actions+1] = cc.RemoveSelf:create()
    actions[#actions+1]  = cc.CallFunc:create(function ()
        
	end)
    local seq = cc.Sequence:create(actions)
    node:runAction(seq)
    self:delayFunc(function()
        index = index + 1
        if index >#data then
            index = 1
        end    
        if #data ~= #TopCompetitionCache.final.bullet  then
            self:bilibiliAction(TopCompetitionCache.final.bullet,#TopCompetitionCache.final.bullet)
        else
            self:bilibiliAction(data,index)    
        end
        
    end,4)
end

function UISupremeFinalBiliShow:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_TOPCOMPETITION_SEND_BULLET_RESP then
        if reader.returncode == 0 then
            local data = {}
            data.playerid = reader.bullet.playerid
            data.context = g_decodeURI( reader.bullet.context)
            table.insert( TopCompetitionCache.final.bullet ,data )
            self:bilibiliAction(TopCompetitionCache.final.bullet,#TopCompetitionCache.final.bullet)
        end
    end
end            
return UISupremeFinalBiliShow