local UIVideo = class("UIVideo",UIBase)

function UIVideo:onInit()
    self.csbPath = "res/ccs/UIVideo.csb"
    self:createNode()
    g_video_collect = 0
    g_battid_video = 0
    self.typeHode = 0
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    self.videoData = g_tab("TAB_ReVideo",1)
    dump(self.videoData)
    self.ListView_btn = g_seekWidgetByName(self._root,"ListView_btn")
    self.Button_myfriend_1 = g_seekWidgetByName(self._root,"Button_myfriend_1")
    self.Button_type = g_seekWidgetByName(self._root,"Button_type")
    self.Panel_video = g_seekWidgetByName(self._root,"Panel_video")
    self.Panel_region_show = g_seekWidgetByName(self._root,"Panel_region_show",handler(self,self.showSelectLv))
    self.ListView_region_show = g_seekWidgetByName(self._root,"ListView_region_show")
    self.Panel_region_show:hide()
    self.regionIsShow = self.Panel_region_show:isVisible()
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
    self.Text_clickit = g_seekWidgetByName(self._root,"Text_clickit")
    self.CheckBox_lv = g_seekWidgetByName(self._root,"CheckBox_lv"):hide()
    self.ListView_video = g_seekWidgetByName(self._root,"ListView_video")
    self.Text_lv = g_seekWidgetByName(self._root,"Text_lv")
    self.btnNames = {
        {1001,0},
        {749,26},
        {4445,18},
        {4444,34},
    }
    self.selectPageType = self._args._type or 0
    self.btns = {}
    for i,v in ipairs(self.btnNames) do
        local btn = self.Button_myfriend_1:clone()
        UIBase:addTouchEventListenerWithType(btn,handler(self,self.changeType), nil, 1.0)
        local Text_btn = g_seekWidgetByName(btn,"Text_btn")
        Text_btn:setString(g_getStrById(v[1]))
        btn._type = v[2]
        table.insert( self.btns,btn )
        self.ListView_btn:pushBackCustomItem(btn)
    end
    self.Panel_region = g_seekWidgetByName(self._root,"Panel_region")
    self.Text_region_show = g_seekWidgetByName(self._root,"Text_region_show")
    self.Button_pull_down_2 = g_seekWidgetByName(self._root,"Button_pull_down_2",handler(self,self.showSelectLv))
    self.level = {
        984,985,986,987,988
    }

    for i,v in ipairs(self.level) do
        local btn = self.Button_type:clone()
        btn.index = i
        UIBase:addTouchEventListenerWithType(btn,handler(self,self.selectType))
        local Text_type_name = g_seekWidgetByName(btn,"Text_type_name")
        Text_type_name:setString(g_getStrById(v))
        self.ListView_region_show:pushBackCustomItem(btn)
    end
    self.isFrist = true
    self.Button_records_show = g_seekWidgetByName(self._root,"Button_records_show",handler(self,self.myRecords))
    self.Button_collect_show = g_seekWidgetByName(self._root,"Button_collect_show",handler(self,self.myCollect))
    self.ListView_video.posY = self.ListView_video:getInnerContainer():getPositionY()
    self:updatePariseTimes()
    self:updateBtnsState()
    self:delayFunc(function ()
        if g_video_args and g_video_args._cname then
            g_openDlgWithName(g_video_args._cname, g_video_args.zorder)
        end
        g_video_args = nil
    end)
end

function UIVideo:actionsCallBackEventBase(frame)
    local eventName = frame:getEvent()  
    if eventName == "window_open" then
    elseif eventName == "window_open_over" then
    elseif eventName == "window_close" then
    elseif eventName == "window_close_over" then
    elseif eventName == "action_over" then
    elseif eventName == "over" then
        self:changeType({_type = self.selectPageType})
    end  
end

function UIVideo:closeUI(  )
   self:releaseChildren()
   self:close()
end

function UIVideo:releaseChildren()
    self:stopAllActions()
    self.ListView_video:stopAllActions()
     self.ListView_video:removeAllChildren()
end

function UIVideo:myCollect(  )
    self:saveVideo()
    g_openDlgWithName("UIVideoCollect",DlgManager._ui)
end

function UIVideo:myRecords(  )
     self:saveVideo()
    g_openDlgWithName("UIVideoRecords",DlgManager._ui)
