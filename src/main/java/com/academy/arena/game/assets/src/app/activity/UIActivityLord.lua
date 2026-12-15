-- 夺宝
local UIActivityLord = class('UIActivityLord', ActBase)

function UIActivityLord:uiInit()
	self.csbPath = 'res/ccs/UIActivityLord.csb'
	self:createNode()
	self.tabindex = 1
	self.isFrist = true
	self.nodes.Button_mission.index = 1
	self.nodes.Button_loot.index = 2
	self.btns = {self.nodes.Button_mission, self.nodes.Button_loot}
	self.texts = {self.nodes.Text_mission,self.nodes.Text_loot}
	self:addTouchEventListenerWithType(self.nodes.Button_details, handler(self, self.showdetail))
	self:addTouchEventListenerWithType(self.nodes.Button_mission, handler(self, self.selectTab))
	self:addTouchEventListenerWithType(self.nodes.Button_loot, handler(self, self.selectTab))
	self.delTime = 0
	self.nodes.Button_one.index = 1
	self.nodes.Button_ten.index = 2
	self:addTouchEventListenerWithType(self.nodes.Button_one,handler(self,self.lootAward))
	self:addTouchEventListenerWithType(self.nodes.Button_ten,handler(self,self.lootAward))
	self:addTouchEventListenerWithType(self.nodes.Button_probability,handler(self,self.openProbability))
	g_seekWidgetByName(self._root,"Text_one")
	g_seekWidgetByName(self._root,"Text_ten")
	g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_16.png",self)
	self.lootItems = {}
	for i=1,12 do
		self.lootItems[i] = g_seekWidgetByName(self._root, "Panel_item_"..i)
		
		self.lootItems[i].Image_select_show = g_seekWidgetByName(self.lootItems[i], "Image_select_show")
		self.lootItems[i].item = g_seekWidgetByName(self.lootItems[i], "item")
	end
end

function UIActivityLord:openProbability()
	g_openDlgWithName("UIProbability",nil,{chooseType = 1020})
end

function UIActivityLord:missReddot()
	
	for i,v in ipairs(self.data.rule) do
		if v.progress >=v.condition[1] and v.rewardstatus < 1 and  v.ruletype ~= 1041 then
			return true
		end
	end
end

function UIActivityLord:lootReddot()
	
	for i,v in ipairs(self.data.rule) do
		if   v.ruletype == 1041 then
			if ItemCache.getItemCount(v.condition[2]) >0 then
				return true
			end
		end
	end
end

function UIActivityLord:drawUI()
	-- dump(self.data)
	dump(ActivityCache.getActivityDesp(self.data.activityid, self.data.picture).Pictureid)
	g_loadTextureByCode(self.nodes.Image_activity_show, 'res/icon/UIActivity/activtiy_pub_'..ActivityCache.getActivityDesp(self.data.activityid, self.data.picture).Pictureid..'.png',self)

	-- self:remReddot(self.nodes.Button_mission)
	-- self:remReddot(self.nodes.Button_loot)
	if not self.nodes.Button_mission.imagePush then
		self:addReddot(self.__cname, self.nodes.Button_mission, -15, -15, handler(self,self.missReddot), 1)
	end
	if not self.nodes.Button_loot.imagePush then
		self:addReddot(self.__cname, self.nodes.Button_loot, -15, -15, handler(self,self.lootReddot), 1)
	end	
	self:showReddot()
	self.box = {}
	self.lootItem = {}
	self.missionTask = {}
	self.overTimes = 0
	for i,v in ipairs(self.data.rule) do
        if v.condition[1] <= v.progress and v.rewardstatus == 0 then
			v.sort = -1
		elseif 	v.condition[1] >= v.progress and v.rewardstatus == 0 then
			v.sort = 1 
		end	
        if  v.rewardstatus ~= 0 then    
            v.sort = 10
        end
		if v.ruletype == 1024 then
			table.insert( self.box, v )
		end
		if v.ruletype ~= 1024 and v.ruletype ~= 1041 then
			
			table.insert( self.missionTask,v )
		end
		if v.ruletype == 1041 then
			table.insert( self.lootItem, v )
		end
		if v.ruletype ~= 1024 and v.ruletype ~= 1041 then
			if  v.rewardstatus ~= 0 then  
				self.overTimes = self.overTimes + 1
			end	
		end	
    end
	table.sort( self.data.rule, function ( a,b )
        return g_sort_table_min(a,b,{"sort","index"})
    end )
	if #self.box ~= 0 then
		self:setBox()
	end
	-- if self.notdraw == true then  --领奖后，屏蔽cache的主动刷新
    --     self.notdraw = false
    --     return
    -- end
	-- self.gmdata = ActivityCache.datacaches[self.gmid]
	
	if #self.lootItem == 0 then
		self.tabindex = 1
		self.nodes.Button_mission:hide()
		self.nodes.Button_loot:hide()
	elseif #self.missionTask == 0 then
		self.tabindex = 2
		self.nodes.Button_mission:hide()
		self.nodes.Button_loot:hide()
	end
   
	self:selectTab({index = self.tabindex})

	dump(self.box)

	
