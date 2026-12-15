local ItemHero = class("ItemHero",UIBase)

function ItemHero:findchild(node)
    for i,v in ipairs(node:getChildren()) do
        if #v:getChildren() > 0 then
            self.nodes[v:getName()] = v
            self:findchild(v)
        else
            self.nodes[v:getName()] = v
        end
    end
end

function ItemHero:onInit()
 --    self.csbPath = "res/ccs/ItemHero.csb"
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

function ItemHero:onInitArg(args)
    self._args = args or {}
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
	self.Panel_star  = g_seekWidgetByName(self._root,"Panel_star")
	self.Panel_star_high  = g_seekWidgetByName(self._root,"Panel_star_high")
    self.Image_line = g_seekWidgetByName(self._root,"Image_line"):hide()
    self.eff_panel = g_seekWidgetByName(self._root,"eff_panel")
    self.Image_dead = g_seekWidgetByName(self._root,"Image_dead")
    self.Image_help = g_seekWidgetByName(self._root,"Image_help")
    self.Text_star_lv = g_seekWidgetByName(self._root,"Text_star_lv")
    self.Text_god_equip_quality = g_seekWidgetByName(self._root,"Text_god_equip_quality")
    self.Panel_effect_quality_box = g_seekWidgetByName(self._root,"Panel_effect_quality_box")
    self.Panel_effect_quality = g_seekWidgetByName(self._root,"Panel_effect_quality")
    self.Text_num = g_seekWidgetByName(self._root,"Text_num"):hide()
    self.itemData = g_tab("TAB_Item",self.configid) 
    local itemData = g_tab("TAB_Item",self.configid)  
    if self._args.monster then
        self.itemData = g_tab("TAB_Item",self.configid) 
        itemData = g_tab("TAB_Item",self.configid)
    end
    if self.tabdata and next(self.tabdata) then
        itemData = self.tabdata.localData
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
    -- dump(self.netData)
    if next(self.netData) and  self.netData.count and self.netData.count >= 1 then
        self.Text_num:show()
        self.Text_num:setString(self.netData.count)
    end
    -- if not self.netData or not self.netData.star then
    --     self.netData.star = self.itemData.Star
    -- end
    self:updateDraw()
    self:setSelect(false)

    if self.netData.haveNum then
        self.Text_god_equip_quality:show()
        self.Text_god_equip_quality:setString(string.format(g_getStrById(1264),self.netData.haveNum,self.netData.needNum))
    else
        self.Text_god_equip_quality:hide()
    end
end

function ItemHero:drawEffect()
    self.Panel_effect_quality_box:removeAllChildren()
    local effec1 = GameEffect:create(self,4,100)
    effec1:setAnimation(0,"animation_1",true)
    effec1:setPosition(self.Panel_effect_quality_box:getContentSize().width/2,self.Panel_effect_quality_box:getContentSize().height/2)
    effec1:addTo(self.Panel_effect_quality_box)

    self.Panel_effect_quality:removeAllChildren()
    local effec2 = GameEffect:create(self,4,100)
    effec2:setAnimation(0,"animation_2",true)
    effec2:setPosition(self.Panel_effect_quality:getContentSize().width/2,self.Panel_effect_quality:getContentSize().height/2)
    effec2:addTo(self.Panel_effect_quality)

end

function ItemHero:onExit()
    self.Panel_effect_quality_box:removeAllChildren()
    self.Panel_effect_quality:removeAllChildren()
end

