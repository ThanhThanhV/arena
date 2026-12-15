local UIActivityArtifactActivate = class("UIActivityArtifactActivate",ActBase)

function UIActivityArtifactActivate:uiInit()
	self.csbPath = "res/ccs/UIActivityArtifactActivate.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_question, handler(self, self.showdetail))
	self:addTouchEventListenerWithType(self.nodes.Button_jihuo,handler(self,self.onBtnBox))
	g_seekWidgetByName(self._root,"Button_preview"):hide()
	self:addTouchEventListenerWithType(self.nodes.Button_add,handler(self,self.onBtnAdd))
	self.Panel_box = g_seekWidgetByName(self._root,"Panel_box")
	self.Panel_start = g_seekWidgetByName(self._root,"Panel_start")
	self.Panel_down = g_seekWidgetByName(self._root,"Panel_down")
	self.Text_time = g_seekWidgetByName(self._root,"Text_time")
	self.PanelBoxs = {}
	self.Image_box = {}
	self.Panel_box_effect = {}
	for i=1,4 do
		self.PanelBoxs[i] = g_seekWidgetByName(self.Panel_box,"Panel_box_"..i,handler(self,self.onBtnBox))
		self.Image_box[i] = g_seekWidgetByName(self.PanelBoxs[i],"Image_box")
		self.Image_box[i].index = i
		self.PanelBoxs[i].index = i
		self.Panel_box_effect[i] = g_seekWidgetByName(self.PanelBoxs[i],"Panel_box_effect")
	end
	self.nodes.Button_jihuo.index = 5
	self.LoadingBar_score = g_seekWidgetByName(self.Panel_box,"LoadingBar_score")
	self.Text_number = g_seekWidgetByName(self.Panel_start,"Text_number")
	self.Text_score = g_seekWidgetByName(self._root,"Text_score")
	self.Panel_effect = g_seekWidgetByName(self._root,"Panel_effect")
	self.Image_tubiao = g_seekWidgetByName(self._root,"Image_tubiao")
	self.Text_describe = g_seekWidgetByName(self._root,"Text_describe")
	self.Text_pay = g_seekWidgetByName(self._root,"Text_pay")
	self.Text_down = g_seekWidgetByName(self._root,"Text_down")
	self.Text_jihuo = g_seekWidgetByName(self.nodes.Button_jihuo,"Text_jihuo")
	self.Text_yijihuo = g_seekWidgetByName(self.nodes.Button_jihuo,"Text_yijihuo"):hide()
	self.Panel_open_effect = g_seekWidgetByName(self._root,"Panel_open_effect")



	-- local effect = GameEffect.createEffect(self,4,164,nil,function()
	-- end,false,false)
	-- effect:setAnimation(0, 'animation', true)
	-- effect:addTo(self.Panel_effect)
	-- effect:setPosition(self.Panel_effect:getContentSize().width/2,self.Panel_effect:getContentSize().height+self.Panel_effect:getContentSize().height/2)
end