end

function UIActivityLord:updataBar()
	-- self.nodes.LoadingBar_miss:setPercent(40)
	self.activeNum = 0
	dump(self.activeNum)
	local cell =  25
	local count = 0
	for i=1,4 do
		if self.box[i].progress >= self.box[i].condition[1] then
			self.activeNum = self.activeNum + cell
			count = self.box[i].condition[1]
			self.nodes.LoadingBar_miss:setPercent(self.activeNum)
		else

			self.activeNum = self.activeNum + cell   * (self.box[i].progress - count ) * 1/ (self.box[i].condition[1] - count)
			dump(  self.box[i].progress - count )
			dump( self.box[i].condition[1] - count)
			dump(self.activeNum)
			self.nodes.LoadingBar_miss:setPercent(self.activeNum)
			break

		end


	end

end

function UIActivityLord:setBox()
	-- self.lenght = self.nodes.Image_floor:getContentSize().width
	self.lenght = self.nodes.LoadingBar_miss:getContentSize().width
	self.nodes.Text_mission_complete:setString(string.format( g_getStrById(1848),self.overTimes.."/"..self.box[#self.box].condition[1] ))

	local width = self.lenght/#self.box
	-- self.nodes.LoadingBar_miss:setPercent(self.box[#self.box].progress/self.box[#self.box].condition[1] *100)
	self:updataBar()
	self.nodes.Panel_floor:removeAllChildren()
	for i,v in ipairs(self.box) do
		local item = self.nodes.Panel_mission_show:clone()
		self.nodes.Panel_floor:addChild(item)
		item:setPosition(width*i-item:getContentSize().width/3,-item:getContentSize().height/2)
		-- item:setPosition(width*i,-item:getContentSize().height/2)
		local Image_item_bg = g_seekWidgetByName(item,"Image_item_bg")
		local Panel_items_effect = g_seekWidgetByName(item,"Panel_items_effect")
		local Text_mission_name = g_seekWidgetByName(item,"Text_mission_name")
		Text_mission_name:setString(v.describe)
		local box_pic = 1
        if i == 1 then
            box_pic = 1
        elseif i == #self.box then
            box_pic = 3
        else
            box_pic = 2
        end
		Image_item_bg:show()
		g_loadTextureByCode(Image_item_bg,"res/icon/Box/box_"..box_pic..".png",self)	
		if v.rewardstatus ~= 0 then
			g_loadTextureByCode(Image_item_bg,"res/icon/Box/box_open_"..box_pic..".png",self)
		end
		if v.rewardstatus == 0 and v.progress >= v.condition[1] then
			Image_item_bg:hide()
			local effect = GameEffect.createEffect(self,4,94, nil, nil, false, false)
			effect:setPosition(cc.p(Panel_items_effect:getContentSize().width / 2,0))
			-- effect:setScale(0.75)
			effect:setAnimation(0,"box_"..box_pic,true)
			effect:addTo(Panel_items_effect)
		end

		item.data = v
		UIBase:addTouchEventListenerWithType(item,function(  )
			if v.rewardstatus == 0 and v.progress >= v.condition[1] then
                self:getRewardFunc(item)
            else
                self:showRewardsFunc(item)
            end	
		end)
	end
end

function UIActivityLord:getRewardFunc(sender)
	-- dump(sender.data)
	if sender.index then
		self.selectIndex = sender.index
	end
	-- self.notdraw = true
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.gmid
	reader.index = sender.data.index
	reader.count = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end
function UIActivityLord:showRewardsFunc(sender)
	g_openDlgWithName("UIRewardBox",nil,{sender.data.award})
end
function UIActivityLord:selectTab(sender)
	if self.isFrist then
	else
		if self.tabindex == sender.index then
			return 
		end
	end
	self.tabindex = sender.index
	self.isFrist = false
	if sender.index == 1 then
		self:mission()
	else
		self:loot()
	end

	self:updateBtnStauts()
end

function UIActivityLord:update()
	local str,senconds = g_getTimeLoadString(self.reader.endtime)
	self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), str))

	if not self.isPlaying and self.index and g_now_time()-self.delTime >0.5 and self.nodes.Panel_loot:isVisible() then
		self.index = self.index + 1
		if self.index >12  then
			self.index = 1
		end
		self.delTime = g_now_time()
		self:lightItemByIndex(self.index)
	end

	if self.nodes.ListView_rally then
		local innerSize = self.nodes.ListView_rally:getInnerContainerSize()
		local listviewSize = self.nodes.ListView_rally:getContentSize()
		local direct = self.nodes.ListView_rally:getDirection()
		local posY = self.nodes.ListView_rally:getInnerContainer():getPositionY()
		if posY ~= self.nodes.ListView_rally.posY then
			for i,item in ipairs(self.nodes.ListView_rally:getItems()) do
				local itemSize = item:getContentSize()
				local itemPosY = item:getPositionY()
				if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
					item:reload()
				else
					item:unload()
				end
			end
			self.nodes.ListView_rally.posY = self.nodes.ListView_rally:getInnerContainer():getPositionY()
		end
	end
end

function UIActivityLord:updateBtnStauts()
	for i,v in ipairs(self.btns) do
		if i == self.tabindex then
			v:setBright(false)
			self.texts[i]:setColor(cc.c3b(113,49,11))
		else
			v:setBright(true)
			self.texts[i]:setColor(cc.c3b(242,226,176))
		end
	end
end

function UIActivityLord:mission()
	self.nodes.Panel_mission:show()
	self.nodes.Panel_loot:hide()
	self.nodes.ListView_rally:removeAllItems()
	local mission = {}
	for i,v in ipairs(self.data.rule) do
		if v.ruletype ~= 1024 and v.ruletype ~= 1041 then
			
			table.insert( mission,v )
		end
	end
    for i,v in ipairs(mission) do
        local Panel_join_item = ListCell:create(self.nodes.Panel_rally, v, i, 4, handler(self,self.updateMissItem))
        self.nodes.ListView_rally:pushBackCustomItem(Panel_join_item)
    end
    self.nodes.ListView_rally.posY = self.nodes.ListView_rally:getInnerContainer():getPositionY() + 1
    self.nodes.ListView_rally:jumpToTop()
	-- dump(self.nodes.ListView_rally:getItems()[1].data)
end

function UIActivityLord:updateMissItem( item )
	local data = item.data
	local Text_mission_list = g_seekWidgetByName(item,"Text_mission_list")
	local Text_progress = g_seekWidgetByName(item,"Text_progress")
	local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.goUI))
	local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.getRewardFunc))
	Button_get.data = data
	Button_go.data = data
	Button_get.index = item.index
	local Image_get = g_seekWidgetByName(item,"Image_get")
	local ListView_item = g_seekWidgetByName(item,"ListView_item")

	if data.rewardstatus == 0 and data.condition[1] <= data.progress then
		Button_get:show()
		Button_go:hide()
		Image_get:hide()
	end

	if data.rewardstatus == 0 and data.condition[1] > data.progress then
		Button_get:hide()
		Button_go:show()
		Image_get:hide()
	end

	if data.rewardstatus ~= 0  then
		Button_get:hide()
		Button_go:hide()
		Image_get:show()
	end

	for i_,v_ in ipairs(data.award) do
		local item = self.nodes.Panel_item:clone()
		local nitem = G_ItemAll:icon({configid = v_.configid,netData = v_})
		item:addChild(nitem)
		g_showItemTips(item,{configid = v_.configid})
		ListView_item:pushBackCustomItem(item)
	end
	Text_mission_list:setString(data.describe)
	Text_progress:setString(data.progress.."/"..data.condition[1])
	-- self.nodes.ListView_rally:pushBackCustomItem(item)
