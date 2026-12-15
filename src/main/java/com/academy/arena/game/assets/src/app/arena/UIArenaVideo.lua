local UIArenaVideo = class("UIArenaVideo",UIBase)

function UIArenaVideo:onInit()
    self.csbPath = "res/ccs/UIArenaVideo.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    self.Panel_video_near = g_seekWidgetByName(self._root,"Panel_video_near")
    self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_34.png",self)
    ArenaCache.isAtk = 0
    ArenaCache.beattacked = 0
    NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_LOG_REQ)
end

function UIArenaVideo:closeUI()
    if g_need_clean_up then
        self.ListView_1:removeAllChildren()
    end
    self:close()
end

function UIArenaVideo:updateItem(item)
    local data = item.data
    local Image_head_my = g_seekWidgetByName(item,"Image_head_my")
    local Image_head_other = g_seekWidgetByName(item,"Image_head_other")
    local Text_name_other = g_seekWidgetByName(item,"Text_name_other")
    local Text_name_my = g_seekWidgetByName(item,"Text_name_my")
    local Text_devotion_num = g_seekWidgetByName(item,"Text_devotion_num")
    local Text_result_time = g_seekWidgetByName(item,"Text_result_time")
    local Button_look = g_seekWidgetByName(item,"Button_look",handler(self,self.video))
    Button_look.data = data
    local Image_win_other = g_seekWidgetByName(item,"Image_win_other")
    local Image_win_my = g_seekWidgetByName(item,"Image_win_my")
    local Text_result = g_seekWidgetByName(item,"Text_result")
    local Image_result_arrow = g_seekWidgetByName(item,"Image_result_arrow")
    if GAME_NAME == "xiyou" then
        local Image_4 = g_seekWidgetByName(item,"Image_4")
        if data.challenger then
            Image_4:loadTexture("common_174.png")
        else
            Image_4:loadTexture("common_175.png")
        end
        g_setPlayerIcon(self,Image_head_my,g_player.configid,g_player.head_frame,nil,g_player.lv,nil,true)
        g_setPlayerIcon(self,Image_head_other,data.rival_configid,data.rival_headframe,nil,data.rival_lv,nil,true)
    else
        g_setPlayerIcon(self,Image_head_my,g_player.configid,g_player.head_frame)
        g_setPlayerIcon(self,Image_head_other,data.rival_configid,data.rival_headframe)
    end

    -- g_setPlayerIcon(self,Image_head_my,g_player.configid,g_player.head_frame)
    -- g_setPlayerIcon(self,Image_head_other,data.rival_configid,data.rival_headframe)

    Text_name_other:setString(data.rival_name)
    Text_name_my:setString(g_player.name)
    
    Text_result_time:setString(os.date("%Y-%m-%d %H:%M %S", data.create_time))
    Image_win_my:setZOrder(3)
    Image_win_other:setZOrder(3)
    if data.challenger   then
        if data.win == 1 then
            Image_win_other:hide()
            if GAME_NAME == "xiyou" then
                Image_win_my:loadTexture("common_244.png",1)            
            end
            Image_win_my:show()
            Image_result_arrow:loadTexture("common_209.png",1)
            Text_result:setString(g_getStrById(832))
            Text_devotion_num:setString("+"..data.off_score)
            Text_devotion_num:setColor(cc.c3b(92,175,25))
        else
            -- Image_win_my:hide()
            if GAME_NAME == "xiyou" then
                Image_win_my:loadTexture("common_245.png",1)
            end
            Image_win_my:loadTexture("common_245.png",1)
            Image_win_other:hide()
            Image_result_arrow:hide()
            Text_result:setString(g_getStrById(833)) 
            Text_devotion_num:setString(""..data.off_score)   
            Text_devotion_num:setColor(cc.c3b(255,96,96))
        end 
    else
        if data.win == 1 then
            Image_win_my:show()
            Image_win_other:hide()
            Text_result:setString(g_getStrById(924))
            Image_result_arrow:hide()
            Text_devotion_num:setString("+"..data.off_score)
            Text_devotion_num:setColor(cc.c3b(92,175,25))
            if GAME_NAME == "xiyou" then
                Image_win_my:loadTexture("ui_arenavideo_3.png",1)
            end
        else
            -- Image_win_my:hide()
            Image_win_my:loadTexture("common_245.png",1)
            Image_win_other:hide()
            Image_result_arrow:loadTexture("common_210.png",1)
            Text_result:setString(g_getStrById(925))   
            Text_devotion_num:setString(""..data.off_score) 
            Text_devotion_num:setColor(cc.c3b(255,96,96))
            if GAME_NAME == "xiyou" then
                Image_win_my:loadTexture("ui_arenavideo_4.png",1)            
            end
        end   
    end

end

function UIArenaVideo:video(sender)
--    local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
--    reader.battleid = sender.data.battleid
--    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)
    g_fightVideo(sender.data)
end

function UIArenaVideo:onMessage(msgId,reader )
    if msgId == msg_pb.MSGID_ARENA_RANK_LOG_RESP then
        if   reader.returncode == 0 then
            ArenaCache.initArenaLog(reader)
            if #ArenaCache.ArenaLog == 0 then
                self.Image_no_list:show()
            end
            table.sort( ArenaCache.ArenaLog,function(a,b)
                return a.create_time > b.create_time
            end )
            local args = {
                parentUI = self, -- 父节点
                listView = self.ListView_1, -- 列表
                num = 1, --每行多少列
                datas = ArenaCache.ArenaLog, --所有数据
                item = self.Panel_video_near, -- 需要多次创建的控件
                updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
                maxNum = #ArenaCache.ArenaLog, --最大数据  应该跟datas 长度 一样
                itemAction = nil, -- 控件效果 有默认的
                parentLayer = nil, -- 默认参数 可以不传
                boder = nil, -- 默认参数 可以不传 会自动计算
                index = nil, -- 默认参数 可以不传 默认从1 开始
                haveAction = nil, -- 是否要动画
                showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
            }
            self.ListView_1:stopAllActions()
            self.ListView_1:removeAllChildren()
            g_createListViewItemNew(args)
            -- g_createListViewItem(self,self.ListView_1,1,ArenaCache.ArenaLog,self.Panel_video_near,handler(self,self.updateItem),#ArenaCache.ArenaLog)
        end 
    elseif   msgId == msg_pb.MSGID_PLAYER_PLAY_BACK_RESP then
        -- if   reader.returncode == 0 then
        --     g_openDlgWithName("UIFight",DlgManager._border,{battleData = reader.data})
        --     -- self:close()
        -- end 
    end    
end

return UIArenaVideo