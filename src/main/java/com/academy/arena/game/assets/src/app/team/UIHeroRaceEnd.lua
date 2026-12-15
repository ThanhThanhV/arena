local UIHeroRaceEnd = class("UIHeroRaceEnd",UIBase)

function UIHeroRaceEnd:onInit()
	self.csbPath = "res/ccs/UIHeroRaceEnd.csb"
	self:createNode()
	self.fightlog = self._args.fightlog
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.close))
	self.Button_return = g_seekWidgetByName(self._root,"Button_return",handler(self,self.returnUI))
	local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_2",false)
    effect:addTo(self.nodes.Panel_win_effect)
    self.Text_fight_fun = g_seekWidgetByName(self._root,"Text_fight_fun")
    self.Text_fight_fun:setString(string.format(g_getStrById(179),g_getStrById(2418)))
    local result = self.fightlog[#self.fightlog].result
    if result == 1 then
        effect:setAnimation(0,"animation_2",false)
        AudioUtils.playEffect("win") 
    else
        effect:setAnimation(0,"animation_3",false)
        AudioUtils.playEffect("lose")    
    end

    self.Button_data = g_seekWidgetByName(self._root,"Button_data",handler(self,self.opendData))
    self.Button_data.data = self.fightlog

    self.Text_my_name = g_seekWidgetByName(self._root,"Text_my_name")
    self.Text_enemy_name = g_seekWidgetByName(self._root,"Text_enemy_name")
    self.Text_score = g_seekWidgetByName(self._root,"Text_score")
    self.Text_my_name:setString(TeamCache.myTeamInfo.name)
    self.Panel_my_team = g_seekWidgetByName(self._root,"Panel_my_team")
    self.Panel_enemy_team = g_seekWidgetByName(self._root,"Panel_enemy_team")

	local atkPlayer = {}
	local defPlayer = {}
	for i,v in ipairs(self.fightlog) do
		if not self:isHaveID(atkPlayer,v.ack.id) then
			table.insert(atkPlayer,v.ack)
		end
		if not self:isHaveID(defPlayer,v.def.id) then
			table.insert(defPlayer,v.def)
		end
	end
	local atkScore = 0
	local defScore = 0 
	for i,v in ipairs(self.fightlog) do
		if v.result == 1 then
			atkScore  = atkScore + 1
		else
			defScore = defScore + 1
		end
	end
	self.Text_score:setString(atkScore..":"..defScore)



	local ackline = self.fightlog[#self.fightlog].ackline
	local defline = self.fightlog[#self.fightlog].defline

	-- dump(ackline.members)
	print("=====",#ackline.members)
	for i,v in ipairs(ackline.members) do
		local Image_player = g_seekWidgetByName(self.Panel_my_team,"Image_player_"..i)
		if Image_player then
			local Image_head = g_seekWidgetByName(Image_player,"Image_player_head")
			Image_head.playerid = v.id
			local Text_lv = g_seekWidgetByName(Image_head:getParent(),"Text_player_lv")
			if Text_lv then
				Text_lv:setString(v.lv)
				Text_lv:setLocalZOrder(2)
			end
			g_setPlayerIcon(self,Image_head,v.headid,v.headframe)
		end
	end

	for i,v in ipairs(defline.members) do
		local Image_player = g_seekWidgetByName(self.Panel_enemy_team,"Image_player_"..i)
		if Image_player then
			local Image_head = g_seekWidgetByName(Image_player,"Image_player_head")
			Image_head.playerid = v.id
			local Text_lv = g_seekWidgetByName(Image_head:getParent(),"Text_player_lv")
			if Text_lv then
				Text_lv:setString(v.lv)
				Text_lv:setLocalZOrder(2)
			end
			g_setPlayerIcon(self,Image_head,v.headid,v.headframe)
		end
	end
	self.Text_enemy_name:setString(defline.name)

	local Text_integral_num_l = g_seekWidgetByName(self.Panel_my_team,"Text_integral_num")
	local Text_rank_num_l = g_seekWidgetByName(self.Panel_my_team,"Text_rank_num")

	local Text_integral_num_r = g_seekWidgetByName(self.Panel_enemy_team,"Text_integral_num")
	local Text_rank_num_r = g_seekWidgetByName(self.Panel_enemy_team,"Text_rank_num")
	Text_integral_num_l:setString(ackline.score)
	Text_rank_num_l:setString(ackline.rank)
	Text_integral_num_r:setString(defline.score)
	Text_rank_num_r:setString(defline.rank)

	local Image_integral_up_l = g_seekWidgetByName(self.Panel_my_team,"Image_integral_up")
	local Text_up_num_integral_l = g_seekWidgetByName(self.Panel_my_team,"Text_up_num_integral")
	local Image_integral_down_l = g_seekWidgetByName(self.Panel_my_team,"Image_integral_down")
	local Text_down_num_integral_l = g_seekWidgetByName(self.Panel_my_team,"Text_down_num_integral")

	local Text_left_score = g_seekWidgetByName(self._root,"Text_left_score"):hide()
	local Text_right_score = g_seekWidgetByName(self._root,"Text_right_score"):hide()
	local Text_left_rank = g_seekWidgetByName(self._root,"Text_left_rank"):hide()
	local Text_right_rank = g_seekWidgetByName(self._root,"Text_right_rank"):hide()

	local Image_integral_up_r = g_seekWidgetByName(self.Panel_enemy_team,"Image_integral_up")
	local Text_up_num_integral_r = g_seekWidgetByName(self.Panel_enemy_team,"Text_up_num_integral")
	local Image_integral_down_r = g_seekWidgetByName(self.Panel_enemy_team,"Image_integral_down")
	local Text_down_num_integral_r = g_seekWidgetByName(self.Panel_enemy_team,"Text_down_num_integral")

	if ackline.score > ackline.oldscore then
		Image_integral_up_l:show()
		Text_up_num_integral_l:show()
		Image_integral_down_l:hide()
		Text_down_num_integral_l:hide()
		Text_up_num_integral_l:setString(math.abs(ackline.score - ackline.oldscore))
	elseif ackline.score == ackline.oldscore then
		Text_left_score:show()
		Text_right_score:show()
		Image_integral_up_l:hide()
		Text_up_num_integral_l:hide()
		Image_integral_down_l:hide()
		Text_down_num_integral_l:hide()

	else
		Image_integral_up_l:hide()
		Text_up_num_integral_l:hide()
		Image_integral_down_l:show()
		Text_down_num_integral_l:show()
		Text_down_num_integral_l:setString(math.abs(ackline.score - ackline.oldscore))
	end


	if defline.score > defline.oldscore then
		Image_integral_up_r:show()
		Text_up_num_integral_r:show()
		Image_integral_down_r:hide()
		Text_down_num_integral_r:hide()
		Text_up_num_integral_r:setString(math.abs(defline.score - defline.oldscore))
	elseif defline.score == defline.oldscore then
		Image_integral_up_r:hide()
		Text_up_num_integral_r:hide()
		Image_integral_down_r:hide()
		Text_down_num_integral_r:hide()
	else
		Image_integral_up_r:hide()
		Text_up_num_integral_r:hide()
		Image_integral_down_r:show()
		Text_down_num_integral_r:show()
		Text_down_num_integral_r:setString(math.abs(defline.score - defline.oldscore))
	end


	local Image_rank_up_l = g_seekWidgetByName(self.Panel_my_team,"Image_rank_up")
	local Text_up_num_rank_l = g_seekWidgetByName(self.Panel_my_team,"Text_up_num_rank")
	local Image_rank_down_l = g_seekWidgetByName(self.Panel_my_team,"Image_rank_down")
	local Text_down_num_rank_l = g_seekWidgetByName(self.Panel_my_team,"Text_down_num_rank")


	local Image_rank_up_r = g_seekWidgetByName(self.Panel_enemy_team,"Image_rank_up")
	local Text_up_num_rank_r = g_seekWidgetByName(self.Panel_enemy_team,"Text_up_num_rank")
	local Image_rank_down_r = g_seekWidgetByName(self.Panel_enemy_team,"Image_rank_down")
	local Text_down_num_rank_r = g_seekWidgetByName(self.Panel_enemy_team,"Text_down_num_rank")

	if ackline.rank < ackline.oldrank then
		Image_rank_up_l:show()
		Text_up_num_rank_l:show()
		Image_rank_down_l:hide()
		Text_down_num_rank_l:hide()
		Text_up_num_rank_l:setString(math.abs(ackline.oldrank - ackline.rank))
	elseif ackline.rank == ackline.oldrank then
		Text_left_rank:show()
		Text_right_rank:show()
		Image_rank_up_l:hide()
		Text_up_num_rank_l:hide()
		Image_rank_down_l:hide()
		Text_down_num_rank_l:hide()
	else
		Image_rank_up_l:hide()
		Text_up_num_rank_l:hide()
		Image_rank_down_l:show()
		Text_down_num_rank_l:show()
		Text_down_num_rank_l:setString(math.abs(ackline.oldrank - ackline.rank))
	end


	if defline.rank < defline.oldrank then
		Image_rank_up_r:show()
		Text_up_num_rank_r:show()
		Image_rank_down_r:hide()
		Text_down_num_rank_r:hide()
		Text_up_num_rank_r:setString(math.abs(defline.oldrank - defline.rank))
	elseif defline.rank == defline.oldrank then
		Image_rank_up_r:hide()
		Text_up_num_rank_r:hide()
		Image_rank_down_r:hide()
		Text_down_num_rank_r:hide()
	else
		Image_rank_up_r:hide()
		Text_up_num_rank_r:hide()
		Image_rank_down_r:show()
		Text_down_num_rank_r:show()
		Text_down_num_rank_r:setString(math.abs(defline.oldrank - defline.rank))
	end


	-- 	optional uint32 result          = 1;
	-- optional uint64 fightpower      = 2;
	-- optional uint32 rank            = 3;
	-- optional uint32 oldrank         = 4;
	-- optional uint32 score           = 5;
	-- optional uint32 oldscore        = 6;
	-- optional uint32 serverid        = 7;
	-- optional string servername      = 8;
	-- optional uint32 survival        = 9;


end

function UIHeroRaceEnd:isHaveID(datas,id)
	for i,v in ipairs(datas) do
		if v.id == id then
			return true
		end
	end
end

function UIHeroRaceEnd:opendData(sender)
	g_openDlgWithName("UIHeroRaceVideoList",nil,{_type = sender.data})
end

function UIHeroRaceEnd:returnUI( ... )
	g_openDlgWithName("UIHeroRaceMain")
	self:close()
end

function UIHeroRaceEnd:onExit( ... )
	g_team_fightlog = nil
end

return UIHeroRaceEnd