local UIThreeWaysWin = class('UIThreeWaysWin', UIBase)

function UIThreeWaysWin:onInit()
    self.csbPath = 'res/ccs/UIThreeWaysWin.csb'
    self:createNode()
    self.battleData = self._args.battleData
    local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_2",false)
    effect:addTo(self.nodes.Panel_win_effect)
    
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))


    g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.nodes.Text_back:setString(g_getStrById(4586))
    g_seekWidgetByName(self._root,"Button_sure",handler(self,self.backPlay))
    g_seekWidgetByName(self._root,"Button_data",handler(self,self.notes))
    dump(self._args.star_award)
    printLog(self._args.award)
    local award = {}
    local award2 = {}
    if self._args.star_award and #self._args.star_award ~= 0 then
        for i,v in ipairs(self._args.star_award) do
            table.insert(award,v)
        end
        for i,v in ipairs(self._args.award) do
            table.insert(award,v)
        end
        -- award = self:merge(award)
        award2 = self:getallReward({ award = award })
        g_centerDrawAward(award2.award,self.nodes.ListView_reward,self.nodes.Panel_item)
    else    
        if self._args.award then
            -- award = self:merge(self._args.award)
            award2 = self:getallReward({ award = self._args.award })
            g_centerDrawAward(award2.award,self.nodes.ListView_reward,self.nodes.Panel_item)
        end
    end     
    AudioUtils.playEffect("ui_getgoodsmall")
    self.nodes.Text_fight_fun:setString(g_getStrById(4365)..":"..ThreeWaysCache.battleData.s_Name)
   
end
function UIThreeWaysWin:merge( data )
    for i, v in ipairs(data) do
        printLog(v)
    end
    local function generateIndex( ty )
        assert(type(ty) == "number")
        -- assert(type(id) == "number")
        return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v.configid )
        local p = temp[index]
        if p then
            local re = tempx[p]
            re.count = re.count + v.count
        else
            table.insert(tempx,{ configid = v.configid, count = v.count})
            pos = pos + 1
            temp[index] = pos
        end
    end
    dump(tempx)
    return tempx
end
function UIThreeWaysWin:notes()
    g_openDlgWithName("UIFightData",DlgManager._tips,{notes = self._args.battleData.notes,leftName = self._args.leftName,rightName = self._args.rightName,battledata = self._args.battleData})
end
function UIThreeWaysWin:backPlay()
    if g_manager:find("UIThreeWays") then
        self:close()
    else
        --todo 跳转
        g_openUIBySouceType(358)
    end 
end

function UIThreeWaysWin:onExit()
    if g_manager:find("UIThreeWays") and ThreeWaysCache.battleData.SupportID then
        local curMaxStar = ThreeWaysCache.getBossMaxStar(ThreeWaysCache.battleData.Module).boss_star
        local MaxCount = 0
        for i,v in ipairs(g_tabSrc("TAB_StoneOceanBuff")) do
            for _i,_v in ipairs(ThreeWaysCache.battleData.u_AddBuff) do
                if v.AttType == _v and MaxCount < #v.u_StarSkill then
                    MaxCount = #v.u_StarSkill
                end
            end
        end
        if curMaxStar < MaxCount * ThreeWaysCache.battleData.MaxCount then
            g_manager:find("UIThreeWays"):setShowStr(2)
        end
    end
end

function UIThreeWaysWin:getallReward(reader)
    for i, v in ipairs(reader.award) do
        printLog(v)
    end
    local data = {}
    data.award = {}
    local count = 1
    for i, v in ipairs(reader.award) do
        if data.award then
            local isHave = false
            for _i, _v in ipairs(data.award) do
                if v.configid == _v.configid then
                    _v.count = _v.count + v.count
                    isHave = true
                end
            end
            if not isHave then
                if not data.award[count] then
                    data.award[count] = {}
                end
                data.award[count].id = v.id
                data.award[count].configid = v.configid
                data.award[count].count = v.count
                -- data.award[count].award_type = v.award_type
                count = count + 1
            end
        else
            if not data.award[count] then
                data.award[count] = {}
            end
            data.award[count].id = v.id
            data.award[count].configid = v.configid
            data.award[count].count = v.count
            -- data.award[count].award_type = v.award_type
            count = count + 1
        end
    end
    dump(data)
    return data
end


return UIThreeWaysWin   