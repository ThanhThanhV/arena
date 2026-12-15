
local UISupremeRedBag = class("UISupremeRedBag",UIBase)

function UISupremeRedBag:onInit()
    self.csbPath = "res/ccs/UISupremeRedBag.csb"
    self:createNode()
    self.nodes.Panel_no_bag:hide()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self.btns = {self.nodes.Button_rob, self.nodes.Button_record}
    self.nodes.Panel_record:hide()
    for i,v in ipairs(self.btns) do
        v.selectPage = i
        self:addTouchEventListenerWithType(v, handler(self, self.changeType))
    end
    self.packpanel = {self.nodes.Panel_redbag_one, self.nodes.Panel_redbag_two, self.nodes.Panel_redbag_three}
    for i,v in ipairs(self.packpanel) do
        v:hide()
    end
    self.nodes.Panel_open_effect:setTouchEnabled(false)
    
    self.packindex3 = 1000000000
    self.packmap3 = {{1, 2, 3}, {2, 3, 1}, {3, 1, 2}}
    self.packindex2 = 1000000001
    self.packmap2 = {{1, 2}, {2, 1}}
    self:changeType(self.nodes.Button_rob)
end

function UISupremeRedBag:changeType(sender)
    self.changeType = sender
    self.selectPage = sender.selectPage
    if sender == self.nodes.Button_rob then
        self.nodes.Panel_record:hide()
        self.nodes.Panel_no_bag:hide()
        self:delayFunc(function ()
            -- self:showPacklist()
            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_LIST_REQ)
        end, 0.2)
        
        -- NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_LIST_REQ)
    elseif sender == self.nodes.Button_record then
        self:showRecords()
        self.nodes.Panel_record:show()
    end
    self:updateBtnsState()
end

function UISupremeRedBag:updateBtnsState()
    for i,v in ipairs(self.btns) do
        if i == self.selectPage then
            v:setBright(false)
            v:getChildren()[1]:setColor(cc.c3b(113,49,11))
        else
            v:setBright(true)
            v:getChildren()[1]:setColor(cc.c3b(242,226,176))
        end
    end
end

