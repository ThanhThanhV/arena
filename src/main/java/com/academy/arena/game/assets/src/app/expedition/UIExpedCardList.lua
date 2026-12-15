local UIExpedCardList = class("UIExpedCardList",UIBase)

function UIExpedCardList:onInit()
    self.csbPath = 'res/ccs/UIExpedCardList.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_165.png",self)
    for i,v in ipairs(g_tabSrc('TAB_Totem')) do
        local Panel_card = self.nodes.Panel_card:clone()
        local Text_name = g_seekWidgetByName(Panel_card, 'Text_name')
        Text_name:setString(v.s_Name)
        local Text_name_2 = g_seekWidgetByName(Panel_card, 'Text_name_2')
        Text_name_2:setString(v.s_Des)
        local Panel_card_item = g_seekWidgetByName(Panel_card, 'Panel_card_item')
        Panel_card_item:addChild(G_ItemAll:icon({configid = v.Icon}))
        self:addTouchEventListenerWithType(Panel_card_item, function()
            g_openDlgWithName("UITipsCard",nil,{data = {configid = v.id, grade = 3, lv = 1}})
        end)
        self.nodes.ListView_list_no_have:pushBackCustomItem(Panel_card)
    end
end

return UIExpedCardList