local UIMagic = class("UIMagic", UIBase)

function UIMagic:onInit()
	self.csbPath = "res/ccs/UIMagic.csb"
	self:createNode()
	self.reopen = g_tabSrc("TAB_ArtifactReopen")
    self.blessing = g_tabSrc("TAB_ArtifactBlessing")
	self.Button_model_show = g_seekWidgetByName(self._root,"Button_model_show",handler(self,self.allMagic))
	self.Text_magic_name = g_seekWidgetByName(self._root,"Text_magic_name")
	self.Button_left = g_seekWidgetByName(self._root,"Button_left",handler(self,self.left))
	self.Button_right = g_seekWidgetByName(self._root,"Button_right",handler(self,self.right))
	self.Button_explain = g_seekWidgetByName(self._root,"Button_explain",handler(self,self.openHelp))
	if GAME_NAME == "xiyou" then
	else
		self.Panel_model = g_seekWidgetByName(self._root,"Panel_model",handler(self,self.attribute))
	end

	self.Panel_culture = g_seekWidgetByName(self._root,"Panel_culture")
	self.Button_level_up = g_seekWidgetByName(self._root,"Button_level_up",handler(self,self.switchPage))
	self.Button_level_up.switchType = 1
	self.ListView_magic_all_ob = g_seekWidgetByName(self._root,"ListView_magic_all_ob")

	self.Button_skill = g_seekWidgetByName(self._root,"Button_skill",handler(self,self.switchPage))
	self.Button_skill.switchType = 2
	self.Button_refine = g_seekWidgetByName(self._root,"Button_refine",handler(self,self.switchPage))
	self.Button_refine.switchType = 3
	self.typeBtns = {
		self.Button_level_up,self.Button_skill,self.Button_refine
	}
	self.Button_recast = g_seekWidgetByName(self._root,"Button_recast",handler(self,self.openRecast)):hide()
	self.Button_magically = g_seekWidgetByName(self._root,"Button_magically",handler(self,self.openMagically))
	self.Button_seal = g_seekWidgetByName(self._root,"Button_seal",handler(self,self.openSeal))
	self.Button_stop = g_seekWidgetByName(self._root,"Button_stop",handler(self,self.setOneKeyStop)):hide()
	self.Button_magic_tips = g_seekWidgetByName(self._root,"Button_magic_tips",handler(self,self.attribute))
	self.Button_wish = g_seekWidgetByName(self._root,"Button_wish",handler(self,self.openWish)):hide()
	self.Image_skill_bonus_bg = g_seekWidgetByName(self._root,"Image_skill_bonus_bg")
	self.Panel_level_up = g_seekWidgetByName(self._root,"Panel_level_up")
	self.Panel_skill_lv = g_seekWidgetByName(self._root,"Panel_skill_lv")
	self.Panel_refine = g_seekWidgetByName(self._root,"Panel_refine")
	self.Panel_skill_bonus = g_seekWidgetByName(self._root,"Panel_skill_bonus")
	self.Panel_magic_ob_att = g_seekWidgetByName(self._root,"Panel_magic_ob_att")
	self.ListView_skill_bonus = g_seekWidgetByName(self._root,"ListView_skill_bonus")
	self.Text_level_up = g_seekWidgetByName(self._root,"Text_level_up")
	self.Text_skill = g_seekWidgetByName(self._root,"Text_skill")
	self.Text_refine = g_seekWidgetByName(self._root,"Text_refine")
	self.Button_one_click_lvup = g_seekWidgetByName(self.Panel_level_up,"Button_one_click_lvup",handler(self,self.LevelUp))
	self.Panel_effect_up = g_seekWidgetByName(self._root,"Panel_effect_up")
	g_seekWidgetByName(self._root,"Text_recast")
	g_seekWidgetByName(self._root,"Text_magically")
	g_seekWidgetByName(self._root,"Text_seal")
	g_seekWidgetByName(self._root,"Text_all_att_des")
	self.btnsText = {
		self.Text_level_up,self.Text_skill,self.Text_refine
	}
	
	self.Panel_task_all = g_seekWidgetByName(self._root,"Panel_task_all")

	self._type = 1

	self.Text_max = g_seekWidgetByName(self._root,"Text_max"):hide()

	self:nextType()
	
	self:drawUpView()

	self:drawUI(self._type)
	if self.magicData and self.magicData.lv and self.magicData.lv >= 3 then
		self:addReddot(self.__cname, self.nodes.Button_seal, -12, -10, ArtifactCache.reddotArtSeal, 1)
	end
	self:addReddot(self.__cname, self.nodes.Button_magically, -12, -10, ArtifactCache.reddotCally, 1)
	self:showReddot()

	-- dump(ArtifactCache.artifact)
	print("=====选的,自动,神器数",g_player.lineups[1][1].weaponid,self._type,#ArtifactCache.artifact)
	-- NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_LIST_REQ)
end

