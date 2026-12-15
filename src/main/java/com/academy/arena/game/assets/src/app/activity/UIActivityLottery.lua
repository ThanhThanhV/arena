local UIActivityLottery = class("UIActivityLottery",ActBase)

function UIActivityLottery:uiInit()
    self.csbPath = "res/ccs/UIActivityLottery.csb"
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_go, function()
    	g_checkActivityOpenJump(ActBase.RULE_1033)
	end)
end

function UIActivityLottery:drawUI()
	self.ruleneed = {}
	for i,v in ipairs(self.data.rule) do
		if v.ruletype == 1001 then
			self.ruleneed = v
		end
	end
	self.rulereward = {}
	for i,v in ipairs(self.data.rule) do
		if v.condition[2] == self.ruleneed.condition[1] then
			table.insert(self.rulereward, v)
		end
	end
	self.nodes.Text_num:setString(self.ruleneed.condition[1])
	self.nodes.Text_last_num:setString(string.format(g_getStrById(1108), math.min(self.ruleneed.condition[1], self.ruleneed.progress), self.ruleneed.condition[1]))
	if not self.copyText_tips then
		self.copyText_tips = g_createRichLabelByCopy(self.nodes.Text_tips, '')
	end
	self.nodes.Text_last_num:setPositionX(self.nodes.Text_num:getPositionX() + self.nodes.Text_num:getContentSize().width + self.nodes.Image_item:getContentSize().width * self.nodes.Image_item:getScaleX())
	self.copyText_tips:setString(self.ruleneed.describe)
	if self.ruleneed.progress >= self.ruleneed.condition[1] then
		g_gray(self.nodes.Button_go)
		self.nodes.Text_go:setString(g_getStrById(692))
	end
	dump(self.ruleneed)
	dump(self.rulereward)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_day, -- 列表
	    num = 5, --每行多少列
	    datas = self.rulereward, --所有数据
	    item = self.nodes.Panel_day, -- 需要多次创建的控件
	    updateFunc = handler(self,self.drawItemvire), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.rulereward, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #self.rulereward -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIActivityLottery:drawItemvire(item)
	local Image_got = g_seekWidgetByName(item, 'Image_got'):hide()
	local Text_day = g_seekWidgetByName(item, 'Text_day')
	Text_day:setString(string.format(g_getStrById(1093), item.data.index - 1))
	local Panel_item = g_seekWidgetByName(item, 'Panel_item')
	Panel_item:addChild(G_ItemAll:icon({configid = item.data.award[1].configid, netData = item.data.award[1]}))
	g_showItemTips(Panel_item, {configid = item.data.award[1].configid, netData = item.data.award[1]})
	local Panel_get_effect = g_seekWidgetByName(item, 'Panel_get_effect')
	Panel_get_effect:removeAllChildren()
	if item.data.progress >= item.data.condition[1] and item.data.rewardstatus == 0 then
        local effect = GameEffect.createEffect(self,4,39,nil,nil,false)
		effect:setPosition(Panel_get_effect:getContentSize().width/2,Panel_get_effect:getContentSize().height/2)
		effect:setAnimation(0,"animation",true)
		effect:addTo(Panel_get_effect)
		Panel_get_effect.data = item.data
		Panel_get_effect.item = item
		Panel_get_effect.Image_got = Image_got
		self:addTouchEventListenerWithType(Panel_get_effect, handler(self, self.getaward))
    elseif item.data.progress >= item.data.condition[1] and item.data.rewardstatus > 0 then   
        Image_got:show()
    end
end

function UIActivityLottery:updateItem(reader)
	if g_manager:find('UIActivityLottery') then
		if self.selectitem then
			local Panel_get_effect = g_seekWidgetByName(self.selectitem, 'Panel_get_effect')
			self.selectitem.Image_got:show()
			Panel_get_effect:removeAllChildren()
			Panel_get_effect:setTouchEnabled(false)
		end
	end
end

function UIActivityLottery:getaward(sender)
	self.selectitem = sender
 	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
    reader.gmid = self.gmid
    reader.index = sender.data.index
    reader.count = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

return UIActivityLottery