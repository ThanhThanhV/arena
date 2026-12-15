local UIHighCallCard = class('UIHighCallCard',UIBase)

function UIHighCallCard:onInit()
    self.csbPath = "res/ccs/UIHighCallCard.csb"
	self:createNode()
    self.Button_close = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_4.png",self)
    self.cards = {}
    for i=1,5 do
        local card = g_seekWidgetByName(self._root,"Panel_card_"..i,handler(self,self.selectCard))
        g_seekWidgetByName(card,"Image_select"):hide()
        g_loadTextureByCode(g_seekWidgetByName(card,"Image_cost_icon"),"res/icon/Item/item_"..g_tab("TAB_ProphetCards",1,"u_Demand")[1]..".png",self)
        local Text_cost_icon_num = g_seekWidgetByName(card,"Text_cost_icon_num"):setString(g_tab("TAB_ProphetCards",i,"u_Demand")[2])

        card.index = i
        card.data = g_tabSrc("TAB_ProphetCards",i)
        table.insert( self.cards,card )
    end
   
    g_loadTextureByCode(g_seekWidgetByName(self._root,"Image_money"),"res/icon/Item/item_".."8005"..".png",self)
    g_seekWidgetByName(self._root,"Text_cost_num"):setString(ItemCache.getItemCount(g_tab("TAB_ProphetCards",1,"u_Demand")[1]))

    g_seekWidgetByName(self._root,"Button_call",handler(self,self.callHero))
end

function UIHighCallCard:callHero()
    if not self.selectIndex then
        g_showTipsById(646)
        return 
    end

    local reader = prophet_pb.MSG_PROPHET_CARDS_REQ()
    reader.configid = self.selectIndex
    NetWorkManager.sendMsg(msg_pb.MSGID_PROPHET_CARDS_REQ,reader)
end

function UIHighCallCard:selectCard(sender)
    if self.selectIndex == sender.index then
        return 
    end
    self.selectIndex = sender.index
    self:updatePageBtns()
end

function UIHighCallCard:updatePageBtns( ... )
    for i,v in ipairs(self.cards) do
        if i == self.selectIndex then
            g_seekWidgetByName(v,"Image_select"):show()
        else
            g_seekWidgetByName(v,"Image_select"):hide()
        end
    end
end


function UIHighCallCard:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PROPHET_CARDS_RESP then
		if reader.returncode == 0 then
            local award = {}
            for i,v in ipairs(reader.award) do
                local data = {}
                data.configid = v.configid
                data.count = v.count
                data.award_type = v.award_type
                data.id = v.id
                table.insert( award,data )
            end
            g_openDlgWithName("UIReward",nil,award)
        end
	end	
end

return UIHighCallCard