function ItemHero:updateDraw()
    local localData = g_tab("TAB_Item",self.configid) 
    local _type = 1
    if not localData or self._args.monster then
        localData = g_tab("TAB_Monster",self.configid)
        if not localData then
            localData = g_tab("TAB_MonsterEX",self.configid)
        end    
        if self.netData and self.netData.skinid and self.netData.skinid > 0 then
        elseif self.netData and localData and localData.SkinId and localData.SkinId > 0 then
            self.netData.skinid = localData.SkinId
        end
        _type = 2
    end
    if not localData then
        print("======configid没有",self.configid)
    end
    if localData.ItemType == GameConst.IT_HERO_ITEM then
        localData = g_tab("TAB_Hero",localData.HeroID)
        _type = 2
    end

    if self.tabdata and next(self.tabdata) then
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
	local Icon = baseInfo.Icon
    local Quality = baseInfo.Quality or 1
    self.Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
    if _type == 2 then
        if self.netData and self.netData.skinid and self.netData.skinid > 0 then
            g_loadTextureByCode(self.Image_icon,"res/icon/HeroHead/herohead_"..Icon..g_tab('TAB_Skin', self.netData.skinid, 's_ModelId')..".png",self)
        else
            g_loadTextureByCode(self.Image_icon,"res/icon/HeroHead/herohead_"..Icon..".png",self)
        end
        local star = self.netData.star or localData.InitialStar
        local advancelv = self.netData.star or 0
        star = star or 1
        self.Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
        if ResonanceCache.isResonateHero(self.netData.id) then
            self.Text_lv:setColor(g_convertColor("79BEFE"))
        else
            self.Text_lv:setColor(cc.c3b(255, 255, 255))
        end
    else
        if localData.HeroRace == 0 then
            localData.HeroRace = 6
        end
        if localData.HeroRace >=0 and localData.HeroRace <7 then
            self.Image_race_type:loadTexture(self.raceImgs[localData.HeroRace],1)
        end
        g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..Icon..".png",self)
    end

    if self.netData.lv and  self.netData.lv == 0 then
        self.netData.lv = nil
    end
    if self.netData.level and  self.netData.level == 0 then
        self.netData.level = nil
    end
    if self.netData.lv then
    	self.Text_lv:setString(self.netData.lv)
    elseif self.netData.level then
        self.Text_lv:setString(self.netData.level)
    elseif self.netData.Level then
        self.Text_lv:setString(self.netData.Level)
    elseif self.netData.selectNum then --独有方法  用于给可以选择消耗调用
        self.Text_lv:setString(self.netData.selectNum)
        if self.netData.selectNumType == 0 then 
            g_loadTextureByCode(self.Image_icon,"res/icon/HeroHead/herohead_0.png",self)
        elseif self.netData.selectNumType.configid then

        else
            local a = g_tab("TAB_Item",ItemCache.getItemInfo(self.netData.selectNumType.id).configid)
            g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_".. a.Icon ..".png",self)
        end
   	else
   		self.Text_lv:setString("")
    end


    if self.netData.star then
        g_setStar(self.Panel_star,self.Panel_star_high,self.netData.star)
        if self.netData.star >= 10 then
            self:drawEffect()
        end
    else
        self.Text_star_lv:setString("")
        self.Panel_star_high:hide()
    end
    if self.netData.id and self._args.linetype then
        for i,v in ipairs(g_player.lineups) do
            if (v[1].lineuptype == self._args.linetype or self._args.linetype == 0) and v[1].relieferid == self.netData.id then
                self.nodes.Image_help_player:show()
                break
            end
        end
    end
    if self._args.reliefer then
        self.nodes.Image_help_player:show()
    end
end
function ItemHero:setLocked()
    self.Image_line:show()
end

function ItemHero:hidLocked()
    self.Image_line:hide()
end

function ItemHero:showhelp()
    self.Image_help:show()
end

function ItemHero:getLocked()
    return self.Image_line:isVisible()
end

function ItemHero:setSelect(select)
	self.Image_selected:setVisible(select)
end

function ItemHero:getSelect()
	return self.Image_selected:isVisible()
end

function ItemHero:setGray()
    g_gray(self.Image_icon)
end

function ItemHero:setdisGray()
    g_disGray(self.Image_icon)
end

function ItemHero:hidBack()
    self.Image_bg:hide()
end

function ItemHero:resetTextCol()
    self.Text_lv:setColor(cc.c3b(255, 255, 255))
end

function ItemHero:hideLv( ... )
    self.Text_lv:hide()
end

function ItemHero:hide_Image_lock( ... )
    self.Image_lock_0:hide()
end
function ItemHero:show_Image_lock( ... )
    self.Image_lock_0:show()
end

function ItemHero:hideUse()
    -- self.Image_use:hide()
end

function ItemHero:showDead()
    self.Image_dead:show()
end

function ItemHero:hideDead()
    self.Image_dead:hide()
end

return ItemHero