local UIActivityHunter = class("UIActivityHunter",UIBase)

function UIActivityHunter:onInit()
	self.csbPath = "res/ccs/UIActivityHunter.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_up",handler(self,self.goUp))
	self.Panel_daily = g_seekWidgetByName(self._root,"Panel_daily")
	self.Text_head = g_seekWidgetByName(self._root,"Text_head")
	self.yanHuo = {}
	for i=1,5 do
		local Panel_end_effect = g_seekWidgetByName(self._root,"Panel_end_effect_"..i)
		table.insert(self.yanHuo,Panel_end_effect)
	end
	self.headframe = g_tab("TAB_RoleHead")
	self:drawUI()
end

function UIActivityHunter:drawUI()

	if g_player.brave_badge < 11 then
		self.Text_head:setString(string.format( g_getStrById(3893),"1"))
		g_loadTextureByCode(self.nodes.Image_head,"res/icon/HeroHead/herohead_104.png",self)
		g_loadTextureByCode(self.nodes.Image_level,"res/icon/UIActivityHunter/activityhunter_1.png",self)
		self.nodes.Image_head_bg:loadTexture("quality_bg_" .. g_tab("TAB_RoleHead",104,"Quality") .. ".png",1)
	elseif g_player.brave_badge < 21 then
		self.Text_head:setString(string.format( g_getStrById(3893),"2"))
		g_loadTextureByCode(self.nodes.Image_head,"res/icon/HeroHead/herohead_105.png",self)
		g_loadTextureByCode(self.nodes.Image_level,"res/icon/UIActivityHunter/activityhunter_2.png",self)
		self.nodes.Image_head_bg:loadTexture("quality_bg_" .. g_tab("TAB_RoleHead",105,"Quality") .. ".png",1)
	else
		self.Text_head:setString(string.format( g_getStrById(3893),"3"))
		g_loadTextureByCode(self.nodes.Image_head,"res/icon/HeroHead/herohead_106.png",self)
		g_loadTextureByCode(self.nodes.Image_level,"res/icon/UIActivityHunter/activityhunter_3.png",self)
		if g_player.brave_badge > 30 then
			g_loadTextureByCode(self.nodes.Image_level,"res/icon/UIActivityHunter/activityhunter_4.png",self)
		end
		self.nodes.Image_head_bg:loadTexture("quality_bg_" .. g_tab("TAB_RoleHead",106,"Quality") .. ".png",1)
	end
	g_setLabelScale(self.Text_head)
	self.nodes.ListView_reward_list:stopAllActions()
	self.nodes.ListView_reward_list:removeAllChildren()
	self.leveldata = table.clone( g_tabSrc("TAB_MainQuest"))
	self.oldHunterLv = g_player.brave_badge
	if self.leveldata[1].id == 1 then
		table.remove(self.leveldata,1)
	end
	for i,v in ipairs(g_tabSrc("TAB_MainQuest")) do
		if self.leveldata[v.id] then 
			self.leveldata[v.id].u_LvupReward = v.u_LvupReward
		end
	end
	self.nodes.Image_load:hide()
    self.circleBar = self:createCircleBar("res/icon/UIActivityHunter/hunter_circle.png",self.nodes.Image_load_bg)
	g_createListViewItemWidth(self,self.nodes.ListView_reward_list,nil,self.leveldata,self.nodes.Panel_reward,handler(self,self.updateItem1),#self.leveldata,nil,nil,nil,1)
	local percent = math.min(g_player.brave_badge, g_player.brave_badge) * 100 / (#self.leveldata)
	self.nodes.ListView_reward_list:jumpToPercentHorizontal((g_player.brave_badge - 2) * (self.nodes.Panel_reward:getContentSize().width / #self.leveldata) )
	-- self.nodes.ListView_reward_list.jumpToIndexFunc(7)
	local Panel_listview = self.nodes.Panel_listview:clone()
	self.LoadingBar_reward = g_seekWidgetByName(Panel_listview,"LoadingBar_reward")
	self.Image_reward_list_bg = g_seekWidgetByName(Panel_listview,"Image_reward_list_bg")
	Panel_listview:setPosition(0,0)
	self.LoadingBar_reward:setContentSize(self.nodes.ListView_reward_list.parentLayer:getContentSize().width - (self.nodes.Panel_reward:getContentSize().width / 2),self.LoadingBar_reward:getContentSize().height )
	self.Image_reward_list_bg:setContentSize(self.nodes.ListView_reward_list.parentLayer:getContentSize().width - (self.nodes.Panel_reward:getContentSize().width / 2),self.Image_reward_list_bg:getContentSize().height)
	self.LoadingBar_reward:setPosition(self.nodes.ListView_reward_list:getItems()[1]:getPositionX(),self.LoadingBar_reward:getPositionY())
	self.Image_reward_list_bg:setPosition(self.nodes.ListView_reward_list:getItems()[1]:getPositionX() + 5,self.Image_reward_list_bg:getPositionY())
	Panel_listview:setLocalZOrder(-1)
	self.nodes.ListView_reward_list.parentLayer:addChild(Panel_listview)
	self.nodes.Text_level:setString(g_tab("TAB_MainQuest",g_player.brave_badge,"s_Title"))
	self:updatePregress()
	self:drawDownList()
	
end

function UIActivityHunter:updatePregress()
	self.data = table.clone( MissionCache.HunterAchieve)
	for i,v in ipairs(self.data) do
		v.list = g_tab("TAB_MainQuestAdv",v.configid)
	end
	self.count = 0

	for i,v in ipairs(self.data) do
		if v.status ~= 0 then
			self.count = self.count + 1
			v.sort = -1
		else
			v.sort = 0
			if v.progress >= v.list.Progress  then
				v.sort = 1
			end
		end
		
	end
	local temp = 1
	if g_player.brave_badge == 1 then
		temp = 0.5 +  ( self.count * 0.5 / #self.data)
	end
	local progress = (g_player.brave_badge - 0.5) + ( self.count / #self.data) - temp
	self.LoadingBar_reward:setPercent(math.min(100,(progress * 100 / (#self.leveldata - 0.5))))
	self.circleBar:setPercentage(math.min(100, self.count * 100 / #self.data))
end

function UIActivityHunter:drawDownList()
	self.isUp = MissionCache.reddotActivityHunter()
	self:addReddot(self.__cname,self.nodes.Button_up,-10,-10,MissionCache.reddotActivityHunter,1)
	self:showReddot()
	table.sort(self.data,function (a,b)
		if a.status == b.status then
				return a.sort > b.sort
		else
			return a.status < b.status
		end
	end)
	if self.isUp then
		g_disGray(self.nodes.Button_up)
	else
		g_gray(self.nodes.Button_up)
	end
	self.nodes.ListView_daily_list:stopAllActions()
	self.nodes.ListView_daily_list:removeAllChildren()
	if #self.data <= 0 then
		self.nodes.Panel_end:show()
		local roteEnd = cc.CallFunc:create(function ()
			local index = self:randomYanhuo()
			if index then
				self:playEffect(index)
			end
		end)
		local day = cc.DelayTime:create(0.8)
		local seq = cc.Sequence:create(roteEnd,day)
	    local action_ = cc.RepeatForever:create(seq)
	    self:runAction(action_)
	else
		self.nodes.Panel_end:hide()
	    for i,v in ipairs(self.data) do
	    	local Panel_daily = self.Panel_daily:clone()
	    	Panel_daily.data = v
	    	Panel_daily.index = i
	    	self:updateItem2(Panel_daily)
	    	self.nodes.ListView_daily_list:pushBackCustomItem(Panel_daily)
	    end
	    if self.isUp then
    		self:playWindowsActions()
	    end
	end

end

function UIActivityHunter:randomYanhuo()
	local random = {1,2,3,4,5}
	local index = random[math.random(1,5)]
	if self.randomPos == index then
		self:randomYanhuo()
	else
		self.randomPos = index
		return index
	end
end

function UIActivityHunter:playEffect(pos)
	self.yanHuo[pos]:removeAllChildren()
	local effect = GameEffect.createEffect(self,4,232,nil,function()
		-- if pos <= 3 then
		-- 	self:playEffect(math.random(1,3))
		-- else
		-- 	self:playEffect(math.random(4,5))
		-- end
	end,false,false)
	if pos == 5 then
		effect:setAnimation(0, 'animation_1', false)
	else
		effect:setAnimation(0, 'animation_'..pos, false)
	end
	effect:addTo(self.yanHuo[pos])
	effect:setPosition(self.yanHuo[pos]:getContentSize().width/2,self.yanHuo[pos]:getContentSize().height+self.yanHuo[pos]:getContentSize().height/2)
end

function UIActivityHunter:createCircleBar(imgName,node)
	local sprite = cc.Sprite:create( g_getdecode(imgName))
    --创建进度条
    local circleProgressBar = cc.ProgressTimer:create(sprite)
    --设置类型
    circleProgressBar:setType(cc.PROGRESS_TIMER_TYPE_RADIAL)
    --指定父节点
    node:addChild(circleProgressBar)
    --指定位置
    circleProgressBar:setPosition(node:getContentSize().width/2,node:getContentSize().height/2)
    --还可以指定层级 名字
    circleProgressBar:setLocalZOrder(0)
    circleProgressBar:setRotation(180)
    return circleProgressBar
end

function UIActivityHunter:updateItem1(item)
	-- dump(data)
	local data = item.data
	local Panel_item = g_seekWidgetByName(item,"Panel_item")
	local Image_black = g_seekWidgetByName(item,"Image_black"):hide()
	local Text_level_1 = g_seekWidgetByName(item,"Text_level_1")
	local Image_item = g_seekWidgetByName(item,"Image_item")
	local Text_item_num = g_seekWidgetByName(item,"Text_item_num")
	local Image_lock = g_seekWidgetByName(item,"Image_lock")
	if #data.u_LvupReward > 0 then
		local nitem = g_tab("TAB_Item",data.u_LvupReward[1])
		if nitem.ItemType == 6001 then
			g_loadTextureByCode(Image_item,"res/icon/HeroHead/herohead_"..nitem.Icon..".png",self)
		else
			g_loadTextureByCode(Image_item,"res/icon/Item/item_"..nitem.Icon..".png",self)
		end
		Text_item_num:setString(g_getBigNumString(data.u_LvupReward[2]))
		Text_level_1:setString(data.s_Title)
		g_setLabelScale(Text_level_1)
		-- local nItem = G_ItemAll:icon({configid = data.u_LvupReward[1],netData = {count = data.u_LvupReward[2]}})
		-- Panel_item:addChild(nItem)
		if g_player.brave_badge > item.index then
			Image_lock:hide()
			Image_black:show()

		else
			Image_black:hide()
			Image_lock:show()
			if self.isUp and item.index == g_player.brave_badge then
				Image_lock:hide()
				Image_black:hide()
			end
		end
		if data.status == 0 and g_player.brave_badge == #self.leveldata + 1 then
			Image_black:show()
		end
		g_showItemTips(item,{configid = data.u_LvupReward[1]})
	else
		item:hide()
	end

end

function UIActivityHunter:updateItem2(item)
	local data = item.data
	local Panel_reward_item = g_seekWidgetByName(item,"Panel_reward_item")
	local Text_reward_tips = g_seekWidgetByName(item,"Text_reward_tips")
	local LoadingBar_times = g_seekWidgetByName(item,"LoadingBar_times")
	local Text_times_num = g_seekWidgetByName(item,"Text_times_num")
	local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.getReward))
	local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.goTo))
	local Image_got_it = g_seekWidgetByName(item,"Image_got_it"):hide()
	Button_get.configid = data.configid
	Button_go.Jumpid = data.list.Jumpid
	local Drop
	for i,v in ipairs(g_tabSrc("TAB_Drop")) do
		if v.DropID == data.list.Dropid then
			Drop = v
			break
		end
	end
	if data.status == 0 then
		if data.progress >= data.list.Progress then
			Button_get:show()
			Button_go:hide()
		else
			Button_go:show()
			Button_get:hide()
		end
	else
		Image_got_it:show()
		Button_get:hide()
		Button_go:hide()

	end 
	if #MissionCache.HunterAchieve <= 0 then
		Image_got_it:show()
		Button_get:hide()
		Button_go:hide()
	end
	Text_times_num:setString(math.min(data.progress,data.list.Progress) .."/"..data.list.Progress)
	Text_reward_tips:setString(data.list.s_Name)
	if g_language == "fr" or g_language == "gr" then
		g_setLabelScale(Text_reward_tips,true)
	end
	-- 
	LoadingBar_times:setPercent(math.min(100,data.progress * 100 / data.list.Progress ))
	local nItem = G_ItemAll:icon({configid = Drop.DropItemID,netData = {count =Drop.MaxDropNum }})
	Panel_reward_item:addChild(nItem)
	g_showItemTips(Panel_reward_item,{configid = Drop.DropItemID})
end

function UIActivityHunter:goUp()
	local reader = mission_pb.MSG_MISSION_GET_MAINQUEST_REWARD_REQ()
	reader.configid = g_player.brave_badge
	reader.datatype = 10
	NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_GET_MAINQUEST_REWARD_REQ,reader)
end

function UIActivityHunter:goTo(sender)
	g_openUIBySouceType(sender.Jumpid)
	local UIActivityHunter = g_manager:find("UIActivityHunter")
	if UIActivityHunter  then
		self:close()
	end
end

function UIActivityHunter:getReward(sender)
	local reader = mission_pb.MSG_MISSION_GET_REWARD_REQ()
	reader.configid = sender.configid
	reader.datatype = 10
	NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_GET_REWARD_REQ,reader)
end

function UIActivityHunter:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_MISSION_GET_MAINQUEST_REWARD_RESP and reader.returncode == 0 then
		local UICity = g_manager:find("UICity")
		if UICity then
			UICity:drawHunter()
		end
		if #MissionCache.HunterAchieve <= 0  then
			dump("该开始放烟花了")
		else
			g_openDlgWithName("UIActivityHunterUp",nil,{oldHunterLv = self.oldHunterLv})
		end
	elseif msgid == msg_pb.MSGID_MISSION_GET_REWARD_RESP and reader.returncode == 0 then
		self:updatePregress()
		self:drawDownList()
		
		local UICity = g_manager:find("UICity")
		if UICity then
			UICity:drawHunter()
		end
		g_award(reader)
	elseif msgid == msg_pb.MSGID_MISSION_GET_LIST_RESP and reader.returncode == 0 then
		self:updatePregress()
		self:drawDownList()

		local UICity = g_manager:find("UICity")
		if UICity then
			UICity:drawHunter()
		end
	end
end

return UIActivityHunter