end

function UIActivityLord:goUI(sender)
	-- local jump, open = g_checkCanJump(g_tab('TAB_ActivityJump', sender.data.ruletype, 'Jumpid'))
	-- if jump then
		
	-- 	g_closeActivityView()
	-- 	g_openUIBySouceType(g_tab('TAB_ActivityJump', sender.data.ruletype, 'Jumpid'))
	-- end
	-- if open then
	-- 	if not jump then
	-- 		g_closeActivityView()
	-- 	end
	-- end
	g_checkActivityOpenJump(sender.data.ruletype)
end

function UIActivityLord:loot()
	self.nodes.Panel_mission:hide()
	self.nodes.Panel_loot:show()
	self.index = 1

	local award = self.lootItem[1].award
	self.nodes.Text_num:setString(g_getBigNumString(ItemCache.getItemCount(self.lootItem[1].condition[2])))
	g_loadTextureByCode(self.nodes.Image_lucky,"res/icon/Item/item_"..g_tab("TAB_Item",self.lootItem[1].condition[2],"Icon")..".png",self)
	g_showItemTips(self.nodes.Image_lucky,{configid = self.lootItem[1].condition[2]})
	for i,v in ipairs(award) do
		local item = self.lootItems[i]
		item.Image_select_show:hide()
		item.item:removeAllChildren()
		local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
		item.item:addChild(nitem)
		g_showItemTips(item.item,{configid = v.configid})
	end