function UIActivityArtifactActivate:drawUI()
	self.activeNum = 0
	-- 按钮绑定对应的数据
	self.data1058 = {}
	self.data1023 = {}
	for i,v in ipairs(self.data.rule) do 
		if v.ruletype ==  1058 then
			table.insert(self.data1058,v)
		end
		if v.ruletype ==  1023 then
			table.insert(self.data1023,v)
		end
	end

	for i,v in ipairs(self.PanelBoxs) do 
		self.PanelBoxs[i].data = self.data1058[i]
	end
	-- table.insert(self.nodes.Button_jihuo.data,self.data1023)
	self.nodes.Button_jihuo.data = self.data1023[1]
	--  获取自身的道具数量
	self.score = self.data1058[1].progress
	self.Text_number:setString(self.score)
	self.num1523 = ItemCache.getItemCount(self.data1023[1].cost[1].configid)


	self.Text_score:setString(self.num1523)
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/ActivityArtifact/activityartifact_"..self.data.activityid..'_'..self.data.picture..".png",self)


	-- 属性效果文本
	local skinid = 0
	for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
		if self.data1023[1].condition[4] == v.id then
			skinid = v.RoleShapesID
			local attstr = ""
			for j,k in ipairs(v.u_Attribute) do
				local att = g_tab('TAB_Attribute', k[1])
				if att.Percent == 1 then
					attstr = attstr..att.s_Describe..'+'..k[2]
				else
					attstr = attstr..att.s_Describe..'+'..(k[2]/100)..'%'
				end
			end
			self.Text_describe:setString(string.format(g_getStrById(2440),attstr))
			break
		end	
	end
	-- for i,v in ipairs(g_tabSrc("TAB_Item")) do
	-- 	if v.Icon == self.data1023[1].cost[1].configid then
	-- 		self.debris = v.s_Name
	-- 		break
	-- 	end
	-- end
	self.debris =  g_tab("TAB_Item",self.data1023[1].cost[1].configid,"s_Name")
	self.Text_pay:setString(string.format(g_getStrById(2445),self.data1023[1].cost[1].count,self.debris,self.data1023[1].describe))
	self.Text_down:setString(string.format(g_getStrById(2374),self.debris))


	-- g_openTips(string.format(g_getStrById(2434),sender.data.cost[1].count,v.s_Name))

	-- 神器特效
	self.Panel_effect:removeAllChildren()
	local effect = GameEffect.createEffect(self,3,skinid,nil,nil,false,false)
	effect:setAnimation(0, 'holdon', true)
    effect:addTo(self.Panel_effect)
    effect:setPosition(self.Panel_effect:getContentSize().width/2,self.Panel_effect:getContentSize().height)

	 -- 进度条
    self:updataBar()

    -- 箱子的状态
    for i,v in ipairs(self.PanelBoxs) do 
    	if self.PanelBoxs[i].data.rewardstatus == 0 then

    		if self.PanelBoxs[i].data.index == 4 then
    			self.Image_box[i]:loadTexture('ui_activityartifactactivate_5.png',1)
    		else
    			self.Image_box[i]:loadTexture('ui_activityartifactactivate_4.png',1)
    		end
    	else
    		self.Panel_box_effect[i]:removeAllChildren()
    		self.Image_box[i]:show()
    		if self.PanelBoxs[i].data.index == 4 then
    			self.Image_box[i]:loadTexture('ui_activityartifactactivate_9.png',1)
    		else
    			self.Image_box[i]:loadTexture('ui_activityartifactactivate_8.png',1)
    		end
    		g_gray(self.Image_box[i])
    	end
    end
    -- 道具图标
	g_loadTextureByCode(self.Image_tubiao,"res/icon/Item/item_"..g_tab("TAB_Item",self.data1023[1].cost[1].configid,"Icon")..".png",self)
    g_showItemTips(self.Image_tubiao,{configid = self.data1023[1].cost[1].configid})
    -- 激活按钮
    if self.data1023[1].progress ~= 0 then
    	g_gray(self.nodes.Button_jihuo)
    	self.Text_jihuo:setString(g_getStrById(690))
    end	
end

-- 显示提示
function UIActivityArtifactActivate:showdetail()
	g_openDlgWithName("UIRule",DlgManager._border,{nil,self.reader.des})
end
-- 点击宝箱
function UIActivityArtifactActivate:onBtnBox(sender)
	dump(sender.data)
	-- 未领取的宝箱 
	if #sender.data.cost ~= 0 and ItemCache.getItemCount(sender.data.cost[1].configid) < sender.data.cost[1].count then
		g_openTips(string.format(g_getStrById(2434),sender.data.cost[1].count,self.debris))
		return
	end	

	local func = function()
		if sender.index == 4 or sender.index == 5 then
			local reAward = {}

			for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do 
				if sender.data.condition[4] == v.id then
					reAward.configid = v.Show
					break
				end
			end
			reAward.count = 1
			reAward.rewardtype = 0
			local tolrewards = table.clone(sender.data.award)
			table.insert(tolrewards, reAward)
			g_openDlgWithName("UIRewardBox",nil,{tolrewards})
		else
			g_openDlgWithName("UIRewardBox",nil,{sender.data.award})
		end
	end



	if sender.data.rewardstatus == 0 then
		local isTrue = false
		print(ItemCache.getItemCount(sender.data.condition[2]))
		if #sender.data.cost == 0 and sender.data.condition[1] <= sender.data.progress  then 
			isTrue = true
		end	

		if #sender.data.cost ~= 0 and ItemCache.getItemCount(sender.data.cost[1].configid) >= sender.data.cost[1].count then
			isTrue = true
		end	

		if isTrue then
			print("领取宝箱")
			local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
			reader.gmid = self.gmid
	    	reader.index = sender.data.index
	    	reader.count = sender.data.index == 5 and 1 or 0
	    	if sender.index == 5 then
		    	g_openDlgWithName("UISureAgain"):setData(string.format( g_getStrById(2455), self.data1023[1].cost[1].count,self.debris,self.data1023[1].describe),function()
					NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ,reader)
				end,nil,0)
		    else
				NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ,reader)

			end
			
		else
			print("未领取的宝箱")
			func()
			
		end	
	-- 宝箱以领取
	elseif sender.data.rewardstatus ~= 0 then
		print("已领宝箱")
		if sender.index == 4 then
			self.Image_box[sender.index]:loadTexture('ui_activityartifactactivate_9.png',1)
		else
			self.Image_box[sender.index]:loadTexture('ui_activityartifactactivate_8.png',1)
		end
		func()

	end

