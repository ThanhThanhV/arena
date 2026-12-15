local UIMyHeroUpload = class("UIMyHeroUpload",UIBase)

function UIMyHeroUpload:onInit()
	self.csbPath = "res/ccs/UIMyHeroUpload.csb"
	self:createNode()
	self.datalist = self._args.data
	dump(self.datalist)
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_types = {}

    for i=1,6 do
		self.Button_types[i] = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.drawHeroList))
		self.Button_types[i].raceType = i
	end
    self:drawHeroList(self.nodes.Button_type_6)
end
function UIMyHeroUpload:drawHeroList(sender)
	if sender.raceType == self.typeIndex then
		return
	end
	for i=1,6 do
		if sender.raceType == i then 
            g_seekWidgetByName(self.nodes['Button_type_'..i], 'Image_select'):show()
		else
            g_seekWidgetByName(self.nodes['Button_type_'..i], 'Image_select'):hide()
		end
	end
	self.typeIndex = sender.raceType
	self:drawList(sender.raceType)
end

function UIMyHeroUpload:drawList(sender)
	print("绘制列表")
	self:stopAllActions()
	self.nodes.ListView_hero:removeAllChildren()
	local data = {}
	for i,v in ipairs(self.datalist) do 
       if g_tab("TAB_Hero", v.configid, 'HeroRace') == sender then
		    table.insert(data, v)
	   end
	end 
	if sender == 6 then
       data = self.datalist
	end 
	if #data > 0 then 
       self.nodes.Image_no_list:hide()
    else
       self.nodes.Image_no_list:show()
	end
    local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_hero, -- 列表
	    num = 1, --每行多少列
	    datas = data, --所有数据
	    item = self.nodes.Panel_hero_list, -- 需要多次创建的控件
	    updateFunc = handler(self,self.listItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIMyHeroUpload:listItem(panel)
    local Panel_hero = panel:getChildren()[5]
    local heroname = panel:getChildren()[4]:setString(g_tab("TAB_Hero",panel.data.configid,"s_Name")..g_getStrById(4648))
    local rarenum = panel:getChildren()[9]:setString(g_tab("TAB_Hero",panel.data.configid,"s_ShowQuality"))
    local heronum = panel:getChildren()[11]:setString(panel.data.count)
    Panel_hero.item = G_ItemAll:icon({configid = panel.data.configid})
    Panel_hero:addChild(Panel_hero.item)
    local btn = panel:getChildren()[6]
    btn.data = panel.data
    self:addTouchEventListenerWithType(btn,handler(self,self.btnUp))
end

function UIMyHeroUpload:btnUp(sender)
	g_openDlgWithName("UIHeroUploadFall",DlgManager._window,{data = sender.data})
end

return UIMyHeroUpload