local UIStrongerRefer = class("UIStrongerRefer",UIBase)

function UIStrongerRefer:onInit()
    self.csbPath = "res/ccs/UIStrongerRefer.csb"
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:createView()
end

function UIStrongerRefer:createView()
    self.alllist = {}
    self.allindex = 0
    local index = 0
    for i,v in ipairs(g_tabSrc('TAB_RecommendLineup')) do
        local ehide = false
        for t,b in ipairs(v.u_LineupHero) do
            if table.indexOf(ActivityCache.gethandbookData(),b) then
                ehide = true
                break
            end
        end
        if ehide then
        else
            index = index + 1
            local Panel_hero_show = self.nodes.Panel_hero_show:clone()
            Panel_hero_show.data = v
            Panel_hero_show.itemindex = i
            local Text_hero_group = g_seekWidgetByName(Panel_hero_show, 'Text_hero_group')
            Text_hero_group:setString(v.s_LineupName)
            local Button_look = g_seekWidgetByName(Panel_hero_show, 'Button_look', handler(self, self.showDetails))
            Button_look.data = v
            Button_look.index = i
            Button_look.temp = index
            local Image_unfurl = g_seekWidgetByName(Panel_hero_show, 'Image_unfurl')
            Image_unfurl:hide()
            local ListView_group = g_seekWidgetByName(Panel_hero_show, 'ListView_group')
            local sdata = {}
            for t,b in ipairs(v.u_LineupHero) do
                table.insert(sdata, {id = b, des = v.u_HeroDes[t]})
            end
           
            if #v.u_LineupHero < 5 then
                ListView_group:setPositionX(ListView_group:getPositionX() + ListView_group:getScaleX() * (ListView_group:getContentSize().width - self.nodes.Panel_hero:getContentSize().width * #v.u_LineupHero - 10 * (#v.u_LineupHero - 1)) / 2)
            end
            table.insert(self.alllist, {sdata = sdata, ListView_group = ListView_group})
            self.nodes.ListView_team:pushBackCustomItem(Panel_hero_show)
            self:addReddot(self.__cname, Button_look, -6, -8, HeroCache.reddotStrongerReferType, 1, i)
        end
    end
    self:upTypeBookOneByOne()
    self:showReddot()
end

function UIStrongerRefer:upTypeBookOneByOne()
    self.allindex = self.allindex + 1
    if self.allindex <= #self.alllist then
        local v = self.alllist[self.allindex]
        local args = {
            parentUI = self, -- 父节点
            listView = v.ListView_group, -- 列表
            num = 5, --每行多少列
            datas = v.sdata, --所有数据
            item = self.nodes.Panel_hero, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #v.sdata, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = 10, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            endFunc = handler(self, self.upTypeBookOneByOne),
            showNum = #v.sdata -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
    end
end

function UIStrongerRefer:updateItem(item)
    local localdata = g_tab('TAB_Hero', item.data.id)
    local raceImgs = {
        "common_33.png",
        "common_34.png",
        "common_35.png",
        "common_36.png",
        "common_37.png",
        "common_32.png",
        "common_382.png",
    }
    local Image_type = g_seekWidgetByName(item, 'Image_type')
    Image_type:loadTexture(raceImgs[localdata.HeroRace],1)
    local Image_hero = g_seekWidgetByName(item, 'Image_hero')
    g_loadTextureByCode(Image_hero, 'res/icon/HeroRewardHead/herorewardhead_'.. LocalData.getHeroBaseInfo(item.data.id, localdata.InitialStar).PictureID ..'.png', self)
    local Image_hero_bg = g_seekWidgetByName(item, 'Image_hero_bg')
    g_loadTextureByCode(Image_hero_bg, 'res/icon/HeroQuality/quality_'.. localdata.Quality ..'.png', self)
    local Image_frame = g_seekWidgetByName(item, 'Image_frame')
    g_loadTextureByCode(Image_frame, 'res/icon/HeroQuality/quality_frame_'.. localdata.Quality ..'.png', self)
    local Text_hero_tips = g_seekWidgetByName(item, 'Text_hero_tips')
    Text_hero_tips:setString(item.data.des)
    g_setLabelScale(Text_hero_tips)
    local Image_lock = g_seekWidgetByName(item, 'Image_lock')
    if HandbookCache.getBookvalueByKV(item.data.id, 'getreward') == nil then
        Image_lock:show()
    else
        Image_lock:hide()
    end
    self:addTouchEventListenerWithType(item, function()
        local herodata = LocalData.getHeroBaseInfo(item.data.id)
        g_openDlgWithName("UIHandbook",nil,{single = true, selectRaceType = 1, starMod = herodata, isHide = true, allDatas = {herodata}})
    end)
end

function UIStrongerRefer:showDetails(sender)
    if sender.temp == self.insertIndex then
        self.nodes.ListView_team:removeItem(self.insertIndex)
        if self.insertIndex > 2 then
            self.nodes.ListView_team:jumpToItem(sender.temp - 1, cc.p(0.5,0.5), cc.p(0,0))  
        end
        self.insertIndex = nil
        self.Panel_analysis = nil
    else
        local Panel_analysis = self.nodes.Panel_analysis:clone()
        Panel_analysis.data = sender.data
        Panel_analysis.index = sender.index
        self.Panel_analysis = Panel_analysis
        local Text_tips = g_seekWidgetByName(Panel_analysis, 'Text_tips')
        local tc, tw = g_createRichLabelByCopy(Text_tips, sender.data.s_Tactics)
        local width = math.min(Text_tips:getContentSize().width,tw + 20)
        tc:setContentSize(width,0)
        tc:ignoreContentAdaptWithSize(false)
        tc:formatText()
        self:updateAwardProgress()
        if self.insertIndex then
            self.nodes.ListView_team:removeItem(self.insertIndex)
        end
        self.insertIndex = sender.temp
        self.nodes.ListView_team:insertCustomItem(Panel_analysis,sender.temp)
        if sender.temp > 2 then
            self.nodes.ListView_team:jumpToItem(sender.temp - 1, cc.p(0.5,0.5), cc.p(0,0))    
        end
    end
    for i,v in ipairs(self.nodes.ListView_team:getItems()) do
        if v.itemindex == self.insertIndex then
            g_seekWidgetByName(v, 'Image_unfurl'):show()
        elseif v.itemindex then
            g_seekWidgetByName(v, 'Image_unfurl'):hide()
        end
    end
end

function UIStrongerRefer:updateAwardProgress()
    if self.Panel_analysis then
        local Panel_analysis = self.Panel_analysis
        local sender = self.Panel_analysis
        local havenum = 0
        for i,v in ipairs(sender.data.u_LineupHero) do
            if HandbookCache.getBookvalueByKV(v, 'getreward') ~= nil then
                havenum = havenum + 1
            end
        end
        local Text_shouji_num = g_seekWidgetByName(Panel_analysis, 'Text_shouji_num')
        Text_shouji_num:setString(havenum..'/'..#sender.data.u_reward)
        local LoadingBar_ass = g_seekWidgetByName(Panel_analysis, 'LoadingBar_ass')
        LoadingBar_ass:setPercent(havenum/#sender.data.u_reward*100)
        local ListView_items = g_seekWidgetByName(Panel_analysis, 'ListView_items')
        ListView_items:stopAllActions()
        ListView_items:removeAllChildren()
        local boders = {490, 190, 90, 50, 30}
        dump(sender.data.u_LineupHero)
        local wtsItem = {{}}
        for i,v in ipairs(sender.data.u_reward) do
            table.insert(wtsItem, v)
        end
        local args = {
            parentUI = self, -- 父节点
            listView = ListView_items, -- 列表
            num = #wtsItem, --每行多少列
            datas = wtsItem, --所有数据
            item = self.nodes.Panel_item_1, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateAwardItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #wtsItem, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = boders[#sender.data.u_LineupHero], -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = false, -- 是否要动画
            showNum = #wtsItem -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
    end
end

function UIStrongerRefer:updateAwardItem(item)
    if item.index == 1 then
        item:removeAllChildren()
    else
        local sender = self.Panel_analysis
        local havenum = 0
        for i,v in ipairs(sender.data.u_LineupHero) do
            if HandbookCache.getBookvalueByKV(v, 'getreward') ~= nil then
                havenum = havenum + 1
            end
        end
        if item.index == #item.allDatas then
            item:setScale(1.25)
        end
        local recommend = HeroCache.recommendHero[sender.index]
        local Panel_item = item
        local awardindex = item.index - 1
        Panel_item:setTouchEnabled(false)
        Panel_item.pos = awardindex
        Panel_item.aindex = sender.index
        local drop = g_getRewardByDropId(sender.data.u_reward[awardindex][2])
        local Image_item_bg = g_seekWidgetByName(Panel_item, 'Image_item_bg')
        Image_item_bg:loadTexture("quality_bg_" ..  g_tab("TAB_Item", drop[1].itemId, 'Quality')  .. ".png",1)
        local Image_item = g_seekWidgetByName(Panel_item, 'Image_item')
        g_loadTextureByCode(Image_item,"res/icon/Item/item_"..g_tab("TAB_Item", drop[1].itemId, 'Icon')..".png",self)
        local Text_item_num = g_seekWidgetByName(Panel_item, 'Text_item_num')
        Text_item_num:setString(drop[1].itemNum)
        local Image_light = g_seekWidgetByName(Panel_item, 'Image_light'):hide()
        local Image_black = g_seekWidgetByName(Panel_item, 'Image_black'):hide()
        if g_isFinishByIndex(recommend, awardindex) then
            Image_black:show()
        elseif havenum >= sender.data.u_reward[awardindex][1] then
            Image_light:show()
            self:addReddot(self.__cname, Panel_item, -6, -8, HeroCache.reddotStrongerReferType, 1, i, nil, 'noinsert')
            if Panel_item.imagePush then
                Panel_item.imagePush:setScale(1.8)
            end
            self:addTouchEventListenerWithType(Panel_item, handler(self, self.getRecommendAward))
        end
    end
end

function UIStrongerRefer:getRecommendAward(sender)
    local reader = hero_pb.MSG_HERO_RECOMMEND_GETAWARD_REQ()
    reader.index = sender.aindex
    reader.pos = sender.pos
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_RECOMMEND_GETAWARD_REQ, reader)
end

function UIStrongerRefer:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_HERO_RECOMMEND_GETAWARD_RESP and reader.returncode == 0 then
        g_award(reader)
        self:updateAwardProgress()
    end
end

return UIStrongerRefer