local UIStoryCatalog = class("UIStoryCatalog",UIBase)

function UIStoryCatalog:onInit()
    self.csbPath = "res/ccs/UIStoryCatalog.csb"
    self:createNode()
    self.chapters = {}
    self.levels = g_tabSrc('TAB_Level')
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    for i,v in ipairs(self.levels) do
        if v.id > 0 then
            if v.ChapterId ~= self.chapt then
                self.chapt = v.ChapterId
                table.insert(self.chapters, table.clone(v))
                self.chapters[#self.chapters].minchap = v.id
                if #self.chapters > 1 then
                    self.chapters[#self.chapters - 1].maxchap = v.id - 1
                end
            end
        end
    end
    self.chapters[#self.chapters].maxchap = self.levels[#self.levels].id
    -- dump(self.chapters)
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_6, -- 列表
        num = 1, --每行多少列
        datas = self.chapters, --所有数据
        item = self.nodes.Panel_level, -- 需要多次创建的控件
        updateFunc = handler(self,self.updatelevel), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.chapters, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIStoryCatalog:updatelevel(itme)
    local Image_level = g_seekWidgetByName(itme, 'Image_level')
    g_loadTextureByCode(Image_level, 'res/icon/UIStoryCatalog/ui_storycatalog_'..itme.data.ChapterId..'.png', self)
    local Text_level = g_seekWidgetByName(itme, 'Text_level')
    Text_level:setString(string.format(g_getStrById(238), itme.data.ChapterId))
    local Text_level_name = g_seekWidgetByName(itme, 'Text_level_name')
    Text_level_name:setString(itme.data.s_StageName)
    local Text_offered_num_0 = g_seekWidgetByName(itme, 'Text_offered_num_0')
    local Text_offered_num = g_seekWidgetByName(itme, 'Text_offered_num')
    Text_offered_num_0:setString(string.format(g_getStrById(3314), itme.data.maxchap - itme.data.minchap + 1))
    if g_player.levelid > itme.data.maxchap then
        Text_offered_num:setString('100%')
    elseif g_player.levelid > itme.data.minchap then
        Text_offered_num:setString(math.ceil((g_player.levelid - itme.data.minchap + 1) / (itme.data.maxchap - itme.data.minchap + 1) * 100)..'%')
    else
        Text_offered_num:setString('0%')
    end
    self:addTouchEventListenerWithType(itme, handler(self, self.itemtouch))
end

function UIStoryCatalog:itemtouch(item)
    if g_player.levelid < item.data.minchap then
        
        g_showTipsById(3315)
    elseif g_player.levelid < item.data.maxchap then
        g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_1001,line_type = 1})
        self:close()
    else
        g_showTipsById(3316)
    end
end

return UIStoryCatalog