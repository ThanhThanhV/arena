local UIActivityTitleFighting = class('UIActivityTitleFighting', UIBase)

function UIActivityTitleFighting:onInit()
	self.csbPath = 'res/ccs/UIActivityTitleFighting.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_rank_look, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_bosshurt_rank, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_boss, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_reward, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_challenge, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_reward_box, handler(self, self.touchHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self.heroshow = {self.nodes.Panel_fighthero_1, self.nodes.Panel_fighthero_2, self.nodes.Panel_fighthero_3}
	self.reader = ActivityCache.trialData
	self:drawUI()
end

function UIActivityTitleFighting:drawUI()
	for i,fighthero in ipairs(self.heroshow) do
		local level = {}
		for j,tria in ipairs(g_tabSrc('TAB_Trial')) do
			if tria.GroupId == self.reader.bosslist[i].groupid and self.reader.bosslist[i].worldlv >= tria.u_WorldLevelAverage[1] and self.reader.bosslist[i].worldlv <= tria.u_WorldLevelAverage[2] then
				level = tria
				break
			end
		end
		local Panel_hero = g_seekWidgetByName(fighthero, 'Panel_hero')
		Panel_hero:addChild(G_ItemAll:icon({
			configid = level.u_MonsterId[1][1], 
			netData = {
				star = g_tab('TAB_Monster', level.u_MonsterId[1][1], 'InitialStar')
			}, 
			tabdata = {
				_type = 2, 
				localData = g_tab('TAB_Monster', level.u_MonsterId[1][1])
			}
		}))
		local Image_select = g_seekWidgetByName(fighthero, 'Image_select')
		Image_select:hide()
		local Text_des_1 = g_seekWidgetByName(fighthero, 'Text_des_1')
		Text_des_1:setString(g_tab("TAB_Monster", level.u_MonsterId[1][1], 's_Name'))
		local Image_kill = g_seekWidgetByName(fighthero, 'Image_kill')
		Image_kill:hide()
		fighthero.level = level
		self:addTouchEventListenerWithType(fighthero, handler(self, self.selectHero))
	end
	self.nodes.ListView_item:removeAllChildren()
	self.nodes.Text_no_reward:show()
	table.sort(self.reader.rankreward, function(a, b)
		if a.rankmax ~= b.rankmax then
			return a.rankmax < b.rankmax
		end
	end)
	if self.reader.myrank.rank > 0 then
		for i,v in ipairs(self.reader.rankreward) do
			local rank = v
			if self.reader.myrank.rank <= rank.rankmax then
				local Panel_item = self.nodes.Panel_item:clone()
				g_showItemTips(Panel_item, {configid = rank.award[1].configid, netData = {count = rank.award[1].count}})
				Panel_item:addChild(G_ItemAll:icon({configid = rank.award[1].configid, netData = {count = rank.award[1].count}}))
				self.nodes.ListView_item:pushBackCustomItem(Panel_item)
				self.nodes.Text_no_reward:hide()
				break
			end
		end
	end
	local showbossid = 3
	for j,tria in ipairs(g_tabSrc('TAB_Trial')) do
		if tria.GroupId == self.reader.bosslist[showbossid].groupid and self.reader.bosslist[showbossid].worldlv >= tria.u_WorldLevelAverage[1] and self.reader.bosslist[showbossid].worldlv <= tria.u_WorldLevelAverage[2] then
			g_loadTextureByCode(self.nodes.Image_9, 'res/icon/UIActivity/activity_fight_'..g_tab('TAB_Monster', tria.u_MonsterId[1][1], 'PictureID')..'.png',self)
			break
		end
	end
	self.nodes.Text_des_num_1:setString(self.reader.myrank.value)
	if self.reader.myrank.rank == 0 then
		self.nodes.Text_des_num_2:setString(g_getStrById(624))
	else
		self.nodes.Text_des_num_2:setString(self.reader.myrank.rank..'%')
	end
	self.nodes.Text_hurt_num:setString(self.reader.myrank.value)
	self.nodes.Text_last_num:setString(self.reader.count - self.reader.remaincount)
	self:drawBoxStage()
	self:drawBox()
	if self._args.argback then
		for i,v in ipairs(self.reader.bosslist) do
			if v.groupid == self._args.argback.groupid then
				self:selectHero(self.heroshow[i])
				break
			end
		end
	else
		self:selectHero(self.heroshow[1])
	end
    self:remReddot(self.nodes.Button_challenge)
    if self.reader.count - self.reader.remaincount > 0 and g_server_time < self.reader.sinfo.endimte - 3600 then
        self:addReddot(self.__cname, self.nodes.Button_challenge, -2, -2,function ()
            local isShow = false
            local reddotalive = GameUserDefault.getString('UIActivityTitleFighting' .. '_' .. 'Button_challenge' .. '' .. '_' .. g_player.id) -- 每次上线，点进界面一次后消失
            local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
            if enters then
                isShow = true
            end
            return isShow
        end, 3)
    end
	-- if self.reader.count - self.reader.remaincount > 0 and g_server_time < self.reader.sinfo.endimte - 3600 then
	-- 	self:addReddot(self.__cname, self.nodes.Button_challenge, -2, -2, nil, 3, nil, nil, 'noinsert')
	-- end