end

function UIVideo:updatePariseTimes()
    if VideoCache.praise >= self.videoData.time then
        self.Text_clickit:setString(g_getStrById(1611))
    else
        self.Text_clickit:setString(string.format( g_getStrById(999),VideoCache.praise.."/"..self.videoData.time ))    
    end
end

function UIVideo:selectType(sender)
    local index = sender.index
    local level = {
        {},{1,10},{11,50},{51,100},{101}
    }
    if index >1 and index <5 then
        
    end
    self:showSelectLv()
end

function UIVideo:showSelectLv()
    self.regionIsShow = not self.regionIsShow
    self.Panel_region_show:setVisible(self.regionIsShow)
end

function UIVideo:changeType(sender)
    -- dump(self.selectPageType)
    -- dump(sender._type)
    if sender._type == 0 and self.selectPageType == 0 then
          -- print("首次不需要加载")
    else
          self:saveVideo()
    end 
    self.typeHode = sender._type
    if self.isFrist then
    else
        if sender._type == self.selectPageType then
            return 
        end
        self.selectPageType = sender._type
        self:stopAllActions()
        self.ListView_video:stopAllActions()
        self.ListView_video:removeAllChildren()
    end

    self.isFrist = false
    
    self:updateBtnsState()
    self.Panel_region:hide()
    self.Image_no_list:hide()
    if self.selectPageType == 999 then
        self.Image_no_list:show()
        return 
    end
    if self.selectPageType == 2 then
        self.Panel_region:show()
    end
    local reader = warreport_pb.MSG_WARREPORT_LIST_REQ()
    reader.fighttype = sender._type
    NetWorkManager.sendMsg(msg_pb.MSGID_WARREPORT_LIST_REQ,reader)
end

function UIVideo:updateShareTime(id)
    local item = self.ListView_video:getItems()[self.index]
    if not item then
        return
    end
    local Text_share_num  = g_seekWidgetByName(item,"Text_share_num")
    for i,v in ipairs(self.data) do
        if v.id == id then
            v.forward = v.forward + 1
            Text_share_num:setString(v.forward)
            break
        end
    end
end

function UIVideo:updateItemState(id,_type)
    local items = self.ListView_video:getItems()
    for i,v in ipairs(items) do
        if v.data and v.data.id == id then
            if _type == 1 then
                if v.data.collection == 1 then
                    g_seekWidgetByName(v,"Text_collect"):setString(g_getStrById(980))
                else
                    g_seekWidgetByName(v,"Text_collect"):setString(g_getStrById(1010))
                end
            end
            if _type == 2 and v and g_seekWidgetByName(v,"Button_click") then
                g_gray(g_seekWidgetByName(v,"Button_click"))
            end
        end
    end
end

function UIVideo:updateRedpot()
    for i,v in ipairs(self.redpot) do
        if VideoCache.praise == self.videoData.time then
            self:remReddot(v.Button_click)
        end
    end
end

