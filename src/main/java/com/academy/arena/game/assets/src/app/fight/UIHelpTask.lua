local UIHelpTask = class('UIHelpTask', UIBase)

function UIHelpTask:onInit()
	self.csbPath = 'res/ccs/UIHelpTask.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_129.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.nodes.Panel_effect.initpos = cc.p(self.nodes.Panel_effect:getPosition())
	self.nodes.Panel_model.initpos = cc.p(self.nodes.Panel_model:getPosition())
	self:drawUI()
end

function UIHelpTask:drawUI()
	self:stopAllActions()
	self.nodes.ListView_task:removeAllChildren()
	local plannum = 0
	for i,v in ipairs(MissionCache.helptask) do
		if v.status == 1 then
			plannum = plannum + 1
		end
	end
	self.nodes.Text_progress_num:setString(plannum..'/'..#MissionCache.helptask)
	self.nodes.LoadingBar_progress:setPercent(math.floor(plannum/#MissionCache.helptask*100))
	self.nodes.Text_help_skill_des:setString(g_getStrById(2384))
	for i,v in ipairs({self.nodes.Panel_effect, self.nodes.Panel_model}) do
		v:stopAllActions()
		v:removeAllChildren()
		v:setPosition(v.initpos)
		local MoveBy = cc.MoveBy:create(0.6, cc.p(0,-7))
		local CallFunc = cc.CallFunc:create(function ()
			local RepeatForever = cc.RepeatForever:create(
				cc.Sequence:create(
					cc.MoveBy:create(1.2, cc.p(0,14)),
					cc.MoveBy:create(1.2, cc.p(0,-14))
				)
			)
			v:runAction(RepeatForever)
		end)
		v:runAction(cc.Sequence:create(MoveBy, CallFunc))
	end
	local model = GameEffect.createEffect(self,4, 160, nil, nil, false, true)
	model:setScale(0.6)
	model:setPosition(self.nodes.Panel_effect:getContentSize().width / 2, 0)
	model:addTo(self.nodes.Panel_effect)
	model:setAnimation(1, 'black', true)
	local sketch = GameEffect.createEffect(self,3,100000,nil,nil,false,true)
	sketch:setPosition(cc.p(self.nodes.Panel_model:getContentSize().width/2,0))
	sketch:setAnimation(0,"holdon",true)
	sketch:addTo(self.nodes.Panel_model)
	sketch:setScale(0.5)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_task, -- 列表
	    num = 2, --每行多少列
	    datas = MissionCache.helptask, --所有数据
	    item = self.nodes.Panel_task, -- 需要多次创建的控件
	    updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #MissionCache.helptask, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIHelpTask:drawItem(item)
	local Task = g_tab("TAB_SupportTask", item.data.configid)
	local Text_task_content = g_seekWidgetByName(item, 'Text_task_content')
	Text_task_content:setString(Task.s_Des..string.format(g_getStrById(1108), item.data.progress, Task.Progress))
	g_setLabelScale(Text_task_content)
	local Button_go = g_seekWidgetByName(item, 'Button_go'):hide()
	local Button_get = g_seekWidgetByName(item, 'Button_get'):hide()
	local Image_get_over = g_seekWidgetByName(item, 'Image_get_over'):hide()
	if item.data.status == 1 then
		Image_get_over:show()
	else
		if (item.data.progress >= Task.Progress and Task.Type ~= 13 and Task.Type ~= 27) or (Task.Type == 13 and g_player.lv  >= Task.u_Param[1] ) or (Task.Type == 27 and g_player.fightpower  >= data.u_Param[1]) then
			Button_get:show()
			Button_get.data =  item.data
			self:addReddot(self.__cname, Button_get, -6, -7, nil, 1, nil, nil, 'noinsert')
			self:addTouchEventListenerWithType(Button_get, handler(self, self.toget))
		else
			Button_go:show()
			Button_go.data =  item.data
			self:addTouchEventListenerWithType(Button_go, handler(self, self.togo))
		end
	end
	local Panel_item = g_seekWidgetByName(item, 'Panel_item')
	local Drop = g_getRewardByDropId(Task.Dropid)
	local Item = G_ItemAll:icon({configid = Drop[1].configid, netData = Drop[1].netData})
	g_showItemTips(Panel_item, {configid = Drop[1].configid, netData = Drop[1].netData})
	Panel_item:addChild(Item)
end

function UIHelpTask:togo(sender)
	g_openUIBySouceType(g_tab("TAB_SupportTask", sender.data.configid, 'Jump'))
end

function UIHelpTask:toget(sender)
	local reader = mission_pb.MSG_MISSION_GET_REWARD_REQ()
	reader.configid = sender.data.configid
	reader.datatype = 7
	NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_GET_REWARD_REQ,reader)
end

function UIHelpTask:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_MISSION_GET_REWARD_RESP and reader.returncode == 0 then
		if MissionCache.isRelieferOpen() then
			self:close()
				
				NetWorkManager.sendMsg(msg_pb.MSGID_SUPPORTVEHICLE_OPEN_REQ)
			g_openDlgWithName('UISupportOpen', nil, {Sourceid = 113})
			g_award(reader)
		else
			g_award(reader)
			self:drawUI()
		end
	end
end

return UIHelpTask