local ItemDuelCard = class("ItemDuelCard",UIBase)

function ItemDuelCard:findchild(node)
    for i,v in ipairs(node:getChildren()) do
        if #v:getChildren() > 0 then
            self.nodes[v:getName()] = v
            self:findchild(v)
        else
            self.nodes[v:getName()] = v
        end
    end
end

function ItemDuelCard:onInit()
 --    self.csbPath = "res/ccs/ItemDuelCard.csb"
	-- self:createNode(nil,false)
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

function ItemDuelCard:onInitArg(args)
    self._args = args or {}
	self.configid = self._args.configid
	self.netData = self._args.netData or {}
    self.needCallBack = self._args.needCallBack
    self.nogetway = self._args.nogetway
    self.tabdata = self._args.tabdata
	self.Image_bg  = g_seekWidgetByName(self._root,"Image_bg")
	self.Image_icon  = g_seekWidgetByName(self._root,"Image_icon")
	self.Image_selected  = g_seekWidgetByName(self._root,"Image_selected")
	self.eff_panel  = g_seekWidgetByName(self._root,"eff_panel")
    self.Image_get  = g_seekWidgetByName(self._root,"Image_get")
    self.Image_lock_0 = g_seekWidgetByName(self._root,"Image_lock_0"):hide()
    self.Image_tre_rate = g_seekWidgetByName(self._root,"Image_tre_rate")

    self.itemData = g_tab("TAB_Item",self.configid)    
    self.Panel_show_effect = g_seekWidgetByName(self._root,"Panel_show_effect")
    if not self.itemData then
        print("======configid没有",self.configid)
    end
    dump(self._args.netData)
    if self._args.netData.data and self._args.netData.data.heroid and self._args.netData.data.heroid ~= 0 then
        self.nodes.Text_num:setString((self._args.netData.count - 1) or '')
    else
        self.nodes.Text_num:setString(self._args.netData.count or '')
    end
    for i=1,5 do
        if i<= self.itemData.Star then
            g_seekWidgetByName(self._root,"Image_star_"..i):show()
        else
            g_seekWidgetByName(self._root,"Image_star_"..i):hide()
        end
    end
    if self.itemData.Star % 2 == 0 then
        self.nodes.Panel_star:setPositionX(self.nodes.Panel_star:getPositionX() + self.nodes.Panel_star:getChildren()[1]:getContentSize().width / 2)
    end
    local localcard = g_tab('TAB_DuelCard', self.itemData.CardId)
    if localcard.EvoLevel > 0 then
        self.nodes.Text_more_plus:setString('+'..localcard.EvoLevel)
    else
        self.nodes.Text_more_plus:setString('')
    end

    if self.itemData ~= nil and self.itemData.ItemEffect ~= 0  then --TAB_Monster
        self.eff_panel:removeAllChildren()
        local effect  = GameEffect.createEffect(self,4,18,nil,nil,false,false)
        effect:addTo(self.eff_panel)
        effect:setPosition(self.eff_panel:getContentSize().width/2,self.eff_panel:getContentSize().height/2 )
        if self.itemData.Quality == 4 then
            effect:setAnimation(0,"animation_2",true)
        elseif  self.itemData.Quality >= 5 then  
            effect:setAnimation(0,"animation_1",true) 
        end
    end

    local Panel_show_effect = g_seekWidgetByName(self._root, 'Panel_show_effect')
    Panel_show_effect:removeAllChildren()
    if localcard.Quality >= 5 then
        local effect  = GameEffect.createEffect(self,4,193,nil,nil,false,false)
        effect:addTo(Panel_show_effect)
        effect:setPosition(Panel_show_effect:getContentSize().width/2,Panel_show_effect:getContentSize().height/2 )
        effect:setAnimation(0,"animation_1",true) 
    end
    
	self:updateDraw()
    self:setSelect(false)
end

function ItemDuelCard:onExit()
     self.eff_panel:removeAllChildren()
     local Panel_show_effect = g_seekWidgetByName(self._root, 'Panel_show_effect')
    Panel_show_effect:removeAllChildren()
end

function ItemDuelCard:updateDraw()
    local localData = self.itemData
   
	local Icon = localData.Icon
    local Quality = localData.Quality or 1
    self.Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
    g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..Icon..".png",self)
    
    g_loadTextureByCode(self.Image_tre_rate,"res/icon/UIDuelCard/duelcard_rank_"..self.itemData.Quality..".png",self)

   
end
function ItemDuelCard:setLocked()
    self.Image_lock_0:show()
end

function ItemDuelCard:hidLocked()
    self.Image_lock_0:hide()
end

function ItemDuelCard:showDouble()
   
end

function ItemDuelCard:getLocked()
    return self.Image_lock_0:isVisible()
end

function ItemDuelCard:setSelect(select)
	self.Image_selected:setVisible(select)
end

function ItemDuelCard:getSelect()
	return self.Image_selected:isVisible()
end

function ItemDuelCard:setGray()
    g_gray(self.Image_icon)
    g_gray(self.Image_bg)
end

function ItemDuelCard:setCountStr(str)
    self.nodes.Text_num:setString(str)
end

function ItemDuelCard:hidBack()
    self.Image_bg:hide()
end

function ItemDuelCard:resetTextCol()
    
end

function ItemDuelCard:hide_Image_lock( ... )
    
end
function ItemDuelCard:show_Image_lock( ... )
    
end

function ItemDuelCard:hideUse()
    
end
function ItemDuelCard:showUse()
    
end
function ItemDuelCard:showDead()
    
end

function ItemDuelCard:setCount(cur, max)
    
end

function ItemDuelCard:hideCount()
    
end

return ItemDuelCard