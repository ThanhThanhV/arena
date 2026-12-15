local UICall = class("UICall",UIBase)

function UICall:onInit()
    self.csbPath = "res/ccs/UICall.csb"
    self:createNode()
    self.direction = self._args.direction or 2
    self.index = 2
    self.panel_table = {}
    self.call_btn = {}
    self.data = table.clone(g_tabSrc("TAB_WildCatch"))
    table.sort( self.data,function(a,b)
        return a.Sort<b.Sort
    end )
    if GAME_NAME == "xiyou" then
        if g_manager:find("UIMainHome") then
            g_manager:find("UIMainHome"):hide()
        end

        self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
        self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.Recharge))

        self.Text_times_high = g_seekWidgetByName(self._root,"Text_times_high")
        self.Text_times = g_seekWidgetByName(self._root,"Text_times")

    end
    -- dump(self.data)
    self.isAction = false
    self.Image_highback = g_seekWidgetByName(self._root,"Image_highback")
    self.Button_close = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Button_call_one = g_seekWidgetByName(self._root,"Button_call_one",handler(self,self.callOne))
    self.Button_call_ten = g_seekWidgetByName(self._root,"Button_call_ten",handler(self,self.callTen))
    self.Imaget_call_one_bg = g_seekWidgetByName(self._root,"Imaget_call_one_bg")
    self.Imaget_call_ten_bg = g_seekWidgetByName(self._root,"Imaget_call_ten_bg")
    self.Image_expends_icon_ten = g_seekWidgetByName(self.Imaget_call_ten_bg,"Image_expends_icon")
    self.Image_expends_icon_one = g_seekWidgetByName(self.Imaget_call_one_bg,"Image_expends_icon")
    self.Image_expends_icon = g_seekWidgetByName(self._root,"Image_expends_icon")
    self.Text_cost_num_ten = g_seekWidgetByName(self.Imaget_call_ten_bg,"Text_cost_num")
    self.Text_cost_num_one = g_seekWidgetByName(self.Imaget_call_one_bg,"Text_cost_num")
    self.Panel_first_reward = g_seekWidgetByName(self._root,"Panel_first_reward")
    self.Text_expends_num = g_seekWidgetByName(self._root,"Text_expends_num")
    self.Button_recommend = g_seekWidgetByName(self._root,"Button_recommend",handler(self,self.recommend))
    self.Panel_effect_black = g_seekWidgetByName(self._root,"Panel_effect_black")
    self.Button_box = g_seekWidgetByName(self._root,"Button_box",handler(self,self.clickBox))
    self.Text_rate = g_seekWidgetByName(self._root,"Text_rate")
    self.proess = g_player.catch_score
    self.Button_mark = g_seekWidgetByName(self._root,"Button_mark",handler(self,self.help))
    self.Imaget_call_one_show = g_seekWidgetByName(self._root,"Imaget_call_one_show")
    self.ListView_choose = g_seekWidgetByName(self._root,"ListView_choose")
    self.Panel_call = g_seekWidgetByName(self._root,"Panel_call")
    self.Image_sale = g_seekWidgetByName(self._root,"Image_sale")
    self.Image_boxfull = g_seekWidgetByName(self._root,"Image_boxfull")
    self.Image_box = g_seekWidgetByName(self._root,"Image_box")
    self.Panel_box_effect = g_seekWidgetByName(self._root,"Panel_box_effect")
    self.Text_first_reward_des_1 = g_seekWidgetByName(self._root,"Text_first_reward_des_1")
    self.Text_first_reward_des_2 = g_seekWidgetByName(self._root,"Text_first_reward_des_2")
     self.Text_first_hero_star = g_seekWidgetByName(self._root,"Text_first_hero_star")
    self.Text_first_reward_times = g_seekWidgetByName(self._root,"Text_first_reward_times")

    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
        self.Text_first_reward_des_1:setString(string.format(g_getStrById(840),10))
        self.Text_first_reward_des_2:setString(string.format(g_getStrById(841),5))
        if g_language == "en" then
        else
            self.Text_first_reward_times:hide()
            self.Text_first_hero_star:hide()
        end
        

    end
    self.isJump = false
    -- self.nodes.Button_gift:hide()
	if GAME_NAME == "xiyou" then
	else
    	self.Button_gift = g_seekWidgetByName(self._root,"Button_gift",handler(self,self.openActivityGift)):hide()
	end

    dump(GameUserDefault.getString(g_player.id.."callAction"))
    if GameUserDefault.getString(g_player.id.."callAction") ~= "" and GameUserDefault.getString(g_player.id.."callAction") == "1" then
        self.isJump = true
    end
    self.CheckBox_jump = g_seekWidgetByName(self._root,"CheckBox_jump",handler(self,self.jumpAction))
    self.CheckBox_jump:setSelected(self.isJump)
    self.Image_call_title = g_seekWidgetByName(self._root,"Image_call_title")
    
    if GAME_NAME == "xiyou" then
        self.circleBar = g_createCircleLoadingBar(self.Image_boxfull,"res/icon/UIMain/big_circle_process2","res/icon/UIMain/big_circle_process1")
    else
        self.circleBar = g_createCircleLoadingBar(self.Image_boxfull,"res/icon/UIMain/circle_process","res/icon/UIMain/circle_bg")
    end
    self:setBoxProess()

    self:updateRate()
    -- 
    self:setListView()
    -- self:listViewListener()
    -- self:updateBtns()
    self.call_1 = nil
    self.call_2 = nil
    self.tenCall = {}
    self.callIndex = 0
    self.time1 = g_player.normal_free_time +self.data[1].FreeGive
    self.time2 = g_player.senior_free_time + self.data[3].FreeGive
    -- NetWorkManager.sendMsg(msg_pb.MSGID_HERO_ACCRUED_CATCH_REQ)
    -- self.data[5].FreeGive
    -- self.data[3].FreeGive
    -- dump(self.time2-g_now_time(),"self.time2-g_now_time()")
    -- dump(self.time1-g_now_time(),"self.time2-g_now_time()")
    self.Panel_effect = g_seekWidgetByName(self._root,"Panel_effect")

    if g_is_ios_check then
        self.effect  = GameEffect.createEffect(self,4,119,nil,nil,false)
        self.effect:addTo(self.Panel_effect)
        self.effect:setPosition(self.Panel_effect:getContentSize().width/2,self.Panel_effect:getContentSize().height/10)
        self.effect:setAnimation(0,"holdon",true)
    else
        self.effect  = GameEffect.createEffect(self,4,1,nil,function (  )        
            if GAME_NAME == "xiyou" then
                
            else
                self.effect:setAnimation(0,"holdon",true)
            end
        end,false,false)
        self.effect:addTo(self.Panel_effect)
        self.effect:setPosition(self.Panel_effect:getContentSize().width/2,-self.Panel_effect:getContentSize().height/5*1)
        if GAME_NAME == "xiyou" then
              self.effect:setAnimation(0,"animation",true)
        else
                self.effect:setAnimation(0,"introPage",false)
        end
    end
    g_price_sell2off(self.nodes.Text_sale, 9)
   
    -- if self.direction then
    --     self:panelAction(self.direction)
    -- end

    local effect1  = GameEffect.createEffect(self,4,86,nil,nil,false,false)
    effect1:addTo(self.Panel_effect_black)
    effect1:setPosition(self.Panel_effect_black:getContentSize().width/2,0)
    effect1:setAnimation(0,"animation",true)


    self.Text_1 = g_seekWidgetByName(self._root,"Text_1")

    self.textDes = {
        1574,1576,1575
    }

    self.images = {
        "ui_call_10.png","ui_call_11.png","ui_call_9.png"
    }
    if GAME_NAME == "xiyou" then
        self.images = {
            "ui_call_6.png","ui_call_7.png","ui_call_8.png"
        }
    end
    self.isFrist = true
    self:changeCall({index = self.direction})
    self:addReddot(self.__cname, self.nodes.Button_select, -3, -3, PlayerCache.reddotCallNormal, 1)
    self:addReddot(self.__cname, self.nodes.Button_select_high, -3, -3, PlayerCache.reddotCallSenior, 1)
    self:addReddot(self.__cname, self.Button_box, -6, -6, PlayerCache.reddotCallBoxrate, 3)
    AudioUtils.playEffect('callcharacter')

    self:showCallActivity()
    self:showReddot()
