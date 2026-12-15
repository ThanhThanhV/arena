local UISupremePeakTop = class("UISupremePeakTop",UIBase)

function UISupremePeakTop:onInit()
	self.csbPath = "res/ccs/UISupremePeakTop.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_161.png",self)
    self.heroPanel = {}
    for i=1,3 do
        local panel = g_seekWidgetByName(self._root,"Panel_hero_"..i)
        table.insert( self.heroPanel,panel )
    end
    -- NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_INIT_REQ)
    -- self:drawHero()
    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_LEGEND_REQ)

end


function UISupremePeakTop:drawHero()
    for i,v in ipairs(self.heroPanel) do
        local data = TopCompetitionCache.RankRecord[i]
        dump(data)
        local panel = g_seekWidgetByName(v,"Panel_hero")
        local Text_hero_name = g_seekWidgetByName(v,"Text_hero_name")
        local Button_click = g_seekWidgetByName(v,"Button_click",handler(self,self.click))
        local Text_guild_name = g_seekWidgetByName(v,"Text_guild_name")
        local Text_click = g_seekWidgetByName(v,"Text_click")
        local Image_bg = g_seekWidgetByName(v,"Image_bg"):hide()
        if data then
        
            local effect = GameEffect.createEffect(self,0, g_Modelid(data.modelid), nil, nil, false, true)
            effect:setScale(0.5)
            effect:setPosition(cc.p(panel:getContentSize().width / 2, 0))
            effect:setAnimation(0,"holdon",true)
            effect:addTo(panel)

            Text_hero_name:setString(string.format('[%s]%s', data.servername, data.name))
            g_setLabelScale(Text_hero_name)
            if g_isFinishByIndex(TopCompetitionCache.thumbsmark, data.rank) then
                g_gray(Button_click)
            end
            -- if v.playerid == ZoneCache.actorid then
            --     g_gray(Button_click)
            -- end
            Button_click.data = data
            Button_click.index = i
            -- if data.factionid == 0 then
            --     Text_guild_name:setString("")
            -- else
                Text_guild_name:setString(data.factionname)
            -- end
            Text_click:setString(data.fabulousnum)
        else
            Button_click:hide()
            Text_hero_name:hide()
            Image_bg:show()
            Text_guild_name:hide()
        end

    end
end

function UISupremePeakTop:click(sender)
    
    local data = sender.data
    -- if data.playerid == ZoneCache.actorid then
    --     g_showTipsById(1185)
    --     return 
    -- end
    self.clickBtn = sender
    self.index = sender.index
    local reader = topcompetition_pb.MSG_TOPCOMPETITION_THUMBS_REQ()
    reader.rank = sender.data.rank
    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_THUMBS_REQ,reader)
end

function UISupremePeakTop:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_TOPCOMPETITION_THUMBS_RESP then
        if reader.returncode == 0 then
            -- printLog(reader)
            -- print("=======")
            -- for k,v in pairs(DlgManager.uiTables) do
            --     if v    then
            --         print(v.__cname)
            --     end
            -- end
            
            local d = nil
            for i,v in ipairs(TopCompetitionCache.RankRecord) do
                if v.rank == reader.rank  then
                    v.fabulousnum = v.fabulousnum + 1
                    d = v
                end
            end
           
           
            local Text_click = g_seekWidgetByName(self.clickBtn,"Text_click")
            Text_click:setString(d.fabulousnum)
            g_gray(self.clickBtn)
            -- g_award(reader)
            for i,v in ipairs(reader.award) do
                local str = string.format( g_getStrById(1564),v.configid,v.count )
                g_showListTips(str,2)
            end
        end
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_LEGEND_RESP then
        if    reader.returncode == 0 then
            self:drawHero()
        end    
    end
end


return UISupremePeakTop