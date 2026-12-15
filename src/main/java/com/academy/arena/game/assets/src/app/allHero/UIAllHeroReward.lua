local UIAllHeroReward = class("UIAllHeroReward",UIBase)

function UIAllHeroReward:onInit( ... )
    self.csbPath = "res/ccs/UIAllHeroReward.csb"
    self:createNode()

    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))


    self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item")
    self.ListView_chapter_reward = g_seekWidgetByName(self._root,"ListView_chapter_reward")
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_122.png",self)
    self:drawList()
end

function UIAllHeroReward:drawList( ... )
    local data = CompetitionCache.tasklist
	dump(data)
	for i,v in ipairs(data) do
		if v.tasktype == 1 then
			if v.count <= CompetitionCache.fightcount then
				v.sort = 100
			else
				v.sort = 10
			end
		else
			if v.count <= CompetitionCache.wincount then
				v.sort = 100
			else
				v.sort = 10
				
			end
		end	
		if g_isFinishByIndex(CompetitionCache.daytaskmark,v.pos) then
			v.sort = -1
		end	
	end
	table.sort( data,function(a,b)
		return a.sort>b.sort
	end )
    local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_chapter_reward, -- 列表
	    num = 1, --每行多少列
	    datas = data, --所有数据
	    item = self.Panel_get_item, -- 需要多次创建的控件
	    updateFunc = handler(self,self.setItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #data, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIAllHeroReward:setItem(item)
    local data = item.data
	local Text_chapter = g_seekWidgetByName(item,"Text_chapter")
	local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
	local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.getAward)):hide()
	Button_get.data = data
	local Button_goto = g_seekWidgetByName(item,"Button_goto",handler(self,self.goTo))
	local Image_ready_reward = g_seekWidgetByName(item,"Image_ready_reward"):hide()
	if g_isFinishByIndex(CompetitionCache.daytaskmark,data.pos) then
		Button_get:hide()
		Button_goto:hide()
		Image_ready_reward:show()
	else
		if data.tasktype == 1 then
			if data.count <= CompetitionCache.fightcount then
				Button_get:show()
				Button_goto:hide()
				Image_ready_reward:hide()
			else
				Button_get:hide()
				Button_goto:show()
				Image_ready_reward:hide()
			end
		else
			if data.count <= CompetitionCache.wincount then
				Button_get:show()
				Button_goto:hide()
				Image_ready_reward:hide()
			else
				Button_get:hide()
				Button_goto:show()
				Image_ready_reward:hide()
			end
		end	
	end
	if data.tasktype == 1 then
 		Text_chapter:setString(g_str_i188n(data.des).."("..CompetitionCache.fightcount.."/"..data.count..")")
	else
		Text_chapter:setString(g_str_i188n(data.des).."("..CompetitionCache.wincount.."/"..data.count..")")
	end
	ListView_reward:removeAllChildren()
	for i,v in ipairs(data.award) do
		local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
		local goods = self.nodes.Panel_goods:clone()
		goods:addChild(nitem)
		g_showItemTips(goods,{configid = v.configid})
		ListView_reward:pushBackCustomItem(goods)
	end
end

function UIAllHeroReward:getAward(sender)
	local  data = sender.data
	local reader = competition_pb.MSG_COMPETITION_GETTASKREWARD_REQ()
	reader.pos = data.pos
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_GETTASKREWARD_REQ,reader)
end

function UIAllHeroReward:goTo( ... )
	-- dump(self.ListView_chapter_reward.cells)
	-- for i,v in ipairs(self.ListView_chapter_reward.cells) do
	-- 	if v then
	-- 		dump(v.data)
	-- 	end
	-- end
	self:close()
end

function UIAllHeroReward:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_COMPETITION_GETTASKREWARD_RESP then
		printLog(reader)
		if reader.returncode == 0 then
			g_award(reader)
			CompetitionCache.daytaskmark = reader.daytaskmark
			if g_manager:find("UIAllHeroFight") then
				g_manager:find("UIAllHeroFight"):removeRewardRed()
			end
			for i,v in ipairs(self.ListView_chapter_reward.cells) do
				if v and v.data and  v.data.pos == reader.pos then
					-- local Button_get = g_seekWidgetByName(v,"Button_get"):hide()
					-- local Button_goto = g_seekWidgetByName(v,"Button_goto",handler(self,self.goTo))
					-- local Image_ready_reward = g_seekWidgetByName(v,"Image_ready_reward"):hide()
					-- 	Button_get:hide()
					-- 	Button_goto:hide()
					-- 	Image_ready_reward:show()
					self:setItem(v)
					break
				end
			end
		end
	end
end

return UIAllHeroReward