function UIVideo:updateItem(item)
        
    local data = item.data
              for i,v in ipairs(VideoCache.CollectVideo) do
                   if v.battleid == data.battleid then 
                       data.collection = 1
                   end
             end

        item.Panel_line_show = g_seekWidgetByName(item,"Panel_line_show")
        item.Image_result_left = g_seekWidgetByName(item.Panel_line_show,"Image_result")
        item.Text_player_name_left = g_seekWidgetByName(item.Panel_line_show,"Text_player_name")
        item.Text_player_lv_left = g_seekWidgetByName(item.Panel_line_show,"Text_player_lv")
        item.Panel_my_help = g_seekWidgetByName(item,"Panel_my_help")
        item.Text_click = g_seekWidgetByName(item,"Text_click")
        item.Panel_hero_line_left = {}
        for i=1,9 do
            local line = g_seekWidgetByName(item.Panel_line_show,"Panel_hero_line_"..i)
            table.insert( item.Panel_hero_line_left,line )
        end
        local pats = {}
        item.Text_power_num_left = g_seekWidgetByName(item.Panel_line_show,"Text_power_num")
        item.Image_up_left = g_seekWidgetByName(item.Panel_line_show,"Image_up"):hide()
        item.Text_guild_pvp_left = g_seekWidgetByName(item.Panel_line_show,"Text_guild_pvp_1"):hide()
        item.Panel_other_show = g_seekWidgetByName(item,"Panel_other_show")
        item.Image_result_right = g_seekWidgetByName(item.Panel_other_show,"Image_result")
        item.Text_player_name_right = g_seekWidgetByName(item.Panel_other_show,"Text_player_name")
        item.Text_player_lv_right = g_seekWidgetByName(item.Panel_other_show,"Text_player_lv")
        item.Panel_other_help = g_seekWidgetByName(item,"Panel_other_help")
        item.Panel_hero_line_right = {}
        for i=1,9 do
            local line = g_seekWidgetByName(item.Panel_other_show,"Panel_hero_line_"..i+9)
            table.insert( item.Panel_hero_line_right,line )
        end
        item.pats = {}
        item.Text_power_num_right = g_seekWidgetByName(item.Panel_other_show,"Text_power_num")
        item.Image_up_right = g_seekWidgetByName(item.Panel_other_show,"Image_up"):hide()
        item.Text_guild_pvp_right = g_seekWidgetByName(item.Panel_other_show,"Text_guild_pvp_2"):hide()
        item.Text_round_num = g_seekWidgetByName(item,"Text_round_num")
        item.Text_playit_num = g_seekWidgetByName(item,"Text_playit_num")
        item.Text_share_num = g_seekWidgetByName(item,"Text_share_num")
        item.Text_click_num = g_seekWidgetByName(item,"Text_click_num")
        item.Button_round = g_seekWidgetByName(item,"Button_round")
        item.Text_sys_name = g_seekWidgetByName(item,"Text_sys_name")
        item.Button_data = g_seekWidgetByName(item,"Button_data",handler(self,self.battleData)):hide()
        item.Button_collect = g_seekWidgetByName(item,"Button_collect",handler(self,self.collect))
        item.Button_share = g_seekWidgetByName(item,"Button_share")
        item.Text_fight_time = g_seekWidgetByName(item,"Text_fight_time")
        item.Text_collect = g_seekWidgetByName(item,"Text_collect")
        item.Button_click = g_seekWidgetByName(item,"Button_click")
        self:remReddot(item.Button_click)
        if g_player.warreportpraise < self.videoData.time and data.praised == 0 then
            self.reddotAdded = true
            self:addReddot(self.__cname, item.Button_click, -12, -12, nil, nil, nil, nil, 'noinsert')
        end
        table.insert(self.redpot,item)
    local atk = data.atk
    if self.selectPageType == 26 and (g_player.serverid ~= data.atk.serverid or g_player.serverid ~= data.def.serverid) and data.atk.serverid ~= 0 then
        item.Text_player_name_left:setString(string.format("(%s)%s",atk.server_flag,atk.name))
    else
        item.Text_player_name_left:setString(atk.name)
    end
    item.Text_player_lv_left:setString(" lv "..atk.lv)
    item.Text_player_lv_left:setPositionX(item.Text_player_name_left:getPositionX() + item.Text_player_name_left:getContentSize().width)
    item.Text_power_num_left:setString(atk.power)
    item.Text_guild_pvp_left:setString(g_getStrById(477)..":"..atk.rank)
    for i,v in ipairs(atk.line.heroid) do
            local item = item.Panel_hero_line_left[i]
            item:removeAllChildren()
            if v~=0 then
                local heroData = self:getItemInfoById(atk.hero,v)
                local nitem = self:icon({configid = heroData.configid,netData = heroData})
                nitem:setScale(1)
                item:addChild(nitem)
                item.data = atk
                UIBase:addTouchEventListenerWithType(item,function ( sender )
                    g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = heroData,item = atk.item,totem = atk.totem,exclusive = atk.exclusive})
                end)
            end
    end
    item.Panel_my_help:removeAllChildren()
    if atk.reliefer and atk.reliefer.configid > 0 then
        local nitem = self:icon({configid = atk.reliefer.configid,netData = atk.reliefer, reliefer = true})
        nitem.Image_help:show()
        item.Panel_my_help:addChild(nitem)
        UIBase:addTouchEventListenerWithType(item.Panel_my_help,function ( sender )
            g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = atk.reliefer,item = atk.item,totem = atk.totem, exclusive = atk.exclusive})
        end)
    end
    local def = data.def
    if self.selectPageType == 26 and (g_player.serverid ~= data.def.serverid or g_player.serverid ~= data.atk.serverid) and data.def.serverid ~= 0 then
        item.Text_player_name_right:setString(string.format("(%s)%s",def.server_flag,def.name))
    else
         item.Text_player_name_right:setString(def.name)
    end
   
    item.Text_player_lv_right:setString(" lv "..def.lv)
    item.Text_power_num_right:setString(def.power)
    item.Text_guild_pvp_right:setString(g_getStrById(477)..":"..def.rank)
    for i,v in ipairs(def.line.heroid) do
            local item = item.Panel_hero_line_right[i]
            item:removeAllChildren()
            if v~=0 then
                local heroData = self:getItemInfoById(def.hero,v)
                local nitem = self:icon({configid = heroData.configid,netData = heroData})
                nitem:setScale(1)
                item:addChild(nitem)
                item.data = def
                UIBase:addTouchEventListenerWithType(item,function ( sender )
                    g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = heroData,item = def.item,totem = def.totem,exclusive = def.exclusive})
                end)
            end
    end
    item.Panel_other_help:removeAllChildren()
    if def.reliefer and def.reliefer.configid > 0 then
        local nitem = self:icon({configid = def.reliefer.configid,netData = def.reliefer, reliefer = true})
        item.Panel_other_help:addChild(nitem)
        UIBase:addTouchEventListenerWithType(item.Panel_other_help,function ( sender )
            g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = def.reliefer,item = def.item,totem = def.totem,exclusive = def.exclusive})
        end)
    end
    if data.result == 1 then
        item.Image_result_left:show()
        item.Image_result_right:hide()
        item.Image_up_left:loadTexture("common_209.png",1)
        item.Image_up_right:loadTexture("common_210.png",1)
    else
        item.Image_result_right:show()  
        item.Image_result_left:hide()
        item.Image_up_left:loadTexture("common_210.png",1)
        item.Image_up_right:loadTexture("common_209.png",1)
    end
    
    item.Text_round_num:setString(data.round.."/"..data.maxround..g_getStrById(326))
    
    item.Button_round.battleid = data.battleid
    item.Button_round.data = data
    UIBase:addTouchEventListenerWithType(item.Button_round,function ( sender )
        data.play = data.play + 1
        item.Text_playit_num:setString(data.play)
        self:look(sender)
    end)

    item.Text_sys_name:setString('')
    for i,v in ipairs(self.btnNames) do
        if data.fighttype == v[2] then
            item.Text_sys_name:setString(g_getStrById(v[1]))
            break
        end
    end
    
    item.Text_fight_time:setString(os.date("%m-%d %H:%M", data.create_time))
    
    item.Button_share.data = data
    item.Button_share.index = item.index
    UIBase:addTouchEventListenerWithType(item.Button_share,function ( sender )
        self:share(sender)

    end)
    
    if data.collection == 1 then
        item.Text_collect:setString(g_getStrById(1010))
    end

    
    item.Button_data.data = data
    
    item.Button_collect.data = data
    
    
    item.Button_click.data = data
    UIBase:addTouchEventListenerWithType(item.Button_click,function ( sender )
        dump(VideoCache.praise)
        if VideoCache.praise >= self.videoData.time  then
            g_showListTips(g_getStrById(1611))
            return 
        end
        self:parise(sender)
        data.praise = data.praise + 1
        item.Text_click_num:setString(data.praise)
        self:remReddot(sender)
        
    end)
    if data.praised == 1 then
        g_gray(item.Button_click)
        g_seekWidgetByName(item.Button_click,"Text_click"):setString(g_getStrById(1612))

    end
    item.Text_playit_num:setString(data.play)
    item.Text_share_num:setString(data.forward)
    item.Text_click_num:setString(data.praise)
    if data.fighttype == 16 then
        item.Image_up_left:show()
        item.Image_up_right:show()
        item.Text_guild_pvp_left:show()
        item.Text_guild_pvp_right:show()
    end
