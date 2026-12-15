local UIMagicMagically = class("UIMagicMagically", UIBase)

function UIMagicMagically:onInit()
	self.csbPath = "res/ccs/UIMagicMagically.csb"
	self:createNode()
	if GAME_NAME == "xiyou" then
	else
		self:addTouchEventListenerWithType(self.nodes.Panel_touch,handler(self, self.close))
		self:addTouchEventListenerWithType(self.nodes.Button_back,handler(self, self.close))
	end
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_40.png",self)
	self:addTouchEventListenerWithType(self.nodes.Button_fuse,handler(self, self.Smelt))
	self:addTouchEventListenerWithType(self.nodes.Button_left,handler(self, self.left))
	self:addTouchEventListenerWithType(self.nodes.Button_right,handler(self, self.right))
	self:addTouchEventListenerWithType(self.nodes.Button_back_activate,handler(self, self.viewback))
	self:addTouchEventListenerWithType(self.nodes.Button_change_item,handler(self, self.cahngeItem))
	self.Panel_magic_skill = g_seekWidgetByName(self._root,"Panel_magic_skill")
	self.nodes.Button_magically.inipos = cc.p(self.nodes.Button_magically:getPosition())
	self.nodes.Button_get_activate.inipos = cc.p(self.nodes.Button_get_activate:getPosition())

	self:hide()
	NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKIN_LIST_REQ)
	self.TransType = 1
	self.SkinNum = 0
	self.SkinIndex = 1
	self.SkinList = {}
	self.TransList = {}
	self.selectCost = 1
	for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
		if v.Ifhide == 1 and v.Level == 1 and v.EffTime == -1 and not table.indexOf(self.TransList, v.TransType) then
			table.insert(self.TransList, v)
		end
	end
end

