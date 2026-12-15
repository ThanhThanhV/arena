local UIAllHeroRewardList = class("UIAllHeroRewardList",UIBase)

function UIAllHeroRewardList:onInit( ... )
    self.csbPath = "res/ccs/UIAllHeroRewardList.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_PERCENTAGE_REQ)
    self.Button_first = g_seekWidgetByName(self._root,"Button_first",handler(self,self.changeType))
    self.Button_last = g_seekWidgetByName(self._root,"Button_last",handler(self,self.changeType))
    self.btns = {}
    self.Button_first.index = 1
    self.Button_last.index = 2
    table.insert( self.btns, self.Button_first )
    table.insert( self.btns, self.Button_last )
    self.Panel_first_reward = g_seekWidgetByName(self._root,"Panel_first_reward")
    self.Panel_last_reward = g_seekWidgetByName(self._root,"Panel_last_reward")
    self.ListView_first = g_seekWidgetByName(self.Panel_first_reward,"ListView_first")
    self.ListView_last = g_seekWidgetByName(self.Panel_last_reward,"ListView_first")
    
    self.Panel_get_item_frist = g_seekWidgetByName(self.Panel_first_reward,"Panel_get_item")
    self.Panel_get_item_last = g_seekWidgetByName(self.Panel_last_reward,"Panel_get_item")


    self.Text_num_1 = g_seekWidgetByName(self.Panel_last_reward,"Text_num_1 ")
    self.ListView_mine_reward = g_seekWidgetByName(self.Panel_last_reward,"ListView_mine_reward ")
    self.Text_your_level = g_seekWidgetByName(self.Panel_last_reward,"Text_your_level  ")
    -- self.Text_num_1 = g_seekWidgetByName(self.Panel_last_reward,"Text_num_1 ")

    local yourdata = g_tab("TAB_NationalArena",CompetitionCache.getMyRank())
    self.nodes.Text_your_level:setString(yourdata.s_Name)
    self.selectPage = 1
    self.isFrist = true
    self:changeType({index = self.selectPage})
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_51.png",self)
    -- CompetitionCache.percentage = math.random( 100,10000 )
    
    -- self:setMy()
end

function UIAllHeroRewardList:setMy( ... )
    local myData = {}
    print(CompetitionCache.percentage)
    local percentage = math.min(CompetitionCache.percentage,100)
    for i,v in ipairs(g_tabSrc("TAB_NationalReward")) do
        if v.u_Exceed[2] >= percentage and v.u_Exceed[1] <= percentage  then
           myData = v
        end
    end
    local num =  myData.u_Exceed[2] .."%"
    local num2 = myData.u_Exceed[1] .."%"
    if myData.u_Exceed[1] == 0 then
        self.nodes.Text_num_1:setString(num)
    else
        self.nodes.Text_num_1:setString(num2.."~"..num)    
    end
    local award = g_getRewardByDropId(myData.ExceedDropid)
    for i,v in ipairs(award) do
        local goods = self.nodes.Panel_goods_1:clone()
        local goosdata = {}
        goosdata.configid = v.configid
        goosdata.count = v.itemNum
        local nitem = G_ItemAll:icon({configid = v.configid,netData = goosdata})
        goods:addChild(nitem)
        g_showItemTips(goods,{configid = v.configid})
        self.nodes.ListView_mine_reward:pushBackCustomItem(goods)
    end
end
function UIAllHeroRewardList:updatePageBtns()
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
function UIAllHeroRewardList:changeType(sender)
    if self.isFrist then
    else
        if sender.index == self.selectPage then
            return 
        end
    end
    self.isFrist = false
    self.selectPage = sender.index
    self:updatePageBtns()
    if sender.index == 1 then
        self.Panel_first_reward:show()
        self.Panel_last_reward:hide()
        local data = {}
        for i,v in ipairs(g_tabSrc("TAB_NationalArena")) do
            if v.RankDropid ~= 0 then
                table.insert(data,v )
            end
        end
        table.sort( data,function(a,b)
            return a.id <b.id
        end )
        local args = {
            parentUI = self, -- 父节点
            listView = self.ListView_first, -- 列表
            num = 1, --每行多少列
            datas = data, --所有数据
            item = self.Panel_get_item_frist, -- 需要多次创建的控件
            updateFunc = handler(self,self.setItemsFrist), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #data, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = #data -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        self.ListView_first:stopAllActions()
        self.ListView_first:removeAllChildren()
        g_createListViewItemNew(args)
    else
        self.Panel_first_reward:hide()
        self.Panel_last_reward:show()
        dump(tolua.isnull(self.Panel_get_item_last))
        local data = g_tabSrc("TAB_NationalReward")
        local args = {
            parentUI = self, -- 父节点
            listView = self.ListView_last, -- 列表
            num = 1, --每行多少列
            datas = data, --所有数据
            item = self.Panel_get_item_last, -- 需要多次创建的控件
            updateFunc = handler(self,self.setItemsLast), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #data, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = #data-- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        self.ListView_last:stopAllActions()
        self.ListView_last:removeAllChildren()
        g_createListViewItemNew(args)
    end
    
end

function UIAllHeroRewardList:setItemsFrist(item )
    local data = item.data
    local Text_4 = g_seekWidgetByName(item,"Text_4")
    local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
    -- local Panel_goods_1 = g_seekWidgetByName(item,"Panel_goods_1")
    local Image_icon = g_seekWidgetByName(item,"Image_icon")
    g_loadTextureByCode(Image_icon,"res/icon/UIAllHeroFight/allherofight_"..data.ShowPic..".png",self)
    Text_4:setString(data.s_Name)
    local award = g_getRewardByDropId(data.RankDropid)
    for i,v in ipairs(award) do
        local goods = self.nodes.Panel_goods_1:clone()
        local goosdata = {}
        goosdata.configid = v.configid
        goosdata.count = v.itemNum
        local nitem = G_ItemAll:icon({configid = v.configid,netData = goosdata})
        goods:addChild(nitem)
        g_showItemTips(goods,{configid = v.configid})
        ListView_reward:pushBackCustomItem(goods)
    end
end
function UIAllHeroRewardList:setItemsLast(item )
    local data = item.data
    local Text_4 = g_seekWidgetByName(item,"Text_4")
    local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
    local Panel_goods_2 = g_seekWidgetByName(item,"Panel_goods_1")

    local num = data.u_Exceed[2] .."%"
    local num2 = data.u_Exceed[1] .."%"
    if data.u_Exceed[1] == 1 then
        Text_4:setString(num)
    else
        Text_4:setString(num2.."~"..num)    
    end
    local award = g_getRewardByDropId(data.ExceedDropid)
    for i,v in ipairs(award) do
        local goods = self.nodes.Panel_goods_1:clone()
        local goosdata = {}
        goosdata.configid = v.configid
        goosdata.count = v.itemNum
        local nitem = G_ItemAll:icon({configid = v.configid,netData = goosdata})
        goods:addChild(nitem)
        g_showItemTips(goods,{configid = v.configid})
        ListView_reward:pushBackCustomItem(goods)
    end
end

function UIAllHeroRewardList:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_COMPETITION_PERCENTAGE_RESP then    
        if reader.returncode == 0 then
            printLog(reader)
            if reader.percentage == 0 then
                reader.percentage = 100
            end
            CompetitionCache.percentage = reader.percentage
            self:setMy()
        end 
    end
end
return UIAllHeroRewardList