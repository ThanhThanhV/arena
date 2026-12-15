local UIThreeWaysBoss = class('UIThreeWaysBoss', UIBase)

function UIThreeWaysBoss:onInit()
	self.csbPath = 'res/ccs/UIThreeWaysBoss.csb'
	self:createNode()

	self.data = self._args.data
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Panel_hero_effect = g_seekWidgetByName(self._root,"Panel_hero_effect")
	self.Text_hero_level = g_seekWidgetByName(self._root,"Text_hero_level")
	self.Text_star_num = g_seekWidgetByName(self._root,"Text_star_num")
	self.Button_skill = g_seekWidgetByName(self._root,"Button_skill",handler(self,self.openSkill))
	self.Text_hero_name = g_seekWidgetByName(self._root,"Text_hero_name")
	self.Image_camp = g_seekWidgetByName(self._root,"Image_camp")

	self.ListView_reward_1 = g_seekWidgetByName(self._root,"ListView_reward_1")
	self.ListView_reward_2 = g_seekWidgetByName(self._root,"ListView_reward_2")

	self.Text_no_reward = g_seekWidgetByName(self._root,"Text_no_reward")

	self.ListView_buff = g_seekWidgetByName(self._root,"ListView_buff")
	self.Button_choose = g_seekWidgetByName(self._root,"Button_choose",handler(self,self.chooseSkill)) 
	self.Button_choose.data = self.data
	self.Button_fight = g_seekWidgetByName(self._root,"Button_fight",handler(self,self.openFight))
	self.CheckBox_skip = g_seekWidgetByName(self._root,"CheckBox_skip",handler(self,self.jump)):hide()
	self.Text_jump = g_seekWidgetByName(self._root,"Text_jump"):hide()
	local jump = GameUserDefault.getString(g_player.id.."ThreeWaysBoss")
    self.isJump = false
    self.isChange = false
    -- if jump == "1" then
    --     self.isJump = true
    -- end
    g_createRichLabelByCopy(self.nodes.Text_attention,g_getStrById(4518))
    -- self.CheckBox_skip:setSelected(self.isJump)
    ThreeWaysCache.selectSkill = ThreeWaysCache.allMouldselectSkill[self.data.Module] or {}
    local star = 0
    for i,v in ipairs(ThreeWaysCache.selectSkill) do
		star = v[1] + star
	end
    if ThreeWaysCache.getBossMaxStar(self.data.Module) ~= 0 then
        if ThreeWaysCache.getBossMaxStar(self.data.Module).boss_star >= star then
            -- self.CheckBox_skip:show()
            -- self.Text_jump:show()
        else
            -- self.CheckBox_skip:hide()
            -- self.Text_jump:hide()
            -- self.isJump = false
        end
    else
        -- self.CheckBox_skip:hide()
        -- self.Text_jump:hide()
        -- self.isJump = false
    end	
    
	local data = ThreeWaysCache.allLevelInfo[self.data.Module]

	self.star = 0
	local isCanPlay = false
	if data then
		for i,v in ipairs(data) do
			if v.level == 4 then
				isCanPlay = true
			end

			if v.boss_id ~= 0 then
				dump(v.boss_star)
				if self.star == 0 then
					self.star = v.boss_star
				else
					self.star = v.boss_star
				end		 
			end		
		end
	end	
	print(self.star)
	if not isCanPlay then
		self.Button_fight:hide()
	end	
	local monsterId =self.data.u_Monster[1][1]
	local monsterTabData = g_tab("TAB_MonsterEX",monsterId)
	self.monsterTabData = monsterTabData
	local hero = GameEffect.createEffect(self,0,monsterTabData.RoleShapesID,nil,nil,false)
	hero:addTo(self.Panel_hero_effect)
	hero:setScale(0.5)
	hero:setPosition(self.Panel_hero_effect:getContentSize().width/2,0)
	hero:setAnimation(0,"holdon",true)
	self.Text_tips_2 = g_seekWidgetByName(self._root,"Text_tips_2")
	self.Text_tips_2:setString(string.format(g_getStrById(4313),self.data.MaxCount))
	self.bossData = ThreeWaysCache.getCurr(self.data.Module,nil,nil,true)
	self.boosSkill = table.clone(ThreeWaysCache.selectSkill)
	local MaxCount = 0
	for i,v in ipairs(g_tabSrc("TAB_StoneOceanBuff")) do
		for _i,_v in ipairs(self.data.u_AddBuff) do
			if v.AttType == _v and MaxCount < #v.u_StarSkill then
				MaxCount = #v.u_StarSkill
			end
		end
	end
	if bossData then
		self.Text_star_num:setString( self.star .. "/"..self.data.MaxCount * MaxCount)
		self.boosSkill = self.bossData.boss_skill
	else
		self.Text_star_num:setString(self.star .. "/"..self.data.MaxCount * MaxCount)
	end	
	self.Text_hero_level:setString("Lv"..monsterTabData.Level)
	self.Text_hero_name:setString(monsterTabData.s_Name)
	self.raceImgs = {
		"common_33.png",
		"common_34.png",
		"common_35.png",
		"common_36.png",
		"common_37.png",
		"common_32.png",
		"common_382.png",
    }
    self.Image_camp:loadTexture(self.raceImgs[monsterTabData.HeroRace],1)
    local power = 0
    for i,v in ipairs(self.data.u_Monster) do
    	local monsterTabData = g_tab("TAB_MonsterEX",v[1])
    	power = monsterTabData.MonsterFightValue + power
    end
    self.nodes.Text_zhanli_num:setString(power)
    self:drawFristAward()

    self.buff = {}
    self.selectStar = 0
    dump(self.boosSkill)
    if next(self.boosSkill) then
    	local star = 0
    	for i,v in ipairs(self.boosSkill) do
			table.insert(self.buff,v[2])
			star = star + v[1]
		end
		self:setStar(star)
		print("---------")
	else
		if #self.buff == 0 then
	    	table.insert(self.buff,0)
	    end	
	end
   
    -- ThreeWaysCache.getCurr(self.module,nil,nil,true)
    self:drawBuff()	
    -- self:drawOtherAward()
