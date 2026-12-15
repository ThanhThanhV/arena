local UIActivityInvitePlayer = class("UIActivityInvitePlayer", ActBase)
function UIActivityInvitePlayer:uiInit()
    -- if g_main_home_title then
    -- 	g_main_home_title:hide()
    -- end
    self.csbPath = "res/ccs/UIActivityInvitePlayer.csb"
    self:createNode()
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.ListView_boxs = g_seekWidgetByName(self._root, "ListView_boxs")
    self.Panel_cut = g_seekWidgetByName(self._root, "Panel_cut")
    self.Text_invite_num = g_seekWidgetByName(self.Panel_cut, "Text_invite_num")
    self.Panel_box = g_seekWidgetByName(self._root, "Panel_box")
    self.Panel_item = g_seekWidgetByName(self._root, "Panel_item")
    self.Text_get_num = g_seekWidgetByName(self._root, "Text_get_num")
    g_seekWidgetByName(self._root, "Button_invite", handler(self, self.invite))
    g_seekWidgetByName(self._root, "Button_ques", handler(self, self.openRule))

    NetWorkManager.sendMsg(msg_pb.MSGID_INVITE_TASK_INFO_REQ)
    self.Text_invite_num:setString(g_player.id .. "|" .. g_serverid .. "|" .. g_player.instance)

end

function UIActivityInvitePlayer:invite()
    -- local code = cc.ZipUtils:EncryptStr(g_player.id .. "|" .. g_serverid .. "|" .. g_player.instance, AESKEY)
    local code = g_player.id .. "|" .. g_serverid .. "|" .. g_player.instance
    dump(code)
    -- sdk_copy(code)
    if device.platform == "windows" then
    elseif sdk_copy then
        sdk_copy(code)
    end
    g_showTipsById(4130)
end

function UIActivityInvitePlayer:openRule()
    g_openDlgWithName("UIRule", nil, { 104 })

end

function UIActivityInvitePlayer:updateItem(item)
    local data = item.data
    Text_describe = g_seekWidgetByName(item, "Text_describe")
    ListView_item = g_seekWidgetByName(item, "ListView_item")
    Button_qian = g_seekWidgetByName(item, "Button_qian", handler(self, self.getAward))
    -- Button_qian.index = g_tab("TAB_ShareTask", data.config_id, "Index")
    Button_qian.index = data.config_id

    local drop = g_getRewardByDropId(g_tab("TAB_ShareTask", data.config_id, "Drop"))
    for i, v in ipairs(drop) do
        local Panel_item = self.Panel_item:clone()
        local award = G_ItemAll:icon({ configid = v.configid, netData = v.netData })
        Panel_item:addChild(award)
        g_showItemTips(Panel_item, { configid = v.configid })
        ListView_item:pushBackCustomItem(Panel_item)

    end
    Text_qian = g_seekWidgetByName(item, "Text_qian")
    Text_last = g_seekWidgetByName(item, "Text_last")
    Text_describe:setString(g_tab("TAB_ShareTask", data.config_id, "s_Desc"))
    Text_last:setString(data.firends .. "/" .. data.need_firends)
    -- 领取状态
    if data.firends < data.need_firends then
        g_gray(Button_qian)
    else
        if data.is_award == 1 then
            g_gray(Button_qian)
            Text_qian:setString(g_getStrById(846))
        else
            g_disGray(Button_qian)
        end
    end

end

function UIActivityInvitePlayer:getAward(sender)
    dump(sender.index)
    local task = g_tab("TAB_ShareTask", sender.index)
    local reader = invite_pb.MSG_INVITE_AWARD_REQ()
    reader.config_id = sender.index
    NetWorkManager.sendMsg(msg_pb.MSGID_INVITE_AWARD_REQ, reader)

end

function UIActivityInvitePlayer:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_INVITE_TASK_INFO_RESP then
        if reader.returncode == 0 then
            table.sort(reader.info, function(a, b)
                local progressA = a.firends / a.need_firends
                local progressB = b.firends / b.need_firends
                -- 领取状态
                if a.is_award ~= b.is_award then
                    return a.is_award < b.is_award
                end
                -- 进度
                if progressA ~= progressB then
                    return progressB < progressA
                end
                -- 索引
                if a.config_id ~= b.config_id then
                    return a.config_id < b.config_id
                end
                -- return g_sort_table_min(a, b, { "is_award", "config_id" })
            end)
            local args = {
                parentUI = self, -- 父节点
                listView = self.ListView_boxs, -- 列表
                num = 1, --每行多少列
                datas = reader.info, --所有数据
                item = self.Panel_box, -- 需要多次创建的控件
                updateFunc = handler(self, self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
                maxNum = #reader.info, --最大数据  应该跟datas 长度 一样
                itemAction = nil, -- 控件效果 有默认的
                parentLayer = nil, -- 默认参数 可以不传
                boder = nil, -- 默认参数 可以不传 会自动计算
                index = nil, -- 默认参数 可以不传 默认从1 开始
                haveAction = nil, -- 是否要动画
                showNum = 10 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
            }
            g_createListViewItemNew(args)
            self.Text_get_num:setString(reader.invited_firends)
        end
    elseif msgId == msg_pb.MSGID_INVITE_AWARD_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            NetWorkManager.sendMsg(msg_pb.MSGID_INVITE_TASK_INFO_REQ)
        end
    end
end

return UIActivityInvitePlayer