function UISupremeRedBag:showPacklist()
    if #TopCompetitionCache.final.awdlist > 0 then
        local panel = self.packpanel[#TopCompetitionCache.final.awdlist]
        panel:show()
        self.nowpanel = panel
        print('#TopCompetitionCache.final.awdlist', #TopCompetitionCache.final.awdlist)
        for i,v in ipairs(TopCompetitionCache.final.awdlist) do
            print('Image_redbag_'..i)
            local redpak = g_seekWidgetByName(panel, 'Image_redbag_'..i)
            local Text_des = g_seekWidgetByName(redpak, 'Text_des')
            if not redpak.copy_text then
                redpak.copy_text = g_createRichLabelByCopy(Text_des, '')
                 redpak.copy_text:setContentSize(Text_des:getContentSize().width,0)
                 redpak.copy_text:ignoreContentAdaptWithSize(false)
                 redpak.copy_text:formatText()
                 redpak.copy_text:setScale(Text_des:getScale())
            end
            redpak.copy_text:setString(string.format(g_getStrById(3122), v.playername, v.season, g_getStrById(3124 + v.rank - 1)))
            local Image_after_get = g_seekWidgetByName(redpak, 'Image_after_get'):hide()
            redpak.rewardid = v.rewardid
            redpak.data = v
            redpak.index = i
            -- self:addTouchEventListenerWithType(redpak, handler(self, self.openpack))
            redpak:addTouchEventListener(handler(self,self.touchBgPanels))
        end
        -- self:updatePackview()
        self:playDefault()
    end
end

function UISupremeRedBag:playDefault()
    self._playactin = true
    self._nowaction = 'you_action'
    self._actions:play(self._nowaction,false)
    self.packindex3 = self.packindex3 - 1
    self.packindex2 = self.packindex2 - 1
end

function UISupremeRedBag:touchBgPanels(sender,_type)
    print('sender,_type', sender,_type)
    if _type == TOUCH_EVENT_BEGAN then
        self._touchmove = nil
        sender.initTouchPos = sender:getTouchBeganPosition()
    elseif _type == TOUCH_EVENT_MOVED then
        self._touchmove = true
        local touchPos = sender:getTouchMovePosition()
        if math.abs(touchPos.x - sender.initTouchPos.x) < 8  then
            return
        end
        if self._playactin  then
            return
        end
        
        if #TopCompetitionCache.final.awdlist > 1 then
            if touchPos.x > sender.initTouchPos.x then
                self:playYouAction()
            else
                self:playZuoAction()
            end
        end
    elseif _type == TOUCH_EVENT_ENDED then
        if not self._touchmove then
            if #TopCompetitionCache.final.awdlist == 1 then
                self:openpack(sender)
            else
                if sender.index == 2 then
                    self:openpack(sender)
                else
                    if #TopCompetitionCache.final.awdlist == 2 then
                        if self._nowaction == 'zuo_action' then
                            self:playZuoAction()
                        else
                            self:playYouAction()
                        end
                    else
                        if sender.index == 1 then
                            if self._nowaction == 'zuo_action' then
                                self:playZuoAction()
                            else
                                self:playYouAction()
                            end
                        else
                            if self._nowaction == 'zuo_action' then
                                self:playYouAction()
                            else
                                self:playZuoAction()
                            end
                        end
                    end
                end
            end
        end
    elseif _type == TOUCH_EVENT_CANCELED then
        
    end
end

function UISupremeRedBag:playZuoAction()
    self._playactin = true
    if self._nowaction == 'you_action' then
        self.packindex3 = self.packindex3 + 2
        self.packindex2 = self.packindex2 + 2
    else
        self.packindex3 = self.packindex3 + 1
        self.packindex2 = self.packindex2 + 1
    end
    self._nowaction = 'zuo_action'
    self._actions:play(self._nowaction,false)
end

function UISupremeRedBag:playYouAction()
    self._playactin = true
    if self._nowaction == 'zou_action' then
        self.packindex3 = self.packindex3 + 1
        self.packindex2 = self.packindex2 - 1
    else
        self.packindex3 = self.packindex3 - 2
        self.packindex2 = self.packindex2 - 1
    end
    self._nowaction = 'you_action'
    self._actions:play(self._nowaction,false)
end

function UISupremeRedBag:updatePackview()
    -- self.packindex3 = 1
    -- self.packmap3 = {{1, 2, 3}, {2, 3, 1}, {3, 1, 2}}
    -- self.packindex2 = 1
    -- self.packmap2 = {{1, 2}, {2, 1}}
    if #TopCompetitionCache.final.awdlist > 1 then
        for i,d in ipairs(TopCompetitionCache.final.awdlist) do
            local v
            if #TopCompetitionCache.final.awdlist == 2 then
                local p = self.packmap2[self.packindex2%2 + 1]
                v = TopCompetitionCache.final.awdlist[p[i]]
            else
                 local p = self.packmap3[self.packindex3%3 + 1]
                v = TopCompetitionCache.final.awdlist[p[i]]
            end
            print(i, v.playername)
            local redpak = g_seekWidgetByName(self.nowpanel, 'Image_redbag_'..i)
            local Image_after_get = g_seekWidgetByName(redpak, 'Image_after_get'):hide()
            if TopCompetitionCache.final.awdmambers then
                local packmenb = TopCompetitionCache.final.awdmambers[v.rewardid]
                if packmenb then
                    for j,k in ipairs(packmenb) do
                        if k.playerid == g_player.id then
                            Image_after_get:show()
                        end
                    end
                end
            end
            redpak.data = v
            redpak.rewardid = v.rewardid
            redpak.isaward = nil
            redpak.copy_text:setString(string.format(g_getStrById(3122), v.playername, v.season, g_getStrById(3124 + v.rank - 1)))
        end
    end
end

function UISupremeRedBag:actionsCallBackEventBase(frame)
    local eventName = frame:getEvent()  
    print('frame:getEvent()  ', frame:getEvent()  )
    if eventName == 'change' then
        self:updatePackview()
         if #TopCompetitionCache.final.awdlist > 1 then
            g_seekWidgetByName(self.nowpanel, 'Image_redbag_'..2):setZOrder(1)
        end
        
    elseif eventName == 'end' then
        if #TopCompetitionCache.final.awdlist > 1 then
            g_seekWidgetByName(self.nowpanel, 'Image_redbag_'..2):setZOrder(0)
        end
        self:updatePacklist()
        self._playactin = nil
        
    end
end

function UISupremeRedBag:openpack(sender)
    dump(sender.data)
    if sender.isaward then
        return g_showTipsById(3121)
    end
    local reader = topcompetition_pb.MSG_TOPCOMPETITION_FINAL_REWARD_REQ()
    reader.rewardid = sender.rewardid
    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_REQ, reader)
end

function UISupremeRedBag:updatePacklist()
    print('--------------')
    print('--------------')
    if #TopCompetitionCache.final.awdlist > 0 then
        local panel = self.packpanel[#TopCompetitionCache.final.awdlist]
        for i=1,#TopCompetitionCache.final.awdlist do
            local redpak = g_seekWidgetByName(panel, 'Image_redbag_'..i)
            print('i, redpak.rewardid,redpak.index', i, redpak.rewardid,redpak.index)
            if TopCompetitionCache.final.awdmambers then
                local packmenb = TopCompetitionCache.final.awdmambers[redpak.rewardid]
                if packmenb then
                    for j,k in ipairs(packmenb) do
                        print(j,k)
                        if k.playerid == g_player.id then
                            -- if #TopCompetitionCache.final.awdlist == 1 then
                            --     local Image_after_get = g_seekWidgetByName(redpak, 'Image_after_get'):show()
                            -- elseif redpak.index == 2 then
                                local Image_after_get = g_seekWidgetByName(redpak, 'Image_after_get'):show()
                            -- end
                            redpak.isaward = true
                            break
                        end
                    end
                end
            end
        end
    end
end

function UISupremeRedBag:showRecords()
    local records = {}
    for k,mebs in pairs(TopCompetitionCache.final.awdmambers) do
        for i,v in ipairs(mebs) do
            table.insert(records, v)
        end
    end
    table.sort( records, function(a, b)
        if a.createtime ~= b.createtime then
            return a.createtime > b.createtime
        end
    end )
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_record, -- 列表
        num = 1, --每行多少列
        datas = records, --所有数据
        item = self.nodes.Panel_player, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateRecordsItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #records, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = #records -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    if #records == 0 then
        self.nodes.Panel_no_bag:show()
        self.nodes.Panel_no_bag:setZOrder(1)
    else
        self.nodes.Panel_no_bag:hide()
    end
    g_createListViewItemNew(args)
end

function UISupremeRedBag:updateRecordsItem(item)
    local Image_hero = g_seekWidgetByName(item, 'Image_hero')
    g_setPlayerIcon(self,Image_hero,item.data.headid,item.data.headframe,nil,item.data.lv)
    local Text_who = g_seekWidgetByName(item, 'Text_who')
    -- Text_who:setString()
    g_createRichLabelByCopy(Text_who, string.format(g_getStrById(2952), item.data.playername))
    local Text_time = g_seekWidgetByName(item, 'Text_time')
    local timeDa = os.date("*t",item.data.createtime)
    local timeStr = string.format("%d-%d-%0d %0d:%02d:%02d",timeDa.year,timeDa.month,timeDa.day,timeDa.hour,timeDa.min,timeDa.sec)
    Text_time:setString(timeStr)
    local u_Reward = g_tab('TAB_StageFinReward', item.data.configid, 'u_Reward')
    local Image_icon = g_seekWidgetByName(item, 'Image_icon')
    g_loadTextureByCode(Image_icon,"res/icon/Item/item_"..g_tab("TAB_Item",u_Reward[1][1],"Icon")..".png",self)
    local Text_num = g_seekWidgetByName(item, 'Text_num')
    Text_num:setString(u_Reward[1][2])
end

function UISupremeRedBag:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_LIST_RESP and reader.returncode == 0 then
        self:showPacklist()
    elseif (msgid == msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_INFO_RESP or msgid == msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_RESP) and reader.returncode == 0 then
        if self.changeType == self.nodes.Button_rob then
            self:updatePacklist()
        else
            self:showRecords()
        end
        if msgid == msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_RESP then
            self.nodes.Panel_open_effect:removeAllChildren()
            local effect  = GameEffect.createEffect(self,4,52,nil,function()
                self:delayFunc(function ()
                    self.nodes.Panel_open_effect:removeAllChildren()
                    self:playDefault()
                    g_award(reader)
                end)
            end,false,false)
            effect:addTo(self.nodes.Panel_open_effect)
            effect:setPosition(self.nodes.Panel_open_effect:getContentSize().width/2,self.nodes.Panel_open_effect:getContentSize().height/2)
            effect:setAnimation(0,"animation",true)
        end
    end
end

return UISupremeRedBag