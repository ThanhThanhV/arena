local UIMyHeroFollowerRankList = class("UIMyHeroFollowerRankList", UIBase)

function UIMyHeroFollowerRankList:onInit()
    self.csbPath = "res/ccs/UIMyHeroFollowerRankList.csb"
    self:createNode()
    self.data = self._args.data
    dump(self.data)
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.Image_no_list = g_seekWidgetByName(self._root, "Image_no_list")
    self.ListView_rank = g_seekWidgetByName(self._root, "ListView_rank")
    self.Panel_guild_my = g_seekWidgetByName(self._root, "Panel_guild_my")
    self.Text_rank_all_my = g_seekWidgetByName(self.Panel_guild_my, "Text_rank_all_my")
    self.Panel_rank_show = g_seekWidgetByName(self._root, "Panel_rank_show")

    -- 判断自己是否是塔主
    self.isTop = {}
    if next(self.data) then
        self.Image_no_list:hide()
        table.sort(self.data, function(a, b)
            return a.fight > b.fight
        end)
        table.foreach(self.data,function (i,v)
            if v.playerid == g_player.id then
                self.isTop = v
            end
        end)
        self:createList()
    else
        self.Image_no_list:show()
    end
    self:updateMyinfo()
end

function UIMyHeroFollowerRankList:updateMyinfo()
    local Text_rank_hero_name = g_seekWidgetByName(self.Panel_guild_my, "Text_rank_hero_name")
    local Text_rankpower_my_num = g_seekWidgetByName(self.Panel_guild_my, "Text_rankpower_my_num")
    local Text_rank_my_name = g_seekWidgetByName(self.Panel_guild_my, "Text_rank_my_name")
    local Text_no_my = g_seekWidgetByName(self.Panel_guild_my, "Text_no_my")
    local Image_rankpower_my = g_seekWidgetByName(self.Panel_guild_my, "Image_rankpower_my")
    local Image_rankhead_my = g_seekWidgetByName(self.Panel_guild_my, "Image_rankhead_my")
    dump(self.isTop)

    if next(self.isTop) then
        Text_no_my:hide()
        Text_rank_hero_name:setString(g_tab("TAB_Hero", self.isTop.configid, "s_Name"))
        Text_rankpower_my_num:setString(self.isTop.fight)
        Text_rank_my_name:setString(g_player.name)
        local nitem = G_ItemAll:icon({ configid = self.isTop.configid, netData = self.isTop })
        Image_rankhead_my:removeAllChildren()
        Image_rankhead_my:addChild(nitem)
    else
        Text_no_my:show()
        Text_rank_my_name:hide()
        Text_rankpower_my_num:hide()
        Image_rankpower_my:hide()
        Text_rank_hero_name:hide()
        Image_rankhead_my:hide()
    end
end
function UIMyHeroFollowerRankList:createList()
    if self.data then
        self.Image_no_list:hide()
        self.index = 0
        local args = {
            parentUI = self, -- 父节点
            listView = self.ListView_rank, -- 列表
            num = 1, --每行多少列
            datas = self.data, --所有数据
            item = self.Panel_rank_show, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateitem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #self.data, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
        
    else
        self.Image_no_list:show()
    end
end

function UIMyHeroFollowerRankList:lookHero(sender)
    -- local reader = hero_pb.MSG_HERO_ATTENDANT_INFO_REQ()
    -- reader.serverid = sender.data.serverid
    -- reader.playerid = sender.data.playerid
    -- reader.hero_id = sender.data.hero_id
    -- NetWorkManager.sendMsg(msg_pb.MSGID_HERO_ATTENDANT_INFO_REQ, reader)
    g_look_all_hero({id = sender.data.playerid,serverinstance = sender.data.instance,heroid = sender.data.hero_id})
end

function UIMyHeroFollowerRankList:updateitem(item)
    local data = item.data
    local Text_rank_name = g_seekWidgetByName(item, "Text_rank_name")
    local Text_rank_all = g_seekWidgetByName(item, "Text_rank_all")
    local Text_hero_name = g_seekWidgetByName(item, "Text_hero_name")
    local Text_rankpower_num = g_seekWidgetByName(item, "Text_rankpower_num")
    local Image_rankhead = g_seekWidgetByName(item, "Image_rankhead",handler(self,self.lookHero))
    -- Image_rankhead.data = { serverid = data.srvinfo.serverid, playerid = data.playerid, hero_id = data.heroid }
    Image_rankhead.data = { serverid = data.srvinfo.serverid, playerid = data.playerid, hero_id = data.heroid ,instance = data.srvinfo.instance}
    Text_rank_name:setString(g_name_decode( data.name))
    if item.index == 1 then
        Text_rank_all:setString(g_getStrById(4080))
        if g_player.id == data.playerid then
            self.Text_rank_all_my:setString(g_getStrById(4080))
        end
    else
        Text_rank_all:setString(g_getStrById(4081)..item.index)
        if g_player.id == data.playerid then
            self.Text_rank_all_my:setString(g_getStrById(4081)..item.index)
        end
    end
    Text_hero_name:setString(g_tab("TAB_Hero", data.configid, "s_Name"))
    Text_rankpower_num:setString(data.fight)

    local nitem = G_ItemAll:icon({ configid = data.configid, netData = data })
    Image_rankhead:removeAllChildren()
    Image_rankhead:addChild(nitem)

end
function UIMyHeroFollowerRankList:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_HERO_ATTENDANT_INFO_RESP then
        if reader.returncode == 0 then
            local herodata = HeroCache.copyReaderData(reader.hero)
            -- 玩家道具
            local items = {}
            for i, v in ipairs(reader.item) do
                local data    = {}
                data.id       = v.id
                data.configid = v.configid
                data.count    = v.count
                data.heroid   = v.heroid
                data.prop     = {}
                if v.score then
                    data.score = v.score
                end
                for k, m in ipairs(v.prop) do
                    local tempData = {}
                    tempData.id = m.id
                    tempData.value = m.value
                    table.insert(data.prop, tempData)
                end
                data.skill = {}
                for k, m in ipairs(v.skill) do
                    table.insert(data.skill, m)
                end
                data.ready_prop = {}
                for k, m in ipairs(v.ready_prop) do
                    local tempData = {}
                    tempData.id = m.id
                    tempData.value = m.value
                    table.insert(data.ready_prop, tempData)
                end
                data.ready_skill = {}
                for k, m in ipairs(v.ready_skill) do
                    table.insert(data.ready_skill, m)
                end
                table.insert(items, data)
            end
            -- 玩家塔罗牌
            local totems = {}
            for i, v in ipairs(reader.totem) do
                local totem = {}
                totem.configid = v.configid
                totem.lv = v.lv
                totem.grade = v.grade
                totem.heroid = v.heroid
                table.insert(totems, totem)
            end
            -- 玩家专属
            local exclusives = {}
            for i, v in ipairs(reader.exclusives) do
                local exclusive = {}
                exclusive.id =v.id
                exclusive.configid =v.configid
                exclusive.heroid =v.heroid
                exclusive.level =v.level
                exclusive.grade =v.grade
                table.insert(exclusives, exclusive)
            end
            g_openDlgWithName("UISpaceHeroMessage", DlgManager._ui,{ heroData = herodata, item = items, totem = totems, exclusive = exclusives })
        end
    end

end

return UIMyHeroFollowerRankList