end

function UIThreeWaysBoss:drawBuff( ... )
    self.nodes.ListView_buff:removeAllChildren()
    dump(self.buff)
	local setPanel = function(Panel_item,v)
		local Image_skill_bg = g_seekWidgetByName(Panel_item,"Image_skill_bg")
		local Button_add_skill = g_seekWidgetByName(Panel_item,"Button_add_skill",handler(self,self.chooseSkill)):hide()
		local Image_skill = g_seekWidgetByName(Panel_item,"Image_skill")
		Button_add_skill.data  = self.data
		local Text_skill = g_seekWidgetByName(Panel_item,"Text_skill")
		if v == 0 then
			Text_skill:show()
			Image_skill:hide()
			Button_add_skill:show()
			Text_skill:setString(g_getStrById(4523))
			for k=1,4 do
				local star = g_seekWidgetByName(Panel_item,"Image_star_"..k):hide()
				-- star:hide()
			end
		else
			local skillData = g_tab("TAB_Skill",v)
			g_loadTextureByCode(Image_skill,"res/icon/Skill/skill_"..skillData.Icon ..".png",self)
			Text_skill:setString(skillData.s_Name)
			local star = self:getStar(v)
			local Panel_skill = g_seekWidgetByName(Panel_item,"Panel_skill")
			local width = Panel_skill:getContentSize().width / 2
			local pox = math.floor(star / 2) 
			Panel_skill:setPositionX(Panel_skill:getPositionX()  + Panel_skill:getContentSize().width / 2)
			for k=1,4 do
				local starUI = g_seekWidgetByName(Panel_item,"Image_star_"..k):hide()
				starUI:setZOrder(1-k)
				if star % 2 == 0 then
					starUI:setAnchorPoint(0.35,0.5)
				end
				starUI:setPositionX((starUI:getContentSize().width / 2)*(k-1) + (Panel_skill:getContentSize().width / 2) - pox * (starUI:getContentSize().width / 2) )
				if k<= star then
					starUI:show()
				end	
			end
		end	
		g_setLabelScale(Text_skill)
	end
	if self.buff[1] == 0 then
		local Panel_item       = self.nodes.Panel_skill:clone()
		Panel_item:setScale(0.95)
		setPanel(Panel_item,0)
		self.nodes.ListView_buff:pushBackCustomItem(Panel_item)
	else
		self:centerList(self.buff,self.nodes.ListView_buff,self.nodes.Panel_skill,setPanel)
	end
	
