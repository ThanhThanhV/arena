local UIForceFightRank = class("UIForceFightRank", UIBase)

function UIForceFightRank:initUI()
    self.csbPath = "UI/Prefabs/UIForceFightRank.prefab"
    self:createNode()
end

function UIForceFightRank:onInit()
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.RankNum = {"number_1.png", "number_2.png", "number_3.png"}
    self.Image_no_list = g_seekWidgetByName(self._root, "Image_no_list")
    self.Panel_rank_show = g_seekWidgetByName(self._root, "Panel_rank_show")
    self.ListView_rank = g_seekWidgetByName(self._root, "ListView_rank")
    self:initLoopListView()

    -- my
    self.Text_rank_all_my = g_seekWidgetByName(self._root, "Text_rank_all_my")
    self.Image_rank_all_my = g_seekWidgetByName(self._root, "Image_rank_all_my")
    self.Image_rankhead_my = g_seekWidgetByName(self._root, "Image_rankhead_my")
    self.Text_rankpower_my_num = g_seekWidgetByName(self._root, "Text_rankpower_my_num")
    self.Text_rank_my_name = g_seekWidgetByName(self._root, "Text_rank_my_name")
    self.Text_tryouts = g_seekWidgetByName(self._root, "Text_tryouts")

    NetWorkManager.sendMsg(msg_pb.MSGID_WINS_RANK_REQ)
    self:drawUI()
end

function UIForceFightRank:drawUI()
    if ForceFightCache.winsInfo.rank == 0 then
        self.Image_rank_all_my:hide()
        self.Text_rank_all_my:setString(g_getStrById(660))
    elseif ForceFightCache.winsInfo.rank <= 3 then
        self.Text_rank_all_my:hide()
        self.Image_rank_all_my:show()
        ExtendGameObject(self.Image_rank_all_my)
        self.Image_rank_all_my:loadTexture(self.RankNum[ForceFightCache.winsInfo.rank], 1)
    else
        self.Text_rank_all_my:show()
        self.Image_rank_all_my:hide()
        self.Text_rank_all_my:setString(ForceFightCache.winsInfo.rank)
    end

    ExtendGameObject(self.Image_rankhead_my)
    g_setPlayerIcon(self, self.Image_rankhead_my, g_player.configid, g_player.head_frame, nil, g_player.lv)
    self.Image_rankhead_my.data = {}
    self.Image_rankhead_my.data.playerid = g_player.id
    self:addTouchEventListenerWithType(self.Image_rankhead_my, handler(self, self.lookPlayer))
    self.Text_rank_my_name:setString(g_player.name)
    self.Text_rankpower_my_num:setString(g_player.fightpower)
    self.Text_tryouts:setString(ForceFightCache.winsInfo.max_win_num)
    if #ForceFightCache.rank == 0 then
        self.Image_no_list:show()
    else
        self.Image_no_list:hide()
    end
    self.ListView_rank:SetListItemCount(#ForceFightCache.rank)
end

function UIForceFightRank:initLoopListView()
    self.ListView_rank = self.ListView_rank:GetComponent("LoopGridView")
    self.ListView_rank:InitGridView(0, function(gridView, index, row, column)
        if index < 0 then
            return nil
        end

        local objItem = gridView:NewListViewItem("Panel_rank_show")
        self:updateItem(objItem.gameObject, ForceFightCache.rank[index + 1], index + 1)

        return objItem
    end)
end

function UIForceFightRank:updateItem(item, data, index)
    ExtendGameObject(item)
    item.index = index
    local Text_rank_all = g_seekWidgetByName(item, "Text_rank_all")
    local Image_rank_all = g_seekWidgetByName(item, "Image_rank_all")
    ExtendGameObject(Image_rank_all)
    local Image_rankhead = g_seekWidgetByName(item, "Image_rankhead")
    ExtendGameObject(Image_rankhead)
    local Text_rank_name = g_seekWidgetByName(item, "Text_rank_name")
    local Text_rankpower_num = g_seekWidgetByName(item, "Text_rankpower_num")
    local Text_tryouts_my = g_seekWidgetByName(item, "Text_tryouts_my")
    local Image_1 = g_seekWidgetByName(item, "Image_1")
    local Image_light = g_seekWidgetByName(item, "Image_light")

    g_loadTextureByCode(Image_1, "res/icon/UIRank/rank_black_" .. math.min(index, 4) .. ".png", self)
    if item.index <= 3 then
        Text_rank_all:hide()
        Image_rank_all:show()
        Image_rank_all:loadTexture(self.RankNum[item.index], 1)
    else
        Text_rank_all:show()
        Image_rank_all:hide()
        Text_rank_all:setString(item.index)
    end

    if tonumber(data.playerid) == g_player.id then
        Image_light:show()
    else
        Image_light:hide()
    end
    g_setPlayerIcon(self, Image_rankhead, tonumber(data.configid), tonumber(data.headframe), nil, data.lv)
    if data.servername and data.servername ~= '' then
        Text_rank_name:setString('[' .. data.servername .. ']' .. data.name)
    else
        Text_rank_name:setString('[S' .. data.serverid .. ']' .. data.name)
    end
    Text_rankpower_num:setString(data.power)
    Text_tryouts_my:setString(data.max_win_num)
    Image_rankhead.data = {playerid = data.playerid, instance = data.servertitle}
    self:addTouchEventListenerWithType(Image_rankhead, handler(self, self.lookPlayer))
end

function UIForceFightRank:lookPlayer(sender)
    g_look_other_player({
        id = sender.data.playerid
    })
end

function UIForceFightRank:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_WINS_RANK_RESP and reader.returncode == 0 then
        self:drawUI()
    end
end

return UIForceFightRank