function UIMagic:drawUpView( ... )
	if GAME_NAME == "xiyou" then
		self.Panel_magic_skill = g_seekWidgetByName(self._root,"Panel_magic_skill")
		self.Panel_magic_pet = g_seekWidgetByName(self._root,"Panel_magic_pet")
		self.PageView_magic_pet = g_seekWidgetByName(self._root,"PageView_magic_pet")
		self.Panel_move = g_seekWidgetByName(self._root,"Panel_move")
		self.ListView_skill_show = g_seekWidgetByName(self._root,"ListView_skill_show")
		self.Panel_skill_show = g_seekWidgetByName(self._root,"Panel_skill_show")
		self.Text_allskill_lv = g_seekWidgetByName(self._root,"Text_allskill_lv")

		self.datalist = {}
		for i,v in ipairs(g_tabSrc("TAB_Artifact")) do
			local have = false
			for k,da in ipairs(ArtifactCache.artifact) do
				if da.configid == v.id then
					local t = {
						isNet = 1,
						data = v,
						netData = da
					}
					table.insert(self.datalist,t)
					have = true
					break
				end
			end
			if not have then
				local t = {
					isNet = 0,
					data = v
				} 
				table.insert(self.datalist,t)
				break
			end
		end


		for i,v in ipairs(g_tabSrc("TAB_Artifact")) do
			local Panel_skill_show = self.Panel_skill_show:clone()
			local Image_skill_icon = g_seekWidgetByName(Panel_skill_show,"Image_skill_icon")
			local Text_skillshow_name = g_seekWidgetByName(Panel_skill_show,"Text_skillshow_name")
			local magicSkill = LocalData.skillModel[v.Skill][1]
			dump(v.Icon)
			g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..v.Icon ..".png",self)
			Text_skillshow_name:setString(v.s_Name)

			local lv = 1
			if ArtifactCache.artifact[1] then
				lv = ArtifactCache.artifact[1].skilllv
			end

			self.Text_allskill_lv:setString(g_getStrById(20).. lv)
			local reLv = ArtifactCache.artReponLv(v.id)
			local artInfo = {}
	        artInfo.configid = v.id
			artInfo.reopen_lv = reLv
	        artInfo.bless_lv = ArtifactCache.bless_lv
			artInfo.create_time = ArtifactCache.create_time
	        local param = {
	            artifactblessreopen = artInfo
	        }
			UIBase:addTouchEventListenerWithType(Image_skill_icon,function()
				g_openDlgWithName("UITipsSkill",DlgManager._border,{v.Skill,lv,nil,nil,nil,nil,nil,param})
			end)
			self.ListView_skill_show:pushBackCustomItem(Panel_skill_show)
		end
		self.PageView_magic_pet:removeAllChildren()
		for i,v in ipairs(self.datalist) do
			local Panel_magic_pet = self.Panel_magic_pet:clone()
			local Image_activate = g_seekWidgetByName(Panel_magic_pet,"Image_activate")
			local Text_magic_name = g_seekWidgetByName(Panel_magic_pet,"Text_magic_name")
			local Panel_model = g_seekWidgetByName(Panel_magic_pet,"Panel_model")
			local Image_attdes = g_seekWidgetByName(Panel_magic_pet,"Image_attdes")
			local Button_look = g_seekWidgetByName(Panel_magic_pet,"Button_look",handler(self,self.showMagicInfo))
			Button_look.id = v.data.id

			Text_magic_name:setString(v.data.s_Name) 
			local Panel_model_effect = GameEffect.createEffect(self,3,skinId,nil,nil,false,false)
		    Panel_model_effect:addTo(Panel_model)
		    Panel_model_effect:setPosition(Panel_model:getContentSize().width/2,Panel_model:getContentSize().height/2)
			if v.isNet == 1 then
				Image_activate:hide()
				Panel_model_effect:setAnimation(0, 'holdon', true)
			else
				Image_activate:show()
				Panel_model_effect:setAnimation(0, 'gray', true)
			end

			local skinid = 0
			if v.isNet == 0 then
				skinid = v.RoleShapesID 
			else
				if v.netData.skinid == 0 then
					skinId = g_tab('TAB_Artifact', v.netData.configid, 'RoleShapesID')
				else
					skinId = g_tab('TAB_ArtifactTrans',v.netData.skinid,'RoleShapesID')
				end
			end


		    g_loadTextureByCode(Image_attdes,"res/icon/UIMagic/magic_skill_"..v.data.Icon ..".png",self)

			self.PageView_magic_pet:addPage(Panel_magic_pet)
		end
			
		self.PageView_magic_pet:addEventListener(function(sender,event)
	        if event==ccui.PageViewEventType.turning then
	        	self._type = self.PageView_magic_pet:getCurrentPageIndex() + 1
	        	if #ArtifactCache.artifact == 5 then
	        	else
	        		self:drawUI(self._type)
	        	end
	            if self.PageView_magic_pet:getCurrentPageIndex() + 1 > #self.datalist -1 then
	            	self.Button_right:hide()
	            	self.Button_left:show()
					return
				end
				if self.PageView_magic_pet:getCurrentPageIndex() - 1 == -1 then
					self.Button_right:show()
	            	self.Button_left:hide()
					return
				end

				self.Button_right:show()
            	self.Button_left:show()
	        end
    	end)

		-- self.PageView_magic_pet:scrollToPage(#self.datalist -1)  
		self.PageView_magic_pet:setCurrentPageIndex(#self.datalist -1)  
		self.Button_right:hide()
		
		self.Panel_move:addTouchEventListener(function(sender,_type)
	    	if _type == TOUCH_EVENT_BEGAN then
				sender.lastPos = sender:getTouchBeganPosition()
	    	elseif _type == TOUCH_EVENT_MOVED then
	    		
	    	elseif _type == TOUCH_EVENT_ENDED then
				local pos = sender:getTouchEndPosition()
				print("====",pos.x,sender.lastPos.x)
				if math.abs(pos.x- sender.lastPos.x) < 20 then
					return
				end
				if pos.x < sender.lastPos.x then
					if self.PageView_magic_pet:getCurrentPageIndex() + 1 > #self.datalist -1 then
						return
					end
					self.PageView_magic_pet:scrollToPage(self.PageView_magic_pet:getCurrentPageIndex() + 1,0.2)
				else
					if self.PageView_magic_pet:getCurrentPageIndex() - 1 == -1 then
						return
					end
					self.PageView_magic_pet:scrollToPage(self.PageView_magic_pet:getCurrentPageIndex() -1,0.2)  
				end
	    	elseif _type == TOUCH_EVENT_CANCELED then
	    	end
	    end)

		dump(self.datalist)
	end
end

function UIMagic:nextType(getReward)
	table.sort( ArtifactCache.artifact, function ( a,b )
		return g_sort_table_max(a,b,{"configid"})
	end )
	if #ArtifactCache.artifact >= 5 then
		if g_player.lv >= g_tab("TAB_GlobleValue",10467,"Value") then
			self.Button_wish:show()
			NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_BLESSING_INFO_REQ) -- 神器解封
			self:addReddot(self.__cname, self.Button_wish, -12, -10, ArtifactCache.artWishReddot, 1)
			local gameEffect = GameEffect.createEffect(self,4,283,nil,nil,false,true)
            gameEffect:setPosition(self.nodes.Panel_effect_wish:getContentSize().width/2, self.nodes.Panel_effect_wish:getContentSize().height / 2)
            gameEffect:addTo(self.nodes.Panel_effect_wish)
            gameEffect:setAnimation(0,'animation',true)
		else
			self.nodes.Text_wish_des:show()
			self.nodes.Text_seal_des:hide()
			self.nodes.Text_wish_des:setString(g_getStrById(4644))
			g_setLabelScale(self.nodes.Text_wish_des)
		end
		self.Panel_task_all:hide()
		self.Panel_culture:show()
		self.Button_model_show:hide()
		for i,v in ipairs(ArtifactCache.artifact) do
			if v.configid == g_player.lineups[1][1].weaponid then
				self._type = v.configid
				break
			end
			self._type = i
		end
		if getReward then
			self.next = false
			g_openDlgWithName('UIMagicActivate',DlgManager._border,{magicId = 5,skinId = 0})
        end
	else
		self.Button_model_show:show()
		self.Panel_task_all:show()
		self.Panel_culture:hide()
		for i,v in ipairs(g_tabSrc("TAB_Artifact")) do
			if #ArtifactCache.artifact == 0 then
				self._type = 1
				break
			end
            if i == ArtifactCache.artifact[1].configid + 1 or i == #g_tabSrc("TAB_Artifact") then
            	if self._type ~= i and getReward then
            		self.next = false
					g_openDlgWithName('UIMagicActivate',DlgManager._border,{magicId = self._type,skinId = 0})
            	end
                self._type = i
                break
            end
        end
	end
end

function UIMagic:openWish()
	g_openDlgWithName("UIMagicWish",DlgManager._ui)
end



function UIMagic:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{6})
end

function UIMagic:removeReddotMagically()
	self:showReddot();
	--if not ArtifactCache.reddotCally() and  pcall(function() local isExist = self.nodes.Button_magically.imagePush end) then
	--	self:remReddot(self.nodes.Button_magically)
	--end
	--if not ArtifactCache.reddotArtSeal() and  pcall(function() local isExist = self.nodes.Button_seal.imagePush end) then
	--	self:remReddot(self.nodes.Button_seal)
	--end
end

function UIMagic:drawUI( _type )
	-- dump(ArtifactCache.getArtifact())
	local magicData = ArtifactCache.artifact
	-- dump(magicData)
	table.sort( magicData, function ( a,b )
		return g_sort_table_max(a,b,{"configid"})
	end )

	if #ArtifactCache.getArtifact() > 0 then
		if _type < ArtifactCache.artifact[1].configid + 1 then
	    	self.isTask = 0
	    elseif _type == ArtifactCache.artifact[1].configid + 1 then
	    	self.isTask = 1
	    end
	else
		self.isTask = 1
	end

	local skinId
	if self.isTask == 1 then
		for i,v in ipairs(g_tabSrc("TAB_Artifact")) do
			if i == _type then
				self.magicData = v
				self.magicData.skinid = 0
				skinId = v.RoleShapesID
			end
		end
	else
		for i,v in ipairs(ArtifactCache.artifact) do
			if v.configid == _type then
				self.magicData = v
				if v.skinid == 0 then
					skinId = g_tab('TAB_Artifact', self.magicData.configid, 'RoleShapesID')
				else
					skinId = g_tab('TAB_ArtifactTrans',v.skinid,'RoleShapesID')
				end
			end
		end
	end

	if GAME_NAME == "xiyou" then
		if #ArtifactCache.artifact == 0 then
	    	self.Button_left:hide()
	    	self.Button_right:hide()
	    end
	else

		if self.Panel_model_effect then
			self.Panel_model_effect:removeFromParent()
		end
		
		self.Panel_model_effect = GameEffect.createEffect(self,3,skinId,nil,nil,false,false)

		self.Panel_model_effect:setAnimation(0, 'holdon', true)
	    self.Panel_model_effect:addTo(self.Panel_model)
	    self.Panel_model_effect:setPosition(self.Panel_model:getContentSize().width/2,self.Panel_model:getContentSize().height/2)
	-- print("_+_+_+++++++++++++++++++++++++++++==============",self.magicData.RoleShapesID,g_tab('TAB_Artifact', self.magicData.configid, 'RoleShapesID'))
	    -- print("-=-=-=-==-=-==-",self.isTask,ArtifactCache.artifact[1].configid)
	    if self.isTask == 1 then
	    	self.Panel_model_effect:setAnimation(0,"black",true)
	    else
	    	self.Panel_model_effect:setAnimation(0,"animation_1",true)
	    end
	    self:setName() --神器名字
		if #ArtifactCache.artifact == 0 then
	    	self.Button_left:hide()
	    	self.Button_right:hide()
	    else
	    	self.Button_left:show()
	    	self.Button_right:show()
	    end
	end

  

    if #ArtifactCache.artifact < 5 then
    	self.Panel_task_all:show()
		self.Panel_culture:hide()
    	local TaskData = {}
    	for i,v in ipairs(g_tabSrc("TAB_ArtifactOpen")) do
            if v.Groupid == self._type then
            	-- dump(MissionCache.magic)
                for k,m in ipairs(MissionCache.magic) do
                    if i == m.configid then
                    	local data = {}
                    	data.server = m
                    	data.table = v
                        table.insert(TaskData,data)
                    end
                end
            end
        end
        -- dump(TaskData)
		self:drawTask({TaskData = TaskData})
		-- self.Panel_model:setTouchEnabled(false)
	else
		if g_player.lv >= g_tab("TAB_GlobleValue",10467,"Value") then
			self.Button_wish:show()
			NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_BLESSING_INFO_REQ) -- 神器解封
			self:addReddot(self.__cname, self.Button_wish, -12, -10, ArtifactCache.artWishReddot, 1)
		else
			self.nodes.Text_wish_des:show()
			self.nodes.Text_seal_des:hide()
			self.nodes.Text_wish_des:setString(g_getStrById(4644))
			g_setLabelScale(self.nodes.Text_wish_des)
		end
		-- self.Panel_model:setTouchEnabled(true)
		self.Panel_task_all:hide()
		self.Panel_culture:show()
		self:setAttList() --技能描述
		self:setRefineAtt() -- 精炼属性
		self.switchType = self.switchType or  1
	    self:switchPage({switchType = self.switchType}) --神器升级

		-- self:addReddot(self.__cname, self.nodes.Button_level_up, -12, -10, ArtifactCache.reddotArtMainlineUp, 1)
		-- self:addReddot(self.__cname, self.nodes.Button_skill, -12, -10, ArtifactCache.reddotArtSkill, 3)
		-- self:addReddot(self.__cname, self.nodes.Button_refine, -12, -10, ArtifactCache.reddotArtRefine, 3)
		self:refMagicUpperDot()
	end
	dump(self.magicData)
