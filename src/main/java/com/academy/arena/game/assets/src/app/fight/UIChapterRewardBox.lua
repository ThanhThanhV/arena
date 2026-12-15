local UIChapterRewardBox = class("UIChapterRewardBox",UIBase)

function UIChapterRewardBox:onInit()
    self.csbPath = "res/ccs/UIChapterRewardBox.csb"
    self:createNode()

    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
    g_seekWidgetByName(self._root,"Text_get"):setString(g_getStrById(126))
    g_seekWidgetByName(self._root,"Text_goto"):setString(g_getStrById(150))
    self.levelReward = g_tabSrc("TAB_StageClear")

    self.Type = self._args.Type
    self.ListView_chapter_reward = g_seekWidgetByName(self._root,"ListView_chapter_reward")
    self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item"):hide()

	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")

	self.planlist = {}
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_20.png",self)
	for i,v in ipairs(g_player.planlist) do
		if v.tid == self.Type then
			self.planlist.tid = v.tid
			self.planlist.val = v.val
			self.planlist.rewardindex = v.rewardindex
		end
	end
	-- dump(self.planlist)
	self:drawListView()

end
function UIChapterRewardBox:jump75()
	self.ListView_chapter_reward:jumpToPercentVertical(((12-self.planlist.rewardindex-1 + 0.6)/(75))*100)
	-- self.ListView_chapter_reward:scrollToItem(12-self.planlist.rewardindex+1, cc.p(0.5,0.5), cc.p(self.Panel_get_item:getAnchorPoint()),5)

end
function UIChapterRewardBox:drawListView()
	self.ListView_chapter_reward:stopAllActions()
	self.ListView_chapter_reward:removeAllItems()
	self.datas = {}
	self:sortListView(self.levelReward)
	for i,v in ipairs(self.levelReward) do
		if v.Type == self.Type then
			table.insert(self.datas,v)
		end
	end
	-- self.ListView_chapter_reward.posY = self.ListView_chapter_reward:getInnerContainer():getPositionY()
    -- for i,v in ipairs(self.datas) do
    --     local Panel_get_item = ListCell:create(self.Panel_get_item, v, i, 6, handler(self,self.updateCells))
    --     self.ListView_chapter_reward:pushBackCustomItem(Panel_get_item)
    -- end
    -- self.ListView_chapter_reward.posY = self.ListView_chapter_reward:getInnerContainer():getPositionY() 


	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_chapter_reward, -- 列表
	    num = 1, --每行多少列
	    datas = self.datas, --所有数据
	    item = self.Panel_get_item, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateCells), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.datas, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 12 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

	-- g_createListViewItem(self.ListView_chapter_reward,self.ListView_chapter_reward,1,datas,self.Panel_get_item,handler(self,self.updateCells))
end

function UIChapterRewardBox:update( ... )
	-- if self.ListView_chapter_reward then
	-- 	local innerSize = self.ListView_chapter_reward:getInnerContainerSize()
 --        local listviewSize = self.ListView_chapter_reward:getContentSize()
 --        local posY = self.ListView_chapter_reward:getInnerContainer():getPositionY()
 --        if posY ~= self.ListView_chapter_reward.posY then
	--         for i,item in ipairs(self.ListView_chapter_reward:getItems()) do
	--             local itemSize = item:getContentSize()
	--             local itemPosY = item:getPositionY()
	--             -- aa = bb +cc 
	--             if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
	--                 item:reload()
	--             else
	--                 item:unload()
	--             end
	--         end
	--         self.ListView_chapter_reward.posY = self.ListView_chapter_reward:getInnerContainer():getPositionY()
 --        end
 --    end
end

function UIChapterRewardBox:sortListView( data )
	local isget = {}
	local other = {}
	for i,v in ipairs(data) do
		if self.planlist.rewardindex >= v.RewardIndex then
			table.insert(isget,v)
		else
			table.insert(other,v)
		end
	end
	self.levelReward = {}
	for i,v in ipairs(other) do
		table.insert(self.levelReward,v)
	end
	for i,v in ipairs(isget) do
		table.insert(self.levelReward,v)
	end
end

