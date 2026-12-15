local UIActivityCallChoice = class("UIActivityCallChoice",UIBase)

function UIActivityCallChoice:onInit()
	self.csbPath = "res/ccs/UIActivityCallChoice.csb"
	self:createNode()
	
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_Close",handler(self,self.close))
	self.Button_Sure =  g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sureBack))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
	self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.heroConfigids = self._args.heroConfigids
	self.selectIndex = self._args.selectIndex
	self.callBack = self._args.func
	self:drawUI()
end

function UIActivityCallChoice:drawUI( ... )
	-- for i,v in ipairs(self.heroConfigids) do
	-- 	local Panel_hero = self.Panel_hero:clone()
	-- 	UIBase:addTouchEventListenerWithType(Panel_hero,handler(self,self.changeSelect),nil,1)
	-- 	Panel_hero.index = i
	-- 	local CheckBox_selecte = g_seekWidgetByName(Panel_hero,"CheckBox_selecte")
	-- 	CheckBox_selecte.index = i
	-- 	local Panel_item = g_seekWidgetByName(Panel_hero,"Panel_item")
	-- 	Panel_item:setTouchEnabled(false)
	-- 	if i == self.selectIndex then
	-- 		CheckBox_selecte:setSelected(true)
	-- 	else
	-- 		CheckBox_selecte:setSelected(false)
	-- 	end
	-- 	local nitem = G_ItemAll:icon({configid = v})
	-- 	Panel_item:addChild(nitem)
	-- 	self.ListView_list:pushBackCustomItem(Panel_hero)		
	-- end
	local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_list, -- 列表
        num = 5, --每行多少列
        datas = self.heroConfigids, --所有数据
        item = self.nodes.Panel_hero, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 15 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIActivityCallChoice:updateItem( item )
		local Panel_hero = item
		local v = item.data
		UIBase:addTouchEventListenerWithType(Panel_hero,handler(self,self.changeSelect),nil,1)
		-- Panel_hero.index = i
		local CheckBox_selecte = g_seekWidgetByName(Panel_hero,"CheckBox_selecte")
		CheckBox_selecte.index = item.index
		local Panel_item = g_seekWidgetByName(Panel_hero,"Panel_item")
		Panel_item:setTouchEnabled(false)
		if item.index == self.selectIndex then
			CheckBox_selecte:setSelected(true)
		else
			CheckBox_selecte:setSelected(false)
		end
		local nitem = G_ItemAll:icon({configid = v})
		Panel_item:addChild(nitem)
end

function UIActivityCallChoice:changeSelect(sender)
	self.selectIndex = sender.index
	for i,v in ipairs(self.ListView_list.cells) do
		local CheckBox_selecte = g_seekWidgetByName(v,"CheckBox_selecte")
		if CheckBox_selecte.index == sender.index then
			CheckBox_selecte:setSelected(true)
		else
			CheckBox_selecte:setSelected(false)
		end
	end
end

function UIActivityCallChoice:sureBack( ... )
	if self.selectIndex == 0 or not self.selectIndex then
		g_showTipsById(1998)
		return
	end
	self.callBack(self.selectIndex)
	if g_manager:find('UIActivityCallChoice') then
		self:close()
	end
end

return UIActivityCallChoice