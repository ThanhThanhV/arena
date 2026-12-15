local ItemEquip = class("ItemEquip",UIBase)

function ItemEquip:findchild(node)
    for i,v in ipairs(node:getChildren()) do
        if #v:getChildren() > 0 then
            self.nodes[v:getName()] = v
            self:findchild(v)
        else
            self.nodes[v:getName()] = v
        end
    end
end

function ItemEquip:onInit()
 --    self.csbPath = "res/ccs/ItemEquip.csb"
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

function ItemEquip:onInitArg(args)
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
	self.Panel_star  = g_seekWidgetByName(self._root,"Panel_star")
	self.Panel_star_high  = g_seekWidgetByName(self._root,"Panel_star_high")
	self.Text_star_lv  = g_seekWidgetByName(self._root,"Text_star_lv")
	self.Panel_effect  = g_seekWidgetByName(self._root,"Panel_effect")
    self.Image_get = g_seekWidgetByName(self._root,"Image_get"):hide()
    self.itemData = g_tab("TAB_Item",self.configid) 
    if self.itemData  ~= nil and self.itemData.ItemEffect ~= 0  then --TAB_Monster
        local eff_panel = g_seekWidgetByName(self._root,"eff_panel")
        eff_panel:removeAllChildren()
        local effect  = GameEffect.createEffect(self,4,18,nil,nil,false,false)
        effect:addTo(eff_panel)
        effect:setPosition(eff_panel:getContentSize().width/2,eff_panel:getContentSize().height/2 )
        if self.itemData .Quality == 4 then
            effect.effect:setAnimation(0,"animation_2",true)
        elseif  self.itemData .Quality >= 5 then  
            effect.effect:setAnimation(0,"animation_1",true) 
        end
    end
    self:updateDraw()
    self:setSelect(false)
end

function ItemEquip:onExit()
    local eff_panel = g_seekWidgetByName(self._root,"eff_panel")
        eff_panel:removeAllChildren()
end

function ItemEquip:updateDraw()
    local localData = g_tab("TAB_Item",self.configid)
    local _type = 1
    
    if not localData then
        print("======configid没有",self.configid)
    end

    local baseInfo = localData
    
    if not baseInfo then
        print("创建Item无配置，configid:", self.configid)
    end
	local Icon = baseInfo.Icon
    local Quality = baseInfo.Quality or 1
    self.Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
    self.Panel_star:hide()
    g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..Icon..".png",self)
    if self.netData.count then
    	self.Text_num:setString(g_getBigNumString(self.netData.count))
   	else
   		self.Text_num:setString("")
    end

    if self.netData.star then
        g_setStar(self.Panel_star,self.Panel_star_high,self.netData.star)
    else
        g_setStar(self.Panel_star,self.Panel_star_high,localData.Star)
    end
end
function ItemEquip:setLocked()
    self.Image_line:show()
end

function ItemEquip:hidLocked()
    self.Image_line:hide()
end

function ItemEquip:getLocked()
    return self.Image_line:isVisible()
end

function ItemEquip:setSelect(select)
	self.Image_selected:setVisible(select)
end

function ItemEquip:getSelect()
	return self.Image_selected:isVisible()
end

function ItemEquip:setGray()
    g_gray(self.Image_icon)
end

function ItemEquip:hidBack()
    self.Image_bg:hide()
end

function ItemEquip:resetTextCol()
    self.Text_lv:setColor(cc.c3b(255, 255, 255))
end

function ItemEquip:hide_Image_lock( ... )
    self.Image_lock_0:hide()
end
function ItemEquip:show_Image_lock( ... )
    self.Image_lock_0:show()
end

function ItemEquip:hideUse()
    -- self.Image_use:hide()
end

function ItemEquip:showDead()
    -- self.Image_dead:show()
end


return ItemEquip