function UIChapterRewardBox:updateCells(item)
	if not self.planlist then
		return
	end
	item:show()
	local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.getFunc))
	local Button_goto = g_seekWidgetByName(item,"Button_goto",handler(self,self.gotoFunc))
	local Image_ready_reward = g_seekWidgetByName(item,"Image_ready_reward")
	local Text_chapter = g_seekWidgetByName(item,"Text_chapter")
	local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
	if self.Type == 1 then
		Text_chapter:setString(string.format(g_getStrById(336),item.data.Param) .. string.format("(%s/%s)",g_player.levelid,item.data.Param))
	elseif self.Type == 2 then
		Text_chapter:setString(string.format(g_getStrById(385),item.data.Param,g_player.tower_process,item.data.Param))
	elseif self.Type == 3 then
		Text_chapter:setString(string.format(g_getStrById(758),item.data.Param) .. string.format("(%s/%s)",g_player.levelid,item.data.Param))
	end

	Button_get.tid = item.data.Type
	Button_get.rewardindex = item.data.RewardIndex

-- print("****************",self.planlist.rewardindex,item.data.RewardIndex)
	if self.planlist.rewardindex >= item.data.RewardIndex then --已领取
		Image_ready_reward:show()
		Button_get:hide()
		Button_goto:hide()
	elseif self.planlist.rewardindex < item.data.RewardIndex  and self.planlist.val >= item.data.Param then  --可领取
		Image_ready_reward:hide()
		Button_get:show()
		Button_goto:hide()
		self:addSingleReddot(Button_get,-10,-6,function ( ... )
			return PlayerCache.reddotPalnPassindex(nil,{tid = item.data.Type, val = item.data.Param, index = item.data.RewardIndex})
		end)
		-- self:addReddot(self.__cname, Button_get, -10, -6, PlayerCache.reddotPalnPassindex, 1, {tid = item.data.Type, val = item.data.Param, index = item.data.RewardIndex})
	else --未完成
		Image_ready_reward:hide()
		Button_get:hide()
		Button_goto:show()
	end
	for i,v in ipairs(item.data.u_Reward) do
		local cell = self.Panel_goods:clone()
		local itemData = {}
		itemData.count = v[2]
		-- itemData.star = g_tab("TAB_Item",v[1],"Star")
		local nitem = G_ItemAll:icon({configid = v[1],netData = itemData,nogetway = true})
		g_showItemTips(cell,{configid = v[1],nogetway = true})
		cell:addChild(nitem)
		ListView_reward:pushBackCustomItem(cell)
	end
	-- if item.index == #self.datas then
	-- 	self:showReddot()
	-- end
end

function UIChapterRewardBox:getFunc( sender )
	local reader = player_pb.MSG_PLAYER_GETREWARD_REQ()
	-- print("*******",sender.tid,sender.rewardindex)
	reader.tid = sender.tid
	if sender.rewardindex == (self.planlist.rewardindex + 1) then
		reader.rewardindex = sender.rewardindex
	
		NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GETREWARD_REQ,reader)
	else
		-- print("不准跳着领")
		g_openTips(g_getStrById(741))
	end
end

function UIChapterRewardBox:gotoFunc( )
	if g_manager:find("UIHookFunction") then
		self:closeUI()
	else
		g_openUIBySouceType(1)	
	end
	
	-- g_openDlgWithName("UIHookFunction",DlgManager._view)
end

function UIChapterRewardBox:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLAYER_GETREWARD_RESP then
		if reader.returncode == 0 then
			self.planlist.tid = reader.tid
			print(reader.tid)
			self.planlist.rewardindex = reader.rewardindex
			for i,v in ipairs(g_player.planlist) do
				if v.tid == self.Type then
					v.rewardindex = reader.rewardindex
				end
			end
			self:drawListView()
			-- self:showReddot()
			g_openDlgWithName("UIReward",DlgManager._border,reader.award)
		end
	end
end

function UIChapterRewardBox:closeUI()
	self:releaseChildren()
	self:close()
	if g_manager:find("UIWeakGuide") then
		g_checkWeakGuideOver()
	end
end

function UIChapterRewardBox:releaseChildren()
	self:stopAllActions()
	self.ListView_chapter_reward:stopAllActions()
	self.ListView_chapter_reward:removeAllItems()
end

return UIChapterRewardBox