end

function UIThreeWaysBoss:centerList(data, listView, panelitem,func)
    local rewardDataNum = #data
    local margin = listView:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    local boder = (listView:getContentSize().width - allMargin - panelitem:getContentSize().width*rewardDataNum)/2
    local layout = nil
    listView:removeAllChildren()
    for i,v in ipairs(data) do
        local Panel_item = panelitem:clone()
        Panel_item:setScale(0.95)
        func(Panel_item,v)
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(listView:getContentSize().width,listView:getContentSize().height)
            listView:addChild(layout)
        end
        local x = (i-1)*(Panel_item:getContentSize().width + margin) 
        Panel_item:setPosition(cc.p(x,5))
        layout:addChild(Panel_item)
    end
    listView.layout = layout
end

function UIThreeWaysBoss:getStar(skill)

	for i,v in ipairs(ThreeWaysCache.selectSkill) do
		if v[2] == skill then
			return v[1]
		end	
	end
end

function UIThreeWaysBoss:setSkill()
	self.buff = {}
	local star = 0
	for i,v in ipairs(ThreeWaysCache.selectSkill) do
		table.insert(self.buff,v[2])
		star = v[1] + star
	end
    if #self.buff == 0 then
        table.insert(self.buff, 0)
    end
    if ThreeWaysCache.getBossMaxStar(self.data.Module) ~= 0 then
        if ThreeWaysCache.getBossMaxStar(self.data.Module).boss_star >= star then
            -- self.CheckBox_skip:show()
            -- self.Text_jump:show()
        else
            -- self.CheckBox_skip:hide()
            -- self.Text_jump:hide()
            -- self.isJump = false
        end
    else
    	-- self.CheckBox_skip:hide()
    	-- self.Text_jump:hide()
        -- self.isJump = false
    end		
	self:drawBuff()
end

function UIThreeWaysBoss:drawOtherAward()
	-- u_StarReward
	-- for i,v in ipairs(self.data.u_StarReward) do
	-- 	local Panel_item = self.nodes.Panel_item_rward:clone()
	-- 	v.count = v.itemNum
	-- 	local data = {
	-- 		configid = v[2],
	-- 		count = v[1]
	-- 	}
 --        g_showItemTips(Panel_item, {configid = v[2], netData = data})
 --        local nitem = G_ItemAll:icon({configid = v[2], netData = data})
 --        Panel_item:addChild(nitem)
 --       	self.ListView_reward_2:pushBackCustomItem(Panel_item)
	-- end
end

function UIThreeWaysBoss:drawFristAward()
	local dropId = self.data.LevelReward
	local award = g_getRewardByDropId(dropId)
	for i,v in ipairs(award) do
		local Panel_item = self.nodes.Panel_item_rward:clone()
		v.count = v.itemNum
        g_showItemTips(Panel_item, {configid = v.configid, netData = v})
        local nitem = G_ItemAll:icon({configid = v.configid, netData = v})
        Panel_item:addChild(nitem)
       	self.ListView_reward_1:pushBackCustomItem(Panel_item)
	end
end

function UIThreeWaysBoss:jump()
	self.isJump =not self.isJump
	if self.isJump then
		GameUserDefault.setString(g_player.id.."ThreeWaysBoss","1")
	else
		GameUserDefault.setString(g_player.id.."ThreeWaysBoss","0")
	end		
end

