local UIKingWarRank = class("UIKingWarRank",UIBase)

function UIKingWarRank:onInit()
    self.csbPath = "res/ccs/UIKingWarRank.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_91.png",self)
    self.RankNum = {
        "number_1.png",
        "number_2.png",
        "number_3.png"
    }
    self.week = os.date("%w",g_now_time())
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    self.Panel_rank_show = g_seekWidgetByName(self._root,"Panel_rank_show")
    self.ListView_rank = g_seekWidgetByName(self._root,"ListView_rank")
    --my
    self.Text_rank_all_my = g_seekWidgetByName(self._root,"Text_rank_all_my")
    self.Image_rank_all_my = g_seekWidgetByName(self._root,"Image_rank_all_my")
    self.Image_rankhead_my = g_seekWidgetByName(self._root,"Image_rankhead_my")
    self.Text_rankpower_my_num = g_seekWidgetByName(self._root,"Text_rankpower_my_num")
    self.Text_rank_my_name = g_seekWidgetByName(self._root,"Text_rank_my_name")
    self.Text_my_guild = g_seekWidgetByName(self._root,"Text_my_guild"):hide()
    -- NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_RANK_LIST_REQ)
    self:drawUI()
end

function UIKingWarRank:drawUI()
    g_setPlayerIcon(self,self.Image_rankhead_my,g_player.configid,g_player.head_frame,nil,g_player.lv)
    self.Text_rank_my_name:setString(g_player.name)
    self.Text_rankpower_my_num:setString(g_player.fightpower)
    self.ListView_rank:removeAllItems()
    if CrosspvpCache.finalState == 0 then
        self.Image_rank_all_my:hide()
        self.Text_rank_all_my:setString(g_getStrById(660))
        self.Image_no_list:show() 
        return
    end
    self.rank = CrosspvpCache.getfinalRankbyid(g_player.id)
    if self.rank and self.rank  <= 3 then
        self.Text_rank_all_my:hide()
        self.Image_rank_all_my:show()
        self.Image_rank_all_my:loadTexture(self.RankNum[self.rank],1)
    else
        self.Text_rank_all_my:show()
        self.Image_rank_all_my:hide()
        self.Text_rank_all_my:setString(self.rank or g_getStrById(660))
    end
    if CrosspvpCache.finalRank and #CrosspvpCache.finalRank > 0 then
       g_createListViewItem(self,self.ListView_rank,1,CrosspvpCache.finalRank,self.Panel_rank_show,handler(self,self.updateItem),math.min(100,#CrosspvpCache.finalRank))
    else
         self.Image_no_list:show()    
    end
    
end

function UIKingWarRank:updateItem(item)
    local data = item.data
    local Text_rank_all = g_seekWidgetByName(item,"Text_rank_all")
    local Image_rank_all = g_seekWidgetByName(item,"Image_rank_all")
    local Image_rankhead = g_seekWidgetByName(item,"Image_rankhead")
    local Text_rank_name = g_seekWidgetByName(item,"Text_rank_name")
    local Text_rankpower_num = g_seekWidgetByName(item,"Text_rankpower_num")
    local Text_guild = g_seekWidgetByName(item,"Text_guild")
    local Button_like = g_seekWidgetByName(item,"Button_like")
    local Text_1 = g_seekWidgetByName(item,"Text_1")
    UIBase:addTouchEventListenerWithType(Button_like,function()
        local reader = crosspvp_pb.MSG_CROSSPVP_FINAL_PRAISE_REQ()
        reader.playerid = data.playerid
        printLog(reader)
        NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_PRAISE_REQ,reader)
    end)
    if table.indexOf(CrosspvpCache.praise_ids,data.playerid) or #CrosspvpCache.praise_ids >= g_tab("TAB_GlobleValue",10404,"Value") then
        g_gray(Button_like)
    end
    local Image_numbg = g_seekWidgetByName(item,"Image_1")
    g_loadRankImage(Image_numbg,item.index,self)
    if item.index <=3 then
        Text_rank_all:hide()
        Image_rank_all:show()
        Image_rank_all:loadTexture(self.RankNum[item.index],1)
    else
        Text_rank_all:show()
        Image_rank_all:hide()
        Text_rank_all:setString(item.index)
        if item.index > g_tab("TAB_GlobleValue",10404,"Value") then
            Button_like:hide()
        end
    end
    g_setPlayerIcon(self,Image_rankhead,data.headid,data.frameid,nil,data.lv)
    Text_rank_name:setString("["..data.server_title .."]" ..g_name_decode(data.name))
    Text_rankpower_num:setString(data.fightpower)
    Text_1:setString(data.final_praise)
    UIBase:addTouchEventListenerWithType(Image_rankhead,function()
        g_look_other_player({playerid = data.playerid,serverinstance = data.server_instance })
    end)
end

function UIKingWarRank:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_CROSSPVP_FINAL_RANK_LIST_RESP  then
        if not self.isNotrech then
        	self:drawUI()
        end
        self.isNotrech = false
    elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_PRAISE_RESP and reader.returncode == 0 then
        for i,v in ipairs(reader.award) do
            local award = {}
            award.configid = v.configid
            award.count = v.count
            local str = string.format( g_getStrById(1564),v.configid,v.count )
            g_showListTips(str,2)
        end
        if not reader.award or #reader.award <= 0 then
            g_showTipsById(4598)
        end
        local data = CrosspvpCache.updateRival({reader.info})[1]
        for i,v in ipairs(self.ListView_rank.cells) do
            local Button_like = g_seekWidgetByName(v,"Button_like")
            local Text_1 = g_seekWidgetByName(v,"Text_1")
            if v.data.playerid == data.playerid then
                Text_1:setString(data.final_praise)
                v.data = data
                g_gray(Button_like)
            else
                Text_1:setString(v.data.final_praise)
            end
            if CrosspvpCache.praise_ids and #CrosspvpCache.praise_ids >= g_tab("TAB_GlobleValue",10404,"Value") then
                g_gray(Button_like)
            end
        end
        self.isNotrech = true
        NetWorkManager.sendMsg(msg_pb.MSGID_CROSSPVP_FINAL_RANK_LIST_REQ)
    elseif msgId == msg_pb.MSGID_CROSSPVP_FINAL_GUESS_RESP and reader.returncode == 0 then
        printLog(reader.guess)
    end
end

return UIKingWarRank