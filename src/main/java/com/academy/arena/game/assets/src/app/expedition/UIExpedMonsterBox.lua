local UIExpedMonsterBox = class("UIExpedMonsterBox",UIBase)

function UIExpedMonsterBox:onInit()
    self.csbPath = 'res/ccs/UIExpedMonsterBox.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:hide()
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_170.png",self)
    NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_BUFFER_LIST_REQ)
end

function UIExpedMonsterBox:createBuffList()
    if #ExpeditionCache.buff > 0 then
        self.nodes.Image_1:hide()
        table.sort(ExpeditionCache.buff, function(a, b)
            if g_tab('TAB_ExpeditionBuff', a, 'Order') ~= g_tab('TAB_ExpeditionBuff', b, 'Order') then
                return g_tab('TAB_ExpeditionBuff', a, 'Order') < g_tab('TAB_ExpeditionBuff', b, 'Order')
            end
        end)
        local raceImgs = {
           "common_33.png",
        "common_34.png",
        "common_35.png",
        "common_36.png",
        "common_37.png",
        "common_32.png",
        "common_382.png",
        }
        for i,v in ipairs(ExpeditionCache.buff) do
            local Panel_box = self.nodes.Panel_box:clone()
            local Text_name = g_seekWidgetByName(Panel_box, 'Text_name')
            Text_name:setColor(g_getColor(g_tab('TAB_ExpeditionBuff', v, 'Quality') + 1))
            Text_name:setString(g_tab('TAB_ExpeditionBuff', v, 's_Name'))
            local Text_name_0 = g_seekWidgetByName(Panel_box, 'Text_name_0')
            Text_name_0:setString(g_tab('TAB_ExpeditionBuff', v, 's_Describe'))
            local Image_item = g_seekWidgetByName(Panel_box, 'Image_item')
            g_loadTextureByCode(Image_item, "res/icon/UIExped/exped_icon_"..g_tab('TAB_ExpeditionBuff', v, 'Icon')..".png",self)
            local Image_camp = g_seekWidgetByName(Panel_box, 'Image_camp')
            local TypeIcon = g_tab("TAB_ExpeditionBuff", v, 'TypeIcon')
            if TypeIcon > 10 then
                Image_camp:loadTexture('common_'..TypeIcon..'.png', 1)
            else
                g_loadTextureByCode(Image_camp, 'res/icon/Race/race_'..TypeIcon..'.png', self)
            end
            local Image_item_bg = g_seekWidgetByName(Panel_box, 'Image_item_bg')
            Image_item_bg:loadTexture("quality_bg_" .. g_tab('TAB_ExpeditionBuff', v, 'Quality') .. ".png",1)
            self.nodes.ListView_commodity:pushBackCustomItem(Panel_box)
        end
    end
end

function UIExpedMonsterBox:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_EXPEDITION_BUFFER_LIST_RESP and reader.returncode == 0 then
        self:createBuffList()
        self:show()
    end
end

return UIExpedMonsterBox