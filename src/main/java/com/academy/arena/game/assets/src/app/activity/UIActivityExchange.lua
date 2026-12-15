local UIActivityExchange = class("UIActivityExchange",ActBase)
function UIActivityExchange:uiInit()
    self.csbPath = "res/ccs/UIActivityExchange.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Panel_list = g_seekWidgetByName(self._root,"Panel_list")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Text_last_time_num = g_seekWidgetByName(self._root,"Text_last_time_num")
    
end

function UIActivityExchange:drawUI()
	-- dump(self.data)
	g_loadTextureByCode(self.nodes.Image_title, 'res/icon/UIActivity/activtiy_pub_'..ActivityCache.getActivityDesp(self.data.activityid, self.data.picture).Pictureid..'.png',self)
	self.nodes.ListView_list:removeAllChildren()
	self.nodes.ListView_list:stopAllActions()
	self.info = {}
	for i,v in ipairs(self.data.rule) do
		if g_player.lv >= v.condition[3] then
			table.insert(self.info,v)
		end
	end
	for i,v in ipairs(self.info) do
		if v.progress >= v.condition[1] then
			v.sort = 99
		else
			v.sort = v.index
		end
	end
	
	table.sort(self.info,function (a,b)
		return a.sort < b.sort
		end)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_list, -- 列表
	    num = 1, --每行多少列
	    datas = self.info, --所有数据
	    item = self.Panel_list, -- 需要多次创建的控件
	    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.info, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #self.info -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIActivityExchange:drawItem(item)
	local Text_title = g_seekWidgetByName(item,"Text_title")
	local ListView_front = g_seekWidgetByName(item,"ListView_front")
	local ListView_later = g_seekWidgetByName(item,"ListView_later")
	local Text_limit = g_seekWidgetByName(item,"Text_limit")
	local Image_bg = g_seekWidgetByName(item,"Image_bg")
	local Button_exchange = g_seekWidgetByName(item,"Button_exchange",handler(self,self.getReward)):show()
	Button_exchange.maxcount = math.max(item.data.condition[1] - item.data.progress,0)
	Button_exchange.index = item.data.index
	local Image_none = g_seekWidgetByName(item,"Image_none"):hide()
	Text_title:setString(item.data.describe)
	Text_limit:setString("("..item.data.progress.."/"..item.data.condition[1]..")")
	Text_limit:setColor(g_getColorOfRGB("00D300"))
	if item.data.progress >= item.data.condition[1] then
		Image_none:show()
		Button_exchange:hide()
		g_gray(Image_bg)
		Text_limit:setColor(g_getColorOfRGB("FF0000"))
	end
	local mincount = nil
	ListView_front:removeAllChildren()
	ListView_front:stopAllActions()
	for i,v in ipairs(item.data.cost) do

		local Panel_item = self.Panel_item:clone()
		local nItem = G_ItemAll:icon({configid = v.configid,netData = v})
		nItem.Text_num:setString(g_getBigNumString( ItemCache.getItemCount(v.configid)).."/"..v.count)
		if ItemCache.getItemCount(v.configid) < v.count then
			nItem.Text_num:setColor(cc.c3b(255,0,0))
		else
			nItem.Text_num:setColor(cc.c3b(0,211,0))
		end
		Panel_item:addChild(nItem)
		-- local Image_item_bg = g_seekWidgetByName(Panel_item,"Image_item_bg")
		-- local Image_item = g_seekWidgetByName(Panel_item,"Image_item")
		-- local Text_item_num = g_seekWidgetByName(Panel_item,"Text_item_num")
		-- g_loadTextureByCode(Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",v.configid,"Icon")..".png",self)
		-- Text_item_num:setString(g_getBigNumString(v.count))
		-- Image_item_bg:loadTexture('quality_bg_'..g_tab("TAB_Item",v.configid,"Quality")..".png",1)
		g_showItemTips(Panel_item,{configid = v.configid})
		ListView_front:pushBackCustomItem(Panel_item)
		local itemcount = 0
		if 12001 == g_tab("TAB_Item",v.configid,"ItemType") then
			for _i,_v in ipairs(ItemCache.itemInfo) do
				if _v.configid == v.configid then
					if _v.heroid > 0 then
						itemcount = _v.count - 1
					else
						itemcount = _v.count
					end
				end
			end
		else
			itemcount = ItemCache.getItemCount(v.configid)
		end
		
		local temp = (itemcount / v.count)
		if mincount then
			if mincount > temp then
				mincount = temp
			end
			if mincount >= (item.data.condition[1] - item.data.progress) then
				mincount = item.data.condition[1] - item.data.progress
			end
		else
			mincount = temp
		end
	end
	if mincount < 1 then
		g_gray(Button_exchange)
	else
		g_disGray(Button_exchange)
	end
	if #item.data.cost <= 1 then
		g_centerDrawAward(item.data.cost,ListView_front,self.Panel_item,true)
	end
	Button_exchange.mincount = tonumber(math.floor(mincount))
	ListView_later:removeAllChildren()
	ListView_later:stopAllActions()
	for i,v in ipairs(item.data.award) do
		local Panel_item = self.Panel_item:clone()
		local nItem = G_ItemAll:icon({configid = v.configid,netData = v})
		Panel_item:addChild(nItem)
		-- local Image_item_bg = g_seekWidgetByName(Panel_item,"Image_item_bg")
		-- local Image_item = g_seekWidgetByName(Panel_item,"Image_item")
		-- local Text_item_num = g_seekWidgetByName(Panel_item,"Text_item_num")
		-- g_loadTextureByCode(Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",v.configid,"Icon")..".png",self)
		-- -- Text_item_num:setString(g_getBigNumString(tonumber(mincount) * v.count)  )
		-- Text_item_num:setString(ItemCache.getItemCount(v.count))
		-- g_showItemTips(Panel_item,{configid = v.configid})
		-- dump(v.configid)
		-- Image_item_bg:loadTexture('quality_bg_'..g_tab("TAB_Item",v.configid,"Quality")..".png",1)
		g_showItemTips(Panel_item,{configid = v.configid})
		ListView_later:pushBackCustomItem(Panel_item)
	end
	if #item.data.award <= 1 then
		g_centerDrawAward(item.data.award,ListView_later,self.Panel_item)
	end

end

function UIActivityExchange:getReward(sender)
	local mincount = 0
	dump(sender.maxcount)
	dump(sender.mincount)
	if sender.maxcount >= sender.mincount then
		mincount = sender.mincount
	else
		mincount = sender.maxcount
	end
	if mincount == 0 then
		g_showTipsById(3675)
		return
	end
	g_openDlgWithName("UIMartialArtsBuy",nil,{from = "UIActivityExchange",maxcount = mincount,gmid = self.data.gmid,index = sender.index})
end

function UIActivityExchange:update()
	if g_server_time >= self.data.endtime then
		self.Text_last_time_num:setString(g_getStrById(1841))
	else
	  	local str,senconds = g_getTimeLoadString(self.data.endtime)
	    self.Text_last_time_num:setString(str)
	end
end
return UIActivityExchange