end

function UIMagic:refMagicUpperDot()
	self:remReddot(self.nodes.Button_level_up)
	self:remReddot(self.nodes.Button_skill)
	self:remReddot(self.nodes.Button_refine)
	if ArtifactCache.reddotArtUpper(self.magicData.configid) then
		self:addReddot(self.__cname, self.nodes.Button_level_up, -12, -10, nil, 1, nil, nil, 'noinsert')
	end
	if ArtifactCache.reddotArtSkill(self.magicData.configid) then
		self:addReddot(self.__cname, self.nodes.Button_skill, -12, -10, nil, 1, nil, nil, 'noinsert')
	end
	if ArtifactCache.reddotArtRefine(self.magicData.configid) then
		self:addReddot(self.__cname, self.nodes.Button_refine, -12, -10, nil, 1, nil, nil, 'noinsert')
	end
end

function UIMagic:drawTask( sender ) 
	local progress = 0
	for i,v in ipairs(sender.TaskData) do
		if v.server.status ~= 0 then
			progress = progress + 1
		end
	end
	self.nodes.LoadingBar_progress:setPercent(progress/#sender.TaskData*100)
	self.nodes.Text_progress_num:setString(string.format(g_getStrById(1264),progress,#sender.TaskData))

	local magicSkill = LocalData.skillModel[g_tab("TAB_Artifact",self._type,"Skill")][1]
	g_loadTextureByCode(self.nodes.Image_magic_skill,"res/icon/Skill/skill_"..magicSkill.Icon ..".png",self)
	self.nodes.Text_magic_skill_name:setString(magicSkill.s_Name)
	
	self.nodes.Text_magic_skill_des:setString(magicSkill.s_Describe)


	if GAME_NAME == "xiyou" then
		local magicSkill = LocalData.skillModel[g_tab("TAB_Artifact",self._type,"Skill")][1]
		g_loadTextureByCode(self.nodes.Image_obtain_skill,"res/icon/Skill/skill_"..magicSkill.Icon ..".png",self)
		self.nodes.Text_obtain_skill_name:setString(magicSkill.s_Name)
		
		self.nodes.Text_obtain_skill_des:setString(magicSkill.s_Describe)
		if self._type < #self.datalist then
			self.Panel_magic_skill:hide()
		else
			self.Panel_magic_skill:show()
		end
	end

	self:stopAllActions()
	self.nodes.ListView_task:removeAllChildren()

	if progress == #sender.TaskData then
		self.nodes.ListView_task:hide()
		self.nodes.Panel_obtain:show()
		self.nodes.ListView_magic_ob:removeAllChildren()


		local attData = {}
		for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
			if v.Lv == 1 then
				attData = v
			end
		end
		g_createListViewItem(self, self.nodes.ListView_magic_ob,2,attData,self.Panel_magic_ob_att, handler(self,self.drawAtt))
		self:addTouchEventListenerWithType(self.nodes.Button_go_on, handler(self, self.go_on))
	else
		self.nodes.ListView_task:show()
		self.nodes.Panel_obtain:hide()
		g_createListViewItem(self, self.nodes.ListView_task,2,sender.TaskData, self.nodes.Panel_task, handler(self, self.updateTask))
	end
end

function UIMagic:drawAtt( item )
	-- dump(item.data)
	local Image_magic_att_icon = g_seekWidgetByName(item,"Image_magic_att_icon")
	local Text_magic_att = g_seekWidgetByName(item,"Text_magic_att")
	g_loadTextureByCode(Image_magic_att_icon,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",item.data[1],"Icon")..".png",self)
	Text_magic_att:setString(string.format("%s:%s",g_tab("TAB_Attribute",item.data[1],"s_Describe"),item.data[2]))
end

function UIMagic:go_on( ... )
	self:close()
	g_jump_UIHook_check_cache()
end

function UIMagic:updateTask( item )
	local Panel_item = g_seekWidgetByName(item,"Panel_item")
	local Text_task_content = g_seekWidgetByName(item,"Text_task_content"):setString(item.data.table.s_Des..string.format(g_getStrById(1108),item.data.server.progress,item.data.table.Progress))
	g_setLabelScale(Text_task_content)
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
	if (item.data.server.progress < item.data.table.Progress and item.data.table.Type ~= 13 and item.data.table.Type ~= 27) or (item.data.table.Type == 13 and g_player.lv < item.data.table.u_Param[1]) or (item.data.table.Type == 27 and g_player.fightpower < item.data.table.u_Param[1])  then
		Button_go:show()
		Button_get:hide()
		Image_get_over:hide()
	elseif (item.data.server.progress >= item.data.table.Progress and item.data.table.Type ~= 13 and item.data.table.Type ~= 27 ) or (item.data.table.Type == 13 and g_player.lv >= item.data.table.u_Param[1]) or (item.data.table.Type == 27 and g_player.fightpower>= item.data.table.u_Param[1]) then
		if item.data.server.status ~= 0 then
			Button_go:hide()
			Button_get:hide()
			Image_get_over:show()
		else
			Button_go:hide()
			Button_get:show()
			Image_get_over:hide()
		end
	end
	if Button_get.reddot then
		Button_get.reddot:removeFromParent()
		Button_get.reddot = nil
	end
	local image = nil
    image = g_createImage("res/icon/UIMain/push_tips.png")
    image:setPosition(Button_get:getContentSize().width - 10,Button_get:getContentSize().height - 10)

    Button_get.reddot = image
    Button_get.reddot:addTo(Button_get)
end

function UIMagic:go( sender )
	print("======",sender.Jump,g_manager:find("UIGuildTask"))
	if g_manager:find("UIGuildTask") then
		if sender:getName() == "Button_go_2" then
			g_jump_UIHook_check_cache()
			g_checkLearnTaskEnd(true)
		end	
	else	
		-- g_jump_UIHook_check_cache()
		-- dump(sender.Jump)
		-- local data = g_tab("TAB_Source",sender.Jump)
		-- if data.s_Belong == "Button_btn_func9" then
		-- 	for i,v in ipairs(g_manager:find("UIMainHome").btnFuncs) do
		-- 		if v:getName() == data.s_Belong  then
		-- 			g_seekWidgetByName(v,"Show"):show()
		-- 			g_manager:find("UIMainHome"):changeEffect95(v)
		-- 		else
		-- 			g_seekWidgetByName(v,"Show"):hide()	
		-- 		end
		-- 	end
		-- 	g_jump_UIHook_check_cache()
		-- 	self:close()
		-- else
		-- 	-- self:close()
		-- end
			g_openUIBySouceType(sender.Jump)	
		
		-- self:close()
		-- self:close()
	end
	
end

function UIMagic:taskReward( sender )
	local reader = mission_pb.MSG_MISSION_GET_REWARD_REQ()
	reader.configid = sender.configid
	reader.datatype = sender.datatype
	NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_GET_REWARD_REQ,reader)
end

function UIMagic:setName( ... )
	self.Button_recast:hide()
	local str1
	local str2
	local str3
	if self.isTask == 1 then
		str1 = self.magicData.s_Name
		str2 = ""
		str3 = ""
	else
		str1 = g_tab("TAB_Artifact",self.magicData.configid,"s_Name")
		str2 = ""
		if self.magicData.lv >= 1 then
			str2 = "+"..self.magicData.lv
		end
		str3 = ""
		if self.magicData.refinelv > 0 then
			str3 = "【"..g_getStrById(562).."+"..self.magicData.refinelv.."】"
		end
		if self.magicData.exp>0 or self.magicData.lv >1 then
			self.Button_recast:hide()
		end
	end
	print("=================",self.magicData.skinid)
	if self.magicData.skinid ~= 0 then
        local skinData = g_tab("TAB_ArtifactTrans",self.magicData.skinid)
        str1 = skinData.s_TransName
    end
	self.Text_magic_name:setString(str1..str2..str3)
end

function UIMagic:setRefineAtt()
	local data = self:getRefineAtt()
	self:stopAllActions()
	self.nodes.ListView_skill_bonus:removeAllChildren()
	-- dump(data)
	if #data == 0 then
		self.nodes.Image_skill_bonus_bg:hide()
		return
	end
	self.nodes.Image_skill_bonus_bg:show()
	g_createListViewItem(self,self.nodes.ListView_skill_bonus, 4, data, self.nodes.Panel_skill_bonus, handler(self, self.drawRefineAtt))
end

function UIMagic:drawRefineAtt( item )
	-- dump(item.data)
	local str = g_tab("TAB_Attribute",item.data[1])
	local Text_skill_name_att = g_seekWidgetByName(item,"Text_skill_name_att")
	local Text_skill_att_num = g_seekWidgetByName(item,"Text_skill_att_num")
	local Image_10 = g_seekWidgetByName(item,"Image_10")
	local att 
	if str.Percent == 2 then
		att = item.data[2]/100 .."%"
	else
		att = item.data[2]
	end

	g_loadTextureByCode(Image_10,"res/icon/UIAttribute/attribute_"..str.Icon..".png",self)
	Text_skill_name_att:setString(str.s_Describe)
	Text_skill_att_num:setString(att)
end

function UIMagic:setAttList()
	local data = self:getSkillMagicAtt()
	self.nodes.ListView_skill_add:removeAllChildren()
	for i,v in ipairs(data) do
		local item = self.nodes.Panel_skill_add:clone()
		local str = g_tab("TAB_Attribute",v.u_Attribute[1][1])
		local Text_skill_name_add = g_seekWidgetByName(item,"Text_skill_name_add")
		local att 
		if str.Percent == 2 then
			att = v.u_Attribute[1][2]/100 .."%"
		else
			att = v.u_Attribute[1][2]
		end

		Text_skill_name_add:setString(string.format( g_getStrById(582),v.Level)..":"..str.s_Describe.."+"..(att))
		if v.Level <= self.magicData.skilllv then
			Text_skill_name_add:setColor(cc.c3b(0,255,0))
		else
			Text_skill_name_add:setColor(cc.c3b(255,255,255))
		end
		self.nodes.ListView_skill_add:pushBackCustomItem(item)
	end	
end

function UIMagic:setSkillAtt( ... )
	self.nodes.Image_skill_add:setVisible(not self.nodes.Image_skill_add:isVisible())
end

function UIMagic:switchPage( sender )
	self.Text_max:hide()
	self.switchType = sender.switchType
	self:updateEquipBtns()
	local data = {}
	for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
		if v.Lv == ArtifactCache.artifact[1].lv then
			data = v
		end
	end
	if GAME_NAME == "xiyou" then
		self.nodes.Text_all_att_des_0:setString(string.format(g_getStrById(361),ArtifactCache.artifact[1].lv))
	end
	if sender.switchType == 1 then
		self.Panel_level_up:show()
		self.Panel_skill_lv:hide()
		self.Panel_refine:hide()
		-- print("===============",ArtifactCache.artifact[1].lv)
		-- dump(data)
		-- dump(self.magicData)
		local Button_use_lv_up = g_seekWidgetByName(self.Panel_level_up,"Button_use_lv_up",handler(self,self.LevelUp))
		local Text_magic_all_num = g_seekWidgetByName(self.Panel_level_up,"Text_magic_all_num"):setString(string.format("%s/%s",self.magicData.exp,data.Exp))
		local LoadingBar_magic_all_ob = g_seekWidgetByName(self.Panel_level_up,"LoadingBar_magic_all_ob")
		LoadingBar_magic_all_ob:setPercent(self.magicData.exp/data.Exp*100)
		if #data.u_Material == 0 then
			Button_use_lv_up:hide()
			self.Button_one_click_lvup:hide()
			g_seekWidgetByName(self.Panel_level_up,"Image_3"):hide()
			g_seekWidgetByName(self.Panel_level_up,"Image_3_0"):hide()
			g_seekWidgetByName(self.Panel_level_up,"Image_level_up_coin_1"):hide()
			g_seekWidgetByName(self.Panel_level_up,"Text_level_coin_num_1"):hide()
			g_seekWidgetByName(self.Panel_level_up,"Text_level_coin_num_2"):hide()
			g_seekWidgetByName(self.Panel_level_up,"Image_level_up_coin_2"):hide()
			LoadingBar_magic_all_ob:setPercent(100)
			Text_magic_all_num:setString(g_getStrById(1454))
			self.Text_max:show()
		else
			
			local Image_level_up_coin_1 = g_seekWidgetByName(self.Panel_level_up,"Image_level_up_coin_1")
			local Image_level_up_coin_2 = g_seekWidgetByName(self.Panel_level_up,"Image_level_up_coin_2")

			local Text_level_coin_num_1 = g_seekWidgetByName(self.Panel_level_up,"Text_level_coin_num_1"):setString(string.format("%s/%s",g_getBigNumString(ItemCache.getItemCount(data.u_Material[1])),g_getBigNumString(data.u_Material[2])))
			local Text_level_coin_num_2 = g_seekWidgetByName(self.Panel_level_up,"Text_level_coin_num_2"):setString(string.format("%s/%s",g_getBigNumString(ItemCache.getItemCount(data.u_Consume[1][1])),g_getBigNumString(data.u_Consume[1][2])))


			Button_use_lv_up.type = 1
			Button_use_lv_up.configid = self.magicData.configid
			Button_use_lv_up.data = data
		self.Button_one_click_lvup.type = 2
		self.Button_one_click_lvup.configid = self.magicData.configid
		self.Button_one_click_lvup.data = data

			g_showItemTips(Image_level_up_coin_1,{configid = data.u_Material[1]})
			g_showItemTips(Image_level_up_coin_2,{configid = data.u_Consume[1][1]})
			Button_use_lv_up:show()
			self.Button_one_click_lvup:show()
			g_loadTextureByCode(Image_level_up_coin_1,"res/icon/Item/item_"..g_tab("TAB_Item",data.u_Material[1],"Icon")..".png",self)
			g_loadTextureByCode(Image_level_up_coin_2,"res/icon/Item/item_"..g_tab("TAB_Item",data.u_Consume[1][1],"Icon")..".png",self)
			g_seekWidgetByName(self.Panel_level_up,"Image_3"):show()
			g_seekWidgetByName(self.Panel_level_up,"Image_3_0"):show()
			g_seekWidgetByName(self.Panel_level_up,"Image_level_up_coin_1"):show()
			g_seekWidgetByName(self.Panel_level_up,"Text_level_coin_num_1"):show()
			g_seekWidgetByName(self.Panel_level_up,"Text_level_coin_num_2"):show()
			g_seekWidgetByName(self.Panel_level_up,"Image_level_up_coin_2"):show()
			self.Text_max:hide()
			if ItemCache.getItemCount(data.u_Material[1]) < data.u_Material[2] then
				Text_level_coin_num_1:setColor(cc.c3b(255,0,0))
			else
				if GAME_NAME == "xiyou" then
					Text_level_coin_num_1:setColor(cc.c3b(26,149,74))
				else
					Text_level_coin_num_1:setColor(cc.c3b(255,255,255))
				end
			end
			if ItemCache.getItemCount(data.u_Consume[1][1]) < data.u_Consume[1][2] then
				Text_level_coin_num_2:setColor(cc.c3b(255,0,0))
			else
				if GAME_NAME == "xiyou" then
					Text_level_coin_num_2:setColor(cc.c3b(26,149,74))
				else
					Text_level_coin_num_2:setColor(cc.c3b(255,255,255))
				end
			end
		end

		self.ListView_magic_all_ob:removeAllChildren()
		for i,v in ipairs(data.u_Attribute) do
			local item = self.Panel_magic_ob_att:clone()
			local Image_magic_att_icon = g_seekWidgetByName(item,"Image_magic_att_icon")
			local Text_magic_att = g_seekWidgetByName(item,"Text_magic_att")
			local att = v[2]
			g_loadTextureByCode(Image_magic_att_icon,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
			for k,m in ipairs(self.magicData.attribute) do
				if m.id == v[1] then
					att = att + m.value
				end
			end
			Text_magic_att:setString(string.format("%s:%s",g_tab("TAB_Attribute",v[1],"s_Describe"),att))
			self.ListView_magic_all_ob:pushBackCustomItem(item)
		end
	elseif sender.switchType == 2 then
		self.Panel_level_up:hide()
		self.Panel_skill_lv:show()
		self.Panel_refine:hide()
		local magicSkillData =  self:getSkillMagicId()[self.magicData.skilllv]
		-- dump(magicSkillData)
		local Text_no_lv_up = g_seekWidgetByName(self.Panel_skill_lv,"Text_no_lv_up"):hide()
		local Text_skill_att_name = g_seekWidgetByName(self.Panel_skill_lv,"Text_skill_att_name")
		local Text_skill_coin_num_1 = g_seekWidgetByName(self.Panel_skill_lv,"Text_skill_coin_num_1")
		local Text_skill_coin_num_2 = g_seekWidgetByName(self.Panel_skill_lv,"Text_skill_coin_num_2")
		local Image_skill_icon = g_seekWidgetByName(self.Panel_skill_lv,"Image_skill_icon")
		local Text_skill_att_des = g_seekWidgetByName(self.Panel_skill_lv,'Text_skill_att_des')
		local Image_skill_coin_1 = g_seekWidgetByName(self.Panel_skill_lv,"Image_skill_coin_1")
		local Image_skill_coin_2 = g_seekWidgetByName(self.Panel_skill_lv,"Image_skill_coin_2")
		local Text_look_skill = g_seekWidgetByName(self.Panel_skill_lv,"Text_look_skill")
		self.nodes.Image_skill_add:setVisible(false)
		UIBase:addTouchEventListenerWithType(Text_look_skill,function()
			self:setSkillAtt()
		end)
		local Panel_lv_up_cost = g_seekWidgetByName(self.Panel_skill_lv,"Panel_lv_up_cost")
		-- local Text_notice = g_seekWidgetByName(self.Panel_skill_lv,"Text_notice"):hide()
		local Button_skill_lv_up = g_seekWidgetByName(self.Panel_skill_lv,"Button_skill_lv_up",handler(self,self.skillUp))
		Button_skill_lv_up.configid = self.magicData.configid
		Button_skill_lv_up.data = magicSkillData
		local skillData = LocalData.skillModel[g_tab("TAB_Artifact",self._type,"Skill")][self.magicData.skilllv]
		g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..skillData.Icon..".png",self)
		if #magicSkillData.u_Consume > 0 then
			Panel_lv_up_cost:show()
			Button_skill_lv_up:show()
			self.Text_max:hide()
			Text_no_lv_up:show()
			g_showItemTips(Image_skill_coin_1,{configid = magicSkillData.u_Material[1]})
			g_showItemTips(Image_skill_coin_2,{configid = magicSkillData.u_Consume[1][1]})
			if self.magicData.skilllv >= data.MaxSkillLv then
				g_gray(Button_skill_lv_up)
				Panel_lv_up_cost:hide()
				local nextLv = 0
				for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
					if v.MaxSkillLv == self.magicData.skilllv + 1 then
						nextLv = v.Lv
						break
					end
				end
				print("----------------------=============-----------------",nextLv)
				if self.skillText then
	   				self.skillText:removeFromParent()
	   				self.skillText = nil
	    		end
				Text_no_lv_up:show() 
				if GAME_NAME == "xiyou" then
					self.skillText = g_createRichLabelByCopy(Text_no_lv_up,string.format(g_getStrById(568),nextLv))
				else
	   				self.skillText = g_createRichLabelByCopy(Text_no_lv_up,string.format(g_getStrById(568),nextLv),OUTLINE_FLAG)
				end
			else
				if self.skillText then
	   				self.skillText:removeFromParent()
	   				self.skillText = nil
	    		end
				g_disGray(Button_skill_lv_up)
				Panel_lv_up_cost:show()
				Text_no_lv_up:hide()
			end

			Text_skill_coin_num_2:setString(string.format("%s/%s",g_getBigNumString(ItemCache.getItemCount(magicSkillData.u_Consume[1][1])),g_getBigNumString(magicSkillData.u_Consume[1][2])))
			Text_skill_coin_num_1:setString(string.format("%s/%s",g_getBigNumString(ItemCache.getItemCount(magicSkillData.u_Material[1])),g_getBigNumString(magicSkillData.u_Material[2])))
			if ItemCache.getItemCount(magicSkillData.u_Material[1]) < magicSkillData.u_Material[2] then
				Text_skill_coin_num_1:setColor(cc.c3b(255,0,0))
			else
				if GAME_NAME == "xiyou" then
					Text_skill_coin_num_1:setColor(cc.c3b(26,149,74))
				else
					Text_skill_coin_num_1:setColor(cc.c3b(255,255,255))
				end
			end

			if ItemCache.getItemCount(magicSkillData.u_Consume[1][1]) < magicSkillData.u_Consume[1][2] then
				Text_skill_coin_num_2:setColor(cc.c3b(255,0,0))
			else
				if GAME_NAME == "xiyou" then
					Text_skill_coin_num_2:setColor(cc.c3b(26,149,74))
				else
					Text_skill_coin_num_2:setColor(cc.c3b(255,255,255))
				end
			end

			g_loadTextureByCode(Image_skill_coin_1,"res/icon/Item/item_"..g_tab("TAB_Item",magicSkillData.u_Material[1],"Icon")..".png",self)
			g_loadTextureByCode(Image_skill_coin_2,"res/icon/Item/item_"..g_tab("TAB_Item",magicSkillData.u_Consume[1][1],"Icon")..".png",self)
		else
			if self.skillText then
   				self.skillText:removeFromParent()
   				self.skillText = nil
    		end
			Panel_lv_up_cost:hide()
			Button_skill_lv_up:hide()
			self.Text_max:show()
			Text_no_lv_up:hide()
		end
		local artInfo = {}
        artInfo.configid = self.magicData.configid
		artInfo.reopen_lv = ArtifactCache.reopen_lv
        artInfo.bless_lv = ArtifactCache.bless_lv
		artInfo.create_time = ArtifactCache.create_time
        local param = {
            artifactblessreopen = artInfo
        }
		UIBase:addTouchEventListenerWithType(Image_skill_icon,function()
			g_openDlgWithName("UITipsSkill",DlgManager._border,{skillData.GroupID,skillData.Level,nil,nil,nil,nil,nil,param})
		end)
		local str1 = skillData.s_Name
		local str2 = ""
		if self.magicData.lv >1 then
			str2 = "+"..self.magicData.skilllv
		end
		local str3 = ""
		if self.magicData.refinelv > 0 then
			str3 = "【"..g_getStrById(562).."+"..self.magicData.refinelv.."】"
		end
		-- prinr("-=-=-=-=-=",str1,str2,str3)
		if self.magicData.skinid ~= 0 then
	        local skinData = g_tab("TAB_ArtifactTrans",self.magicData.skinid)
	        str1 = skinData.s_TransName
	    end
	    local str4 = ""
		self.nodes.Image_seal:hide()
		-- self.nodes.Text_wish_des:hide()
		-- self.nodes.Text_seal_des:hide()
		local reLv = ArtifactCache.artReponLv(self.magicData.configid)
		if reLv >0 then
			self.nodes.Text_wish_des:show()
			self.nodes.Text_seal_des:show()
			self.nodes.Image_seal:show()
			-- str4 = "+"..reLv
			local skill = self.reopen[ArtifactCache.reopen_lv].u_AttGetSkillGroup[self.magicData.configid]
			skillData = LocalData.skillModel[skill][self.magicData.skilllv]
			self.nodes.Text_seal:setString(string.format(g_getStrById(14440),reLv))
			self.nodes.Text_wish_des:setString(ArtifactCache.getSkillDes(self.magicData.configid))
		else
			self.nodes.Text_wish_des:setString(g_getStrById(4723))
		end
		g_setLabelScale(self.nodes.Text_wish_des)
		if ArtifactCache.bless_lv > 0 and g_player.lv >= g_tab("TAB_GlobleValue",10467,"Value") then
			self.nodes.Text_seal_des:show()
			self.nodes.Text_seal_des:setString(string.format(g_getStrById(14439),(self.blessing[ArtifactCache.bless_lv].AttGet/100).."%"))
		end
		if ArtifactCache.bless_lv == 1 then
			self.nodes.Text_seal_des:setString(g_getStrById(4724))
		end
		g_setLabelScale(self.nodes.Text_seal_des)
		Text_skill_att_name:setString(str1)
		Text_skill_att_des:setString(skillData.s_Describe)
	elseif sender.switchType == 3 then
		-- dump(self.magicData)
		self.Panel_level_up:hide()
		self.Panel_skill_lv:hide()
		self.Panel_refine:show()
		local refineData = self:getMagicRefineData(self.magicData.refinelv)
		local refineNextData = self:getMagicRefineData(self.magicData.refinelv + 1)
		-- dump(refineNextData)
		local Image_arrow = g_seekWidgetByName(self.Panel_refine,"Image_arrow")
		local Panel_refine_next = g_seekWidgetByName(self.Panel_refine,"Panel_refine_next")
		local Text_refine_lv = g_seekWidgetByName(self.Panel_refine,"Text_refine_lv")
		local Text_skill_hurt_att = g_seekWidgetByName(self.Panel_refine,"Text_skill_hurt_att")

		-- local Text_skill_hurt_att_num = g_seekWidgetByName(self.Panel_refine,"Text_skill_hurt_att_num")
		-- local Text_hurt_total = g_seekWidgetByName(self.Panel_refine,"Text_hurt_total")
		-- local Text_hurt_total_num = g_seekWidgetByName(self.Panel_refine,"Text_hurt_total_num")


		local Text_refine_lv_next = g_seekWidgetByName(self.Panel_refine,"Text_refine_lv_next")
		local Text_skill_hurt_att_next = g_seekWidgetByName(self.Panel_refine,"Text_skill_hurt_att_next")
		local Panel_refine_now = g_seekWidgetByName(self.Panel_refine,"Panel_refine_now")
		local previousData 
		if not refineNextData then
			local d = self:getMagicRefineData(self.magicData.refinelv)
			previousData = self:getPreviousData(self.magicData.refinelv + 1,d.u_Attribute[1])
			
			local str = g_tab("TAB_Attribute",d.u_Attribute[1])
			local att_1
			local att_2
			if str.Percent == 2 then
				att_1 = (d.u_Attribute[2] + previousData.u_Attribute[2])/100 .."%"
				att_2 = previousData.u_Attribute[2]/100 .."%"
			else
				att_1 = (d.u_Attribute[2] + previousData.u_Attribute[2])
				att_2 = previousData.u_Attribute[2]
			end
			Text_skill_hurt_att_next:setString(str.s_Describe .. "+" .. att_1)
			Text_skill_hurt_att:setString(str.s_Describe .. "+" .. att_2)	
		else
			local d = self:getMagicRefineData(self.magicData.refinelv + 1)
			previousData = self:getPreviousData(self.magicData.refinelv + 1,d.u_Attribute[1])
			local str = g_tab("TAB_Attribute",refineNextData.u_Attribute[1])
			local att_1
			local att_2
			if str.Percent == 2 then
				att_1 = (refineNextData.u_Attribute[2] + previousData.u_Attribute[2])/100 .."%"
				att_2 = previousData.u_Attribute[2]/100 .."%"
			else
				att_1 = (refineNextData.u_Attribute[2] + previousData.u_Attribute[2])
				att_2 = previousData.u_Attribute[2]
			end
			Text_skill_hurt_att_next:setString(str.s_Describe .. "+" .. att_1)
			Text_skill_hurt_att:setString(str.s_Describe .. "+" .. att_2)	
		end
		-- if self.magicData.refinelv == 0 then
		-- 	refineData = {
		-- 		ArtifactID = self.magicData.configid,
		-- 		Atk = 0,
		-- 		lv = 0,
		-- 		id = refineData.id,
		-- 		u_Consume = {
		-- 			{8001,100

		-- 			}
		-- 		},
		-- 		u_Material = {1001,10}
		-- 	}
		-- 	refineNextData = self:getMagicRefineData()[self.magicData.refinelv + 1]
		-- end

	

		


		-- local Text_skill_hurt_att_num_next = g_seekWidgetByName(self.Panel_refine,"Text_skill_hurt_att_num_next")
		-- local Text_hurt_total_next = g_seekWidgetByName(self.Panel_refine,"Text_hurt_total_next")
		-- local Text_hurt_total_num_next = g_seekWidgetByName(self.Panel_refine,"Text_hurt_total_num_next")

		local Panel_refine_cost = g_seekWidgetByName(self.Panel_refine,"Panel_refine_cost")
		local Image_refine_coin_1 = g_seekWidgetByName(self.Panel_refine,"Image_refine_coin_1")
		local Text_refine_coin_num_1 = g_seekWidgetByName(self.Panel_refine,"Text_refine_coin_num_1")
		local Image_refine_coin_2 = g_seekWidgetByName(self.Panel_refine,"Image_refine_coin_2")
		local Text_refine_coin_num_2 = g_seekWidgetByName(self.Panel_refine,"Text_refine_coin_num_2")


		local Text_notice = g_seekWidgetByName(self.Panel_refine,"Text_notice")
		local Button_refine_lv_up = g_seekWidgetByName(self.Panel_refine,"Button_refine_lv_up",handler(self,self.refineUp))

		if  refineNextData and #refineData.u_Material > 0 then
			g_showItemTips(Image_refine_coin_1,{configid = refineData.u_Material[1]})
			g_showItemTips(Image_refine_coin_2,{configid = refineData.u_Consume[1][1]})
			Panel_refine_cost:show()
			Button_refine_lv_up:show()
			self.Text_max:hide()
			Panel_refine_now:show()
			Image_arrow:show()
			Panel_refine_next:show()

			if self.nextPosition then
				Panel_refine_next:setPositionX(self.nextPosition)
			end

			Text_refine_coin_num_2:setString(string.format("%s/%s",g_getBigNumString(ItemCache.getItemCount(refineData.u_Consume[1][1])),g_getBigNumString(refineData.u_Consume[1][2])))
			Text_refine_coin_num_1:setString(string.format("%s/%s",g_getBigNumString(ItemCache.getItemCount(refineData.u_Material[1])),g_getBigNumString(refineData.u_Material[2])))
			if ItemCache.getItemCount(refineData.u_Material[1]) < refineData.u_Material[2] then
				Text_refine_coin_num_1:setColor(cc.c3b(255,0,0))
			else
				if GAME_NAME == "xiyou" then
					Text_refine_coin_num_1:setColor(cc.c3b(26,149,74))
				else
					Text_refine_coin_num_1:setColor(cc.c3b(255,255,255))
				end
			end

			if ItemCache.getItemCount(refineData.u_Consume[1][1]) < refineData.u_Consume[1][2] then
				Text_refine_coin_num_2:setColor(cc.c3b(255,0,0))
			else
				if GAME_NAME == "xiyou" then
					Text_refine_coin_num_2:setColor(cc.c3b(26,149,74))
				else
					Text_refine_coin_num_2:setColor(cc.c3b(255,255,255))
				end
			end 

			g_loadTextureByCode(Image_refine_coin_1,"res/icon/Item/item_"..g_tab("TAB_Item",refineData.u_Material[1],"Icon")..".png",self)
			g_loadTextureByCode(Image_refine_coin_2,"res/icon/Item/item_"..g_tab("TAB_Item",refineData.u_Consume[1][1],"Icon")..".png",self)
			Button_refine_lv_up.configid = self.magicData.configid
			Button_refine_lv_up.data = refineData
			Text_refine_lv:setString(g_getStrById(569)..self.magicData.refinelv)
			Text_refine_lv_next:setString(g_getStrById(569)..self.magicData.refinelv+1)
			-- Text_skill_hurt_att_num:setString(refineData.Atk)
			-- Text_skill_hurt_att_num_next:setString(refineNextData.Atk)
			-- Text_hurt_total_num:setString(self:refineAttAdd(self._type,self.magicData.refinelv))
			-- Text_hurt_total_num_next:setString(self:refineAttAdd(self._type,self.magicData.refinelv+1))

			if self.magicData.refinelv >= data.MaxRefineLv then
				g_gray(Button_refine_lv_up)
				Panel_refine_cost:hide()
				local nextLv = 0
				for i,v in pairs(g_tabSrc("TAB_ArtifactUpgrade")) do
					if v.MaxRefineLv > self.magicData.refinelv then
						nextLv = v.Lv
						break
					end
				end
				print("----------------------=============-----------------refinelv",nextLv,self.magicData.refinelv,self.magicData.configid)
				if self.refineText then
	   				self.refineText:removeFromParent()
	   				self.refineText = nil
	    		end
				Text_notice:show() 
				if GAME_NAME == "xiyou" then
	   				self.refineText = g_createRichLabelByCopy(Text_notice,string.format(g_getStrById(1664),nextLv))
	   			else
	   				self.refineText = g_createRichLabelByCopy(Text_notice,string.format(g_getStrById(1664),nextLv),OUTLINE_FLAG)
				end
	    		self.refineText:show()
			else
				if self.refineText then
	   				self.refineText:hide()
	    		end
				g_disGray(Button_refine_lv_up)
				Panel_refine_cost:show()
				Text_notice:hide()
			end
		else
			if self.refineText then
				self.refineText:hide()
			end
			Panel_refine_now:hide()
			Image_arrow:hide()
			Panel_refine_next:show()
			self.nextPosition = Panel_refine_next:getPositionX()
			Panel_refine_next:setPositionX(Image_arrow:getPositionX())
			Panel_refine_cost:hide()
			Button_refine_lv_up:hide()
			Text_notice:hide()
			self.Text_max:show()

			Text_refine_lv_next:setString(g_getStrById(569)..self.magicData.refinelv)
			-- Text_skill_hurt_att_num_next:setString(refineData.Atk)
			-- Text_hurt_total_num_next:setString(self:refineAttAdd(self._type,self.magicData.refinelv))
		end

	end
end

function UIMagic:refineAttAdd(lv)
	local att = 0
	for i,v in ipairs(g_tabSrc("TAB_ArtifactRefine")) do
		if v.Lv <= lv then
			att = att + v.Atk
		end
	end
	return att
end

function UIMagic:updateEquipBtns()
	for i,v in ipairs(self.typeBtns) do
		if i == self.switchType then
            v:setBright(false)
            self.btnsText[i]:setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            self.btnsText[i]:setColor(cc.c3b(242,226,176 ))
		end
	end
end

function UIMagic:refineUp(sender)
	if ItemCache.getItemCount(sender.data.u_Material[1]) < sender.data.u_Material[2] then
		print("进阶石不足")
		self.onekey = false
		g_showItemNotEnough(sender.data.u_Material[1])
		return
	end
	if ItemCache.getItemCount(sender.data.u_Consume[1][1]) < sender.data.u_Consume[1][2] then
		print("金币不足")
		g_showItemNotEnough(sender.data.u_Consume[1][1])
		self.onekey = false
		return
	end
	local reader = artifact_pb.MSG_ARTIFACT_REFINE_REQ() 
	reader.configid = sender.configid
	g_need_sync_heroinfo = true
	NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_REFINE_REQ,reader)

end

function UIMagic:LevelUp( sender )
	
	if #sender.data.u_Material > 0 then
		if ItemCache.getItemCount(sender.data.u_Material[1]) < sender.data.u_Material[2] then
			print("进阶石不足")
			self.onekey = false
			self.Button_one_click_lvup:show()
			self.Button_stop:hide()
			g_showItemNotEnough(sender.data.u_Material[1])
			return
		end
		if ItemCache.getItemCount(sender.data.u_Consume[1][1]) < sender.data.u_Consume[1][2] then
			print("金币不足")
			g_showItemNotEnough(sender.data.u_Consume[1][1])
			self.onekey = false
			self.Button_one_click_lvup:show()
			self.Button_stop:hide()
			return
		end
	end
	


	-- local func = function( ... )
		if sender.type == 1 then
			-- if self.onekey then
			-- 	self.onekey = false
			-- 	self.Button_stop:hide()
			-- 	self.Button_one_click_lvup:show()
			-- end
		else
			-- if sender.type == 2 then
			-- 	self.onekey = true
			-- else
			-- end
			-- if self.onekey then
			-- 	self.Button_stop:show()
			-- 	self.Button_one_click_lvup:hide()
			-- else
			-- 	self.Button_one_click_lvup:show()
			-- 	self.Button_stop:hide()
			-- end
		end	
		self.clonedata = table.clone(self.magicData)
		if sender == self.Button_one_click_lvup then
			local reader = artifact_pb.MSG_ARTIFACT_UP_LV_REQ() 
			reader.configid = sender.configid
			NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_AUTO_UP_LV_REQ,reader)
		else
			local reader = artifact_pb.MSG_ARTIFACT_UP_LV_REQ() 
			reader.configid = sender.configid
			g_need_sync_heroinfo = true
			NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_UP_LV_REQ,reader)
		end	
		
	-- end
	local eff2 = GameEffect.createEffect(self,4,51,nil,nil,true)

	eff2:addTo(self.Panel_effect_up,3)	
	
	eff2:setPosition(self.Panel_effect_up:getContentSize().width/2,self.Panel_effect_up:getContentSize().height/2)
	eff2:setAnimation(0,"animation",false)
	
