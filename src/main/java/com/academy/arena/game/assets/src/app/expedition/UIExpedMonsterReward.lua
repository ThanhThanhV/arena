local UIExpedMonsterReward = class("UIExpedMonsterReward",UIBase)

function UIExpedMonsterReward:onInit()
    self.csbPath = 'res/ccs/UIExpedMonsterReward.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_170.png",self)
    self.block = self._args.block
    local monsterid = g_tab('TAB_ExpeditionEvent', self.block.type, 'u_Param')[1]
    local u_BuffId = g_tab('TAB_ExpeditionMonster', monsterid, 'u_BuffId')
    local raceImgs = {
        "common_33.png",
        "common_34.png",
        "common_35.png",
        "common_36.png",
        "common_37.png",
        "common_32.png",
        "common_382.png",
    }
    dump(self._args.blockdata)
    table.sort(u_BuffId, function(a, b)
        if g_tab('TAB_ExpeditionBuff', a, 'Order') ~= g_tab('TAB_ExpeditionBuff', b, 'Order') then
            return g_tab('TAB_ExpeditionBuff', a, 'Order') < g_tab('TAB_ExpeditionBuff', b, 'Order')
        end
    end)
    for i,v in ipairs(u_BuffId) do
        for j,k in ipairs(self._args.blockdata.item) do
            if k.dynamicid == v then
                local Panel_box = self.nodes.Panel_box:clone()
                local Image_item = g_seekWidgetByName(Panel_box, 'Image_item')
                g_loadTextureByCode(Image_item, 'res/icon/UIExped/exped_icon_'..g_tab("TAB_ExpeditionBuff", v, 'Icon')..'.png', self)
                local Image_camp = g_seekWidgetByName(Panel_box, 'Image_camp')
                local TypeIcon = g_tab("TAB_ExpeditionBuff", v, 'TypeIcon')
                if TypeIcon > 10 then
                    Image_camp:loadTexture('common_'..TypeIcon..'.png', 1)
                else
                    g_loadTextureByCode(Image_camp, 'res/icon/Race/race_'..TypeIcon..'.png', self)
                end
                local Image_item_bg = g_seekWidgetByName(Panel_box, 'Image_item_bg')
                Image_item_bg:loadTexture("quality_bg_" .. g_tab('TAB_ExpeditionBuff', v, 'Quality') .. ".png",1)
                local Text_name = g_seekWidgetByName(Panel_box, 'Text_name')
                Text_name:setColor(g_getColor(g_tab('TAB_ExpeditionBuff', v, 'Quality') + 1))
                Text_name:setString(g_tab("TAB_ExpeditionBuff", v, 's_Name'))
                local Text_name_0 = g_seekWidgetByName(Panel_box, 'Text_name_0')
                Text_name_0:setString(g_tab("TAB_ExpeditionBuff", v, 's_Describe'))
                local Button_choose = g_seekWidgetByName(Panel_box, 'Button_choose')
                self:addTouchEventListenerWithType(Button_choose, function()
                    local reader = expedition_pb.MSG_EXPEDITION_PICK_REQ()
                    reader.blockid = self.block.blockid
                    reader.select = j
                    print('self.block.blockid', self.block.blockid, '-j-', j)
                    NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_PICK_REQ, reader)
                    g_showTipsById(3185)
                    self:close()
                end)
                self.nodes.ListView_commodity:pushBackCustomItem(Panel_box)
                break
            end
        end
    end
end

return UIExpedMonsterReward