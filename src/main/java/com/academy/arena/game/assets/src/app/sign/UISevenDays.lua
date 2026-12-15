local UISevenDays = class("UISevenDays",UIBase)

function UISevenDays:onInit()
    self.csbPath = "res/ccs/UISevenDays.csb"
    self:createNode()
    self.data = g_tabSrc("TAB_SevenDays")
    self.desc = g_tabSrc("TAB_Attribute")
    self.itemData = g_tabSrc("TAB_Item")
    self.ttData = g_tabSrc("TAB_Technology")
    self.heroData = g_tabSrc("TAB_Tower")
    self.sevenDayData = {}
    g_manager:find("MapRoad"):lockUI()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sign))
    self.Text_Sure = g_seekWidgetByName(self._root,"Text_Sure")
    self.Text_Sure:setString(g_getStrById(130))
    self:upLoadData()
    self.zidan = nil

    self:setUI()
end

function UISevenDays:closeUI( ... )
    self:close()
    g_manager:find("MapRoad"):unlockUI()
end

function UISevenDays:upLoadData()
    self.day = GameUserDefault.getSignCache("sevenDay")
    self.currDay = 1
    self.week = 1
    if self.day and next(self.day)  then
        self.week = self.day.week
        if not self.week then
            self.week = 1
        end

        local date = os.date("%Y/%m/%d", os.time())
        if self.day.date == date then
            self.Button_Sure:setEnabled(false)
            self.Button_Sure:setBright(false)
            self.Text_Sure:setString(g_getStrById(150))
        end
        if self.day.date ~= date and self.day.day >=7 then
            self.week = self.day.week + 1
            self.currDay = 1
        else
            if self.day.date == date and self.day.day then
                self.currDay = self.day.day
            else
                self.currDay = self.day.day + 1    
            end    
        end
    
        
    end
    for i,v in ipairs(self.data) do
        if v.Weeks == self.week then
            table.insert( self.sevenDayData,v )
        end
    end
end

