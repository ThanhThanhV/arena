local ItemShards = class("ItemShards",UIBase)

function ItemShards:findchild(node)
    for i,v in ipairs(node:getChildren()) do
        if #v:getChildren() > 0 then
            self.nodes[v:getName()] = v
            self:findchild(v)
        else
            self.nodes[v:getName()] = v
        end
    end
end

function ItemShards:onInit()
 --    self.csbPath = "res/ccs/ItemShards.csb"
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
    self:onInitArg(self._args)
end

function ItemShards:onInitArg(args)
    self._args = args or {}
	self.configid = self._args.configid
	self.netData = self._args.netData or {}
    self.needCallBack = self._args.needCallBack
    self.nogetway = self._args.nogetway
    self.tabdata = self._args.tabdata
	self.Image_bg  = g_seekWidgetByName(self._root,"Image_bg")
	self.Image_icon  = g_seekWidgetByName(self._root,"Image_icon")
	self.Text_num  = g_seekWidgetByName(self._root,"Text_num")
	self.Image_race_type  = g_seekWidgetByName(self._root,"Image_race_type")
	self.Image_piece  = g_seekWidgetByName(self._root,"Image_piece")
	self.Panel_star  = g_seekWidgetByName(self._root,"Panel_star")
	self.Panel_star_high  = g_seekWidgetByName(self._root,"Panel_star_high")
	self.Text_star_lv  = g_seekWidgetByName(self._root,"Text_star_lv")
    self.eff_panel = g_seekWidgetByName(self._root,"eff_panel")
    self.Image_selected = g_seekWidgetByName(self._root,"Image_selected"):hide()
    self.itemData = g_tab("TAB_Item",self.configid)    
    
    if not self.netData.star then
        -- self.netData.star = self.itemData.Star
    end
    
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
        end
    end
	self:updateDraw()
    -- self:setSelect(false)
end

function ItemShards:onExit()
    local eff_panel = g_seekWidgetByName(self._root,"eff_panel")
        eff_panel:removeAllChildren()
end

function ItemShards:updateDraw()
    -- print('g_tab("TAB_Item",self.configid) :', self.configid)
    local localData = g_tab("TAB_Item",self.configid)
   

    local baseInfo = nil
   
        baseInfo = localData
    if not baseInfo then
        print("创建Item无配置，configid:", self.configid)
    end
    -- dump(baseInfo)
	local Icon = baseInfo.Icon
    local Quality = baseInfo.Quality or 1
    self.Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
  
    
        
            self.Image_piece:show()
            self.Image_race_type:show()
            -- if localData.HeroRace == 0 then
            --     self.Image_race_type:loadTexture(self.raceImgs[6],1)
            -- else
            --     self.Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
            -- end
            if localData.HeroRace == 0 then
                g_loadTextureByCode(self.Image_race_type, 'res/icon/Race/race_6.png', self)
            elseif localData.HeroRace < 6 then
                g_loadTextureByCode(self.Image_race_type, 'res/icon/Race/race_'..localData.HeroRace..'.png', self)
            elseif localData.HeroRace == 7 then
                g_loadTextureByCode(self.Image_race_type, 'res/icon/Race/race_27.png', self)
            else
                g_loadTextureByCode(self.Image_race_type, 'res/icon/Race/race_25.png', self)
            end
            if localData.ItemType == 6001 then
                local newIcon = g_tab("TAB_Item",self.configid,"Icon")
                
                if newIcon then
                    g_loadTextureByCode(self.Image_icon,"res/icon/HeroHead/herohead_"..newIcon..".png",self)
                else

                end
            else
                if localData.ItemType == 6009 then
                    -- self.nodes.Image_race_type:hide()
                    g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..localData.Icon..".png",self)
                else    
                    local composeId = localData.u_ComposeID[1]
                    local newIcon = g_tab("TAB_Item",composeId,"Icon")
                    g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..newIcon..".png",self)
                end
                
            end
        
      

    if self.netData.count then
        -- print(self.netData.count,g_getBigNumString(self.netData.count))
    	self.Text_num:setString(g_getBigNumString(self.netData.count))
   	else
   		self.Text_num:setString("")
    end

    

    if self.itemData.Star then
        g_setStar(self.Panel_star,self.Panel_star_high,self.itemData.Star)
    else
        self.Text_star_lv:setString("")
        self.Panel_star_high:hide()
    end

  
end
function ItemShards:setLocked()
    self.Image_line:show()
end

function ItemShards:hidLocked()
    self.Image_line:hide()
end

function ItemShards:getLocked()
    return self.Image_line:isVisible()
end

function ItemShards:setSelect(select)
	self.Image_selected:setVisible(select)
end

function ItemShards:getSelect()
	return self.Image_selected:isVisible()
end

function ItemShards:setGray()
    g_gray(self.Image_icon)
    g_gray(self.Image_bg)
    -- g_gray(self.Image_floor)
end

function ItemShards:hidBack()
    self.Image_bg:hide()
end

function ItemShards:resetTextCol()
    self.Text_lv:setColor(cc.c3b(255, 255, 255))
end

function ItemShards:hide_Image_lock( ... )
    self.Image_lock_0:hide()
end
function ItemShards:show_Image_lock( ... )
    self.Image_lock_0:show()
end

function ItemShards:hideUse()
    -- self.Image_use:hide()
end

function ItemShards:showDead()
    -- self.Image_dead:show()
end
return ItemShards