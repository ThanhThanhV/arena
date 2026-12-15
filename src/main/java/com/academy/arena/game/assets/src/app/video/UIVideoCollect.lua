local UIVideoCollect = class("UIVideoCollect",UIBase)

function UIVideoCollect:onInit()
    self.csbPath = "res/ccs/UIVideoCollect.csb"
	self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_34.png",self)
    self.ListView_mu_video = g_seekWidgetByName(self._root,"ListView_mu_video")
    self.videoData = g_tab("TAB_ReVideo",1)
    self.Text_collect_num = g_seekWidgetByName(self._root,"Text_collect_num")
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    self.btnNames = {
        {1000,999},
        {1001,0},
        {9,16},
        {860,18},
        {749,26},
        {1003,20},
        {1004,22},
        {1006,24}
    }
    self.Panel_video = g_seekWidgetByName(self._root,"Panel_video")



            self.data = VideoCache.CollectVideo
            self.ListView_mu_video:removeAllChildren()
            self.Text_collect_num:setString(string.format( g_getStrById(1009),#VideoCache.CollectVideo.."/".. 10 ))
            if #self.data == 0 then
                self.Image_no_list:show()
            else

                self.Image_no_list:hide()

                local args = {
                        parentUI = self, -- 父节点
                        listView = self.ListView_mu_video, -- 列表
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
                        showNum = 3 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
                    }
                    self.ListView_mu_video:removeAllChildren()
                    g_createListViewItemNew(args)
            end



end
function UIVideoCollect:getItemInfoById(data,id)
    for i,v in ipairs(data) do
        if v.id == id then
            return v
        end
    end
    return nil
end
function UIVideoCollect:updateItem(item)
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
        item.Button_data = g_seekWidgetByName(item,"Button_data",handler(self,self.battleData))
        item.Button_collect = g_seekWidgetByName(item,"Button_collect",handler(self,self.collect))
        item.Button_share = g_seekWidgetByName(item,"Button_share")
        item.Text_fight_time = g_seekWidgetByName(item,"Text_fight_time")
        item.Text_collect = g_seekWidgetByName(item,"Text_collect")
        item.Button_click = g_seekWidgetByName(item,"Button_click")
        item.Panel_my_help = g_seekWidgetByName(item,"Panel_my_help")
        item.Panel_other_help = g_seekWidgetByName(item,"Panel_other_help")

    local atk = data.atk
    item.Text_player_name_left:setString(atk.name)
    item.Text_player_lv_left:setString(" lv "..atk.lv)
    item.Text_player_lv_left:setPositionX(item.Text_player_name_left:getPositionX() + item.Text_player_name_left:getContentSize().width)
    item.Text_power_num_left:setString(atk.power)
    item.Text_guild_pvp_left:setString(g_getStrById(477)..":"..atk.rank)
    for i,v in ipairs(atk.line.heroid) do
            local item = item.Panel_hero_line_left[i]
            item:removeAllChildren()
            if v~=0 then
                local heroData = self:getItemInfoById(atk.hero,v)
                local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
                nitem:setScale(1)
                item:addChild(nitem)
                item.data = atk
                UIBase:addTouchEventListenerWithType(item,function ( sender )
                    g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = heroData,item = atk.item,totem = atk.totem})
                end)
            end
       
    end
    item.Panel_my_help:removeAllChildren()
    if atk.reliefer and atk.reliefer.configid > 0 then
        local nitem = G_ItemAll:icon({configid = atk.reliefer.configid,netData = atk.reliefer, reliefer = true})
        item.Panel_my_help:addChild(nitem)
        UIBase:addTouchEventListenerWithType(item.Panel_my_help,function ( sender )
            g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = atk.reliefer,item = atk.item,totem = atk.totem})
        end)
    end



    local def = data.def
    item.Text_player_name_right:setString(def.name)
    item.Text_player_lv_right:setString(" lv "..def.lv)
    item.Text_player_lv_right:setPositionX(item.Text_player_name_right:getPositionX() + item.Text_player_name_right:getContentSize().width)
    item.Text_power_num_right:setString(def.power)
    item.Text_guild_pvp_right:setString(g_getStrById(477)..":"..def.rank)
    for i,v in ipairs(def.line.heroid) do
            local item = item.Panel_hero_line_right[i]
            item:removeAllChildren()
            if v~=0 then
                local heroData = self:getItemInfoById(def.hero,v)
                local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData})
                nitem:setScale(1)
                item:addChild(nitem)
                item.data = def
                UIBase:addTouchEventListenerWithType(item,function ( sender )
                    g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = heroData,item = def.item,totem = def.totem})
                end)
            end
        
    end
    item.Panel_other_help:removeAllChildren()
    if def.reliefer and def.reliefer.configid > 0 then
        local nitem = G_ItemAll:icon({configid = def.reliefer.configid,netData = def.reliefer, reliefer = true})
        item.Panel_other_help:addChild(nitem)
        UIBase:addTouchEventListenerWithType(item.Panel_other_help,function ( sender )
            g_openDlgWithName("UISpaceHeroMessage",DlgManager._ui,{heroData = def.reliefer,item = def.item,totem = def.totem})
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
        self:look(sender)

        data.play = data.play + 1
        item.Text_playit_num:setString(data.play)
    end)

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
        if VideoCache.praise >= self.videoData.time  then
            g_showListTips(g_getStrById(1611))
            return 
        end
        self:parise(sender)
        data.praise = data.praise + 1
        item.Text_click_num:setString(data.praise)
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