end

function UICall:Recharge( )
    --todo 充值界面
    -- g_showTipsById(161)
    self:close()
    if g_player.lv < g_tab("TAB_GlobleValue",10142,"Value") then
        -- g_showListTips()
        g_openTips(string.format( g_getStrById(1865),g_tab("TAB_GlobleValue",10142,"Value") ))
        return 
    end
    g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3},9999)
end


function UICall:showCallActivity( ... )
    -- Button_gift
    if ActivityCache.getActivityDesp(ActBase.ACTID1026, 2).LvOpen > g_player.lv then
        return 
    end
    self.activitydata = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1026, 2)
    if self.activitydata then
        self.nodes.Button_gift:show()
        self:addReddot(self.__cname, self.nodes.Button_gift, -16, -16, ActivityCache.reddotActivityidExtraCall, 3)
    end
end

function UICall:openActivityGift()
    self:showReddot()
    g_openDlgWithName("UIActivityExtraCall",DlgManager._window,{data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1026, 2)})
end

function UICall:jumpAction()
    self.isJump = not self.isJump

    if self.isJump then
        GameUserDefault.setString(g_player.id.."callAction","1")
    else
        GameUserDefault.setString(g_player.id.."callAction","0")    
    end
end

function UICall:callOne()
    -- g_openDlgWithName("UIObtain",nil,{_type = 1})
    print(self.index)
    if #HeroCache.heroInfo + 1 > g_player.maxHeros then
        -- g_showTipsById(895)
        g_openDlgWithName("UISureAgain"):setData( g_getStrById(3332) , function( ... )
               g_openUIBySouceType(185)
        end,nil,2)
        return 
    end
    if self.index == 1 then

        if self.time1-g_now_time() <= 0 then
            print("===============")
        else
            if ItemCache.getItemCount(1002) <1 then
                g_showItemNotEnough(1002)
                -- g_showFloatText(string.format( g_getStrById(312),g_tab("TAB_Item",1002,"s_Name") ))
                return 
            end
        end

        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_NORMAL_CATCH_REQ)
    elseif  self.index == 2 then
        -- local reader = hero_pb.MSG_HERO_SENIOR_CATCH_REQ()
        local num = 0
        if g_server_time >= self.time2 then
            num = 0
        else
            num = 1 
        end
        -- reader.guidid = 0
        -- reader.guidid2 = 0
        if ItemCache.getItemCount(1003) < num then
            if ItemCache.getItemCount(8002) < 220 then
                g_showItemNotEnough(8002)
                return 
            else
                g_openDlgWithNameMore("UISureAgain"):setData(string.format( g_getStrById(1626), 8002,220,g_getBigNumString(ItemCache.getItemCount(8002)),"","1"),function ()
                    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_SENIOR_CATCH_REQ) 
                end,nil,1,nil,nil, 989898989)  
            end   
        else
            NetWorkManager.sendMsg(msg_pb.MSGID_HERO_SENIOR_CATCH_REQ)    
        end
    elseif self.index == 3 then
        if ItemCache.getItemCount(8027) <100 then
            g_showItemNotEnough(8027)
            -- g_showFloatText(string.format( g_getStrById(312),g_tab("TAB_Item",8027,"s_Name") ))
            return 
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_FRIEND_SINGLE_REQ)
    end
