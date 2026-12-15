local UIForceFightTask = class("UIForceFightTask", UIBase)

local ForceFightCache = ForceFightCache

function UIForceFightTask:initUI()
    self.csbPath = "UI/Prefabs/UIForceFightTask.prefab"
    self:createNode()
end

function UIForceFightTask:onInit()
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    NetWorkManager.sendMsg(msg_pb.MSGID_WINS_TASK_INFO_REQ)
    self:drawUI()
end

function UIForceFightTask:drawUI()
    self.winsInfo = ForceFightCache.winsInfo
    local content = g_seekWidgetByName(self.nodes.ListView_reward, "Content")
    local taskCfg = g_tabSrc("TAB_WinsTask")
    content:removeAllChildren()
    for i, cfg in ipairs(taskCfg) do
        local taskData = ForceFightCache.taskList[i]
        local item = self.nodes.Panel_reward:clone()
        local Text_name = g_seekWidgetByName(item, "Text_name")
        local Text_num = g_seekWidgetByName(item, "Text_num")
        local ListView_item = g_seekWidgetByName(item, "ListView_item")
        local Image_received = g_seekWidgetByName(item, "Image_received")
        local Button_get = g_seekWidgetByName(item, "Button_get", handler(self, self.rewardGet))
        local Button_go = g_seekWidgetByName(item, "Button_go", handler(self, self.goFight))
        Text_name:setString(cfg.s_Desc)
        Text_num:setString(string.format("%s/%s", ForceFightCache.task_schedule, cfg.Round))
        ExtendGameObject(Button_get)
        Button_get.task_id = 0
        Button_get:hide()
        Button_go:hide()
        Image_received:hide()
        ListView_item:removeAllChildren()
        if taskData then
            if taskData.is_awrd == 1 then -- 已领取
                Image_received:show()
            else -- 可领取
                Button_get.task_id = i
                Button_get:show()
            end
        else -- 可领取
            if ForceFightCache.task_schedule >= cfg.Round then
                Button_get.task_id = i
                Button_get:show()
            else -- 未达成
                Button_go:show()
            end
        end

        local datas = LocalData.getDropData(cfg.DropID)
        for i, itemData in ipairs(datas) do
            local com = G_ItemAll:icon({
                configid = itemData.DropItemID,
                netData = {
                    count = itemData.MaxDropNum
                }
            }).gameObject
            g_showItemTips(com, {
                configid = itemData.DropItemID
            }, nil, self.nodes.ListView_reward.gameObject)
            ListView_item:addChild(com)
        end
        content:addChild(item)
    end
end

function UIForceFightTask:rewardGet(sender)
    if sender.task_id ~= 0 then
        local reader = wins_pb.MSG_WINS_TASK_AWARD_REQ()
        reader.task_id = sender.task_id
        NetWorkManager.sendMsg(msg_pb.MSGID_WINS_TASK_AWARD_REQ, reader)
    end
end

function UIForceFightTask:goFight()
    -- if self.winsInfo.status == 0 or self.winsInfo.status == 3 then
    --     if self.winsInfo.use_challenge_count >= self.winsInfo.challenge_count then
    --         g_showTipsById(1991)
    --     else
    --         NetWorkManager.sendMsg(msg_pb.MSGID_WINS_MATE_REQ)
    --     end
    -- else
        self:close()
        -- g_openDlgWithName("UIForceFightNow", DlgManager._ui)
    -- end
end

function UIForceFightTask:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_WINS_TASK_INFO_RESP and reader.returncode == 0 then
        self:drawUI()
    -- elseif msgId == msg_pb.MSGID_WINS_MATE_RESP then
    --     self:close()
    end
end

return UIForceFightTask
