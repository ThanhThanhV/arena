local UISupremeReward = class("UISupremeReward",UIBase)

function UISupremeReward:onInit( ... )
    self.csbPath = "res/ccs/UISupremeReward.csb"
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_67.png",self)
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Button_des = g_seekWidgetByName(self._root,"Button_des",function ()
        g_openDlgWithName("UIRule", nil, {83})
    end)
    self:drawFristUI()
end

function UISupremeReward:drawFristUI()
    local datas = {}
    for i,v in ipairs(g_tabSrc('TAB_StagePreliminaryAch')) do
        table.insert(datas, v)
    end
    table.sort( datas, function(a, b) 
        local cana = 0
        local finaa = 0
        if a.Type == 1 and g_isFinishByIndex(TopCompetitionCache.winmark, a.Pos) then
            finaa = 1
        elseif a.Type == 2 and g_isFinishByIndex(TopCompetitionCache.rankingmark, a.Pos) then
            finaa = 1
        end
        if a.Type == 1 and not g_isFinishByIndex(TopCompetitionCache.winmark, a.Pos) and TopCompetitionCache.winnum >= a.Param then
            cana = 1
        elseif a.Type == 2 and  not g_isFinishByIndex(TopCompetitionCache.rankingmark, a.Pos) and TopCompetitionCache.maxrank > 0 and TopCompetitionCache.maxrank <= a.Param then
            cana = 1
        end
        local canb = 0
        local finab = 0
        if b.Type == 1 and g_isFinishByIndex(TopCompetitionCache.winmark, b.Pos) then
            finab = 1
        elseif b.Type == 2 and g_isFinishByIndex(TopCompetitionCache.rankingmark, b.Pos) then
            finab = 1
        end
        if b.Type == 1 and not g_isFinishByIndex(TopCompetitionCache.winmark, b.Pos) and TopCompetitionCache.winnum >= b.Param then
            canb = 1
        elseif b.Type == 2 and  not g_isFinishByIndex(TopCompetitionCache.rankingmark, b.Pos) and TopCompetitionCache.maxrank > 0 and TopCompetitionCache.maxrank <= b.Param then
            canb = 1
        end
        if cana ~= canb then
            return cana > canb 
        end
        if finaa ~= finab then
            return finaa < finab
        end
        if a.Type ~= b.Type then
            return a.Type < b.Type
        end
        if a.Pos ~= b.Pos then
            return a.Pos < b.Pos
        end
    end)
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_second, -- 列表
        num = 1, --每行多少列
        datas = datas, --所有数据
        item = self.nodes.Panel_get_item, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #datas, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 8 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end 

function UISupremeReward:updateItem(item)
    local Text_chapter = g_seekWidgetByName(item, 'Text_chapter')
    local Button_goto = g_seekWidgetByName(item, 'Button_goto'):hide()
    local Button_get = g_seekWidgetByName(item, 'Button_get', handler(self, self.btnget))
    local Text_get = g_seekWidgetByName(item, 'Text_get')
    local Image_got = g_seekWidgetByName(item, 'Image_gots'):hide()
    Button_get.data = item.data
    g_gray(Button_get)
    if item.data.Type == 1 then
        -- if TopCompetitionCache.winnum >= item.data.Param then
        --     Text_chapter:setString(item.data.s_Describe..string.format(g_getStrById(1108),  1, 1))
        -- else
        --     Text_chapter:setString(item.data.s_Describe..string.format(g_getStrById(1108),  0, 1))
        -- end
        Text_chapter:setString(item.data.s_Describe..string.format(g_getStrById(1108),  TopCompetitionCache.winnum, item.data.Param))
        if g_isFinishByIndex(TopCompetitionCache.winmark, item.data.Pos) then
            Button_get:hide()
            Image_got:show()
        elseif TopCompetitionCache.winnum >= item.data.Param then
            g_disGray(Button_get)
        end
    else
        if TopCompetitionCache.maxrank > 0 and TopCompetitionCache.maxrank <= item.data.Param then
            Text_chapter:setString(item.data.s_Describe..string.format(g_getStrById(1108),  1, 1))
        else
            Text_chapter:setString(item.data.s_Describe..string.format(g_getStrById(1108),  0, 1))
        end
         if g_isFinishByIndex(TopCompetitionCache.rankingmark, item.data.Pos) then
             Button_get:hide()
            Image_got:show()
        elseif TopCompetitionCache.maxrank > 0 and TopCompetitionCache.maxrank <= item.data.Param then
            g_disGray(Button_get)
        end
    end
    local ListView_reward = g_seekWidgetByName(item, 'ListView_reward')
    -- for i,v in ipairs(item.data.u_Reward) do
        local v = item.data.u_Reward
        local item = G_ItemAll:icon({configid = v[1], netData = {count = v[2]}})
        local Panel_goods = self.nodes.Panel_goods:clone()
        Panel_goods:addChild(item)
        g_showItemTips(Panel_goods, {configid = v[1], netData = {count = v[2]}})
        ListView_reward:pushBackCustomItem(Panel_goods)
    -- end
end

function UISupremeReward:btnget(sender)
    local reader = topcompetition_pb.MSG_TOPCOMPETITION_ACHREWARD_REQ()
    reader.type = sender.data.Type
    reader.pos = sender.data.Pos
    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_ACHREWARD_REQ, reader)
end

function UISupremeReward:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_TOPCOMPETITION_ACHREWARD_RESP and reader.returncode == 0 then
        g_award(reader)
        self:drawFristUI()
    end
end

return UISupremeReward

