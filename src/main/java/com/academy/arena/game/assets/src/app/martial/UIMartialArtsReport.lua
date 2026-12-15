local UIMartialArtsReport = class("UIMartialArtsReport",UIBase)

function UIMartialArtsReport:onInit()
    self.csbPath = "res/ccs/UIMartialArtsReport.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_65.png",self)
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    self.Panel_video_near = g_seekWidgetByName(self._root,"Panel_video_near")
    self.Panel_video_my = g_seekWidgetByName(self._root,"Panel_video_my")

    self.Panel_other = g_seekWidgetByName(self._root,"Panel_other")
    self.Panel_myreport = g_seekWidgetByName(self._root,"Panel_myreport")
    self.ListView_myreport = g_seekWidgetByName(self.Panel_myreport,"ListView_myreport")
    self.ListView_other = g_seekWidgetByName(self._root,"ListView_other")
    self.Text_des_1 = g_seekWidgetByName(self._root,"Text_des_1")
    self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2")

    self.Button_my = g_seekWidgetByName(self._root,"Button_my",handler(self,self.changeType))
    self.Button_my.index = 1
    self.Button_hero = g_seekWidgetByName(self._root,"Button_hero",handler(self,self.changeType))
    self.Button_hero.index = 2
    self.Text_my = g_seekWidgetByName(self._root,"Text_my")
    self.Text_hero = g_seekWidgetByName(self._root,"Text_hero")
    self.isFrist = true
    self.selectPage = 1
    ZoneCache.isAtk = 0 
    ZoneCache.beattacked = 0
    self:showReddot()
    self:changeType({index = 1})

end

function UIMartialArtsReport:changeType(sender)
    self:stopAllActions()
    if self.isFrist then
    else
        if self.selectPage == sender.index then
            return 
        end       
    end

    self.isFrist = false
    self.selectPage = sender.index
    self:updateBtnText()

    self.Panel_myreport:hide()
    self.Panel_other:hide()
    if self.selectPage == 1 then
        self.Panel_myreport:show()
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_LOG_REQ)
        
    else
        self.Panel_other:show()
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_STRONG_LOG_REQ)
          
    end
end

function UIMartialArtsReport:drawMyReportList( )
    self.Image_no_list:hide()
    if #ZoneCache.myLogData == 0 then
        self.Image_no_list:show()
    end
    -- self.ListView_myreport:removeAllChildren()
    table.sort( ZoneCache.myLogData, function ( a,b )
        return a.create_time > b.create_time
    end )
    dump(ZoneCache.myLogData[3])
    -- g_createListViewItem(self, self.ListView_myreport, 1, ZoneCache.myLogData, self.Panel_video_my, handler(self,self.drawMyItem), #ZoneCache.myLogData)

    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_myreport, -- 列表
        num = 1, --每行多少列
        datas = ZoneCache.myLogData, --所有数据
        item = self.Panel_video_my, -- 需要多次创建的控件
        updateFunc = handler(self,self.drawMyItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #ZoneCache.myLogData, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    self.ListView_myreport:stopAllActions()
    self.ListView_myreport:removeAllChildren()
    g_createListViewItemNew(args)
end
function UIMartialArtsReport:drawMyItem(item)
    local data = item.data
    local Image_myhead = g_seekWidgetByName(item,"Image_myhead")
    local Text_name_my = g_seekWidgetByName(item,"Text_name_my")
    local Text_power_num = g_seekWidgetByName(item,"Text_power_num")
    local Text_myrank = g_seekWidgetByName(item,"Text_myrank")
    local Text_mytimes = g_seekWidgetByName(item,"Text_mytimes")
    local Text_rankup = g_seekWidgetByName(item,"Text_rankup")
    local Button_share = g_seekWidgetByName(item,"Button_share",handler(self,self.share))
    local Button_video = g_seekWidgetByName(item,"Button_video",handler(self,self.video))
    Button_share.data = data
    Button_video.data = data
    if data.atk_id == ZoneCache.actorid then
        g_setPlayerIcon(self,Image_myhead,data.def_configid,data.def_headframe,nil,data.def_lv)
        if data.def_serverid ~= 0 then
            Text_name_my:setString(string.format( g_getStrById(1164),data.def_serverid ).. data.def_name)
        else
            Text_name_my:setString( data.def_name)    
        end
        Text_power_num:setString(data.def_power)
        if data.atkwin  then
            Text_myrank:setString( g_getStrById(832) )
            Text_myrank:setColor(g_convertColor("#1A954A"))
            Text_rankup:setString(string.format( g_getStrById(1159), data.atk_rank ) )
        else
            -- Text_rankup:setString( g_getStrById(1294)..data.def_rank   )
            Text_rankup:setString(g_getStrById(2271))
            Text_myrank:setString( g_getStrById(833) )

            Text_myrank:setColor(cc.c3b(255,0,0))
        end
    else
        g_setPlayerIcon(self,Image_myhead,data.atk_configid,data.atk_headframe,nil,data.atk_lv)
        if data.atk_serverid ~= 0 then
            Text_name_my:setString(string.format( g_getStrById(1164),data.atk_serverid ).. data.atk_name)
        else
            Text_name_my:setString(data.atk_name)    
        end
        
        Text_power_num:setString(data.atk_power)
        if data.atkwin then
            Text_myrank:setString( g_getStrById(925) )
            Text_myrank:setColor(cc.c3b(255,0,0))
            Text_rankup:setString(  g_getStrById(1294)..data.def_rank )
        else
            Text_myrank:setString( g_getStrById(924) )
            Text_myrank:setColor(g_convertColor("#1A954A"))
            -- Text_rankup:setString( string.format(g_getStrById(1159), data.atk_rank   ))
            Text_rankup:setString(g_getStrById(2271))
        end
    end
    -- if data.off_rank == 0 then
    --     Text_rankup:setString(string.format( g_getStrById(1159),  ) )
    -- end
    Text_mytimes:setString(os.date("%Y-%m-%d %H:%M %S",data.create_time))

end
function UIMartialArtsReport:video(sender)
    -- g_fightVideo(sender.data.battleid)MSGID_ZONE_BATTLE_PLAY_BACK_REQ
    -- local reader = zone_pb.MSG_ZONE_BATTLE_PLAY_BACK_REQ()
    -- reader.battleid = sender.data.battleid
    -- NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_BATTLE_PLAY_BACK_REQ,reader)
    dump(sender.data)
    local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
    reader.battleid = sender.data.battleid
    reader.instance = sender.data.instance
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)    
end
function UIMartialArtsReport:share(sender)
    local data = sender.data
    local context = {
        atk_name = data.def_name,
        def_name = data.atk_name,
        battleid = data.battleid,
        instance = data.instance,
        server_type = 1
    }
    -- g_shareMsg(context,3,2,g_player.id)
    g_openDlgWithName("UIVideoShareTips",nil,{data = context,_type = 3})
