local UIExpedHeroList = class("UIExpedHeroList",UIBase)

function UIExpedHeroList:onInit()
    self.csbPath = 'res/ccs/UIExpedHeroList.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_154.png",self)
    self.listcamp = {}
    for i=1,7 do
        self.listcamp[i] = g_seekWidgetByName(self._root, 'Button_'..i)
        self.listcamp[i].page = i
        self:addTouchEventListenerWithType(self.listcamp[i], handler(self, self.selectTypeHero))
    end
    if not g_racetype_seven_open() then
        self.listcamp[7]:hide()
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_HERO_LIST_REQ)
    NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_ASSISTANCE_LIST_REQ)
end

function UIExpedHeroList:selectTypeHero(sender)
    if self.selectpage ~= sender.page then
        self.selectpage = sender.page
        local datas = {}
        if self.selectpage == 6 then
            datas = table.clone(ExpeditionCache.assistances)
            for i,v in ipairs(HeroCache.heroInfo) do
                table.insert(datas, {hero = table.clone(v)})
            end
        else
            for i,v in ipairs(ExpeditionCache.assistances) do
                if g_tab("TAB_Hero", v.hero.configid, 'HeroRace') == self.selectpage then
                    table.insert(datas, v)
                end
            end
            for i,v in ipairs(HeroCache.heroInfo) do
                if g_tab("TAB_Hero", v.configid, 'HeroRace') == self.selectpage then
                    table.insert(datas, {hero = table.clone(v)})
                end
            end
        end
        local line = g_player.lineups[1][1]
        for i,v in ipairs(datas) do
            if table.indexOf(line.heroid,v.hero.id) then
                v.hero.isLine = 1
            else
                v.hero.isLine = 0    
            end
            if v.hero.id == line.relieferid then
                v.hero.isLine = 1
            end
        end
        table.sort( datas, function (a,b)
            return g_sort_table_max(a.hero,b.hero,{"isLine","star","fight","configid"})
        end )
        local args = {
            parentUI = self, -- 父节点
            listView = self.nodes.ListView_commodity, -- 列表
            num = 5, --每行多少列
            datas = datas, --所有数据
            item = self.nodes.Panel_hero_fight, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #datas, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = 40 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
    end
    for i,v in ipairs(self.listcamp) do
        if v == sender then
            v:setBright(false)
            v:getChildren()[1]:show()
        else
            v:getChildren()[1]:hide()
            v:setBright(true)
        end
    end
end

function UIExpedHeroList:updateItem(item)
    local Image_dead = g_seekWidgetByName(item, 'Image_dead'):hide()
    local LoadingBar_hp = g_seekWidgetByName(item, 'LoadingBar_hp')
    local heroin
    for i,v in ipairs(ExpeditionCache.hero) do
        if v.heroid == item.data.hero.id then
            print('v.hpper', v.hpper/ 100)
            LoadingBar_hp:setPercent(v.hpper / 100)
            if v.hpper == 0 then
                Image_dead:show()
            end
            heroin = true
            break
        end
    end
    if not heroin then
        LoadingBar_hp:setPercent(100)
    end
    local Panel_heroicon = g_seekWidgetByName(item, 'Panel_heroicon')
    local gitem = G_ItemAll:icon({configid = item.data.hero.configid, netData = item.data.hero})
    if item.data.item then
        gitem:showhelp()
    end
    Panel_heroicon:addChild(gitem)
    self:addTouchEventListenerWithType(Panel_heroicon, function()
        g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = item.data.hero,item = item.data.item})
    end)
end

function UIExpedHeroList:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_EXPEDITION_ASSISTANCE_LIST_RESP and reader.returncode == 0 then
        self:selectTypeHero(self.listcamp[6])
    end
end


return UIExpedHeroList