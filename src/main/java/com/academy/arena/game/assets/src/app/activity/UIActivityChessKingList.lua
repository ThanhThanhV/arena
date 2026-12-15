local UIActivityChessKingList = class("UIActivityChessKingList",UIBase)

function UIActivityChessKingList:onInit( ... )
	self.csbPath = "res/ccs/UIActivityChessKingList.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    -- self:drawUI()
    -- dump(self._args.award)
    self.award = table.clone(self._args.award)
    for i,v in ipairs(self.award) do
    	v.sort = i
    end
    table.sort(self.award,function (a,b)
    	return a.sort > b.sort
	end)
    for i,v in ipairs(self.award) do
    	local Panel_goods = self.nodes.Panel_goods:clone()
    	local Text_class = g_seekWidgetByName(Panel_goods,"Text_class")
    	Text_class:setString(string.format(g_getStrById(3695),v.sort))
    	local ListView_item = g_seekWidgetByName(Panel_goods,"ListView_item")
    	for k,p in ipairs(v.award) do
    		local item = self.nodes.Panel_item:clone()
			local nitem = G_ItemAll:icon({configid = p.configid,netData = p})
			item:addChild(nitem)
			g_showItemTips(item,{configid = p.configid})
			ListView_item:pushBackCustomItem(item)
    	end
    	self.nodes.ListView_goods:pushBackCustomItem(Panel_goods)
    end
end

return UIActivityChessKingList