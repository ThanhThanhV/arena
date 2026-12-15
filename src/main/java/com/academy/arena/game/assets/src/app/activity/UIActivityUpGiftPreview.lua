local UIActivityUpGiftPreview = class("UIActivityUpGiftPreview",ActBase)

function UIActivityUpGiftPreview:uiInit( ... )
    self.csbPath = 'res/ccs/UIActivityUpGiftPreview.csb'
	self:createNode()
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_158.png",self)

    self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_good")
    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.goTo))
    self.Image_gift = g_seekWidgetByName(self._root,"Image_gift")
    self.Image_gift_1 = g_seekWidgetByName(self._root,"Image_gift_1")
	self.pic = g_manager:find("UIActivityUpGift").picture
	g_loadTextureByCode(self.Image_gift,"res/icon/UIActivityUpGift/activityup_"..self.pic.."_2"..".png",self)
    -- g_loadTextureByCode(self.Image_gift_1,"res/icon/UIActivityUpGift/activityup_"..self.pic.."_1"..".png",self)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    local rewardData = self._args[1]
	local layout = nil
	local num = 3
	local boder = 0 
	self.cells = {}
	if self._args[2] == 2 then
        self.Image_gift_1:hide()
        self.Image_gift:show()
		self.Image_gift:getVirtualRenderer():setState(1)
		if self._args[3]  ~= 0 then
			self.Image_gift:getVirtualRenderer():setState(0)
			local effect = GameEffect.createEffect(self,4, 13, nil, nil, false, true)
			effect:setPosition(cc.p(self.nodes.Panel_effect:getContentSize().width / 2, self.nodes.Panel_effect:getContentSize().height / 2))
			effect:setAnimation(0,"animation",true)
			effect:addTo(self.nodes.Panel_effect)
		end
		

    else
        self.Image_gift_1:show()
        self.Image_gift:hide()
    end

	local rewardDataNum = #rewardData
	local needCenter = false
	if rewardDataNum < num then
		needCenter = true
	end
	local margin = self.ListView_goods:getItemsMargin()
	local allMargin = (rewardDataNum - 1)*margin
	boder = (self.ListView_goods:getContentSize().width - allMargin - self.Panel_goods:getContentSize().width*rewardDataNum)/2
	
	if needCenter then
		for i,v in ipairs(rewardData) do
			local cell = self.Panel_goods:clone()
			local data = {}
			data.count = v.count
			data.configid = v.configid
			
			cell.data = data
            g_showItemTips(cell,{configid = data.configid})

			local nitem = G_ItemAll:icon({configid = v.configid,netData = data.netData})
			local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
			if not layout then
				layout = ccui.Layout:create()
				layout:setContentSize(self.ListView_goods:getContentSize().width,self.Panel_goods:getContentSize().height)
  				self.ListView_goods:addChild(layout)
			end
			
			cell:addChild(nitem)
			
			local x = (i-1)*(Panel_root:getContentSize().width + margin +20) + boder
  			cell:setPosition(cc.p(x,-40))
			layout:addChild(cell)
		end	
	else
		g_createListViewItem(self,self.ListView_goods,5,rewardData,self.Panel_goods,handler(self,self.updateItem),#rewardData,nil,nil,nil,nil)
	end
end

function UIActivityUpGiftPreview:updateItem(item)
	
	local _root = item
	local data = table.clone(item.data)  --LUA ERROR: [string ".\protobuf.lua"]:865: star not foundstack traceback:
	local allDatas = item.allDatas
	if not _root or not data then
		return
	end
	if not allDatas then
		return
	end
	
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data.netData})    
    _root:addChild(nitem)
    g_showItemTips(_root,{configid = data.configid})
	
		
end
function UIActivityUpGiftPreview:goTo( ... )
    self:close()
end

return UIActivityUpGiftPreview