function UISevenDays:setUI()
    -- body
    local heroData = g_tabSrc("TAB_Tower")
    local day = 0
    if  self.day then
        day = self.day.day
        local date = os.date("%Y/%m/%d", os.time())
        if self.day.date ~= date and self.day.day >=7 then
            day = 0
        end
    end
    for i=1,6 do
        local item = g_seekWidgetByName(self._root,"Panel_day_"..i)
        item.data = self.sevenDayData[i]
        local Image_get = g_seekWidgetByName(item,"Image_get")
        local Panel_item = g_seekWidgetByName(item,"Panel_item")
        local Image_icon = g_seekWidgetByName(Panel_item,"Image_icon")
        local Text_num = g_seekWidgetByName(Panel_item,"Text_num")
        local Panel_warcraft_reward = g_seekWidgetByName(item,"Panel_warcraft_reward")
        local Image_warcraft = g_seekWidgetByName(Panel_warcraft_reward,"Image_warcraft")
        local Text_item_num = g_seekWidgetByName(Panel_warcraft_reward,"Text_item_num")
        local Text_warcraft_des = g_seekWidgetByName(Panel_warcraft_reward,"Text_warcraft_des")
        local Image_warskill_icon = g_seekWidgetByName(Panel_warcraft_reward,"Image_warskill_icon")
        local Image_skill_lv = g_seekWidgetByName(Panel_warcraft_reward,"Image_skill_lv")
        local Image_item_big = g_seekWidgetByName(item,"Image_item_big")
        local Text__item_big_num = g_seekWidgetByName(Image_item_big,"Text__item_big_num")
        local Image_now = g_seekWidgetByName(item,"Image_now")
        local Image_bg = g_seekWidgetByName(item,"Image_bg")
        Image_now:hide()
        Image_get:hide()
        Panel_item:hide()
        Panel_warcraft_reward:hide()
        Image_item_big:hide()
        if i == self.currDay then
            Image_now:show()
        end
        if day >=i then
            Image_get:show()
        end
        if #item.data.u_Reward  == 1 then
            dump(item.data.icon)
            Image_item_big:show()
            Text__item_big_num:hide()
            g_loadTextureByCode(Image_item_big,"res/icon/itemBig/item_big_".. item.data.icon ..".png",self)
        elseif item.data.u_Reward[2] == 0 then
            Image_item_big:show()
            g_loadTextureByCode(Image_item_big,"res/icon/itemBig/item_big_".. item.data.u_Reward[1] ..".png",self)
            Text__item_big_num:setString(item.data.u_Reward[3])
        elseif   item.data.u_Reward[2] == 1 then  
            Panel_item:show()
            local hero = UserDataCache.getHeroDataById(item.data.u_Reward[1])

            g_loadTextureByCode(Image_icon,"res/icon/Item/item_".. g_tab("TAB_Item",item.data.u_Reward[1],"Icon") ..".png",self)
            Text_num:setString(item.data.u_Reward[3])
            g_seekWidgetByName(item,"Image_icon_type"):hide()
            Image_bg:loadTexture("quality_bg_"..g_tab("TAB_Item",item.data.u_Reward[1],"Quality")..".png",1)
            -- 
        else
            Panel_warcraft_reward:show()
            Text_item_num:setString("x"..item.data.u_Reward[3])
            local lv = g_tab("TAB_Technology",item.data.u_Reward[1],"Level")
            local Type = g_tab("TAB_Item",item.data.u_Reward[1],"Type")
            local Icon = g_tab("TAB_Item",item.data.u_Reward[1],"Icon")
            local plusMinus = self.desc[g_tab("TAB_Technology",item.data.u_Reward[1],"u_Att")[1]].PlusMinus
            local str0 = ""
            if plusMinus == 0  then
                str0 = "+"
            else
                str0 = "-"    
            end

            Text_warcraft_des:setString(self.desc[g_tab("TAB_Technology",item.data.u_Reward[1],"u_Att")[1]].s_Desc..str0..g_tab("TAB_Technology",item.data.u_Reward[1],"u_Att")[2]/100 .."%")
            
            g_loadTextureByCode(Image_warskill_icon,"res/icon/Item/item_".. Icon ..".png",self)
            Image_skill_lv:loadTexture("type_".. Type.."_"..lv ..".png",1)
            Image_warcraft:loadTexture("common_"..(60 + tonumber(Type))..".png",1)
        end
    end

    local day7 = g_seekWidgetByName(self._root,"Panel_day_7")
    local day7Image_now = g_seekWidgetByName(day7,"Image_now")
    day7Image_now:hide()
    
    if self.currDay == 7 then
        day7Image_now:show()
        if not self.zidan then
            self.zidan =  g_createLizi("res/slizhi/star_flash.plist")
            self.zidan:setPosition(cc.p(day7:getContentSize().width/2,day7:getContentSize().height/2))
            self.zidan:addTo(day7)
        end
        
    end
    if day >= 7 then
        if self.zidan then
            self.zidan:removeFromParent()    
        end
    end
    -- for i,v in ipairs(self.sevenDayData) do
    --     local item = g_seekWidgetByName(self._root,"Panel_day_"..i)
    --     item.data = v
    --     local Image_get = g_seekWidgetByName(item,"Image_get")
    --     local Panel_item = g_seekWidgetByName(item,"Panel_item")
    --     local Panel_warcraft_reward = g_seekWidgetByName(item,"Panel_warcraft_reward")
    --     local Image_item_big = g_seekWidgetByName(item,"Image_item_big")
    --     Image_get:hide()
    --     Panel_item:hide()
    --     Panel_warcraft_reward:hdie()
    --     Image_item_big:hide()

       
    -- end
end

function UISevenDays:sign()
    -- body
    local d
    if not self.day then
        d = {day = 1,week = 1}
    else
        if self.day.day >=7 then
            self.day.day = 0
        end
        d = {day = self.day.day + 1,week = self.week }    
    end
    GameUserDefault.setDayCache("sevenDay",d)

    self:upLoadData()
    self:setUI()
    local  award = self.sevenDayData[d.day]
    if #award.u_Reward == 1 then
        g_openDlgWithName("UIReward",nil, g_getRandomDropReward(award.u_Reward[1]))
        UserDataCache.updateItemInfos(award.u_Reward[1]) 
    else
        g_openDlgWithName("UIReward",nil,{{configid = award.u_Reward[1],itemNum = award.u_Reward[3]}})
        UserDataCache.updateItemInfos({{configid = award.u_Reward[1],itemNum = award.u_Reward[3]}}) 
    end
    --恭喜获得界面
    self.Button_Sure:setEnabled(false)
    self.Button_Sure:setBright(false)
    self.Text_Sure:setString(g_getStrById(150))
    g_manager:find("UIMainHomeTitle"):setRedPoint()
    
end



return UISevenDays