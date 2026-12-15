--积天豪礼
local UIActivityTitleHaoCum = class('UIActivityTitleHaoCum', ActBase)

function UIActivityTitleHaoCum:uiInit()
	self.csbPath = 'res/ccs/UIActivityTitleHaoCum.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_tips, handler(self, self.showRules))
	g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_5.png",self)
end

function UIActivityTitleHaoCum:drawUI()
	-- self:stopAllActions()
	-- self.nodes.ListView_rally:removeAllChildren()

	-- printLog(self.reader)
	-- local str,senconds = g_getTimeLoadString(self.reader.endtime)
	-- self.nodes.Text_residuals:setString(g_getStrById(1679))--string.format(g_getStrById(1405), str)
	print("==========================------------",string.format(g_getStrById(1405), str))
	-- self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), str))
	table.sort(self.reader.rule, function(a, b)
		if a.rewardstatus ~= b.rewardstatus then
			return a.rewardstatus < b.rewardstatus
		end
		if a.index ~= b.index then
			return a.index < b.index
		end
	end)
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
	-- g_createListViewItem(self, self.nodes.ListView_rally, 1, self.reader.rule, self.nodes.Panel_rally, handler(self,self.drawItem), #self.reader.rule)
end

function UIActivityTitleHaoCum:drawItem(sender)
	if sender == 'nil' then
		return
	end
	local rule = sender.data
	local Text_mission = g_seekWidgetByName(sender, 'Text_mission')
	Text_mission:setString(sender.data.describe)
	local Text_progress = g_seekWidgetByName(sender, 'Text_progress')
	Text_progress:setString(string.format(g_getStrById(1108), sender.data.progress, sender.data.condition[1]))
	local Button_go = g_seekWidgetByName(sender, 'Button_go')
	Button_go.rule = rule
	self:addTouchEventListenerWithType(Button_go, handler(self, self.btnGo))
	local Button_get = g_seekWidgetByName(sender, 'Button_get')
	local Image_get = g_seekWidgetByName(sender, 'Image_get')
	if rule.rewardstatus > 0 then
		Image_get:show()
		Button_go:hide()
		Button_get:hide()
	else
		if rule.progress >= rule.condition[1] then
			Button_go:hide()
			Button_get:show()
			Button_get.index = rule.index
			self:addTouchEventListenerWithType(Button_get, handler(self, self.btnGet))
		else
			Button_go:show()
			Button_get:hide()
		end
	end
	local ListView_item = g_seekWidgetByName(sender, 'ListView_item')
	ListView_item:removeAllChildren()
	--dump(#sender.data.award)
	for i,v in ipairs(sender.data.award) do
		local Panel_item = self.nodes.Panel_item:clone()
		local Item = G_ItemAll:icon({configid = v.configid, netData = v})
		Panel_item:addChild(Item)
		g_showItemTips(Panel_item, {configid = v.configid, netData = v})
		ListView_item:addChild(Panel_item)
	end
end

function UIActivityTitleHaoCum:updateItem(reader)
	for i,v in ipairs(self.nodes.ListView_rally.cells) do
		if v.data.index == reader.index then
			v.data.rewardstatus = reader.rewardstatus
			self:drawUI(v)
			break
		end
	end
end

function UIActivityTitleHaoCum:btnGet(sender)
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.gmid
	reader.index = sender.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivityTitleHaoCum:btnGo(sender)
	-- local Jumpid = g_tab('TAB_ActivityJump', sender.rule.ruletype, 'Jumpid')
	-- if Jumpid then 
	-- 	if g_checkCanJump(Jumpid) then
	-- 		-- self:delayFunc(function ()
	-- 			-- g_closeDlgWithName(self.aviewbase.__cname)
	-- 			g_closeActivityView()
	-- 		-- end)
	-- 		g_openUIBySouceType(Jumpid)
	-- 	end
	-- else
	-- 	print("-=-=-=-=-=-=-=-=-=-=-=此活动跳转没有",sender.rule.ruletype)
	-- end
	g_checkActivityOpenJump(sender.rule.ruletype)
end

function UIActivityTitleHaoCum:showRules()
	if self.reader.des and self.reader.des ~= "" then
		g_openDlgWithName("UIRule",nil, {nil,self.reader.des})
	else
		if self.reader.picture == 1 then
			g_openDlgWithName("UIRule",nil,{48})
		else
			g_openDlgWithName("UIRule",nil,{49})
		end
	end	
end

return UIActivityTitleHaoCum