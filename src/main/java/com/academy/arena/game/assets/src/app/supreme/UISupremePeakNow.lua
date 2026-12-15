local UISupremePeakNow = class("UISupremePeakNow",UIBase)

function UISupremePeakNow:onInit()
	self.csbPath = "res/ccs/UISupremePeakNow.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_change",handler(self,self.change))
	g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.challenge))
	self.nodes.Text_time:hide()
	
	self:hide()
	NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_GETRIVAL_REQ)
end

function UISupremePeakNow:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TOPCOMPETITION_GETRIVAL_RESP and reader.returncode == 0 then
		for i,v in ipairs(TopCompetitionCache.rivallist) do
			if v.currank == self._args.otherdata.currank then
				self._args.otherdata = v
				break
			end
		end
		self:setPlayer()
		self:setEnemy()
		self:show()
	end
end

function UISupremePeakNow:setPlayer()
	local Panel_enemy_image = g_seekWidgetByName(self.nodes.Panel_mine, 'Panel_enemy_image')
	g_setPlayerIcon(self,Panel_enemy_image,self._args.otherdata.actor.headid,self._args.otherdata.actor.frameid,nil,self._args.otherdata.actor.lv)
	local Text_enemy_team = g_seekWidgetByName(self.nodes.Panel_mine, 'Text_enemy_team')
	if self._args.otherdata.actor.servernick and self._args.otherdata.actor.servernick ~= '' then
		Text_enemy_team:setString(string.format('[%s]', self._args.otherdata.actor.servernick)..self._args.otherdata.actor.name)
	else
		Text_enemy_team:setString(string.format('[%s]', self._args.otherdata.actor.servername)..self._args.otherdata.actor.name)
	end
	local Text_integral_num = g_seekWidgetByName(self.nodes.Panel_mine, 'Text_integral_num')
	Text_integral_num:setString(string.format(g_getStrById(1293), self._args.otherdata.currank))
	local Text_power = g_seekWidgetByName(self.nodes.Panel_mine, 'Text_power')
	Text_power:setString(string.format(g_getStrById(1638), self._args.otherdata.actor.lv))

	local Image_atifact = g_seekWidgetByName(self.nodes.Panel_my_team, 'Image_atifact')
	local Text_power = g_seekWidgetByName(self.nodes.Panel_my_team, 'Text_power')
	Text_power:setString(self._args.otherdata.actor.power)
	local Image_ati = g_seekWidgetByName(self.nodes.Panel_my_team, 'Image_ati')
	if self._args.otherdata.line.weaponid > 0 then
		local magic = g_tab("TAB_Artifact",self._args.otherdata.line.weaponid)
		if self._args.otherdata.artifact.skinId > 0 then
			magic = g_tab("TAB_ArtifactTrans",self._args.otherdata.artifact.skinId)
		end
		g_loadTextureByCode(Image_ati,"res/icon/Magic/magic_"..magic.Icon..".png",self)
		Image_ati:show()
	else
		Image_ati:hide()
	end
	local Image_beauty = g_seekWidgetByName(self.nodes.Panel_my_team, 'Image_beauty')
	local Image_bea = g_seekWidgetByName(self.nodes.Panel_my_team, 'Image_bea')
	if self._args.otherdata.line.heartenid > 0 then
		g_loadTextureByCode(Image_bea, 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', self._args.otherdata.line.heartenid, 'Icon')..'.png',self)
		Image_bea:show()
	else
		Image_bea:hide()
	end
	local Image_array = g_seekWidgetByName(self.nodes.Panel_my_team, 'Image_array')
	local ListView_list = g_seekWidgetByName(self.nodes.Panel_my_team, 'ListView_list')
	Image_array:loadTexture("ui_linearray_"..self._args.otherdata.line.formationid..".png",1)
	for i,v in ipairs(self._args.otherdata.hero) do
		local Panel_hero_item = self.nodes.Panel_hero_item:clone()
		local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        -- nitem:setScale(0.7)
        Panel_hero_item:addChild(nitem)
        ListView_list:pushBackCustomItem(Panel_hero_item)
        self:addTouchEventListenerWithType(Panel_hero_item,function ( sender )
            g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = v,item = self._args.otherdata.item,totem = self._args.otherdata.totem})
        end)
	end
	if self._args.otherdata.reliefer and self._args.otherdata.reliefer.configid then
		local v = self._args.otherdata.reliefer
		local Panel_hero_item = self.nodes.Panel_hero_item:clone()
		local nitem = G_ItemAll:icon({configid = v.configid,netData = v, reliefer = true})
        -- nitem:setScale(0.7)
        Panel_hero_item:addChild(nitem)
        ListView_list:pushBackCustomItem(Panel_hero_item)
        self:addTouchEventListenerWithType(Panel_hero_item,function ( sender )
            g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = v,item = self._args.otherdata.item,totem = self._args.otherdata.totem})
        end)
	end
end

