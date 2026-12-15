local UIForceFightVideo = class("UIForceFightVideo", UIBase)

function UIForceFightVideo:initUI()
    self.csbPath = "UI/Prefabs/UIForceFightVideo.prefab"
    self:createNode()
end

function UIForceFightVideo:onInit()
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.Image_no_list = g_seekWidgetByName(self._root, "Image_no_list"):hide()
    self.ListView_1 = g_seekWidgetByName(self._root, "ListView_1")
    self:initLoopListView()

    NetWorkManager.sendMsg(msg_pb.MSGID_WINS_CHALLENGE_RECORD_REQ)
    self:drawUI()
end

function UIForceFightVideo:drawUI()
    if #ForceFightCache.recordList == 0 then
        self.Image_no_list:show()
    else
        self.Image_no_list:hide()
        table.sort(ForceFightCache.recordList, function(a, b)
            return a.create_time > b.create_time
        end)
        self.ListView_1:SetListItemCount(#ForceFightCache.recordList)
    end
end

function UIForceFightVideo:initLoopListView()
    self.ListView_1 = self.ListView_1:GetComponent("LoopGridView")
    self.ListView_1:InitGridView(0, function(gridView, index, row, column)
        if index < 0 then
            return nil
        end

        local objItem = gridView:NewListViewItem("Panel_video_near")
        self:updateItem(objItem.gameObject, ForceFightCache.recordList[index + 1])

        return objItem
    end)
end

function UIForceFightVideo:updateItem(item, data)
    local Image_head_my = g_seekWidgetByName(item, "Image_head_my")
    local Image_head_other = g_seekWidgetByName(item, "Image_head_other")
    local Text_name_my = g_seekWidgetByName(item, "Text_name_my")
    local Text_name_other = g_seekWidgetByName(item, "Text_name_other")
    local Text_result = g_seekWidgetByName(item, "Text_result")
    local Text_win_num = g_seekWidgetByName(item, "Text_win_num")
    local Text_result_time = g_seekWidgetByName(item, "Text_result_time")
    local Image_win_my = g_seekWidgetByName(item, "Image_win_my")
    local Image_win_other = g_seekWidgetByName(item, "Image_win_other")
    local Button_look = g_seekWidgetByName(item, "Button_look")
    ExtendGameObject(Button_look)
    ExtendGameObject(Image_head_my)
    ExtendGameObject(Image_head_other)

    g_setPlayerIcon(self, Image_head_my, tonumber(g_player.configid), tonumber(g_player.head_frame), nil, g_player.lv)
    g_setPlayerIcon(self, Image_head_other, tonumber(data.player.configid) , tonumber(data.player.headframe) , nil, data.player.lv )
    Text_name_my:setString(g_player.name)
    Text_name_other:setString(data.player.name)

    if data.is_win == 1 then
        Image_win_my:show()
        Image_win_other:hide()
        Text_result:setString(g_getStrById(832))
    else
        Image_win_other:show()
        Image_win_my:hide()
        Text_result:setString(g_getStrById(833))
    end

    Text_win_num:setString(g_getStrById(2935) .. ": " .. data.win_num)
    Text_result_time:setString(os.date("%m-%d %H:%M", data.create_time))

    Image_head_my.data = {playerid = g_player.id}
    Image_head_other.data = data.player
    Button_look.data = data.battle_id
    self:addTouchEventListenerWithType(Image_head_my, handler(self, self.lookPlayer))
    self:addTouchEventListenerWithType(Image_head_other, handler(self, self.lookPlayer))
    self:addTouchEventListenerWithType(Button_look, handler(self, self.replayVideo))
end

function UIForceFightVideo:lookPlayer(sender)
    g_look_other_player({
        id = sender.data.playerid
    })
end

function UIForceFightVideo:replayVideo(sender)
    g_fightVideo(sender.data)
end

function UIForceFightVideo:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_WINS_CHALLENGE_RECORD_RESP and reader.returncode == 0 then
        self:drawUI()
    end
end

return UIForceFightVideo
