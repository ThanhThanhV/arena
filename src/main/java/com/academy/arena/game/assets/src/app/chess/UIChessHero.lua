local UIChessHero = class("UIChessHero",UIBase)

function UIChessHero:onInit()
	self.csbPath = "res/ccs/UIChessHero.csb"
	self:createNode()
	g_seekWidgetByName(self._root, 'Panel_touch',handler(self,self.closeUI))
	self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sureSelect))
	self.Button_Close = g_seekWidgetByName(self._root,"Button_Close",handler(self,self.closeUI))
	self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.selectHeroId = 0
	self:initData()
	self:drawHeroList()
end

function UIChessHero:onExit( ... )
	if self.noAc  then
		return
	end
	if g_manager:find("UIChess") and ChessCache.info.block ~= 17 then
		g_manager:find("UIChess"):heroQuitrun()
	end
end

function UIChessHero:setNotAc( ... )
	self.noAc = true
end

function UIChessHero:checkCanSelect(id)
	for i,v in ipairs(ChessCache.info.exclusives) do
		if v.heroid == id then
			return false
		end
	end
	return true
end

function UIChessHero:initData( ... )
	self.heroDatas = {}
-- 	1、按照英雄星级>战力排序	
-- 2、只有10星及以上英雄才会显示	
-- 3、只有有专属的英雄才会显示	
-- 4、已经被选过的英雄提示【已增强】，不可二次选择	


	for i,v in ipairs(HeroCache.heroInfo) do
		if v.star >=10 and  g_checkHeroHaveExc(v.configid) then
			table.insert(self.heroDatas,v)
		end
	end
	table.sort( self.heroDatas, function (a,b)
		return g_sort_table_max(a,b,{"star","fight"})
	end )
end

function UIChessHero:drawHeroList( ... )
	-- self.heroItems = {}
	-- for i,v in ipairs(self.heroDatas) do
	-- 	local Panel_hero = self.Panel_hero:clone()
	-- 	local Panel_item = g_seekWidgetByName(Panel_hero,"Panel_item")
	-- 	local Image_already = g_seekWidgetByName(Panel_hero,"Image_already")
	-- 	local icon = G_ItemAll:icon({configid = v.configid, netData = v})
	-- 	Panel_item:addChild(icon)
	-- 	local CheckBox_selecte = g_seekWidgetByName(Panel_hero,"CheckBox_selecte",handler(self,self.selectHero))
	-- 	CheckBox_selecte.id = v.id
	-- 	if self:checkCanSelect(v.id) then
	-- 		Image_already:hide()
	-- 	else
	-- 		Image_already:show()
	-- 	end
	-- 	CheckBox_selecte:setSelected(false)
	-- 	Panel_hero.CheckBox_selecte = CheckBox_selecte
	-- 	Panel_hero.data = v
	-- 	table.insert(self.heroItems,Panel_hero)
	-- 	self.ListView_list:pushBackCustomItem(Panel_hero)
	-- end

	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_list, -- 列表
	    num = 5, --每行多少列
	    datas = self.heroDatas, --所有数据
	    item = self.Panel_hero, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateFunc), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.heroDatas, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 30 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	print("---------->>>>>>>>>>---",#self.heroDatas)
	 g_createListViewItemNew(args)

end

function UIChessHero:updateFunc(Panel_hero)
	local v = Panel_hero.data
	local Panel_item = g_seekWidgetByName(Panel_hero,"Panel_item")
	Panel_item:removeAllChildren()
	local Image_already = g_seekWidgetByName(Panel_hero,"Image_already")
	local icon = G_ItemAll:icon({configid = v.configid, netData = v})
	Panel_item:addChild(icon)
	local CheckBox_selecte = g_seekWidgetByName(Panel_hero,"CheckBox_selecte",handler(self,self.selectHero))
	CheckBox_selecte.id = v.id
	if self:checkCanSelect(v.id) then
		Image_already:hide()
	else
		Image_already:show()
	end

	if self.selectHeroId and self.selectHeroId == v.id then
		CheckBox_selecte:setSelected(true)
	else
		CheckBox_selecte:setSelected(false)	
	end
	
	Panel_hero.CheckBox_selecte = CheckBox_selecte
	Panel_hero.data = v
	-- table.insert(self.heroItems,Panel_hero)
end

function UIChessHero:selectHero(sender)
	for i,v in ipairs(self.ListView_list.cells) do
		if v ~= "nil" then
			print("------",v.data.id, sender.id)
			if v.data.id == sender.id then
				-- v.CheckBox_selecte:setSelected(true)
			else
				v.CheckBox_selecte:setSelected(false)
			end
		end
	end
	if self.selectHeroId == sender.id then
		self.selectHeroId = 0
	else
		self.selectHeroId = sender.id
	end
end

function UIChessHero:sureSelect( ... )
	print("self.selectHeroId = 0",self.selectHeroId )
	if not self.selectHeroId or self.selectHeroId == 0 then
		return
	end
	g_openDlgWithName("UIChessHeroSure",nil,{selectHeroId = self.selectHeroId})
end

function UIChessHero:closeUI( ... )
	self:close()
end

return UIChessHero