local UISupremeRewardList = class("UISupremeRewardList",UIBase)

function UISupremeRewardList:onInit( ... )
    self.csbPath = "res/ccs/UISupremeRewardList.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_44.png",self)
    self.Button_first = g_seekWidgetByName(self._root,"Button_first",handler(self,self.changeType))
    self.Button_first.index = 1
    self.Button_last = g_seekWidgetByName(self._root,"Button_last",handler(self,self.changeType))
    self.Button_last.index = 2

    self.Button_des = g_seekWidgetByName(self._root,"Button_des",handler(self,self.openRule))
    self.btns = {
        self.Button_first,self.Button_last
    }
    self.Panel_first_reward = g_seekWidgetByName(self._root,"Panel_first_reward")
    self.Panel_level_reward = g_seekWidgetByName(self._root,"Panel_level_reward"):hide()

    self.Text_tips_1 = g_seekWidgetByName(self.Panel_first_reward,"Text_tips_1")
    self.ListView_first = g_seekWidgetByName(self.Panel_first_reward,"ListView_first")
    self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item")
    self.isFrist = true
    self.selectPage = 1
    self.Panel_goods_1 = g_seekWidgetByName(self._root,"Panel_goods_1")
    self:changeType({index = self.selectPage})
    self.Text_des_1 = g_seekWidgetByName(self._root,"Text_des_1"):setString(g_getStrById(260))
    self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2"):setString(g_getStrById(534))
    self.Text_tips_2 = g_seekWidgetByName(self._root,"Text_tips_2"):setString(string.format(g_getStrById(2871),g_tab("TAB_Stage",TopCompetitionCache.currank,"s_StageName")))
end

function UISupremeRewardList:changeType(sender)
    if self.isFrist then
    else
        if self.selectPage == sender.index then
            return 
        end
    end

    self.isFrist = false
    self.selectPage = sender.index
    self:updateBtnsState()

    if self.selectPage == 1 then
        self.Text_tips_1:setString(g_getStrById(2928))
        -- self.datas = {}
        -- for i,v in ipairs(g_tabSrc("TAB_Stage")) do
        --     table.insert(self.datas,v)
        -- end
    else
        self.Text_tips_1:setString(g_getStrById(2929))
    end

    self.datas = table.clone(g_tabSrc("TAB_Stage"))
    if self.selectPage == 1 then
        for i,v in ipairs(self.datas) do
            if v.FirstReward == 0 then
                table.remove(self.datas,i)
            end
        end
    end
     table.sort(self.datas, function ( a,b )
            return a.id > b.id
        end )
    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_first, -- 列表
        num = 1, --每行多少列
        datas = self.datas, --所有数据
        item = self.Panel_get_item, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.datas, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    self.ListView_first:stopAllActions()
    self.ListView_first:removeAllChildren()
    g_createListViewItemNew(args)
end

function UISupremeRewardList:updateItem(item)


    local data = item.data
    local Text_4 = g_seekWidgetByName(item,"Text_4"):setString(data.s_StageName)
    local Image_icon = g_seekWidgetByName(item,"Image_icon")
    dump(data.StageIcon)
    g_loadTextureByCode(Image_icon,"res/icon/UISupremeFight/supremefight_".. data.StageIcon ..".png",self)
    local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
    local Panel_goods_1 = self.Panel_goods_1:clone()
    Panel_goods_1:setScale(0.5)
    ListView_reward:pushBackCustomItem(Panel_goods_1)
    if self.selectPage == 1 then
        for i,v in ipairs(g_getRewardByDropId(data.FirstReward)) do
            local nitem = G_ItemAll:icon({configid = v.configid,netData = {configid = v.configid,count = v.netData.count}})
            local Panel_goods_1 = self.Panel_goods_1:clone()
            Panel_goods_1:addChild(nitem)
            -- Panel_goods_1:setPositionX(Panel_goods_1:getPositionX() + 80)
            g_showItemTips(Panel_goods_1,{configid = v.configid})
            ListView_reward:pushBackCustomItem(Panel_goods_1)
        end
    else
        for i,v in ipairs(g_getRewardByDropId(data.StageReward)) do
            local nitem = G_ItemAll:icon({configid = v.configid,netData = {configid = v.configid,count = v.netData.count}})
            local Panel_goods_1 = self.Panel_goods_1:clone()
            Panel_goods_1:addChild(nitem)
            -- Panel_goods_1:setPositionX(Panel_goods_1:getPositionX() + 80)
            g_showItemTips(Panel_goods_1,{configid = v.configid})
            ListView_reward:pushBackCustomItem(Panel_goods_1)
        end
    end    
    
    



end
function UISupremeRewardList:updateBtnsState()
    for i,v in ipairs(self.btns) do
        if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_week"):setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            g_seekWidgetByName(v,"Text_week"):setColor(cc.c3b(242,226,176 ))
		end
    end
end
return UISupremeRewardList