function UIThreeWaysBoss:setStar(star)
	local curStar = 0
	if ThreeWaysCache.getBossMaxStar(self.data.Module) ~= 0 then
		curStar = ThreeWaysCache.getBossMaxStar(self.data.Module).boss_star
	end
	self.selectStar = star
	local dropId = {}
	local award = {}
	for i,v in ipairs(self.data.u_StarReward) do
		if  v[1] > curStar and v[1] <= self.selectStar then
			table.insert(dropId,v[2])
		end	
	end
	-- dump(dropId)
	self.ListView_reward_2:removeAllChildren()
	if #dropId == 0 then
		self.nodes.Text_no_reward:show()
		return
	else
		self.nodes.Text_no_reward:hide()
	end	
	for i,v in ipairs(dropId) do
		for p,q in ipairs(g_getRewardByDropId(v)) do
			table.insert(award,q)
		end
	end
	-- dump(award)
	local reAward = {}
	local configids = {}
	for i,v in ipairs(award) do
		if table.indexOf(configids,v.configid) then
			local index = table.indexOf(configids,v.configid)
			reAward[index].itemNum = reAward[index].itemNum + v.itemNum
			reAward[index].netData.count = reAward[index].itemNum
		else
			table.insert(reAward,v)
			table.insert(configids,v.configid)
		end
	end
	for i,v in ipairs(reAward) do
		local Panel_item = self.nodes.Panel_item_rward:clone()
		v.count = v.itemNum
        g_showItemTips(Panel_item, {configid = v.configid, netData = v})
        local nitem = G_ItemAll:icon({configid = v.configid, netData = v})
        Panel_item:addChild(nitem)
       	self.ListView_reward_2:pushBackCustomItem(Panel_item)
	end
end

function UIThreeWaysBoss:openSkill( )
	g_openDlgWithName("UIThreeWaysSkill",nil,{data = self.monsterTabData.u_SkillID})
end

function UIThreeWaysBoss:setChange(state)
    self.isChange = state
end
function UIThreeWaysBoss:chooseSkill( ... )
	if self.bossData then
		g_openDlgWithName("UIThreeWaysChoose",nil,{data = self.data,boosSkill = self.boosSkill,isChange=self.isChange})
	else
		g_openDlgWithName("UIThreeWaysChoose",nil,{data = self.data})
	end			
end

function UIThreeWaysBoss:openFight(  )
    dump(self.isJump)
    if  self.star >= self.selectStar and self.star ~= 0 then
    	g_showListTips(string.format( g_getStrById(4489),self.star))
    	return
    end
	if self.isJump then
		local reader = stone_pb.MSG_STONE_OCEAN_CHALLENGE_REQ()
        dump(self._args.data)
		reader.mould = self._args.data.Module
		if self._args.data.Level then
			reader.level = self._args.data.Level
			reader.road = self._args.data.Road
		end	
		if self._args.data.MaxCount then
			reader.is_boss = 1
			for i,v in ipairs(ThreeWaysCache.selectSkill) do
				local skills = reader.skills:add()
				skills.attType = v[3]
				skills.skillId = v[2]
			end
		else
			reader.is_boss = 0
		end	
		NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_CHALLENGE_REQ,reader)
	else	
		ThreeWaysCache.battleData = self._args.data
		g_openDlgWithNameMore("UILine",DlgManager._ui,{
				line_type = 37,
				_type = GameConst.FIGHT_TYPE_19000,
				rightname = self._args.data.s_Name,
				uifrom = "UIThreeWays"
			})

		self:close()
	end	
end

function UIThreeWaysBoss:onMessage(msgid,reader )
	if msgid == msg_pb.MSGID_STONE_OCEAN_CHALLENGE_RESP  then
		if reader.returncode == 0 then
			self.award = reader.award
			self.star_award = reader.star_award
			self.boss_star = reader.boss_star
			self.battleData = UILine:getBattleData(reader)
			self.otherData = self.otherData or {}
			self.otherData.boss_star = self.boss_star
			self.otherData.star_award = self.star_award
			self.battleData.otherdata = self.otherData 
			

			if self.battleData.returncode == 1 then
				g_openDlgWithName("UIThreeWaysWin", nil, {
					_type = GameConst.FIGHT_TYPE_19000,
					battleData = self.battleData,
					award = self.battleData.award,
					boss_star = self.boss_star,
					leftName = g_player.name,
					rightName = ThreeWaysCache.battleData.s_Name
				})
			else
				g_openDlgWithName("UILose",nil, {
					_type = cache._type,
					battleData = self.battleData,
					fight_des = ThreeWaysCache.battleData.s_Name,
					leftName = g_player.name,
					rightName =ThreeWaysCache.battleData.s_Name,
				})
			end	

			self:close()
		end	
	end	
end

return UIThreeWaysBoss	