end

function UIMagic:setOneKeyStop()
	self.onekey = false
	self.Button_one_click_lvup:show()
	self.Button_stop:hide()
end

function UIMagic:skillUp( sender )
	if ItemCache.getItemCount(sender.data.u_Material[1]) < sender.data.u_Material[2] then
		print("进阶石不足")
		g_showItemNotEnough(sender.data.u_Material[1])
		return
	end
	if ItemCache.getItemCount(sender.data.u_Consume[1][1]) < sender.data.u_Consume[1][2] then
		print("金币不足")
		g_showItemNotEnough(sender.data.u_Consume[1][1])
		return
	end
	local reader = artifact_pb.MSG_ARTIFACT_SKILL_LV_REQ()
	reader.configid = sender.configid
	NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_SKILL_LV_REQ,reader)
end

function UIMagic:attribute(  )
	g_openDlgWithName("UITipsMagic",nil,{magicType = self._type, maxview = true})
end

function UIMagic:showMagicInfo(sender)
	g_openDlgWithName("UITipsMagic",nil,{magicType = sender.id, maxview = true})
end

function UIMagic:rule(  )
	
end

function UIMagic:left(  )
	self.Button_stop:hide()
	self.Button_one_click_lvup:show()
	local left = self._type - 1
	if left <=0 then
		if #ArtifactCache.artifact < 5 then
			left = ArtifactCache.artifact[1].configid + 1
		else
			left = ArtifactCache.artifact[1].configid
		end
	end
	print("_+_+left",left)
	for i,v in ipairs(g_tabSrc("TAB_Artifact")) do
        if left == i then
        	if #ArtifactCache.artifact > 0 then
	        	if left <= ArtifactCache.artifact[1].configid + 1 then
	            	self._type = left
	            else
	            	g_showTipsById(1525)
	            	return
	            end
	        else
            	g_showTipsById(1525)
            	return
            end
        end
    end

	self:drawUI(self._type)
	self:showReddot()
	if GAME_NAME == "xiyou" then
		self.PageView_magic_pet:scrollToPage(self.PageView_magic_pet:getCurrentPageIndex() -1)
	end
