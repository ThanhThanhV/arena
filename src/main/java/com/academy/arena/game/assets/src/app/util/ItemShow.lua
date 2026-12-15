local ItemShow = class("ItemShow",UIBase)

function ItemShow:findchild(node)
    for i,v in ipairs(node:getChildren()) do
        if #v:getChildren() > 0 then
            self.nodes[v:getName()] = v
            self:findchild(v)
        else
            self.nodes[v:getName()] = v
        end
    end
end

function ItemShow:onInit()
 --    self.csbPath = "res/ccs/ItemShow.csb"
    -- self:createNode(nil,false)
    -- self.needRealease = false
    self._root = g_itemnodes_cp[self.__cname]:clone()
    self._root:setPosition(cc.p(0, 0))
    self:addChild(self._root)
    self.nodes = {}
    for i,v in ipairs(self._root:getChildren()) do
        if #v:getChildren() > 0 then
            self.nodes[v:getName()] = v
            self:findchild(v)
        else
            self.nodes[v:getName()] = v
        end
    end
    --print('--------ERROR--------ERROR--------ERROR--------ERROR--------ERROR--------ERROR--------ERROR--------')
    self:onInitArg(self._args)
end

function ItemShow:onInitArg(args)
    self._args = args or {}
    self.configid = self._args.configid
    self.netData = self._args.netData or {}
    self.needCallBack = self._args.needCallBack
    self.nogetway = self._args.nogetway
    self.tabdata = self._args.tabdata
    self.Image_bg  = g_seekWidgetByName(self._root,"Image_bg")
    self.Image_icon  = g_seekWidgetByName(self._root,"Image_icon")
    self.Image_selected  = g_seekWidgetByName(self._root,"Image_selected")
    self.Text_num  = g_seekWidgetByName(self._root,"Text_num")
    self.Image_race_type  = g_seekWidgetByName(self._root,"Image_race_type")
    self.Text_lv  = g_seekWidgetByName(self._root,"Text_lv")
    self.Image_use  = g_seekWidgetByName(self._root,"Image_use")
    self.Image_dead = g_seekWidgetByName(self._root,"Image_dead")
    self.Image_skin = g_seekWidgetByName(self._root,"Image_skin"):hide()
    self.Image_skindebris = g_seekWidgetByName(self._root,"Image_skindebris"):hide()
    self.Image_lock_0 = g_seekWidgetByName(self._root,"Image_lock_0"):hide()
    self.itemData = g_tab("TAB_Item",self.configid)    
    self.Image_floor = g_seekWidgetByName(self._root,"Image_floor"):hide()
    g_loadTextureByCode(self.nodes.Text_double,"res/icon/UIMain/double.png",self)

    self.raceImgs = {
        "common_33.png",
        "common_34.png",
        "common_35.png",
        "common_36.png",
        "common_37.png",
        "common_32.png",
        "common_382.png",
    }
    
    local itemData = g_tab("TAB_Item",self.configid)  
    if self.tabdata then
        itemData = self.tabdata.localData
    end
    if itemData ~= nil and itemData.ItemEffect ~= 0  then --TAB_Monster
        local eff_panel = g_seekWidgetByName(self._root,"eff_panel")
        eff_panel:removeAllChildren()
        local effect  = GameEffect.createEffect(self,4,18,nil,nil,false,false)
        effect:addTo(eff_panel)
        effect:setPosition(eff_panel:getContentSize().width/2,eff_panel:getContentSize().height/2 )
        if itemData.Quality == 4 then
            effect:setAnimation(0,"animation_2",true)
        elseif  itemData.Quality >= 5 then  
            effect:setAnimation(0,"animation_1",true) 
        elseif  itemData.Quality == 3 then  
            effect:setAnimation(0,"animation_3",true) 
        end
    end
    self:updateDraw()
    self:setSelect(false)
end
function ItemShow:Image_floorShow( ... )
    if g_tab("TAB_Item",self.configid,"ItemType") == 10002 then
        self.Image_floor:show()
    end
end
function ItemShow:Image_floorHide( ... )
    self.Image_floor:hide()
end

function ItemShow:onExit()
     local eff_panel = g_seekWidgetByName(self._root,"eff_panel")
    eff_panel:removeAllChildren()
end

