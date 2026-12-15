local ItemGoldEquip = class("ItemGoldEquip",UIBase)

function ItemGoldEquip:findchild(node)
    for i,v in ipairs(node:getChildren()) do
        if #v:getChildren() > 0 then
        	self.nodes[v:getName()] = v
            self:findchild(v)
        else
            self.nodes[v:getName()] = v
        end
    end
end

function ItemGoldEquip:onInit()
	-- self.csbPath = "res/ccs/ItemGoldEquip.csb"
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

function ItemGoldEquip:onInitArg(args)
    self._args = args or {}
    self.Image_icon  = g_seekWidgetByName(self._root,"Image_icon")
	self.Image_tre_rate = g_seekWidgetByName(self._root,"Image_tre_rate")
	self.Panel_treasure = g_seekWidgetByName(self._root,"Panel_treasure")
	self.Image_bg = g_seekWidgetByName(self._root,"Image_bg")
	self.Image_selected = g_seekWidgetByName(self._root,"Image_selected"):hide()
	self.Image_lock_0 = g_seekWidgetByName(self._root,"Image_lock_0"):hide()
	self.Image_get = g_seekWidgetByName(self._root,"Image_get"):hide()
	self.Image_type = g_seekWidgetByName(self._root,"Image_type"):hide()
	self.Text_god_equip_quality = g_seekWidgetByName(self._root,"Text_god_equip_quality"):hide()
	self.image = {
		"common_358.png","common_359.png","common_360.png"
	}
	self.bgImg = {
		100,101,102,103,104,105,106
	}
    self.configid = self._args.configid
	self.uiFrom = self._args.uiFrom
	self.localData = g_tab("TAB_Item",self.configid)
	self.attData = g_tab("TAB_Treasure",self.configid)
	if not self.attData then
		self.attData = {
			Grade = 0,
			Star = self.localData.Star,

		}
	end
	-- dump(self.attData)
	if self.uiFrom then
		self.Image_bg:loadTexture("ui_myhero_" .. self.bgImg[self.localData.Quality] .. ".png",1)
	else
		self.Image_bg:loadTexture("quality_bg_" .. self.localData.Quality .. ".png",1)
	end
	self:updateDraw()
end

function ItemGoldEquip:setStar( ... )
	-- local stars = {}
	-- for i = 1, 4 do
	-- 	local star = g_seekWidgetByName(self._root,"Image_tre_star_"..i):hide()
	-- 	if i <= self.attData.Star then
	-- 		star:show()
	-- 		table.insert( stars, star )
	-- 	end
	-- end
	-- if self.attData.Star == 1 or self.attData.Star == 3 then
	-- 	for i,v in ipairs(stars) do
	-- 		v:setPositionX(v:getPositionX() + v:getContentSize().width/4)
	-- 	end
	-- end

	 for i,v in ipairs(self.nodes.Panel_star:getChildren()) do
        if i > self.attData.Star then
            v:hide()
        else
            v:show()
        end
        local index = (4 - self.attData.Star) /2  + i
        v:setPositionX((index - 1) * (self.nodes.Panel_star:getContentSize().width / 4) + v:getContentSize().width/4)
    end
end

function ItemGoldEquip:updateDraw()
	-- local localData = g_tab("TAB_Item",self.configid)
	g_loadTextureByCode(self.Image_icon,"res/icon/Item/item_"..self.localData.Icon..".png",self)
	-- g_loadTextureByCode(self.Image_tre_rate,"")
	if self.attData.Grade ~= 0 then
		self.Image_tre_rate:loadTexture(self.image[self.attData.Grade],1)
	else
		self.Image_tre_rate:hide()
	end
	self:setStar()

end

function ItemGoldEquip:setSelect(select)
	self.Image_selected:setVisible(select)
end

function ItemGoldEquip:getSelect()
	return self.Image_selected:isVisible()
end

function ItemGoldEquip:settouchenabled(bool)
    self._root:setTouchEnabled(bool)
end

return ItemGoldEquip