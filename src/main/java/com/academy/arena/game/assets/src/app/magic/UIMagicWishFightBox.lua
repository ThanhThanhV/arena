local UIMagicWishFightBox = class("UIMagicWishFightBox",UIBase)

function UIMagicWishFightBox:initUI()
	display.loadSpriteFrames(g_getdecode("res/plist/UISureAgain.plist"),g_getdecode("res/plist/UISureAgain.png"))
	self.csbPath = "UI/Prefabs/UIMagicWishFightBox.prefab"
	self:createNode()
end
function UIMagicWishFightBox:onInit()
	self:initUI()
	self.reward = self._args[1]
    self.isFrist = self._args[2]
	-- self:loadIcon(self.nodes.Image_title,"UITitle","title_51")
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_sure")
	self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.closeUI))
	self.Text_des = g_seekWidgetByName(self._root,"Text_des")
	if self._args[2] and type(self._args[2]) == "string" then
		self.Text_des:setString(self._args[2])
	end
	self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
	self.Panel_goods = g_seekWidgetByName(self._csbRoot,"Panel_goods")
	local rewardData = self._reader
	local layout = nil
	local num = 3
	local boder = 0 
	if #self.reward <= 4 then
		local layout = ccui.Layout:create()
		local margin = 10
		layout:setContentSize(self.ListView_reward:getContentSize().width,self.ListView_reward:getContentSize().height)
		local startPos = self.ListView_reward:getContentSize().width / 2 - (#self.reward / 2) * self.Panel_goods:getContentSize().width
		for i,v in ipairs(self.reward) do
			v.configid = tonumber( v.configid)
			local goodsInfo = g_tab("TAB_Item", v.configid)
			local item = self.Panel_goods:clone()
			local Text_name = g_seekWidgetByName(item,"Text_name")
			Text_name:setString(goodsInfo.s_Name)
			g_setLabelScale(Text_name)
            local Image_first = g_seekWidgetByName(item,"Image_first")
            Image_first:hide()
            local Panel_item = g_seekWidgetByName(item,"Panel_item")
			local nitem =  G_ItemAll:icon({configid = v.configid,netData = v.netData})
			Panel_item:addChild(nitem)
            if self.isFrist then
                Image_first:show()
            end
			item:setPosition(startPos + item:getContentSize().width * (i - 1) + margin * ( i - 1),0)
			layout:addChild(item)
			g_showItemTips(Panel_item,{configid = v.configid})
		end
		self.ListView_reward:pushBackCustomItem(layout)
	else
		for i, v in ipairs(self.reward) do
			local _item=self.Panel_goods:clone()
			self.ListView_reward:addChild(_item)
			self:updateItem(_item,v)
		end
	end
end

function UIMagicWishFightBox:closeUI()
	if self._args[4] == 'UIActivityParty' or self._args[4] == 'UIActivityCaden' then
		self._args[3](self._args[2])
	end
	self:close()
end

function UIMagicWishFightBox:updateItem(item,data)
    local Image_first = g_seekWidgetByName(item,"Image_first")
    Image_first:hide()
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
	local nitem = G_ItemAll:icon({configid = data.configid,netData = data.netData})
    Panel_item:addChild(nitem)
    if self.isFrist then
        Image_first:show()
    end
	g_showItemTips(item,{configid = data.configid})
end

return UIMagicWishFightBox