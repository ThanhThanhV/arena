local ItemImprint = class("ItemImprint",UIBase)

function ItemImprint:findchild(node)
    for i,v in ipairs(node:getChildren()) do
        if #v:getChildren() > 0 then
            self.nodes[v:getName()] = v
            self:findchild(v)
        else
            self.nodes[v:getName()] = v
        end
    end
end

function ItemImprint:onInit()
 --    self.csbPath = "res/ccs/ItemImprint.csb"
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

function ItemImprint:onInitArg(args)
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
	self.Text_lv  = g_seekWidgetByName(self._root,"Text_lv"):hide()
	self.Image_use  = g_seekWidgetByName(self._root,"Image_use")
    self.eff_panel = g_seekWidgetByName(self._root,"eff_panel")
    self.itemData = g_tab("TAB_Item",self.configid) 
    
    self:updateDraw()
    self:setSelect(false)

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
end

function ItemImprint:onExit()
    local eff_panel = g_seekWidgetByName(self._root,"eff_panel")
        eff_panel:removeAllChildren()
end

function ItemImprint:updateDraw()
    local localData = g_tab("TAB_Item",self.configid)
    local _type = 1
    

    local baseInfo = nil
    
    baseInfo = localData
    if not baseInfo then
        print("创建Item无配置，configid:", self.configid)
    end
	local Icon = baseInfo.Icon
    local Quality = baseInfo.Quality or 1
    self.Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
   
    g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..Icon..".png",self)

    if self.netData.count then
    	self.Text_num:setString(g_getBigNumString(self.netData.count))
   	else
   		self.Text_num:setString("")
    end

 
end
function ItemImprint:setSelect(select)
	self.Image_selected:setVisible(select)
end

function ItemImprint:getSelect()
	return self.Image_selected:isVisible()
end
function ItemImprint:hideUse()
    -- self.Image_use:hide()
end
function ItemImprint:hidBack()
    self.Image_bg:hide()
end
function ItemImprint:showDead()
    -- self.Image_dead:show()
end
return ItemImprint