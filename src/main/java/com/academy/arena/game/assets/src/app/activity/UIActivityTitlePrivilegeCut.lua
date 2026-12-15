--特权礼包
local UIActivityTitlePrivilegeCut = class('UIActivityTitlePrivilegeCut', ActBase)

function UIActivityTitlePrivilegeCut:uiInit()
	self.csbPath = 'res/ccs/UIActivityTitlePrivilegeCut.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_ques, handler(self, self.showRules))
	g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_31.png",self)
	self.open = true
end

function UIActivityTitlePrivilegeCut:drawUI()
	if not self.open then
		return
	end
	self.open = false
	self:stopAllActions()
	self.nodes.ListView_rally:removeAllChildren()

	local str,senconds = g_getTimeLoadString(self.reader.endtime)
	self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), str))
	local rules = {}
	for i,v in ipairs(self.reader.rule) do
		if v.ruletype ~= 4012 then
			printLog(v)
			table.insert(rules, v)
		end
	end
	table.sort(rules, function(a, b)
		if a.rewardstatus ~= b.rewardstatus then
			return a.rewardstatus < b.rewardstatus
		end
		if a.index ~= b.index then
			return a.index < b.index
		end
	end)
	g_createListViewItem(self, self.nodes.ListView_rally, 1, rules, self.nodes.Panel_rally, handler(self,self.drawItem), #rules)
end

function UIActivityTitlePrivilegeCut:drawItem(sender)
	local rule = sender.data
	local Text_mission = g_seekWidgetByName(sender, 'Text_mission')
	Text_mission:setString(sender.data.describe)
	local Text_progress = g_seekWidgetByName(sender, 'Text_progress')
	Text_progress:setString(string.format(g_getStrById(1108), sender.data.progress, sender.data.condition[1]))
	local Button_go = g_seekWidgetByName(sender, 'Button_go')
	Button_go.rule = rule
	self:addTouchEventListenerWithType(Button_go, handler(self, self.btnGo))
	local Button_get = g_seekWidgetByName(sender, 'Button_get'):hide()
	local Image_get = g_seekWidgetByName(sender, 'Image_get'):hide()
	local Text_go = g_seekWidgetByName(sender, 'Text_go')
	local Text_14 = g_seekWidgetByName(sender, 'Text_14')
	local Gift = RechargeCache.getRechargeDataByChargeid(rule.condition[2])
	Button_go.data = Gift
	Text_14:setString(string.format("%s%s", g_getCoinCharacterByCoin(Gift), rule.condition[4]) )
	local Text_progress = g_seekWidgetByName(sender, 'Text_progress')
	Text_progress:setString(string.format(g_getStrById(969),rule.condition[1] - rule.progress ))
	Text_go:setString(g_getChannelPaypriceByPaydata(Gift) ) 
	if rule.condition[1] <= rule.progress then
        g_gray(Button_go)
    end
	local ListView_item = g_seekWidgetByName(sender, 'ListView_item')
	ListView_item:removeAllChildren()
	for i,v in ipairs(sender.data.award) do
		local Panel_item = self.nodes.Panel_item:clone()
		local Item = G_ItemAll:icon({configid = v.configid, netData = v})
		Panel_item:addChild(Item)
		g_showItemTips(Panel_item, {configid = v.configid, netData = v})
		ListView_item:addChild(Panel_item)
	end
end

function UIActivityTitlePrivilegeCut:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 and reader.gmid == self.reader.gmid then
            for i,v in ipairs(self.nodes.ListView_rally.cells) do
            	if v.data.index == reader.index then
					local Text_progress = g_seekWidgetByName(v, 'Text_progress')
					local Button_go = g_seekWidgetByName(v, 'Button_go')
					v.data.progress = v.data.progress + 1
					Text_progress:setString(string.format(g_getStrById(969),v.data.condition[1] - v.data.progress ))
					if v.data.condition[1] <= v.data.progress then
				        g_gray(Button_go)
				    end
            	end
            end
        end
	end
end

function UIActivityTitlePrivilegeCut:btnGo(sender)
	local info = sender.data
    self.button = sender
    local args = {
            recharId = info.product, --商品id
            productName =info.title, --商品名
            productDes =info.describe, --商品描述
            price = info.price, -- 价格
            currency =info.currency, --币种 cyn  usd
            rechargeproduct = info.rechargeproduct,
            commodityid     = info.commodityid,
        }
    g_payFunc(args)
end

function UIActivityTitlePrivilegeCut:showRules()
	g_openDlgWithName("UIRule",nil,{49, self.reader.des})
end

return UIActivityTitlePrivilegeCut