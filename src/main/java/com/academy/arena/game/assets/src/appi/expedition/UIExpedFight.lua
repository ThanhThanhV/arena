local UIExpedFight = class("UIExpedFight",UIBase)

function UIExpedFight:onInit()
    self.csbPath = 'res/ccs/UIExpedFight.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_64.png",self)
    self.block = self._args.block
    for i,v in ipairs(ExpeditionCache.blocks) do
        if v.blockid == self.block.blockid then
            self.blockdta = v
        end
    end
    self.nodes.Text_no:hide()

    if self.blockdta.canjump ~= 1 then
        self.nodes.CheckBox_1:hide()
        self.nodes.Text_jump:hide()
    else
        self.selecting = true
    end

    self:addTouchEventListenerWithType(self.nodes.Button_team, handler(self, self.touchHandler))
    self:addTouchEventListenerWithType(self.nodes.Button_fight, handler(self, self.touchHandler))
    self:addTouchEventListenerWithType(self.nodes.CheckBox_1, handler(self, self.touchHandler))

    NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_ASSISTANCE_LIST_REQ)
    NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_HERO_LIST_REQ)
end

function UIExpedFight:touchHandler(sender)
    if sender == self.nodes.Button_team then
        g_openDlgWithNameMore("UILine",DlgManager._ui,{
            _type = GameConst.FIGHT_TYPE_14001,
            line_type = 22,
            blockid = self.block.blockid,
            Monsterid = g_tab('TAB_ExpeditionEvent', self.block.type, 'u_Param')[1],
            selecting = self.selecting
        })
        self:close()
    elseif sender == self.nodes.Button_fight then
        if self.selecting then
            if self.nodes.Text_no:isVisible() then
                g_openDlgWithNameMore("UILine",DlgManager._ui,{
                    _type = GameConst.FIGHT_TYPE_14001,
                    line_type = 22,
                    blockid = self.block.blockid,
                    Monsterid = g_tab('TAB_ExpeditionEvent', self.block.type, 'u_Param')[1],
                    selecting = self.selecting
                })
                self:close()
            else
                local reader = expedition_pb.MSG_EXPEDITION_CHALLENGE_REQ()
                reader.blockid = self.block.blockid
                NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_CHALLENGE_REQ, reader)
            end
        else
            g_openDlgWithNameMore("UILine",DlgManager._ui,{
                _type = GameConst.FIGHT_TYPE_14001,
                line_type = 22,
                blockid = self.block.blockid,
                Monsterid = g_tab('TAB_ExpeditionEvent', self.block.type, 'u_Param')[1]
            }):changeFunc()
            self:close()
        end
    elseif sender == self.nodes.CheckBox_1 then
        self.selecting = not self.selecting
        self:delayFunc(function ()
            self.nodes.CheckBox_1:setSelected(self.selecting)
        end)
    end
end

function UIExpedFight:showBattleInfo()
    local heroids = table.clone(g_player.lineups[22][1].heroid)
    table.insert(heroids, g_player.lineups[22][1].relieferid)
    for i,v in ipairs(heroids) do
        if v > 0  then
            local herodata = HeroCache.getHeroInfo(v, GameConst.FIGHT_TYPE_14001)
            if herodata then
                local Panel_hero_fight = self.nodes.Panel_hero_fight:clone()
                local Image_dead = g_seekWidgetByName(Panel_hero_fight, 'Image_dead'):hide()
                local LoadingBar_hp = g_seekWidgetByName(Panel_hero_fight, 'LoadingBar_hp')
                local Panel_heroicon = g_seekWidgetByName(Panel_hero_fight, 'Panel_heroicon')
                local gitem 
                if g_player.lineups[22][1].relieferid == v then
                    gitem= G_ItemAll:icon({configid = herodata.configid, netData = herodata, reliefer = true})
                else
                    gitem= G_ItemAll:icon({configid = herodata.configid, netData = herodata})
                end
                Panel_heroicon:addChild(gitem)
                if v > 0 then
                    local find
                    for j,k in ipairs(ExpeditionCache.hero) do
                        if k.heroid == v then
                            if k.hpper == 0 then
                                Image_dead:show()
                            end
                            find = true
                            LoadingBar_hp:setPercent(k.hpper / 100)
                        end
                    end
                    if not find then
                        LoadingBar_hp:setPercent(100)
                    end
                end
                for j,k in ipairs(ExpeditionCache.assistances) do
                    if k.hero.id == v then
                        gitem:showhelp()
                        break
                    end
                end
                if Image_dead:isVisible() then
                else
                    self.nodes.ListView_mine:pushBackCustomItem(Panel_hero_fight)
                end
            end
        end
    end
    if #self.nodes.ListView_mine:getChildren() == 0 then
        self.nodes.Text_no:show()
    else
        self.nodes.Text_no:hide()
    end
    local monsterid = g_tab('TAB_ExpeditionEvent', self.block.type, 'u_Param')[1]
    local u_Monster = g_tab('TAB_ExpeditionMonster', monsterid, 'u_Monster')
    dump(self.blockdta.item)
    for i,v in ipairs(u_Monster) do
        local monster = table.clone(g_tab('TAB_Monster', v[1]))
        monster.star = monster.InitialStar
        local Panel_hero_fight = self.nodes.Panel_hero_fight:clone()
        local Image_dead = g_seekWidgetByName(Panel_hero_fight, 'Image_dead'):hide()
        if self.blockdta.item[i].hpper == 0 then
            Image_dead:show()
        end
        local LoadingBar_hp = g_seekWidgetByName(Panel_hero_fight, 'LoadingBar_hp')
        LoadingBar_hp:setPercent(self.blockdta.item[i].hpper / 100)
        local Panel_heroicon = g_seekWidgetByName(Panel_hero_fight, 'Panel_heroicon')
        Panel_heroicon:addChild(G_ItemAll:icon({configid = v[1], netData = monster}))
        self.nodes.ListView_enemy:pushBackCustomItem(Panel_hero_fight)
    end
end

function UIExpedFight:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_EXPEDITION_HERO_LIST_RESP and reader.returncode == 0 then
        self:showBattleInfo()
    elseif msgid == msg_pb.MSGID_EXPEDITION_CHALLENGE_RESP and reader.returncode == 0 then
        local openclass = ''
        local monsterid = g_tab('TAB_ExpeditionEvent', self.block.type, 'u_Param')[1]
        local s_Name = g_tab('TAB_ExpeditionMonster', monsterid, 's_Name')
        local args = {
            fight_type = GameConst.FIGHT_TYPE_14001,
            battleData = UILine:getBattleData(reader),
            award = {},
            fight_des = s_Name,
            leftName = g_player.name,
            rightName = s_Name
        }
        if reader.data.returncode == 1 then
            openclass = "UIExpedWin"
        else
            openclass = "UILose"
        end
        g_openDlgWithNameMore(openclass,nil,args)
        self:close()
    end
end

return UIExpedFight