end
function UIVideo:getItemInfoById(data,id)
    for i,v in ipairs(data) do
        if v.id == id then
            return v
        end
    end
    return nil
end
function UIVideo:look( sender)
    dump(sender.battleid)
    local reader = warreport_pb.MSG_WARREPORT_OPERATION_REQ()
    reader.id = sender.data.id
    reader.fighttype = sender.data.fighttype
    reader.optype = 2
    NetWorkManager.sendMsg(msg_pb.MSGID_WARREPORT_OPERATION_REQ,reader)
    g_video_args = {
        __cname = self.__cname,
        _type = self.selectPageType,
        zorder = DlgManager._ui
    }
    self.ListView_video:stopAllActions()
    self:close()
    g_fightVideo(sender.data)
end
function UIVideo:share(sender)
    local data = sender.data
    local context = {
        atk_name = data.def.name,
        def_name = data.atk.name,
        battleid = data.battleid,
        instance = data.instance,
        result   = data.result,
        server_type = 1
    }
    self.index = sender.index
    g_openDlgWithName("UIVideoShareTips",nil,{data = context,_type = 3,shareData =data })
end
function UIVideo:battleData(sender)
    local data = sender.data
    g_openDlgWithName("UIFightData",nil,{
        notes = data.node,
        leftName = data.atk.name,
        rightName = data.def.name,
        battleid = data.battleid,
        result = data.result
    })