end

function UICall:callTen()
    -- g_openDlgWithName("UIObtain",nil,{_type = 10})
    -- print(self.index)
    if #HeroCache.heroInfo + 10 > g_player.maxHeros then
        -- g_showTipsById(895)
        g_openDlgWithName("UISureAgain"):setData( g_getStrById(3332) , function( ... )
               g_openUIBySouceType(185)
        end,nil,2)
        return 
    end
    if self.index == 1 then
        if ItemCache.getItemCount(1002) <10 then
            g_showItemNotEnough(1002)
            -- g_showFloatText(string.format( g_getStrById(312),g_tab("TAB_Item",1022,"s_Name") ))
            return 
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_NORMAL_CONTINUITY_REQ)
    elseif  self.index == 2 then
        if ItemCache.getItemCount(1003) < 10 then
            if ItemCache.getItemCount(1003) >1 then
                g_openDlgWithNameMore("UISureAgain"):setData(string.format( g_getStrById(2181), 8002,(10 - ItemCache.getItemCount(1003))*self.data[self.index*2].u_Instead[2]),function ()
                    if ItemCache.getItemCount(8002) < (10 - ItemCache.getItemCount(1003))*self.data[self.index*2].u_Instead[2] then
                        g_showItemNotEnough(8002)
                        return 
                    else
                        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_CONTINUITY_CATCH_REQ) 
                    end
                end,nil,1,nil,nil, 989898989)  
            else
                if ItemCache.getItemCount(8002) < 2000 then
                    g_showItemNotEnough(8002)
                    -- g_showFloatText(string.format( g_getStrById(312),g_tab("TAB_Item",8002,"s_Name") ))
                    return 
                else
                    g_openDlgWithNameMore("UISureAgain"):setData(string.format( g_getStrById(1626), 8002,2000,g_getBigNumString(ItemCache.getItemCount(8002)),"","10"),function ()
                        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_CONTINUITY_CATCH_REQ) 
                    end,nil,1,nil,nil, 989898989)     
                end   
            end
             
        else
            NetWorkManager.sendMsg(msg_pb.MSGID_HERO_CONTINUITY_CATCH_REQ)
        end  
        
        
    elseif self.index == 3 then
        if ItemCache.getItemCount(8027) <1000 then
            g_showItemNotEnough(8027)
            -- g_showFloatText(string.format( g_getStrById(312),g_tab("TAB_Item",8027,"s_Name") ))
            return 
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_FRIEND_CONTINUITY_REQ)
    end
