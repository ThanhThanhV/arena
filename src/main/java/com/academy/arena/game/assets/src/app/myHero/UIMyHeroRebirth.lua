local UIMyHeroRebirth = class("UIMyHeroRebirth",UIBase)

function UIMyHeroRebirth:onInit()
    self.csbPath = "res/ccs/UIMyHeroRebirth.csb"
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_2,"res/icon/UITitle/title_99.png",self)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.heroData
    self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
    self.Text_des = g_seekWidgetByName(self._root,"Text_des")
    self.Text_cost = g_seekWidgetByName(self._root,"Text_cost")
    self.Image_cost_icon = g_seekWidgetByName(self._root,"Image_cost_icon")
    self.Text_frequency = g_seekWidgetByName(self._root,"Text_frequency")
    self.Text_remain = g_seekWidgetByName(self._root,"Text_remain")
    self.Button_rebirth = g_seekWidgetByName(self._root,"Button_rebirth",handler(self,self.rebirth))
    self.Panel_shards = g_seekWidgetByName(self._root,"Panel_shards")
    self.costData = {}
    self:hide()
    local reader = hero_pb.MSG_HERO_RESET_PREVIEW_REQ()
    reader.heroid = self.data.id
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_RESET_PREVIEW_REQ,reader)
end

function UIMyHeroRebirth:drawUI(data)
    if data then
        for i,v in ipairs(data) do
            dump(v)
            local item = self.Panel_shards:clone()
            local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
            item:addChild(nitem)
            g_showItemTips(item,v)
            self.ListView_hero:pushBackCustomItem(item)
        end
    end
    self.hero = g_tab("TAB_Item",self.data.configid)
    g_createRichLabelByCopy(self.Text_des,string.format(g_getStrById(1614),g_tab("TAB_Color",self.hero.Quality,"s_Color"),self.hero.s_Name,g_getStrById(1623)))
    
    for i,v in ipairs(g_tabSrc('TAB_HeroReborn')) do
        if self.data.lv <=v.u_Level[2] and self.data.lv >= v.u_Level[1] then
            self.costData = v
            break
        end
    end
    g_loadTextureByCode(self.Image_cost_icon,"res/icon/Item/item_"..self.costData.u_Cost[1]..".png",self)
    self.Text_frequency:setString(self.costData.u_Cost[2])
    if self.maxcount == 0 then
        self.Text_remain:setString(0)
        self.Text_remain:hide()
    else
        -- self.Text_remain:setString((self.maxcount-self.count).."/"..self.maxcount)
        
        g_createRichLabelByCopy(self.Text_remain,string.format(g_getStrById(1616),(self.maxcount-self.count).."/"..self.maxcount))
        if self.count >= self.maxcount then
            g_createRichLabelByCopy(self.Text_remain,string.format(g_getStrById(1624),(self.maxcount-self.count).."/"..self.maxcount))
            g_gray(self.Button_rebirth)
        end
    end
end

function UIMyHeroRebirth:rebirth()
    if #self.costData.u_Cost == 0  then
        return 
    end
    if ItemCache.getItemCount(self.costData.u_Cost[1]) < self.costData.u_Cost[2] then
        -- g_showListTips()
        g_showItemNotEnough(self.costData.u_Cost[1])
        return 
    end
    local reader = hero_pb.MSG_HERO_RESET_REQ()
    reader.heroid = self.data.id
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_RESET_REQ,reader)
end

function UIMyHeroRebirth:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_HERO_RESET_PREVIEW_RESP then
        if reader.returncode == 0 then
            local datas = {}
            local hero = {}
            hero.configid = self.data.configid
            hero.star = self.data.star
            hero.count = 1
            hero.lv = 1
            table.insert( datas,hero )
            local itemid = {}
            local itemnum = {}
            for i,v in ipairs(reader.itemid) do
                table.insert( itemid,v )
            end
            for i,v in ipairs(reader.itemnum) do
                table.insert( itemnum,v )
            end
            for i,v in ipairs(itemid) do
                local data = {}
                data.configid = v
                data.count = itemnum[i]
                table.insert( datas, data)
            end



            self.count = reader.count
            self.maxcount = reader.maxcount
            self.costData = {}
            self:show()
            self:drawUI(datas)
        end
    elseif msgId == msg_pb.MSGID_HERO_RESET_RESP then
        printLog(reader)
        if reader.returncode == 0 then
            -- local x = 1
            local hero = {}
            for i,v in ipairs(HeroCache.heroInfo) do
                if v.id == reader.heroid then
                    hero = v
                    break
                end
            end
            -- local  = 1

            local award = {}
            table.insert( award,hero )
            for i,v in ipairs(reader.award) do
                local data = {}
                data.configid = v.configid
                data.count =  v.count
                table.insert( award,data )
            end
            if  #award == 0 then
                return
            end
             g_openDlgWithName("UIReward",nil,award)
            self:close()
        end
    end
end



return UIMyHeroRebirth