end

function UIActivityLord:lootAward(sender)
	-- self.index = 1
	if self.isPlaying then
		return 
	end
	local data = self.lootItem[sender.index]
	if ItemCache.getItemCount(data.condition[2]) < data.condition[3] then
		g_showItemNotEnough(data.condition[2])
		return 
	end
	g_not_show_act_reawrd = true
	local count = 1
	if sender.index == 2 then
		count = 10
	end
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.gmid
	reader.index = data.index
	reader.count = count
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivityLord:showdetail()
	g_openDlgWithName("UIRule",DlgManager._border,{nil,self.reader.des})
end
function UIActivityLord:playActionOneTime(jumpTime)
	
	self.itemSum = 12  --跳转数量
	self.runTime = jumpTime[1]+1 + 12*4 -- 跳动次数
	self.curRunTime = self.index --目前跳转的次数
	local maxSpaceTime = 0.05  --最大间隔
	local minSpaceTime = 0.01  --最小间隔
	local lastSpaceNum = 5 --最后减慢的格子数
	local lastSpaceTime = 0.3 --最后减慢的时间
	
	local timeList = {}
	for i=1,self.runTime do
		if i<=2 then
			table.insert(timeList, lastSpaceTime)
		elseif i+lastSpaceNum >= self.runTime and i ~= self.runTime  then
			table.insert(timeList, lastSpaceTime)
		elseif i == self.runTime then
			table.insert(timeList, 0.5)
		else
			table.insert(timeList, (maxSpaceTime-minSpaceTime )/self.runTime*(self.runTime-i))
		end
		
	end
	self:lightItemByIndex(self.index)
	
	self.isPlaying = true
	g_scheduleNodeAction(self, function()
		if self.runCurAction then
			return
		end

		self.curRunTime = self.curRunTime + 1 
		self:runOneTime(self.curRunTime, timeList[self.curRunTime])	
		if self.curRunTime == self.runTime then
			self:stopActionByTag(1002)
			self:endPlayFunc()
			return
		end
	end, 0.01, true, 1002)
	
end


function UIActivityLord:endPlayFunc( )
	if self.isPlaying then
		self:stopAllActions()
		g_scheduleNodeAction(self, function()
			self:lightItemByIndex(self.jumpTime[1] + 1)

			-- g_openDlgWithName("UILuckyReward", DlgManager._border, {reward = self.reward, chooseType = self.chooseType,indexType = self.typeIndex})
			g_award(self.reward)
			self.reward = {}
			g_not_show_act_reawrd = false
			self.isPlaying = false
			self.runCurAction = nil
			self.delTime = 0
		end, 0.5)
		
	end
