--升级有礼
local UIActivityTitleLv = class('UIActivityTitleLv', ActBase)

function UIActivityTitleLv:uiInit()
	self.csbPath = 'res/ccs/UIActivityTitleLv.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_4, handler(self, self.openPrivilege))
	self:addTouchEventListenerWithType(self.nodes.Button_4_0, handler(self, self.openPrivilege))

end

function UIActivityTitleLv:drawUI()
	g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_20.png",self)
	table.sort(self.reader.rule, function(a, b)
		if a.rewardstatus ~= b.rewardstatus then
			return a.rewardstatus < b.rewardstatus
		end
		if a.index ~= b.index then
			return a.index < b.index
		end
	end)
	-- self:stopAllActions()
	-- self.nodes.ListView_rally:removeAllChildren()
	local matched = false
	local isactive = false
	for i,v in ipairs(RechargeCache.giftlist) do
		for j,k in ipairs(g_tabSrc('TAB_ActivityChargegift')) do
			if k.giftid == v.giftid and k.privilegeType == 2 then
				matched = true
				if v.buycount >= v.buymax or v.viplv > g_getPlayerVipLevel() then
					isactive = true
				end
				break
			end
		end
		if matched then
			break
		end
	end
	if isactive then
		g_disGray(self.nodes.Button_4_0)
		self.nodes.Text_fastfight_click:setString(g_getStrById(690))
	else
		g_gray(self.nodes.Button_4_0)
		self.nodes.Text_fastfight_click:setString(g_getStrById(1378))
	end
	local str,senconds = g_getTimeLoadString(self.reader.endtime)
	if self.reader.activitytype == 1 then
		self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), g_getStrById(1920)))
	else
		self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), str))
	end
	print('self.nodes.ListView_rally:getItems()', #self.nodes.ListView_rally:getItems())
 	if #self.nodes.ListView_rally:getItems() == 0 then
		local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_rally, -- 列表
		    num = 1, --每行多少列
		    datas = self.reader.rule, --所有数据
		    item = self.nodes.Panel_rally, -- 需要多次创建的控件
		    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.reader.rule, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
	else
		self.nodes.ListView_rally.datas = self.reader.rule
		for i,v in ipairs(self.nodes.ListView_rally.cells) do
			if v ~= "nil" then
				v.data = self.reader.rule[i]
			end
			self:drawItem(v)
		end
	end
end

function UIActivityTitleLv:drawItem(Panel_rally)
	if Panel_rally == 'nil' then
		return
	end
	local rule = Panel_rally.data
	local Text_mission = g_seekWidgetByName(Panel_rally, 'Text_mission')
	Text_mission:setString(rule.describe..string.format(g_getStrById(1108), rule.progress, rule.condition[1]))
	local Text_progress = g_seekWidgetByName(Panel_rally, 'Text_progress')
	--print('rule.condition[5] - rule.condition[4]', rule.condition[5] - rule.condition[4], rule.condition[5] , rule.condition[4])
	--printLog(rule)
	Text_progress:setString(string.format(g_getStrById(1700), rule.condition[5] - rule.condition[4]))
	local Button_go = g_seekWidgetByName(Panel_rally, 'Button_go')
	Button_go.rule = rule
	local Button_get = g_seekWidgetByName(Panel_rally, 'Button_get')
	local Image_get = g_seekWidgetByName(Panel_rally, 'Image_get')
	if rule.rewardstatus > 0 then
		Image_get:show()
		Button_go:hide()
		Button_get:hide()
	else
		if rule.condition[5] - rule.condition[4] > 0 then
			if rule.progress >= rule.condition[1] then
				Button_go:hide()
				Button_get:show()
				Button_get.index = rule.index
				self:addTouchEventListenerWithType(Button_get, handler(self, self.btnGet))
			else
				Button_go:show()
				Button_get:hide()
			end
		else
			Button_go:hide()
			Button_get:show()
			g_gray(Button_get)
		end
	end
	local ListView_item = g_seekWidgetByName(Panel_rally, 'ListView_item')
	ListView_item:removeAllChildren()
	for i,v in ipairs(rule.award) do
		local Panel_item = self.nodes.Panel_item:clone()
		Panel_item:addChild(G_ItemAll:icon({configid = v.configid, netData = v}))
		g_showItemTips(Panel_item, {configid = v.configid, netData = v})
		ListView_item:addChild(Panel_item)
	end
	self:addTouchEventListenerWithType(Button_go, handler(self, self.btnGoto))
end

function UIActivityTitleLv:btnGet(sender)
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.reader.gmid
	reader.index = sender.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivityTitleLv:btnGoto(sender)
	-- local Jumpid = g_tab('TAB_ActivityJump', sender.rule.ruletype, 'Jumpid')
	-- if g_checkCanJump(Jumpid) then
	-- 	-- self:delayFunc(function ()
	-- 		-- g_closeDlgWithName(self.aviewbase.__cname)
	-- 		g_closeActivityView()
	-- 	-- end)
	-- 	g_openUIBySouceType(Jumpid)
	-- end
	g_checkActivityOpenJump(sender.rule.ruletype)
end

function UIActivityTitleLv:updateItem(reader)
	for i,v in ipairs(self.reader.rule) do
		if v.index == reader.index then
			v.rewardstatus = reader.rewardstatus
			break
		end
	end
	self:drawUI()
end

function UIActivityTitleLv:openPrivilege()
	local aviewbase = self.aviewbase
    g_closeActivityView()
    g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 4, aviewbase = aviewbase},9999)
end

return UIActivityTitleLv