end

function UIVideo:icon(args)
    local itrm = self.nodes.Panel_hero:clone()
    local configid = args.configid
    local netData = args.netData
    local localData = g_tab("TAB_Hero",configid)
    local baseInfo = LocalData.getHeroBaseInfo(configid,netData.star)
    local itemData = g_tab("TAB_Item",configid)    
    local Quality = itemData.Quality or 1
    local raceImgs = {
           "common_33.png",
            "common_34.png",
            "common_35.png",
            "common_36.png",
            "common_37.png",
            "common_382.png",
        }
    itrm.Image_bg = g_seekWidgetByName(itrm, 'Image_bg')
    itrm.Image_icon = g_seekWidgetByName(itrm, 'Image_icon')
    itrm.Image_race_type = g_seekWidgetByName(itrm, 'Image_race_type')
    itrm.Image_star = g_seekWidgetByName(itrm, 'Image_star')
    itrm.Image_help = g_seekWidgetByName(itrm, 'Image_help'):hide()
    itrm.Text_lv = g_seekWidgetByName(itrm, 'Text_lv')
    itrm.Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
    g_loadTextureByCode(itrm.Image_icon,"res/icon/HeroHead/herohead_"..baseInfo.Icon..".png",self)
    itrm.Image_race_type:loadTexture(raceImgs[localData.HeroRace],1)
    local starNum
    if netData.star >= 18 and netData.star < 23 then
        starNum = 14
    elseif netData.star >= 23 then
        starNum = 15
    elseif netData.star >= 13 then
        starNum = 13
    else
        starNum = netData.star
    end
    itrm.Image_star:loadTexture("star_level_"..starNum..".png",1)
    itrm.Image_help:loadTexture("common_204.png",1)
    if ResonanceCache.isResonateHero(configid) then
        itrm.Text_lv:setColor(cc.c3b(30, 116, 202))
    else
        itrm.Text_lv:setColor(cc.c3b(255, 255, 255))
    end
    itrm.Text_lv:setString(netData.lv)
    itrm:setPositionX(0)
    itrm:setPositionY(0)
    return itrm
end

function UIVideo:collect( sender )
    local data = sender.data --战斗数据
    local optype 
    if data.collection == 1 then
        optype = 0
        g_seekWidgetByName(sender,"Text_collect"):setString(g_getStrById(980))  --按钮切换为收藏
        g_showTipsById(1610)  --取消成功
        VideoCache.collectTimes = VideoCache.collectTimes - 1
        data.collection = 0
        local tap
        for i,v in ipairs(VideoCache.CollectVideo) do
           if v.battleid == data.battleid then 
              tap = i
           end
        end
        table.remove(VideoCache.CollectVideo,tap)
        table.remove(VideoCache.CollectVideoFight,tap)
        self:saveVideo()
        GameUserDefault.deleteLocalData(g_serverid.."_"..g_player.id.."_".."collectVideoReader"..data.battleid)
    else --点击收藏进入
        if VideoCache.collectTimes >=10  then
            --最多收藏到10个
            g_showListTips(g_getStrById(1494))
            return 
        end
        optype = 1  --已收藏 
        VideoCache.collectTimes = VideoCache.collectTimes + 1
        g_video_collect = 1
            local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
            reader.battleid = data.battleid
            g_battid_video = data.battleid
            reader.instance = data.instance
            NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)
            data.collection = 1
            table.insert(VideoCache.CollectVideo,data)
        g_seekWidgetByName(sender,"Text_collect"):setString(g_getStrById(1010))--按钮切换为取消收藏
        g_showTipsById(1609)
    end   
