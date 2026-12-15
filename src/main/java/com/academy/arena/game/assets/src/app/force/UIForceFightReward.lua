local UIForceFightReward = class("UIForceFightReward", UIBase)

local ForceFightCache = ForceFightCache

function UIForceFightReward:initUI()
    self.csbPath = "UI/Prefabs/UIForceFightReward.prefab"
    self:createNode()
end

function UIForceFightReward:onInit()
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.datas = g_tabSrc("TAB_WinsFight")
    self:initLoopListView()
    self.ListView_goods:SetListItemCount(#self.datas)
end

function UIForceFightReward:initLoopListView()
    self.ListView_goods = self.nodes.ListView_goods:GetComponent("LoopGridView")
    self.ListView_goods:InitGridView(0, function(gridView, index, row, column)
        if index < 0 then
            return nil
        end

        local objItem = gridView:NewListViewItem("Panel_goods")
        self:updateItem(objItem.gameObject, self.datas[index + 1])

        return objItem
    end)
end

function UIForceFightReward:updateItem(item, data)
    local ListView_item = g_seekWidgetByName(item, "ListView_item")
    local Text_class = g_seekWidgetByName(item, "Text_class")
    Text_class:setString(string.format(g_getStrById(4498), data.Round))
    ListView_item:removeAllChildren()
    local datas = LocalData.getDropData(data.DropID)
    for i, itemData in ipairs(datas) do
        local com = G_ItemAll:icon({
            configid = itemData.DropItemID,
            netData = {
                count = itemData.MaxDropNum
            }
        }).gameObject
        g_showItemTips(com, {
            configid = itemData.DropItemID
        }, nil, self.nodes.ListView_goods.gameObject)
        ListView_item:addChild(com)
    end
end

return UIForceFightReward
