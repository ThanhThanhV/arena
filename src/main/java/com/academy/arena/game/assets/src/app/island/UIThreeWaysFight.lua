local UIThreeWaysFight = class('UIThreeWaysFight', UIBase)

function UIThreeWaysFight:onInit()
	self.csbPath = 'res/ccs/UIThreeWaysFight.csb'
	self:createNode()

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))




	self.data = self._args.data
	local power = 0
	for i,v in ipairs(self.data.u_Monster) do
		local Panel_hero_fight = self.nodes.Panel_hero:clone()
		local monster = table.clone(g_tab('TAB_MonsterEX', v[1]))
        monster.star = monster.InitialStar
        -- local Image_dead = g_seekWidgetByName(Panel_hero_fight, 'Image_dead'):hide()
        -- if self.blockdta.item[i].hpper == 0 then
        --     Image_dead:show()
        -- end
        local LoadingBar_hp = g_seekWidgetByName(Panel_hero_fight, 'LoadingBar_hp')
        LoadingBar_hp:setPercent(100)
        local Panel_heroicon = g_seekWidgetByName(Panel_hero_fight, 'Panel_item')
        Panel_heroicon:addChild(G_ItemAll:icon({configid = v[1], netData = monster}))
        self.nodes.ListView_hero:pushBackCustomItem(Panel_hero_fight)
        power = power + monster.MonsterFightValue
	end
	self.nodes.Text_enemy_num:setString(power)
	self.nodes.Text_limit_des:setString(g_tab("TAB_StoneOceanLimit",self.data.Limit,"s_Des"))
	self.road = {
		1,2,3
	}
	self.nodes.Text_tips:setString(self._args.data.s_Name)
	local dropId = self.data.LevelReward
	local award = g_getRewardByDropId(dropId)

	for i,v in ipairs(award) do
		local Panel_item = self.nodes.Panel_item:clone()
		v.count = v.itemNum
        g_showItemTips(Panel_item, {configid = v.configid, netData = v})
        local nitem = G_ItemAll:icon({configid = v.configid, netData = v})
        Panel_item:addChild(nitem)
       	self.nodes.ListView_reward:pushBackCustomItem(Panel_item)
	end

	self.CheckBox_skip = g_seekWidgetByName(self._root,"CheckBox_1",handler(self,self.jump)):hide()
	local jump = GameUserDefault.getString(g_player.id.."ThreeWaysBoss")
	self.isJump = false
	if jump == "1" then
		self.isJump = true
	end	
	self.CheckBox_skip:setSelected(self.isJump)

	g_seekWidgetByName(self._root,"Button_fight",handler(self,self.fight))
	g_seekWidgetByName(self._root,"Button_team",handler(self,self.openLine)):hide()
	self.currLast = ThreeWaysCache.getModLast(self.data.Module)
	print(self.currLast.level,self.data.Level)
	if self.currLast.road ~= self.data.Road or self.currLast.level +1 ~= self.data.Level then
		-- self.nodes.Button_fight:hide()
		g_gray( self.nodes.Button_fight)
	end	
	if self.currLast.level == 0 and self.data.Level == 1 then
		-- self.nodes.Button_fight:show()
		g_disGray( self.nodes.Button_fight)
	end
	-- dump(self.currLast)
    if self.currLast.level + 1 == self.data.Level and self.currLast.road == self.data.Road then
        -- self.nodes.Button_fight:show()
        g_disGray(self.nodes.Button_fight)
    end
    if ThreeWaysCache.getCurr(self.data.Module, 2, 4, false) then
        g_disGray(self.nodes.Button_fight)
    end
	if self.data.Road ~= self.currLast.road and (self.data.Level == 1 or ThreeWaysCache.getCurr(self.data.module,self.data.Road,self.data.Level -1)) then
		g_disGray( self.nodes.Button_fight)
	end
	g_createRichLabelByCopy(self.nodes.Text_attention,g_getStrById(4518))
end

function UIThreeWaysFight:fight(  )
	if ThreeWaysCache.info.challenge_num <= 0 and not ThreeWaysCache.isLastThreeDay then
		return g_showTipsById(1991)
	end
	ThreeWaysCache.battleData = self._args.data
	g_openDlgWithNameMore("UILine",DlgManager._ui,{
		line_type = 36,
		_type = GameConst.FIGHT_TYPE_19000,
		rightname = self._args.data.s_Name,
		uifrom = "UIThreeWays"
	})

	self:close()
end
function UIThreeWaysFight:openLine(  )
	ThreeWaysCache.battleData = self._args.data
	g_openDlgWithNameMore("UILine",DlgManager._ui,{
		line_type = 36,
		_type = 0,
		rightname = self._args.data.s_Name,
		uifrom = "UIThreeWays"
	})

	self:close()
end

function UIThreeWaysFight:jump()
	self.isJump =not self.isJump
	if self.isJump then
		GameUserDefault.setString(g_player.id.."ThreeWaysBoss","1")
	else
		GameUserDefault.setString(g_player.id.."ThreeWaysBoss","0")
	end		
end

return UIThreeWaysFight	