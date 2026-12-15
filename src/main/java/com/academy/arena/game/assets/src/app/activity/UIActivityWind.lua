local UIActivityWind = class("UIActivityWind",ActBase)

function UIActivityWind:uiInit()
    self.csbPath = 'res/ccs/UIActivityWind.csb'
    self:createNode()
    
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.Button_close = g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
    self.Button_core = g_seekWidgetByName(self._root,"Button_core",handler(self,self.goGet))
    self.Button_core.index = 4
    self.Text_progress = g_seekWidgetByName(self._root,"Text_progress")
    self.Button_check = g_seekWidgetByName(self._root,"Button_check",handler(self,self.lookHero))
    self.Text_no_complete = g_seekWidgetByName(self._root,"Text_no_complete")
    self.panel = {}
    for i=1,3 do
        local panel = g_seekWidgetByName(self._root,"Panel_mission_"..i)
        panel.index = i
        table.insert( self.panel,panel )
    end
    self.Text_time = g_seekWidgetByName(self._root,"Text_time")
    self.Text_tip = g_seekWidgetByName(self._root,"Text_tip")
    self.Panel_effect_show = g_seekWidgetByName(self._root,"Panel_effect_show")

    self.effect  = GameEffect.createEffect(self,4,207,nil,function (  )
    end,false,false)
    self.effect:addTo(self.Panel_effect_show)
	self.effect:setPosition(self.Panel_effect_show:getContentSize().width/2 + 40,200)
	self.effect:setAnimation(0,"animation",true)
    self.effect:setScale(0.78)
end

function UIActivityWind:lookHero()
    local configid = self.data.rule[4].award[1].configid
    local heroId = g_tab("TAB_Item",configid,"u_ComposeID")[1]
    local heroData = LocalData.getHeroBaseInfo(heroId, 5)
	g_openDlgWithName("UIHandbook",DlgManager._tips,{single = true, selectRaceType = heroData.HeroRace, starMod = heroData, isHide = true, allDatas = {heroData}})
end
function UIActivityWind:getActExitTimes()
	for g,gmdata in pairs(ActivityCache.datacaches) do
		if gmdata.activityid == ActBase.ACTID1018  then
			return gmdata.endtime
		end
	end
	return 0
end
function UIActivityWind:drawUI()

    dump(self.data)
    self.progress = 0
    
    for i,v in ipairs(self.data.rule) do
        local item = self.panel[i]
        if self.panel[i] then
            local Text_mission = g_seekWidgetByName(self.panel[i],"Text_mission")
            local Panel_item = g_seekWidgetByName(self.panel[i],"Panel_item")
            local Image_get = g_seekWidgetByName(self.panel[i],"Image_get_1"):hide()
            local Button_go = g_seekWidgetByName(self.panel[i],"Button_go")
            local Text_go_get = g_seekWidgetByName(self.panel[i],"Text_go_get")
            local Button_get = g_seekWidgetByName(self.panel[i],"Button_get")

            self:delayFunc(function()
                if g_manager:find('UIActivityWind') then
                    local nitem = G_ItemAll:icon({configid = v.award[1].configid,netData = v.award[1]})
                    Panel_item:removeAllChildren()
                    Panel_item:addChild(nitem)
                    g_showItemTips(Panel_item,{configid = v.award[1].configid})
                end
            end,1)
            
            Text_mission:setString(v.describe)
            
            if v.progress >= v.condition[1] and v.rewardstatus == 0 and i == 3 then
                Button_go:hide()
                Button_get:show()
                self.progress = self.progress + 1
            elseif v.progress >= v.condition[1] and (i == 1 or i == 2) then   
                Button_go:hide()
                Button_get:hide()
                g_gray(Button_get)

                Image_get:show()
                self.progress = self.progress + 1 
            elseif    v.progress >= v.condition[1] and  v.rewardstatus > 0 and i == 3  then
                Button_go:hide()
                Button_get:hide()
                g_gray(Button_get)

                Image_get:show()
                dump("==========================")
                self.progress = self.progress + 1
            elseif  v.progress < v.condition[1] then
                Button_go:show()
                Button_get:hide()
            end
            Button_go.data = v
            Button_go.index = i
            Button_get.data = v
            Button_get.index = i
            UIBase:addTouchEventListenerWithType(Button_go,handler(self,self.goGet))
            UIBase:addTouchEventListenerWithType(Button_get,handler(self,self.goGet))
        end
    end

    self.Text_progress:setString(string.format( g_getStrById(1878),self.progress.."/".. 3 ))
    -- self.Text_time:setString()
    local configid = self.data.rule[4].award[1].configid
    local heroId = g_tab("TAB_Item",configid,"u_ComposeID")[1]
    local heroData = g_tab("TAB_Item",heroId)
    self.Text_tip:setString(string.format( g_getStrById(1881),heroData.s_Name ))

    local data = self.data.rule[4]
    if data.progress >= data.condition[1] and data.rewardstatus == 0 then
        self.Text_no_complete:setString(g_getStrById(126))
    elseif  data.progress < data.condition[1]   then
        self.Text_no_complete:setString(g_getStrById(150))
    elseif  data.rewardstatus > 0   then
        self.Text_no_complete:setString(g_getStrById(846))    
    end
    self.Button_core.data = data
    self.Button_core.index = 4
end

function UIActivityWind:goGet(sender)
    local data = sender.data
    dump(sender.data)
    if data.progress >= data.condition[1] and data.rewardstatus == 0 then
        local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
        reader.gmid = self.gmid
        reader.index = sender.data.index
        reader.count = 1
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
    elseif  data.progress < data.condition[1]   then
        local rule = self.data.rule
        self:close()
        if sender.index == 4 then
            if rule[1].rewardstatus == 0 then
                g_openDlgWithName("UIRechargeTitle",DlgManager._ui)
            elseif rule[3].rewardstatus == 0 then
                g_openDlgWithName("UIWelfareTitle",DlgManager._ui,{guide = true, activityid = 1009,picture = 2},9999)
            elseif rule[2].rewardstatus == 0 then
                g_openUIBySouceType(140)
            end
        else
            -- self:close()
        end
        if sender.index == 1 then
            -- g_openDlgWithName("UIHook",DlgManager._ui)
            g_openDlgWithName("UIRechargeTitle",DlgManager._ui)
            -- self:close()
            -- g_openUIBySouceType(141)
        elseif sender.index == 3 then
            -- g_openDlgWithName("UIWelfareTitle", DlgManager._ui, {guide = true, activityid = 1009,p}, 9999)    
            g_openDlgWithName("UIWelfareTitle",DlgManager._ui,{guide = true, activityid = 1009,picture = 2},9999)
        elseif sender.index == 2 then
            g_openUIBySouceType(220)
        end
        
        
    elseif  data.rewardstatus > 0   then

    end

    

end

function UIActivityWind:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then
		-- for i,v in ipairs(self.data.rule) do
			-- if v.index == reader.index then
				self.data.rule[reader.index].rewardstatus = reader.rewardstatus
				self:drawUI()
			-- 	break
			-- end
		-- end
	end
end

function UIActivityWind:update( )
    -- self.Text_time:setString(g_getStrById(1327).. g_getLeaveTimeH(self.data.endtime - os.time()))
    if not self.time then
        self.time =  g_createRichLabelByCopy(self.Text_time,"",OUTLINE_FLAG)
    end
    self.time:setString(string.format(g_getStrById(3128),g_getLeaveTimeH(self.data.endtime - g_server_time  + g_init_zone_time)))
end

return UIActivityWind