end

function UIActivityTitleFighting:drawBoxStage()
	self.nodes.Text_reward_num:setString(string.format(g_getStrById(1108), self.reader.totalcount, self.reader.boxlist[#self.reader.boxlist].score))
	for i,v in ipairs(self.reader.boxlist) do
		if not g_isFinishByIndex(ActivityCache.trialData.boxmark, v.pos) or v.score > self.reader.totalcount then
			self.nodes.Text_reward_num:setString(string.format(g_getStrById(1108), self.reader.totalcount, v.score))
			break
		end
	end
end

function UIActivityTitleFighting:drawBox()
	self.nodes.Button_reward_box:show()
	self.nodes.Panel_box_effect:removeAllChildren()
	for i,v in ipairs(self.reader.boxlist) do
		if not g_isFinishByIndex(ActivityCache.trialData.boxmark, v.pos) and self.reader.totalcount >= v.score then
			local GameEffect = GameEffect.createEffect(self,4, 94, nil, nil, false, true)
			GameEffect:setPosition(cc.p(self.nodes.Panel_box_effect:getContentSize().width / 2, self.nodes.Panel_box_effect:getContentSize().height / 2))
			GameEffect:setAnimation(0,"box_3",true)
			GameEffect:addTo(self.nodes.Panel_box_effect)
			self.nodes.Button_reward_box:hide()
			self.nodes.Panel_box_effect.pos = v.pos
			self:addTouchEventListenerWithType(self.nodes.Panel_box_effect, handler(self, self.touchHandler))
			break
		end
	end
end

function UIActivityTitleFighting:update()
	if g_server_time >= self.reader.sinfo.endimte then
		self.nodes.Text_times_num:setString(g_getStrById(1841))
	else
		self.nodes.Text_times_num:setString(g_getTimeLoadString(self.reader.sinfo.endimte, 1, true))
	end
end

function UIActivityTitleFighting:selectHero(sender)
	local index = 1
	for i,fighthero in ipairs(self.heroshow) do
		local Image_select = g_seekWidgetByName(fighthero, 'Image_select')
		if sender == fighthero then
			index = i
			Image_select:show()
			self.selectindex = index
			self.level = fighthero.level
		else
			Image_select:hide()
		end
	end
	local groupid = self.level.GroupId
	local difficulty = 0
	for i,v in ipairs(self.reader.bosslist) do
		if v.groupid == self.level.GroupId then
			difficulty = v.difficulty
			break
		end
	end
	local bossdone = true
	for i,v in ipairs(g_tabSrc('TAB_Trial')) do
		if v.GroupId == groupid and v.Difficulty == difficulty + 1 then
			bossdone = false
			break
		end
	end
	local SkinId = g_tab('TAB_Monster', self.level.u_MonsterId[1][1], 'SkinId')
	if SkinId > 0 then
		g_loadTextureByCode(self.nodes.Image_hero_show,"res/icon/HeroDraw/herodraw_"..g_tab('TAB_Monster', self.level.u_MonsterId[1][1], 'PictureID')..g_tab('TAB_Skin', SkinId, 's_ModelId')..'.png',self)
	else
		g_loadTextureByCode(self.nodes.Image_hero_show,"res/icon/HeroDraw/herodraw_"..g_tab("TAB_Monster", self.level.u_MonsterId[1][1], 'PictureID')..".png",self)
	end
	if bossdone then
		self.nodes.Text_title:setString(g_tab("TAB_Monster", self.level.u_MonsterId[1][1], 's_Name')..'·'..g_getStrById(2141 + self.reader.bosslist[index].difficulty - 1))
	else
		self.nodes.Text_title:setString(g_tab("TAB_Monster", self.level.u_MonsterId[1][1], 's_Name')..'·'..g_getStrById(2141 + self.reader.bosslist[index].difficulty))
	end
	if self.reader.bosslist[index].difficulty >= 4 then
		self.nodes.Button_reward:hide()
		self:touchHandler(self.nodes.Button_boss)
	else
		self.nodes.Button_reward:show()
		self:touchHandler(self.nodes.Button_reward)
	end

	local reader = activity_pb.MSG_ACTIVITY_TRIAL_RANK_REQ()
	reader.ranktype = index + 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TRIAL_RANK_REQ, reader)
end

function UIActivityTitleFighting:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_TRIAL_RANK_RESP and reader.returncode == 0 then
		self.rankreader = reader
		print('reader.ranktype', reader.ranktype)
		if reader.ranktype > 1 then
			self.nodes.Text_hurt_num:setString(0)
			for i,v in ipairs(reader.ranklist) do
				if v.playerid == g_player.id then
					self.nodes.Text_hurt_num:setString(v.value) --伤害积分
					break
				end
			end
		end
	elseif msgid == msg_pb.MSGID_ACTIVITY_TRIAL_BOX_RESP and reader.returncode == 0 then
		self:drawBox()
		self:drawBoxStage()
		g_award(reader)
	end
end

-- boss资料
function UIActivityTitleFighting:drawMeans()
	self.nodes.Panel_means:show()
	self.nodes.Panel_boss_reward:hide()
	self.nodes.ListView_result:removeAllChildren()
	for i,v in ipairs(self.level.u_Features) do
		local Panel_result = self.nodes.Panel_result:clone()
		local Image_result_icon = g_seekWidgetByName(Panel_result, 'Image_result_icon')
		g_loadTextureByCode(Image_result_icon,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[2],"Icon")..".png",self)
		local Text_result_name = g_seekWidgetByName(Panel_result, 'Text_result_name')
		Text_result_name:setString(v[1])
		local Image_result_arrowup = g_seekWidgetByName(Panel_result, 'Image_result_arrowup')
		local Image_result_arrowdown = g_seekWidgetByName(Panel_result, 'Image_result_arrowdown')
		if v[3] == 0 then
			Image_result_arrowup:hide()
			Image_result_arrowdown:hide()
		elseif v[3] == 1 then
			Image_result_arrowup:show()
			Image_result_arrowdown:hide()
		elseif v[3] == 2 then
			Image_result_arrowup:hide()
			Image_result_arrowdown:show()
		end
		self.nodes.ListView_result:pushBackCustomItem(Panel_result)
	end
	local u_SkillID = g_tab('TAB_Monster', self.level.u_MonsterId[1][1], 'u_SkillID')
	local rewardDataNum = #u_SkillID
    local margin = self.nodes.ListView_skill:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    local boder = (self.nodes.ListView_skill:getContentSize().width - allMargin - self.nodes.Panel_skill:getContentSize().width*rewardDataNum)/2
    local layout = nil
    self.nodes.ListView_skill:removeAllChildren()
    for i,v in ipairs(u_SkillID) do
    	local Skill = g_tab("TAB_Skill", v)
        local Panel_item = self.nodes.Panel_skill:clone()
        UIBase:addTouchEventListenerWithType(Panel_item,function()
			g_openDlgWithName("UITipsSkill",nil,{v,Skill.Level})
		end)
		local Image_bg = g_seekWidgetByName(Panel_item, 'Image_bg')
		Image_bg:loadTexture("quality_bg_" .. Skill.Quality .. ".png",1)
		local Image_skill_icon = g_seekWidgetByName(Panel_item, 'Image_skill_icon')
		g_loadTextureByCode(Image_skill_icon, 'res/icon/Skill/skill_'..Skill.Icon..'.png',self)
		local Text_lv = g_seekWidgetByName(Panel_item, 'Text_lv')
		Text_lv:setString(Skill.Level)
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(self.nodes.ListView_skill:getContentSize().width,self.nodes.Panel_skill:getContentSize().height)
            self.nodes.ListView_skill:addChild(layout)
        end
        local x = (i-1)*(Panel_item:getContentSize().width + margin) + boder
        Panel_item:setPosition(cc.p(x,0))
        layout:addChild(Panel_item)
    end
end

-- 首通奖励
function UIActivityTitleFighting:drawReward()
	self.nodes.Panel_means:hide()
	self.nodes.Panel_boss_reward:show()
	self.nodes.ListView_reward:removeAllChildren()
	local curboss = nil
	for i,v in ipairs(self.reader.bosslist) do
		if v.groupid == self.level.GroupId then
			curboss = v
			break
		end
	end
	if curboss then
		if curboss.rewardlist[curboss.difficulty + 1] then
			g_centerDrawAward(curboss.rewardlist[curboss.difficulty + 1].reward, self.nodes.ListView_reward, self.nodes.Panel_item)
		end
	end
end

function UIActivityTitleFighting:touchHandler(sender)
	if sender == self.nodes.Button_rank_look then
		g_openDlgWithName('UIActivityTitleFightRank', DlgManager._ui, {type = 1, index = 1}, 9999)

	elseif sender == self.nodes.Button_bosshurt_rank then
		g_openDlgWithName('UIActivityTitleFightHurt', DlgManager._ui, {index = self.selectindex + 1}, 9999)

	elseif sender == self.nodes.Button_boss then
		self:drawMeans()
		self:setBtnBright(sender)

	elseif sender == self.nodes.Button_reward then
		self:drawReward()
		self:setBtnBright(sender)

	elseif sender == self.nodes.Button_reward_box or sender == self.nodes.Panel_box_effect then
		if sender == self.nodes.Panel_box_effect then
			local reader = activity_pb.MSG_ACTIVITY_TRIAL_BOX_REQ()
			reader.pos = self.nodes.Panel_box_effect.pos
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TRIAL_BOX_REQ, reader)
		else
			g_openDlgWithName('UIActivityTitleFightBox', nil, {boxlist = self.reader.boxlist, boxmark = ActivityCache.trialData.boxmark, countdone = self.reader.totalcount})
		end

	elseif sender == self.nodes.Button_challenge then
		if self.reader.count - self.reader.remaincount == 0 then
			return g_showTipsById(1991)
		end
		local groupid = self.level.GroupId
		local difficulty = 0
		for i,v in ipairs(self.reader.bosslist) do
			if v.groupid == self.level.GroupId then
				difficulty = v.difficulty
				break
			end
		end
		local bossdone = true
		for i,v in ipairs(g_tabSrc('TAB_Trial')) do
			if v.GroupId == groupid and v.Difficulty == difficulty + 1 then
				bossdone = false
				break
			end
		end
		if g_server_time >= self.reader.sinfo.endimte + g_init_zone_time then
			return g_showTipsById(1841)
		end
		if bossdone then
			g_showTipsById(1785)
		else
			g_openDlgWithNameMore("UILine",DlgManager._ui,{
				_type = GameConst.FIGHT_TYPE_10000, 
				line_type = 1,
				trialact = {
					difficulty = difficulty,
					groupid = groupid
				},
				argback = {
					groupid = self.level.GroupId
				},
				aviewbase = self._args.aviewbase
			})
			self:close()
			g_closeActivityView()
		end
	end
end

function UIActivityTitleFighting:setBtnBright(sender)
	if sender == self.nodes.Button_boss then
		self.nodes.Button_reward:setBright(true)
	 	self.nodes.Button_boss:setBright(false)
		self.nodes.Text_boss:setColor(cc.c3b(113,49,11 ))
		self.nodes.Text_reward:setColor(cc.c3b(242,226,176 ))
	else
		self.nodes.Button_boss:setBright(true)
	 	self.nodes.Button_reward:setBright(false)
		self.nodes.Text_reward:setColor(cc.c3b(113,49,11 ))
		self.nodes.Text_boss:setColor(cc.c3b(242,226,176 ))
	end
end

return UIActivityTitleFighting