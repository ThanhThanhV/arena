local UIForcePreview = class("UIForcePreview",UIBase)

function UIForcePreview:initUI()
    self.csbPath = "UI/Prefabs/UIForcePreview.prefab"
	self:createNode()
    self.data = self._args.data
end
function UIForcePreview:onInit()
    self:initUI()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.btns = {}
    for i = 1, 4 do
        local btn = g_seekWidgetByName(self._root,"Button_type_"..i,handler(self,self.changeType))
        ExtendGameObject(btn)
        btn.index = i
        table.insert(self.btns,btn)
    end
    self.orbData = g_tabSrc("TAB_OrbmentGem")
    self:changeType({index = 1})
end    

function UIForcePreview:initListViewGoods()
	self.ListView_hero = self.nodes.ListView_hero
    self.nodes.ListView_hero:stopAllActions()
    self.nodes.ListView_hero:removeAllChildren()
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_hero, -- 列表
        num = 4, --每行多少列
        datas = self.itemdata, --所有数据
        item = self.nodes.Panel_skill_icon, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.itemdata, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIForcePreview:changeType(sender)
    if self.selectPage and self.selectPage == sender.index then
        return
    end
    self.itemIndex = 0
    self.selectPage = sender.index
    self.itemdata = {}
    for i, v in ipairs(self.orbData) do
        if v.Type == self.selectPage then
            table.insert(self.itemdata,v)
        end
    end    
    self:updateBtns()
    self:initListViewGoods()
end

function UIForcePreview:selectCys(sender)
    local data = sender.data
    g_openDlgWithName("UITipsGems", nil, {grid = orbmentCache.getOrbData(data.ItemID)})
end

function UIForcePreview:updateItem(item,data,index)
    local data  = item.data
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local nitem = G_ItemAll:icon({configid = data.ItemID,netData = data})
    Panel_item:addChild(nitem)
    local Text_sklii_name = g_seekWidgetByName(item,"Text_sklii_name")
    Text_sklii_name:setString(data.s_Name)
    g_setLabelScale(Text_sklii_name)
    Panel_item.data = data
    UIBase:addTouchEventListenerWithType(Panel_item,handler(self,self.selectCys))
end

function UIForcePreview:updateBtns()
    for i, v in ipairs(self.btns) do
        if v.index == self.selectPage then
            g_seekWidgetByName(v,"Image_select"):show()
        else
            g_seekWidgetByName(v,"Image_select"):hide()    
        end
    end
end


return UIForcePreview