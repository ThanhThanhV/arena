local UIExpedBoxReward = class("UIExpedBoxReward",UIBase)

function UIExpedBoxReward:onInit()
    self.csbPath = 'res/ccs/UIExpedBoxReward.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_Sure, handler(self, self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_44.png",self)
    local boxlist = {}
    for j,k in ipairs(g_tabSrc('TAB_ExpeditionTreasure')) do
        if k.Level == self._args.levelid then
            for i,v in ipairs(k.u_Raward) do
            	if not boxlist[v[1]] then
            		boxlist[v[1]] = 0
            	end
            	boxlist[v[1]] = boxlist[v[1]] + v[2]
            end
        end
    end
    local list = {}
    local card
    for k,v in pairs(boxlist) do
        if g_tab('TAB_Item', k, 'ItemType') == 11001 then
            card = {configid = k, count = v, card = true}
        else
            table.insert(list, {configid = k, count = v})
        end
    end
    table.sort(list, function(a, b)
        if g_tab('TAB_Item', a.configid, 'Quality') ~= g_tab('TAB_Item', b.configid, 'Quality') then
            return g_tab('TAB_Item', a.configid, 'Quality') > g_tab('TAB_Item', b.configid, 'Quality')
        end
        if g_tab('TAB_Item', a.configid, 'Sequence') ~= g_tab('TAB_Item', b.configid, 'Sequence') then
            return g_tab('TAB_Item', a.configid, 'Sequence') > g_tab('TAB_Item', b.configid, 'Sequence')
        end
    end)
    if card then
        table.insert(list, 1, card)
    end
    for k,v in ipairs(list) do
    	local Panel_item = self.nodes.Panel_item:clone()
    	Panel_item:addChild(G_ItemAll:icon({configid = v.configid, netData = v}))
        if v.card then
            self:addTouchEventListenerWithType(Panel_item, function()
                g_openDlgWithName("UITipsCard",nil,{data = {configid = g_tab("TAB_Item", v.configid, 'TotemID'), grade = 1, lv = 1}})
            end)
        else
    	   g_showItemTips(Panel_item, {configid = v.configid})
        end
    	self.nodes.ListView_reward:pushBackCustomItem(Panel_item)
    end
end

return UIExpedBoxReward