end

function UIMartialArtsReport:drawOtherList( )
    self.Image_no_list:hide()

    if #ZoneCache.otherLogData == 0 then
        self.Image_no_list:show()
    end
    table.sort( ZoneCache.otherLogData, function ( a,b )
        return a.create_time > b.create_time
    end )
    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_other, -- 列表
        num = 1, --每行多少列
        datas = ZoneCache.otherLogData, --所有数据
        item = self.Panel_video_near, -- 需要多次创建的控件
        updateFunc = handler(self,self.drawOtherItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #ZoneCache.otherLogData, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    self.ListView_other:stopAllActions()
    self.ListView_other:removeAllChildren()
    g_createListViewItemNew(args)
    -- self.ListView_other:removeAllChildren()
    -- g_createListViewItem(self, self.ListView_other, 1, ZoneCache.otherLogData, self.Panel_video_near, handler(self,self.drawOtherItem), #ZoneCache.otherLogData)
end

function UIMartialArtsReport:drawOtherItem(item)
    local data = item.data
    -- dump(data.atkwin)
    local Image_head_my = g_seekWidgetByName(item,"Image_head_my")
    local Text_name_my = g_seekWidgetByName(item,"Text_name_my")
    local Text_rank = g_seekWidgetByName(item,"Text_rank")
    local Image_head_other = g_seekWidgetByName(item,"Image_head_other")
    local Text_name_other = g_seekWidgetByName(item,"Text_name_other")
    local Text_rank_other = g_seekWidgetByName(item,"Text_rank_other")
    local Button_look = g_seekWidgetByName(item,"Button_look",handler(self,self.video))
    Button_look.data = data
    local Image_win_other = g_seekWidgetByName(item,"Image_win_other")
    local Image_win_my = g_seekWidgetByName(item,"Image_win_my")
    local Text_result_time = g_seekWidgetByName(item,"Text_result_time")
    g_setPlayerIcon(self,Image_head_my,data.atk_configid,data.atk_headframe,nil,data.atk_lv)
    g_setPlayerIcon(self,Image_head_other,data.def_configid,data.def_headframe,nil,data.def_lv)
    if data.atk_serverid == 0 then
        Text_name_my:setString(data.atk_name ) 
    else
        Text_name_my:setString(string.format( g_getStrById(1220),data.atk_serverid,data.atk_name ) )    
    end
    if data.def_serverid == 0 then
        Text_name_other:setString(data.def_name ) 
    else
        Text_name_other:setString(string.format( g_getStrById(1220),data.def_serverid,data.def_name ))    
    end    
    Text_rank:setString(g_getStrById(477)..":".. data.atk_rank)
    Text_rank_other:setString(g_getStrById(477)..":".. data.def_rank)
    Text_result_time:setString(os.date("%Y-%m-%d %H:%M %S",data.create_time))
    if data.atkwin then
        Image_win_my:show()
        Image_win_other:hide()
    else
        Image_win_my:hide()
        Image_win_other:show()
    end
end

function UIMartialArtsReport:updateBtnText( )
    if self.selectPage == 1 then
        self.Text_my:setColor(cc.c3b(113,49,11 ))
        self.Text_hero:setColor(cc.c3b(242,226,176))
        self.Button_my:setBright(false)
        self.Button_hero:setBright(true)
    else
        self.Text_hero:setColor(cc.c3b(113,49,11 ))
        self.Text_my:setColor(cc.c3b(242,226,176))
        self.Button_hero:setBright(false)
        self.Button_my:setBright(true)
    end
end

function UIMartialArtsReport:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ZONE_ARENA_STRONG_LOG_RESP then
        if  reader.returncode == 0 then
            printLog(reader)
            self:drawOtherList()
        end
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_LOG_RESP then
        if  reader.returncode == 0 then
            printLog(reader)
            self:drawMyReportList()
        end        
    end
end

return UIMartialArtsReport