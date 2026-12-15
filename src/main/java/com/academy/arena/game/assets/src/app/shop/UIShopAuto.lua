local UIShopAuto = class("UIShopAuto",UIBase)

function UIShopAuto:onInit()
    self.csbPath = "res/ccs/UIShopAuto.csb"
    self:createNode()
    
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.ListView_chapter_reward = g_seekWidgetByName(self._root,"ListView_chapter_reward")
    self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item")
    self.autodatas = GameUserDefault.getLocalData(g_player.id.."autodatas")
    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sureOk))
    dump(self.autodatas)
    self:drawList()
end

function UIShopAuto:drawList()
	local datas = {}
	for k,v in ipairs(g_tabSrc("TAB_Goods")) do
		if v.FastShoping == 1 then
			-- dump(v)
			table.insert(datas,v)
		end	
	end
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_chapter_reward, -- 列表
	    num = 1, --每行多少列
	    datas = datas, --所有数据
	    item = self.Panel_get_item, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #datas, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 1 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}

	 g_createListViewItemNew(args)
end

function UIShopAuto:updateItem(item)
	local Panel_goods = g_seekWidgetByName(item,"Panel_goods")
	local Text_goods_name = g_seekWidgetByName(item,"Text_goods_name")
	local CheckBox_2 = g_seekWidgetByName(item,"CheckBox_2",handler(self,self.selectAuto))
	CheckBox_2.data = item.data
	CheckBox_2.xuanzhong = CheckBox_2
	local Image_1 = g_seekWidgetByName(item,"Image_1",handler(self,self.selectAuto))
	Image_1.xuanzhong = CheckBox_2
	Image_1.data = item.data
	local Text_item_buy = g_seekWidgetByName(item,"Text_item_buy")
	local Image_item = g_seekWidgetByName(item,"Image_item")
	local da = g_tab("TAB_Item",item.data.ItemID)
	Text_goods_name:setString(da.s_Name)
	g_setString(Text_item_buy,item.data.u_Price[2])
	g_setLabelScale(Text_goods_name)
	local localdata = g_tab("TAB_Item",item.data.u_Price[1]) 
	g_loadTextureByCode(Image_item,"res/icon/Item/item_"..localdata.Icon..".png",self)
	if self:haveAuto(item.data.ItemID,item.data.u_Price[1],item.data.u_Price[2]) then
		CheckBox_2:setSelected(true)
	else
		CheckBox_2:setSelected(false)
	end
	Panel_goods:removeAllChildren()
	local nitem = G_ItemAll:icon({configid = item.data.ItemID,netData = {count = item.data.Num}})
	Panel_goods:addChild(nitem)
end

function UIShopAuto:selectAuto(sender)
	if sender.xuanzhong:isSelected() then
		if sender.isSelected then
        else
		   sender.xuanzhong:setSelected(false)
		end
		print("false",sender.data.ItemID,sender.data.u_Price[2])
		self:removeAuto(sender.data.ItemID,sender.data.u_Price[1],sender.data.u_Price[2])
	else
		if sender.isSelected then
        else
		sender.xuanzhong:setSelected(true)
		end
		print("true")
		self:addAuto(sender.data.ItemID,sender.data.u_Price[1],sender.data.u_Price[2])
	end
end

function UIShopAuto:haveAuto(id,cost,num)
	for i=1,#self.autodatas do
		local data = self.autodatas[i]
		if data and data.ItemID == id and data.price == num and cost == data.costtype then
			return true
		end
	end
end

function UIShopAuto:removeAuto(id,cost,num)
	local index = 0
	for i=1,#self.autodatas do
		local data = self.autodatas[i]
		if data and data.ItemID == id and data.price == num and data.costtype == cost then
			index = i
			break
		end
	end
	if index ~= 0 then
		table.remove(self.autodatas,index)
	end
end

function UIShopAuto:addAuto(id,cost,num)
	-- body
	local data = {}
	data.ItemID = id
	data.price = num
	data.costtype = cost
	table.insert(self.autodatas,data)

	
end

function UIShopAuto:sureOk()
	GameUserDefault.saveLocalData(g_player.id.."autodatas",self.autodatas)
	self:close()
end


return UIShopAuto