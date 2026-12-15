local UIArenaEnd = class("UIArenaEnd",UIBase)

function UIArenaEnd:onInit()
    self.csbPath = "res/ccs/UIArenaEnd.csb"
    self:createNode()
    self.u_delayTime = -2 + g_now_time()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))

    self.battleData = self._args.battleData
    self.battleid = self._args.battleid
    self.award = self._args.award
    self.win = self.battleData.returncode
    -- fight_type = self._type,
	-- 		battleData = self.battleData,
	-- 		win = self.battleData.returncode,
	-- 		award = self.award,
	-- 		fight_des = fight_des,
	-- 		leftName = g_player.name,
    -- 		rightName = self.battleData.def.name
    
    self.Panel_win_effect = g_seekWidgetByName(self._root,"Panel_win_effect")
    local effect  = GameEffect.createEffect(self,4,7,nil,nil,false,false)
    effect:addTo(self.Panel_win_effect)
	effect:setPosition(self.Panel_win_effect:getContentSize().width/2,self.Panel_win_effect:getContentSize().height/2)
	if self.win == 1 then
        effect.effect:setAnimation(0,"animation_2",false)
        AudioUtils.playEffect("win") 
    else
        effect.effect:setAnimation(0,"animation_3",false)
        AudioUtils.playEffect("lose")    
    end
    self.Text_fight_fun = g_seekWidgetByName(self._root,"Text_fight_fun")
    self.Text_fight_fun:setString(string.format( g_getStrById(179),g_getStrById(1002) ))
    self.Panel_my = g_seekWidgetByName(self._root,"Panel_my")
    self.Text_player_name = g_seekWidgetByName(self.Panel_my,"Text_player_name")
    self.Image_devotion_my = g_seekWidgetByName(self.Panel_my,"Image_devotion")
    self.Text_devotion_num_my = g_seekWidgetByName(self.Panel_my,"Text_devotion_num")
    self.Text_grade_num_my = g_seekWidgetByName(self.Panel_my,"Text_grade_num")
    self.Image_hero_head_my = g_seekWidgetByName(self.Panel_my,"Image_hero_head")
    self.Text_my_lv_my = g_seekWidgetByName(self.Panel_my,"Text_my_lv")
    self.Image_grade_arrow_my = g_seekWidgetByName(self.Panel_my,"Image_grade_arrow")


    self.Panel_other = g_seekWidgetByName(self._root,"Panel_other")
    self.Text_otherplayer_name = g_seekWidgetByName(self.Panel_other,"Text_otherplayer_name")
    self.Text_devotion_num_other = g_seekWidgetByName(self.Panel_other,"Text_devotion_num")
    self.Image_devotion_other = g_seekWidgetByName(self.Panel_other,"Image_devotion")
    self.Text_grade_num_other = g_seekWidgetByName(self.Panel_other,"Text_grade_num")
    self.Image_otherplayer_head = g_seekWidgetByName(self.Panel_other,"Image_otherplayer_head")
    self.Text_otherplayer_lv = g_seekWidgetByName(self.Panel_other,"Text_otherplayer_lv")
    self.Image_grade_arrow_other = g_seekWidgetByName(self.Panel_other,"Image_grade_arrow")
    self.Image_grade_arrow_other:loadTexture("common_210.png",1)
    
    self.Button_data = g_seekWidgetByName(self._root,"Button_data",handler(self,self.showData))
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.openArena))
    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.close))

    self:drawUI()

    local layout = nil
	local num = 4
	local boder = 0 
	self.cells = {}
	
    if self.award then
    	local rewardDataNum = #self.award
    	local needCenter = false
    	if rewardDataNum < num then
    		needCenter = true
    	end
    	local margin = self.ListView_goods:getItemsMargin()
    	local allMargin = (rewardDataNum - 1)*margin
    	boder = (self.ListView_goods:getContentSize().width - allMargin - self.Panel_goods:getContentSize().width*rewardDataNum)/2
        for i,v in ipairs(self.award) do
            local cell = self.Panel_goods:clone()
            local itemData = {}
            itemData.count = v.count
            cell.data = v
            
            local Text_name = g_seekWidgetByName(cell,"Text_name"):setString(g_tab("TAB_Item",v.configid,"s_Name"))
            local Panel_item = g_seekWidgetByName(cell,"Panel_item")
            local nitem = G_ItemAll:icon({configid = v.configid,netData = itemData})
            local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
            if not layout then
                layout = ccui.Layout:create()
                layout:setContentSize(self.ListView_goods:getContentSize().width,self.Panel_goods:getContentSize().height)
                  self.ListView_goods:addChild(layout)
            end
            Panel_item:addChild(nitem)
            local x = (i-1)*(Panel_root:getContentSize().width + margin +20) + boder
            cell:setPosition(cc.p(x,0))
            layout:addChild(cell)
            -- self:addItemEff(cell)
        end	
    end
end

function UIArenaEnd:closeUI()
    if g_now_time() < self.u_delayTime then
        return
    end
    self:close()
end

function UIArenaEnd:drawUI()
    if ArenaCache.other and ArenaCache.other.score then
        self.Text_player_name:setString(g_player.name)
        self.Text_devotion_num_my:setString(ArenaCache.myScore)
        self.Text_grade_num_my:setString(ArenaCache.myScore - ArenaCache.playerLastScore)
        g_setPlayerIcon(self,self.Image_hero_head_my,g_player.configid,g_player.head_frame)
        self.Text_my_lv_my:setString(g_player.lv)

        self.Text_otherplayer_name:setString(ArenaCache.other.name)
        self.Text_devotion_num_other:setString(ArenaCache.otherScore )
        self.Text_otherplayer_lv:setString(ArenaCache.other.lv)
        self.Text_grade_num_other:setString(ArenaCache.otherOldScore - ArenaCache.otherScore)
        g_setPlayerIcon(self,self.Image_otherplayer_head,ArenaCache.other.headid,ArenaCache.other.frameid)

        if ArenaCache.myScore - ArenaCache.playerLastScore == 0 then
            self.Image_grade_arrow_my:hide()
            self.Image_grade_arrow_other:hide()
            self.Text_grade_num_my:setString(g_getStrById(1693))
            self.Text_grade_num_other:setString(g_getStrById(1693))
            self.Text_grade_num_my:setColor(cc.c3b(255,255,255))
            self.Text_grade_num_other:setColor(cc.c3b(255,255,255))
        else
            self.Text_grade_num_my:setColor(cc.c3b(92,175,25))
            self.Text_grade_num_other:setColor(cc.c3b(255,94,94))
        end
    end
end


function UIArenaEnd:showData()
    g_openDlgWithName("UIFightData",nil,{battleid = self.battleid, battledata = self.battleData,notes = self.battleData.notes,leftName = g_player.name,rightName = ArenaCache.other.name})
end

function UIArenaEnd:openArena()
    self:close()
    if not g_manager:find("UIArena") then
        g_openDlgWithName("UIArena",DlgManager._ui)
    end
end

return UIArenaEnd