function UIMagicMagically:initSkinId( sender )
	self:show()
	dump(sender)
	dump(self.SkinList)
	self.skinData = {}
	self.TransList = {}

	local needTask = {}
	for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
		if v.Ifhide == 1 and v.Level == 1 and v.EffTime == -1 and v.GroupID > 0 then
			local data = {}
			data.TransID = v.TransID
			data.Cost = #v.u_ActCost
			table.insert(needTask,data)
		end
		if v.Ifhide == 1 and v.Level == 1 and v.EffTime == -1 and not table.indexOf(self.TransList, v.TransType) then
			table.insert(self.TransList, v)
		end
	end
	self.SkinNum = #self.TransList
	table.sort( needTask, function ( a,b )
		return g_sort_table_min(a,b,{"Cost","TransID"})
	end )

	if sender.index and not sender.configid then
		for ai,av in ipairs(self.SkinList) do
			if g_tab('TAB_ArtifactTrans', av.configid, 'TransType') == sender.index then
				self.skinData = g_tab('TAB_ArtifactTrans', av.configid)
				self.configid = av.configid
			end
		end
		dump(self.skinData)
		dump(needTask)
		if not self.skinData.TransID then
			if #self.SkinList < 1 then --无已激活 默认显示任务组的
				if #needTask == 0 then --任务组被屏蔽
					for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
						if v.Level == 1 and v.EffTime == -1 and v.TransType == 1 then
							self.skinData = v
							self.TransType = v.TransType
							self.configid = v.id
							break
						end
					end
				else
					for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
						if v.TransID == needTask[1].TransID then
							self.skinData = v
							self.TransType = v.TransType
							self.configid = v.id
						end
					end
				end
			else
				table.sort( self.SkinList, function ( a,b )
					return a.configid < b.configid
				end )
				for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
					if (sender.configid and sender.configid == v.id) or (#self.SkinList > 0 and v.id == self.SkinList[1].configid  and not sender.configid) then --and v.EffTime == -1
						self.skinData = v
						self.configid = v.id
						self.TransType = v.TransType
						for i,v in ipairs(self.TransList) do
							if v.TransType == self.TransType then
								self.SkinIndex = i
								break
							end
						end
					end
				end
			end
		end
	else
		for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
			if not sender.index and #self.SkinList < 1 then --无已激活
				if v.TransID == needTask[1].TransID then
					self.skinData = v
					self.TransType = v.TransType
					self.configid = v.id
				end
			else
				table.sort( self.SkinList, function ( a,b )
					return a.configid < b.configid
				end )
				if (sender.configid and sender.configid == v.id) or (#self.SkinList > 0 and v.id == self.SkinList[1].configid  and not sender.configid) then --and v.EffTime == -1
					self.skinData = v
					self.TransType = v.TransType
					self.configid = v.id
				end
			end
		end
	end

	self:refInnerReddot()
	-- dump(self.skinData)
	self:drawUI()
end

function UIMagicMagically:refInnerReddot()
	self:remReddot(self.nodes.Button_left)
	self:remReddot(self.nodes.Button_right)
	local returnid = ArtifactCache.reddotGettask(true)
	if returnid then
		if returnid < self.configid then
			self:addReddot(self.__cname, self.nodes.Button_left, -12, -10, nil, 1,nil,nil, 'noinsert')
		elseif returnid > self.configid then
			self:addReddot(self.__cname, self.nodes.Button_right, -12, -78, nil, 1,nil,nil, 'noinsert')
		end
	end
	returnid = ArtifactCache.reddotItemActive(true)
	if returnid then
		if returnid < self.configid then
			self:addReddot(self.__cname, self.nodes.Button_left, -12, -10, nil, 1,nil,nil, 'noinsert')
		elseif returnid > self.configid then
			self:addReddot(self.__cname, self.nodes.Button_right, -12, -78, nil, 1,nil,nil, 'noinsert')
		end
	end
end

function UIMagicMagically:cahngeItem()
	dump("切换")
	if self.selectCost == 2 then
		self.selectCost = 1
	else
		self.selectCost = 2
	end
	self.isChangeCost  = true
	self:drawLevel()
	self.isChangeCost = nil
end

function UIMagicMagically:drawUI( )
	--任务
	-- self.nodes.Panel_task:hide()
	
	self.nodes.Text_magic_name:setString(self.skinData.s_TransName)
	local des = ""
	for i,v in ipairs(self.skinData.u_Attribute) do
		local str = g_tab("TAB_Attribute",v[1])
		local att_1
		if str.Percent == 2 then
			att_1 = v[2]/100 .."%"
		else
			att_1 = "+" .. v[2]
		end
		-- print("==================",self.magicData.refinelv,att_2)
		if des == "" then
			des = str.s_Describe .. att_1
		else
			des = des .. "," .. str.s_Describe .. att_1
		end
	end
	self.nodes.Text_magic_skill_des:setString(string.format(self.skinData.s_TransDes,des))

	if GAME_NAME == "xiyou" then
		self.nodes.Text_magic_skill_des2:setString(string.format(self.skinData.s_TransDes,des))
		self.nodes.Text_magic_skill_des3:setString(string.format(self.skinData.s_TransDes,des))
	end

	if #self.SkinList < 1 then --无激活皮肤
		self.nodes.Text_magic_time:setString(g_getStrById(1924))
		if GAME_NAME == "xiyou" then
			self.nodes.Text_magic_time2:setString(g_getStrById(1924))
			self.nodes.Text_magic_time3:setString(g_getStrById(1924))
		end
	 	self:drawActivate()
	else
		local isActivate = false
		self.activateData = {}
		for i,v in ipairs(self.SkinList) do
			if self.configid == v.configid then
				self.activateData = v
				isActivate = true
			end
		end

		if isActivate then  --已激活
			if self.skinData.EffTime > 0 and self.activateData.start_time then
				-- dump(self.activateData)
				local time = g_getTimeLoadString(self.activateData.start_time + self.activateData.exist_time)
				self.nodes.Text_magic_time:setString(time)
				if GAME_NAME == "xiyou" then
					self.nodes.Text_magic_time2:setString(time)
					self.nodes.Text_magic_time3:setString(time)
				end

			else
				self.nodes.Text_magic_time:setString(g_getStrById(1920))
				if GAME_NAME == "xiyou" then
					self.nodes.Text_magic_time2:setString(g_getStrById(1920))
					self.nodes.Text_magic_time3:setString(g_getStrById(1920))
				end
			end
		 	self:drawLevel()
		else
			self.nodes.Text_magic_time:setString(g_getStrById(1924))
			if GAME_NAME == "xiyou" then
				self.nodes.Text_magic_time2:setString(g_getStrById(1924))
				self.nodes.Text_magic_time3:setString(g_getStrById(1924))
			end
			self:drawActivate()
		end
	end

	--all
	--神器模型
	-- if self.Panel_model_effect then
	-- 	self.Panel_model_effect:removeFromParent()
	-- end
	-- self.Panel_model_effect = GameEffect.createEffect(self,3,self.skinData.RoleShapesID,nil,nil,false,false)
	-- self.Panel_model_effect:setAnimation(0, 'holdon', true)
    -- self.Panel_model_effect:addTo(self.nodes.Panel_model)
    -- self.Panel_model_effect:setPosition(self.nodes.Panel_model:getContentSize().width/2,self.nodes.Panel_model:getContentSize().height/2)
    self:drawMagic()
end

function UIMagicMagically:drawMagic()
	-- print("--------------------->drawMagic")
	dump(self.SkinList)
	local item = self.nodes.Panel_left:clone()
	if #self.nodes.ListView_magically:getChildren() <= 0 then
		self.nodes.ListView_magically:stopAllActions()
		self.nodes.ListView_magically:removeAllChildren()
		for i,v in ipairs(self.TransList) do
			if i % 2 == 0 then
				item = self.nodes.Panel_right:clone()
			else
				item = self.nodes.Panel_left:clone()
			end
			local Panel_magically = g_seekWidgetByName(item,"Panel_magically",handler(self,self.touchMagic))
			local Image_magic_bg = g_seekWidgetByName(item,"Image_magic_bg"):hide()
			local Image_magic = g_seekWidgetByName(item,"Image_magic"):hide()
			local Text_name = g_seekWidgetByName(item,"Text_name")
			local Image_bg = g_seekWidgetByName(item,"Image_bg")
			local isActivate = false
			for _i,_v in ipairs(self.SkinList) do
				if v.TransType == _v.type then
					isActivate = true
				end
			end
			if v.TransType == self.SkinIndex then
				Image_magic_bg:show()
				Image_magic:show()
				if isActivate then
					Image_bg:loadTexture('ui_magicmagically_4.png',1)
				else
					Image_bg:loadTexture('ui_magicmagically_7.png',1)
				end
			else
				if isActivate then
					Image_bg:loadTexture('ui_magicmagically_3.png',1)
				else
					Image_bg:loadTexture('ui_magicmagically_2.png',1)
				end
			end
			Panel_magically.TransType = v.TransType
			item.data = v
			item.Image_magic_bg = Image_magic_bg
			item.Image_magic = Image_magic
			item.Image_bg = Image_bg
			Text_name:setString(v.s_TransName)
			self:setImageMagic(Image_bg,Image_magic_bg,Image_magic,v)
			local effect = GameEffect.createEffect(self,3,v.RoleShapesID,nil,nil,false,false)
			effect:setAnimation(0, 'holdon', true)
			effect:addTo(Panel_magically)
			effect:setPosition(Panel_magically:getContentSize().width/2,Panel_magically:getContentSize().height/2)
			self.nodes.ListView_magically:pushBackCustomItem(item)
		end
	else
		for i,v in ipairs(self.nodes.ListView_magically:getChildren()) do
			print('---------------------->v.id',v.data.id,self.skinData.id)
			self:setImageMagic(v.Image_bg,v.Image_magic_bg,v.Image_magic,v.data)
			local isActivate = false
			for _i,_v in ipairs(self.SkinList) do
				if v.data.TransType == _v.type then
					isActivate = true
				end
			end
			if v.data.TransType == self.SkinIndex then
				if isActivate then
					v.Image_bg:loadTexture('ui_magicmagically_4.png',1)
				else
					v.Image_bg:loadTexture('ui_magicmagically_7.png',1)
				end
			else
				if isActivate then
					v.Image_bg:loadTexture('ui_magicmagically_3.png',1)
				else
					v.Image_bg:loadTexture('ui_magicmagically_2.png',1)
				end
			end

		end
	end
end

function UIMagicMagically:setImageMagic(Image_bg,Image_magic_bg,Image_magic,data)
	local configid = 0
	local skinData = nil
	for p,q in ipairs(ArtifactCache.getArtifact()) do
		-- print('----------->',q.skinid,data.id)
		if q.skinid ~= 0  then
			skinData = g_tab("TAB_ArtifactTrans",q.skinid)
			if skinData.TransType == data.TransType then
				configid = q.configid
			end
		end
	end
	if configid ~= 0 then
		Image_magic_bg:show()
		Image_magic:show()
		if data.TransType == self.SkinIndex then
			Image_magic_bg:loadTexture('ui_magicmagically_6.png',1)
		else
			Image_magic_bg:loadTexture('ui_magicmagically_5.png',1)
		end
		local artData = g_tab("TAB_Artifact",configid)
		self:loadIcon(Image_magic,"Magic","magic_" .. artData.RoleShapesID)
	else
		Image_magic_bg:hide()
		Image_magic:hide()
	end
end

function UIMagicMagically:touchMagic(sender)
	self.SkinIndex = sender.TransType
	left = sender.TransType
	local configid = 1
	for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
		if v.TransType == left and v.EffTime == -1 then
			configid = v.id
			break
		end
	end
	for i,v in ipairs(self.SkinList) do
		if v.type == left then
			configid = v.configid
		end
	end

	self:initSkinId( {index = left,configid = configid} )
end

function UIMagicMagically:drawLevel( ... )
	dump('drawLevel')
	self.nodes.Panel_get_activate:hide()
	self.nodes.Panel_get_change:hide()
	self.nodes.Panel_level_up:show()

	if GAME_NAME == "xiyou" then
		self.Panel_magic_skill:hide()
	end
	self.nodes.Text_now_level:setString(string.format(g_getStrById(1214),g_tab("TAB_ArtifactTrans",self.configid,"Level")))
	
	--幻化属性
	if not self.isChangeCost then
		self:stopAllActions()
	 	self.nodes.ListView_magic_all_ob:removeAllChildren()
	 	g_createListViewItem(self, self.nodes.ListView_magic_all_ob,2,self.skinData.u_Attribute, self.nodes.Panel_magic_ob_att, handler(self, self.drawMagicObItem))
	end

	--升级
	local Text_level_coin_num_2 = g_seekWidgetByName(self.nodes.Panel_level_up,"Text_level_coin_num_2")
	local Image_level_up_coin_2 = g_seekWidgetByName(self.nodes.Panel_level_up,"Image_level_up_coin_2")
	local Image_3_0 = g_seekWidgetByName(self.nodes.Panel_level_up,"Image_3_0")
	local Text_click_lvup = g_seekWidgetByName(self.nodes.Panel_level_up,"Text_click_lvup")
	print('self.skinData.EffTime', self.skinData.EffTime)
	if self.skinData.EffTime == -1 then
		print('#self.skinData.u_Cost', #self.skinData.u_Cost)
		if #self.skinData.u_Cost > 0 then
			Text_click_lvup:setString(g_getStrById(132))
			Text_level_coin_num_2:setString(string.format("%s/%s",g_getBigNumString(ItemCache.getItemCount(self.skinData.u_Cost[self.selectCost][1])),g_getBigNumString(self.skinData.u_Cost[self.selectCost][2])))
			if ItemCache.getItemCount(self.skinData.u_Cost[self.selectCost][1]) < self.skinData.u_Cost[self.selectCost][2] then
				Text_level_coin_num_2:setColor(cc.c3b(255,0,0))
			else
				Text_level_coin_num_2:setColor(cc.c3b(255,255,255))
			end
			g_loadTextureByCode(Image_level_up_coin_2,"res/icon/Item/item_".. g_tab("TAB_Item",self.skinData.u_Cost[self.selectCost][1],"Icon") ..".png",self)
			g_showItemTips(Image_level_up_coin_2,{configid = self.skinData.u_Cost[self.selectCost][1]})
			self.nodes.Button_click_lvup.cost = self.skinData.u_Cost
			self.nodes.Button_click_lvup.configid = self.configid
			self:addTouchEventListenerWithType(self.nodes.Button_click_lvup,handler(self, self.LevelUp))

			local maxlv = true
			for i,v in ipairs(g_tabSrc('TAB_ArtifactTrans')) do
				if v.TransType == self.skinData.TransType and v.Level > self.skinData.Level then
					maxlv = false
					break
				end
			end
			if maxlv then-- 满级
				Text_level_coin_num_2:hide()
				Image_level_up_coin_2:hide()
				Image_3_0:hide()
				self.nodes.Button_click_lvup:hide()
				self.nodes.Button_change_item:hide()
				self.nodes.Button_magically:setPositionX(self.nodes.Panel_level_up:getContentSize().width / 2)
				-- self.nodes.Text_over_magically:setPositionX(self.nodes.Panel_level_up:getContentSize().width / 2)
			else
				Text_level_coin_num_2:show()
				Image_level_up_coin_2:show()
				Image_3_0:show()
				self.nodes.Button_click_lvup:show()
				self.nodes.Button_change_item:show()
				self.nodes.Button_magically:setPositionX(self.nodes.Button_magically.inipos.x)
				-- self.nodes.Text_over_magically:setPositionX(self.nodes.Button_magically.inipos.x)
			end
		else
			Text_level_coin_num_2:hide()
			Image_level_up_coin_2:hide()
			Image_3_0:hide()
			self.nodes.Button_click_lvup:hide()
			self.nodes.Button_change_item:hide()
			self.nodes.Button_magically:setPositionX(self.nodes.Panel_level_up:getContentSize().width / 2)
			-- self.nodes.Text_over_magically:setPositionX(self.nodes.Panel_level_up:getContentSize().width / 2)
		end
	else
		Text_level_coin_num_2:hide()
		Image_level_up_coin_2:hide()
		Image_3_0:hide()
		Text_click_lvup:setString(g_getStrById(1975))
		self.nodes.Button_click_lvup:hide()
		self:addTouchEventListenerWithType(self.nodes.Button_click_lvup,handler(self, self.showActivate))
		self.nodes.Button_click_lvup:show()

				self.nodes.Button_magically:setPositionX(self.nodes.Button_magically.inipos.x)
				-- self.nodes.Text_over_magically:setPositionX(self.nodes.Button_magically.inipos.x)
	end

	local useArt
	for i,v in ipairs(ArtifactCache.artifact) do
		if v.skinid == self.configid then
			useArt = v
		end
	end
	self.nodes.Button_magically.sureartid = nil
	self.nodes.Button_magically.skinid = 0
	if useArt then
		if useArt.configid == self._args[1] then
			self.nodes.Text_magically:setString(g_getStrById(1974))
		else
			self.nodes.Button_magically.skinid = self.configid
			self.nodes.Button_magically.sureartid = self._args[1]
			self.nodes.Text_magically:setString(g_getStrById(563))
		end
		self.nodes.Text_over_magically:show()
		self.nodes.Text_over_magically:setString(string.format(g_getStrById(1976),g_tab("TAB_Artifact",useArt.configid,"s_Name")))
		
	else
		self.nodes.Button_magically.skinid = self.configid
		self.nodes.Text_over_magically:hide()
		self.nodes.Text_magically:setString(g_getStrById(563))
	end

	self.nodes.Button_magically.artifactid = self._args[1]
	self:addTouchEventListenerWithType(self.nodes.Button_magically,handler(self, self.magically))
end

function UIMagicMagically:drawMagicObItem(item)
	local v = item.data
	local Image_magic_att_icon = g_seekWidgetByName(item,"Image_magic_att_icon")
	local Text_magic_att = g_seekWidgetByName(item,"Text_magic_att")
	local att = v[2]
	g_loadTextureByCode(Image_magic_att_icon,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)

	if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
		Text_magic_att:setString(string.format("%s:%s",g_tab("TAB_Attribute",v[1],"s_Describe"),(att / 100)..'%'))
	else
		Text_magic_att:setString(string.format("%s:%s",g_tab("TAB_Attribute",v[1],"s_Describe"),att))
	end
end

function UIMagicMagically:showActivate( ... )
	self.lastSkinData = self.skinData
	for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
		if v.TransType == self.skinData.TransType and v.EffTime == -1 and v.Level == 1 then
			self.skinData = v
			self.TransType = v.TransType
			self.configid = v.id
		end
	end
	self:drawActivate()
end

function UIMagicMagically:drawActivate( ... )
	dump('drawActivate')
	dump(#self.skinData.u_ActCost)

	if GAME_NAME == "xiyou" then
		self.Panel_magic_skill:show()
	end
	if #self.skinData.u_ActCost > 0 then
		self.nodes.Panel_get_change:hide()
		self.nodes.Panel_get_activate:show()
		self.nodes.Panel_level_up:hide()


		if GAME_NAME == "xiyou" then
			self.Panel_magic_skill:hide()
		end

		local percent = math.min(100, math.floor(ItemCache.getItemCount(self.skinData.u_ActCost[1]) / self.skinData.u_ActCost[2] * 100))
	 	self.nodes.LoadingBar_activate:setPercent(percent)
	 	self.nodes.Text_activate_num:setString(string.format(g_getStrById(1108),ItemCache.getItemCount(self.skinData.u_ActCost[1]),self.skinData.u_ActCost[2]))
	 	
	 	if self.skinData.EffTime == -1 then
	 		if GAME_NAME == "xiyou" then
	 		else
	 			self.nodes.Button_back_activate:hide()
	 		end
	 		
	 		self.nodes.Button_get_activate:setPositionX(self.nodes.Panel_get_activate:getContentSize().width / 2)
	 	else
			self.nodes.Button_back_activate:show()
			self.nodes.Button_get_activate:setPositionX(self.nodes.Button_get_activate.inipos.x)
		end
		self.nodes.Button_get_activate.configid = self.configid
		self:addTouchEventListenerWithType(self.nodes.Button_get_activate,handler(self,self.activate))
	else
		self.nodes.Panel_get_change:show()
		self.nodes.Panel_get_activate:hide()
		self.nodes.Panel_level_up:hide()

		local TaskData = {}
            	-- dump(MissionCache.magicSkin)
    	for i,v in ipairs(g_tabSrc("TAB_ArtifactTaskAct")) do
    		print('v.GroupiD', v.GroupiD, 'self.skinData.id', self.skinData.id)
            if v.GroupiD == self.skinData.id then
                for k,m in ipairs(MissionCache.magicSkin) do
                    if i == m.configid then
                    	local data = {}
                    	data.server = m
                    	data.table = v
                        table.insert(TaskData,data)
                    end
                end
            end
        end

	    local progress = 0
		for i,v in ipairs(TaskData) do
			if v.server.status ~= 0 then
				progress = progress + 1
			end
		end
		self.nodes.LoadingBar_progress:setPercent(progress/#TaskData*100)
		self.nodes.Text_progress_num:setString(string.format(g_getStrById(1264),progress,#TaskData))

		-- local magicSkill = LocalData.skillModel[g_tab("TAB_Artifact",self._type,"Skill")][1]
		-- g_loadTextureByCode(self.nodes.Image_magic_skill,"res/icon/Skill/skill_"..magicSkill.Icon ..".png")
		-- self.nodes.Text_magic_skill_name:setString(magicSkill.s_Name)
		
		-- self.nodes.Text_magic_skill_des:setString(magicSkill.s_Describe)

		self:stopAllActions()
		self.nodes.ListView_task:removeAllChildren()

		g_createListViewItem(self, self.nodes.ListView_task,2,TaskData, self.nodes.Panel_task, handler(self, self.updateTask))
	end
end

function UIMagicMagically:updateTask( item )
	local Panel_item = g_seekWidgetByName(item,"Panel_item")
	local Text_task_content = g_seekWidgetByName(item,"Text_task_content"):setString(item.data.table.s_Des..string.format(g_getStrById(1108),item.data.server.progress,item.data.table.Progress))
	local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.go))
	Button_go.Jump = item.data.table.Jump
	Button_go:setName("Button_go_"..item.index)
	local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.taskReward))
	Button_get:setName("Button_get_"..item.index)
	Button_get.configid = item.data.server.configid
	Button_get.datatype = item.data.server.datatype
	local Image_get_over = g_seekWidgetByName(item,"Image_get_over")

	for i,v in ipairs(g_tabSrc("TAB_Drop")) do
		if item.data.table.Dropid == v.DropID then
			local nitem = G_ItemAll:icon({configid = v.DropItemID, netData = {count = v.MaxDropNum}})
			Panel_item:addChild(nitem)
			g_showItemTips(Panel_item, {configid = v.DropItemID})
		end
	end
-- dump(item.data)
	if item.data.server.progress < item.data.table.Progress then
		Button_go:show()
		Button_get:hide()
		Image_get_over:hide()
	elseif item.data.server.progress >= item.data.table.Progress then
		if item.data.server.status ~= 0 then
			Button_go:hide()
			Button_get:hide()
			Image_get_over:show()
		else
			self:remReddot(Button_get)
			self:addReddot(self.__cname,Button_get, -10, -10, nil, 1, nil, nil, 'noinsert')
			Button_go:hide()
			Button_get:show()
			Image_get_over:hide()
		end
	end
	
end

function UIMagicMagically:go( sender )
	print("======",sender.Jump,g_manager:find("UIGuildTask"))
	if g_manager:find("UIGuildTask") then
		if sender:getName() == "Button_go_2" then
			g_jump_UIHook_check_cache()
			g_checkLearnTaskEnd(true)
		end	
	else	
		g_openUIBySouceType(sender.Jump)
		-- self:close()
	end
	
end

function UIMagicMagically:taskReward( sender )
	local reader = mission_pb.MSG_MISSION_GET_REWARD_REQ()
	reader.configid = sender.configid
	reader.datatype = sender.datatype
	NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_GET_REWARD_REQ,reader)
end

function UIMagicMagically:left( ... )
	print("===========self.TransType",self.SkinIndex,self.SkinNum)
	local left = self.SkinIndex - 1
	if left <= 0 then
		left = self.SkinNum
	end
	self.SkinIndex = left
	dump(left)
	left = self.TransList[left].TransType
	dump(left)

	print("========left",left)
	local configid = 1
	for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
		if v.TransType == left and v.EffTime == -1 then
			configid = v.id
			break
		end
	end
	for i,v in ipairs(self.SkinList) do
		if v.type == left then
			configid = v.configid
		end
	end

	self:initSkinId( {index = left,configid = configid} )
end

function UIMagicMagically:right( ... )
	print("===========self.TransType",self.SkinIndex,self.SkinNum)
	local right = self.SkinIndex + 1
	if right > self.SkinNum then
		right = 1
	end
	self.SkinIndex = right
	dump(right)
	right = self.TransList[right].TransType
	dump(right)

	local configid = 1

	for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
		if v.TransType == right and v.EffTime == -1 then
			configid = v.id
			break
		end
	end
	for i,v in ipairs(self.SkinList) do
		if v.type == right then
			configid = v.configid
		end
	end
	print("===========right",right)
	self:initSkinId( {index = right,configid = configid} )
end

function UIMagicMagically:LevelUp( sender )
	print("=============configid",sender.configid,sender.cost[self.selectCost][1])
	if ItemCache.getItemCount(sender.cost[self.selectCost][1]) < sender.cost[self.selectCost][2] then
		g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",sender.cost[self.selectCost][1],"s_Name")))
		return
	end
	local reader = artifact_pb.MSG_ARTIFACT_SKIN_LV_REQ() 
	reader.configid = sender.configid
	reader.usetype = self.selectCost - 1
	g_need_sync_heroinfo = true
	NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKIN_LV_REQ,reader)
	-- body
end

function UIMagicMagically:magically( sender )
	print("=================artifactid==skinid",sender.artifactid,sender.skinid)
	dump(g_tab("TAB_Artifact", sender.artifactid, 's_Name'))
	dump(g_tab("TAB_ArtifactTrans", sender.skinid, 's_TransName'))
	if sender.sureartid then
		g_openDlgWithName('UISureAgain'):setData(string.format(g_getStrById(2175), g_tab("TAB_Artifact", sender.sureartid, 's_Name'), g_tab("TAB_ArtifactTrans", sender.skinid, 's_TransName')), function()
			local reader = artifact_pb.MSG_ARTIFACT_SKIN_CHANG_REQ()
			reader.artifactid = sender.artifactid
			reader.skinid = sender.skinid
			g_need_sync_heroinfo = true
			NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKIN_CHANG_REQ,reader)
		end)
	else
		local reader = artifact_pb.MSG_ARTIFACT_SKIN_CHANG_REQ()
		reader.artifactid = sender.artifactid
		reader.skinid = sender.skinid
		g_need_sync_heroinfo = true
		NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKIN_CHANG_REQ,reader)
	end
	-- body