end


function UIActivityArtifactActivate:updataBar()

	local width = self.LoadingBar_score:getContentSize().width
	local cell =  25
	-- 道具拥有数量
	local count = 0
	for i= 1,4 do
		if self.score >=  self.data1058[i].condition[1] then
			self.activeNum = self.activeNum + cell
			count = self.data1058[i].condition[1]
			self.Text_number:setString(self.score)
			self.Text_score:setString(self.num1523)
			-- 箱子激活特效
			self.Image_box[i]:hide()
			self.Panel_box_effect[i]:removeAllChildren()
	        local effect = GameEffect.createEffect(self,4,163, nil, nil, false, false)
	        effect:setPosition(cc.p(self.Panel_box_effect[i]:getContentSize().width / 2,self.Panel_box_effect[i]:getContentSize().height / 2))
	        effect:setScale(1)
	        if i == 4 then
	        	effect:setAnimation(0,"box_2",true)
	        else
	        	effect:setAnimation(0,"box_1",true)
	        end
	        effect:addTo(self.Panel_box_effect[i])
		else
			self.activeNum = self.activeNum + cell / (2 * i)  * (self.score  - count)
			self.LoadingBar_score:setPercent(self.activeNum)
			-- self.Text_number:setString(self.score)
			-- self.Text_score:setString(self.score)
			break
		end
	end 

end


-- 添加道具
function UIActivityArtifactActivate:onBtnAdd()
	g_showItemNotEnough(self.data1023[1].cost[1].configid)
	
end

function UIActivityArtifactActivate:update()
	if g_server_time >= self.data.endtime then
		self.Text_time:setString(g_getStrById(1841))
	else
	  	local str,senconds = g_getTimeLoadString(self.data.endtime)
	    self.Text_time:setString(str)
	end
	-- print(self.playingstats)
	-- dump(self.magcidata)
    if self.playingstats == 1 and self.magcidata then
    	if not g_manager:find('UIReward') then
    		self.playingstats = 2
    		local data = table.clone(self.magcidata)
    		self.magcidata = nil
    		if data and data.skinId and data.skinId ~= 0 then
	    		local effect = GameEffect.createEffect(self,4,164,nil,function()
	    				g_openDlgWithName('UIMagicActivate',DlgManager._border,data)
	    		end,false,false)
				effect:setAnimation(0, 'animation', false)
			    effect:addTo(self.Panel_open_effect)
			    effect:setPosition(self.Panel_open_effect:getContentSize().width/2,self.Panel_open_effect:getContentSize().height+self.Panel_open_effect:getContentSize().height/2)
		    end

    	end
    end
end

function UIActivityArtifactActivate:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
		if reader.returncode == 0 then
			if reader.award and reader.index == 4 or reader.index == 5 then
				g_award(reader)

				-- self.playingstats = 1
			end
		end	
		-- self:drawUI()
	elseif msgid == msg_pb.MSGID_ARTIFACT_SKIN_ACTIVATION_RESP then
		printLog(reader)
		if reader.returncode == 0 then
			self.playingstats = 1
			g_award(reader)
			self.magcidata = {magicId = 0,skinId = reader.skin.configid}
			dump(self.magcidata)

			
			-- g_openDlgWithName('UIMagicActivate',DlgManager._border,self.magcidata)
			-- g_openDlgWithName("UISureAgain"):setData(string.format( g_getStrById(2455), self.data1023[1].cost[1].count,self.debris,self.data1023[1].describe,"","1"),function()
			-- 	g_openDlgWithName('UIMagicActivate',DlgManager._border,self.magcidata)
			-- end,nil,1)  
		end	
	end
end

function UIActivityArtifactActivate:onTuichu()
	if self.magcidata then
		-- g_openDlgWithName('UIMagicActivate',DlgManager._border,self.magcidata)
	end
end


return UIActivityArtifactActivate