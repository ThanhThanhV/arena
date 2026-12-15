local UIAllHeroList = class("UIAllHeroList",UIBase)

function UIAllHeroList:onInit( ... )
    self.csbPath = "res/ccs/UIAllHeroList.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.btns = {}
    for i = 1, 7 do
        local btn = g_seekWidgetByName(self._root,"Button_camp_"..(i-1),handler(self,self.changeType))
        btn.index = i
        table.insert( self.btns,btn )
    end
    self.selectPage = 6
    self.isFrist = true
    self.ListView_commodity = g_seekWidgetByName(self._root,"ListView_commodity")
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_154.png",self)
    self:changeType({index = 6})
end

function UIAllHeroList:changeType(sender)
    if self.isFrist then
    else
        if sender.index == self.selectPage then
            return 
        end
    end
    self.isFrist = false
    self.selectPage = sender.index
    self:updatePageBtns()
    local data = {}
    if sender.index ~= 6 then
        for i,v in ipairs(g_tabSrc("TAB_NationalHero")) do
            local heroItem = g_tab("TAB_Item",v.Heroid)
            if heroItem.HeroRace == sender.index and v.Rank == CompetitionCache.getMyRank() and not table.indexOf(ActivityCache.gethandbookData(), v.Heroid) then
                table.insert( data,v )
            end
        end
    else
        for i,v in ipairs(g_tabSrc("TAB_NationalHero")) do
            local heroItem = g_tab("TAB_Item",v.Heroid)
            if  v.Rank == CompetitionCache.getMyRank() and not table.indexOf(ActivityCache.gethandbookData(), v.Heroid) then
                table.insert( data,v )
            end
        end
    end
    table.sort( data,function(a,b)
        return a.id >b.id
    end )
    dump(data)
    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_commodity, -- 列表
        num = 5, --每行多少列
        datas = data, --所有数据
        item = self.nodes.Panel_57, -- 需要多次创建的控件
        updateFunc = handler(self,self.setItems), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #data, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = #data -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    self.ListView_commodity:stopAllActions()
    self.ListView_commodity:removeAllChildren()
    g_createListViewItemNew(args)
end

function UIAllHeroList:setItems(item)
    local data = item.data
    local hero = {}
    hero.configid = data.Heroid
    hero.star = data.HeroStar
    hero.lv = data.HeroLv
    item.heroData = hero
    local nitem = G_ItemAll:icon({configid = data.Heroid,netData = hero})
    item:addChild(nitem)
    item.nitem = nitem
    UIBase:addTouchEventListenerWithType(item,handler(self,self.lookHero))
end

function UIAllHeroList:lookHero(sender)
    local reader = competition_pb.MSG_COMPETITION_HERO_REQ()
    reader.heroid = sender.heroData.configid
    reader.score = CompetitionCache.score
    NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_HERO_REQ,reader)
end

function UIAllHeroList:updatePageBtns()
	for i,v in ipairs(self.btns) do
		if i == self.selectPage then
			v:setBright(false)
			g_seekWidgetByName(v,"Text_week"):setColor(cc.c3b(113,49,11))
		else
			v:setBright(true)
			g_seekWidgetByName(v,"Text_week"):setColor(cc.c3b(242,226,176))
		end
	end
end
function UIAllHeroList:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_COMPETITION_HERO_RESP then
        g_openDlgWithName("UIAllHeroMessage",DlgManager._border)
    end
end
return UIAllHeroList