end

function UICall:onMessage(msgId, reader)
    
    self:setBoxProess()
    --普通1
    self.proess = g_player.catch_score
    self.time1 = g_player.normal_free_time +self.data[1].FreeGive
    self.time2 = g_player.senior_free_time + self.data[3].FreeGive
    if msgId == msg_pb.MSGID_HERO_NORMAL_CATCH_RESP then
        print(msgId,"_________",#reader.award)
        printLog(reader.award)
        if reader.returncode == 0 then
            self:openGetHeroOne(reader.award)
        else
            -- g_showTipsById(reader.returncode)     
        end
        -- self:showReddot()
    --普通10    
    elseif msgId == msg_pb.MSGID_HERO_NORMAL_CONTINUITY_RESP then
        if reader.returncode == 0 then
            self:openGetHeroTen(reader.award)
        else
            -- g_showTipsById(reader.returncode)    
        end 
        -- self:showReddot()
    --高级1
    elseif msgId == msg_pb.MSGID_HERO_SENIOR_CATCH_RESP then
        printLog(reader)
        if reader.returncode == 0 then
            self:openGetHeroOne(reader.award)
        else
            -- g_showTipsById(reader.returncode)    
        end 
        -- self:showReddot()
    --高级10    
    elseif msgId == msg_pb.MSGID_HERO_CONTINUITY_CATCH_RESP then
        if reader.returncode == 0 then
            self:openGetHeroTen(reader.award)
        else
            -- g_showTipsById(reader.returncode)    
        end 
        -- self:showReddot()
    --好友1    
    elseif msgId == msg_pb.MSGID_HERO_FRIEND_SINGLE_RESP then
        if reader.returncode == 0 then
            self:openGetHeroOne(reader.award)
        else
            g_showTipsById(reader.returncode)    
        end 
    --好友10    
    elseif msgId == msg_pb.MSGID_HERO_FRIEND_CONTINUITY_RESP then
        if reader.returncode == 0 then
            self:openGetHeroTen(reader.award)
        else
            -- g_showTipsById(reader.returncode)    
        end
    elseif msgId == msg_pb.MSGID_HERO_ACCRUED_CATCH_RESP then
        if reader.returncode == 0 then
            self.Panel_box_effect:removeAllChildren()
        end
    elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
        if GAME_NAME == "xiyou" then
            self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        end
    end
end

function UICall:openGetHeroOne(data)
    if GAME_NAME == "xiyou" then
        -- g_award({award = data})
        local configid 
        for i,v in pairs(data) do
            if v.configid then
                configid = v.configid
            end
                    
        end
        g_openDlgWithName("UICallShow",nil,{heroconfigIds = {configid},callType = 1,callIndex = self.index})
    else
        local configid 
        for i,v in pairs(data) do
            if v.configid then
                configid = v.configid
            end
                    
        end
        dump(configid)
        if not configid then
            g_openTips("抽取为空")
            return 
        end
        print("========================configid",configid)
        self:changeBackground(self.index)
        g_openDlgWithName("UIObtain",nil,{index= self.index,_type = 1,configid = {configid}})
        if condition then
            -- body
        end
        if GameUserDefault.getString(g_player.id.."callAction") ~= "" and GameUserDefault.getString(g_player.id.."callAction") == "1" then
        else
            g_closeDlgWithName("UIWeakGuide")
        end
    end
end

function UICall:openGetHeroTen(data)
    if GAME_NAME == "xiyou" then
        -- g_award({award = data})
        self.tenCall = {}
        local configid 
        for i,v in pairs(data) do
            if v.configid then
                configid = v.configid
                table.insert( self.tenCall,configid )
            end
                    
        end

        g_openDlgWithName("UICallShow",nil,{heroconfigIds = self.tenCall,callType = 2 ,callIndex = self.index})
    else
        local configid 
        for i,v in pairs(data) do
            if v.configid then
                configid = v.configid
                table.insert( self.tenCall,configid )
            end
                    
        end
        dump(configid)
        if  #self.tenCall ~= 10 then
            g_openTips("抽取的数目没有10个")
            return 
        end
        self:changeBackground(self.index)
        -- dump(self.tenCall)
        -- if self.callIndex == 10 then
            local random_array = function(arr)
                local tmp, index
                for i=1, #arr-1 do
                    index = math.random(i, #arr)
                    if i ~= index then
                        tmp = arr[index]
                        arr[index] = arr[i]
                        arr[i] = tmp
                    end
                end
                return arr
            end

            g_openDlgWithName("UIObtain",nil,{index= self.index,_type = 10,configid = random_array(self.tenCall)})
            self.tenCall = {}
        -- end
        -- 
    end
end

function UICall:setListView()

    self.Button_select = g_seekWidgetByName(self._root,"Button_select",handler(self,self.changeCall),nil,1.0)
    self.Button_select.index = 1
    self.Button_select_high = g_seekWidgetByName(self._root,"Button_select_high",handler(self,self.changeCall),nil,1.0)
    self.Button_select_high.index = 2
    self.Button_select_friend = g_seekWidgetByName(self._root,"Button_select_friend",handler(self,self.changeCall),nil,1.0)
    self.Button_select_friend.index = 3


    self.btns = {
        self.Button_select,self.Button_select_high,self.Button_select_friend
    }
    self.texts = {
        g_seekWidgetByName(self._root,"Text_nomel_call"),
        g_seekWidgetByName(self._root,"Text_high_call"),
        g_seekWidgetByName(self._root,"Text_friend_call")
    }
end

function UICall:setBoxProess(  )
    self.Image_box:show()
    if self.proess >= g_tab("TAB_GlobleValue",359,"Value")   then
        self.Panel_box_effect:removeAllChildren()
        self.Image_box:hide()
        local effect  = GameEffect.createEffect(self,4,115,nil,nil,false,false)
        effect:addTo(self.Panel_box_effect)
        effect:setPosition(self.Panel_box_effect:getContentSize().width/2,self.Panel_box_effect:getContentSize().height/2)
        effect:setAnimation(0,"animation",true)
    end
	self.circleBar:setPercentage(100*self.proess/g_tab("TAB_GlobleValue",359,"Value"))
	
	self.Text_rate:setString(self.proess .."/".. g_tab("TAB_GlobleValue",359,"Value"))
		
end

function UICall:changeCall(sender)

    if self.isFrist then
    else
        if self.index == sender.index then
            return 
        end
    end
    local index = sender.index
    self:changeBackground(index)
    
    self.index = index
    self:updatebtns()

    

    local frame = cc.SpriteFrameCache:getInstance():getSpriteFrame(self.images[self.index])
    if not frame then
        display.loadSpriteFrames("res/plist/UICall.plist","res/plist/UICall.png")
    end

    self.Image_call_title:loadTexture(self.images[self.index],1)
    if self.destext then
        self.destext:removeFromParent()
        self.destext = nil
    end
    self.destext = g_createRichLabelByCopy(self.Text_1,g_getStrById(self.textDes[self.index]))
end

function UICall:updatebtns( ... )
    for i,v in ipairs(self.btns) do
        if i == self.index then
            v:setBright(false)
            self.texts[i]:setColor(cc.c3b(113,49,11 ))
        else
            v:setBright(true)
            self.texts[i]:setColor(cc.c3b(242,226,176 ))
           
		end
        if GAME_NAME == "xiyou" then
            self.texts[i]:setColor(cc.c3b(255,255,255 ))
        end
    end
end

function UICall:help()
    --todo openHelp
    g_openDlgWithName("UICallTips")
end

function UICall:clickBox()
    local canCall = true
    print(self.proess,g_tab("TAB_GlobleValue",359,"Value"))
    if self.proess < g_tab("TAB_GlobleValue",359,"Value")   then
        canCall = false
    end
    self:showReddot()
    g_openDlgWithName("UICallKeep",nil,{canCall})
end

function UICall:recommend()
    --TODO 打开推荐阵容
    -- g_showFloatText(161)
    g_openDlgWithName("UIStrongerRefer",DlgManager._ui)
end

function UICall:updateRate()
    -- self.Text_rate:setString(0)
end

function UICall:update()
    
    if self.time2-g_now_time() < 0 then
        g_seekWidgetByName(self._root,"Text_times_high"):setString(g_getStrById(120)) 
        g_seekWidgetByName(self._root,"Text_times_high"):hide()
        if self.index == 2 then
            self.Text_cost_num_one:setString(g_getStrById(120))
            self.Image_expends_icon_one:hide()
            self.Imaget_call_one_show:hide()

        end
    else
        if self.index == 2 then
            self.Imaget_call_one_show:show()

        end
        g_seekWidgetByName(self._root,"Text_times_high"):show()
        if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
            g_seekWidgetByName(self._root,"Text_times_high"):setString(g_getStrById(134) .. self:getLeaveTimeH(self.time2-g_now_time(),2)) 
        else
            g_seekWidgetByName(self._root,"Text_times_high"):setString(self:getLeaveTimeH(self.time2-g_now_time(),2)..g_getStrById(134)) 
        end
    end

    if self.time1-g_now_time() < 0 then
        g_seekWidgetByName(self._root,"Text_times"):setString(g_getStrById(120)) 
        g_seekWidgetByName(self._root,"Text_times"):hide()
        if self.index == 1 then
            self.Text_cost_num_one:setString(g_getStrById(120))
            self.Image_expends_icon_one:hide()
            self.Imaget_call_one_show:hide()

        end
        
    else
        if self.index == 1 then
            self.Imaget_call_one_show:show()

        end
        g_seekWidgetByName(self._root,"Text_times"):show()
        if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
            g_seekWidgetByName(self._root,"Text_times"):setString(g_getStrById(134) .. self:getLeaveTimeH(self.time1+g_init_zone_time-g_now_time(),1)) 
        else
            g_seekWidgetByName(self._root,"Text_times"):setString(self:getLeaveTimeH(self.time1+g_init_zone_time-g_now_time(),1)..g_getStrById(134)) 
        end
    end
    if GAME_NAME == "xiyou" then
        if self.index == 1 then
            self.Text_times_high:hide()
            self.Text_times:show()
        else
            self.Text_times:hide()
            self.Text_times_high:show()
        end
    end
end



function UICall:getLeaveTimeH(leaveSecond,index)
	local newHour = math.floor(leaveSecond/3600)
	local newMin = math.floor(leaveSecond%3600/60)
	local newSecond = leaveSecond%60

	

    local str = string.format("%02d:%02d:%02d",newHour,newMin,newSecond)
    -- g_seekWidgetByName(self._root,"call_2"):show()
    -- g_seekWidgetByName(self._root,"call_1"):show()
    if leaveSecond < 0 then
        -- if index == 2 then
        --     g_seekWidgetByName(self._root,"call_2"):hide()
        -- end
        -- if index == 1 then
        --     g_seekWidgetByName(self._root,"call_1"):hide()
        -- end
		str = g_getStrById(120)
	end
	return str
end

function UICall:changeBackground(index)
    -- g_loadTextureByCode(self.Image_highback,"res/images/UICall/call_bg_"..self.data[index*2].Icon..".png")
    if not index then
        index = self.index
    end
    self.Panel_effect_black:hide()
    self.Image_sale:hide()
    if index==2 then
        if not g_is_ios_check then
            self.effect:setSkin("pf_3")
        end
        self.Panel_effect_black:show()

        self.Image_expends_icon_one:show()
        if ItemCache.getItemCount(1003) >=1 then
            g_loadTextureByCode(self.Image_expends_icon_one,"res/icon/Item/item_".."1003"..".png",self)
            self.Text_cost_num_one:setString(self.data[index*2 -1].u_ItemId[2])
        else
            g_loadTextureByCode(self.Image_expends_icon_one,"res/icon/Item/item_".."8002"..".png",self)
            self.Text_cost_num_one:setString(self.data[index*2 -1].u_Instead[2])  
        end
        if ItemCache.getItemCount(1003) >=10 then
            g_loadTextureByCode(self.Image_expends_icon_ten,"res/icon/Item/item_".."1003"..".png",self)
            self.Text_cost_num_ten:setString(self.data[index*2].u_ItemId[2])
        else
            g_loadTextureByCode(self.Image_expends_icon_ten,"res/icon/Item/item_".."8002"..".png",self)
            
            self.Text_cost_num_ten:setString(self.data[index*2].u_Instead[2]*10)  
            self.Image_sale:show()
        end
        self.Panel_first_reward:show()
        -- g_seekWidgetByName(self.Panel_first_reward,"Text_first_reward_times"):setString(10-(g_player.accrued_catch_count%10))
        g_seekWidgetByName(self.Panel_first_reward,"Text_first_reward_times"):setString(10)
        self.Text_expends_num:setString(ItemCache.getItemCount(1003))
        g_loadTextureByCode(self.Image_expends_icon,"res/icon/Item/item_".."1003"..".png",self)
        g_showItemTips(self.Image_expends_icon,{configid = 1003})
    elseif index == 1 then
        if not g_is_ios_check then
            self.effect:setSkin("pf_2")
        end
        self.Image_expends_icon_one:show()
        self.Text_cost_num_ten:setString(self.data[index*2].u_ItemId[2])
        self.Text_cost_num_one:setString(self.data[index*2 -1].u_ItemId[2])

        local itemData = g_tab("TAB_Item",self.data[index*2 -1].u_ItemId[1])
        self.Text_expends_num:setString(ItemCache.getItemCount(1002))
        g_loadTextureByCode(self.Image_expends_icon_one,"res/icon/Item/item_".."1002"..".png",self)
        g_loadTextureByCode(self.Image_expends_icon_ten,"res/icon/Item/item_".."1002"..".png",self)
        g_loadTextureByCode(self.Image_expends_icon,"res/icon/Item/item_".."1002"..".png",self)
        self.Panel_first_reward:hide()
        g_showItemTips(self.Image_expends_icon,{configid = 1002})
    elseif index == 3 then
        if not g_is_ios_check then
            self.effect:setSkin("pf_1")
        end
        -- dump(self.data)
        self.Image_expends_icon_one:show()
        self.Text_cost_num_ten:setString(self.data[index*2].u_ItemId[2])
        self.Text_cost_num_one:setString(self.data[index*2 -1].u_ItemId[2])
        local itemData = g_tab("TAB_Item",self.data[index*2 -1].u_ItemId[1])
        g_loadTextureByCode(self.Image_expends_icon_one,"res/icon/Item/item_".. "8027" ..".png",self)
        g_loadTextureByCode(self.Image_expends_icon_ten,"res/icon/Item/item_".. "8027" ..".png",self)
        g_loadTextureByCode(self.Image_expends_icon,"res/icon/Item/item_".."8027"..".png",self)
        self.Text_expends_num:setString(ItemCache.getItemCount(8027))
        self.Panel_first_reward:hide()
        g_showItemTips(self.Image_expends_icon,{configid = 8027})
    end
    
end

function UICall:onExit( ... )
    if GAME_NAME == "xiyou" then
        if g_manager:find("UIMainHome") then
            g_manager:find("UIMainHome"):show()
        end
    end
end
return UICall