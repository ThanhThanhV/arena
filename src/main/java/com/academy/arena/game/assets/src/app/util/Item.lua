local Item = class("Item",UIBase)

function Item:onInit()
	self.csbPath = "res/ccs/Item.csb"
	self:createNode(nil,false)
    self.needRealease = false
	self.configid = self._args.configid
	self.netData = self._args.netData or {}
    self.needCallBack = self._args.needCallBack
    self.nogetway = self._args.nogetway
    self.tabdata = self._args.tabdata
    self.Image_lock_0 = g_seekWidgetByName(self._root,"Image_lock_0"):hide()
	self.Image_bg  = g_seekWidgetByName(self._root,"Image_bg")
	self.Image_icon  = g_seekWidgetByName(self._root,"Image_icon")
	self.Image_selected  = g_seekWidgetByName(self._root,"Image_selected")
	self.Text_num  = g_seekWidgetByName(self._root,"Text_num")
	self.Image_race_type  = g_seekWidgetByName(self._root,"Image_race_type")
	self.Text_lv  = g_seekWidgetByName(self._root,"Text_lv")
	self.Image_piece  = g_seekWidgetByName(self._root,"Image_piece")
	self.Panel_star  = g_seekWidgetByName(self._root,"Panel_star")
	self.Panel_star_high  = g_seekWidgetByName(self._root,"Panel_star_high")
	self.Image_use  = g_seekWidgetByName(self._root,"Image_use")
	self.Text_star_lv  = g_seekWidgetByName(self._root,"Text_star_lv")
	self.Panel_effect  = g_seekWidgetByName(self._root,"Panel_effect")
    self.Text_god_equip_quality  = g_seekWidgetByName(self._root,"Text_god_equip_quality")
    self.Image_line = g_seekWidgetByName(self._root,"Image_line"):hide()
    self.eff_panel = g_seekWidgetByName(self._root,"eff_panel")
    self.Image_dead = g_seekWidgetByName(self._root,"Image_dead")
    self.itemData = g_tab("TAB_Item",self.configid)    
    if self.needCallBack then
        -- UIBase:addTouchEventListenerWithType(self._root,handler(self,self.itemCallBack))   
    end

    -- print('configid没有', self.configid)
    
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
        local effect  = GameEffect.createEffect(self,4,18,nil,nil,false,false)
        effect:addTo(eff_panel)
        effect:setPosition(eff_panel:getContentSize().width/2,eff_panel:getContentSize().height/2 )
        if itemData.Quality == 4 then
            effect.effect:setAnimation(0,"animation_2",true)
        elseif  itemData.Quality >= 5 then  
            effect.effect:setAnimation(0,"animation_1",true) 
        end
    end
	self:updateDraw()
    self:setSelect(false)
end

function Item:itemCallBack()
    if self.itemData.ButtonType ~= 5 then
        local data = table.clone( self.itemData)
        data.configid = self.configid
        data.nogetway = self.nogetway
        g_openDlgWithName("UITipsItem",nil,data)
    end
end