end

function UIMagicMagically:activate( sender )
	print("=============configid",sender.configid)
	if ItemCache.getItemCount(self.skinData.u_ActCost[1]) >= self.skinData.u_ActCost[2] then
		self.configid = sender.configid
		local reader = artifact_pb.MSG_ARTIFACT_SKIN_ACTIVATE_REQ() 
		reader.configid = sender.configid
		g_need_sync_heroinfo = true
		NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKIN_ACTIVATE_REQ,reader)
	else
		g_showTipsById(2176)
	end
end

function UIMagicMagically:Smelt( ... )
	g_openDlgWithName('UIMagicSmelt')
end

function UIMagicMagically:viewback()
	if GAME_NAME == "xiyou" then
		self:close()
	else
		self:drawLevel()
	end
end

function UIMagicMagically:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ARTIFACT_SKIN_LV_RESP then
		if reader.returncode == 0 then
			-- self.SkinList = {}
			-- for i,v in ipairs(ArtifactCache.callyData) do
			-- 	table.insert(self.SkinList, v)
			-- end
			g_showTipsById(1659)
		end
	elseif msgid == msg_pb.MSGID_ARTIFACT_SKIN_LIST_RESP then
		if reader.returncode == 0 then
			self.SkinList = {}
			print('幻化列表')
			printLog(reader)
			for i,v in ipairs(reader.skin) do
				-- if v.configid == self.lastSkinId then
				-- else
					local data = {}
					data.configid	= v.configid   --配置id
					data.start_time	= v.start_time --开始时间
					data.exist_time	= v.exist_time --持续时间
					data.type       = v.type       --类型
					table.insert(self.SkinList,data)
				-- end
			end
			self:initSkinId({index = self.TransType})
		end
	elseif msgid == msg_pb.MSGID_ARTIFACT_SKIN_ACTIVATE_RESP then
		if reader.returncode == 0 then
			print('幻化激活')
			-- printLog(reader)
			NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKIN_LIST_REQ)
			-- self.lastSkinId = reader.skinid
			-- self:initSkinId({index = self.TransType,configid = self.configid})
			g_award(reader)
			g_openDlgWithName('UIMagicActivate',DlgManager._border,{magicId = 0,skinId = self.configid})
		end
	elseif msgid == msg_pb.MSGID_ARTIFACT_SKIN_CHANG_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(self.SkinList) do
				if v.configid == reader.artifact.configid then
					v.configid		= reader.artifact.configid
					v.start_time	= reader.artifact.start_time
					v.exist_time	= reader.artifact.exist_time
					v.type       	= reader.artifact.type
				elseif v.configid == reader.oldart.configid then
					v.configid		= reader.oldart.configid
					v.start_time	= reader.oldart.start_time
					v.exist_time	= reader.oldart.exist_time
					v.type       	= reader.oldart.type
				end
			end
			NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_LIST_REQ)
		end
	elseif msgid == msg_pb.MSGID_ARTIFACT_LIST_RESP then
		if reader.returncode == 0 then
			self:initSkinId({index = self.TransType,configid = self.configid})
		end
	elseif msgid == msg_pb.MSGID_MISSION_GET_REWARD_RESP then
		if reader.returncode == 0 then
			if reader.datatype == 5 then
				g_award(reader)
				self:drawActivate()
			end
		end
	elseif msgid == msg_pb.MSGID_ARTIFACT_SKIN_DELETE_RESP then
		if reader.returncode == 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKIN_LIST_REQ)
		end
	elseif msgid == msg_pb.MSGID_ARTIFACT_SKIN_UPDATE_RESP then
		if reader.returncode == 0 then
			local have = false
			for i,v in ipairs(self.SkinList) do
				if v.configid == reader.skin.configid then
					have = true
					v.start_time	= reader.skin.start_time
					v.exist_time	= reader.skin.exist_time
					v.type       = reader.skin.type
				end
			end

			if not have then
				local data = {}
				data.configid	= reader.skin.configid   --配置id
				data.start_time	= reader.skin.start_time --开始时间
				data.exist_time	= reader.skin.exist_time --持续时间
				data.type       = reader.skin.type       --类型
				table.insert(self.SkinList,data)
			end
			print('幻化更新')
			print('reader.skin.configid', reader.skin.configid)

			self:initSkinId({index = self.TransType})
		end
	end
end

return UIMagicMagically