end


function UIVideo:parise(sender)
    
    g_gray(sender)
    self.addClickred = sender
    g_seekWidgetByName(sender,"Text_click"):setString(g_getStrById(1612))
    local reader = warreport_pb.MSG_WARREPORT_PRAISE_REQ()
    reader.id = sender.data.id
    dump(sender.data.id)
    NetWorkManager.sendMsg(msg_pb.MSGID_WARREPORT_PRAISE_REQ,reader)
end


function UIVideo:updateBtnsState()
    for i,v in ipairs(self.btns) do
        if self.selectPageType == v._type then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(113,49,11 ))
        else
            v:setBright(true)
            g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(242,226,176 ))
        end
    end
end


function UIVideo:update( )

end

function UIVideo:onExit()
     self:saveVideo()
end

function UIVideo:saveVideo()
     GameUserDefault.saveLocalData(g_serverid.."_"..g_player.id.."_".."collectVideoFight",VideoCache.CollectVideo)
     if #VideoCache.CollectVideoFight >= 1 then 
       for i,v in ipairs(VideoCache.CollectVideoFight) do
         if v and v.battleid ~= nil then 
           GameUserDefault.saveLocalData(g_serverid.."_"..g_player.id.."_".."collectVideoReader"..v.battleid,v)
         end
        end
    end
end

function UIVideo:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_WARREPORT_LIST_RESP then
        if reader.returncode == 0 then
            self:updatePariseTimes()
            self.data = VideoCache.info[reader.fighttype]
            table.sort(self.data,function ( a,b )
                return a.create_time > b.create_time
            end)
            if #self.data == 0 then
                self.Image_no_list:show()
            else
                self.redpot = {}
                local data = {}
                if self.typeHode == 18 or self.typeHode == 34 then
                    for i,v in ipairs(self.data) do
                       local newTime = tonumber(v.create_time+120)
                       if g_server_time >= newTime  then 
                            table.insert(data,v)
                       end
                    end
                    self.data = data
                end
                local args = {
                    parentUI = self, -- 父节点
                    listView = self.ListView_video, -- 列表
                    num = 1, --每行多少列
                    datas = self.data, --所有数据
                    item = self.Panel_video, -- 需要多次创建的控件
                    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
                    maxNum = #self.data, --最大数据  应该跟datas 长度 一样
                    itemAction = nil, -- 控件效果 有默认的
                    parentLayer = nil, -- 默认参数 可以不传
                    boder = nil, -- 默认参数 可以不传 会自动计算
                    index = nil, -- 默认参数 可以不传 默认从1 开始
                    haveAction = nil, -- 是否要动画
                    showNum = 2, -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
                    dieSure = 1 --不进行销毁
                }
                
                g_createListViewItemNew(args)
            end
        end
    elseif msgId == msg_pb.MSGID_WARREPORT_COLLECTION_RESP then
      
    elseif msgId == msg_pb.MSGID_WARREPORT_PRAISE_RESP then
        if reader.returncode ==   0 then
            self:updatePariseTimes()
            self:updateRedpot()
            for i,v in ipairs(reader.award) do
                local str = string.format( g_getStrById(1564),v.configid,v.count )
                g_showListTips(str,2)
            end
            for i,v in ipairs(self.data) do
                if v.id == reader.id then
                    v.praised = 1
                end
            end
        end
    elseif msgId == msg_pb.MSGID_WARREPORT_OPERATION_RESP then
        if reader.returncode ==   0 then
                    if reader.optype == 2 then
                            for i,v in ipairs(self.data) do
                                if v.id == reader.id then
                                    v.play = v.play +1
                                    break
                                end
                              end
                    end
       
        end      
     
    elseif msgId == msg_pb.MSGID_WARREPORT_COLLECTION_LIST_RESP then
    end
end
return UIVideo