function Item:updateDraw()
    -- print('g_tab("TAB_Item",self.configid) :', self.configid)
    local localData = g_tab("TAB_Item",self.configid)
    local _type = 1
    if not localData then
        localData = g_tab("TAB_Monster",self.configid)
        _type = 2
    end
    if not localData then
        print("======configid没有",self.configid)
    end
    if localData.ItemType == GameConst.IT_HERO_ITEM then
        localData = g_tab("TAB_Hero",localData.HeroID)
        _type = 2
    end

    if self.tabdata then
        localData = self.tabdata.localData
        _type = self.tabdata._type
    end

    local baseInfo = nil
    if _type == 2 then
        if self.itemData and self.itemData.ItemType == GameConst.IT_HERO_ITEM then
            baseInfo = LocalData.getHeroBaseInfo(self.itemData.HeroID,self.netData.star)
        else
            baseInfo = LocalData.getHeroBaseInfo(self.configid,self.netData.star)
        end
        if not baseInfo then
            baseInfo = localData
        end
    else
        baseInfo = localData
    end
    if not baseInfo then
        print("创建Item无配置，configid:", self.configid)
    end
    -- dump(baseInfo)
	local Icon = baseInfo.Icon
    local Quality = baseInfo.Quality or 1
    self.Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
    self.Image_piece:hide()
    self.Panel_star:hide()
    self.Image_race_type:hide()
    self.Image_use:hide()
    if _type == 2 then
        g_loadTextureByCode(self.Image_icon,"res/icon/HeroHead/herohead_"..Icon..".png",self)
        local star = self.netData.star or localData.InitialStar
        local advancelv = self.netData.star or 0
        star = star or 1
        -- g_setStar(self.Panel_star,star)
        self.Panel_star:show()
        self.Image_race_type:show()
        self.Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
        if ResonanceCache.isResonateHero(self.netData.id) then
            self.Text_lv:setColor(cc.c3b(30, 116, 202))
        else
            self.Text_lv:setColor(cc.c3b(255, 255, 255))
        end
    else
        if math.floor(localData.ItemType / 1000) == 7 then
            local InitialStar = g_tab("TAB_Rune",id,"InitialStar")
            if self.netData.id then
                local runeinfo = ItemCache.getItemInfo(self.netData.id)
                if localData.ButtonType == 4 then
                else
                    -- g_setStar(self.Panel_star,runeinfo.star or InitialStar)
                end
            else
                if localData.ButtonType == 4 then
                else
                    -- g_setStar(self.Panel_star,localData.star or InitialStar)    
                end
            end
            -- self.Panel_star:show()
	        g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..Icon..".png",self)
        elseif math.floor(localData.ItemType/1000) == 6 then
            self.Image_piece:show()
            self.Image_race_type:show()
            self.Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
            if localData.ItemType == 6001 then
                -- local composeId = localData.u_ComposeID[1]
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
        -- elseif math.floor(localData.ItemType/1000) == 6 then
        --     g_loadTextureByCode(self.Image_icon,"res/icon/HeroHead/herohead_"..newIcon..".png")
        else
            g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..Icon..".png",self)
            -- self.Image_icon:addChild(g_createClickIcon("res/icon/Item/item_"..Icon..".png",true,self._args))
        end

        if math.floor(localData.ItemType/1000) == 3 then
            self.Image_use:show()
        end
    end

    if self.netData.count then
        -- print(self.netData.count,g_getBigNumString(self.netData.count))
    	self.Text_num:setString(g_getBigNumString(self.netData.count))
   	else
   		self.Text_num:setString("")
    end

    if self.netData.lv then
    	self.Text_lv:setString(self.netData.lv)
    elseif self.netData.level then
        self.Text_lv:setString(self.netData.level)
   	else
   		self.Text_lv:setString("")
    end

    if self.netData.star then
        g_setStar(self.Panel_star,self.Panel_star_high,self.netData.star)
    else
        self.Text_star_lv:setString("")
        self.Panel_star_high:hide()
    end

    if self.netData.haveNum then
        self.Text_god_equip_quality:show()
        self.Text_god_equip_quality:setString(string.format(g_getStrById(1264),self.netData.haveNum,self.netData.needNum))
    else
        self.Text_god_equip_quality:hide()
    end
end

function Item:setLocked()
    self.Image_line:show()
end

function Item:hidLocked()
    self.Image_line:hide()
end

function Item:getLocked()
    return self.Image_line:isVisible()
end

function Item:setSelect(select)
	self.Image_selected:setVisible(select)
end

function Item:getSelect()
	return self.Image_selected:isVisible()
end

function Item:setGray()
    g_gray(self.Image_icon)
end

function Item:hidBack()
    self.Image_bg:hide()
end

function Item:resetTextCol()
    self.Text_lv:setColor(cc.c3b(255, 255, 255))
end

function Item:hide_Image_lock( ... )
    self.Image_lock_0:hide()
end
function Item:show_Image_lock( ... )
    self.Image_lock_0:show()
end

function Item:hideUse()
    self.Image_use:hide()
end

function Item:showDead()
    self.Image_dead:show()
end

return Item

