local UIMyHeroGift = class("UIMyHeroGift",UIBase)

function UIMyHeroGift:onInit()
    self.csbPath = "res/ccs/UIMyHeroGift.csb"
    self:createNode()
    self.hero = self._args.hero
    -- dump(self.hero)
    g_loadTextureByCode(self.nodes.Image_5,"res/icon/UITitle/title_10.png",self)
    self.heroData = g_tab("TAB_Hero",self.hero.configid)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
    self.Image_skill = g_seekWidgetByName(self._root,"Image_skill")
    self.Text_describe = g_seekWidgetByName(self._root,"Text_describe")
    self.Text_skill_name_select = g_seekWidgetByName(self._root,"Text_skill_name_select")

    self.Button_learn = g_seekWidgetByName(self._root,"Button_learn",handler(self,self.learn))
    self.Image_type_skill = g_seekWidgetByName(self._root,"Image_type_skill"):hide()
    self.Text_learn = g_seekWidgetByName(self._root,"Text_learn")
    self.Text_cost = g_seekWidgetByName(self._root,"Text_cost")
    self.ListView_item = g_seekWidgetByName(self._root,"ListView_item")
    self.Panel_shards = g_seekWidgetByName(self._root,"Panel_shards")
    self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")
    self.data = {}
    -- local data = {}
    for i,v in ipairs(g_tabSrc("TAB_LearnSkill")) do
        local skillData = g_tab("TAB_Skill",v.SkillId)
        -- dump(v.SkillId)
        -- dump(skillData)
        if ItemCache.getItemCount(v.u_NeedItem[1][1]) >= v.u_NeedItem[1][2] then
            v.sort = 10
        elseif  table.indexOf(skillData.u_Rarity[3],self.heroData.HeroType  ) then
            v.sort = 5
        else
            v.sort = 1    
        end
        if v.Lv == 1 then
            table.insert( self.data,v )
        end
    end
    table.sort( self.data,function(a,b)
        return a.sort>b.sort
    end )
    self.currData = self.data[1]
    self:drawCurrSkill()
    self:drawUI()
    self:itemList()
end

function UIMyHeroGift:drawCurrSkill()
    local skillData = g_tab("TAB_Skill",self.currData.SkillId)
    self.Text_skill_name_select:setString(skillData.s_Name)
    self.Text_describe:setString(skillData.s_Describe)
    g_loadTextureByCode(self.Image_skill,"res/icon/Skill/skill_"..skillData.Icon..".png",self)
end

function UIMyHeroGift:drawUI()
	g_createListViewItem(self, self.ListView_1, 4, self.data, self.Panel_skill, handler(self,self.updateTran), #self.data,nil,nil,nil,nil)
end

function UIMyHeroGift:updateTran(item)
    local data = item.data
    local skillData = g_tab("TAB_Skill",data.SkillId)
    local Image_skill = g_seekWidgetByName(item,"Image_skill")
    local Text_item_name = g_seekWidgetByName(item,"Text_item_name")
    local Image_3 = g_seekWidgetByName(item,"Image_special_lv")
    g_loadTextureByCode(Image_skill,"res/icon/Skill/skill_"..skillData.Icon..".png",self)
    Text_item_name:setString(skillData.s_Name)
    if data.sort == 1 then
        Image_3:hide()
    elseif data.sort == 5 then
        Image_3:loadTexture("common_135.png",1)
    elseif data.sort == 10 then 
        Image_3:loadTexture("common_184.png",1)
    end
    UIBase:addTouchEventListenerWithType(item,handler(self,self.touchItem))
end

function UIMyHeroGift:touchItem(sender)
    self.currData = sender.data
    self:drawCurrSkill()
    self:itemList()
end

function UIMyHeroGift:itemList()
    self.ListView_item:removeAllChildren()
    dump(self.currData.u_NeedItem[1])
    -- for i,v in ipairs(self.currData.u_NeedItem[1]) do
        local item = self.Panel_shards:clone()
        local nitem = G_ItemAll:icon({configid = self.currData.u_NeedItem[1][1],netData = self.currData.u_NeedItem[1]})
        local count = g_seekWidgetByName(nitem,"Text_num")
        count:setString(g_getBigNumString(ItemCache.getItemCount(self.currData.u_NeedItem[1][1])).."/"..self.currData.u_NeedItem[1][2])
        local Panel_item = g_seekWidgetByName(item,"Panel_item")
        Panel_item:addChild(nitem)
        g_showItemTips(Panel_item,{configid = self.currData.u_NeedItem[1][1]})
        local name = g_seekWidgetByName(item,"Text_item_name"):setString(g_tab("TAB_Item",self.currData.u_NeedItem[1][1],"s_Name"))

        self.ListView_item:pushBackCustomItem(item)
    -- end
end

function UIMyHeroGift:learn()
   
    -- for i,v in ipairs(self.currData.u_NeedItem[1]) do
        -- print(ItemCache.getItemCount(self.currData.u_NeedItem[1][1]),self.currData.u_NeedItem[1][2])
        -- if ItemCache.getItemCount(self.currData.u_NeedItem[1][1]) < self.currData.u_NeedItem[1][2] then
        --         g_showItemNotEnough(self.currData.u_NeedItem[1][1])
        --     return 
        -- end
    -- end
    for i,v in ipairs(self.currData.u_NeedItem) do
        print(v[1])
        print(ItemCache.getItemCount(v[1]),v[2])
        if ItemCache.getItemCount(v[1]) < v[2] then
                g_showItemNotEnough(v[1])
            return 
        end
    end
    local reader = hero_pb.MSG_HERO_LEARN_SKILL_REQ()
    reader.heroid = self.hero.id
    reader.index = self._args.index
    reader.itemid = ItemCache.getItemInfoByConfigid(self.currData.u_NeedItem[1][1]).id
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_LEARN_SKILL_REQ,reader)
end


function UIMyHeroGift:onMessage(msgId,reader )
    if msgId == msg_pb.MSGID_HERO_LEARN_SKILL_RESP then
        if reader.returncode == 0 then
            g_openDlgWithName("UISkillActivate",nil,{skillInfo =g_tab("TAB_Skill",self.currData.SkillId) })
            self:close()
        end
   
    end
end

return UIMyHeroGift