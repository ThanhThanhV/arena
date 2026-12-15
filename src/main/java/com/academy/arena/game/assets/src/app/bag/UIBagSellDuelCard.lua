local UIBagSellDuelCard = class("UIBagSellDuelCard",UIBase)

function UIBagSellDuelCard:onInit()
    self.csbPath = "res/ccs/UIBagSellDuelCard.csb"
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_cancel, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_sell, handler(self, self.sellcard))
    self.btnStars = {}
    for i=1,3 do
        local star = g_seekWidgetByName(self._root,"CheckBox_quality"..(i - 1))
        star.quality = i + 1
        star.isselect = false
        star:setSelected(false)
        star:addEventListenerCheckBox(handler(self,self.selectStar))
        table.insert( self.btnStars,star )
    end
    self:selectStar(self.btnStars[1])
end

function UIBagSellDuelCard:sellcard()
	local selects = {}
	for i,v in ipairs(self.btnStars) do
		if v.isselect  then
			table.insert(selects, v.quality)
		end
	end
	if #selects > 0 then
		self.sellnum = 0
	    for i,v in ipairs(ItemCache.getItemAllInfo()) do
	    	local data = g_tab("TAB_Item",v.configid)
	    	if data.ButtonType == 5 then
	    		if table.indexOf(selects, data.Quality) then
	    			if v.heroid > 0 then
	    				if v.count > 1 then
			    			self.sellnum = self.sellnum + v.count - 1
	    				end
	    			else
	    				if ItemCache.isHavecardInline(data.CardId) then
	    					self.sellnum = self.sellnum + v.count
	    				else
	    					self.sellnum = self.sellnum + v.count
				    	end
	    			end
		    	end
		    	
	    	end
	    end
	    if self.sellnum > 0 then
			g_openDlgWithName('UIDuelCardSell', nil, {selects = selects})
			self:close()
		else
			g_showTipsById(3440)
		end
	else
		g_showTipsById(3375)
	end
end

function UIBagSellDuelCard:selectStar(sender)
	self:delayFunc(function ()
		sender.isselect = not sender.isselect
		sender:setSelected(sender.isselect)
	end)
end

return UIBagSellDuelCard