function ItemShow:updateDraw()
    local localData = g_tab("TAB_Item",self.configid)
    local _type = 1
   
    if not localData then
        print("======configid没有",self.configid)
    end
   

  

    local baseInfo = nil
   
        baseInfo = localData
    if not baseInfo then
        print("创建Item无配置，configid:", self.configid)
    end
    -- dump(baseInfo)
    local Icon = baseInfo.Icon
    local Quality = baseInfo.Quality or 1
    self.Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
    if localData.ItemType == 11001 then
        local cardData  = CardCache.getCard(localData.TotemID)
        dump(self.netData.Quality)
        if cardData then
            if self.netData.Quality then
                self.Image_bg:loadTexture("quality_bg_" ..  self.netData.Quality  .. ".png",1)
            else
                local d = {}
                for i,v in ipairs(g_tabSrc("TAB_TotemGrade")) do
                    if v.Type == cardData.configid then
                        table.insert( d,v )
                    end
                end
                dump(d[cardData.grade].Quality)
                self.Image_bg:loadTexture("quality_bg_" .. d[cardData.grade].Quality .. ".png",1)
            end
        else
            self.Image_bg:loadTexture("quality_bg_" .. (3) .. ".png",1)    
        end
        -- self.Image_bg:hide()
        
    end
    self.Image_race_type:hide()
    self.Image_use:hide()
    
    if math.floor(localData.ItemType/1000) == 6 then
        self.Image_piece:show()
        self.Image_race_type:show()
        self.Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
        if localData.ItemType == 6001 then
            local newIcon = g_tab("TAB_Item",self.configid,"Icon")
            
            if newIcon then
                g_loadTextureByCode(self.Image_icon,"res/icon/HeroHead/herohead_"..newIcon..".png",self)
            else
                -- print("-----composeId------no",composeId)
            end
        else
            if localData.ItemType == 6009 then
                g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..localData.Icon..".png",self)
            else    
                local composeId = localData.u_ComposeID[1]
                local newIcon = g_tab("TAB_Item",composeId,"Icon")
                g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..newIcon..".png",self)
            end
            
        end
     elseif math.floor(localData.ItemType/1000) == 2  then
        if #localData.u_SkinID > 0 then
            local baseInfo = LocalData.getHeroBaseInfo(g_tab('TAB_Skin', localData.u_SkinID[1], 'HeroId'))
            g_loadTextureByCode(self.Image_icon,"res/icon/HeroHead/herohead_"..baseInfo.Icon..g_tab('TAB_Skin', localData.u_SkinID[1], 's_ModelId')..".png",self)
            self.Image_skin:show()
             if g_manager:find("UIBag")  then
                self.Image_use:show()
            end
        else
            g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..Icon..".png",self)
            self.Image_skindebris:show()
        end
    else
        g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..Icon..".png",self)
    end

    if localData.ItemType == 8010 and ActivityCache.getActAvailability(ActBase.ACTID1016, 1) then
        self.nodes.Image_limitup:show()
    end

    if math.floor(localData.ItemType/1000) == 3 and g_manager:find("UIBag")  then
        self.Image_use:show()
    elseif math.floor(localData.ItemType/1000) == 6 and g_manager:find("UIBag")  then
        self.Image_skindebris:show()
    elseif localData.ItemType == 4051 and g_manager:find("UIBag") then
         self.Image_use:show()
    end

    if self.netData.count and self.netData.count ~= 0 then
        self.Text_num:setString(g_getBigNumString(self.netData.count))
    else
        self.Text_num:setString("")
    end

    -- if self.netData.lv then
    --  self.Text_lv:setString(self.netData.lv)
    -- elseif self.netData.level then
    --     self.Text_lv:setString(self.netData.level)
    -- else
    --  self.Text_lv:setString("")
    -- end
end
function ItemShow:setLocked()
    self.Image_line:show()
end

function ItemShow:hidLocked()
    self.Image_line:hide()
end

function ItemShow:showDouble()
    if self.nodes.Text_double then
        self.nodes.Text_double:show()
    end
end

function ItemShow:getLocked()
    return self.Image_line:isVisible()
end

function ItemShow:setSelect(select)
    self.Image_selected:setVisible(select)
end

function ItemShow:getSelect()
    return self.Image_selected:isVisible()
end

function ItemShow:setGray()
    g_gray(self.Image_icon)
    g_gray(self.Image_bg)
    g_gray(self.Image_floor)
end

function ItemShow:hidBack()
    self.Image_bg:hide()
end

function ItemShow:resetTextCol()
    self.Text_lv:setColor(cc.c3b(255, 255, 255))
end

function ItemShow:hide_Image_lock( ... )
    self.Image_lock_0:hide()
end
function ItemShow:show_Image_lock( ... )
    self.Image_lock_0:show()
end

function ItemShow:hideUse()
    self.Image_use:hide()
end
function ItemShow:showUse()
    if self.itemData.ItemType == 3004 then
        self.Image_use:show()
        self.Image_skin:show()
        self.Image_skin:loadTexture('common_400.png',1)
    else
        self.Image_use:show()
    end
end
function ItemShow:showDead()
    -- self.Image_dead:show()
end

function ItemShow:setCount(cur, max)
    self.Text_num:setString(g_getBigNumString(cur).."/"..g_getBigNumString(max))
end

function ItemShow:setCountColor(hex)
    self.Text_num:setColor(g_convertColor(hex))
end

function ItemShow:hideCount()
    self.Text_num:hide()
end

return ItemShow