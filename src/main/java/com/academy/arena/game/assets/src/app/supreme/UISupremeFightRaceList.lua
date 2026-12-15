local UISupremeFightRaceList = class("UISupremeFightRaceList",UIBase)

function UISupremeFightRaceList:onInit( ... )
    self.csbPath = "res/ccs/UISupremeFightRaceList.csb"
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_157.png",self)
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.listView = g_seekWidgetByName(self._root,"ListView_list")
    self.Panel_race = g_seekWidgetByName(self._root,"Panel_race")
    self.datas = {}

    self.zoneid = self._args.zoneid

    for i,v in ipairs(self.zoneid) do
        local zone = g_tab("TAB_StageArea",v)
        zone.id = v
        table.insert(self.datas,zone)
    end

    local args = {
        parentUI = self, -- 父节点
        listView = self.listView, -- 列表
        num = 1, --每行多少列
        datas = self.datas, --所有数据
        item = self.Panel_race, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.datas, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 8 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    self.listView:stopAllActions()
    self.listView:removeAllChildren()
    g_createListViewItemNew(args)

end

function UISupremeFightRaceList:updateItem(item)
    local data = item.data
    local Image_icon = g_seekWidgetByName(item,"Image_icon")
    local Text_place = g_seekWidgetByName(item,"Text_place")
    local Button_look = g_seekWidgetByName(item,"Button_look")
    dump(data)
    Button_look.index = data.id
    dump(data.Icon)
    g_loadTextureByCode(Image_icon,"res/icon/UISupremeFight/supremefight_place_"..data.Icon.. ".png",self)
    Text_place:setString(data.s_Name)
    UIBase:addTouchEventListenerWithType(Button_look,handler(self,self.lookOtherRace))
end

function UISupremeFightRaceList:lookOtherRace(sender)
    -- g_openDlgWithName("UISupremeFightRace",nil,{race = sender.index})
    self.selecZone = sender.index
    local reader = topcompetition_pb.MSG_TOPCOMPETITION_RANK_REQ()
    reader.zoneid = sender.index
    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_RANK_REQ,reader)

    
end

function UISupremeFightRaceList:onMessage(msgId,reader)
    if reader.returncode == 0 then
        if msgId == msg_pb.MSGID_TOPCOMPETITION_RANK_RESP then
            g_manager:find("UISupremeFightRace"):upRace(self.selecZone)
            self:close()
        end
    end


end

return UISupremeFightRaceList