function UISupremePeakNow:setEnemy()
	local Panel_enemy_image = g_seekWidgetByName(self.nodes.Panel_enemy, 'Panel_enemy_image')
	g_setPlayerIcon(self,Panel_enemy_image,g_player.configid,g_player.head_frame,nil,g_player.lv)
	local Text_enemy_team = g_seekWidgetByName(self.nodes.Panel_enemy, 'Text_enemy_team')
	Text_enemy_team:setString(string.format('[%s]', g_player.servername)..g_player.name)
	local Text_integral_num = g_seekWidgetByName(self.nodes.Panel_enemy, 'Text_integral_num')
	Text_integral_num:setString(string.format(g_getStrById(1293), TopCompetitionCache._myrank))
	local Text_power = g_seekWidgetByName(self.nodes.Panel_enemy, 'Text_power')
	Text_power:setString(string.format(g_getStrById(1638), g_player.lv))

	local Image_atifact = g_seekWidgetByName(self.nodes.Panel_enemy_team, 'Image_atifact')
	local Text_power = g_seekWidgetByName(self.nodes.Panel_enemy_team, 'Text_power')
	local power = 0
	local Image_ati = g_seekWidgetByName(self.nodes.Panel_enemy_team, 'Image_ati')
	if g_player.lineups[21][1].weaponid > 0 then
		local magic = g_tab("TAB_Artifact",g_player.lineups[21][1].weaponid)
		if self._args.otherdata.artifact.skinId > 0 then
			magic = g_tab("TAB_ArtifactTrans",self._args.otherdata.artifact.skinId)
		end
		g_loadTextureByCode(Image_ati,"res/icon/Magic/magic_"..magic.Icon..".png",self)
		Image_ati:show()
	else
		Image_ati:hide()
	end
	local Image_beauty = g_seekWidgetByName(self.nodes.Panel_enemy_team, 'Image_beauty')
	local Image_bea = g_seekWidgetByName(self.nodes.Panel_enemy_team, 'Image_bea')
	if g_player.lineups[21][1].heartenid > 0 then
		g_loadTextureByCode(Image_bea, 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', g_player.lineups[21][1].heartenid, 'Icon')..'.png',self)
		Image_bea:show()
	else
		Image_bea:hide()
	end
	local Image_array = g_seekWidgetByName(self.nodes.Panel_enemy_team, 'Image_array')
	local ListView_list = g_seekWidgetByName(self.nodes.Panel_enemy_team, 'ListView_list')
	Image_array:loadTexture("ui_linearray_"..g_player.lineups[21][1].formationid..".png",1)
	for i,d in ipairs(g_player.lineups[21][1].heroid) do
		if d > 0 then
			local v = HeroCache.getHeroInfo(d)
			power = power + v.fight
			local Panel_hero_item = self.nodes.Panel_hero_item:clone()
			local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
	        -- nitem:setScale(0.7)
	        Panel_hero_item:addChild(nitem)
	        ListView_list:pushBackCustomItem(Panel_hero_item)
	        self:addTouchEventListenerWithType(Panel_hero_item,function ( sender )
	            g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = v})
	        end)
	    end
	end
	if g_player.lineups[21][1].relieferid > 0 then
		local v = HeroCache.getHeroInfo(g_player.lineups[21][1].relieferid)
		power = power + v.fight
		local Panel_hero_item = self.nodes.Panel_hero_item:clone()
		local nitem = G_ItemAll:icon({configid = v.configid,netData = v,reliefer = true})
        -- nitem:setScale(0.7)
        Panel_hero_item:addChild(nitem)
        ListView_list:pushBackCustomItem(Panel_hero_item)
        self:addTouchEventListenerWithType(Panel_hero_item,function ( sender )
            g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = v})
        end)
	end
	Text_power:setString(power)
end


function UISupremePeakNow:change()
	 if g_server_time >= g_getAppointTimestamp(00, 30, 23) then
        return g_showTipsById(3081)
    end
	if TopCompetitionCache._count > 0 then
		g_openDlgWithNameMore("UILine",DlgManager._ui,{
	        _type = GameConst.FIGHT_TYPE_13002,
	        line_type = 21,
	        uifrom = 'UISupremeFight',
	        page = self.selectPage,
	        uifromZOrder = DlgManager._ui,
	        changeRivaldata = self._args.otherdata
	    })
	    self:close()
	else
		g_showTipsById(1991)
	end
end

function UISupremePeakNow:challenge()
	 if g_server_time >= g_getAppointTimestamp(00, 30, 23) then
        return g_showTipsById(3081)
    end
	if TopCompetitionCache._count > 0 then
		if g_manager:find('UISupremeFight') then
			local reader = topcompetition_pb.MSG_TOPCOMPETITION_PRECHALLENGE_REQ()
		    reader.rank = self._args.otherdata.currank
		    g_manager:find('UISupremeFight').changeRivaldata = self._args.otherdata
		    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_PRECHALLENGE_REQ, reader)
		   	self:close()
	  	end
  	else
		g_showTipsById(1991)
	end
end
return UISupremePeakNow