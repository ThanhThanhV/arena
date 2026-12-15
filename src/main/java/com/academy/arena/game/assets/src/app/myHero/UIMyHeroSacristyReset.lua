local UIMyHeroSacristyReset = class("UIMyHeroSacristyReset",UIBase)

function UIMyHeroSacristyReset:onInit()
    self.csbPath = "res/ccs/UIMyHeroSacristyReset.csb"
	self:createNode()
    self._race = self._args.race
    g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_97.png",self)
    self.data = {}
    for i,v in ipairs(SacristyCache.info) do
        if self._race == v.configid then
            self.data = v
        end
    end
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    
    self.Text_card_des = g_seekWidgetByName(self._root,"Text_card_des")
    self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
    self.Button_close = g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
    self.Button_confirm = g_seekWidgetByName(self._root,"Button_confirm",handler(self,self.confirm))
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.items = {}
    for i,v in ipairs(g_tabSrc("TAB_HallowsAdv")) do
        if v.Race == self._race then
            table.insert( self.items,v )
        end
    end
    local items = {}
    local index = self.data.advlv*5 + self.data.starlv
    for i,v in ipairs(g_tabSrc("TAB_HallowsAdv")) do
        if i<= index then
            for k,p in ipairs(v.u_Cost) do
                items[p[1]] = items[p[1]] or {}
                items[p[1]].count = items[p[1]].count or 0
                items[p[1]].count = items[p[1]].count + p[2]
            end
        end
        
        
    end
    for i,v in pairs(items) do
        local Panel_goods = self.Panel_goods:clone()
        local data = {}
        data.configid = i
        data.count = v.count
        local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
        g_showItemTips(Panel_goods,{configid = data.configid})
        Panel_goods:addChild(nitem)
        self.ListView_goods:pushBackCustomItem(Panel_goods)
    end
end

function UIMyHeroSacristyReset:confirm()
    local reader = hallow_pb.MSG_HALLOW_ADV_RESET_REQ()
	reader.configid = self._race
	NetWorkManager.sendMsg(msg_pb.MSGID_HALLOW_ADV_RESET_REQ,reader)
end

function UIMyHeroSacristyReset:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_HALLOW_ADV_RESET_RESP then
        if reader.returncode == 0 then
            self:close()
        end
    end
end

return UIMyHeroSacristyReset