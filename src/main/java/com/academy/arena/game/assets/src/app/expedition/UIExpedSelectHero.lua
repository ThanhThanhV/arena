local UIExpedSelectHero = class("UIExpedSelectHero",UIBase)

function UIExpedSelectHero:onInit()
    self.csbPath = 'res/ccs/UIExpedSelectHero.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_169.png",self)
    local reader = expedition_pb.MSG_EXPEDITION_ASSISTANCE_REQ()
    print('-self._args.blockid-', self._args.blockid)
    reader.blockid = self._args.blockid
    NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_ASSISTANCE_REQ, reader)
end

function UIExpedSelectHero:showAssistanceList()
    local raceImgs = {
        "common_33.png",
        "common_34.png",
        "common_35.png",
        "common_36.png",
        "common_37.png",
        "common_32.png",
        "common_382.png",
    }
    for i,v in ipairs(ExpeditionCache.assistance) do
        local Panel_hero = self.nodes.Panel_hero:clone()
         local Text_num = g_seekWidgetByName(Panel_hero, 'Text_num')
        Text_num:setString(v.hero.fight)
        local Panel_item = g_seekWidgetByName(Panel_hero, 'Panel_item')
        Panel_item:addChild(G_ItemAll:icon({configid = v.hero.configid, netData = v.hero}))
        self:addTouchEventListenerWithType(Panel_item, function()
            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = v.hero,item = v.item})
        end)
        local Image_camp = g_seekWidgetByName(Panel_hero, 'Image_camp')
        Image_camp:loadTexture(raceImgs[g_tab("TAB_Hero", v.hero.configid, 'HeroRace')],1)
        local Text_name = g_seekWidgetByName(Panel_hero, 'Text_name')
        Text_name:setString(g_tab("TAB_Hero", v.hero.configid, 's_Name'))
        local Button_choose = g_seekWidgetByName(Panel_hero, 'Button_choose')
        self:addTouchEventListenerWithType(Button_choose, function()
            local reader = expedition_pb.MSG_EXPEDITION_SELECT_REQ()
            reader.blockid = self._args.blockid
            reader.select = i
            NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_SELECT_REQ, reader)
            g_showTipsById(3198)
            self:close()
        end)
        self.nodes.ListView_reward:pushBackCustomItem(Panel_hero)
    end
end

function UIExpedSelectHero:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_EXPEDITION_ASSISTANCE_RESP and reader.returncode == 0 then
        self:showAssistanceList()
    end
end

return UIExpedSelectHero