local UIForceFightBox = class("UIForceFightBox", UIBase)

function UIForceFightBox:initUI()
    self.csbPath = "UI/Prefabs/UIForceFightBox.prefab"
    self:createNode()
end

function UIForceFightBox:onInit()
    self.reward = self._args[1]
    self:loadIcon(self.nodes.Image_title, "UITitle", "title_51")

    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    g_seekWidgetByName(self._root, "Text_sure")

    self.Button_Sure = g_seekWidgetByName(self._root, "Button_Sure", handler(self, self.closeUI))
    self.Text_des = g_seekWidgetByName(self._root, "Text_des")
    if self._args[2] and type(self._args[2]) ~= "table" then
        self.Text_des:setString(self._args[2])
    end
    self.ListView_reward = g_seekWidgetByName(self._root, "ListView_reward")
    self.Panel_item = g_seekWidgetByName(self._root, "Panel_item")

    local rewardData = self._reader
    local layout = nil
    local num = 3
    local boder = 0

    if #self.reward <= 3 then
        for i, v in ipairs(self.reward) do
            v.configid = tonumber(v.configid)
            local goodsInfo = g_tab("TAB_Item", v.configid)
            local item = self.Panel_item:clone()

            local nitem = G_ItemAll:icon({
                configid = v.configid,
                netData = v
            }).gameObject
            item:addChild(nitem)
            g_showItemTips(nitem, {
                configid = v.configid
            })

            self.ListView_reward:addChild(item)

            item:setScale(Vector3.New(1, 1, 1))
            nitem:setScale(Vector3.New(1, 1, 1))
        end
    else
        for i, v in ipairs(self.reward) do
            local _item = self.Panel_item:clone()
            self.ListView_reward:addChild(_item)
            _item:SetScale(Vector3.New(1, 1, 1))
            self:updateItem(_item, v)
        end
    end
end

function UIForceFightBox:closeUI()
    if self._args[4] == 'UIActivityParty' or self._args[4] == 'UIActivityCaden' then
        self._args[3](self._args[2])
    end
    self:close()
end

function UIForceFightBox:updateItem(item, data)
    dump(data)
    local nitem = G_ItemAll:icon({
        configid = data.configid,
        netData = {
            count = data.count
        }
    }).gameObject
    g_showItemTips(item, {
        configid = data.configid
    })
    item:addChild(nitem)
    nitem:SetScale(Vector3.New(1, 1, 1))
end

return UIForceFightBox