end

function UIMagic:right(  )
	self.Button_stop:hide()
	self.Button_one_click_lvup:show()
	local right = self._type + 1
	if #ArtifactCache.artifact < 5 then
		if right > ArtifactCache.artifact[1].configid + 1 then
			right = ArtifactCache.artifact[#ArtifactCache.artifact].configid
		end
	else
		if right >= ArtifactCache.artifact[1].configid + 1 then
			right = ArtifactCache.artifact[#ArtifactCache.artifact].configid
		end
	end
	print("_+_+right",right)
	for i,v in ipairs(g_tabSrc("TAB_Artifact")) do
        if right == i then
        	if #ArtifactCache.artifact > 0 then
	        	if right <= ArtifactCache.artifact[1].configid + 1 then
	            	self._type = right
	            else
            		g_showTipsById(1525)
            		return
	            end
            else
            	g_showTipsById(1525)
            	return
            end
        end
    end

	self:drawUI(self._type)

	if GAME_NAME == "xiyou" then
		self.PageView_magic_pet:scrollToPage(self.PageView_magic_pet:getCurrentPageIndex() + 1)
	end
end

function UIMagic:allMagic( ... )
	if GAME_NAME == "xiyou" then
	else
		g_openDlgWithName("UIMagicShow",DlgManager._ui)
	end
end

function UIMagic:openRecast()
	g_openDlgWithName("UISureAgain"):setData(g_getStrById(572),handler(self,self.magicRecast),nil,1,5)
end

function UIMagic:magicRecast()
	local reader = artifact_pb.MSG_ARTIFACT_RECAST_REQ()
	reader.configid = self.magicData.configid
	NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_RECAST_REQ,reader)
end

function UIMagic:openMagically( ... )
	if g_player.lv >= g_tab('TAB_Source', 84, 'NeedPlayerLv') then
		g_openDlgWithName("UIMagicMagically",DlgManager._ui,{self._type,self.magicData.skinid})
	else
		g_openTips(string.format(g_getStrById(7), g_tab('TAB_Source', 84, 'NeedPlayerLv')))
	end
end

function UIMagic:openSeal( ... )
	-- g_openTips(g_getStrById(576))
	-- dump(self.magicData)
	if self.magicData.lv >= 3 then
		g_openDlgWithName("UIMagicSeal",nil,self.magicData)
	else
		g_showTipsById(1900)
	end
end

function UIMagic:getSkillMagicAtt()
	local skillAtt = {}
	for i,v in ipairs(g_tabSrc("TAB_ArtifactSkillUp")) do
		if v.GroupID == g_tab("TAB_Artifact",self._type,"Skill") then
			if #v.u_Attribute[1] ~= 0 then
				table.insert( skillAtt, v )
			end
		end
	end

	return skillAtt
end

function UIMagic:getRefineAtt( ... )
	local refineAtt = {}
	for i,v in ipairs(g_tabSrc("TAB_ArtifactRefine")) do
		if v.Lv <= self.magicData.refinelv and #v.u_Attribute > 0 then
			local add = true
			for a,b in ipairs(refineAtt) do
				if b[1] == v.u_Attribute[1] then
					add = false
					b[2] = b[2] + v.u_Attribute[2]
				end
			end
			if add then
				local att = {}
				att[1] = v.u_Attribute[1]
				att[2] = v.u_Attribute[2]
				table.insert(refineAtt,att)
			end
		end
	end
	return refineAtt
end

function UIMagic:getSkillMagicId()
	local skillAtt = {}
	for i,v in ipairs(g_tabSrc("TAB_ArtifactSkillUp")) do
		if v.GroupID == g_tab("TAB_Artifact",self._type,"Skill") then
			table.insert( skillAtt,v )
		end
	end

	return skillAtt
end
function UIMagic:getMagicRefineData(lv)
	-- local skillAtt = {}
	for i,v in ipairs(g_tabSrc("TAB_ArtifactRefine")) do
		if v.Lv == lv then
			-- table.insert( skillAtt,v )
			return v
		end
	end
end

function UIMagic:getPreviousData( lv,attId )
	local data = {}
	data.u_Attribute = {}
	data.u_Attribute[1] = attId
	data.u_Attribute[2] = 0
	for i,v in ipairs(g_tabSrc("TAB_ArtifactRefine")) do
		if v.Lv < lv and v.u_Attribute[1] == attId then
			data.u_Attribute[2] = data.u_Attribute[2] + v.u_Attribute[2]
		end
	end
	return data
end

function UIMagic:getMagicData( data )
	self:setName()
	for i,v in ipairs(data) do
		if v.configid == self.magicData.configid then
			return v
		end
	end
end

function UIMagic:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ARTIFACT_UP_LV_RESP or msgid == msg_pb.MSGID_ARTIFACT_AUTO_UP_LV_RESP then
		if reader.returncode == 0 then

			self.magicData = self:getMagicData(ArtifactCache.updateArtifact(reader, nil, self.clonedata))
			HeroCache.updateInfos(reader.hero)
			-- printLog(reader.artifact[1])
			-- dump(ArtifactCache.artifact)
			if self.onekey then
				self:delayFunc(function()
					if not self.onekey then
						return 
					end
					local magicData = {}
					for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
						if v.Lv == ArtifactCache.artifact[1].lv then
							magicData = v
						end
					end
					self:LevelUp({type = 3,data = magicData, configid = self.magicData.configid})
				end,0.2)
			end

			-- if self.onekey then
			-- 	self:delayFunc(function()
			-- 		if not self.onekey then
			-- 			return 
			-- 		end
			-- 		self:LevelUp({type = 2,data = LocalData.getArtifactData(self.magicData.configid,self.magicData.lv), configid = self.magicData.configid})
			-- 	end,0.5)
			-- end
			self:setName()
			self:switchPage({switchType = 1})
			self:setAttList()
			local att = {}
			for i,v in ipairs(reader.att) do
				local a = {v.id,v.value}
				table.insert( att,a )
			end
			local des = string.format(g_getStrById(1657),g_tab("TAB_Attribute",reader.att[1].id,"s_Describe"),reader.att[1].value,g_tab("TAB_Attribute",reader.att[2].id,"s_Describe"),reader.att[2].value)
			-- g_showListTips(des,2)
			g_closeDlgWithName("UIFightUpNum")
			g_openDlgWithName("UIFightUpNum",DlgManager._tips,{att = att})
			self:refMagicUpperDot()
		else
			self.onekey = false	
		end
	elseif msgid == msg_pb.MSGID_ARTIFACT_SKILL_LV_RESP then
		if reader.returncode == 0 then
			self.magicData = self:getMagicData(ArtifactCache.updateArtifact(reader, nil, self.magicData))
			HeroCache.updateInfos(reader.hero)
			g_showTipsById(1659)
			self:setName()
			self:switchPage({switchType = 2})
			self:refMagicUpperDot()
		end
	elseif msgid == msg_pb.MSGID_ARTIFACT_SEAL_RESP then
		if reader.returncode == 0 then
			for i,v in ipairs(ArtifactCache.updateArtifact(reader)) do
                if v.configid == self.magicData.configid then
                    self.magicData = v 
                end
            end
            self:refMagicUpperDot()
		end
	elseif msgid == msg_pb.MSGID_ARTIFACT_REFINE_RESP then
		if reader.returncode == 0 then
			self.magicData = self:getMagicData(ArtifactCache.updateArtifact(reader))
			HeroCache.updateInfos(reader.hero)

			-- local eff2 = GameEffect.createEffect(self,4,90,nil,nil,true)
			-- eff2:addTo(self.Panel_effect_up,3)	
			-- eff2:setPosition(self.Panel_effect_up:getContentSize().width/2,self.Panel_effect_up:getContentSize().height/2)
			-- eff2.effect:setAnimation(0,"animation_1",false)

			-- g_openTips(string.format(g_getStrById(1658),self:getMagicRefineData(self.magicData.refinelv).Atk - self:getMagicRefineData(self.magicData.refinelv-1).Atk))
			local refineNextData = self:getMagicRefineData(self.magicData.refinelv )
			local previousData = self:getPreviousData(self.magicData.refinelv ,refineNextData.u_Attribute[1])
			local str = g_tab("TAB_Attribute",refineNextData.u_Attribute[1])
			local att_1
			local att_2
			if str.Percent == 2 then
				att_1 = (refineNextData.u_Attribute[2] + previousData.u_Attribute[2])/100 .."%"
				att_2 = refineNextData.u_Attribute[2]/100 .."%"
			else
				att_1 = (refineNextData.u_Attribute[2] + previousData.u_Attribute[2])
				att_2 = refineNextData.u_Attribute[2]
			end
			local att = {}
			local a = {refineNextData.u_Attribute[1],refineNextData.u_Attribute[2]}
			table.insert( att,a )
			
			-- print("==================",self.magicData.refinelv,att_2)
			if refineNextData.u_Attribute[2] > 0 then
				local des = string.format(g_getStrById(1658),str.s_Describe,att_2)

				-- g_showListTips(des,2)
				g_closeDlgWithName("UIFightUpNum")
				g_openDlgWithName("UIFightUpNum",DlgManager._tips,{att = att})
			end
			self:switchPage({switchType = 3})
			self:setRefineAtt()
			-- self:showReddot()
			self:refMagicUpperDot()
		end
	elseif msgid == msg_pb.MSGID_ARTIFACT_RECAST_RESP then
		if reader.returncode == 0 then
			self.magicData = self:getMagicData(ArtifactCache.updateArtifact(reader.artifact,1))
			self:drawUI(self._type)
			g_award(reader)
		end
	elseif msgid == msg_pb.MSGID_MISSION_GET_REWARD_RESP then
		if reader.returncode == 0 then
			if reader.datatype == 4 then
				NetWorkManager.sendMsg(msg_pb.MSGID_ARTIFACT_LIST_REQ) 
				g_award(reader)
				self.next = true
			end
		end
	elseif msgid == msg_pb.MSGID_ARTIFACT_LIST_RESP then
		if reader.returncode == 0 then
			if self.next then
				if GAME_NAME == "xiyou" then
					self:drawUpView()
				end
				self:nextType(true)
			end
			self:drawUI(self._type)
		end
	elseif msgid == msg_pb.MSGID_CHAPTER_FAST_RESP or msgid == msg_pb.MSGID_SHOP_BUY_GOODS_RESP or msgid == msg_pb.MSGID_CHAPTER_CHALLENGE_RESP
	    or msgid == msg_pb.MSGID_TOWER_CHALLENGE_RESP or msgid == msg_pb.MSGID_HERO_CONTINUITY_CATCH_RESP or msgid == msg_pb.MSGID_HERO_SENIOR_CATCH_RESP or msgid == msg_pb.MSGID_HERO_UP_LV_RESP
	    or msgid == msg_pb.MSGID_ADVENTURE_START_RESP then
		if reader.returncode == 0 then
			-- print("-=-=-=-=-=-=-刷新")
			self:setOneKeyStop()
			self:drawUI(self._type)
		end
	elseif msgid == msg_pb.MSGID_ARTIFACT_REOPEN_UP_RESP then 
			if reader.returncode == 0 then
				self:drawUI(self._type)
	end
	elseif msgid == msg_pb.MSGID_ARTIFACT_BLESSING_UP_RESP then 
		if reader.returncode == 0 then
			self:drawUI(self._type)
		end
	end
end

return UIMagic