end


function UIActivityLord:runOneTime(curLightIndex, _t, isJump)
	self.runCurAction = g_scheduleNodeAction(self, function()
		self:lightItemByIndex(curLightIndex%self.itemSum + 1)
		if self.curRunTime == self.runTime or isJump then
			g_scheduleNodeAction(self, function()
				self.isPlaying = false
				self.runCurAction = nil
				self.reward = {}
			end, 0.3)
		else
			self.runCurAction = nil
		end
	end, _t)
end


function UIActivityLord:lightItemByIndex(index)
	-- dump(self.lootItems)
	for i,v in ipairs(self.lootItems) do
		v.Image_select_show:setVisible(index == i)
	end
end

function UIActivityLord:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then
		if self.tabindex == 1 then
			
			for i,v in ipairs(self.data.rule) do
				if v.index == reader.index then
					v.rewardstatus = reader.rewardstatus
					self:drawUI()
					self:mission()
					break
				end
			end
		elseif self.tabindex == 2 then
			local jumpTime = {}
			local index = 1
			local configid = 0
			local pos = 1
			for i,v in ipairs(reader.award) do
				if i == 1 then
					configid = v.configid
				end
			end
			for i,v in ipairs(self.lootItem[1].award) do
				if configid == v.configid then
					pos = i
				end
			end
			table.insert(jumpTime, pos-1)
			index = pos
			self.jumpTime = jumpTime
			dump(jumpTime)

			self:playActionOneTime(jumpTime)
			self.index = index
			self.reward = reader
			-- g_award(reader.award)
		end
	elseif msgId == msg_pb.MSGID_ACTIVITY_NOTICECNANGE_RESP  then
		-- if reader.returncode == 0 and self.reader.activityid and self.reader.activityid == ActBase.ACTID1020 then
		-- 	self.box = {}
		-- 	if self.reader and not self.reader.sinfo then
		-- 		local data = self.reader
		-- 		self.data = {}
		-- 		self.data.rule = {}
		-- 		self.data.outside = data.outside
		-- 		self.data.inside = data.inside
		-- 		self.data.picture = data.picture
		-- 		self.data.gmid = data.gmid
		-- 		self.data.delayday = data.delayday
		-- 		self.data.activityid = data.activityid
		-- 		self.data.starttime = data.starttime
		-- 		self.data.endtime = data.endtime
				
		-- 		for i,v in ipairs(data.rule) do
		-- 			local data = {}
		-- 			data.index = v.index
		-- 			data.rewardstatus = v.rewardstatus
		-- 			data.award = {}
					
		-- 			for _i,_v in ipairs(v.award) do
		-- 				local award = {}
		-- 				award.rewardtype = _v.rewardtype
		-- 				award.configid = _v.configid
		-- 				award.count = _v.count
		-- 				table.insert( data.award, award )
		-- 			end
		-- 			data.ruletype = v.ruletype
		-- 			data.condition = {}
		-- 			for _i,_v in ipairs(v.condition) do
		-- 				local condition = _v    
		-- 				table.insert( data.condition, condition )
		-- 			end
		-- 			data.progress = v.progress
		-- 			data.subid = v.subid
		-- 			data.describe = v.describe
		-- 			table.insert( self.data.rule, data )
		-- 		end
		-- 	end
		-- 	for i,v in ipairs(self.data.rule) do
		-- 		if v.ruletype == 1024 then
		-- 			table.insert( self.box,v )
		-- 		end
		-- 	end
		-- 	self:setBox()
		-- end 	
	elseif (msgId == msg_pb.MSGID_ITEM_UPDATE_RESP or msgId == msg_pb.MSGID_ITEM_DELETE_RESP) and reader.returncode == 0 then
		if self.lootItem[1] and self.lootItem[1].condition and #self.lootItem[1].condition > 0 then
			self.nodes.Text_num:setString(g_getBigNumString(ItemCache.getItemCount(self.lootItem[1].condition[2])))
		end
	end
end

function UIActivityLord:onExit( ... )
	if self.isPlaying then
		g_award(self.reward)
	end
end

return UIActivityLord