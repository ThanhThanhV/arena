local UITreasureSell = class('UITreasureSell', UIBase)

function UITreasureSell:onInit()
	self.csbPath = 'res/ccs/UITreasureSell.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_134.png",self)
	self.Text_title = g_seekWidgetByName(self._root,"Text_title")
	self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sureAgain))
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
end

function UITreasureSell:closeUI()
	local needExit = self.needExit
	local func = self.cacelCall
	self:close()
	if func then
		func()
	end
end

function UITreasureSell:setData(callBack,treasure,type)
	self.callBack = callBack
	self.treasure = treasure
	self.type = type
	self:drawList()
	if type then
		self.quil = {
			2773,2774,2775
		}
		self.localData = g_tab("TAB_Item",self.treasure[1].data.configid)
		self.attData = g_tab("TAB_Treasure",self.treasure[1].data.configid)
		local Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_title,string.format(g_getStrById(2778),"["..g_getStrById(self.quil[self.attData.Grade]).."]"..self.localData.s_Name,"%"))
        local width = math.min(self.Text_title:getContentSize().width,calWidth + 20)
        Text_chat_info_content:setContentSize(width,0)
        Text_chat_info_content:ignoreContentAdaptWithSize(false)
        Text_chat_info_content:formatText()
	else
		-- self.Text_title:setString(string.format(g_getStrById(2484),#self.treasure,"%"))
		local Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_title,string.format(g_getStrById(2484),#self.treasure,"%"))
        local width = math.min(self.Text_title:getContentSize().width,calWidth + 20)
        Text_chat_info_content:setContentSize(width,0)
        Text_chat_info_content:ignoreContentAdaptWithSize(false)
        Text_chat_info_content:formatText()
		-- dump(self.treasure)
	end
end

function UITreasureSell:drawList()
	
		-- local data = g_tab("TAB_Treasure",self.treasure[1].data.configid,"u_Sell")
		-- local args = {
		-- 	parentUI = self, -- 父节点
		-- 	listView = self.ListView_reward, -- 列表
		-- 	num = 5, --每行多少列
		-- 	datas = data, --所有数据
		-- 	item = self.Panel_item, -- 需要多次创建的控件
		-- 	updateFunc = handler(self,self.updateOneItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		-- 	maxNum = #data, --最大数据  应该跟datas 长度 一样
		-- 	itemAction = nil, -- 控件效果 有默认的
		-- 	parentLayer = nil, -- 默认参数 可以不传
		-- 	boder = nil, -- 默认参数 可以不传 会自动计算
		-- 	index = nil, -- 默认参数 可以不传 默认从1 开始
		-- 	haveAction = nil, -- 是否要动画
		-- 	showNum = 40 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		-- }
		-- g_createListViewItemNew(args)
		local data = {}
		for i,v in ipairs(self.treasure) do

			for _i,_v in ipairs(g_tab("TAB_Treasure",v.configid,"u_Sell")) do

				table.insert( data, _v )
			end
			if v.washcount then
				if v.washcount > 0 then
					for _i,_v in ipairs(g_tab("TAB_Treasure",v.configid,"u_Wash")) do
						for k=1,v.washcount do
							table.insert( data, _v )
						end
					end
				end
			else
				if v.data.washcount > 0 then
					for _i,_v in ipairs(g_tab("TAB_Treasure",v.configid,"u_Wash")) do
						for k=1,v.data.washcount do
							table.insert( data, _v )
						end
					end
				end
			end
			
		end

		data = self:merge(data)
		dump(data)

		local args = {
			parentUI = self, -- 父节点
			listView = self.ListView_reward, -- 列表
			num = 5, --每行多少列
			datas = data, --所有数据
			item = self.Panel_item, -- 需要多次创建的控件
			updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			maxNum = #data, --最大数据  应该跟datas 长度 一样
			itemAction = nil, -- 控件效果 有默认的
			parentLayer = nil, -- 默认参数 可以不传
			boder = nil, -- 默认参数 可以不传 会自动计算
			index = nil, -- 默认参数 可以不传 默认从1 开始
			haveAction = nil, -- 是否要动画
			showNum = 40 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
	
end
function UITreasureSell:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v[1] )
        local p = temp[index]
        if p then
            local re = tempx[p]
            re[2] = re[2] + v[2]
        else
            table.insert(tempx,{ v[1],v[2]})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end
function UITreasureSell:updateOneItem(item)
	local data = item.data
	local nitem = G_ItemAll:icon({configid = data[1],netData =  {count = data[2]}})
	g_showItemTips(item,{configid = data[1],netData = data})
	item:addChild(nitem)
end

function UITreasureSell:updateItem(item)
	local data = item.data
	local nitem = G_ItemAll:icon({configid = data[1],netData = {count = data[2]}})
	g_showItemTips(item,{configid = data[1],netData = data})
	item:addChild(nitem)
	-- for i,v in ipairs(g_tab("TAB_Treasure",item.data.configid,"u_Sell")) do
	-- 	local data = {}
	-- 	data.configid = v[1]
	-- 	data.count = v[2]
	-- 	dump(data)
	-- 	local nitem = G_ItemAll:icon({configid = v[1],netData = data})
	-- 	g_showItemTips(item,{configid = v[1],netData = data})
	-- 	item:addChild(nitem)
	-- end

	-- for m,n in ipairs(g_tab("TAB_Treasure",item.data.configid,"u_Wash")) do
	-- 	local washDate = {}
	-- 	washDate.configid = n[1]
	-- 	for j,k in ipairs(ItemCache.itemInfo) do
	-- 		if k.configid == item.data.configid then
	-- 			if k.washcount ~= 0 then
	-- 				dump(n[1])
	-- 				washDate.count = n[2] * k.washcount
	-- 				local award = G_ItemAll:icon({configid = n[1],netData = washDate})
	-- 				item:addChild(award)
	-- 			end
	-- 		end
	-- 	end		
	-- end
end

function UITreasureSell:sureAgain()
	local func = self.callBack
	self:close()
	func()
end

return UITreasureSell