function UIVideoCollect:look( sender)
    local battleid = sender.data.battleid
    local collectPlay 
    for i,v in ipairs(VideoCache.CollectVideoFight) do
                   if  v.battleid == battleid then 
                       collectPlay = v
                   end
    end
    g_isNotOpenFight = false
    if not collectPlay then 
            g_showListTips(g_tab("TAB_Error",1120,"s_ErrorInformation"))
            return
    else
        if collectPlay.returncode == 0 or collectPlay.returncode == nil then 
             g_showListTips(g_tab("TAB_Error",1120,"s_ErrorInformation"))
             return
        end
    end
  
    g_openDlgWithName("UIFight",DlgManager._ui,{battleData = collectPlay}, 9999)
    g_manager:cleanUp(DlgManager._window)
    g_main_home_title = g_openDlgWithName("UIMainHomeTitle")
    g_main_home = g_openDlgWithName("UIMainHome")
    g_main_chat = g_openDlgWithName("UIMainHomeChat")

end

function UIVideoCollect:share(sender)
    local data = sender.data
    local context = {
        atk_name = data.atk.name,
        def_name = data.def.name,
        battleid = data.battleid,
        instance = data.instance,
        server_type = 1
    }
    g_openDlgWithName("UIVideoShareTips",nil,{data = context,_type = 3})
end
function UIVideoCollect:battleData(sender)
    local data = sender.data
    for i,v in ipairs(VideoCache.CollectVideoFight) do
        if v.battleid == data.battleid then 
            data = v
        end
    end
    if data.returncode == 0 or data.returncode == nil then 
            g_showListTips(g_tab("TAB_Error",1120,"s_ErrorInformation"))
            return
    end
    g_openDlgWithName("UIFightData",nil,{
	    notes = data.notes,
		leftName = data.atk.name,
		rightName = data.def.name
	})
end
function UIVideoCollect:collect( sender )
     local data = sender.data --战斗数据
        g_seekWidgetByName(sender,"Text_collect"):setString(g_getStrById(980))  --按钮切换为收藏
        g_showTipsById(1610)  --取消成功
        VideoCache.collectTimes = VideoCache.collectTimes - 1
        local tap
         for i,v in ipairs(VideoCache.CollectVideo) do
               if v.battleid == data.battleid then 
                  tap = i
               end
        end
        table.remove(VideoCache.CollectVideo,tap)
        table.remove(VideoCache.CollectVideoFight,tap)
        g_manager:find("UIVideo"):saveVideo()
        GameUserDefault.deleteLocalData(g_serverid.."_"..g_player.id.."_".."collectVideoReader"..data.battleid)
        local reader = warreport_pb.MSG_WARREPORT_LIST_REQ()
        reader.fighttype = data.fighttype
        NetWorkManager.sendMsg(msg_pb.MSGID_WARREPORT_LIST_REQ,reader)
        self:updateSLIst()
end
function UIVideoCollect:parise(sender)
    g_gray(sender)
    g_manager:find("UIVideo"):updateItemState(sender.data.id,2)

    local reader = warreport_pb.MSG_WARREPORT_PRAISE_REQ()
    reader.id = sender.data.id
    NetWorkManager.sendMsg(msg_pb.MSGID_WARREPORT_PRAISE_REQ,reader)
end

function UIVideoCollect:updateSLIst()
    self.Text_collect_num:setString(string.format( g_getStrById(1009),#VideoCache.CollectVideo.."/".. 10 ))
    local showNum = 2
    if #VideoCache.CollectVideo < 2 then 
             showNum = #VideoCache.CollectVideo
    end
    local args = {
                        parentUI = self, -- 父节点
                        listView = self.ListView_mu_video, -- 列表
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
                        showNum = showNum -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
                    }
                     self.ListView_mu_video:stopAllActions()
                     self.ListView_mu_video:removeAllChildren()
                    if #VideoCache.CollectVideo == 0 then 
                        return
                    end
                        g_createListViewItemNew(args)

                    

end

function UIVideoCollect:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_WARREPORT_COLLECTION_RESP then
        if reader.returncode == 0 then
            self.data = VideoCache.collect
            table.sort(self.data,function ( a,b )
                return a.create_time > b.create_time
            end)
            if #self.data == 0 then
                self.Image_no_list:show()
            else
                self.Text_collect_num:setString(string.format( g_getStrById(1009),#VideoCache.CollectVideo.."/".. 10 ))
                    local args = {
                        parentUI = self, -- 父节点
                        listView = self.ListView_mu_video, -- 列表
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
                        showNum = 2 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
                    }
                    self.ListView_mu_video:stopAllActions()
                    self.ListView_mu_video:removeAllChildren()
                    g_createListViewItemNew(args)
               
            end
        end
    elseif msgId == msg_pb.MSGID_WARREPORT_COLLECTION_LIST_RESP  then
   
    end
end
function UIVideoCollect:update( )
	
end
return UIVideoCollect